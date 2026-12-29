extends SceneTree

const RUN_COUNT: int = 40


func _initialize() -> void:
	var wins: int = 0
	var losses: int = 0
	var timeouts: int = 0
	var crashes: int = 0
	var total_battles: int = 0
	var min_battles: int = 999
	var max_battles: int = 0
	var seed_value: int = 1
	while seed_value <= RUN_COUNT:
		var run: RunState = RunState.new()
		run.start_run(seed_value)
		var summary: Dictionary = run.play_full_run()
		if bool(summary.get("crash", false)):
			crashes += 1
			printerr("RUN SIM crash seed=%d reason=%s" % [seed_value, str(summary.get("reason", ""))])
		elif bool(summary.get("timeout", false)):
			timeouts += 1
			losses += 1
		elif bool(summary.get("won", false)):
			wins += 1
		else:
			losses += 1
		var battles: int = int(summary.get("battles_won", 0))
		total_battles += battles
		if battles < min_battles:
			min_battles = battles
		if battles > max_battles:
			max_battles = battles
		seed_value += 1
	var avg_battles: float = float(total_battles) / float(RUN_COUNT)
	print("RUN SIM runs=%d wins=%d losses=%d timeouts=%d crashes=%d" % [RUN_COUNT, wins, losses, timeouts, crashes])
	print("RUN SIM battles_won min=%d max=%d avg=%.2f" % [min_battles, max_battles, avg_battles])
	if crashes > 0:
		quit(1)
		return
	if timeouts > 0:
		printerr("RUN SIM failed: %d runs exceeded battle caps" % timeouts)
		quit(1)
		return
	quit(0)
