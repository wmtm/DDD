extends GutTest
## Zones d'effet sur le plateau (GDD §3).

const H := preload("res://tests/combat_helper.gd")

const SWEEP: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0)]
const LINE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2)]
const CROSS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]


func _board(rows: String) -> Board:
	var d := H.data()
	var b := Board.from_text(rows, d.room_legend)
	b.melee_height_max = d.setting("hauteur_cac_ecart_max")
	b.range_height_step = d.setting("hauteur_portee_seuil")
	b.tile_defs = d.tile_effects
	return b


func _open(size := 7) -> Board:
	var rows: PackedStringArray = []
	for i in size:
		rows.append(".".repeat(size))
	return _board("\n".join(rows))


func _sorted(cells: Array[Vector2i]) -> Array[Vector2i]:
	var s := cells.duplicate()
	s.sort()
	return s


func test_zone_data_is_read() -> void:
	var d := H.data()
	assert_eq(d.weapons["trancheuse_dragon"].zone_offsets, SWEEP)
	assert_eq(d.weapons["double_lame_foudre"].zone_offsets, LINE)
	assert_eq(d.cards["slash"].zone_mode, "ARME")
	assert_eq(d.cards["larcin"].zone_mode, "AUCUNE")
	assert_eq(d.cards["bombe_artisanale"].zone_offsets.size(), 12)
	assert_eq(d.cards["mains_brulantes"].zone_offsets.size(), 15)


func test_sweep_rotates_with_the_attack() -> void:
	var b := _open()
	var a := Vector2i(3, 3)
	# Vers le haut : le dessin tel quel (X C X au-dessus de A).
	assert_eq(_sorted(b.zone_cells(a, Vector2i(3, 2), SWEEP)), _sorted([Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)]))
	# Vers la droite : la ligne devient verticale.
	assert_eq(_sorted(b.zone_cells(a, Vector2i(4, 3), SWEEP)), _sorted([Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4)]))
	# Vers le bas et la gauche.
	assert_eq(_sorted(b.zone_cells(a, Vector2i(3, 4), SWEEP)), _sorted([Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]))
	assert_eq(_sorted(b.zone_cells(a, Vector2i(2, 3), SWEEP)), _sorted([Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4)]))


func test_line_goes_away_from_the_attacker() -> void:
	var b := _open()
	var a := Vector2i(1, 3)
	assert_eq(b.zone_cells(a, Vector2i(2, 3), LINE), [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)] as Array[Vector2i])
	assert_eq(b.zone_cells(Vector2i(3, 5), Vector2i(3, 4), LINE), [Vector2i(3, 4), Vector2i(3, 3), Vector2i(3, 2)] as Array[Vector2i])


func test_cone_drawing_points_up() -> void:
	# Mains Brûlantes vers le haut : 3 cases au 1er rang derrière C, 5 puis 7.
	var b := _open(9)
	var cone: Array[Vector2i] = H.data().cards["mains_brulantes"].zone_offsets
	var cells := b.zone_cells(Vector2i(4, 8), Vector2i(4, 7), cone)
	assert_eq(cells.size(), 16, "C + 15 cases")
	assert_true(cells.has(Vector2i(1, 4)) and cells.has(Vector2i(7, 4)), "le rang le plus large, 3 cases plus loin")
	assert_false(cells.has(Vector2i(4, 8)), "pas l'attaquant")


func test_unaligned_and_diagonal_attacks_use_the_rule() -> void:
	var b := _open()
	# 3 à droite, 1 en haut : la zone tourne vers la droite.
	assert_eq(_sorted(b.zone_cells(Vector2i(0, 4), Vector2i(3, 3), SWEEP)),
		_sorted([Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4)]))
	# Diagonale parfaite : horizontale.
	assert_eq(_sorted(b.zone_cells(Vector2i(1, 5), Vector2i(3, 3), SWEEP)),
		_sorted([Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4)]))


