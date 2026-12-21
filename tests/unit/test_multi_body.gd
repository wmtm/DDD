extends GutTest
## Boss à plusieurs corps : Champions des ombres, Renégat et épée volante (GDD §4).

const H := preload("res://tests/combat_helper.gd")


func _board(e: CombatEngine, rows: String) -> void:
	var d := H.data()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	b.tile_defs = d.tile_effects
	e.board = b


# --- Champions des ombres ---

func test_champions_party() -> void:
	var party := H.data().make_boss_party("champions_ombres")
	assert_eq(party.size(), 4)
	assert_eq(party[0].deck.size(), 15, "un seul deck de 15 cartes")
	assert_eq(party[1].deck.size(), 0)
	assert_same(party[0].shared_hp, party[3].shared_hp)
	assert_eq(party[2].pa_per_turn, 2)
	assert_eq(party[2].pm_per_turn, 3)


func test_champions_share_draw_pile_and_draw_three() -> void:
	var e := H.setup(1, "champions_ombres")
	var c1 := e.boss
	var c2 := e.boss_bodies[1]
	assert_same(c1.draw_pile, c2.draw_pile, "une pioche commune")
	H.pass_to(e, c1)
	assert_eq(c1.hand.size(), 3)
	H.pass_to(e, c2)
	assert_eq(c2.hand.size(), 3, "une main chacun")
	assert_eq(c1.draw_pile.size() + c1.discard_pile.size() + c1.hand.size() + c2.hand.size()
		+ e.boss_bodies[2].hand.size() + e.boss_bodies[3].hand.size(), 15)


func test_shared_hp_pool_and_scaling() -> void:
	var e3 := H.setup(3, "champions_ombres")
	assert_eq(e3.boss.shared_hp.hp, 45, "30 + 15 pour le 3e héros, une seule fois")
	var e := H.setup(1, "champions_ombres")
	var c2 := e.boss_bodies[1]
	e.resolve_hit(null, c2, [{"element": "physique", "value": 7}], "attaque", false)
	assert_eq(e.boss.shared_hp.hp, 23)
	assert_eq(e.boss.hp, 23, "tous les Champions affichent la réserve")


func test_zone_hits_each_champion_once() -> void:
	var e := H.setup(1, "champions_ombres", "trancheuse_dragon")
	_board(e, "...\n...")
	var h := e.heroes[0]
	h.pa = 10
	e.board.place(h, Vector2i(1, 1))
	e.board.place(e.boss, Vector2i(1, 0))
	e.board.place(e.boss_bodies[1], Vector2i(0, 0))
	var card := H.give(e, h, "slash")
	assert_true(e.play_card_at(h, card.uid, Vector2i(1, 0), true).ok)
	var hits := H.events(e, "hit_resolved").filter(func(ev): return ev.get("hp_lost", 0) > 0)
	assert_eq(hits.size(), 2, "deux Champions touchés : deux fois les dégâts")
	assert_eq(e.boss.shared_hp.hp, 30 - hits[0].hp_lost - hits[1].hp_lost)


func test_pool_below_living_count_kills_last_damaged() -> void:
	var e := H.setup(1, "champions_ombres")
	var c3 := e.boss_bodies[2]
	e.resolve_hit(null, e.boss, [{"element": "physique", "value": 20}], "attaque", false)
	e.resolve_hit(null, c3, [{"element": "physique", "value": 7}], "attaque", false)
	# Réserve 3, 4 Champions en vie : le dernier touché (Champion 3) meurt.
	assert_false(c3.alive)
	assert_eq(e.boss.shared_hp.alive_members().size(), 3)
	assert_eq(e.state, CombatEngine.State.RUNNING)


func test_rune_kills_one_champion_pool_unchanged_and_victory_when_all_dead() -> void:
	var e := H.setup(1, "champions_ombres")
	e.kill(e.boss_bodies[1])
	assert_eq(e.boss.shared_hp.hp, 30, "la réserve ne change pas")
	assert_eq(e.state, CombatEngine.State.RUNNING)
	e.resolve_hit(null, e.boss, [{"element": "physique", "value": 30}], "attaque", false)
	assert_eq(e.state, CombatEngine.State.VICTORY, "réserve à 0 : tous meurent")


