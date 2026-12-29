extends SceneTree

const TestSupportScript := preload("res://tests/test_support.gd")


func _initialize() -> void:
	var t: TestSupport = TestSupportScript.new()
	_test_board_and_collision(t)
	_test_hazards(t)
	_test_carapace(t)
	_test_spore(t)
	_test_volt(t)
	_test_telegraph_and_friendly_fire(t)
	_test_deck_ap_undo(t)
	_test_breeding_and_kinship(t)
	_test_seeded_determinism(t)
	_test_run_loop(t)
	_test_play_session(t)
	print("TESTS passes=%d failures=%d" % [t.passes, t.failures])
	if t.failures > 0:
		quit(1)
		return
	quit(0)


func _test_board_and_collision(t: TestSupport) -> void:
	t.suite("board_movement_push_collision")
	var engine: CombatEngine = t.make_engine(11)
	var carapace: Unit = t.unit(engine, "carapace_0")
	var skitter: Unit = t.unit(engine, "enemy_0")
	t.check(carapace != null and skitter != null, "starter units exist")
	t.eq(engine.board.get_tile(Vector2i(0, 2)), Ids.Tile.WALL, "wall placed")
	t.check(engine.board.is_wall(Vector2i(0, 2)), "wall is impassable")

	carapace.pos = Vector2i(2, 3)
	skitter.pos = Vector2i(2, 2)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	t.unit(engine, "spore_0").pos = Vector2i(0, 4)
	t.unit(engine, "volt_0").pos = Vector2i(4, 4)

	var ram_index: int = t.force_card_in_hand(engine, "ram", "carapace_0")
	t.check(ram_index >= 0, "ram available")
	var hp_before: int = skitter.hp
	var result: PlayResult = engine.play_card(ram_index, skitter.pos)
	t.check(result.ok, "ram plays: %s" % result.reason)
	t.eq(skitter.pos, Vector2i(2, 0), "ram pushes target 2 tiles")
	t.eq(skitter.hp, hp_before, "open push deals no collision damage")

	engine = t.make_engine(12)
	carapace = t.unit(engine, "carapace_0")
	skitter = t.unit(engine, "enemy_0")
	carapace.pos = Vector2i(2, 3)
	skitter.pos = Vector2i(2, 2)
	engine.board.set_tile(Vector2i(2, 1), Ids.Tile.WALL)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	ram_index = t.force_card_in_hand(engine, "ram", "carapace_0")
	hp_before = skitter.hp
	result = engine.play_card(ram_index, skitter.pos)
	t.check(result.ok, "ram into wall plays")
	t.eq(skitter.pos, Vector2i(2, 2), "wall blocks push")
	t.eq(skitter.hp, hp_before - CombatEngine.COLLISION_BONUS, "wall collision deals +3")

	engine = t.make_engine(13)
	carapace = t.unit(engine, "carapace_0")
	skitter = t.unit(engine, "enemy_0")
	var lancer: Unit = t.unit(engine, "enemy_1")
	carapace.pos = Vector2i(2, 4)
	skitter.pos = Vector2i(2, 3)
	lancer.pos = Vector2i(2, 2)
	t.unit(engine, "enemy_2").alive = false
	ram_index = t.force_card_in_hand(engine, "ram", "carapace_0")
	var skitter_hp: int = skitter.hp
	var lancer_hp: int = lancer.hp
	result = engine.play_card(ram_index, skitter.pos)
	t.check(result.ok, "ram chain plays")
	t.eq(skitter.pos, Vector2i(2, 1), "front unit advances in chain")
	t.eq(lancer.pos, Vector2i(2, 0), "rear unit is chain-pushed")
	t.eq(skitter.hp, skitter_hp, "open chain deals no collision")
	t.eq(lancer.hp, lancer_hp, "open chain rear takes no collision")

	engine = t.make_engine(14)
	carapace = t.unit(engine, "carapace_0")
	skitter = t.unit(engine, "enemy_0")
	lancer = t.unit(engine, "enemy_1")
	carapace.pos = Vector2i(2, 4)
	skitter.pos = Vector2i(2, 3)
	lancer.pos = Vector2i(2, 2)
	engine.board.set_tile(Vector2i(2, 1), Ids.Tile.WALL)
	t.unit(engine, "enemy_2").alive = false
	ram_index = t.force_card_in_hand(engine, "ram", "carapace_0")
	skitter_hp = skitter.hp
	lancer_hp = lancer.hp
	result = engine.play_card(ram_index, skitter.pos)
	t.check(result.ok, "blocked chain plays")
	t.eq(lancer.pos, Vector2i(2, 2), "blocked rear stays")
	t.eq(skitter.pos, Vector2i(2, 3), "blocked front stays")
	t.check(lancer.hp <= lancer_hp - CombatEngine.COLLISION_BONUS, "rear collides with wall")
	t.eq(skitter.hp, skitter_hp - CombatEngine.COLLISION_BONUS, "front collides with rear")


