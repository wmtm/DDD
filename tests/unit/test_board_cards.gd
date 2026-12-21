extends GutTest
## Jouer les cartes sur le plateau : portée, zones, poussées, déplacements (GDD §3, §6, §9).

const H := preload("res://tests/combat_helper.gd")


func _engine(rows: String, weapon := "baton_style", hero_pos := Vector2i(0, 0), boss_pos := Vector2i(1, 0)) -> CombatEngine:
	var d := H.data()
	var e := H.setup(1, "liche", weapon)
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.safe_drop = d.setting("hauteur_descente_sans_degats")
	b.height_fall_base = d.setting("hauteur_chute_base")
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	b.tile_defs = d.tile_effects
	e.board = b
	b.place(e.heroes[0], hero_pos)
	if boss_pos != Vector2i(-1, -1):
		b.place(e.boss, boss_pos)
	e.heroes[0].pa = 20
	e.heroes[0].pm = 20
	return e


func _enemy(e: CombatEngine, p: Vector2i, hp := 50) -> Combatant:
	var m := Combatant.new()
	m.id = "m%d%d" % [p.x, p.y]
	m.team = Combatant.TEAM_BOSS
	m.hp = hp
	m.hp_max = hp
	e.board.place(m, p)
	return m


func _play(e: CombatEngine, card_id: String, cell: Vector2i, options := {}) -> Dictionary:
	var h := e.heroes[0]
	var card := H.give(e, h, card_id)
	return e.play_card_at(h, card.uid, cell, true, options)


func test_range_and_line_of_sight() -> void:
	var e := _engine("......", "arc_roncier", Vector2i(0, 0), Vector2i(5, 0))
	assert_eq(_play(e, "slash", Vector2i(5, 0)).reason, "trop loin", "Arc 2-4 : 5 cases")
	var f := _engine("..#..", "arc_roncier", Vector2i(0, 0), Vector2i(3, 0))
	assert_eq(_play(f, "slash", Vector2i(3, 0)).reason, "pas de ligne de tir")
	var g := _engine(".....", "arc_roncier", Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(_play(g, "slash", Vector2i(1, 0)).reason, "trop près")
	var hp := g.boss.hp
	g.board.remove(g.boss)
	g.board.place(g.boss, Vector2i(3, 0))
	assert_true(_play(g, "slash", Vector2i(3, 0)).ok)
	assert_lt(g.boss.hp, hp)


func test_attack_an_empty_cell() -> void:
	var e := _engine("...", "baton_style", Vector2i(0, 0), Vector2i(2, 0))
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok, "on peut attaquer une case vide")


func test_sweep_one_roll_for_the_whole_zone() -> void:
	var e := _engine("...\n...", "trancheuse_dragon", Vector2i(1, 1), Vector2i(1, 0))
	var m1 := _enemy(e, Vector2i(0, 0))
	var m2 := _enemy(e, Vector2i(2, 0))
	var hp := e.boss.hp
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	assert_eq(50 - m1.hp, 50 - m2.hp, "le même jet pour toute la zone")
	assert_gt(50 - m1.hp, 0)
	assert_gt(hp - e.boss.hp, 0)


func test_zone_hits_destructible_obstacles() -> void:
	var e := _engine("o.o\n...", "trancheuse_dragon", Vector2i(1, 1), Vector2i(-1, -1))
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	assert_lt(e.board.cell(Vector2i(0, 0)).obstacle_hp, 10)
	assert_lt(e.board.cell(Vector2i(2, 0)).obstacle_hp, 10)


func test_bomb_on_own_cell_hits_the_caster() -> void:
	var e := _engine(".....\n.....\n.....", "baton_style", Vector2i(2, 1), Vector2i(4, 1))
	var h := e.heroes[0]
	var hp := h.hp
	assert_true(_play(e, "bombe_artisanale", Vector2i(2, 1)).ok)
	assert_lt(h.hp, hp, "au centre de l'explosion")


