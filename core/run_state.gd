class_name RunState
extends RefCounted

const ENCOUNTER_COUNT: int = 5
const REST_HEAL: int = 5
const MUTATION_CHANCE: float = 0.30
const MAX_BATTLE_TURNS: int = 40
const MAX_BATTLE_PLAYS: int = 400

var seed_value: int = 1
var rng: SeededRng = SeededRng.new(1)
var squad: Array[Unit] = []
var encounter_index: int = 0
var battles_won: int = 0
var run_over: bool = false
var run_won: bool = false
var next_unit_serial: int = 1
var events: Array[String] = []


func start_run(p_seed: int) -> void:
	seed_value = p_seed
	rng = SeededRng.new(p_seed)
	squad = Catalog.starter_squad()
	encounter_index = 0
	battles_won = 0
	run_over = false
	run_won = false
	next_unit_serial = 1
	events.clear()
	_log("run_start:%d" % p_seed)


func living_squad() -> Array[Unit]:
	var living: Array[Unit] = []
	for unit: Unit in squad:
		if unit.alive and unit.hp > 0:
			living.append(unit)
	return living


func encounter_seed() -> int:
	return seed_value * 1009 + encounter_index + 17


func build_encounter() -> Encounter:
	return Encounter.generate_for_squad(encounter_seed(), living_squad(), encounter_index)


func start_current_battle(engine: CombatEngine) -> void:
	var encounter: Encounter = build_encounter()
	engine.start_encounter(encounter_seed(), encounter.players, encounter.enemies, encounter.walls)
	_log("battle_start:%d" % encounter_index)


func apply_battle_result(engine: CombatEngine) -> void:
	if run_over:
		return
	_sync_squad_from_engine(engine)
	if not engine.player_won or living_squad().is_empty():
		run_over = true
		run_won = false
		_log("run_loss:%d" % encounter_index)
		return
	battles_won += 1
	_grant_mutations()
	_rest_squad()
	_replace_fallen()
	encounter_index += 1
	_log("battle_won:%d" % battles_won)
	if encounter_index >= ENCOUNTER_COUNT:
		run_over = true
		run_won = true
		_log("run_win")


func play_current_battle() -> Dictionary:
	var outcome: Dictionary = {}
	outcome["crash"] = false
	outcome["timeout"] = false
	outcome["won"] = false
	outcome["turns"] = 0
	outcome["reason"] = ""
	if run_over:
		outcome["reason"] = "run_over"
		return outcome
	var engine: CombatEngine = CombatEngine.new()
	start_current_battle(engine)
	var plays: int = 0
	while not engine.battle_over and engine.turn <= MAX_BATTLE_TURNS and plays < MAX_BATTLE_PLAYS:
		if not engine.player_turn_active:
			outcome["crash"] = true
			outcome["reason"] = "player turn inactive before battle end"
			outcome["turns"] = engine.turn
			return outcome
		var before_turn: int = engine.turn
		BattleAI.take_turn(engine)
		plays += 1
		if engine.turn == before_turn and not engine.battle_over and engine.player_turn_active:
			outcome["crash"] = true
			outcome["reason"] = "no progress"
			outcome["turns"] = engine.turn
			return outcome
	outcome["turns"] = engine.turn
	outcome["won"] = engine.player_won
	if not engine.battle_over:
		outcome["timeout"] = true
		outcome["reason"] = "turn or play cap"
		run_over = true
		run_won = false
		return outcome
	apply_battle_result(engine)
	return outcome


func play_full_run() -> Dictionary:
	var summary: Dictionary = {}
	summary["crash"] = false
	summary["timeout"] = false
	summary["won"] = false
	summary["battles_won"] = 0
	summary["reason"] = ""
	while not run_over:
		var battle: Dictionary = play_current_battle()
		if bool(battle.get("crash", false)):
			summary["crash"] = true
			summary["reason"] = str(battle.get("reason", "crash"))
			summary["battles_won"] = battles_won
			return summary
		if bool(battle.get("timeout", false)):
			summary["timeout"] = true
			summary["reason"] = str(battle.get("reason", "timeout"))
			summary["battles_won"] = battles_won
			return summary
	summary["won"] = run_won
	summary["battles_won"] = battles_won
	return summary


func _sync_squad_from_engine(engine: CombatEngine) -> void:
	for member: Unit in squad:
		var fought: Unit = engine.get_unit(member.id)
		if fought == null:
			member.alive = false
			member.hp = 0
			continue
		member.hp = fought.hp
		member.max_hp = fought.max_hp
		member.alive = fought.alive and fought.hp > 0
		member.shield = 0
		member.mutations = fought.mutations.duplicate()
		member.defects = fought.defects.duplicate()
		if not member.alive:
			member.hp = 0
			_log("fallen:%s" % member.id)


func _grant_mutations() -> void:
	for unit: Unit in living_squad():
		var mutation_id: String = BloodlineCatalog.signature_mutation(unit.bloodline_id)
		if mutation_id == "":
			continue
		if unit.has_mutation(mutation_id):
			continue
		if rng.chance(MUTATION_CHANCE):
			unit.mutations.append(mutation_id)
			_log("mutation:%s:%s" % [unit.id, mutation_id])


func _rest_squad() -> void:
	for unit: Unit in living_squad():
		unit.hp = mini(unit.max_hp, unit.hp + REST_HEAL)


func _replace_fallen() -> void:
	var rebuilt: Array[Unit] = []
	for unit: Unit in squad:
		if unit.alive and unit.hp > 0:
			rebuilt.append(unit)
			continue
		var replacement: Unit = _make_replacement()
		rebuilt.append(replacement)
		_log("replace:%s:%s" % [unit.id, replacement.id])
	squad = rebuilt


func _make_replacement() -> Unit:
	var survivors: Array[Unit] = living_squad()
	if survivors.size() >= 2:
		var parents: Array[Unit] = _choose_parents(survivors)
		var child_id: String = "offspring_%d" % next_unit_serial
		next_unit_serial += 1
		return Breeding.breed(parents[0], parents[1], rng, child_id)
	var bloodlines: Array[String] = BloodlineCatalog.starter_bloodlines()
	var bloodline_id: String = bloodlines[rng.pick_index(bloodlines.size())]
	var recruit_id: String = "recruit_%d" % next_unit_serial
	next_unit_serial += 1
	return Catalog.make_starter_unit(bloodline_id, recruit_id, Vector2i.ZERO)


func _choose_parents(survivors: Array[Unit]) -> Array[Unit]:
	var best_a: Unit = survivors[0]
	var best_b: Unit = survivors[1]
	var best_chance: float = Kinship.inbreeding_chance(best_a, best_b)
	var i: int = 0
	while i < survivors.size():
		var j: int = i + 1
		while j < survivors.size():
			var chance: float = Kinship.inbreeding_chance(survivors[i], survivors[j])
			if chance < best_chance:
				best_a = survivors[i]
				best_b = survivors[j]
				best_chance = chance
			j += 1
		i += 1
	var chosen: Array[Unit] = [best_a, best_b]
	return chosen


func _log(message: String) -> void:
	events.append(message)