func _test_hazards(t: TestSupport) -> void:
	t.suite("tile_hazards")
	var engine: CombatEngine = t.make_engine(21)
	var skitter: Unit = t.unit(engine, "enemy_0")
	var spore: Unit = t.unit(engine, "spore_0")
	engine.board.set_tile(Vector2i(1, 1), Ids.Tile.SPORE)
	skitter.pos = Vector2i(1, 2)
	var hp_before: int = skitter.hp
	engine._move_unit_to(skitter, Vector2i(1, 1))
	t.eq(skitter.hp, hp_before - CombatEngine.SPORE_ENTER_DAMAGE, "enemy takes spore enter damage")

	hp_before = spore.hp
	spore.pos = Vector2i(2, 3)
	engine._move_unit_to(spore, Vector2i(1, 1))
	t.eq(spore.hp, hp_before, "ally ignores spore enter damage")

	engine.board.set_tile(Vector2i(3, 3), Ids.Tile.ELECTRIFIED)
	var volt: Unit = t.unit(engine, "volt_0")
	hp_before = volt.hp
	engine._move_unit_to(volt, Vector2i(3, 3))
	t.eq(volt.hp, hp_before - CombatEngine.ELECTRIFIED_ENTER_DAMAGE, "electrified enter damage")

	engine.board.set_tile(Vector2i(3, 1), Ids.Tile.PIT)
	var charger: Unit = t.unit(engine, "enemy_2")
	engine._move_unit_to(charger, Vector2i(3, 1))
	t.check(not charger.alive, "pit removes unit after damage")

	var brittle: Unit = t.unit(engine, "carapace_0")
	brittle.defects.append(Ids.DEFECT_BRITTLE_MOLT)
	Catalog.apply_defect_stats(brittle)
	t.eq(brittle.max_hp, 12, "brittle molt reduces max HP by 2")
	engine.board.set_tile(Vector2i(0, 3), Ids.Tile.ELECTRIFIED)
	brittle.pos = Vector2i(0, 4)
	hp_before = brittle.hp
	engine._move_unit_to(brittle, Vector2i(0, 3))
	t.eq(brittle.hp, hp_before - (CombatEngine.ELECTRIFIED_ENTER_DAMAGE + 1), "brittle molt adds hazard damage")


func _test_carapace(t: TestSupport) -> void:
	t.suite("carapace_genes")
	var engine: CombatEngine = t.make_engine(31)
	var carapace: Unit = t.unit(engine, "carapace_0")
	var skitter: Unit = t.unit(engine, "enemy_0")
	carapace.pos = Vector2i(2, 3)
	skitter.pos = Vector2i(2, 2)
	engine.board.set_tile(Vector2i(2, 1), Ids.Tile.WALL)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	var ram_index: int = t.force_card_in_hand(engine, "ram", "carapace_0")
	var shield_before: int = carapace.shield
	var result: PlayResult = engine.play_card(ram_index, skitter.pos)
	t.check(result.ok, "heavy shell ram plays")
	t.eq(carapace.shield, shield_before + 2, "heavy shell grants +2 shield on wall slam")

	engine = t.make_engine(32)
	carapace = t.unit(engine, "carapace_0")
	var brace_index: int = t.force_card_in_hand(engine, "brace", "carapace_0")
	result = engine.play_card(brace_index, carapace.pos)
	t.check(result.ok, "brace plays")
	t.eq(carapace.shield, 5, "brace grants +5 shield")
	t.check(carapace.anchored, "brace anchors unit")
	skitter = t.unit(engine, "enemy_0")
	carapace.pos = Vector2i(1, 3)
	skitter.pos = Vector2i(1, 2)
	engine._push_unit(carapace, Vector2i(0, 1), 1, skitter)
	t.eq(carapace.pos, Vector2i(1, 3), "anchored unit ignores knockback")

	engine = t.make_engine(33)
	carapace = t.unit(engine, "carapace_0")
	carapace.mutations.append(Ids.MUTATION_SPIKED_HULL)
	skitter = t.unit(engine, "enemy_0")
	carapace.pos = Vector2i(2, 2)
	skitter.pos = Vector2i(2, 1)
	engine.board.set_tile(Vector2i(2, 3), Ids.Tile.WALL)
	var hp_before: int = skitter.hp
	engine._push_unit(skitter, Vector2i(0, 1), 1, null)
	t.check(skitter.hp <= hp_before - 4, "spiked hull deals thorns on collision")

	engine = t.make_engine(34)
	carapace = t.unit(engine, "carapace_0")
	carapace.pos = Vector2i(2, 2)
	skitter = t.unit(engine, "enemy_0")
	skitter.pos = Vector2i(2, 1)
	t.unit(engine, "enemy_1").pos = Vector2i(3, 2)
	t.unit(engine, "enemy_2").alive = false
	engine.board.set_tile(Vector2i(4, 2), Ids.Tile.NONE)
	engine.ap = 3
	var quake_index: int = t.force_card_in_hand(engine, "quake_step", "carapace_0")
	result = engine.play_card(quake_index, carapace.pos)
	t.check(result.ok, "quake step plays")
	t.eq(skitter.pos, Vector2i(2, 0), "quake pushes north adjacent enemy")
	t.eq(t.unit(engine, "enemy_1").pos, Vector2i(4, 2), "quake pushes east adjacent enemy")


