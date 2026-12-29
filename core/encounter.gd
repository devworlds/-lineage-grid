class_name Encounter
extends RefCounted

var seed_value: int = 1
var depth: int = 0
var players: Array[Unit] = []
var enemies: Array[Unit] = []
var walls: Array[Vector2i] = []

const PLAYER_SLOTS: Array[Vector2i] = [
	Vector2i(1, 4),
	Vector2i(2, 4),
	Vector2i(3, 4),
]

const ENEMY_SLOTS: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(1, 0),
	Vector2i(2, 0),
	Vector2i(3, 0),
	Vector2i(4, 0),
	Vector2i(0, 1),
	Vector2i(4, 1),
]


static func generate(p_seed: int) -> Encounter:
	return generate_for_squad(p_seed, Catalog.starter_squad(), 0)


static func generate_for_squad(p_seed: int, squad: Array[Unit], p_depth: int) -> Encounter:
	var encounter: Encounter = Encounter.new()
	encounter.seed_value = p_seed
	encounter.depth = p_depth
	var rng: SeededRng = SeededRng.new(p_seed)
	var occupied: Dictionary = {}
	var slot_index: int = 0
	for member: Unit in squad:
		if not member.alive or member.hp <= 0:
			continue
		if slot_index >= PLAYER_SLOTS.size():
			break
		var placed: Unit = member.clone()
		placed.pos = PLAYER_SLOTS[slot_index]
		placed.alive = true
		encounter.players.append(placed)
		occupied[placed.pos] = true
		slot_index += 1
	var enemy_count: int = enemy_count_for_depth(p_depth)
	var archetypes: Array[String] = EnemyCatalog.archetypes()
	var i: int = 0
	while i < enemy_count and i < ENEMY_SLOTS.size():
		var slot: Vector2i = ENEMY_SLOTS[i]
		occupied[slot] = true
		var archetype: String = archetypes[i % archetypes.size()]
		encounter.enemies.append(EnemyCatalog.make_scaled_enemy(archetype, "enemy_%d" % i, slot, p_depth))
		i += 1
	var wall_count: int = rng.randi_range(2, 4)
	var candidates: Array[Vector2i] = []
	for pos: Vector2i in Grid.all_tiles():
		if occupied.has(pos):
			continue
		if pos.y == 0 or pos.y == 4:
			continue
		candidates.append(pos)
	var placed_walls: int = 0
	while placed_walls < wall_count and candidates.size() > 0:
		var pick: int = rng.pick_index(candidates.size())
		var wall: Vector2i = candidates[pick]
		candidates.remove_at(pick)
		encounter.walls.append(wall)
		placed_walls += 1
	_ensure_connected(encounter)
	return encounter


static func _ensure_connected(encounter: Encounter) -> void:
	while encounter.walls.size() > 0 and not _squad_can_reach_enemies(encounter):
		encounter.walls.remove_at(encounter.walls.size() - 1)


static func _squad_can_reach_enemies(encounter: Encounter) -> bool:
	if encounter.players.is_empty() or encounter.enemies.is_empty():
		return true
	var blocked: Dictionary = {}
	for wall: Vector2i in encounter.walls:
		blocked[wall] = true
	var start: Vector2i = encounter.players[0].pos
	var frontier: Array[Vector2i] = [start]
	var seen: Dictionary = {}
	seen[start] = true
	while frontier.size() > 0:
		var current: Vector2i = frontier.pop_front()
		for dir: Vector2i in Grid.DIRS4:
			var nxt: Vector2i = current + dir
			if seen.has(nxt) or not Grid.in_bounds(nxt) or blocked.has(nxt):
				continue
			seen[nxt] = true
			frontier.append(nxt)
	for enemy: Unit in encounter.enemies:
		if seen.has(enemy.pos):
			return true
		for dir: Vector2i in Grid.DIRS4:
			if seen.has(enemy.pos + dir):
				return true
	return false


static func enemy_count_for_depth(p_depth: int) -> int:
	var count: int = 3
	if p_depth >= 3:
		count += 1
	if p_depth >= 4:
		count += 1
	return count
