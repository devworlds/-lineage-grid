class_name CombatEngine
extends RefCounted

const COLLISION_BONUS: int = 3
const SPORE_ENTER_DAMAGE: int = 3
const ELECTRIFIED_ENTER_DAMAGE: int = 2
const PIT_ENTER_DAMAGE: int = 6
var rng: SeededRng = SeededRng.new(1)
var board: Board = Board.new()
var units: Array[Unit] = []
var deck: Deck = Deck.new()
var intents: Array[Intent] = []
var events: Array[String] = []
var ap: int = 3
var max_ap: int = 3
var turn: int = 0
var undo_available: bool = true
var battle_over: bool = false
var player_won: bool = false
var player_turn_active: bool = false
var _undo_snapshot: CombatSnapshot = null


func start_encounter(p_seed: int, players: Array[Unit], enemies: Array[Unit], walls: Array[Vector2i]) -> void:
	rng = SeededRng.new(p_seed)
	board = Board.new()
	board.place_walls(walls)
	units.clear()
	for player: Unit in players:
		var copy: Unit = player.clone()
		copy.team = Ids.Team.PLAYER
		copy.alive = copy.hp > 0
		copy.shield = 0
		copy.anchored = false
		copy.move_bonus = 0
		Catalog.apply_defect_stats(copy)
		units.append(copy)
	for enemy: Unit in enemies:
		var enemy_copy: Unit = enemy.clone()
		enemy_copy.team = Ids.Team.ENEMY
		enemy_copy.alive = enemy_copy.hp > 0
		units.append(enemy_copy)
	deck = Deck.new()
	deck.setup(Catalog.deck_for_squad(_living_players()), rng)
	intents.clear()
	events.clear()
	ap = max_ap
	turn = 0
	undo_available = true
	battle_over = false
	player_won = false
	player_turn_active = false
	_undo_snapshot = null
	_begin_player_turn()


func start_seeded_battle(p_seed: int) -> void:
	var encounter: Encounter = Encounter.generate(p_seed)
	start_encounter(p_seed, encounter.players, encounter.enemies, encounter.walls)


func get_unit(unit_id: String) -> Unit:
	for unit: Unit in units:
		if unit.id == unit_id:
			return unit
	return null


func unit_at(pos: Vector2i) -> Unit:
	for unit: Unit in units:
		if unit.alive and unit.pos == pos:
			return unit
	return null


func living_players() -> Array[Unit]:
	return _living_players()


func living_enemies() -> Array[Unit]:
	return _living_enemies()


func hand() -> Array[CardDef]:
	return deck.hand


func can_undo() -> bool:
	return undo_available and _undo_snapshot != null and player_turn_active and not battle_over


func undo() -> bool:
	if not can_undo():
		return false
	_restore_snapshot(_undo_snapshot)
	undo_available = false
	_log("undo")
	return true


func play_card(hand_index: int, target: Vector2i) -> PlayResult:
	if battle_over:
		return PlayResult.fail("battle_over")
	if not player_turn_active:
		return PlayResult.fail("not_player_turn")
	if hand_index < 0 or hand_index >= deck.hand.size():
		return PlayResult.fail("bad_hand_index")
	var card: CardDef = deck.hand[hand_index]
	if card.ap_cost > ap:
		return PlayResult.fail("not_enough_ap")
	var owner: Unit = get_unit(card.owner_id)
	if owner == null or not owner.alive:
		return PlayResult.fail("owner_dead")
	if not _is_legal_target(owner, card, target):
		return PlayResult.fail("illegal_target")
	events.clear()
	ap -= card.ap_cost
	deck.play_from_hand(hand_index)
	_log("play:%s:%s" % [card.id, owner.id])
	_resolve_card(owner, card, target)
	_check_battle_end()
	return PlayResult.success(events.duplicate())


func end_turn() -> void:
	if battle_over or not player_turn_active:
		return
	player_turn_active = false
	events.clear()
	deck.discard_hand()
	_execute_intents()
	_clear_turn_flags()
	_check_battle_end()
	if not battle_over:
		_begin_player_turn()