func _test_spore(t: TestSupport) -> void:
	t.suite("spore_genes")
	var engine: CombatEngine = t.make_engine(41)
	var spore: Unit = t.unit(engine, "spore_0")
	spore.pos = Vector2i(2, 3)
	var seed_index: int = t.force_card_in_hand(engine, "seed_pod", "spore_0")
	var result: PlayResult = engine.play_card(seed_index, Vector2i(2, 2))
	t.check(result.ok, "seed pod plays")
	t.eq(engine.board.get_tile(Vector2i(2, 2)), Ids.Tile.SPORE, "seed pod places spore")

	var skitter: Unit = t.unit(engine, "enemy_0")
	skitter.pos = Vector2i(2, 2)
	skitter.hp = 1
	engine.board.set_tile(Vector2i(2, 2), Ids.Tile.SPORE)
	engine._deal_damage(skitter, 1, "test")
	t.check(not skitter.alive, "enemy dies on spore")
	t.eq(engine.board.get_tile(Vector2i(2, 1)), Ids.Tile.SPORE, "mycelium infects north")
	t.eq(engine.board.get_tile(Vector2i(2, 3)), Ids.Tile.SPORE, "mycelium infects south")
	t.eq(engine.board.get_tile(Vector2i(1, 2)), Ids.Tile.SPORE, "mycelium infects west")
	t.eq(engine.board.get_tile(Vector2i(3, 2)), Ids.Tile.SPORE, "mycelium infects east")

	engine = t.make_engine(42)
	spore = t.unit(engine, "spore_0")
	spore.mutations.append(Ids.MUTATION_VOLATILE_BLOOM)
	engine.board.set_tile(Vector2i(2, 2), Ids.Tile.SPORE)
	skitter = t.unit(engine, "enemy_0")
	skitter.pos = Vector2i(2, 1)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	var detonate_index: int = t.force_card_in_hand(engine, "detonate", "spore_0")
	result = engine.play_card(detonate_index, spore.pos)
	t.check(result.ok, "detonate plays")
	t.eq(skitter.pos, Vector2i(2, 0), "volatile bloom pushes adjacent unit away")

	engine = t.make_engine(43)
	spore = t.unit(engine, "spore_0")
	spore.defects.append(Ids.DEFECT_AUTO_ROT)
	spore.pos = Vector2i(2, 4)
	engine.board.set_tile(Vector2i(2, 4), Ids.Tile.NONE)
	var hp_before: int = spore.hp
	engine.ap = 3
	engine._apply_turn_start_effects()
	t.eq(spore.hp, hp_before - 1, "auto-rot deals 1 at turn start off spore")

	engine = t.make_engine(44)
	spore = t.unit(engine, "spore_0")
	spore.defects.append(Ids.DEFECT_AUTO_ROT)
	spore.pos = Vector2i(2, 4)
	engine.board.set_tile(Vector2i(2, 4), Ids.Tile.SPORE)
	hp_before = spore.hp
	engine.ap = 3
	engine._apply_turn_start_effects()
	t.eq(spore.hp, hp_before, "auto-rot skipped on spore tile")

	engine = t.make_engine(45)
	spore = t.unit(engine, "spore_0")
	skitter = t.unit(engine, "enemy_0")
	spore.pos = Vector2i(2, 4)
	skitter.pos = Vector2i(2, 1)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	var pull_index: int = t.force_card_in_hand(engine, "pull_tendril", "spore_0")
	result = engine.play_card(pull_index, skitter.pos)
	t.check(result.ok, "pull tendril plays")
	t.eq(skitter.pos, Vector2i(2, 3), "pull tendril pulls up to 2 toward unit")


