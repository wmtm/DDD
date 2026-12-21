extends GutTest
## Minions et invocations (GDD §4) : données, attaque fixe, gimmicks, invocations dans l'ordre du tour.

const H := preload("res://tests/combat_helper.gd")


func _board(e: CombatEngine, rows: String) -> void:
	var d := H.data()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	b.tile_defs = d.tile_effects
	e.board = b


## Combat avec un plateau : ordre fixe héros, boss, minions. C'est le tour du héros.
func _setup(boss_id: String, minion_ids: Array, rows: String) -> CombatEngine:
	var d := H.data()
	var heroes: Array[Combatant] = [d.make_hero("h1", "Héros 1", "baton_style")]
	var party := d.make_boss_party(boss_id)
	var boss: Combatant = party[0]
	var list: Array[Combatant] = []
	for i in minion_ids.size():
		list.append(d.make_minion(minion_ids[i], i + 1))
	var order: Array[Combatant] = heroes.duplicate()
	order.append(boss)
	order.append_array(list)
	var e := CombatEngine.new(d, 1)
	_board(e, rows)
	e.start_combat(heroes, boss, order, party.slice(1), list)
	return e


func _minion_turn(e: CombatEngine, m: Combatant) -> void:
	H.pass_to(e, m)
	assert_eq(e.current_actor(), m)


# --- Données ---

func test_minion_from_data() -> void:
	var d := H.data()
	var o := d.make_minion("orizuru", 2)
	assert_eq(o.id, "orizuru_2")
	assert_true(o.is_minion)
	assert_eq(o.team, Combatant.TEAM_BOSS)
	assert_eq([o.hp, o.pa_per_turn, o.pm_per_turn], [1, 1, 3])
	assert_eq([o.attack_damage, o.attack_element, o.attack_range_min, o.attack_range_max], [1, "feu", 1, 3])
	assert_eq(o.attack_type, "distance")
	assert_true(o.fly_over_holes)
	var dyn := d.make_minion("dynamo_musicale")
	assert_eq(dyn.attack_type, "aucun")
	assert_false(d.make_minion("squelette").fly_over_holes)


func test_starting_minions_and_summon_type() -> void:
	var d := H.data()
	var list := d.make_starting_minions("liche")
	assert_eq(list.size(), 4)
	assert_eq(list[3].id, "squelette_4")
	assert_true(d.make_starting_minions("champions_ombres").is_empty(), "Champions : aucun minion")
	assert_eq(d.make_boss("grand_mage").summon_type, "orizuru")


func test_starting_minions_roll_their_initiative() -> void:
	# GDD §4 : les minions de départ tirent leur place comme les héros.
	var d := H.data()
	var heroes: Array[Combatant] = [d.make_hero("h1", "Héros 1", "baton_style")]
	var list := d.make_starting_minions("liche")
	var e := CombatEngine.new(d, 5)
	e.start_combat(heroes, d.make_boss("liche"), [], [], list)
	assert_eq(e.turn_order.size(), 6)
	for m in list:
		assert_true(e.turn_order.has(m))


# --- Attaque et gimmicks ---

func test_squelette_sticks_on_unblocked_damage() -> void:
	var e := _setup("liche", ["squelette"], "...")
	var hero := e.heroes[0]
	var m := e.minions[0]
	e.board.place(hero, Vector2i(0, 0))
	e.board.place(m, Vector2i(1, 0))
	e.board.place(e.boss, Vector2i(2, 0))
	_minion_turn(e, m)
	var hp := hero.hp
	assert_true(e.minion_attack(m, Vector2i(0, 0)).ok)
	assert_eq(hp - hero.hp, 1)
	assert_true(e.is_stuck(hero), "dégâts non bloqués : Coincé")
	assert_eq(e.minion_attack(m, Vector2i(0, 0)).reason, "pas assez de PA", "une attaque par tour (1 PA)")


