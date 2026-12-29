class_name PlaySession
extends RefCounted

enum Screen { TITLE, BATTLE, AFTERMATH, RESULT }

var screen: int = Screen.TITLE
var run: RunState = RunState.new()
var engine: CombatEngine = CombatEngine.new()
var selected_hand_index: int = -1
var status_text: String = "Start a seeded run."
var last_events: Array[String] = []
var battle_log: Array[String] = []
var aftermath_lines: Array[String] = []


func start_run(p_seed: int) -> void:
	run = RunState.new()
	run.start_run(p_seed)
	selected_hand_index = -1
	last_events.clear()
	battle_log.clear()
	aftermath_lines.clear()
	_begin_battle()


func selected_card() -> CardDef:
	if selected_hand_index < 0 or selected_hand_index >= engine.hand().size():
		return null
	return engine.hand()[selected_hand_index]


func legal_targets() -> Array[Vector2i]:
	if screen != Screen.BATTLE or selected_hand_index < 0:
		var empty: Array[Vector2i] = []
		return empty
	return engine.legal_targets(selected_hand_index)


func click_hand(hand_index: int) -> void:
	if screen != Screen.BATTLE or engine.battle_over:
		return
	if hand_index < 0 or hand_index >= engine.hand().size():
		status_text = "That card is not in hand."
		return
	var card: CardDef = engine.hand()[hand_index]
	var owner: Unit = engine.get_unit(card.owner_id)
	if owner == null or not owner.alive:
		status_text = "%s cannot act." % card.name
		selected_hand_index = -1
		return
	if card.ap_cost > engine.ap:
		status_text = "Not enough AP for %s." % card.name
		selected_hand_index = -1
		return
	if engine.legal_targets(hand_index).is_empty():
		status_text = "No legal targets for %s." % card.name
		selected_hand_index = -1
		return
	if selected_hand_index == hand_index and _is_self_target(card):
		_play_selected(owner.pos)
		return
	selected_hand_index = hand_index
	if _is_self_target(card):
		status_text = "Click %s again, or click its tile, to play %s." % [card.name, card.name]
	else:
		status_text = "Choose a highlighted tile for %s." % card.name


func click_tile(pos: Vector2i) -> void:
	if screen != Screen.BATTLE or engine.battle_over:
		return
	if selected_hand_index < 0:
		var occupant: Unit = engine.unit_at(pos)
		if occupant == null:
			status_text = "Select a card, then a highlighted tile."
		else:
			status_text = _unit_summary(occupant)
		return
	_play_selected(pos)


func end_turn() -> void:
	if screen != Screen.BATTLE or engine.battle_over or not engine.player_turn_active:
		return
	selected_hand_index = -1
	engine.end_turn()
	last_events = engine.events.duplicate()
	_append_log(last_events)
	status_text = "Enemy intents resolved."
	_after_engine_change()


func undo() -> void:
	if screen != Screen.BATTLE:
		return
	if not engine.undo():
		status_text = "Undo is not available."
		return
	selected_hand_index = -1
	last_events = engine.events.duplicate()
	_append_log(last_events)
	status_text = "Turn rewound."


func continue_run() -> void:
	if screen != Screen.AFTERMATH:
		return
	if run.run_over:
		screen = Screen.RESULT
		status_text = _result_text()
		return
	_begin_battle()


func can_undo() -> bool:
	return screen == Screen.BATTLE and engine.can_undo()


func threatened_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if screen != Screen.BATTLE:
		return tiles
	for intent: Intent in engine.intents:
		if intent.target_tiles.size() > 0:
			for tile: Vector2i in intent.target_tiles:
				if not tiles.has(tile):
					tiles.append(tile)
		elif Grid.in_bounds(intent.target_tile) and not tiles.has(intent.target_tile):
			tiles.append(intent.target_tile)
	return tiles


func _begin_battle() -> void:
	engine = CombatEngine.new()
	run.start_current_battle(engine)
	selected_hand_index = -1
	last_events.clear()
	battle_log.clear()
	screen = Screen.BATTLE
	status_text = "Encounter %d of %d. Select a card." % [run.encounter_index + 1, RunState.ENCOUNTER_COUNT]


func _play_selected(target: Vector2i) -> void:
	var result: PlayResult = engine.play_card(selected_hand_index, target)
	if not result.ok:
		status_text = "Cannot play: %s." % result.reason
		return
	selected_hand_index = -1
	last_events = result.events.duplicate()
	_append_log(last_events)
	status_text = "Card resolved."
	_after_engine_change()


func _after_engine_change() -> void:
	if not engine.battle_over:
		return
	var before_events: int = run.events.size()
	run.apply_battle_result(engine)
	aftermath_lines = _collect_aftermath(before_events)
	selected_hand_index = -1
	if run.run_over:
		screen = Screen.RESULT
		status_text = _result_text()
		return
	screen = Screen.AFTERMATH
	status_text = "Battle won. Review the squad, then continue."


func _collect_aftermath(before_events: int) -> Array[String]:
	var lines: Array[String] = []
	var i: int = before_events
	while i < run.events.size():
		lines.append(run.events[i])
		i += 1
	for unit: Unit in run.squad:
		lines.append("%s  %d/%d HP" % [unit.display_name, unit.hp, unit.max_hp])
	return lines


func _append_log(lines: Array[String]) -> void:
	for line: String in lines:
		battle_log.append(line)


func _result_text() -> String:
	if run.run_won:
		return "Run complete. All %d encounters cleared." % RunState.ENCOUNTER_COUNT
	return "Run failed after %d wins." % run.battles_won


func _is_self_target(card: CardDef) -> bool:
	return card.target_kind == Ids.TargetKind.SELF or card.target_kind == Ids.TargetKind.NONE


func _unit_summary(unit: Unit) -> String:
	var team_name: String = "Enemy"
	if unit.is_player():
		team_name = unit.display_name
	return "%s  %d/%d HP  shield %d" % [team_name, unit.hp, unit.max_hp, unit.shield]