func _test_volt(t: TestSupport) -> void:
	t.suite("volt_genes")
	var engine: CombatEngine = t.make_engine(51)
	var volt: Unit = t.unit(engine, "volt_0")
	var skitter: Unit = t.unit(engine, "enemy_0")
	var lancer: Unit = t.unit(engine, "enemy_1")
	volt.pos = Vector2i(2, 4)
	skitter.pos = Vector2i(2, 2)
	lancer.pos = Vector2i(2, 3)
	t.unit(engine, "enemy_2").alive = false
	t.unit(engine, "carapace_0").pos = Vector2i(0, 4)
	t.unit(engine, "spore_0").pos = Vector2i(4, 4)
	var bolt_index: int = t.force_card_in_hand(engine, "arc_bolt", "volt_0")
	var lancer_hp: int = lancer.hp
	var result: PlayResult = engine.play_card(bolt_index, skitter.pos)
	t.check(result.ok, "arc bolt plays")
	t.eq(lancer.hp, lancer_hp - 3, "arc relay jumps to unit on same column within 2")

	engine = t.make_engine(52)
	volt = t.unit(engine, "volt_0")
	volt.mutations.append(Ids.MUTATION_OVERCHARGE)
	_stack_owner_cards_on_draw(engine, "volt_0")
	engine.end_turn()
	t.check(volt.move_bonus >= 1, "overcharge grants movement when a volt card is drawn")

	engine = t.make_engine(53)
	volt = t.unit(engine, "volt_0")
	skitter = t.unit(engine, "enemy_0")
	volt.pos = Vector2i(1, 4)
	skitter.pos = Vector2i(1, 3)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	var blink_index: int = t.force_card_in_hand(engine, "blink_dash", "volt_0")
	var hp_before: int = skitter.hp
	result = engine.play_card(blink_index, Vector2i(1, 2))
	t.check(result.ok, "blink dash plays")
	t.eq(volt.pos, Vector2i(1, 2), "blink dash teleports 2")
	t.eq(skitter.hp, hp_before - 3, "blink dash damages unit passed")

	engine = t.make_engine(54)
	volt = t.unit(engine, "volt_0")
	skitter = t.unit(engine, "enemy_0")
	lancer = t.unit(engine, "enemy_1")
	volt.pos = Vector2i(2, 4)
	skitter.pos = Vector2i(2, 3)
	lancer.pos = Vector2i(2, 2)
	t.unit(engine, "enemy_2").alive = false
	var coil_index: int = t.force_card_in_hand(engine, "coil_shot", "volt_0")
	var skitter_hp: int = skitter.hp
	lancer_hp = lancer.hp
	result = engine.play_card(coil_index, Vector2i(2, 0))
	t.check(result.ok, "coil shot plays")
	t.check((not skitter.alive) or skitter.hp <= skitter_hp - 8, "coil shot deals 4 +2 per unit hit")
	t.check((not lancer.alive) or lancer.hp <= lancer_hp - 8, "coil shot hits every unit in the line")

	engine = t.make_engine(55)
	volt = t.unit(engine, "volt_0")
	skitter = t.unit(engine, "enemy_0")
	var volt_pos: Vector2i = volt.pos
	var skitter_pos: Vector2i = skitter.pos
	var swap_index: int = t.force_card_in_hand(engine, "polarity_swap", "volt_0")
	result = engine.play_card(swap_index, skitter.pos)
	t.check(result.ok, "polarity swap plays")
	t.eq(volt.pos, skitter_pos, "volt takes enemy tile")
	t.eq(skitter.pos, volt_pos, "enemy takes volt tile")

	var proc_seed: int = 1
	var saw_proc: bool = false
	while proc_seed < 80:
		engine = t.make_engine(proc_seed)
		volt = t.unit(engine, "volt_0")
		var ally: Unit = t.unit(engine, "spore_0")
		volt.defects.append(Ids.DEFECT_SHORT_CIRCUIT)
		volt.pos = Vector2i(2, 3)
		ally.pos = Vector2i(2, 2)
		var ally_hp: int = ally.hp
		engine.ap = 3
		engine._apply_turn_start_effects()
		if engine.ap == 2 or ally.hp < ally_hp:
			saw_proc = true
			t.eq(engine.ap, 2, "short circuit removes 1 AP")
			t.check(ally.hp <= ally_hp - 2, "short circuit zaps adjacent ally")
			break
		proc_seed += 1
	t.check(saw_proc, "short circuit procs within seed search")


func _test_telegraph_and_friendly_fire(t: TestSupport) -> void:
	t.suite("enemy_telegraph_redirection")
	var engine: CombatEngine = t.make_engine(61)
	var lancer: Unit = t.unit(engine, "enemy_1")
	var carapace: Unit = t.unit(engine, "carapace_0")
	var skitter: Unit = t.unit(engine, "enemy_0")
	lancer.pos = Vector2i(2, 0)
	carapace.pos = Vector2i(2, 4)
	t.unit(engine, "spore_0").pos = Vector2i(0, 4)
	t.unit(engine, "volt_0").pos = Vector2i(4, 4)
	skitter.alive = false
	t.unit(engine, "enemy_2").alive = false
	engine.intents.clear()
	engine._telegraph_intents()
	var lancer_intent: Intent = _intent_for(engine, "enemy_1")
	t.check(lancer_intent != null, "lancer telegraphs")
	t.eq(lancer_intent.kind, Ids.IntentKind.ATTACK_LANE, "lancer telegraphs a lane")
	t.check(lancer_intent.target_tiles.has(Vector2i(2, 4)), "lane includes original target tile")

	carapace.pos = Vector2i(3, 4)
	skitter.alive = true
	skitter.hp = skitter.max_hp
	skitter.pos = Vector2i(2, 3)
	var skitter_hp: int = skitter.hp
	var carapace_hp: int = carapace.hp
	engine.end_turn()
	t.eq(skitter.hp, skitter_hp - lancer.attack_damage, "redirected lane hits enemy now on telegraphed tile")
	t.eq(carapace.hp, carapace_hp, "original target escaped the telegraphed lane")

	engine = t.make_engine(62)
	skitter = t.unit(engine, "enemy_0")
	carapace = t.unit(engine, "carapace_0")
	skitter.pos = Vector2i(1, 3)
	carapace.pos = Vector2i(1, 4)
	t.unit(engine, "spore_0").pos = Vector2i(3, 4)
	t.unit(engine, "volt_0").pos = Vector2i(4, 4)
	t.unit(engine, "enemy_1").alive = false
	t.unit(engine, "enemy_2").alive = false
	engine.intents.clear()
	engine._telegraph_intents()
	var skitter_intent: Intent = _intent_for(engine, "enemy_0")
	t.eq(skitter_intent.target_tile, Vector2i(1, 4), "skitter telegraphs player tile")
	carapace.pos = Vector2i(2, 4)
	skitter_hp = skitter.hp
	# Move a second enemy onto the telegraphed tile by reviving lancer there.
	var bait: Unit = t.unit(engine, "enemy_1")
	bait.alive = true
	bait.hp = bait.max_hp
	bait.pos = Vector2i(1, 4)
	engine.end_turn()
	t.eq(bait.hp, bait.max_hp - skitter.attack_damage, "skitter still fires at telegraphed tile")
	t.eq(carapace.hp, carapace.max_hp, "moved player avoids telegraphed tile")