func test_squelette_blocked_damage_does_not_stick() -> void:
	var e := _setup("liche", ["squelette"], "...")
	var hero := e.heroes[0]
	var m := e.minions[0]
	e.board.place(hero, Vector2i(0, 0))
	e.board.place(m, Vector2i(1, 0))
	_minion_turn(e, m)
	hero.block = 5
	assert_true(e.minion_attack(m, Vector2i(0, 0)).ok)
	assert_false(e.is_stuck(hero))


func test_squelette_death_heals_the_liche() -> void:
	var e := _setup("liche", ["squelette"], "...")
	e.board.place(e.minions[0], Vector2i(1, 0))
	e.boss.hp = 20
	e.lose_hp(e.minions[0], 1)
	assert_false(e.minions[0].alive)
	assert_false(e.board.is_on_board(e.minions[0]))
	assert_eq(e.boss.hp, 21)


func test_kabris_pushes_even_when_blocked() -> void:
	var e := _setup("demon_torus", ["kabris"], "....")
	var hero := e.heroes[0]
	var m := e.minions[0]
	e.board.place(m, Vector2i(0, 0))
	e.board.place(hero, Vector2i(1, 0))
	_minion_turn(e, m)
	hero.block = 5
	assert_true(e.minion_attack(m, Vector2i(1, 0)).ok)
	assert_eq(e.board.position_of(hero), Vector2i(2, 0))


func test_gredin_steals_gold() -> void:
	var e := _setup("renegat", ["gredin"], "....")
	var hero := e.heroes[0]
	var m := e.minions[0]
	e.board.place(m, Vector2i(0, 0))
	e.board.place(hero, Vector2i(1, 0))
	_minion_turn(e, m)
	hero.gold = 3
	hero.block = 5
	assert_true(e.minion_attack(m, Vector2i(1, 0)).ok)
	assert_eq(hero.gold, 1, "bloqué compris : −2 or")
	m.pa = 1
	assert_true(e.minion_attack(m, Vector2i(1, 0)).ok)
	assert_eq(hero.gold, 0, "jamais sous 0")


func test_minion_rage_and_range() -> void:
	var e := _setup("liche", ["squelette"], ".....")
	var hero := e.heroes[0]
	var m := e.minions[0]
	e.board.place(m, Vector2i(0, 0))
	e.board.place(hero, Vector2i(3, 0))
	_minion_turn(e, m)
	assert_eq(e.minion_attack(m, Vector2i(3, 0)).reason, "trop loin")
	e.board.place(hero, Vector2i(1, 0))
	e.apply_status(m, "rage", 2)
	var hp := hero.hp
	assert_true(e.minion_attack(m, Vector2i(1, 0)).ok)
	assert_eq(hp - hero.hp, 3, "1 + 2 Rage")


func test_minion_attacks_an_obstacle() -> void:
	var e := _setup("liche", ["squelette"], ".o.")
	var m := e.minions[0]
	e.board.place(m, Vector2i(0, 0))
	_minion_turn(e, m)
	var before := e.board.cell(Vector2i(1, 0)).obstacle_hp
	assert_true(e.minion_attack(m, Vector2i(1, 0)).ok)
	assert_eq(before - e.board.cell(Vector2i(1, 0)).obstacle_hp, 1)


func test_dynamo_gives_pm_and_rage_to_allies_on_the_board() -> void:
	var e := _setup("danseur_foudre", ["dynamo_musicale", "dynamo_musicale"], ".....")
	var hero := e.heroes[0]
	var m := e.minions[0]
	var other := e.minions[1]
	e.board.place(hero, Vector2i(0, 0))
	e.board.place(e.boss, Vector2i(2, 0))
	e.board.place(m, Vector2i(4, 0))
	_minion_turn(e, m)
	var pm := m.pm
	var boss_pm := e.boss.pm
	assert_true(e.minion_attack(m, Vector2i(-5, -5)).ok, "action sans cible")
	assert_eq(m.pm, pm + 1)
	assert_eq(m.status("rage"), 1, "elle comprise")
	assert_eq(e.boss.pm, boss_pm + 1)
	assert_eq(e.boss.status("rage"), 1)
	assert_eq(hero.status("rage"), 0, "pas les héros")
	assert_eq(other.status("rage"), 0, "pas les alliés hors du plateau")


