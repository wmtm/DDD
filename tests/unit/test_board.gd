extends GutTest
## Plateau : salles, cases, distances, occupants, sens uniques (GDD §3, §9).

const H := preload("res://tests/combat_helper.gd")


func _room() -> Board:
	var errors: Array[String] = []
	var b := H.data().load_room("salle_essai", errors)
	assert_eq(errors, [] as Array[String], "la salle d'essai se charge sans erreur")
	return b


func test_legend_covers_every_special_tile() -> void:
	var d := H.data()
	var used := {}
	for symbol in d.room_legend:
		var row: Dictionary = d.room_legend[symbol]
		assert_eq(symbol.length(), 1, "un symbole = un caractère : " + symbol)
		if row["type"] == "case":
			used[row["valeur"]] = true
	for id in d.tile_effects:
		assert_true(used.has(id), "la case spéciale %s a un symbole" % id)


func test_room_size_and_kinds() -> void:
	var b := _room()
	assert_eq(b.width, 10)
	assert_eq(b.height, 10)
	assert_false(b.has_cell(Vector2i(0, 0)), "« - » = pas de case")
	assert_true(b.has_cell(Vector2i(2, 0)))
	assert_eq(b.cell(Vector2i(5, 2)).kind, BoardCell.WALL)
	assert_eq(b.cell(Vector2i(7, 1)).kind, BoardCell.OBSTACLE)
	assert_eq(b.cell(Vector2i(7, 1)).obstacle_hp, 10)
	assert_true(b.cell(Vector2i(1, 6)).is_hole())
	assert_eq(b.cell(Vector2i(2, 4)).tile_effect, "piege")
	assert_eq(b.cell(Vector2i(6, 6)).tile_effect, "endroit_perche")
	assert_eq(b.cell(Vector2i(8, 9)).tile_effect, "rune_tenebres")


func test_starts() -> void:
	var b := _room()
	assert_eq(b.hero_starts, [Vector2i(2, 1), Vector2i(2, 2)] as Array[Vector2i])
	assert_eq(b.boss_starts, [Vector2i(7, 4)] as Array[Vector2i])
	assert_eq(b.minion_starts.size(), 2)
	assert_true(b.cell(Vector2i(7, 4)).is_walkable(), "une case de départ est du sol")


func test_walls_and_holes() -> void:
	var b := _room()
	assert_false(b.cell(Vector2i(5, 2)).is_walkable())
	assert_true(b.cell(Vector2i(5, 2)).blocks_line_of_sight(), "un mur bloque les tirs")
	assert_false(b.cell(Vector2i(1, 6)).is_walkable(), "on ne marche pas dans un trou")
	assert_false(b.cell(Vector2i(1, 6)).blocks_line_of_sight(), "un trou ne bloque pas les tirs")


func test_distances() -> void:
	# GDD §3 : Manhattan ; Chebyshev pour les armes « diagonales ».
	assert_eq(Board.distance(Vector2i(2, 1), Vector2i(7, 4)), 8)
	assert_eq(Board.distance_square(Vector2i(2, 1), Vector2i(7, 4)), 5)
	assert_eq(Board.distance_square(Vector2i(3, 3), Vector2i(4, 4)), 1, "diagonale = 1 en carré")


func test_screen_position() -> void:
	# GDD §3 : voisine en bas à droite +128/+64, en bas à gauche −128/+64.
	assert_eq(Board.to_screen(Vector2i(0, 0)), Vector2(0, 0))
	assert_eq(Board.to_screen(Vector2i(1, 0)), Vector2(128, 64))
	assert_eq(Board.to_screen(Vector2i(0, 1)), Vector2(-128, 64))


func test_neighbors_stay_on_board() -> void:
	var b := _room()
	assert_eq(b.neighbors(Vector2i(1, 1)).size(), 2, "(0,1) et (1,0) n'existent pas")
	assert_eq(b.neighbors(Vector2i(9, 9)).size(), 2, "coin")


