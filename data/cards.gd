class_name CardCatalog
extends RefCounted

static func _card(
	p_id: String,
	p_name: String,
	p_bloodline: String,
	p_cost: int,
	p_effect: String,
	p_target: int,
	p_range: int,
	p_description: String
) -> CardDef:
	var card: CardDef = CardDef.new()
	card.id = p_id
	card.name = p_name
	card.bloodline_id = p_bloodline
	card.ap_cost = p_cost
	card.effect = p_effect
	card.target_kind = p_target
	card.range_tiles = p_range
	card.description = p_description
	return card


static func carapace_cards() -> Array[CardDef]:
	var cards: Array[CardDef] = []
	cards.append(_card("ram", "Ram", Ids.BLOODLINE_CARAPACE, 1, Ids.EFFECT_RAM, Ids.TargetKind.ENEMY, 2, "Move 1, push target 2, +3 collision bonus."))
	cards.append(_card("brace", "Brace", Ids.BLOODLINE_CARAPACE, 1, Ids.EFFECT_BRACE, Ids.TargetKind.SELF, 0, "+5 Shield, anchor vs knockback this turn."))
	cards.append(_card("quake_step", "Quake Step", Ids.BLOODLINE_CARAPACE, 2, Ids.EFFECT_QUAKE_STEP, Ids.TargetKind.SELF, 0, "Push all adjacent units 1 tile away."))
	cards.append(_card("shield_bash", "Shield Bash", Ids.BLOODLINE_CARAPACE, 1, Ids.EFFECT_SHIELD_BASH, Ids.TargetKind.ENEMY, 1, "Deal 3 damage to an adjacent enemy and push 1."))
	cards.append(_card("fortify", "Fortify", Ids.BLOODLINE_CARAPACE, 1, Ids.EFFECT_FORTIFY, Ids.TargetKind.SELF, 0, "Gain +3 Shield."))
	cards.append(_card("iron_charge", "Iron Charge", Ids.BLOODLINE_CARAPACE, 2, Ids.EFFECT_IRON_CHARGE, Ids.TargetKind.DIRECTION, 2, "Move up to 2 and push the first enemy hit 1."))
	return cards


static func spore_cards() -> Array[CardDef]:
	var cards: Array[CardDef] = []
	cards.append(_card("seed_pod", "Seed Pod", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_SEED_POD, Ids.TargetKind.TILE, 2, "Place a Spore tile within range 2. Enemies entering take 3 damage."))
	cards.append(_card("detonate", "Detonate", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_DETONATE, Ids.TargetKind.SELF, 0, "Trigger all Spore tiles for 4 AoE damage."))
	cards.append(_card("pull_tendril", "Pull Tendril", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_PULL_TENDRIL, Ids.TargetKind.ENEMY, 3, "Pull target up to 2 tiles toward this unit."))
	cards.append(_card("bloom", "Bloom", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_BLOOM, Ids.TargetKind.TILE, 1, "Place Spore on this tile and an adjacent tile."))
	cards.append(_card("creep", "Creep", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_CREEP, Ids.TargetKind.TILE, 2, "Move up to 2 and leave Spore on the starting tile."))
	cards.append(_card("spore_mend", "Spore Mend", Ids.BLOODLINE_SPORE, 1, Ids.EFFECT_SPORE_MEND, Ids.TargetKind.SELF, 0, "If standing on Spore, heal 3."))
	return cards


static func volt_cards() -> Array[CardDef]:
	var cards: Array[CardDef] = []
	cards.append(_card("blink_dash", "Blink Dash", Ids.BLOODLINE_VOLT, 1, Ids.EFFECT_BLINK_DASH, Ids.TargetKind.TILE, 2, "Teleport 2 tiles in a straight line; deal 3 damage to units passed."))
	cards.append(_card("coil_shot", "Coil Shot", Ids.BLOODLINE_VOLT, 1, Ids.EFFECT_COIL_SHOT, Ids.TargetKind.DIRECTION, 4, "Deal 4 damage in a line; +2 damage per unit hit."))
	cards.append(_card("polarity_swap", "Polarity Swap", Ids.BLOODLINE_VOLT, 1, Ids.EFFECT_POLARITY_SWAP, Ids.TargetKind.ANY_UNIT, 8, "Swap positions with any unit on the board."))
	cards.append(_card("arc_bolt", "Arc Bolt", Ids.BLOODLINE_VOLT, 1, Ids.EFFECT_ARC_BOLT, Ids.TargetKind.UNIT, 3, "Deal 3 damage to a unit in range 3. Arc Relay can jump."))
	cards.append(_card("static_step", "Static Step", Ids.BLOODLINE_VOLT, 1, Ids.EFFECT_STATIC_STEP, Ids.TargetKind.TILE, 2, "Move to an empty tile within movement range."))
	cards.append(_card("discharge", "Discharge", Ids.BLOODLINE_VOLT, 2, Ids.EFFECT_DISCHARGE, Ids.TargetKind.TILE, 2, "Electrify a tile in range 2 and deal 3 damage to its occupant."))
	return cards


static func cards_for_bloodline(bloodline_id: String) -> Array[CardDef]:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return carapace_cards()
		Ids.BLOODLINE_SPORE:
			return spore_cards()
		Ids.BLOODLINE_VOLT:
			return volt_cards()
		_:
			return []


static func card_by_id(card_id: String) -> CardDef:
	var all_cards: Array[CardDef] = []
	all_cards.append_array(carapace_cards())
	all_cards.append_array(spore_cards())
	all_cards.append_array(volt_cards())
	for card: CardDef in all_cards:
		if card.id == card_id:
			return card
	return CardDef.new()


static func starter_card_ids(bloodline_id: String) -> Array[String]:
	var ids: Array[String] = []
	for card: CardDef in cards_for_bloodline(bloodline_id):
		ids.append(card.id)
	return ids