func test_off_board_cells_are_ignored_holes_kept() -> void:
	var b := _board("._.\n...\n...")
	var cells := b.zone_cells(Vector2i(1, 2), Vector2i(1, 1), CROSS)
	assert_eq(cells.size(), 5, "le trou reste dans la zone (rien à y toucher)")
	var edge := b.zone_cells(Vector2i(0, 1), Vector2i(0, 0), CROSS)
	assert_eq(_sorted(edge), _sorted([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]), "hors plateau : ignoré")
	var nothing := _board(".-.\n...")
	assert_false(nothing.zone_cells(Vector2i(1, 1), Vector2i(0, 0), SWEEP).has(Vector2i(1, 0)), "case « rien » : ignorée")


func test_caster_hit_unless_excluded() -> void:
	var b := _open()
	var a := Vector2i(3, 3)
	assert_true(b.zone_cells(a, Vector2i(3, 2), CROSS).has(a), "l'attaquant dans une case X est touché")
	assert_false(b.zone_cells(a, Vector2i(3, 2), CROSS, true, false, true).has(a), "lanceur exclu")


func test_self_zone_around_the_caster() -> void:
	var b := _open()
	var a := Vector2i(3, 3)
	var ring: Array[Vector2i] = H.data().cards["pique_glace"].zone_offsets
	var cells := b.zone_cells(a, a, ring, false, false, true)
	assert_eq(cells.size(), 8)
	assert_false(cells.has(a))
	var smoke: Array[Vector2i] = H.data().cards["fumee_bouteille"].zone_offsets
	assert_true(b.zone_cells(a, a, smoke, false).has(a), "Fumée : la case du lanceur (0,0) en fait partie")


func test_heights_in_zones() -> void:
	# Case adjacente 4 niveaux plus haut : jamais touchée. CaC : écart de 2 max par case.
	var b := _board("...\n...\n[hauteurs]\n040\n030")
	var a := Vector2i(1, 1)
	var ranged := b.zone_cells(a, Vector2i(0, 1), CROSS)
	assert_false(ranged.has(Vector2i(1, 0)), "4 niveaux plus haut, adjacente : pas touchée")
	assert_true(ranged.has(Vector2i(0, 0)), "les autres cases de la zone : touchées")
	var flat := _board("...\n...\n[hauteurs]\n300\n000")
	assert_true(flat.zone_cells(a, Vector2i(1, 0), SWEEP).has(Vector2i(0, 0)), "distance : la hauteur ne compte pas")
	assert_false(flat.zone_cells(a, Vector2i(1, 0), SWEEP, true, true).has(Vector2i(0, 0)), "CaC : 3 niveaux, trop haut")


func test_entities_and_obstacles_in_zone() -> void:
	var b := _board(".o.\n...")
	var x := Combatant.new()
	b.place(x, Vector2i(2, 0))
	var cells := b.zone_cells(Vector2i(1, 1), Vector2i(1, 0), SWEEP)
	assert_eq(b.entities_in(cells), [x] as Array[Combatant])
	assert_eq(b.obstacles_in(cells), [Vector2i(1, 0)] as Array[Vector2i], "C vide de personnage : la zone touche quand même")


func test_engine_picks_card_or_weapon_zone() -> void:
	var e := H.setup(1, "liche", "trancheuse_dragon")
	e.board = _open()
	var hero := e.heroes[0]
	e.board.place(hero, Vector2i(3, 3))
	var d := H.data()
	var slash: CardDef = d.cards["slash"]
	assert_eq(e.zone_cells_for(hero, slash, Vector2i(3, 2)).size(), 3, "Slash : zone de l'arme (balayage)")
	assert_eq(e.zone_cells_for(hero, d.cards["larcin"], Vector2i(3, 2)), [Vector2i(3, 2)] as Array[Vector2i], "AUCUNE : case seule")
	var mosh := e.zone_cells_for(hero, d.cards["mosh_pit"], Vector2i(0, 0))
	assert_eq(mosh.size(), 8, "Mosh-Pit : autour du lanceur, quelle que soit la case donnée")
	assert_false(mosh.has(Vector2i(3, 3)))
	assert_true(e.is_melee_attack(hero, slash), "Trancheuse : CaC")
	assert_false(e.is_melee_attack(hero, d.cards["papyrus_tonnerre"]))
