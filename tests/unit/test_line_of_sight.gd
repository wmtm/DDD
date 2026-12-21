extends GutTest
## Direction, ligne de tir et portée sur le plateau (GDD §3).

const H := preload("res://tests/combat_helper.gd")


func _board(rows: String) -> Board:
	var d := H.data()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	b.tile_defs = d.tile_effects
	return b


func _someone() -> Combatant:
	var c := Combatant.new()
	c.id = "x"
	return c


func test_direction_longest_gap_wins() -> void:
	# GDD §3 : le plus grand écart décide ; diagonale parfaite : horizontale.
	assert_eq(Board.direction(Vector2i(0, 5), Vector2i(3, 4)), Vector2i(1, 0), "3 à droite, 1 en haut : droite")
	assert_eq(Board.direction(Vector2i(5, 5), Vector2i(4, 1)), Vector2i(0, -1), "1 à gauche, 4 en haut : haut")
	assert_eq(Board.direction(Vector2i(0, 5), Vector2i(2, 3)), Vector2i(1, 0), "diagonale parfaite : horizontale")
	assert_eq(Board.direction(Vector2i(4, 4), Vector2i(2, 6)), Vector2i(-1, 0))
	assert_eq(Board.direction(Vector2i(1, 1), Vector2i(1, 1)), Vector2i.ZERO)


func test_line_steps_straight_and_diagonal() -> void:
	assert_eq(Board.line_steps(Vector2i(0, 0), Vector2i(3, 0)), [[Vector2i(1, 0)], [Vector2i(2, 0)]])
	assert_eq(Board.line_steps(Vector2i(0, 0), Vector2i(1, 0)), [], "adjacent : rien entre les deux")
	# Diagonale parfaite : on passe par des coins.
	assert_eq(Board.line_steps(Vector2i(0, 0), Vector2i(2, 2)),
		[[Vector2i(1, 0), Vector2i(0, 1)], [Vector2i(1, 1)], [Vector2i(2, 1), Vector2i(1, 2)]])
	# 3 à droite, 1 en bas : une case, un coin, une case.
	assert_eq(Board.line_steps(Vector2i(0, 0), Vector2i(3, 1)),
		[[Vector2i(1, 0)], [Vector2i(2, 0), Vector2i(1, 1)], [Vector2i(2, 1)]])


func test_walls_and_characters_block_holes_do_not() -> void:
	var b := _board("..#..\n.....\n.._..")
	assert_false(b.has_line_of_sight(Vector2i(0, 0), Vector2i(4, 0)), "mur")
	assert_true(b.has_line_of_sight(Vector2i(0, 2), Vector2i(4, 2)), "trou : ne bloque pas")
	b.place(_someone(), Vector2i(2, 1))
	assert_false(b.has_line_of_sight(Vector2i(0, 1), Vector2i(4, 1)), "personnage (allié ou ennemi)")
	assert_true(b.has_line_of_sight(Vector2i(0, 1), Vector2i(2, 1)), "la cible elle-même ne se bloque pas")


func test_corner_blocks_only_if_both_cells_block() -> void:
	# GDD §3 : coin exact, bloqué seulement si les deux cases bloquent.
	var one := _board(".#.\n...\n...")
	assert_true(one.has_line_of_sight(Vector2i(0, 0), Vector2i(2, 2)), "un seul mur au coin : passe")
	var both := _board(".#.\n#..\n...")
	var center := _board("...\n.#.\n...")
	assert_false(center.has_line_of_sight(Vector2i(0, 0), Vector2i(2, 2)), "mur pile sur la diagonale : bloqué")
	assert_false(both.has_line_of_sight(Vector2i(0, 0), Vector2i(2, 2)), "deux murs au coin : bloqué")


func test_only_adjacent_high_cell_blocks() -> void:
	# GDD §3 : seule une case adjacente 4 niveaux plus haut bloque.
	var b := _board(".....\n[hauteurs]\n04000")
	assert_false(b.has_line_of_sight(Vector2i(0, 0), Vector2i(3, 0)), "falaise collée au tireur")
	var far := _board(".....\n[hauteurs]\n00400")
	assert_true(far.has_line_of_sight(Vector2i(0, 0), Vector2i(4, 0)), "falaise plus loin : ne bloque pas")


func test_targeting_melee() -> void:
	var b := _board("....\n[hauteurs]\n0230")
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(1, 0), 1, 1, false), "")
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(2, 0), 1, 1, false), "trop loin")
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(2, 0), 1, 2, false),
		"trop grand écart de hauteur pour le corps à corps", "niveau 3 depuis 0")


func test_targeting_ranged_height_and_perch() -> void:
	var b := _board("*.....\n......\n[hauteurs]\n000005\n000000")
	# Depuis l'Endroit Perché (0,0) : +2 portée max aux attaques à distance.
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(5, 1), 2, 4, true), "", "6 cases, Arc 2-4 +2 = 6")
	assert_eq(b.targeting_problem(Vector2i(0, 1), Vector2i(5, 1), 2, 4, true), "trop loin", "sans la case : 5 > 4")
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(4, 1), 1, 1, false), "trop loin", "pas de bonus au CaC")
	# Cible 5 niveaux plus haut à 5 cases : 5 + 2 = 7 PO.
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(5, 0), 2, 4, true), "trop loin", "7 PO > 6")
	assert_eq(b.targeting_problem(Vector2i(0, 0), Vector2i(5, 0), 2, 5, true), "", "7 PO <= 7")


func test_targeting_straight_line_sight_and_board() -> void:
	var b := _board("-....\n.#...\n.....")
	assert_eq(b.targeting_problem(Vector2i(1, 0), Vector2i(0, 0), 1, 3, true), "hors du plateau")
	assert_eq(b.targeting_problem(Vector2i(1, 2), Vector2i(3, 0), 1, 9, true, true), "pas en ligne droite")
	assert_eq(b.targeting_problem(Vector2i(1, 2), Vector2i(1, 0), 1, 9, true), "pas de ligne de tir")
	assert_eq(b.targeting_problem(Vector2i(1, 2), Vector2i(1, 0), 1, 9, true, false, false, true), "",
		"Grappin, Lyre : sans ligne de tir")
	assert_eq(b.targeting_problem(Vector2i(2, 2), Vector2i(3, 1), 1, 1, false, false, true), "",
		"arme « diagonales » : 1 en carré")


func test_blockers_far_below_the_target_do_not_block() -> void:
	# GDD §3 : mur, obstacle ou personnage 4 niveaux ou plus sous la cible : ne bloque pas.
	var b := _board("..#.o..\n[hauteurs]\n4404044")
	assert_true(b.has_line_of_sight(Vector2i(0, 0), Vector2i(6, 0)), "mur et obstacle au niveau 0, cible au niveau 4")
	b.place(_someone(), Vector2i(3, 0))
	assert_false(b.has_line_of_sight(Vector2i(0, 0), Vector2i(6, 0)), "personnage au niveau 4 : bloque")
	var c := _board("..#..\n[hauteurs]\n33033")
	assert_false(c.has_line_of_sight(Vector2i(0, 0), Vector2i(4, 0)), "3 niveaux sous la cible : bloque encore")
