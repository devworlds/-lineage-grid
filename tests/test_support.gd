class_name TestSupport
extends RefCounted

var failures: int = 0
var passes: int = 0
var current_suite: String = ""


func suite(name: String) -> void:
	current_suite = name
	print("SUITE %s" % name)


func check(condition: bool, message: String) -> void:
	if condition:
		passes += 1
	else:
		failures += 1
		printerr("FAIL [%s] %s" % [current_suite, message])


func eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (expected %s, got %s)" % [message, str(expected), str(actual)])


func make_engine(seed_value: int = 1) -> CombatEngine:
	var engine: CombatEngine = CombatEngine.new()
	var players: Array[Unit] = Catalog.starter_squad()
	var enemies: Array[Unit] = []
	enemies.append(EnemyCatalog.make_enemy(Ids.ENEMY_SKITTER, "enemy_0", Vector2i(1, 0)))
	enemies.append(EnemyCatalog.make_enemy(Ids.ENEMY_LANCER, "enemy_1", Vector2i(2, 0)))
	enemies.append(EnemyCatalog.make_enemy(Ids.ENEMY_CHARGER, "enemy_2", Vector2i(3, 0)))
	var walls: Array[Vector2i] = [Vector2i(0, 2), Vector2i(4, 2)]
	engine.start_encounter(seed_value, players, enemies, walls)
	return engine


func unit(engine: CombatEngine, unit_id: String) -> Unit:
	return engine.get_unit(unit_id)


func force_card_in_hand(engine: CombatEngine, card_id: String, owner_id: String) -> int:
	var i: int = 0
	while i < engine.deck.hand.size():
		var held: CardDef = engine.deck.hand[i]
		if held.id == card_id and held.owner_id == owner_id:
			return i
		i += 1
	var found: CardDef = _take_card(engine.deck.draw_pile, card_id, owner_id)
	if found == null:
		found = _take_card(engine.deck.discard_pile, card_id, owner_id)
	if found == null:
		return -1
	if engine.deck.hand.size() > 0:
		var displaced: CardDef = engine.deck.hand.pop_back()
		engine.deck.draw_pile.append(displaced)
	engine.deck.hand.append(found)
	return engine.deck.hand.size() - 1


func _take_card(pile: Array[CardDef], card_id: String, owner_id: String) -> CardDef:
	var i: int = 0
	while i < pile.size():
		var card: CardDef = pile[i]
		if card.id == card_id and card.owner_id == owner_id:
			pile.remove_at(i)
			return card
		i += 1
	return null


func clear_units_except(engine: CombatEngine, keep_ids: Array[String]) -> void:
	for unit_ref: Unit in engine.units:
		if not keep_ids.has(unit_ref.id):
			unit_ref.alive = false
			unit_ref.hp = 0