func test_orizuru_death_chain() -> void:
	# Orizuru 1 en (1,0), Orizuru 2 en (2,0), le héros en (3,0) : 1 meurt, 2 explose à son tour.
	var e := _setup("grand_mage", ["orizuru", "orizuru"], ".....")
	var hero := e.heroes[0]
	e.board.place(e.minions[0], Vector2i(1, 0))
	e.board.place(e.minions[1], Vector2i(2, 0))
	e.board.place(hero, Vector2i(3, 0))
	var hp := hero.hp
	e.lose_hp(e.minions[0], 1)
	assert_false(e.minions[1].alive, "réaction en chaîne")
	assert_eq(hp - hero.hp, 1, "1 feu de la déflagration du 2e")


func test_orizuru_flies_over_holes() -> void:
	var e := _setup("grand_mage", ["orizuru", "squelette"], "._.")
	var o := e.minions[0]
	e.board.place(o, Vector2i(0, 0))
	_minion_turn(e, o)
	assert_true(e.move(o, Vector2i(2, 0)).ok, "survole le trou")
	assert_eq(e.board.position_of(o), Vector2i(2, 0))
	assert_false(e.board.find_path(Vector2i(0, 0), Vector2i(2, 0), 3).size() > 0, "une marche normale ne passe pas")


# --- Invocations ---

func _boss_play(e: CombatEngine, card_id: String, cell: Vector2i) -> Dictionary:
	var card := e.data.new_card(card_id)
	e.boss.hand.append(card)
	return e.play_card_at(e.boss, card.uid, cell, true)


func test_invocation_plays_right_after_its_summoner_in_arrival_order() -> void:
	var e := _setup("liche", ["squelette"], "...\n...")
	var start_minion := e.minions[0]
	e.board.place(e.heroes[0], Vector2i(0, 1))
	e.board.place(e.boss, Vector2i(1, 0))
	e.board.place(start_minion, Vector2i(1, 1))
	H.pass_to(e, e.boss)
	e.boss.pa = 5
	assert_true(_boss_play(e, "invocation", Vector2i(0, 0)).ok)
	assert_eq(_boss_play(e, "invocation", Vector2i(1, 1)).reason, "la case doit être libre")
	assert_true(_boss_play(e, "invocation", Vector2i(2, 0)).ok)
	var first: Combatant = e.board.occupant_at(Vector2i(0, 0))
	var second: Combatant = e.board.occupant_at(Vector2i(2, 0))
	assert_eq(first.minion_type, "squelette")
	assert_eq(first.summoner, e.boss)
	assert_eq(first.id, "squelette_2")
	var i := e.turn_order.find(e.boss)
	assert_eq(e.turn_order.slice(i, i + 4), [e.boss, first, second, start_minion])
	e.end_turn(e.boss)
	assert_eq(e.current_actor(), first, "joue juste après son invocateur")
	assert_eq(first.pa, 1)


func test_origami_summons_an_orizuru() -> void:
	var e := _setup("grand_mage", [], "...")
	e.board.place(e.heroes[0], Vector2i(2, 0))
	e.board.place(e.boss, Vector2i(0, 0))
	H.pass_to(e, e.boss)
	assert_true(_boss_play(e, "origami", Vector2i(1, 0)).ok)
	assert_eq(e.board.occupant_at(Vector2i(1, 0)).minion_type, "orizuru")


func test_victory_removes_remaining_minions() -> void:
	var e := _setup("liche", ["squelette"], "...")
	e.board.place(e.minions[0], Vector2i(1, 0))
	e.board.place(e.boss, Vector2i(2, 0))
	e.kill(e.boss)
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_false(e.minions[0].alive)
	assert_false(e.board.is_on_board(e.minions[0]))
