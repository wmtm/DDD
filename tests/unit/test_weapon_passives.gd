extends GutTest
## Passifs d'armes sans plateau (GDD §8).

const H := preload("res://tests/combat_helper.gd")


# --- Rapière Maudite : fin de tour, 2 Ténèbres si aucun personnage n'a perdu de PV ---

func test_rapiere_hurts_bearer_when_nobody_lost_hp() -> void:
	var e := H.setup(1, "liche", "rapiere_maudite")
	var hero := e.heroes[0]
	e.end_turn(hero)
	assert_eq(hero.hp, 23)


func test_rapiere_goes_through_block() -> void:
	var e := H.setup(1, "liche", "rapiere_maudite")
	var hero := e.heroes[0]
	hero.block = 5
	e.end_turn(hero)
	assert_eq([hero.hp, hero.block], [25, 3])


func test_rapiere_quiet_when_someone_lost_hp() -> void:
	var e := H.setup(1, "liche", "rapiere_maudite")
	var hero := e.heroes[0]
	H.play(e, hero, "slash", e.boss)
	e.end_turn(hero)
	assert_eq(hero.hp, 25)


func test_rapiere_blocked_damage_does_not_count() -> void:
	var e := H.setup(1, "liche", "rapiere_maudite")
	var hero := e.heroes[0]
	e.boss.block = 20
	H.play(e, hero, "slash", e.boss)
	e.end_turn(hero)
	assert_eq(hero.hp, 23)


func test_rapiere_own_poison_at_turn_start_counts() -> void:
	var e := H.setup(1, "liche", "rapiere_maudite")
	var hero := e.heroes[0]
	e.end_turn(hero)  # 25 -> 23
	e.apply_status(hero, "poison", 1)
	H.pass_to(e, hero)  # poison : 22
	e.end_turn(hero)
	assert_eq(hero.hp, 22, "le poison du porteur compte comme une perte de PV")


# --- Trancheuse de Dragon : 1 carte d'attaque avec l'arme par tour ---

func test_trancheuse_one_weapon_attack_card_per_turn() -> void:
	var e := H.setup(1, "liche", "trancheuse_dragon")
	var hero := e.heroes[0]
	hero.pa = 10
	var hp := e.boss.hp
	assert_true(H.play(e, hero, "combo", e.boss).ok)
	assert_eq(hp - e.boss.hp, 15, "Combo compte pour une carte et frappe 3 fois")
	assert_false(H.play(e, hero, "slash", e.boss).ok)
	assert_true(H.play(e, hero, "kunai_shabi", e.boss).ok, "dégâts propres : pas limité")
	e.end_turn(hero)
	H.pass_to(e, hero)
	assert_true(H.play(e, hero, "slash", e.boss).ok, "nouveau tour")


# --- Espadon des Glaces Éternelles : +1 block de glace par carte d'attaque avec l'arme ---

func test_espadon_block_per_card_even_if_cancelled() -> void:
	var e := H.setup(1, "liche", "espadon_glaces")
	var hero := e.heroes[0]
	e.apply_status(hero, "brulure", 3)
	hero.pa = 10
	H.play(e, hero, "combo", e.boss)
	assert_eq(hero.block, 1, "+1 block de glace (Combo = 1 carte)")
	assert_eq(hero.status("brulure"), 2)
	e.boss.armed_reaction = e.data.new_card("parade")
	H.play(e, hero, "slash", e.boss)
	assert_eq(hero.block, 2)
	assert_eq(hero.status("brulure"), 1, "gagné même si le coup est annulé")
	H.play(e, hero, "kunai_shabi", e.boss)
	assert_eq(hero.block, 2, "pas pour une carte à dégâts propres")


# --- Katana des Montagnes : +3 à la 3e attaque avec l'arme sur la même entité ---