func legal_targets(hand_index: int) -> Array[Vector2i]:
	var targets: Array[Vector2i] = []
	if hand_index < 0 or hand_index >= deck.hand.size():
		return targets
	var card: CardDef = deck.hand[hand_index]
	var owner: Unit = get_unit(card.owner_id)
	if owner == null or not owner.alive:
		return targets
	if card.ap_cost > ap:
		return targets
	if card.target_kind == Ids.TargetKind.SELF or card.target_kind == Ids.TargetKind.NONE:
		targets.append(owner.pos)
		return targets
	for pos: Vector2i in Grid.all_tiles():
		if _is_legal_target(owner, card, pos):
			targets.append(pos)
	return targets


func _begin_player_turn() -> void:
	turn += 1
	player_turn_active = true
	ap = max_ap
	_clear_turn_flags()
	_apply_turn_start_effects()
	_check_battle_end()
	if battle_over:
		player_turn_active = false
		return
	_telegraph_intents()
	var drawn: Array[CardDef] = _draw_living_hand(5)
	_apply_overcharge_on_draw(drawn)
	_undo_snapshot = _capture_snapshot()
	_log("turn:%d" % turn)


func _apply_turn_start_effects() -> void:
	for unit: Unit in units:
		if not unit.alive or not unit.is_player():
			continue
		if unit.has_defect(Ids.DEFECT_AUTO_ROT):
			if board.get_tile(unit.pos) != Ids.Tile.SPORE:
				_deal_damage(unit, 1, "auto_rot")
		if unit.has_defect(Ids.DEFECT_SHORT_CIRCUIT) and rng.chance(0.25):
			ap = maxi(0, ap - 1)
			_log("short_circuit:%s" % unit.id)
			var ally: Unit = _adjacent_ally(unit)
			if ally != null:
				_deal_damage(ally, 2, "short_circuit")


func _apply_overcharge_on_draw(drawn: Array[CardDef]) -> void:
	for card: CardDef in drawn:
		var owner: Unit = get_unit(card.owner_id)
		if owner == null or not owner.alive:
			continue
		if owner.has_mutation(Ids.MUTATION_OVERCHARGE) and card.bloodline_id == Ids.BLOODLINE_VOLT:
			owner.move_bonus += 1
			_log("overcharge:%s" % owner.id)


func _telegraph_intents() -> void:
	intents.clear()
	for enemy: Unit in _living_enemies():
		var intent: Intent = _build_intent(enemy)
		intents.append(intent)
		_log("telegraph:%s:%s" % [enemy.id, intent.label])


func _build_intent(enemy: Unit) -> Intent:
	var intent: Intent = Intent.new()
	intent.enemy_id = enemy.id
	intent.origin = enemy.pos
	intent.damage = enemy.attack_damage
	var prey: Unit = _nearest_player(enemy)
	if prey == null:
		intent.kind = Ids.IntentKind.ATTACK_TILE
		intent.target_tile = enemy.pos
		intent.label = "idle"
		return intent
	var direction: Vector2i = Grid.step_toward(enemy.pos, prey.pos)
	if direction == Vector2i.ZERO:
		direction = Vector2i(0, 1)
	intent.direction = direction
	match enemy.archetype_id:
		Ids.ENEMY_LANCER:
			intent.kind = Ids.IntentKind.ATTACK_LANE
			intent.target_tiles = Grid.tiles_on_line(enemy.pos, direction, false)
			if intent.target_tiles.size() > 0:
				intent.target_tile = intent.target_tiles[0]
			intent.label = "lane"
		Ids.ENEMY_CHARGER:
			intent.kind = Ids.IntentKind.CHARGE
			var cursor: Vector2i = enemy.pos
			var steps: int = 0
			while steps < 3:
				cursor += direction
				if not Grid.in_bounds(cursor) or board.is_wall(cursor):
					break
				intent.target_tiles.append(cursor)
				steps += 1
			if intent.target_tiles.size() > 0:
				intent.target_tile = intent.target_tiles[intent.target_tiles.size() - 1]
			else:
				intent.target_tile = enemy.pos
			intent.label = "charge"
		_:
			intent.kind = Ids.IntentKind.ATTACK_TILE
			intent.target_tile = prey.pos
			intent.target_tiles.append(prey.pos)
			intent.label = "tile"
	return intent


func _execute_intents() -> void:
	var queued: Array[Intent] = []
	for intent: Intent in intents:
		queued.append(intent.clone())
	for intent: Intent in queued:
		var enemy: Unit = get_unit(intent.enemy_id)
		if enemy == null or not enemy.alive:
			continue
		match intent.kind:
			Ids.IntentKind.ATTACK_LANE:
				_execute_lane_attack(enemy, intent)
			Ids.IntentKind.CHARGE:
				_execute_charge(enemy, intent)
			_:
				_execute_tile_attack(enemy, intent)
		_check_battle_end()
		if battle_over:
			return
	_advance_enemies()
	_check_battle_end()


