extends GutTest
## États : Poison, Brûlure, Rage, Désarmé (GDD §10).

const H := preload("res://tests/combat_helper.gd")


func test_poison_hits_then_decreases_and_ignores_block() -> void:
	var e := H.setup()
	var boss := e.boss
	e.apply_status(boss, "poison", 3)
	e.apply_status(boss, "poison", 1)  # les valeurs s'additionnent
	boss.block = 10
	H.pass_to(e, boss)  # début du tour du boss : block perdu, puis 4 poison
	assert_eq(boss.hp, 26)
	assert_eq(boss.status("poison"), 3)


func test_poison_stops_at_zero() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	e.apply_status(hero, "poison", 1)
	H.pass_to(e, e.boss)
	H.pass_to(e, hero)
	assert_eq(hero.hp, 24)
	assert_false(hero.statuses.has("poison"))


func test_brulure_stays_and_uses_target_multipliers() -> void:
	var e := H.setup()
	e.apply_status(e.boss, "brulure", 2)
	H.pass_to(e, e.boss)
	assert_eq(e.boss.hp, 26, "Liche : feu ×2, aussi sur les états")
	assert_eq(e.boss.status("brulure"), 2, "la Brûlure dure jusqu'à la fin du combat")


func test_status_kill_skips_turn_and_ends_combat() -> void:
	var e := H.setup()
	e.boss.hp = 2
	e.apply_status(e.boss, "poison", 3)
	H.pass_to(e, e.boss)
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_eq(H.events(e, "turn_skipped").size(), 1)


func test_rage_ends_with_bearer_turn() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.play(e, hero, "rage")
	assert_eq(hero.status("rage"), 2)
	e.end_turn(hero)
	assert_eq(hero.status("rage"), 0)


func test_rage_received_out_of_turn_lasts_until_end_of_next_turn() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.pass_to(e, e.boss)
	e.apply_status(hero, "rage", 2)
	H.pass_to(e, hero)
	assert_eq(hero.status("rage"), 2, "toujours là pendant son tour")
	e.end_turn(hero)
	assert_eq(hero.status("rage"), 0)


func test_lancer_disarms_the_thrower_for_next_turn_only() -> void:
	var e := H.setup(1, "liche", "lance")
	var hero := e.heroes[0]
	var lancer: CardInstance = hero.hand.filter(func(c): return c.def.id == "lancer")[0]
	hero.pm = 1
	assert_true(e.play_card(hero, lancer.uid, e.boss).ok)
	assert_eq(e.boss.hp, 22, "Lancer : 8 dégâts")
	var slash := H.give(e, hero, "slash")
	assert_eq(e.can_play(hero, slash, e.boss), "", "encore armé pendant ce tour")
	H.pass_to(e, e.boss)
	H.pass_to(e, hero)
	assert_true(hero.disarmed_active)
	slash = H.give(e, hero, "slash")  # la main a été défaussée au début du tour
	assert_string_contains(e.can_play(hero, slash, e.boss), "Désarmé")
	H.pass_to(e, e.boss)
	H.pass_to(e, hero)
	assert_false(hero.disarmed_active)
	slash = H.give(e, hero, "slash")
	assert_eq(e.can_play(hero, slash, e.boss), "")


func test_venin_poisons_on_each_attack_hit() -> void:
	# Venin + Combo = 3 Poison (GDD §6).
	var e := H.setup()
	var hero := e.heroes[0]
	H.play(e, hero, "venin")
	H.play(e, hero, "combo", e.boss)
	assert_eq(e.boss.status("poison"), 3)
