extends GutTest
## Déplacement forcé : poussée, attraction, collision, chute, flèches (GDD §3, §9).

const H := preload("res://tests/combat_helper.gd")


func _engine(rows: String) -> CombatEngine:
	var d := H.data()
	var e := H.setup()
	var b := Board.from_text(rows, d.room_legend)
	b.climb_max = d.setting("hauteur_montee_max")
	b.safe_drop = d.setting("hauteur_descente_sans_degats")
	b.height_fall_base = d.setting("hauteur_chute_base")
	b.tile_defs = d.tile_effects
	e.board = b
	return e


## Le héros (actif) pousse le boss : héros en `hero_pos`, boss en `boss_pos`.
func _setup(rows: String, hero_pos: Vector2i, boss_pos: Vector2i) -> CombatEngine:
	var e := _engine(rows)
	e.board.place(e.heroes[0], hero_pos)
	e.board.place(e.boss, boss_pos)
	return e


func test_free_push_no_damage() -> void:
	var e := _setup("......", Vector2i(0, 0), Vector2i(1, 0))
	var hp := e.boss.hp
	var r := e.push(e.heroes[0], e.boss, 3)
	assert_eq(r.moved, 3)
	assert_eq(e.board.position_of(e.boss), Vector2i(4, 0))
	assert_eq(e.boss.hp, hp)


func test_collision_formula_from_the_gdd() -> void:
	# GDD §9 : au contact : 3 ; devait aller 1 case plus loin : 4 ; au contact et poussé de 4 : 6.
	for pair in [[1, 3], [2, 4], [4, 6]]:
		var e := _setup("..#", Vector2i(0, 0), Vector2i(1, 0))
		var hp := e.boss.hp
		var r := e.push(e.heroes[0], e.boss, pair[0])
		assert_true(r.collision)
		assert_eq(hp - e.boss.hp, pair[1], "poussée de %d" % pair[0])
		assert_eq(e.board.position_of(e.boss), Vector2i(1, 0), "reste avant le mur")


func test_collision_after_moving_and_pusher_bonus() -> void:
	var e := _setup(".....#", Vector2i(0, 0), Vector2i(1, 0))
	var hp := e.boss.hp
	e.push(e.heroes[0], e.boss, 5, Vector2i.ZERO, {"bonus_damage": 2})
	# 3 cases faites, 2 non faites : 3 + 1 + 2 de bonus.
	assert_eq(e.board.position_of(e.boss), Vector2i(4, 0))
	assert_eq(hp - e.boss.hp, 6)


func test_both_characters_take_the_collision() -> void:
	var e := _setup("....", Vector2i(0, 0), Vector2i(1, 0))
	var m := Combatant.new()
	m.id = "m"
	m.hp = 20
	m.hp_max = 20
	e.board.place(m, Vector2i(2, 0))
	var hp := e.boss.hp
	var mhp := m.hp
	e.push(e.heroes[0], e.boss, 1)
	assert_eq(hp - e.boss.hp, 3)
	assert_eq(mhp - m.hp, 3, "le personnage percuté aussi")


func test_destructible_obstacle_takes_damage_and_breaks() -> void:
	var e := _setup("..o", Vector2i(0, 0), Vector2i(1, 0))
	var c := e.board.cell(Vector2i(2, 0))
	var hp0 := c.obstacle_hp
	e.push(e.heroes[0], e.boss, 4)
	assert_eq(c.obstacle_hp, hp0 - 6)
	e.push(e.heroes[0], e.boss, 4)
	assert_eq(c.kind, BoardCell.FLOOR, "détruit : la case devient du sol")


func test_block_absorbs_collision() -> void:
	var e := _setup("..#", Vector2i(0, 0), Vector2i(1, 0))
	e.boss.block = 2
	var hp := e.boss.hp
	e.push(e.heroes[0], e.boss, 1)
	assert_eq(e.boss.block, 0)
	assert_eq(hp - e.boss.hp, 1)


func test_fall_into_hole_and_reappear() -> void:
	var e := _setup("..._.", Vector2i(0, 0), Vector2i(1, 0))
	var hp := e.boss.hp
	var r := e.push(e.heroes[0], e.boss, 4)
	assert_true(r.fell)
	assert_eq(hp - e.boss.hp, 10, "10 dégâts, la distance restante est perdue, pas de collision")
	assert_false(e.board.is_on_board(e.boss), "hors du plateau")
	assert_true(e.is_fallen(e.boss))
	# Quelqu'un prend sa dernière case : il réapparaît à côté, au début de son tour.
	var other := Combatant.new()
	other.id = "o"
	e.board.place(other, Vector2i(2, 0))
	H.pass_to(e, e.boss)
	assert_true(e.board.is_on_board(e.boss))
	assert_false(e.is_fallen(e.boss))
	assert_eq(Board.distance(e.board.position_of(e.boss), Vector2i(2, 0)), 1)