func _test_deck_ap_undo(t: TestSupport) -> void:
	t.suite("deck_ap_undo")
	var engine: CombatEngine = t.make_engine(71)
	t.eq(engine.deck.total_cards(), 18, "shared deck has 18 cards")
	t.eq(engine.hand().size(), 5, "draw 5 cards per turn")
	t.eq(engine.ap, 3, "start turn with 3 AP")

	var brace_index: int = t.force_card_in_hand(engine, "brace", "carapace_0")
	var carapace: Unit = t.unit(engine, "carapace_0")
	var shield_before: int = carapace.shield
	var pos_before: Vector2i = carapace.pos
	var result: PlayResult = engine.play_card(brace_index, carapace.pos)
	t.check(result.ok, "brace spends AP")
	t.eq(engine.ap, 2, "playing 1 AP card leaves 2 AP")
	t.eq(carapace.shield, shield_before + 5, "brace applied before undo")
	t.check(engine.undo(), "first undo succeeds")
	t.eq(engine.ap, 3, "undo restores AP")
	t.eq(t.unit(engine, "carapace_0").shield, shield_before, "undo restores shield")
	t.eq(t.unit(engine, "carapace_0").pos, pos_before, "undo restores position")
	t.eq(engine.hand().size(), 5, "undo restores hand")
	t.check(not engine.undo(), "second undo is rejected")
	t.check(not engine.can_undo(), "undo is single-use per battle")

	engine = t.make_engine(72)
	engine.ap = 1
	var quake_index: int = t.force_card_in_hand(engine, "quake_step", "carapace_0")
	result = engine.play_card(quake_index, t.unit(engine, "carapace_0").pos)
	t.check(not result.ok, "2 AP card rejected with 1 AP")
	t.eq(result.reason, "not_enough_ap", "AP failure reason")

	engine = t.make_engine(73)
	engine.deck.discard_hand()
	while engine.deck.draw_pile.size() > 0:
		engine.deck.discard_pile.append(engine.deck.draw_pile.pop_back())
	var drawn: Array[CardDef] = engine.deck.draw(5)
	t.eq(drawn.size(), 5, "empty draw pile reshuffles discard")
	t.eq(engine.deck.total_cards(), 18, "reshuffle preserves 18 cards")


func _test_breeding_and_kinship(t: TestSupport) -> void:
	t.suite("breeding_kinship")
	var carapace: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_CARAPACE, "carapace_0", Vector2i.ZERO)
	var spore: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_SPORE, "spore_0", Vector2i.ZERO)
	var volt: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_VOLT, "volt_0", Vector2i.ZERO)
	t.eq(Kinship.relationship(carapace, spore), Kinship.REL_NONE, "starters are unrelated")
	t.check(not Kinship.closely_related(carapace, spore), "unrelated starters are not close kin")

	var rng: SeededRng = SeededRng.new(99)
	var child: Unit = Breeding.breed(carapace, spore, rng, "child_0")
	t.eq(child.card_ids.size(), 6, "offspring inherits 6 cards")
	t.eq(child.parent_ids.size(), 2, "offspring records both parents")
	t.check(child.parent_ids.has("carapace_0") and child.parent_ids.has("spore_0"), "parent IDs stored")
	t.check(child.core_gene == Ids.GENE_HEAVY_SHELL or child.core_gene == Ids.GENE_MYCELIUM_SPREAD, "offspring inherits one dominant gene")
	var from_carapace: int = 0
	var from_spore: int = 0
	for card_id: String in child.card_ids:
		if carapace.card_ids.has(card_id):
			from_carapace += 1
		if spore.card_ids.has(card_id):
			from_spore += 1
	t.eq(from_carapace, 3, "inherits 3 cards from first parent")
	t.eq(from_spore, 3, "inherits 3 cards from second parent")
	t.eq(child.defects.size(), 0, "unrelated pairing does not force a defect")

	t.eq(Kinship.relationship(child, carapace), Kinship.REL_PARENT_CHILD, "parent-child kinship")
	var sibling_rng: SeededRng = SeededRng.new(100)
	var sibling: Unit = Breeding.breed(carapace, spore, sibling_rng, "child_1")
	t.eq(Kinship.relationship(child, sibling), Kinship.REL_SIBLING, "shared parents are siblings")
	t.check(Kinship.closely_related(child, sibling), "siblings are closely related")

	var cousin_parent_a: Unit = Breeding.breed(carapace, volt, SeededRng.new(7), "p_a")
	var cousin_parent_b: Unit = Breeding.breed(spore, volt, SeededRng.new(8), "p_b")
	# half siblings share volt; their children are cousins through volt if they breed outsiders... 
	var outsider: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_CARAPACE, "outsider_0", Vector2i.ZERO)
	var cousin_a: Unit = Breeding.breed(cousin_parent_a, outsider, SeededRng.new(9), "cousin_a")
	var outsider_b: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_SPORE, "outsider_1", Vector2i.ZERO)
	var cousin_b: Unit = Breeding.breed(cousin_parent_b, outsider_b, SeededRng.new(10), "cousin_b")
	t.eq(Kinship.relationship(cousin_parent_a, cousin_parent_b), Kinship.REL_HALF_SIBLING, "shared single parent is half-sibling")
	t.check(
		Kinship.relationship(cousin_a, cousin_b) == Kinship.REL_COUSIN
		or Kinship.relationship(cousin_a, cousin_b) == Kinship.REL_SHARED_ANCESTOR,
		"descendants of half siblings share ancestry"
	)

	carapace.mutations.append(Ids.MUTATION_SPIKED_HULL)
	var locked: bool = false
	var seed_value: int = 1
	while seed_value < 40:
		var mutant: Unit = Breeding.breed(carapace, spore, SeededRng.new(seed_value), "mut_%d" % seed_value)
		if mutant.mutations.has(Ids.MUTATION_SPIKED_HULL):
			locked = true
			break
		seed_value += 1
	t.check(locked, "run mutation can lock onto offspring")

	var defect_seen: bool = false
	seed_value = 1
	while seed_value < 60:
		var inbred: Unit = Breeding.breed(child, sibling, SeededRng.new(seed_value), "inbred_%d" % seed_value)
		if inbred.defects.size() > 0:
			defect_seen = true
			t.check(
				inbred.defects.has(Ids.DEFECT_BRITTLE_MOLT)
				or inbred.defects.has(Ids.DEFECT_AUTO_ROT)
				or inbred.defects.has(Ids.DEFECT_SHORT_CIRCUIT),
				"inbreeding defect is a known bloodline defect"
			)
			break
		seed_value += 1
	t.check(defect_seen, "closely related pair can roll an inbreeding defect")

	var clean_seen: bool = false
	seed_value = 1
	while seed_value < 20:
		var unrelated_child: Unit = Breeding.breed(carapace, volt, SeededRng.new(seed_value), "clean_%d" % seed_value)
		if unrelated_child.defects.is_empty():
			clean_seen = true
			break
		seed_value += 1
	t.check(clean_seen, "unrelated pairing can produce offspring without defects")


