extends GutTest
## Coincé, téléportation, Charge, trajets qui traversent, Harpon (GDD §6, §9, §10).

const H := preload("res://tests/combat_helper.gd")


func _engine(rows: String, hero_pos: Vector2i, boss_pos: Vector2i) -> CombatEngine:
	var d := H.data()
	var e := H.setup()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.safe_drop = d.setting("hauteur_descente_sans_degats")
	b.height_fall_base = d.setting("hauteur_chute_base")
	b.tile_defs = d.tile_effects
	e.board = b
	b.place(e.heroes[0], hero_pos)
	b.place(e.boss, boss_pos)
	return e


func _ally(e: CombatEngine, p: Vector2i) -> Combatant:
	var a := Combatant.new()
	a.id = "allie"
	a.team = Combatant.TEAM_HEROES
	a.hp = 10
	a.hp_max = 10
	e.board.place(a, p)
	return a


# --- Coincé ---

func test_stuck_needs_an_adjacent_enemy() -> void:
	var e := _engine(".....", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	assert_true(e.apply_stuck(h, e.boss))
	assert_eq(h.status("coince"), 1)
	var far := _engine(".....", Vector2i(0, 0), Vector2i(3, 0))
	assert_false(far.apply_stuck(far.heroes[0], far.boss), "pas adjacent : rien")
	var ally := _ally(far, Vector2i(1, 0))
	assert_false(far.apply_stuck(far.heroes[0], ally), "un allié ne coince pas")


func test_stuck_blocks_walking_until_an_attack_is_discarded() -> void:
	var e := _engine(".....", Vector2i(1, 0), Vector2i(0, 0))
	var h := e.heroes[0]
	e.apply_stuck(h, e.boss)
	assert_false(e.move(h, Vector2i(2, 0)).ok, "coincé")
	var defense := H.give(e, h, "defense")
	assert_false(e.free_from_stuck(h, defense.uid).ok, "il faut une ATTAQUE")
	var slash := H.give(e, h, "slash")
	assert_true(e.free_from_stuck(h, slash.uid).ok)
	assert_true(h.discard_pile.has(slash))
	assert_false(e.is_stuck(h))
	assert_true(e.move(h, Vector2i(2, 0)).ok)


func test_stuck_ends_when_the_source_leaves() -> void:
	var e := _engine(".....", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	assert_true(e.apply_stuck(e.boss, h))
	# La source bute contre le bord : elle ne bouge pas, le boss reste tenu.
	e.forced_move(h, Vector2i(-1, 0), 1)
	assert_true(e.is_stuck(e.boss))
	var f := _engine(".....", Vector2i(1, 0), Vector2i(2, 0))
	f.apply_stuck(f.boss, f.heroes[0])
	assert_true(f.move(f.heroes[0], Vector2i(0, 0)).ok)
	assert_false(f.is_stuck(f.boss), "la source s'est éloignée")


func test_stuck_lasts_until_end_of_bearers_turn() -> void:
	# Reçu pendant le tour du héros (hors tour du boss) : jusqu'à la fin du prochain tour du boss.
	var e := _engine(".....", Vector2i(0, 0), Vector2i(1, 0))
	e.apply_stuck(e.boss, e.heroes[0])
	H.pass_to(e, e.boss)
	assert_true(e.is_stuck(e.boss), "encore Coincé pendant son tour")
	H.pass_to(e, e.heroes[0])
	assert_false(e.is_stuck(e.boss), "fini à la fin de son tour")


# --- Téléportation ---

func test_teleport_ignores_height_needs_free_cell() -> void:
	var e := _engine(".....\n[hauteurs]\n09000", Vector2i(0, 0), Vector2i(4, 0))
	var h := e.heroes[0]
	assert_true(e.teleport(h, Vector2i(1, 0)).ok, "9 niveaux plus haut : pas de limite")
	var hp := h.hp
	assert_true(e.teleport(h, Vector2i(2, 0)).ok)
	assert_eq(h.hp, hp, "ni dégâts de chute")
	assert_false(e.teleport(h, Vector2i(4, 0)).ok, "case occupée")


func test_teleport_blocked_when_stuck() -> void:
	var e := _engine(".....", Vector2i(0, 0), Vector2i(1, 0))
	e.apply_stuck(e.heroes[0], e.boss)
	assert_false(e.teleport(e.heroes[0], Vector2i(3, 0)).ok)


func test_grand_allegro_zone_between_start_and_landing() -> void:
	var e := _engine(".......\n.......\n.......\n.......\n.......\n.......", Vector2i(3, 5), Vector2i(0, 0))
	var offsets: Array[Vector2i] = H.data().cards["grand_allegro"].zone_offsets
	var zone := e.jump_zone(Vector2i(3, 5), Vector2i(3, 0), offsets)
	assert_eq(zone.size(), 12)
	assert_false(zone.has(Vector2i(3, 0)), "ni la case d'arrivée")
	assert_false(zone.has(Vector2i(3, 5)), "ni le départ")
	assert_true(zone.has(Vector2i(3, 4)) and zone.has(Vector2i(1, 2)) and zone.has(Vector2i(5, 2)))


# --- Charge ---

func test_charge_stops_before_an_entity() -> void:
	var e := _engine(".....", Vector2i(0, 0), Vector2i(3, 0))
	var r := e.charge(e.heroes[0], Vector2i(1, 0), 3)
	assert_eq(r.moved, 2)
	assert_eq(r.front, Vector2i(3, 0), "le boss est juste devant")
	var hole := _engine("..._.", Vector2i(0, 0), Vector2i(4, 0))
	assert_eq(hole.charge(hole.heroes[0], Vector2i(1, 0), 3).moved, 2, "s'arrête devant le trou")
	var free := _engine("......", Vector2i(0, 0), Vector2i(5, 0))
	assert_eq(free.charge(free.heroes[0], Vector2i(1, 0), 3).moved, 3, "3 cases au plus")


# --- Trajets qui traversent ---

func test_traversal_passes_characters_and_destructible_obstacles() -> void:
	var e := _engine("..o..#", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	var hits: Array = []
	var path: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	var r := e.traverse(h, path, 8, false, false, func(p, who, obstacle): hits.append([p, obstacle]))
	assert_true(r.ok)
	assert_eq(e.board.position_of(h), Vector2i(3, 0))
	assert_eq(hits, [[Vector2i(1, 0), false], [Vector2i(2, 0), true]], "le boss puis l'obstacle")


func test_traversal_hits_at_each_passage() -> void:
	var e := _engine("...\n...", Vector2i(0, 0), Vector2i(1, 0))
	var count := [0]
	# Aller-retour : passe 2 fois sur le boss.
	var path: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(1, 1)]
	e.traverse(e.heroes[0], path, 8, false, false, func(p, who, obstacle): count[0] += 1)
	assert_eq(count[0], 2)


func test_traversal_refusals() -> void:
	var e := _engine("..#._.", Vector2i(0, 0), Vector2i(1, 0))
	var h := e.heroes[0]
	assert_ne(e.traversal_problem(h, [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i], 8), "", "mur")
	assert_ne(e.traversal_problem(h, [Vector2i(1, 0)] as Array[Vector2i], 8), "", "finir sur le boss")
	assert_ne(e.traversal_problem(h, [Vector2i(2, 0)] as Array[Vector2i], 8), "", "pas voisine")
	var t := _engine("......", Vector2i(0, 0), Vector2i(5, 0))
	var three: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	assert_ne(t.traversal_problem(t.heroes[0], three, 4, true), "", "Tango : exactement 4")
	assert_eq(t.traversal_problem(t.heroes[0], three, 8), "")
	var holes := _engine("._..", Vector2i(0, 0), Vector2i(3, 0))
	var over: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0)]
	assert_ne(holes.traversal_problem(holes.heroes[0], over, 8), "", "trou")
	assert_eq(holes.traversal_problem(holes.heroes[0], over, 8, false, true), "", "Ailes de Vampire : survole")


# --- Harpon ---

func test_harpoon_pulls_and_sticks_if_adjacent() -> void:
	var e := _engine("......", Vector2i(0, 0), Vector2i(4, 0))
	var r := e.harpoon(e.heroes[0], e.boss, 5)
	assert_eq(e.board.position_of(e.boss), Vector2i(1, 0))
	assert_true(r.stuck)
	assert_true(e.is_stuck(e.boss))
	var short := _engine("......", Vector2i(0, 0), Vector2i(5, 0))
	assert_false(short.harpoon(short.heroes[0], short.boss, 2).stuck, "pas adjacent : pas Coincé")