func path_distance(start: Vector2i, goal: Vector2i) -> int:
	if start == goal:
		return 0
	var frontier: Array[Vector2i] = [start]
	var dist: Dictionary = {}
	dist[start] = 0
	while frontier.size() > 0:
		var current: Vector2i = frontier.pop_front()
		var current_dist: int = int(dist[current])
		for dir: Vector2i in Grid.DIRS4:
			var nxt: Vector2i = current + dir
			if dist.has(nxt):
				continue
			if not Grid.in_bounds(nxt) or board.is_wall(nxt):
				continue
			if nxt != goal and unit_at(nxt) != null:
				continue
			dist[nxt] = current_dist + 1
			if nxt == goal:
				return current_dist + 1
			frontier.append(nxt)
	return 99


func next_path_step(start: Vector2i, goal: Vector2i) -> Vector2i:
	if start == goal:
		return start
	var frontier: Array[Vector2i] = [start]
	var came_from: Dictionary = {}
	came_from[start] = start
	var found: bool = false
	while frontier.size() > 0:
		var current: Vector2i = frontier.pop_front()
		for dir: Vector2i in Grid.DIRS4:
			var nxt: Vector2i = current + dir
			if came_from.has(nxt):
				continue
			if not Grid.in_bounds(nxt) or board.is_wall(nxt):
				continue
			if nxt != goal and unit_at(nxt) != null:
				continue
			came_from[nxt] = current
			if nxt == goal:
				found = true
				frontier.clear()
				break
			frontier.append(nxt)
		if found:
			break
	if not found:
		return start
	var cursor: Vector2i = goal
	while came_from[cursor] != start:
		cursor = came_from[cursor] as Vector2i
	return cursor


func nearest_enemy_path_distance(pos: Vector2i) -> int:
	var best: int = 99
	for enemy: Unit in _living_enemies():
		var dist: int = path_distance(pos, enemy.pos)
		if dist < best:
			best = dist
	return best


func charge_destination(owner: Unit, target: Vector2i) -> Vector2i:
	var direction: Vector2i = Grid.direction_between(owner.pos, target)
	if direction == Vector2i.ZERO:
		return owner.pos
	var dest: Vector2i = owner.pos
	var steps: int = 0
	while steps < 2:
		var nxt: Vector2i = dest + direction
		if not Grid.in_bounds(nxt) or board.is_wall(nxt) or unit_at(nxt) != null:
			return dest
		dest = nxt
		steps += 1
	return dest


func _advance_enemies() -> void:
	for enemy: Unit in _living_enemies():
		var prey: Unit = _nearest_player(enemy)
		if prey == null:
			continue
		if Grid.manhattan(enemy.pos, prey.pos) <= 1:
			continue
		var goal: Vector2i = _approach_tile(enemy, prey)
		var step: Vector2i = next_path_step(enemy.pos, goal)
		if step == enemy.pos or unit_at(step) != null:
			continue
		_move_unit_to(enemy, step)


func _approach_tile(mover: Unit, prey: Unit) -> Vector2i:
	var best: Vector2i = mover.pos
	var best_dist: int = 99
	for dir: Vector2i in Grid.DIRS4:
		var tile: Vector2i = prey.pos + dir
		if not Grid.in_bounds(tile) or board.is_wall(tile):
			continue
		var occupant: Unit = unit_at(tile)
		if occupant != null and occupant.id != mover.id:
			continue
		var dist: int = path_distance(mover.pos, tile)
		if dist < best_dist:
			best = tile
			best_dist = dist
	if best_dist < 99:
		return best
	return prey.pos


func _execute_tile_attack(enemy: Unit, intent: Intent) -> void:
	_log("attack_tile:%s:%s" % [enemy.id, str(intent.target_tile)])
	var victim: Unit = unit_at(intent.target_tile)
	if victim != null:
		_deal_damage(victim, intent.damage, "intent")


