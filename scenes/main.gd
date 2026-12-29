extends Control

const TILE_SIZE: int = 92
const COLOR_BG: Color = Color("121820")
const COLOR_TEXT: Color = Color("e8eef5")
const COLOR_MUTED: Color = Color("9aabbd")
const COLOR_ACCENT: Color = Color("7dcea0")
const COLOR_THREAT: Color = Color("c0392b")
const COLOR_LEGAL: Color = Color("f4d03f")
const COLOR_WALL: Color = Color("4a5562")
const COLOR_SPORE: Color = Color("1e7a46")
const COLOR_ELEC: Color = Color("b7950b")
const COLOR_PIT: Color = Color("1a1020")
const COLOR_TILE: Color = Color("243140")

var session: PlaySession = PlaySession.new()
var seed_box: LineEdit
var title_panel: Control
var battle_panel: Control
var aftermath_panel: Control
var result_panel: Control
var status_label: Label
var hud_label: Label
var squad_label: Label
var intent_label: Label
var log_label: Label
var aftermath_label: Label
var result_label: Label
var undo_button: Button
var tile_buttons: Array[Button] = []
var hand_row: HBoxContainer
var battle_built: bool = false


func _ready() -> void:
	_ensure_built()
	_refresh()


func start_run_for_test(p_seed: int) -> void:
	_ensure_built()
	session.start_run(p_seed)
	_refresh()


func click_hand_for_test(hand_index: int) -> void:
	_ensure_built()
	session.click_hand(hand_index)
	_refresh()


func click_tile_for_test(pos: Vector2i) -> void:
	_ensure_built()
	session.click_tile(pos)
	_refresh()


func end_turn_for_test() -> void:
	_ensure_built()
	session.end_turn()
	_refresh()


func _ensure_built() -> void:
	if title_panel != null:
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_shell()


func _build_shell() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = COLOR_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	title_panel = _make_title()
	add_child(title_panel)
	battle_panel = _make_battle()
	add_child(battle_panel)
	aftermath_panel = _make_aftermath()
	add_child(aftermath_panel)
	result_panel = _make_result()
	add_child(result_panel)


func _make_title() -> Control:
	var panel: VBoxContainer = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 16)

	var title: Label = _label("Lineage Grid", 42, COLOR_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var subtitle: Label = _label("5x5 tactics, inherited cards, and a five-encounter run.", 18, COLOR_MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subtitle)

	var seed_row: HBoxContainer = HBoxContainer.new()
	seed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seed_row.add_theme_constant_override("separation", 12)
	seed_row.add_child(_label("Seed", 18, COLOR_TEXT))
	seed_box = LineEdit.new()
	seed_box.text = "1"
	seed_box.custom_minimum_size = Vector2(140, 36)
	seed_row.add_child(seed_box)
	panel.add_child(seed_row)

	var start_button: Button = Button.new()
	start_button.text = "Start Run"
	start_button.custom_minimum_size = Vector2(180, 42)
	start_button.pressed.connect(_on_start_pressed)
	var start_wrap: CenterContainer = CenterContainer.new()
	start_wrap.add_child(start_button)
	panel.add_child(start_wrap)
	return panel


func _make_battle() -> Control:
	var root: MarginContainer = MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 20)
	root.add_theme_constant_override("margin_right", 20)
	root.add_theme_constant_override("margin_top", 16)
	root.add_theme_constant_override("margin_bottom", 16)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	root.add_child(columns)

	var board_col: VBoxContainer = VBoxContainer.new()
	board_col.custom_minimum_size = Vector2(700, 0)
	board_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_col.add_theme_constant_override("separation", 8)
	columns.add_child(board_col)
	hud_label = _label("", 18, COLOR_TEXT)
	board_col.add_child(hud_label)

	var grid: GridContainer = GridContainer.new()
	grid.columns = Grid.SIZE
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	board_col.add_child(grid)
	tile_buttons.clear()
	var y: int = 0
	while y < Grid.SIZE:
		var x: int = 0
		while x < Grid.SIZE:
			var tile_button: Button = Button.new()
			tile_button.custom_minimum_size = Vector2(TILE_SIZE, TILE_SIZE)
			tile_button.clip_text = true
			var pos: Vector2i = Vector2i(x, y)
			tile_button.pressed.connect(_on_tile_pressed.bind(pos))
			grid.add_child(tile_button)
			tile_buttons.append(tile_button)
			x += 1
		y += 1

	hand_row = HBoxContainer.new()
	hand_row.custom_minimum_size = Vector2(700, 96)
	hand_row.add_theme_constant_override("separation", 8)
	board_col.add_child(hand_row)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	var end_button: Button = Button.new()
	end_button.text = "End Turn"
	end_button.pressed.connect(_on_end_turn_pressed)
	actions.add_child(end_button)
	undo_button = Button.new()
	undo_button.text = "Undo once"
	undo_button.pressed.connect(_on_undo_pressed)
	actions.add_child(undo_button)
	board_col.add_child(actions)

	status_label = _label("", 16, COLOR_ACCENT)
	board_col.add_child(status_label)

	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size = Vector2(340, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	columns.add_child(side)
	side.add_child(_label("Squad", 20, COLOR_ACCENT))
	squad_label = _label("", 15, COLOR_TEXT)
	squad_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(squad_label)
	side.add_child(_label("Intents", 20, COLOR_ACCENT))
	intent_label = _label("", 15, COLOR_TEXT)
	intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(intent_label)
	side.add_child(_label("Log", 20, COLOR_ACCENT))
	log_label = _label("", 14, COLOR_MUTED)
	log_label.custom_minimum_size = Vector2(320, 220)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(log_label)
	battle_built = true
	return root


func _make_aftermath() -> Control:
	var panel: VBoxContainer = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 14)
	var title: Label = _label("Aftermath", 36, COLOR_ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	aftermath_label = _label("", 18, COLOR_TEXT)
	aftermath_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(aftermath_label)
	var continue_button: Button = Button.new()
	continue_button.text = "Continue"
	continue_button.custom_minimum_size = Vector2(180, 42)
	continue_button.pressed.connect(_on_continue_pressed)
	var wrap: CenterContainer = CenterContainer.new()
	wrap.add_child(continue_button)
	panel.add_child(wrap)
	return panel


func _make_result() -> Control:
	var panel: VBoxContainer = VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 14)
	result_label = _label("", 28, COLOR_ACCENT)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(result_label)
	var again: Button = Button.new()
	again.text = "New Run"
	again.custom_minimum_size = Vector2(180, 42)
	again.pressed.connect(_on_new_run_pressed)
	var wrap: CenterContainer = CenterContainer.new()
	wrap.add_child(again)
	panel.add_child(wrap)
	return panel