func test_katana_counts_only_weapon_attacks() -> void:
	var e := H.setup(1, "demon_torus", "katana_montagnes")
	var hero := e.heroes[0]
	hero.pa = 20
	H.play(e, hero, "slash", e.boss)
	H.play(e, hero, "kunai_shabi", e.boss)  # dégâts propres : ne compte pas
	var hp := e.boss.hp
	H.play(e, hero, "slash", e.boss)
	assert_eq(hp - e.boss.hp, 2, "seulement la 2e attaque avec l'arme")
	H.play(e, hero, "kunai_shabi", e.boss)
	assert_eq(H.last_hit(e).total, 2, "pas de bonus sur une carte à dégâts propres")
	hp = e.boss.hp
	H.play(e, hero, "slash", e.boss)
	assert_eq(hp - e.boss.hp, 5, "3e attaque avec l'arme")

func test_katana_third_card_on_same_entity() -> void:
	var e := H.setup(1, "demon_torus", "katana_montagnes")  # 2 physique, DEX 0
	var hero := e.heroes[0]
	hero.pa = 20
	var dmg := []
	for card in ["slash", "slash", "combo", "slash"]:
		var hp := e.boss.hp
		H.play(e, hero, card, e.boss)
		dmg.append(hp - e.boss.hp)
	assert_eq(dmg, [2, 2, 15, 2], "3e carte : +3 sur chacun des 3 coups ; 4e : rien")


func test_katana_counts_per_entity_and_ignores_cancelled() -> void:
	var e := H.setup(2, "demon_torus", "katana_montagnes")
	var hero := e.heroes[0]
	var ally := e.heroes[1]
	hero.pa = 20
	H.play(e, hero, "slash", e.boss)
	H.play(e, hero, "slash", ally)
	e.boss.armed_reaction = e.data.new_card("parade")
	H.play(e, hero, "slash", e.boss)  # annulé : ne compte pas
	var hp := e.boss.hp
	H.play(e, hero, "slash", e.boss)
	assert_eq(hp - e.boss.hp, 2, "seulement 2e carte qui touche le boss")
	hp = e.boss.hp
	H.play(e, hero, "slash", e.boss)
	assert_eq(hp - e.boss.hp, 5)


# --- Double Lame de Foudre : piochez 1 carte par entité tuée ---

func test_double_lame_draws_on_kill() -> void:
	var e := H.setup(2, "liche", "double_lame_foudre")
	var hero := e.heroes[0]
	e.heroes[1].hp = 1
	var hand := hero.hand.size()
	H.play(e, hero, "slash", e.heroes[1])
	assert_false(e.heroes[1].alive)
	assert_eq(hero.hand.size(), hand + 1, "carte jouée remplacée par une pioche")


# --- Morgenstern : brise tout le block si le block a absorbé ---

func test_morgenstern_breaks_block() -> void:
	var e := H.setup(1, "demon_torus", "morgenstern")  # 3 physique
	var hero := e.heroes[0]
	e.boss.block = 5
	H.play(e, hero, "slash", e.boss)
	assert_eq([e.boss.block, e.boss.hp], [0, 40], "3 absorbés, les 2 restants perdus")
	e.boss.block = 4
	hero.pa = 5
	H.play(e, hero, "combo", e.boss)
	assert_eq(e.boss.hp, 34, "coups 2 et 3 sans block")


func test_morgenstern_only_on_weapon_attacks() -> void:
	var e := H.setup(1, "demon_torus", "morgenstern")
	e.boss.block = 5
	H.play(e, e.heroes[0], "kunai_shabi", e.boss)
	assert_eq(e.boss.block, 3)


func test_unsupported_passives_still_warn() -> void:
	var e := H.setup(1, "liche", "baton_tempetes")  # poussée : Phase 2
	assert_eq(H.events(e, "warning").size(), 1)
	var e2 := H.setup(1, "liche", "katana_montagnes")
	assert_eq(H.events(e2, "warning").size(), 0)