func _execute_lane_attack(enemy: Unit, intent: Intent) -> void:
	_log("attack_lane:%s" % enemy.id)
	for tile: Vector2i in intent.target_tiles:
		if board.is_wall(tile):
			return
		var victim: Unit = unit_at(tile)
		if victim != null:
			_deal_damage(victim, intent.damage, "intent")
			return


func _execute_charge(enemy: Unit, intent: Intent) -> void:
	_log("charge:%s" % enemy.id)
	var direction: Vector2i = intent.direction
	if direction == Vector2i.ZERO:
		return
	var steps: int = 0
	while steps < 3 and enemy.alive:
		var dest: Vector2i = enemy.pos + direction
		if not Grid.in_bounds(dest) or board.is_wall(dest):
			_apply_collision(enemy, null, null)
			return
		var occupant: Unit = unit_at(dest)
		if occupant != null:
			_deal_damage(occupant, intent.damage, "charge")
			_push_unit(occupant, direction, 1, enemy)
			if occupant.alive and occupant.pos == dest:
				_apply_collision(enemy, occupant, enemy)
			return
		_move_unit_to(enemy, dest)
		steps += 1


func _resolve_card(owner: Unit, card: CardDef, target: Vector2i) -> void:
	match card.effect:
		Ids.EFFECT_RAM:
			_effect_ram(owner, target)
		Ids.EFFECT_BRACE:
			owner.shield += 5
			owner.anchored = true
			_log("brace:%s" % owner.id)
		Ids.EFFECT_QUAKE_STEP:
			_effect_quake(owner)
		Ids.EFFECT_SHIELD_BASH:
			_effect_shield_bash(owner, target)
		Ids.EFFECT_FORTIFY:
			owner.shield += 3
			_log("fortify:%s" % owner.id)
		Ids.EFFECT_IRON_CHARGE:
			_effect_iron_charge(owner, target)
		Ids.EFFECT_SEED_POD:
			board.infect_spore(target)
			_log("seed_pod:%s" % str(target))
		Ids.EFFECT_DETONATE:
			_effect_detonate()
		Ids.EFFECT_PULL_TENDRIL:
			_effect_pull(owner, target)
		Ids.EFFECT_BLOOM:
			board.infect_spore(owner.pos)
			board.infect_spore(target)
			_log("bloom:%s" % str(target))
		Ids.EFFECT_CREEP:
			_effect_creep(owner, target)
		Ids.EFFECT_SPORE_MEND:
			if board.get_tile(owner.pos) == Ids.Tile.SPORE:
				owner.hp = mini(owner.max_hp, owner.hp + 3)
				_log("spore_mend:%s" % owner.id)
		Ids.EFFECT_BLINK_DASH:
			_effect_blink(owner, target)
		Ids.EFFECT_COIL_SHOT:
			_effect_coil_shot(owner, target)
		Ids.EFFECT_POLARITY_SWAP:
			_effect_swap(owner, target)
		Ids.EFFECT_ARC_BOLT:
			_effect_arc_bolt(owner, target)
		Ids.EFFECT_STATIC_STEP:
			_try_walk(owner, target)
		Ids.EFFECT_DISCHARGE:
			_effect_discharge(owner, target)
		_:
			_log("unknown_effect:%s" % card.effect)


func _effect_ram(owner: Unit, target: Vector2i) -> void:
	var prey: Unit = unit_at(target)
	if prey == null:
		return
	if Grid.manhattan(owner.pos, prey.pos) > 1:
		var step: Vector2i = owner.pos + Grid.step_toward(owner.pos, prey.pos)
		_try_walk_one(owner, step)
	prey = unit_at(target)
	if prey == null or not prey.alive:
		return
	if Grid.manhattan(owner.pos, prey.pos) != 1:
		return
	var direction: Vector2i = Grid.away_from(owner.pos, prey.pos)
	_push_unit(prey, direction, 2, owner)


func _effect_quake(owner: Unit) -> void:
	var victims: Array[Unit] = []
	for dir: Vector2i in Grid.DIRS8:
		var occupant: Unit = unit_at(owner.pos + dir)
		if occupant != null:
			victims.append(occupant)
	for victim: Unit in victims:
		if not victim.alive:
			continue
		var direction: Vector2i = Grid.away_from(owner.pos, victim.pos)
		_push_unit(victim, direction, 1, owner)


func _effect_shield_bash(owner: Unit, target: Vector2i) -> void:
	var prey: Unit = unit_at(target)
	if prey == null:
		return
	_attack_unit(owner, prey, 3)
	if prey.alive:
		_push_unit(prey, Grid.away_from(owner.pos, prey.pos), 1, owner)


