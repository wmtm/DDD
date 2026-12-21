extends GutTest
## Marche : chemin, PM, hauteurs, sens uniques (GDD §3, §9).

const H := preload("res://tests/combat_helper.gd")


func _board(rows: String) -> Board:
	var d := H.data()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.safe_drop = d.setting("hauteur_descente_sans_degats")
	b.height_fall_base = d.setting("hauteur_chute_base")
	b.tile_defs = d.tile_effects
	return b


func test_shortest_path_around_a_wall() -> void:
	var b := _board("...\n.#.\n...")
	var r := b.find_path(Vector2i(0, 1), Vector2i(2, 1), 9)
	assert_eq(r.path.size(), 4, "contourne le mur")
	assert_eq(r.path[-1], Vector2i(2, 1))


func test_tie_starts_horizontally() -> void:
	# GDD §9 : à égalité parfaite, on commence à l'horizontale.
	var b := _board("...\n...\n...")
	var r := b.find_path(Vector2i(0, 0), Vector2i(2, 2), 9)
	assert_eq(r.path, [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)] as Array[Vector2i])
	var up := b.find_path(Vector2i(2, 2), Vector2i(0, 0), 9)
	assert_eq(up.path[0], Vector2i(1, 2), "vers la gauche d'abord")


func test_avoids_negative_effects_first() -> void:
	# Chemin court mais avec une chute de 3 niveaux, ou chemin plus long sans dégâts.
	var b := _board("....\n....\n[hauteurs]\n3300\n3210")
	var r := b.find_path(Vector2i(1, 0), Vector2i(2, 0), 9)
	assert_eq(r.damage, 0, "le chemin sans dégâts")
	assert_eq(r.path, [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 0)] as Array[Vector2i])


func test_damaging_path_when_nothing_else_fits_the_pm() -> void:
	var b := _board("....\n....\n[hauteurs]\n3300\n3210")
	var r := b.find_path(Vector2i(1, 0), Vector2i(2, 0), 1)
	assert_eq(r.damage, 4, "avec 1 PM, seul le saut de 3 niveaux arrive (3 + 1)")


func test_pm_limit_characters_and_climbing() -> void:
	var b := _board("....\n[hauteurs]\n0020")
	assert_true(b.find_path(Vector2i(0, 0), Vector2i(3, 0), 2).is_empty(), "3 cases avec 2 PM : non")
	assert_true(b.find_path(Vector2i(0, 0), Vector2i(3, 0), 9).is_empty(), "0 -> 2 : paroi, pas d'autre chemin")
	var c := _board("...")
	var x := Combatant.new()
	c.place(x, Vector2i(1, 0))
	assert_true(c.find_path(Vector2i(0, 0), Vector2i(2, 0), 9).is_empty(), "on ne traverse pas un personnage")
	assert_true(c.find_path(Vector2i(0, 0), Vector2i(1, 0), 9).is_empty(), "ni ne s'arrête dessus")


func test_one_way_and_immediate_move_tiles() -> void:
	var b := _board("...\n.<.\n...")
	var r := b.find_path(Vector2i(0, 1), Vector2i(2, 1), 9)
	assert_eq(r.path.size(), 4, "« < » ne s'entre pas vers la droite : on contourne")
	var t := _board("...\n.→.\n...")
	var r2 := t.find_path(Vector2i(0, 1), Vector2i(2, 1), 9)
	assert_false(Vector2i(1, 1) in r2.path, "assez de PM : on contourne la flèche")
	assert_false(r2.stopped_on_arrow)
	assert_eq(t.find_path(Vector2i(0, 1), Vector2i(1, 1), 9).path, [Vector2i(1, 1)] as Array[Vector2i],
		"on peut s'arrêter sur une flèche")


func test_arrow_on_the_only_path_stops_the_walk() -> void:
	# GDD §9 : seul chemin possible avec ses PM -> il passe sur la flèche et s'y arrête.
	var t := _board("...\n.→.\n...")
	var r := t.find_path(Vector2i(0, 1), Vector2i(2, 1), 2)
	assert_eq(r.path, [Vector2i(1, 1)] as Array[Vector2i])
	assert_true(r.stopped_on_arrow)


func test_reachable_cells() -> void:
	var b := _board("....\n.#..")
	var r := b.reachable_cells(Vector2i(0, 0), 2)
	assert_eq(r.size(), 3, "(1,0), (2,0), (0,1)")
	assert_false(r.has(Vector2i(1, 1)), "mur")


func _engine_on(rows: String, pos: Vector2i) -> CombatEngine:
	var e := H.setup()
	e.board = _board(rows)
	e.board.place(e.current_actor(), pos)
	return e


func test_engine_move_spends_pm_and_emits_steps() -> void:
	var e := _engine_on("....\n....", Vector2i(0, 0))
	var h := e.current_actor()
	assert_eq(h.pm, 2)
	var r := e.move(h, Vector2i(1, 1))
	assert_true(r.ok)
	assert_eq(h.pm, 0)
	assert_eq(e.board.position_of(h), Vector2i(1, 1))
	var moves := e.event_log.filter(func(ev): return ev.type == "moved")
	assert_eq(moves.size(), 2, "case par case")
	assert_false(e.move(h, Vector2i(2, 1)).ok, "plus de PM")


func test_engine_move_then_play_then_move_again() -> void:
	var e := _engine_on(".....", Vector2i(0, 0))
	var h := e.current_actor()
	h.pm = 4
	assert_true(e.move(h, Vector2i(1, 0)).ok)
	var card := H.give(e, h, "defense")
	assert_true(e.play_card(h, card.uid).ok)
	assert_true(e.move(h, Vector2i(3, 0)).ok, "on peut se redéplacer")
	assert_eq(h.pm, 1)


func test_engine_height_fall_without_confirmation_hits_block() -> void:
	# GDD §9 : pas de confirmation, même si le chemin fait des dégâts de chute.
	var e := _engine_on("..\n[hauteurs]\n40", Vector2i(0, 0))
	var h := e.current_actor()
	h.block = 2
	var hp := h.hp
	assert_true(e.move(h, Vector2i(1, 0)).ok)
	# 4 niveaux : 3 + 2 = 5 dégâts, 2 bloqués.
	assert_eq(h.block, 0)
	assert_eq(h.hp, hp - 3)


func test_engine_walk_stops_on_arrow_and_keeps_pm() -> void:
	var e := _engine_on("...\n.→.\n...", Vector2i(0, 1))
	var h := e.current_actor()
	var r := e.move(h, Vector2i(2, 1))
	assert_true(r.ok)
	assert_true(r.stopped_on_arrow)
	assert_eq(e.board.position_of(h), Vector2i(2, 1), "la flèche l'a déplacé d'1 case vers la droite")
	assert_eq(h.pm, 1, "1 PM dépensé, 1 gardé")


func test_engine_move_refused_when_not_your_turn() -> void:
	var e := _engine_on("...", Vector2i(0, 0))
	var other := e.boss
	e.board.place(other, Vector2i(2, 0))
	assert_false(e.move(other, Vector2i(1, 0)).ok)