func test_hole_far_below_only_does_ten() -> void:
	var e := _setup("..._\n[hauteurs]\n0550", Vector2i(0, 0), Vector2i(1, 0))
	# Boss au niveau 5, le trou est en dessous.
	var hp := e.boss.hp
	e.push(e.heroes[0], e.boss, 3)
	assert_eq(hp - e.boss.hp, 10, "seulement les 10 dégâts de chute, quelle que soit la hauteur")


func test_heights_during_a_push() -> void:
	# +1 : passe ; +2 : collision.
	var e := _setup("....\n[hauteurs]\n0013", Vector2i(0, 0), Vector2i(1, 0))
	var hp := e.boss.hp
	e.push(e.heroes[0], e.boss, 3)
	assert_eq(e.board.position_of(e.boss), Vector2i(2, 0))
	assert_eq(hp - e.boss.hp, 4, "collision contre la paroi, 2 cases non faites : 3 + 1")
	# Descente de 3 niveaux : continue, 4 dégâts de chute de hauteur.
	var f := _setup("....\n[hauteurs]\n3300", Vector2i(0, 0), Vector2i(1, 0))
	hp = f.boss.hp
	f.push(f.heroes[0], f.boss, 2)
	assert_eq(f.board.position_of(f.boss), Vector2i(3, 0))
	assert_eq(hp - f.boss.hp, 4)


func test_arrow_interrupts_a_push() -> void:
	# GDD §3 (option A) : la flèche agit tout de suite, la poussée s'arrête.
	var e := _setup("....\n..↓.\n....\n....", Vector2i(0, 1), Vector2i(1, 1))
	e.push(e.heroes[0], e.boss, 3)
	assert_eq(e.board.position_of(e.boss), Vector2i(2, 2), "1 case de poussée, puis 1 vers le bas")


func test_arrow_chain_loop_and_blocked_arrow() -> void:
	# Tapis roulant : → → puis sol.
	var e := _setup(".→→..", Vector2i(0, 0), Vector2i(4, 0))
	var h := e.heroes[0]
	e.forced_move(h, Vector2i(1, 0), 1)
	assert_eq(e.board.position_of(h), Vector2i(3, 0), "→ puis → : 2 cases de plus")
	# Boucle → ← : s'arrête sur la case déjà traversée.
	var loop := _setup(".→←.", Vector2i(0, 0), Vector2i(3, 0))
	loop.forced_move(loop.heroes[0], Vector2i(1, 0), 1)
	assert_true(loop.board.is_on_board(loop.heroes[0]))
	# Flèche bloquée par un mur : collision de 3, une seule fois.
	var blocked := _setup(".→#.", Vector2i(0, 0), Vector2i(3, 0))
	var bh := blocked.heroes[0]
	var hp := bh.hp
	blocked.forced_move(bh, Vector2i(1, 0), 1)
	assert_eq(blocked.board.position_of(bh), Vector2i(1, 0))
	assert_eq(hp - bh.hp, 3)


func test_stuck_character_does_not_move() -> void:
	var e := _setup(".._.", Vector2i(0, 0), Vector2i(1, 0))
	assert_true(e.apply_stuck(e.boss, e.heroes[0]), "le héros adjacent le tient")
	var hp := e.boss.hp
	var r := e.push(e.heroes[0], e.boss, 2)
	assert_eq(e.board.position_of(e.boss), Vector2i(1, 0), "Coincé : ne bouge pas, ne chute pas")
	assert_true(e.is_stuck(e.boss), "la collision ne retire pas Coincé")
	assert_true(r.collision)
	assert_eq(hp - e.boss.hp, 4, "collision normale : 3 + (2 - 1)")


func test_pull_flies_over_holes_and_stops_at_caster() -> void:
	var e := _setup("..._..", Vector2i(0, 0), Vector2i(5, 0))
	var hp := e.boss.hp
	var r := e.pull(e.heroes[0], e.boss, 6)
	assert_eq(e.board.position_of(e.boss), Vector2i(1, 0), "survole le trou, s'arrête contre le lanceur")
	assert_eq(hp - e.boss.hp, 0, "pas de collision contre le lanceur")
	assert_false(r.fell)
	# Termine au-dessus du trou : chute.
	var f := _setup("..._..", Vector2i(0, 0), Vector2i(5, 0))
	hp = f.boss.hp
	assert_true(f.pull(f.heroes[0], f.boss, 2).fell)
	assert_eq(hp - f.boss.hp, 10)