func _refresh() -> void:
	if title_panel == null:
		return
	title_panel.visible = session.screen == PlaySession.Screen.TITLE
	battle_panel.visible = session.screen == PlaySession.Screen.BATTLE
	aftermath_panel.visible = session.screen == PlaySession.Screen.AFTERMATH
	result_panel.visible = session.screen == PlaySession.Screen.RESULT
	if session.screen == PlaySession.Screen.BATTLE:
		_refresh_battle()
	elif session.screen == PlaySession.Screen.AFTERMATH:
		aftermath_label.text = _join_lines(session.aftermath_lines)
	elif session.screen == PlaySession.Screen.RESULT:
		result_label.text = session.status_text


func _refresh_battle() -> void:
	if not battle_built:
		return
	hud_label.text = "Encounter %d/%d    Turn %d    AP %d/%d" % [
		session.run.encounter_index + 1,
		RunState.ENCOUNTER_COUNT,
		session.engine.turn,
		session.engine.ap,
		session.engine.max_ap,
	]
	status_label.text = session.status_text
	undo_button.disabled = not session.can_undo()
	if undo_button.disabled:
		undo_button.modulate = Color(0.55, 0.55, 0.55)
	else:
		undo_button.modulate = Color(1, 1, 1)
	_refresh_tiles()
	_refresh_hand()
	_refresh_side()


func _refresh_tiles() -> void:
	var legal: Array[Vector2i] = session.legal_targets()
	var threatened: Array[Vector2i] = session.threatened_tiles()
	var i: int = 0
	while i < tile_buttons.size():
		var pos: Vector2i = Vector2i(i % Grid.SIZE, i / Grid.SIZE)
		var button: Button = tile_buttons[i]
		button.text = _tile_text(pos)
		var is_legal: bool = legal.has(pos)
		var is_threatened: bool = threatened.has(pos)
		_paint_tile(button, _tile_color(pos, legal), is_legal, is_threatened)
		i += 1


func _refresh_hand() -> void:
	for child: Node in hand_row.get_children():
		hand_row.remove_child(child)
		child.queue_free()
	var hand: Array[CardDef] = session.engine.hand()
	var i: int = 0
	while i < hand.size():
		var card: CardDef = hand[i]
		var owner: Unit = session.engine.get_unit(card.owner_id)
		var owner_name: String = card.owner_id
		if owner != null:
			owner_name = owner.display_name
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(132, 92)
		button.text = "%s\n%s\n%d AP" % [card.name, owner_name, card.ap_cost]
		button.tooltip_text = card.description
		var owner_alive: bool = owner != null and owner.alive
		if not owner_alive:
			button.disabled = true
			_paint_button(button, Color("3a3030"), false)
		elif i == session.selected_hand_index:
			_paint_button(button, COLOR_LEGAL, true)
		elif card.ap_cost > session.engine.ap:
			_paint_button(button, Color("2a3340"), false)
		else:
			_paint_button(button, Color("243140"), false)
		button.pressed.connect(_on_hand_pressed.bind(i))
		hand_row.add_child(button)
		i += 1


