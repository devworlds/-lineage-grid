class_name Catalog
extends RefCounted

static func make_starter_unit(bloodline_id: String, unit_id: String, pos: Vector2i) -> Unit:
	var unit: Unit = Unit.new()
	unit.id = unit_id
	unit.display_name = BloodlineCatalog.display_name(bloodline_id)
	unit.team = Ids.Team.PLAYER
	unit.bloodline_id = bloodline_id
	unit.max_hp = BloodlineCatalog.max_hp(bloodline_id)
	unit.hp = unit.max_hp
	unit.pos = pos
	unit.core_gene = BloodlineCatalog.core_gene(bloodline_id)
	unit.card_ids = CardCatalog.starter_card_ids(bloodline_id)
	unit.move_range = 2
	unit.generation = 0
	return unit


static func starter_squad() -> Array[Unit]:
	var squad: Array[Unit] = []
	squad.append(make_starter_unit(Ids.BLOODLINE_CARAPACE, "carapace_0", Vector2i(1, 4)))
	squad.append(make_starter_unit(Ids.BLOODLINE_SPORE, "spore_0", Vector2i(2, 4)))
	squad.append(make_starter_unit(Ids.BLOODLINE_VOLT, "volt_0", Vector2i(3, 4)))
	return squad


static func cards_for_unit(unit: Unit) -> Array[CardDef]:
	var cards: Array[CardDef] = []
	for card_id: String in unit.card_ids:
		var def: CardDef = CardCatalog.card_by_id(card_id)
		if def.id == "":
			continue
		cards.append(def.with_owner(unit.id))
	return cards


static func deck_for_squad(squad: Array[Unit]) -> Array[CardDef]:
	var cards: Array[CardDef] = []
	for unit: Unit in squad:
		cards.append_array(cards_for_unit(unit))
	return cards


static func apply_defect_stats(unit: Unit) -> void:
	if unit.bloodline_id == "":
		return
	var new_max: int = BloodlineCatalog.max_hp(unit.bloodline_id)
	if unit.has_defect(Ids.DEFECT_BRITTLE_MOLT):
		new_max = maxi(1, new_max - 2)
	var missing: int = unit.max_hp - unit.hp
	unit.max_hp = new_max
	unit.hp = clampi(new_max - missing, 0, new_max)
