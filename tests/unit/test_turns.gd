extends GutTest
## Tours, pioche, fin de combat (GDD §4, §5, §6).

const H := preload("res://tests/combat_helper.gd")
const AUTOPILOT := preload("res://input/demo_autopilot.gd")


func test_start_of_turn_gives_pa_pm_and_five_cards() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	assert_eq([hero.pa, hero.pm, hero.hand.size()], [3, 2, 5], "+3 PA, +2 PM, 5 cartes")
	H.pass_to(e, e.boss)
	assert_eq([e.boss.pa, e.boss.pm], [4, 2], "le boss a ses propres PA/PM")


func test_end_of_turn_resets_pa_pm() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	e.end_turn(hero)
	assert_eq([hero.pa, hero.pm], [0, 0])


func test_out_of_turn_pa_adds_to_next_turn() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.pass_to(e, e.boss)
	hero.pa = 1  # ex. Parade !
	H.pass_to(e, hero)
	assert_eq(hero.pa, 4)


func test_block_and_hand_are_discarded_but_retained_cards_stay() -> void:
	var e := H.setup(1, "liche", "lance")
	var hero := e.heroes[0]
	hero.block = 6
	H.pass_to(e, e.boss)
	H.pass_to(e, hero)
	assert_eq(hero.block, 0)
	assert_eq(hero.hand.size(), 6, "5 cartes + Lancer retenue")
	assert_true(hero.hand.any(func(c): return c.def.id == "lancer"))


func test_hand_max_is_10() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	while hero.hand.size() < 10:
		H.give(e, hero, "defense")
	var discard_before := hero.discard_pile.size()
	e.draw_cards(hero, 2)
	assert_eq(hero.hand.size(), 10)
	assert_eq(hero.discard_pile.size(), discard_before + 2)


func test_empty_draw_pile_reshuffles_discard_but_not_exhausted() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.play(e, hero, "potion_vitalisante", hero)  # Épuisée
	hero.discard_pile.append_array(hero.draw_pile)
	hero.draw_pile.clear()
	e.draw_cards(hero, 1)
	assert_eq(H.events(e, "deck_shuffled").size(), 1)
	assert_eq(hero.exhausted_pile.size(), 1)
	assert_false(hero.draw_pile.any(func(c): return c.def.id == "potion_vitalisante"))


func test_card_costs_are_checked() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	var focus := H.give(e, hero, "focus")
	hero.pm = 0
	assert_eq(e.can_play(hero, focus, e.boss), "pas assez de PM")
	hero.pm = 1
	hero.pa = 1
	assert_eq(e.can_play(hero, focus, e.boss), "pas assez de PA")


func test_board_card_is_refused_not_ignored() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	var r := H.play(e, hero, "pousser", e.boss)
	assert_false(r.ok)
	assert_string_contains(r.reason, "poussee")


func test_boss_scaling_with_hero_count() -> void:
	assert_eq(H.setup(1).boss.hp, 30)
	assert_eq(H.setup(2).boss.hp, 30)
	var e := H.setup(3)
	assert_eq([e.boss.hp, e.boss.hp_max], [45, 45], "+15 PV par héros au-delà de 2")
	assert_eq(H.setup(5).boss.hp, 75)


func test_dead_hero_comes_back_with_30_percent_after_victory() -> void:
	var e := H.setup(2)
	var h2 := e.heroes[1]
	e.lose_hp(h2, 25)
	assert_false(h2.alive)
	assert_eq(e.state, CombatEngine.State.RUNNING)
	e.lose_hp(e.boss, 99)
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_true(h2.alive)
	assert_eq(h2.hp, 8, "30 % de 25, arrondi au supérieur")


func test_defeat_when_all_heroes_die() -> void:
	var e := H.setup(1)
	e.lose_hp(e.heroes[0], 25)
	assert_eq(e.state, CombatEngine.State.DEFEAT)


func test_end_of_combat_returns_cards_and_removes_created_ones() -> void:
	var e := H.setup(1, "liche", "lance")
	var hero := e.heroes[0]
	var lancer: CardInstance = hero.hand.filter(func(c): return c.def.id == "lancer")[0]
	e.play_card(hero, lancer.uid, e.boss)
	e.lose_hp(e.boss, 99)
	assert_eq(hero.deck.size(), 10, "deck de base intact, Lancer disparu")
	assert_true(hero.hand.is_empty() and hero.discard_pile.is_empty() and hero.armed_reaction == null)


func _run_full_demo(seed_value: int) -> String:
	var d := H.data()
	var heroes: Array[Combatant] = [d.make_hero("a", "A", "lance"), d.make_hero("b", "B", "arc_roncier")]
	var e := CombatEngine.new(d, seed_value)
	e.start_combat(heroes, d.make_boss("liche"))
	var guard := 0
	while e.state == CombatEngine.State.RUNNING and guard < 300:
		AUTOPILOT.play_turn(e)
		guard += 1
	assert_ne(e.state, CombatEngine.State.RUNNING, "le combat se termine")
	return JSON.stringify(e.event_log)


func test_same_seed_same_combat() -> void:
	assert_eq(_run_full_demo(7), _run_full_demo(7))
	assert_ne(_run_full_demo(7), _run_full_demo(8))