func _effect_iron_charge(owner: Unit, target: Vector2i) -> void:
	var direction: Vector2i = Grid.direction_between(owner.pos, target)
	if direction == Vector2i.ZERO:
		return
	var steps: int = 0
	while steps < 2:
		var dest: Vector2i = owner.pos + direction
		if not Grid.in_bounds(dest) or board.is_wall(dest):
			return
		var occupant: Unit = unit_at(dest)
		if occupant != null:
			_push_unit(occupant, direction, 1, owner)
			return
		_move_unit_to(owner, dest)
		steps += 1


func _effect_detonate() -> void:
	var spores: Array[Vector2i] = board.spore_tiles()
	var bloom: bool = _squad_has_mutation(Ids.MUTATION_VOLATILE_BLOOM)
	for tile: Vector2i in spores:
		var occupant: Unit = unit_at(tile)
		if occupant != null:
			_deal_damage(occupant, 4, "detonate")
	if bloom:
		for tile: Vector2i in spores:
			for dir: Vector2i in Grid.DIRS4:
				var occupant: Unit = unit_at(tile + dir)
				if occupant != null and occupant.alive:
					_push_unit(occupant, dir, 1, null)
	_log("detonate:%d" % spores.size())


func _effect_pull(owner: Unit, target: Vector2i) -> void:
	var prey: Unit = unit_at(target)
	if prey == null:
		return
	var steps: int = 0
	while steps < 2 and prey.alive:
		if Grid.manhattan(owner.pos, prey.pos) <= 1:
			return
		var direction: Vector2i = Grid.step_toward(prey.pos, owner.pos)
		var before: Vector2i = prey.pos
		_push_unit(prey, direction, 1, owner)
		if prey.pos == before:
			return
		steps += 1


func _effect_creep(owner: Unit, target: Vector2i) -> void:
	var start: Vector2i = owner.pos
	if _try_walk(owner, target):
		board.infect_spore(start)


func _effect_blink(owner: Unit, target: Vector2i) -> void:
	var direction: Vector2i = Grid.direction_between(owner.pos, target)
	var mid: Vector2i = owner.pos + direction
	var passed: Unit = unit_at(mid)
	if passed != null:
		_attack_unit(owner, passed, 3)
	_move_unit_to(owner, target)


func _effect_coil_shot(owner: Unit, target: Vector2i) -> void:
	var direction: Vector2i = Grid.direction_between(owner.pos, target)
	if direction == Vector2i.ZERO:
		return
	var hits: Array[Unit] = []
	var cursor: Vector2i = owner.pos + direction
	while Grid.in_bounds(cursor) and not board.is_wall(cursor):
		var occupant: Unit = unit_at(cursor)
		if occupant != null:
			hits.append(occupant)
		cursor += direction
	var damage: int = 4 + 2 * hits.size()
	for victim: Unit in hits:
		if victim.alive:
			_attack_unit(owner, victim, damage)


func _effect_swap(owner: Unit, target: Vector2i) -> void:
	var other: Unit = unit_at(target)
	if other == null or other.id == owner.id:
		return
	var origin: Vector2i = owner.pos
	owner.pos = other.pos
	other.pos = origin
	_log("swap:%s:%s" % [owner.id, other.id])
	_apply_enter_tile(owner)
	if other.alive:
		_apply_enter_tile(other)


func _effect_arc_bolt(owner: Unit, target: Vector2i) -> void:
	var victim: Unit = unit_at(target)
	if victim == null:
		return
	_attack_unit(owner, victim, 3)


func _effect_discharge(owner: Unit, target: Vector2i) -> void:
	if board.get_tile(target) != Ids.Tile.WALL:
		board.set_tile(target, Ids.Tile.ELECTRIFIED)
	var occupant: Unit = unit_at(target)
	if occupant != null:
		_attack_unit(owner, occupant, 3)
	_log("discharge:%s" % str(target))


func _attack_unit(attacker: Unit, victim: Unit, damage: int) -> void:
	_deal_damage(victim, damage, "attack")
	if attacker != null and attacker.core_gene == Ids.GENE_ARC_RELAY:
		_apply_arc_relay(attacker, victim, damage)