func test_place_and_occupancy() -> void:
	var b := _room()
	var d := H.data()
	var h1 := d.make_hero("h1", "Héros 1", "lance")
	var h2 := d.make_hero("h2", "Héros 2", "arc_roncier")
	assert_true(b.place(h1, Vector2i(2, 1)))
	assert_eq(b.position_of(h1), Vector2i(2, 1))
	assert_eq(b.occupant_at(Vector2i(2, 1)), h1)
	assert_false(b.place(h2, Vector2i(2, 1)), "on ne s'arrête jamais sur une case occupée")
	assert_false(b.place(h2, Vector2i(5, 2)), "ni sur un mur")
	assert_false(b.place(h2, Vector2i(1, 6)), "ni dans un trou")
	assert_true(b.place(h1, Vector2i(3, 1)), "déplacer = reposer ailleurs")
	assert_false(b.is_occupied(Vector2i(2, 1)), "l'ancienne case est libérée")
	b.remove(h1)
	assert_false(b.is_on_board(h1))


func test_one_way_tiles() -> void:
	# GDD §3 : « > » ne s'entre qu'en allant vers la droite.
	var b := _room()
	assert_true(b.can_step(Vector2i(3, 8), Vector2i(4, 8)), "de la gauche vers la droite : oui")
	assert_false(b.can_step(Vector2i(4, 7), Vector2i(4, 8)), "par le haut : non")
	assert_false(b.can_step(Vector2i(7, 8), Vector2i(6, 8)), "en revenant vers la gauche : non")
	assert_true(b.can_step(Vector2i(4, 8), Vector2i(4, 9)), "on en sort dans tous les sens")


func test_unknown_symbol_is_reported() -> void:
	var errors: Array[String] = []
	var b := Board.from_text("..\n.@", H.data().room_legend, "test", errors)
	assert_eq(errors.size(), 1)
	assert_string_contains(errors[0], "@")
	assert_eq(b.cells.size(), 3)


func test_comments_are_ignored() -> void:
	var b := Board.from_text("// titre\n...\n// fin", H.data().room_legend)
	assert_eq(b.height, 1)
	assert_eq(b.width, 3)


func test_immediate_move_tiles_parse() -> void:
	# GDD §3 : Déplacement immédiat, une flèche par sens.
	var b := Board.from_text("→←↑↓", H.data().room_legend)
	assert_eq(b.width, 4)
	assert_eq(b.cell(Vector2i(0, 0)).tile_effect, "deplacement_droite")
	assert_eq(b.cell(Vector2i(3, 0)).tile_effect, "deplacement_bas")
	assert_true(b.cell(Vector2i(1, 0)).is_walkable(), "c'est une case de sol")


func test_heights_grid() -> void:
	# GDD §3 : hauteurs optionnelles après la ligne [hauteurs] ; 0 par défaut.
	var errors: Array[String] = []
	var b := Board.from_text("...\n.#.\n[hauteurs]\n012\n3", H.data().room_legend, "t", errors)
	assert_eq(errors, [] as Array[String])
	assert_eq(b.height, 2, "la grille des hauteurs n'ajoute pas de rangées")
	assert_eq(b.cell(Vector2i(0, 0)).z, 0)
	assert_eq(b.cell(Vector2i(2, 0)).z, 2)
	assert_eq(b.cell(Vector2i(0, 1)).z, 3)
	assert_eq(b.cell(Vector2i(2, 1)).z, 0, "case absente de la grille des hauteurs : 0")


func test_heights_bad_digit_is_reported() -> void:
	var errors: Array[String] = []
	Board.from_text("..\n[hauteurs]\n1x", H.data().room_legend, "t", errors)
	assert_eq(errors.size(), 1)


