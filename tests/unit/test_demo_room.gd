extends GutTest
## Combat complet sur une vraie salle, joué par BoardAutopilot : héros, boss et minions placés,
## le combat va jusqu'au bout sans blocage du moteur.

const H := preload("res://tests/combat_helper.gd")


func test_full_combat_on_a_drawn_room() -> void:
	var d := H.data()
	var board := d.load_room("le_premier_colisee")
	var heroes: Array[Combatant] = [d.make_hero("h1", "Héros 1", "lance"), d.make_hero("h2", "Héros 2", "arc_roncier")]
	var boss := d.make_boss("liche")
	var minions := d.make_starting_minions("liche")
	var rng := SeededRng.new(3)
	board.place(boss, board.boss_starts[0])
	assert_true(board.place_minions(minions, rng))
	board.place(heroes[0], board.hero_starts[0])
	board.place(heroes[1], board.hero_starts[1])
	var e := CombatEngine.new(d, 3)
	e.board = board
	e.start_combat(heroes, boss, [], [], minions)
	assert_eq(e.turn_order.size(), 7, "2 héros, le Liche, 4 Squelettes")
	var turns := 0
	while e.state == CombatEngine.State.RUNNING and turns < 400:
		BoardAutopilot.play_turn(e)
		turns += 1
	assert_ne(e.state, CombatEngine.State.RUNNING, "le combat se termine")
	assert_gt(H.events(e, "moved").size(), 0, "des personnages ont marché")
	assert_gt(H.events(e, "minion_attacked").size(), 0, "des minions ont attaqué")
