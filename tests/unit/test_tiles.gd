extends GutTest
## Cases spéciales au début du tour (GDD §3, §5 étapes 1 bis et 9).

const H := preload("res://tests/combat_helper.gd")


## Combat avec le boss posé sur la case `symbol` ; c'est encore le tour du héros.
func _boss_on(symbol: String) -> CombatEngine:
	var d := H.data()
	var e := H.setup()
	var b := Board.from_text(".." + symbol, d.room_legend)
	b.tile_defs = d.tile_effects
	e.board = b
	b.place(e.heroes[0], Vector2i(0, 0))
	b.place(e.boss, Vector2i(2, 0))
	e.boss.pa = 0
	e.boss.pm = 0
	return e


func test_trap_hits_before_block_disappears() -> void:
	var e := _boss_on("P")
	e.boss.block = 3
	var hp := e.boss.hp
	H.pass_to(e, e.boss)
	assert_eq(hp - e.boss.hp, 1, "4 dégâts, 3 absorbés par le block gardé")
	assert_eq(e.boss.block, 0)


func test_trap_does_not_trigger_reactions() -> void:
	# Origine « case » : jamais de réaction (et la réaction armée est déjà défaussée).
	assert_true(CombatEngine.ORIGINS_WITHOUT_REACTION.has(CombatEngine.ORIGIN_TILE))


func test_poison_trap_and_fire_rune() -> void:
	var e := _boss_on("E")
	H.pass_to(e, e.boss)
	assert_eq(e.boss.status("poison"), 3, "posé à l'étape 9, après la résolution des états")
	var f := _boss_on("F")
	H.pass_to(f, f.boss)
	assert_eq(f.boss.status("brulure"), 2)


func test_ice_rune() -> void:
	var e := _boss_on("G")
	H.pass_to(e, e.boss)
	assert_eq(e.boss.pm, e.boss.pm_per_turn - 1)
	assert_eq(e.boss.block, 3)


func test_wind_time_blood_lightning() -> void:
	var v := _boss_on("V")
	H.pass_to(v, v.boss)
	assert_eq(v.boss.pm, v.boss.pm_per_turn + 2)
	var t := _boss_on("T")
	H.pass_to(t, t.boss)
	assert_eq(t.boss.pa, t.boss.pa_per_turn + 1)
	var s := _boss_on("S")
	s.boss.hp = s.boss.hp_max - 10
	H.pass_to(s, s.boss)
	assert_eq(s.boss.hp, s.boss.hp_max - 6)
	var full := _boss_on("S")
	H.pass_to(full, full.boss)
	assert_eq(full.boss.hp, full.boss.hp_max, "plafonné aux PV max")
	var z := _boss_on("Z")
	var plain := _boss_on(".")
	H.pass_to(z, z.boss)
	H.pass_to(plain, plain.boss)
	assert_eq(z.boss.hand.size(), plain.boss.hand.size() + 1, "pioche 1 de plus")


func test_darkness_rune_kills_even_the_boss() -> void:
	var e := _boss_on("N")
	H.pass_to(e, e.boss)
	assert_false(e.boss.alive)
	assert_eq(e.state, CombatEngine.State.VICTORY)


func test_search_tile_once_for_heroes_and_boss() -> void:
	var e := _boss_on("?")
	H.pass_to(e, e.boss)
	assert_eq(e.found_treasures.size(), 1)
	assert_true(e.found_treasures[0].boss_sans_armes, "le boss : pas d'arme")
	assert_true(e.board.cell(Vector2i(2, 0)).tile_disabled, "case désactivée")
	H.pass_to(e, e.heroes[0])
	H.pass_to(e, e.boss)
	assert_eq(e.found_treasures.size(), 1, "plus rien au tour suivant")


func test_search_ignores_others() -> void:
	# Un personnage qui n'est ni héros ni boss (minion, invocation) ne fouille pas.
	var e := _boss_on("?")
	var m := Combatant.new()
	m.id = "m"
	m.hp = 5
	m.hp_max = 5
	e.board.remove(e.boss)
	e.board.place(m, Vector2i(2, 0))
	e._apply_tile(m, "debut_tour")
	assert_eq(e.found_treasures.size(), 0)
	assert_false(e.board.cell(Vector2i(2, 0)).tile_disabled)


func test_only_starting_on_the_tile_counts() -> void:
	# Le héros marche sur un Piège et en ressort : rien.
	var d := H.data()
	var e := H.setup()
	e.board = Board.from_text(".P.", d.room_legend)
	e.board.tile_defs = d.tile_effects
	var h := e.heroes[0]
	e.board.place(h, Vector2i(0, 0))
	var hp := h.hp
	assert_true(e.move(h, Vector2i(2, 0)).ok)
	assert_eq(h.hp, hp)
