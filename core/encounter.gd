class_name Encounter
extends RefCounted

var seed_value: int = 1
var players: Array[Unit] = []
var enemies: Array[Unit] = []
var walls: Array[Vector2i] = []


static func generate(p_seed: int) -> Encounter:
	var encounter: Encounter = Encounter.new()
	encounter.seed_value = p_seed
	var rng: SeededRng = SeededRng.new(p_seed)
	encounter.players = Catalog.starter_squad()
	var occupied: Dictionary = {}
	for player: Unit in encounter.players:
		occupied[player.pos] = true
	var enemy_slots: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(1, 0),
		Vector2i(2, 0),
		Vector2i(3, 0),
		Vector2i(4, 0),
		Vector2i(0, 1),
		Vector2i(4, 1),
	]
	var archetypes: Array[String] = EnemyCatalog.archetypes()
	var enemy_count: int = 3
	var i: int = 0
	while i < enemy_count:
		var slot: Vector2i = enemy_slots[i]
		occupied[slot] = true
		var archetype: String = archetypes[i % archetypes.size()]
		encounter.enemies.append(EnemyCatalog.make_enemy(archetype, "enemy_%d" % i, slot))
		i += 1
	var wall_count: int = rng.randi_range(2, 4)
	var candidates: Array[Vector2i] = []
	for pos: Vector2i in Grid.all_tiles():
		if occupied.has(pos):
			continue
		if pos.y == 0 or pos.y == 4:
			continue
		candidates.append(pos)
	var placed: int = 0
	while placed < wall_count and candidates.size() > 0:
		var pick: int = rng.pick_index(candidates.size())
		var wall: Vector2i = candidates[pick]
		candidates.remove_at(pick)
		encounter.walls.append(wall)
		placed += 1
	return encounter
