extends SceneTree

const BATTLE_COUNT: int = 100
const MAX_TURNS: int = 40
const MAX_TOTAL_PLAYS: int = 400


func _initialize() -> void:
	var wins: int = 0
	var losses: int = 0
	var timeouts: int = 0
	var total_turns: int = 0
	var min_turns: int = 999
	var max_turns_seen: int = 0
	var crashes: int = 0
	var seed_value: int = 1
	while seed_value <= BATTLE_COUNT:
		var outcome: Dictionary = _run_battle(seed_value)
		if bool(outcome.get("crash", false)):
			crashes += 1
			printerr("SIM crash seed=%d reason=%s" % [seed_value, str(outcome.get("reason", ""))])
		elif bool(outcome.get("timeout", false)):
			timeouts += 1
			losses += 1
		elif bool(outcome.get("won", false)):
			wins += 1
		else:
			losses += 1
		var turns: int = int(outcome.get("turns", 0))
		total_turns += turns
		if turns < min_turns:
			min_turns = turns
		if turns > max_turns_seen:
			max_turns_seen = turns
		seed_value += 1
	var avg_turns: float = 0.0
	if BATTLE_COUNT > 0:
		avg_turns = float(total_turns) / float(BATTLE_COUNT)
	print("SIM battles=%d wins=%d losses=%d timeouts=%d crashes=%d" % [BATTLE_COUNT, wins, losses, timeouts, crashes])
	print("SIM turns min=%d max=%d avg=%.2f" % [min_turns, max_turns_seen, avg_turns])
	if crashes > 0:
		quit(1)
		return
	if timeouts > 0:
		printerr("SIM failed: %d battles exceeded turn/play caps" % timeouts)
		quit(1)
		return
	quit(0)


func _run_battle(seed_value: int) -> Dictionary:
	var outcome: Dictionary = {}
	outcome["crash"] = false
	outcome["timeout"] = false
	outcome["won"] = false
	outcome["turns"] = 0
	outcome["reason"] = ""
	var engine: CombatEngine = CombatEngine.new()
	engine.start_seeded_battle(seed_value)
	var plays: int = 0
	while not engine.battle_over and engine.turn <= MAX_TURNS and plays < MAX_TOTAL_PLAYS:
		if not engine.player_turn_active:
			outcome["crash"] = true
			outcome["reason"] = "player turn inactive before battle end"
			outcome["turns"] = engine.turn
			return outcome
		var before_turn: int = engine.turn
		var before_hand: int = engine.hand().size()
		BattleAI.take_turn(engine)
		plays += 1
		if engine.turn == before_turn and not engine.battle_over and engine.hand().size() == before_hand and engine.player_turn_active:
			outcome["crash"] = true
			outcome["reason"] = "no progress"
			outcome["turns"] = engine.turn
			return outcome
	outcome["turns"] = engine.turn
	outcome["won"] = engine.player_won
	if not engine.battle_over:
		outcome["timeout"] = true
		outcome["reason"] = "turn or play cap"
	return outcome
