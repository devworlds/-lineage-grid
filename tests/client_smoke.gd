extends SceneTree

const TestSupportScript := preload("res://tests/test_support.gd")


func _initialize() -> void:
	var t: TestSupport = TestSupportScript.new()
	t.suite("client_smoke")
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	t.check(packed != null, "main scene loads")
	if packed == null:
		_finish(t)
		return
	var main: Control = packed.instantiate() as Control
	t.check(main != null, "main scene instantiates")
	root.add_child(main)
	t.check(main.has_method("start_run_for_test"), "client exposes a test start hook")
	main.call("start_run_for_test", 4)
	var session: PlaySession = main.get("session") as PlaySession
	t.check(session != null, "client owns a play session")
	t.eq(session.screen, PlaySession.Screen.BATTLE, "client start opens battle")
	var playable: int = -1
	var i: int = 0
	while i < session.engine.hand().size():
		if session.engine.legal_targets(i).size() > 0:
			playable = i
			break
		i += 1
	t.check(playable >= 0, "client battle has a legal card")
	main.call("click_hand_for_test", playable)
	var targets: Array[Vector2i] = session.legal_targets()
	t.check(targets.size() > 0, "client selection highlights targets")
	main.call("click_tile_for_test", targets[0])
	t.check(session.engine.ap < session.engine.max_ap, "client play spends AP")
	main.call("end_turn_for_test")
	t.check(session.engine.turn >= 2 or session.screen != PlaySession.Screen.BATTLE, "client end turn resolves")

	main.call("start_run_for_test", 12)
	session = main.get("session") as PlaySession
	for enemy: Unit in session.engine.living_enemies():
		enemy.alive = false
		enemy.hp = 0
	session.engine.battle_over = true
	session.engine.player_won = true
	session._after_engine_change()
	main.call("_refresh")
	t.check(
		session.screen == PlaySession.Screen.AFTERMATH or session.screen == PlaySession.Screen.RESULT,
		"client can leave battle for aftermath or result"
	)
	_finish(t)


func _finish(t: TestSupport) -> void:
	print("CLIENT_SMOKE passes=%d failures=%d" % [t.passes, t.failures])
	if t.failures > 0:
		quit(1)
		return
	quit(0)
