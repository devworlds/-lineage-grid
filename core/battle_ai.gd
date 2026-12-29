class_name BattleAI
extends RefCounted

const MAX_PLAYS_PER_TURN: int = 12


static func take_turn(engine: CombatEngine) -> void:
	var plays: int = 0
	while plays < MAX_PLAYS_PER_TURN and engine.player_turn_active and not engine.battle_over:
		var action: Dictionary = choose_action(engine)
		if bool(action.get("end_turn", false)):
			break
		var hand_index: int = int(action.get("hand_index", -1))
		var target: Vector2i = action.get("target", Vector2i.ZERO) as Vector2i
		var result: PlayResult = engine.play_card(hand_index, target)
		if not result.ok:
			break
		plays += 1
	if engine.player_turn_active and not engine.battle_over:
		engine.end_turn()


static func choose_action(engine: CombatEngine) -> Dictionary:
	var best_score: int = -9999
	var best_index: int = -1
	var best_target: Vector2i = Vector2i.ZERO
	var i: int = 0
	while i < engine.hand().size():
		var card: CardDef = engine.hand()[i]
		if card.ap_cost > engine.ap:
			i += 1
			continue
		var targets: Array[Vector2i] = engine.legal_targets(i)
		for target: Vector2i in targets:
			var score: int = _score_play(engine, card, target)
			if score > best_score:
				best_score = score
				best_index = i
				best_target = target
		i += 1
	var action: Dictionary = {}
	if best_index < 0 or best_score < 0:
		action["end_turn"] = true
		return action
	action["end_turn"] = false
	action["hand_index"] = best_index
	action["target"] = best_target
	return action


static func _score_play(engine: CombatEngine, card: CardDef, target: Vector2i) -> int:
	var score: int = 1
	var occupant: Unit = engine.unit_at(target)
	match card.effect:
		Ids.EFFECT_RAM, Ids.EFFECT_SHIELD_BASH, Ids.EFFECT_PULL_TENDRIL, Ids.EFFECT_ARC_BOLT, Ids.EFFECT_COIL_SHOT, Ids.EFFECT_BLINK_DASH:
			score += 8
			if occupant != null and occupant.is_enemy():
				score += 6
				score += maxi(0, 8 - occupant.hp)
			if card.effect == Ids.EFFECT_RAM:
				var rammer: Unit = engine.get_unit(card.owner_id)
				if rammer != null and occupant != null:
					if engine.path_distance(rammer.pos, occupant.pos) > 2:
						score -= 10
		Ids.EFFECT_DETONATE:
			score += 4 + engine.board.spore_tiles().size() * 3
		Ids.EFFECT_SEED_POD, Ids.EFFECT_BLOOM, Ids.EFFECT_DISCHARGE:
			score += 5
			if occupant != null and occupant.is_enemy():
				score += 4
		Ids.EFFECT_QUAKE_STEP, Ids.EFFECT_POLARITY_SWAP:
			score += 4
		Ids.EFFECT_IRON_CHARGE:
			score += 3
			var charger: Unit = engine.get_unit(card.owner_id)
			if charger != null:
				var landing: Vector2i = engine.charge_destination(charger, target)
				var before_charge: int = engine.nearest_enemy_path_distance(charger.pos)
				var after_charge: int = engine.nearest_enemy_path_distance(landing)
				if landing != charger.pos:
					score += 3
				if after_charge < before_charge:
					score += 6
				if after_charge <= 1:
					score += 4
		Ids.EFFECT_BRACE, Ids.EFFECT_FORTIFY:
			score += 2
		Ids.EFFECT_SPORE_MEND:
			var owner: Unit = engine.get_unit(card.owner_id)
			if owner != null and engine.board.get_tile(owner.pos) == Ids.Tile.SPORE and owner.hp < owner.max_hp:
				score += 6
			else:
				score -= 2
		Ids.EFFECT_CREEP, Ids.EFFECT_STATIC_STEP:
			score += 2
			var owner_move: Unit = engine.get_unit(card.owner_id)
			if owner_move != null:
				var before_dist: int = engine.nearest_enemy_path_distance(owner_move.pos)
				var after_dist: int = engine.nearest_enemy_path_distance(target)
				if after_dist < before_dist:
					score += 5
			if _tile_threatened(engine, target):
				score += 3
		_:
			score += 1
	if occupant != null and occupant.is_player() and card.effect != Ids.EFFECT_POLARITY_SWAP:
		score -= 3
	return score


static func _tile_threatened(engine: CombatEngine, tile: Vector2i) -> bool:
	for intent: Intent in engine.intents:
		if intent.target_tile == tile or intent.target_tiles.has(tile):
			return true
	return false