func _test_seeded_determinism(t: TestSupport) -> void:
	t.suite("seeded_determinism")
	var a: CombatEngine = CombatEngine.new()
	var b: CombatEngine = CombatEngine.new()
	a.start_seeded_battle(1234)
	b.start_seeded_battle(1234)
	t.eq(a.hand().size(), b.hand().size(), "same seed draws same hand size")
	var i: int = 0
	while i < a.hand().size():
		t.eq(a.hand()[i].id, b.hand()[i].id, "same seed draws card %d" % i)
		t.eq(a.hand()[i].owner_id, b.hand()[i].owner_id, "same seed draws owner %d" % i)
		i += 1
	t.eq(a.board.tiles, b.board.tiles, "same seed places the same tiles")
	BattleAI.take_turn(a)
	BattleAI.take_turn(b)
	t.eq(a.turn, b.turn, "same seed stays in lockstep after one AI turn")
	t.eq(a.living_enemies().size(), b.living_enemies().size(), "same seed enemy count matches")


func _test_run_loop(t: TestSupport) -> void:
	t.suite("run_loop")
	var run: RunState = RunState.new()
	run.start_run(21)
	t.eq(run.squad.size(), 3, "run starts with 3 units")
	t.eq(run.living_squad().size(), 3, "starting squad is alive")
	t.eq(run.encounter_index, 0, "run starts at encounter 0")
	t.check(not run.run_over, "new run is active")

	var encounter: Encounter = run.build_encounter()
	t.eq(encounter.players.size(), 3, "first encounter fields the living squad")
	t.eq(encounter.enemies.size(), 3, "depth 0 encounter has 3 enemies")
	t.eq(Encounter.enemy_count_for_depth(3), 4, "depth 3 adds an enemy")
	t.eq(Encounter.enemy_count_for_depth(4), 5, "depth 4 adds a second extra enemy")

	var engine: CombatEngine = CombatEngine.new()
	run.start_current_battle(engine)
	var carapace: Unit = engine.get_unit("carapace_0")
	t.check(carapace != null, "run battle includes carapace")
	carapace.hp = 6
	for enemy: Unit in engine.living_enemies():
		enemy.alive = false
		enemy.hp = 0
	engine.battle_over = true
	engine.player_won = true
	run.apply_battle_result(engine)
	t.eq(run.battles_won, 1, "forced win advances the run")
	t.eq(run.encounter_index, 1, "encounter index increments after a win")
	var carried: Unit = _squad_unit(run, "carapace_0")
	t.check(carried != null, "surviving carapace stays in the squad")
	t.eq(carried.hp, mini(carried.max_hp, 6 + RunState.REST_HEAL), "surviving HP carries over and rests")

	run = RunState.new()
	run.start_run(22)
	engine = CombatEngine.new()
	run.start_current_battle(engine)
	var fallen: Unit = engine.get_unit("volt_0")
	fallen.alive = false
	fallen.hp = 0
	for enemy: Unit in engine.living_enemies():
		enemy.alive = false
		enemy.hp = 0
	engine.battle_over = true
	engine.player_won = true
	run.apply_battle_result(engine)
	t.eq(run.squad.size(), 3, "fallen slot is replaced")
	t.eq(run.living_squad().size(), 3, "replacement restores a full living squad")
	t.check(_squad_unit(run, "volt_0") == null, "dead volt leaves the squad")
	var offspring_found: bool = false
	for unit: Unit in run.squad:
		if unit.id.begins_with("offspring_"):
			offspring_found = true
			t.eq(unit.parent_ids.size(), 2, "replacement offspring records both parents")
			t.eq(unit.card_ids.size(), 6, "replacement offspring inherits 6 cards")
	t.check(offspring_found, "two survivors breed a replacement")

	var mutation_seen: bool = false
	var seed_value: int = 1
	while seed_value < 40:
		run = RunState.new()
		run.start_run(seed_value)
		engine = CombatEngine.new()
		run.start_current_battle(engine)
		for enemy: Unit in engine.living_enemies():
			enemy.alive = false
			enemy.hp = 0
		engine.battle_over = true
		engine.player_won = true
		run.apply_battle_result(engine)
		for unit: Unit in run.squad:
			if unit.mutations.size() > 0:
				mutation_seen = true
				break
		if mutation_seen:
			break
		seed_value += 1
	t.check(mutation_seen, "won battles can grant a signature mutation")

	run = RunState.new()
	run.start_run(23)
	engine = CombatEngine.new()
	run.start_current_battle(engine)
	for player: Unit in engine.living_players():
		player.alive = false
		player.hp = 0
	engine.battle_over = true
	engine.player_won = false
	run.apply_battle_result(engine)
	t.check(run.run_over, "defeat ends the run")
	t.check(not run.run_won, "defeat is not a run win")

	var brittle: Unit = Catalog.make_starter_unit(Ids.BLOODLINE_CARAPACE, "brittle_0", Vector2i(1, 4))
	brittle.defects.append(Ids.DEFECT_BRITTLE_MOLT)
	Catalog.apply_defect_stats(brittle)
	t.eq(brittle.max_hp, 12, "brittle molt sets max HP once")
	engine = CombatEngine.new()
	var extras: Array[Unit] = []
	extras.append(Catalog.make_starter_unit(Ids.BLOODLINE_SPORE, "spore_x", Vector2i(2, 4)))
	extras.append(Catalog.make_starter_unit(Ids.BLOODLINE_VOLT, "volt_x", Vector2i(3, 4)))
	var party: Array[Unit] = [brittle, extras[0], extras[1]]
	var foes: Array[Unit] = [EnemyCatalog.make_enemy(Ids.ENEMY_SKITTER, "enemy_z", Vector2i(1, 0))]
	var walls: Array[Vector2i] = []
	engine.start_encounter(3, party, foes, walls)
	t.eq(engine.get_unit("brittle_0").max_hp, 12, "first battle does not restack brittle molt")
	engine.start_encounter(4, party, foes, walls)
	t.eq(engine.get_unit("brittle_0").max_hp, 12, "later battles keep brittle molt idempotent")

	var run_a: RunState = RunState.new()
	var run_b: RunState = RunState.new()
	run_a.start_run(77)
	run_b.start_run(77)
	var summary_a: Dictionary = run_a.play_full_run()
	var summary_b: Dictionary = run_b.play_full_run()
	t.check(not bool(summary_a.get("crash", false)), "seeded run A completes without crash")
	t.check(not bool(summary_a.get("timeout", false)), "seeded run A completes without timeout")
	t.eq(summary_a.get("battles_won", -1), summary_b.get("battles_won", -2), "same seed wins the same battle count")
	t.eq(run_a.run_won, run_b.run_won, "same seed produces the same run result")
	t.eq(run_a.squad.size(), run_b.squad.size(), "same seed keeps squad size aligned")
	var idx: int = 0
	while idx < run_a.squad.size() and idx < run_b.squad.size():
		t.eq(run_a.squad[idx].id, run_b.squad[idx].id, "same seed keeps squad id %d" % idx)
		t.eq(run_a.squad[idx].hp, run_b.squad[idx].hp, "same seed keeps squad HP %d" % idx)
		idx += 1

	var scaled: Encounter = Encounter.generate_for_squad(9, Catalog.starter_squad(), 4)
	t.eq(scaled.enemies.size(), 5, "final depth encounter fields 5 enemies")
	t.check(scaled.enemies[0].max_hp > EnemyCatalog.max_hp(scaled.enemies[0].archetype_id), "later depths raise enemy HP")

	engine = t.make_engine(81)
	t.unit(engine, "spore_0").alive = false
	t.unit(engine, "volt_0").alive = false
	t.unit(engine, "enemy_0").alive = false
	t.unit(engine, "enemy_2").alive = false
	var lone: Unit = t.unit(engine, "carapace_0")
	var lancer_wall: Unit = t.unit(engine, "enemy_1")
	lone.pos = Vector2i(1, 3)
	lancer_wall.pos = Vector2i(1, 1)
	engine.board.set_tile(Vector2i(0, 2), Ids.Tile.NONE)
	engine.board.set_tile(Vector2i(1, 2), Ids.Tile.WALL)
	engine.board.set_tile(Vector2i(4, 2), Ids.Tile.NONE)
	var stall_guard: int = 0
	while not engine.battle_over and stall_guard < 40:
		BattleAI.take_turn(engine)
		stall_guard += 1
	t.check(engine.battle_over, "wall-separated duel resolves instead of stalling")