func test_war_cry_and_courage_cry() -> void:
	var e := H.setup(1, "champions_ombres")
	H.pass_to(e, e.boss)
	var c1 := e.boss
	c1.pa = 10
	var cry := e.data.new_card("cri_guerre")
	c1.hand.append(cry)
	assert_true(e.play_card(c1, cry.uid).ok)
	for m in e.boss_bodies:
		assert_eq(m.status("rage"), 2)
	e.resolve_hit(null, c1, [{"element": "physique", "value": 3}], "attaque", false)
	var courage := e.data.new_card("cri_courage")
	c1.hand.append(courage)
	assert_true(e.play_card(c1, courage.uid).ok)
	assert_eq(e.boss.shared_hp.hp, 30, "+5, sans dépasser le maximum")


# --- Le Renégat et l'épée volante ---

func test_renegade_party_and_turn_order() -> void:
	var e := H.setup(1, "renegat")
	var sword := e.boss_bodies[1]
	assert_true(sword.invulnerable)
	assert_eq(e.turn_order.find(sword), e.turn_order.find(e.boss) - 1, "l'épée joue juste avant le Renégat")
	var d := H.data()
	var party := d.make_boss_party("renegat")
	var eng := CombatEngine.new(d, 7)
	eng.start_combat([d.make_hero("h", "H", "baton_style")] as Array[Combatant], party[0], [], party.slice(1))
	assert_eq(eng.turn_order.find(party[1]), eng.turn_order.find(party[0]) - 1, "aussi avec l'initiative tirée")


func test_sword_gives_its_remaining_pm_to_the_renegade() -> void:
	var e := H.setup(1, "renegat")
	var sword := e.boss_bodies[1]
	H.pass_to(e, sword)
	assert_eq(sword.pm, 4)
	assert_eq(sword.pa, 0)
	assert_eq(sword.hand.size(), 0, "ne pioche pas")
	sword.pm = 1  # elle a marché de 3 cases
	e.end_turn(sword)
	assert_eq(e.current_actor(), e.boss)
	assert_eq(e.boss.pm, 1, "le Renégat reçoit le PM restant")


func test_sword_takes_no_damage_and_cannot_die() -> void:
	var e := H.setup(1, "renegat")
	var sword := e.boss_bodies[1]
	e.resolve_hit(null, sword, [{"element": "physique", "value": 50}], "attaque", false)
	assert_true(sword.alive)
	e.kill(sword)
	assert_true(sword.alive, "la Rune de Ténèbres ne lui fait rien")
	e.apply_status(sword, "poison", 3)
	e.apply_status(sword, "rage", 2)
	assert_eq(sword.status("poison"), 0)
	assert_eq(sword.status("rage"), 2, "elle peut recevoir de la Rage")


func test_renegade_death_wins_and_removes_the_sword() -> void:
	var e := H.setup(1, "renegat")
	_board(e, "....")
	var sword := e.boss_bodies[1]
	e.board.place(sword, Vector2i(3, 0))
	e.board.place(e.boss, Vector2i(2, 0))
	e.resolve_hit(null, e.boss, [{"element": "physique", "value": 99}], "attaque", false)
	assert_eq(e.state, CombatEngine.State.VICTORY)
	assert_false(e.board.is_on_board(sword))


func _renegade_on_board(rows: String, renegade: Vector2i, sword_pos: Vector2i, hero: Vector2i) -> CombatEngine:
	var e := H.setup(1, "renegat")
	_board(e, rows)
	e.board.place(e.heroes[0], hero)
	e.board.place(e.boss, renegade)
	e.board.place(e.boss_bodies[1], sword_pos)
	H.pass_to(e, e.boss)
	e.boss.pa = 10
	return e


func _boss_play(e: CombatEngine, card_id: String, cell: Vector2i, options := {}) -> Dictionary:
	var card := e.data.new_card(card_id)
	e.boss.hand.append(card)
	return e.play_card_at(e.boss, card.uid, cell, true, options)


func test_sword_attacks_from_the_sword() -> void:
	# Le Renégat est loin ; l'épée est au contact du héros.
	var e := _renegade_on_board("........", Vector2i(0, 0), Vector2i(4, 0), Vector2i(5, 0))
	var hp := e.heroes[0].hp
	assert_true(_boss_play(e, "estoc", Vector2i(5, 0)).ok, "portée 1 depuis l'épée")
	assert_eq(hp - e.heroes[0].hp, 2)
	var far := _renegade_on_board("......", Vector2i(4, 0), Vector2i(0, 0), Vector2i(5, 0))
	assert_eq(_boss_play(far, "tranche", Vector2i(5, 0)).reason, "trop loin", "trop loin de l'épée")