func _apply_arc_relay(attacker: Unit, primary: Unit, damage: int) -> void:
	for unit: Unit in units:
		if not unit.alive or unit.id == primary.id or unit.id == attacker.id:
			continue
		var same_row: bool = unit.pos.y == primary.pos.y
		var same_col: bool = unit.pos.x == primary.pos.x
		if not same_row and not same_col:
			continue
		if Grid.manhattan(unit.pos, primary.pos) <= 2:
			_deal_damage(unit, damage, "arc_relay")
			_log("arc_relay:%s" % unit.id)


func _push_unit(unit: Unit, direction: Vector2i, distance: int, pusher: Unit) -> void:
	if unit == null or not unit.alive:
		return
	if unit.anchored:
		_log("anchored:%s" % unit.id)
		return
	if direction == Vector2i.ZERO:
		return
	var steps: int = 0
	while steps < distance and unit.alive:
		var moved: bool = _try_push_step(unit, direction, pusher)
		if not moved:
			return
		steps += 1


func _try_push_step(unit: Unit, direction: Vector2i, pusher: Unit) -> bool:
	var dest: Vector2i = unit.pos + direction
	if not Grid.in_bounds(dest) or board.is_wall(dest):
		_apply_collision(unit, null, pusher)
		return false
	var occupant: Unit = unit_at(dest)
	if occupant != null:
		if occupant.anchored:
			_apply_collision(unit, occupant, pusher)
			return false
		var occupant_moved: bool = _try_push_step(occupant, direction, pusher)
		if occupant_moved:
			_move_unit_to(unit, dest)
			return true
		_apply_collision(unit, occupant, pusher)
		return false
	_move_unit_to(unit, dest)
	return true


func _apply_collision(mover: Unit, other: Unit, pusher: Unit) -> void:
	if mover == null or not mover.alive:
		return
	_deal_damage(mover, COLLISION_BONUS, "collision")
	if other != null and other.alive:
		_deal_damage(other, COLLISION_BONUS, "collision")
		_apply_spiked_hull(mover, other)
		_apply_spiked_hull(other, mover)
	if pusher != null and pusher.alive and pusher.core_gene == Ids.GENE_HEAVY_SHELL:
		if mover.is_enemy() or (other != null and other.is_enemy()):
			pusher.shield += 2
			_log("heavy_shell:%s" % pusher.id)
	_log("collision:%s" % mover.id)


func _apply_spiked_hull(spiked: Unit, other: Unit) -> void:
	if spiked == null or other == null:
		return
	if not spiked.alive or not other.alive:
		return
	if spiked.has_mutation(Ids.MUTATION_SPIKED_HULL) and other.is_enemy():
		_deal_damage(other, 4, "spiked_hull")


func _try_walk(unit: Unit, target: Vector2i) -> bool:
	if not Grid.in_bounds(target) or board.is_wall(target):
		return false
	if unit_at(target) != null:
		return false
	if Grid.manhattan(unit.pos, target) > unit.current_move_range():
		return false
	if not _has_walk_path(unit.pos, target, unit.current_move_range()):
		return false
	_move_unit_to(unit, target)
	return true


func _try_walk_one(unit: Unit, target: Vector2i) -> bool:
	if Grid.manhattan(unit.pos, target) != 1:
		return false
	if not Grid.in_bounds(target) or board.is_wall(target):
		return false
	if unit_at(target) != null:
		return false
	_move_unit_to(unit, target)
	return true


func _has_walk_path(start: Vector2i, goal: Vector2i, max_steps: int) -> bool:
	if start == goal:
		return true
	var frontier: Array[Vector2i] = [start]
	var dist: Dictionary = {}
	dist[start] = 0
	while frontier.size() > 0:
		var current: Vector2i = frontier.pop_front()
		var current_dist: int = int(dist[current])
		if current_dist >= max_steps:
			continue
		for dir: Vector2i in Grid.DIRS4:
			var nxt: Vector2i = current + dir
			if dist.has(nxt):
				continue
			if not Grid.in_bounds(nxt) or board.is_wall(nxt):
				continue
			if nxt != goal and unit_at(nxt) != null:
				continue
			dist[nxt] = current_dist + 1
			if nxt == goal:
				return true
			frontier.append(nxt)
	return false


func _move_unit_to(unit: Unit, dest: Vector2i) -> void:
	if unit == null or not unit.alive:
		return
	unit.pos = dest
	_log("move:%s:%s" % [unit.id, str(dest)])
	_apply_enter_tile(unit)


