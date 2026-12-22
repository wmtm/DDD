extends GutTest
## Écran de combat (Phase 3) : le CombatController (Input Layer) et l'écran qui l'affiche.

const H := preload("res://tests/combat_helper.gd")


func _controller() -> CombatController:
	return CombatController.create(H.data(), {"room": "le_premier_colisee", "boss": "liche",
		"weapons": ["lance", "arc_roncier"], "seed": 7})


## Place les héros, puis laisse jouer le pilote jusqu'au tour d'un héros.
func _to_hero_turn(c: CombatController) -> Combatant:
	c.auto_place(7)
	var guard := 0
	while not c.is_human_turn() and c.phase == CombatController.Phase.COMBAT and guard < 40:
		c.run_ai_turn()
		guard += 1
	return c.actor()


func _hand_card(a: Combatant, card_id: String) -> CardInstance:
	var card := H.data().new_card(card_id)
	a.hand.append(card)
	return card


func test_boss_and_minions_are_placed_then_heroes_choose_their_cells() -> void:
	var c := _controller()
	assert_eq(c.phase, CombatController.Phase.PLACEMENT)
	assert_true(c.board.is_on_board(c.boss()))
	assert_eq(c.highlights().size(), 5, "5 cases H en vert")
	c.place_hero(Vector2i(0, 0))
	assert_ne(c.message, "", "pas une case H : refusé")
	var starts := c.board.free_starts(c.board.hero_starts)
	c.place_hero(starts[0])
	c.place_hero(starts[1])
	assert_eq(c.phase, CombatController.Phase.COMBAT)
	assert_eq(c.engine.turn_order.size(), 2 + 1 + 4, "héros, Liche, 4 Squelettes")


func test_click_a_blue_cell_to_walk() -> void:
	var c := _controller()
	var a := _to_hero_turn(c)
	assert_true(a.is_hero())
	var moves := c.highlights()
	assert_gt(moves.size(), 0)
	var cell: Vector2i = moves.keys()[0]
	var pm := a.pm
	c.click_cell(cell)
	assert_eq(c.board.position_of(a), cell)
	assert_lt(a.pm, pm)


func test_self_card_plays_at_once_and_attack_needs_a_target() -> void:
	var c := _controller()
	var a := _to_hero_turn(c)
	a.pa = 5
	var defense := _hand_card(a, "defense")
	c.select_card(defense.uid)
	assert_eq(a.block, 3, "Défense jouée tout de suite")
	# Un Squelette juste à côté : Slash le vise.
	var pos := c.board.position_of(a)
	var free := Vector2i(-1, -1)
	for d in Board.DIRS_4:
		if c.board.is_free(pos + d):
			free = pos + d
			break
	var m: Combatant = c.engine.minions[0]
	c.board.place(m, free)
	var slash := _hand_card(a, "slash")
	c.select_card(slash.uid)
	assert_eq(c.highlights().get(free, ""), "target")
	assert_true(c.preview(free).has(free), "aperçu de la zone touchée")
	c.click_cell(free)
	assert_false(m.alive, "1 PV : le Squelette meurt")
	assert_eq(c.selected_uid, -1)


func test_stuck_hero_is_asked_to_discard_an_attack() -> void:
	var c := _controller()
	var a := _to_hero_turn(c)
	var pos := c.board.position_of(a)
	var m: Combatant = c.engine.minions[0]
	var spot := Vector2i(-1, -1)
	for d in Board.DIRS_4:
		if c.board.is_free(pos + d):
			spot = pos + d
			break
	c.board.place(m, spot)
	assert_true(c.engine.apply_stuck(a, m))
	var asked: Array = []
	c.choice_needed.connect(func(ch): asked.append(ch))
	_hand_card(a, "slash")
	a.pm = 3
	var moves := c.highlights()
	var target: Vector2i = moves.keys()[0]
	c.click_cell(target)
	assert_eq(asked.size(), 1, "une fenêtre de choix")
	assert_eq(asked[0].options[-1], "Retour")
	c.answer_choice(0)
	assert_false(c.engine.is_stuck(a))
	assert_eq(c.board.position_of(a), target)


func test_end_turn_passes_to_the_next() -> void:
	var c := _controller()
	var a := _to_hero_turn(c)
	c.end_turn()
	assert_ne(c.actor(), a)


func test_screen_starts_and_plays_without_errors() -> void:
	var screen: CombatScreen = load("res://render/combat_screen.tscn").instantiate()
	add_child_autofree(screen)
	screen.start({"room": "la_fissure", "boss": "liche", "weapons": ["lance"], "seed": 3})
	screen.controller.auto_place(3)
	var guard := 0
	while screen.controller.phase == CombatController.Phase.COMBAT and guard < 300:
		if screen.controller.is_human_turn():
			BoardAutopilot.play_turn(screen.controller.engine)
			screen.controller.changed.emit()
		else:
			screen.controller.run_ai_turn()
		guard += 1
	assert_eq(screen.controller.phase, CombatController.Phase.OVER, "le combat se termine")
	assert_gt(screen._log.get_parsed_text().length(), 0, "le journal se remplit")