func _squad_unit(run: RunState, unit_id: String) -> Unit:
	for unit: Unit in run.squad:
		if unit.id == unit_id:
			return unit
	return null


func _stack_owner_cards_on_draw(engine: CombatEngine, owner_id: String) -> void:
	var kept: Array[CardDef] = []
	var stacked: Array[CardDef] = []
	for card: CardDef in engine.deck.draw_pile:
		if card.owner_id == owner_id:
			stacked.append(card)
		else:
			kept.append(card)
	for card: CardDef in engine.deck.hand:
		if card.owner_id == owner_id:
			stacked.append(card)
		else:
			kept.append(card)
	engine.deck.hand.clear()
	engine.deck.draw_pile = kept
	for card: CardDef in stacked:
		engine.deck.draw_pile.append(card)


func _force_session_card(session: PlaySession, card_id: String, owner_id: String) -> int:
	var support: TestSupport = TestSupport.new()
	return support.force_card_in_hand(session.engine, card_id, owner_id)


func _intent_for(engine: CombatEngine, enemy_id: String) -> Intent:
	for intent: Intent in engine.intents:
		if intent.enemy_id == enemy_id:
			return intent
	return null


func _test_play_session(t: TestSupport) -> void:
	t.suite("play_session")
	var session: PlaySession = PlaySession.new()
	t.eq(session.screen, PlaySession.Screen.TITLE, "session starts on the title screen")
	session.start_run(5)
	t.eq(session.screen, PlaySession.Screen.BATTLE, "starting a run opens the first battle")
	t.eq(session.run.encounter_index, 0, "first encounter index is zero")
	t.check(session.engine.hand().size() > 0, "battle deals a hand")
	t.check(session.engine.intents.size() > 0, "enemies telegraph before the player acts")

	var playable: int = -1
	var i: int = 0
	while i < session.engine.hand().size():
		if session.engine.legal_targets(i).size() > 0:
			playable = i
			break
		i += 1
	t.check(playable >= 0, "opening hand has a legal play")
	session.click_hand(playable)
	t.eq(session.selected_hand_index, playable, "clicking a card selects it")
	var targets: Array[Vector2i] = session.legal_targets()
	t.check(targets.size() > 0, "selected card exposes legal tiles")
	var ap_before: int = session.engine.ap
	session.click_tile(targets[0])
	t.check(session.engine.ap < ap_before, "playing a card spends AP")
	t.eq(session.selected_hand_index, -1, "successful play clears the selection")
	t.check(session.battle_log.size() > 0, "playing a card appends to the battle log")

	session = PlaySession.new()
	session.start_run(5)
	for enemy: Unit in session.engine.living_enemies():
		enemy.pos = Vector2i(0, 0)
	var bash_index: int = _force_session_card(session, "shield_bash", "carapace_0")
	t.check(bash_index >= 0, "shield bash can be forced into hand")
	t.eq(session.engine.legal_targets(bash_index).size(), 0, "shield bash has no targets when enemies are far away")
	session.click_hand(bash_index)
	t.eq(session.selected_hand_index, -1, "cards with no legal targets stay unselected")
	t.check(session.status_text.begins_with("No legal targets"), "no-target cards explain why they cannot be played")

	t.check(session.can_undo(), "undo is available after a play")
	session.undo()
	t.eq(session.engine.ap, session.engine.max_ap, "undo restores start-of-turn AP")
	t.check(not session.can_undo(), "undo is single-use")

	session.end_turn()
	t.check(session.engine.turn >= 2 or session.engine.battle_over, "ending the turn advances combat")

	session = PlaySession.new()
	session.start_run(8)
	for enemy: Unit in session.engine.living_enemies():
		enemy.alive = false
		enemy.hp = 0
	session.engine.battle_over = true
	session.engine.player_won = true
	session._after_engine_change()
	t.check(
		session.screen == PlaySession.Screen.AFTERMATH or session.screen == PlaySession.Screen.RESULT,
		"a finished battle leaves the board"
	)
	if session.screen == PlaySession.Screen.AFTERMATH:
		session.continue_run()
		t.eq(session.screen, PlaySession.Screen.BATTLE, "continue starts the next encounter")
		t.eq(session.run.encounter_index, 1, "continue advances the encounter index")

	session = PlaySession.new()
	session.start_run(9)
	for player: Unit in session.engine.living_players():
		player.alive = false
		player.hp = 0
	session.engine.battle_over = true
	session.engine.player_won = false
	session._after_engine_change()
	t.eq(session.screen, PlaySession.Screen.RESULT, "a lost battle opens the result screen")
	t.check(session.run.run_over, "a lost battle ends the run")
	t.check(not session.run.run_won, "a lost battle is not a win")

	var engine: CombatEngine = t.make_engine(31)
	var fallen: Unit = t.unit(engine, "carapace_0")
	fallen.alive = false
	fallen.hp = 0
	engine.end_turn()
	var living_hand: bool = true
	for card: CardDef in engine.hand():
		if card.owner_id == "carapace_0":
			living_hand = false
	t.check(living_hand, "dead owners do not keep cards in the next hand")
	t.check(engine.hand().size() > 0, "surviving squad members still draw")