func test_self_zone_excludes_the_caster() -> void:
	var e := _engine("...\n...\n...", "baton_style", Vector2i(1, 1), Vector2i(0, 0))
	var m := _enemy(e, Vector2i(2, 2))
	var h := e.heroes[0]
	var hp := h.hp
	assert_true(_play(e, "pique_glace", Vector2i(1, 1)).ok)
	assert_eq(h.hp, hp, "lanceur exclu")
	assert_lt(m.hp, 50)


func test_skill_zone_gives_status_to_everyone_in_it() -> void:
	# Vieille Flasque : chaque personnage de la croix, lanceur compris s'il y est.
	var e := _engine(".....", "baton_style", Vector2i(1, 0), Vector2i(3, 0))
	assert_true(_play(e, "vieille_flasque", Vector2i(2, 0)).ok)
	assert_eq(e.boss.status("poison"), 4)
	assert_eq(e.heroes[0].status("poison"), 4, "le lanceur est dans la croix")


func test_push_card_uses_strength() -> void:
	var e := _engine(".........", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	e.heroes[0].strength = 2
	assert_true(_play(e, "pousser", Vector2i(1, 0)).ok)
	assert_eq(e.board.position_of(e.boss), Vector2i(6, 0), "3 + FOR 2 = 5 cases")


func test_javelin_pushes_only_if_it_touched() -> void:
	var e := _engine("..........", "baton_style", Vector2i(0, 0), Vector2i(2, 0))
	assert_true(_play(e, "javelot_givre", Vector2i(2, 0)).ok)
	assert_eq(e.board.position_of(e.boss), Vector2i(5, 0))


func test_mandale_pushes_each_character_touched() -> void:
	var e := _engine("....\n....\n....\n....\n....", "trancheuse_dragon", Vector2i(1, 4), Vector2i(1, 3))
	var m := _enemy(e, Vector2i(2, 3))
	assert_true(_play(e, "mandale", Vector2i(1, 3)).ok)
	assert_eq(e.board.position_of(e.boss), Vector2i(1, 0), "poussé de 3 vers le haut")
	assert_eq(e.board.position_of(m), Vector2i(2, 0))


func test_harpoon_pulls_then_sticks() -> void:
	var e := _engine("......", "baton_style", Vector2i(0, 0), Vector2i(4, 0))
	assert_true(_play(e, "harpon", Vector2i(4, 0)).ok)
	assert_eq(e.board.position_of(e.boss), Vector2i(1, 0))
	assert_true(e.is_stuck(e.boss))


func test_tackle_sticks_the_target_cell_only() -> void:
	var e := _engine("...\n...", "trancheuse_dragon", Vector2i(1, 1), Vector2i(1, 0))
	var m := _enemy(e, Vector2i(0, 0))
	assert_true(_play(e, "plaquage", Vector2i(1, 0)).ok)
	assert_true(e.is_stuck(e.boss))
	assert_false(e.is_stuck(m), "case latérale : pas adjacente")


func test_pirouette_and_grand_allegro() -> void:
	var e := _engine("......", "baton_style", Vector2i(0, 0), Vector2i(5, 0))
	assert_eq(_play(e, "pirouette", Vector2i(5, 0)).reason, "la case doit être libre")
	assert_true(_play(e, "pirouette", Vector2i(3, 0)).ok)
	assert_eq(e.board.position_of(e.heroes[0]), Vector2i(3, 0))
	var rows := ".......\n.......\n.......\n.......\n.......\n......."
	var g := _engine(rows, "baton_style", Vector2i(3, 5), Vector2i(3, 3))
	var hp := g.boss.hp
	var h := g.heroes[0]
	var hhp := h.hp
	assert_true(_play(g, "grand_allegro", Vector2i(3, 0)).ok)
	assert_eq(g.board.position_of(h), Vector2i(3, 0))
	assert_lt(g.boss.hp, hp, "le boss est dans le losange")
	assert_eq(h.hp, hhp, "le Danseur n'est pas touché")


func test_charge_moves_then_hits_in_front() -> void:
	var e := _engine("......", "baton_style", Vector2i(0, 0), Vector2i(4, 0))
	var hp := e.boss.hp
	assert_eq(_play(e, "charge", Vector2i(0, 0)).reason, "choisissez une direction")
	assert_true(_play(e, "charge", Vector2i(0, 0), {"dir": Vector2i(1, 0)}).ok)
	assert_eq(e.board.position_of(e.heroes[0]), Vector2i(3, 0))
	assert_eq(hp - e.boss.hp, 3)


func test_storm_tale_hits_at_each_passage() -> void:
	var e := _engine("....\n....", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	var hp := e.boss.hp
	var path: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(1, 1)]
	assert_true(_play(e, "recit_tempetes", Vector2i(0, 0), {"path": path}).ok)
	assert_eq(e.board.position_of(h), Vector2i(1, 1))
	var hits := H.events(e, "hit_resolved").filter(func(ev): return ev.target == e.boss.id)
	assert_eq(hits.size(), 2, "2 passages sur le boss")
	assert_lt(e.boss.hp, hp)
	assert_eq(h.turn_weapon_attack_cards, 1, "une seule attaque avec l'arme")


func test_storm_staff_pushes_by_damage() -> void:
	var e := _engine("............", "baton_tempetes", Vector2i(0, 0), Vector2i(1, 0))
	var hp := e.boss.hp
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	var dealt := hp - e.boss.hp
	assert_eq(e.board.position_of(e.boss), Vector2i(1 + dealt, 0), "poussé de la valeur du coup")


func test_dodge_moves_the_bearer_away() -> void:
	var e := _engine(".....", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	e.boss.armed_reaction = e.data.new_card("esquive")
	var hp := e.boss.hp
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	assert_eq(e.boss.hp, hp, "coup annulé")
	assert_eq(e.board.position_of(e.boss), Vector2i(2, 0), "recule d'une case")
	# Case de recul bloquée : ne se déclenche pas et reste armée.
	var f := _engine("..#", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	f.boss.armed_reaction = f.data.new_card("esquive")
	hp = f.boss.hp
	assert_true(_play(f, "slash", Vector2i(1, 0)).ok)
	assert_lt(f.boss.hp, hp)
	assert_not_null(f.boss.armed_reaction, "reste armée")


func test_unsupported_card_is_refused_with_reason() -> void:
	var e := _engine("...", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	var r := _play(e, "intervention_divine", Vector2i(0, 0))
	assert_false(r.ok)
	assert_string_contains(r.reason, "gain_tatouage_aleatoire")


func test_melee_height_gap_refused() -> void:
	var e := _engine("..\n[hauteurs]\n03", "baton_style", Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(_play(e, "slash", Vector2i(1, 0)).reason, "trop grand écart de hauteur pour le corps à corps")


func test_martache_offers_a_push() -> void:
	var e := _engine(".....", "martache", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	assert_eq(H.events(e, "choice_offered").back().kind, "poussee_martache")
	assert_true(e.optional_push(h, true).ok)
	assert_eq(e.board.position_of(e.boss), Vector2i(2, 0), "poussé d'1 case")
	assert_false(e.optional_push(h, true).ok, "une seule fois")
	var f := _engine(".....", "martache", Vector2i(0, 0), Vector2i(1, 0))
	assert_true(_play(f, "slash", Vector2i(1, 0)).ok)
	f.move(f.heroes[0], Vector2i(0, 0))  # (refusé : déjà sur la case) ; on joue une autre carte
	assert_true(_play(f, "defense", Vector2i(0, 0)).ok)
	assert_false(f.optional_push(f.heroes[0], true).ok, "une autre action ferme la demande")


func test_dancer_weapon_doubles_hits() -> void:
	var e := _engine("...", "arme_danseur_foudre", Vector2i(0, 0), Vector2i(1, 0))
	assert_true(_play(e, "slash", Vector2i(1, 0)).ok)
	var hits := H.events(e, "hit_resolved").filter(func(ev): return ev.target == e.boss.id)
	assert_eq(hits.size(), 2, "Slash : 2 coups")