func _apply_enter_tile(unit: Unit) -> void:
	if unit == null or not unit.alive:
		return
	var tile: int = board.get_tile(unit.pos)
	var hazard: int = 0
	match tile:
		Ids.Tile.SPORE:
			if unit.is_enemy():
				hazard = SPORE_ENTER_DAMAGE
		Ids.Tile.ELECTRIFIED:
			hazard = ELECTRIFIED_ENTER_DAMAGE
		Ids.Tile.PIT:
			hazard = PIT_ENTER_DAMAGE
		_:
			hazard = 0
	if hazard <= 0:
		return
	if unit.has_defect(Ids.DEFECT_BRITTLE_MOLT):
		hazard += 1
	_deal_damage(unit, hazard, "hazard")
	if tile == Ids.Tile.PIT and unit.alive:
		_kill_unit(unit, "pit")


func _deal_damage(unit: Unit, amount: int, source: String) -> void:
	if unit == null or not unit.alive or amount <= 0:
		return
	var remaining: int = amount
	if unit.shield > 0:
		var absorbed: int = mini(unit.shield, remaining)
		unit.shield -= absorbed
		remaining -= absorbed
	if remaining > 0:
		unit.hp -= remaining
	_log("damage:%s:%d:%s" % [unit.id, amount, source])
	if unit.hp <= 0:
		_kill_unit(unit, source)


func _kill_unit(unit: Unit, source: String) -> void:
	if unit == null or not unit.alive:
		return
	unit.alive = false
	unit.hp = 0
	_log("death:%s:%s" % [unit.id, source])
	if unit.is_player():
		_discard_cards_for_owner(unit.id)
	if unit.is_enemy() and board.get_tile(unit.pos) == Ids.Tile.SPORE:
		_trigger_mycelium(unit.pos)


func _draw_living_hand(count: int) -> Array[CardDef]:
	var drawn: Array[CardDef] = []
	var guard: int = 0
	while drawn.size() < count and guard < 60:
		guard += 1
		var batch: Array[CardDef] = deck.draw(1)
		if batch.is_empty():
			break
		var card: CardDef = batch[0]
		var owner: Unit = get_unit(card.owner_id)
		if owner == null or not owner.alive:
			_discard_hand_card(card)
			continue
		drawn.append(card)
	return drawn


func _discard_cards_for_owner(owner_id: String) -> void:
	var i: int = deck.hand.size() - 1
	while i >= 0:
		if deck.hand[i].owner_id == owner_id:
			deck.play_from_hand(i)
		i -= 1


func _discard_hand_card(card: CardDef) -> void:
	var i: int = 0
	while i < deck.hand.size():
		if deck.hand[i] == card:
			deck.play_from_hand(i)
			return
		i += 1


func _trigger_mycelium(origin: Vector2i) -> void:
	if not _squad_has_gene(Ids.GENE_MYCELIUM_SPREAD):
		return
	for dir: Vector2i in Grid.DIRS4:
		board.infect_spore(origin + dir)
	_log("mycelium:%s" % str(origin))


func _is_legal_target(owner: Unit, card: CardDef, target: Vector2i) -> bool:
	match card.target_kind:
		Ids.TargetKind.NONE, Ids.TargetKind.SELF:
			return target == owner.pos
		Ids.TargetKind.TILE:
			if not Grid.in_bounds(target) or board.is_wall(target):
				return false
			if card.effect == Ids.EFFECT_BLINK_DASH:
				return _legal_blink(owner, target)
			if card.effect == Ids.EFFECT_CREEP or card.effect == Ids.EFFECT_STATIC_STEP:
				if unit_at(target) != null:
					return false
				if Grid.manhattan(owner.pos, target) > owner.current_move_range():
					return false
				return _has_walk_path(owner.pos, target, owner.current_move_range())
			if card.effect == Ids.EFFECT_BLOOM:
				return Grid.manhattan(owner.pos, target) == 1
			return Grid.manhattan(owner.pos, target) <= card.range_tiles
		Ids.TargetKind.ENEMY:
			var enemy: Unit = unit_at(target)
			if enemy == null or not enemy.is_enemy():
				return false
			if card.effect == Ids.EFFECT_RAM:
				return Grid.manhattan(owner.pos, enemy.pos) <= 2
			return Grid.manhattan(owner.pos, enemy.pos) <= card.range_tiles
		Ids.TargetKind.UNIT, Ids.TargetKind.ANY_UNIT:
			var occupant: Unit = unit_at(target)
			if occupant == null or occupant.id == owner.id:
				return false
			return Grid.manhattan(owner.pos, occupant.pos) <= card.range_tiles
		Ids.TargetKind.ALLY:
			var ally: Unit = unit_at(target)
			return ally != null and ally.is_player() and ally.id != owner.id
		Ids.TargetKind.DIRECTION:
			if not Grid.in_bounds(target):
				return false
			if not Grid.is_straight_line(owner.pos, target):
				return false
			return Grid.chebyshev(owner.pos, target) >= 1
		_:
			return false