func test_only_the_sword_rage_counts() -> void:
	var e := _renegade_on_board("......", Vector2i(0, 0), Vector2i(4, 0), Vector2i(5, 0))
	e.apply_status(e.boss, "rage", 5)
	e.apply_status(e.boss_bodies[1], "rage", 1)
	var hp := e.heroes[0].hp
	assert_true(_boss_play(e, "tranche", Vector2i(5, 0)).ok)
	assert_eq(hp - e.heroes[0].hp, 5, "4 + 1 Rage de l'épée")


func test_estoc_pushes_from_the_sword() -> void:
	var e := _renegade_on_board("........", Vector2i(0, 0), Vector2i(2, 0), Vector2i(3, 0))
	assert_true(_boss_play(e, "estoc", Vector2i(3, 0)).ok)
	assert_eq(e.board.position_of(e.heroes[0]), Vector2i(5, 0), "poussé de 2 en s'éloignant de l'épée")


func test_percee_and_viens() -> void:
	var e := _renegade_on_board("........\n........", Vector2i(0, 1), Vector2i(0, 0), Vector2i(2, 0))
	var sword := e.boss_bodies[1]
	var hp := e.heroes[0].hp
	var six: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0)]
	assert_true(_boss_play(e, "percee", Vector2i(0, 0), {"path": six}).ok)
	assert_eq(e.board.position_of(sword), Vector2i(6, 0))
	assert_eq(hp - e.heroes[0].hp, 4, "traversé une fois : 4 dégâts")
	var back: Array[Vector2i] = [Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0), Vector2i(2, 0)]
	assert_ne(_boss_play(e, "viens", Vector2i(0, 0), {"path": back}).reason, "", "le héros bloque : chemin pas libre")
	var free: Array[Vector2i] = [Vector2i(6, 1), Vector2i(5, 1), Vector2i(4, 1), Vector2i(3, 1)]
	assert_true(_boss_play(e, "viens", Vector2i(0, 0), {"path": free}).ok)
	assert_eq(e.board.position_of(sword), Vector2i(3, 1))


func test_protege_gives_block_if_sword_adjacent() -> void:
	var e := _renegade_on_board(".....", Vector2i(1, 0), Vector2i(2, 0), Vector2i(4, 0))
	assert_true(_boss_play(e, "protege", Vector2i(1, 0)).ok)
	e.end_turn(e.boss)
	assert_eq(e.boss.block, 10)
	var f := _renegade_on_board(".....", Vector2i(0, 0), Vector2i(2, 0), Vector2i(4, 0))
	assert_true(_boss_play(f, "protege", Vector2i(0, 0)).ok)
	f.end_turn(f.boss)
	assert_eq(f.boss.block, 0, "épée pas adjacente : rien")


func test_percee_is_an_attack_with_the_sword_rage() -> void:
	var e := _renegade_on_board("........\n........", Vector2i(0, 1), Vector2i(0, 0), Vector2i(2, 0))
	e.apply_status(e.boss_bodies[1], "rage", 2)
	var hp := e.heroes[0].hp
	var six: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0)]
	assert_true(_boss_play(e, "percee", Vector2i(0, 0), {"path": six}).ok)
	assert_eq(hp - e.heroes[0].hp, 6, "4 + 2 Rage de l'épée")


func test_renegade_frees_the_stuck_sword_with_an_attack() -> void:
	var e := _renegade_on_board(".....", Vector2i(0, 0), Vector2i(3, 0), Vector2i(4, 0))
	var sword := e.boss_bodies[1]
	assert_true(e.apply_stuck(sword, e.heroes[0]))
	assert_true(e.is_stuck(sword))
	var skill := e.data.new_card("protege")
	e.boss.hand.append(skill)
	assert_false(e.free_from_stuck(e.boss, skill.uid, sword).ok, "il faut une ATTAQUE")
	var attack := e.data.new_card("tranche")
	e.boss.hand.append(attack)
	assert_true(e.free_from_stuck(e.boss, attack.uid, sword).ok)
	assert_false(e.is_stuck(sword))
	assert_true(e.boss.discard_pile.has(attack))