func _hills() -> Board:
	# Une rangée : niveaux 0 1 3 4 0 2
	var b := Board.from_text("......\n[hauteurs]\n013402", H.data().room_legend)
	var d := H.data()
	b.climb_max = d.setting("hauteur_montee_max")
	b.safe_drop = d.setting("hauteur_descente_sans_degats")
	b.height_fall_base = d.setting("hauteur_chute_base")
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	return b


func test_climb_one_level_max() -> void:
	# GDD §3 : on monte d'1 niveau au plus, on descend autant qu'on veut.
	var b := _hills()
	assert_true(b.can_step(Vector2i(0, 0), Vector2i(1, 0)), "0 -> 1 : oui")
	assert_false(b.can_step(Vector2i(1, 0), Vector2i(2, 0)), "1 -> 3 : paroi")
	assert_true(b.is_height_wall(Vector2i(1, 0), Vector2i(2, 0)))
	assert_true(b.can_step(Vector2i(2, 0), Vector2i(3, 0)), "3 -> 4 : oui")
	assert_true(b.can_step(Vector2i(3, 0), Vector2i(4, 0)), "4 -> 0 : on peut sauter")
	assert_false(b.can_step(Vector2i(4, 0), Vector2i(5, 0)), "0 -> 2 : paroi")


func test_height_fall_damage() -> void:
	# GDD §3 : 1 niveau : rien ; 2 niveaux : 3 ; +1 par niveau en plus ; 4 -> 0 : 5.
	var b := _hills()
	assert_eq(b.height_fall_damage(Vector2i(1, 0), Vector2i(0, 0)), 0, "1 niveau")
	assert_eq(b.height_fall_damage(Vector2i(2, 0), Vector2i(1, 0)), 3, "3 -> 1 : 2 niveaux")
	assert_eq(b.height_fall_damage(Vector2i(2, 0), Vector2i(0, 0)), 4, "3 -> 0 : 3 niveaux")
	assert_eq(b.height_fall_damage(Vector2i(3, 0), Vector2i(4, 0)), 5, "4 -> 0 : exemple du GDD")
	assert_eq(b.height_fall_damage(Vector2i(0, 0), Vector2i(1, 0)), 0, "monter ne fait rien")


func test_melee_height_gap() -> void:
	# GDD §3 : CaC jusqu'à 2 niveaux d'écart, dans les deux sens.
	var b := _hills()
	assert_true(b.melee_height_ok(Vector2i(0, 0), Vector2i(5, 0)), "0 vers 2 : touché")
	assert_false(b.melee_height_ok(Vector2i(0, 0), Vector2i(2, 0)), "0 vers 3 : pas touché")
	assert_false(b.melee_height_ok(Vector2i(3, 0), Vector2i(4, 0)), "4 vers 0 : pas touché")
	assert_true(b.melee_height_ok(Vector2i(2, 0), Vector2i(1, 0)), "3 vers 1 : touché")


func test_room_loader_reads_height_settings() -> void:
	var b := _room()
	assert_eq(b.climb_max, 1)
	assert_eq(b.melee_height_max, 2)


func test_ranged_range_with_height() -> void:
	# GDD §3 : +1 PO par niveau au-delà de 3 au-dessus, −1 en dessous, jamais sous 1.
	var b := Board.from_text("......\n......\n[hauteurs]\n000500\n500000", H.data().room_legend)
	b.range_height_step = H.data().setting("hauteur_portee_seuil")
	assert_eq(b.ranged_range_needed(Vector2i(0, 0), Vector2i(3, 0)), 5, "3 cases, 5 plus haut : 3 + 2 (exemple du GDD)")
	assert_eq(b.ranged_range_needed(Vector2i(0, 1), Vector2i(5, 1)), 3, "5 cases, 5 plus bas : 5 − 2")
	assert_eq(b.ranged_range_needed(Vector2i(0, 0), Vector2i(2, 0)), 2, "même niveau : la distance")
	assert_eq(b.ranged_range_needed(Vector2i(3, 0), Vector2i(3, 1)), 1, "5 plus bas à 1 case : jamais sous 1")
	assert_eq(b.ranged_range_needed(Vector2i(0, 1), Vector2i(2, 1)), 1, "2 cases, 5 plus bas : 2 − 2 = 0, ramené à 1")