func _legal_blink(owner: Unit, target: Vector2i) -> bool:
	if not Grid.is_straight_line(owner.pos, target):
		return false
	if Grid.chebyshev(owner.pos, target) != 2:
		return false
	if board.is_wall(target) or unit_at(target) != null:
		return false
	var direction: Vector2i = Grid.direction_between(owner.pos, target)
	var mid: Vector2i = owner.pos + direction
	if board.is_wall(mid):
		return false
	return true


func _living_players() -> Array[Unit]:
	var found: Array[Unit] = []
	for unit: Unit in units:
		if unit.alive and unit.is_player():
			found.append(unit)
	return found


func _living_enemies() -> Array[Unit]:
	var found: Array[Unit] = []
	for unit: Unit in units:
		if unit.alive and unit.is_enemy():
			found.append(unit)
	return found


func _nearest_player(enemy: Unit) -> Unit:
	var best: Unit = null
	var best_dist: int = 999
	for player: Unit in _living_players():
		var dist: int = Grid.manhattan(enemy.pos, player.pos)
		if best == null or dist < best_dist or (dist == best_dist and player.id < best.id):
			best = player
			best_dist = dist
	return best


func _adjacent_ally(unit: Unit) -> Unit:
	for dir: Vector2i in Grid.DIRS4:
		var occupant: Unit = unit_at(unit.pos + dir)
		if occupant != null and occupant.is_player() and occupant.id != unit.id:
			return occupant
	return null


func _squad_has_gene(gene_id: String) -> bool:
	for unit: Unit in units:
		if unit.alive and unit.is_player() and unit.core_gene == gene_id:
			return true
	return false


func _squad_has_mutation(mutation_id: String) -> bool:
	for unit: Unit in units:
		if unit.alive and unit.is_player() and unit.has_mutation(mutation_id):
			return true
	return false


func _clear_turn_flags() -> void:
	for unit: Unit in units:
		unit.anchored = false
		unit.move_bonus = 0


func _check_battle_end() -> void:
	if battle_over:
		return
	if _living_enemies().is_empty():
		battle_over = true
		player_won = true
		player_turn_active = false
		_log("victory")
	elif _living_players().is_empty():
		battle_over = true
		player_won = false
		player_turn_active = false
		_log("defeat")


func _capture_snapshot() -> CombatSnapshot:
	var snap: CombatSnapshot = CombatSnapshot.new()
	snap.rng_state = rng.get_state()
	snap.rng_seed = rng.seed_value
	snap.board = board.clone()
	snap.units = []
	for unit: Unit in units:
		snap.units.append(unit.clone())
	snap.deck = deck.clone_into(rng)
	snap.intents = []
	for intent: Intent in intents:
		snap.intents.append(intent.clone())
	snap.ap = ap
	snap.turn = turn
	snap.undo_available = undo_available
	snap.battle_over = battle_over
	snap.player_won = player_won
	snap.player_turn_active = player_turn_active
	return snap


func _restore_snapshot(snap: CombatSnapshot) -> void:
	rng.reseed(snap.rng_seed)
	rng.set_state(snap.rng_state)
	board = snap.board.clone()
	units = []
	for unit: Unit in snap.units:
		units.append(unit.clone())
	deck = snap.deck.clone_into(rng)
	intents = []
	for intent: Intent in snap.intents:
		intents.append(intent.clone())
	ap = snap.ap
	turn = snap.turn
	undo_available = snap.undo_available
	battle_over = snap.battle_over
	player_won = snap.player_won
	player_turn_active = snap.player_turn_active


func _log(message: String) -> void:
	events.append(message)