func _refresh_side() -> void:
	var squad_lines: PackedStringArray = PackedStringArray()
	for unit: Unit in session.engine.units:
		if not unit.is_player():
			continue
		var state: String = "down"
		if unit.alive:
			state = "%d/%d" % [unit.hp, unit.max_hp]
		var extras: String = ""
		if unit.mutations.size() > 0:
			extras += "  mut"
		if unit.defects.size() > 0:
			extras += "  defect"
		squad_lines.append("%s  %s%s" % [unit.display_name, state, extras])
	squad_label.text = "\n".join(squad_lines)

	var intent_lines: PackedStringArray = PackedStringArray()
	for intent: Intent in session.engine.intents:
		var enemy: Unit = session.engine.get_unit(intent.enemy_id)
		var enemy_name: String = intent.enemy_id
		if enemy != null:
			enemy_name = enemy.display_name
		intent_lines.append("%s  %s  %d dmg" % [enemy_name, intent.label, intent.damage])
	if intent_lines.is_empty():
		intent_label.text = "No telegraphs."
	else:
		intent_label.text = "\n".join(intent_lines)

	if session.battle_log.is_empty():
		log_label.text = "No combat events yet."
	else:
		log_label.text = _join_lines(_recent_log(session.battle_log, 14))


func _tile_text(pos: Vector2i) -> String:
	var tile: int = session.engine.board.get_tile(pos)
	var unit: Unit = session.engine.unit_at(pos)
	var header: String = _tile_name(tile)
	if unit == null:
		return header
	if header == "":
		return "%s\n%d" % [unit.display_name, unit.hp]
	return "%s\n%d\n%s" % [unit.display_name, unit.hp, header]


func _tile_name(tile: int) -> String:
	match tile:
		Ids.Tile.WALL:
			return "Wall"
		Ids.Tile.SPORE:
			return "spores"
		Ids.Tile.ELECTRIFIED:
			return "Volt"
		Ids.Tile.PIT:
			return "Pit"
		_:
			return ""


func _tile_color(pos: Vector2i, legal: Array[Vector2i]) -> Color:
	if legal.has(pos):
		return COLOR_LEGAL
	var unit: Unit = session.engine.unit_at(pos)
	if unit != null and unit.is_player():
		return _bloodline_color(unit.bloodline_id)
	if unit != null and unit.is_enemy():
		return Color("e07a5f")
	match session.engine.board.get_tile(pos):
		Ids.Tile.WALL:
			return COLOR_WALL
		Ids.Tile.SPORE:
			return COLOR_SPORE
		Ids.Tile.ELECTRIFIED:
			return COLOR_ELEC
		Ids.Tile.PIT:
			return COLOR_PIT
		_:
			return COLOR_TILE


func _bloodline_color(bloodline_id: String) -> Color:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return Color("d35400")
		Ids.BLOODLINE_SPORE:
			return Color("27ae60")
		Ids.BLOODLINE_VOLT:
			return Color("3498db")
		_:
			return COLOR_ACCENT


func _recent_log(lines: Array[String], count: int) -> Array[String]:
	var recent: Array[String] = []
	var start: int = maxi(0, lines.size() - count)
	var i: int = start
	while i < lines.size():
		recent.append(lines[i])
		i += 1
	return recent


func _join_lines(lines: Array[String]) -> String:
	var packed: PackedStringArray = PackedStringArray()
	for line: String in lines:
		packed.append(line)
	return "\n".join(packed)


func _paint_tile(button: Button, color: Color, legal: bool, threatened: bool) -> void:
	var border: Color = Color("fff4c2")
	var emphasize: bool = legal
	if threatened and not legal:
		border = COLOR_THREAT
		emphasize = false
	_paint_button_with_border(button, color, emphasize, border if legal or threatened else Color(0, 0, 0, 0), 3 if legal or threatened else 0)


func _paint_button(button: Button, color: Color, emphasize: bool) -> void:
	_paint_button_with_border(button, color, emphasize, Color("fff4c2") if emphasize else Color(0, 0, 0, 0), 3 if emphasize else 0)


func _paint_button_with_border(button: Button, color: Color, emphasize: bool, border: Color, border_width: int) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(6)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	style.border_width_left = border_width
	style.border_width_right = border_width
	style.border_width_top = border_width
	style.border_width_bottom = border_width
	style.border_color = border
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("disabled", style)
	button.add_theme_color_override("font_color", Color("10151c") if emphasize else COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color("10151c") if emphasize else COLOR_TEXT)
	button.add_theme_color_override("font_pressed_color", Color("10151c") if emphasize else COLOR_TEXT)


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_start_pressed() -> void:
	var parsed: int = int(seed_box.text)
	if parsed == 0 and seed_box.text.strip_edges() != "0":
		parsed = 1
	session.start_run(parsed)
	_refresh()


func _on_hand_pressed(hand_index: int) -> void:
	session.click_hand(hand_index)
	_refresh()


func _on_tile_pressed(pos: Vector2i) -> void:
	session.click_tile(pos)
	_refresh()


func _on_end_turn_pressed() -> void:
	session.end_turn()
	_refresh()


func _on_undo_pressed() -> void:
	session.undo()
	_refresh()


func _on_continue_pressed() -> void:
	session.continue_run()
	_refresh()


func _on_new_run_pressed() -> void:
	session = PlaySession.new()
	_refresh()