func test_height_blocks_sight_only_when_adjacent() -> void:
	# GDD §3 : seule une case adjacente 4 niveaux ou plus au-dessus bloque.
	var b := Board.from_text(".....\n[hauteurs]\n04004", H.data().room_legend)
	b.range_height_step = H.data().setting("hauteur_portee_seuil")
	assert_true(b.height_blocks_sight(Vector2i(0, 0), Vector2i(1, 0)), "adjacente et +4 : bloque")
	assert_false(b.height_blocks_sight(Vector2i(2, 0), Vector2i(4, 0)), "+4 mais à 2 cases : ne bloque pas")
	assert_false(b.height_blocks_sight(Vector2i(1, 0), Vector2i(0, 0)), "adjacente mais plus basse : ne bloque pas")


func test_ranged_min_range_ignores_height() -> void:
	# GDD §3 : la portée min se vérifie sur la distance réelle ; la max avec la hauteur.
	var b := Board.from_text("......\n[hauteurs]\n500005", H.data().room_legend)
	b.range_height_step = H.data().setting("hauteur_portee_seuil")
	assert_true(b.ranged_in_range(Vector2i(0, 0), Vector2i(2, 0), 2, 4), "Arc 2-4, 2 cases, 5 plus bas : pas trop près")
	assert_false(b.ranged_in_range(Vector2i(0, 0), Vector2i(1, 0), 2, 4), "1 case : trop près, hauteur ou pas")
	assert_true(b.ranged_in_range(Vector2i(1, 0), Vector2i(5, 0), 2, 6), "4 cases, 5 plus haut : 6 PO, Arc à 6 max : oui")
	assert_false(b.ranged_in_range(Vector2i(1, 0), Vector2i(5, 0), 2, 5), "6 PO demandés, 5 max : non")


func test_heights_up_to_twenty() -> void:
	# GDD §3 : 0-9 puis A (10) à K (20).
	var errors: Array[String] = []
	var b := Board.from_text("....\n[hauteurs]\n9AaK", H.data().room_legend, "t", errors)
	assert_eq(errors, [] as Array[String])
	assert_eq(b.cell(Vector2i(0, 0)).z, 9)
	assert_eq(b.cell(Vector2i(1, 0)).z, 10)
	assert_eq(b.cell(Vector2i(2, 0)).z, 10, "minuscule acceptée")
	assert_eq(b.cell(Vector2i(3, 0)).z, 20)
	var bad: Array[String] = []
	Board.from_text(".\n[hauteurs]\nL", H.data().room_legend, "t", bad)
	assert_eq(bad.size(), 1, "L (21) refusé")


func test_minions_appear_on_random_free_minion_starts() -> void:
	# GDD §5 : chaque minion sur une case m libre au hasard ; en trop : la case libre la plus proche.
	var b := Board.from_text("m.m\n...\n..m", H.data().room_legend)
	var minions: Array[Combatant] = []
	for i in 4:
		var c := Combatant.new()
		c.id = "m%d" % i
		minions.append(c)
	b.place(minions[0], Vector2i(2, 2))
	var rest: Array[Combatant] = minions.slice(1)
	assert_true(b.place_minions(rest, SeededRng.new(7)))
	assert_true(b.is_occupied(Vector2i(0, 0)) and b.is_occupied(Vector2i(2, 0)), "les cases m libres sont prises")
	assert_true(b.is_on_board(minions[3]), "le minion en trop est posé ailleurs")
	assert_eq(Board.distance(b.position_of(minions[3]), Vector2i(0, 0)) == 1 or Board.distance(b.position_of(minions[3]), Vector2i(2, 0)) == 1 or Board.distance(b.position_of(minions[3]), Vector2i(2, 2)) == 1, true, "à côté d'une case m")
