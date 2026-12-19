extends GutTest
## Calcul des dégâts : exemples chiffrés du GDD §8 et §10.

const H := preload("res://tests/combat_helper.gd")


func _slash_damage(weapon_id: String, strength: int, dexterity: int, card_id := "slash") -> int:
	var e := H.setup(1, "liche", weapon_id)
	var hero := e.heroes[0]
	hero.strength = strength
	hero.dexterity = dexterity
	var before := e.boss.hp
	H.play(e, hero, card_id, e.boss)
	return before - e.boss.hp


func test_rapiere_dex_x2() -> void:
	# Rapière Maudite (4, DEX ×2) avec DEX 3 : 4 + 6 = 10.
	assert_eq(_slash_damage("rapiere_maudite", 0, 3), 10)


func test_arc_with_negative_dex() -> void:
	# Arc 3 (DEX ×1) avec −2 DEX = 1.
	assert_eq(_slash_damage("arc_roncier", 0, -2), 1)


func test_pelle_with_for() -> void:
	# Pelle 3 (FOR ×1) avec +1 FOR = 4.
	assert_eq(_slash_damage("pelle_tresor", 1, 0), 4)


func test_damage_never_negative() -> void:
	# Arc 3 avec −5 DEX : plancher à 0.
	assert_eq(_slash_damage("arc_roncier", 0, -5), 0)


func test_violence_adds_for_x2_on_top_of_weapon_scaling() -> void:
	# Pelle (3, FOR ×1) avec FOR 2 : 3 + 2 + 4 = 9 par coup, 2 coups.
	assert_eq(_slash_damage("pelle_tresor", 2, 0, "violence"), 18)


func test_focus_plus_4_with_weapon_scaling() -> void:
	# Pelle FOR 1 : 3 + 1 + 4 = 8.
	assert_eq(_slash_damage("pelle_tresor", 1, 0, "focus"), 8)


func test_rage_1_on_three_hits() -> void:
	# Avec 1 Rage : 1 physique × 3 coups = 6.
	var e := H.setup(1, "liche", "pierre")  # Pierre : 1 physique, FOR ×3, FOR 0
	var hero := e.heroes[0]
	e.apply_status(hero, "rage", 1)
	var before := e.boss.hp
	H.play(e, hero, "combo", e.boss)
	assert_eq(before - e.boss.hp, 6)


func test_rage_goes_to_each_element() -> void:
	# 1 physique + 1 glace avec 1 Rage = 2 physique + 2 glace.
	var e := H.setup()
	var hero := e.heroes[0]
	hero.weapon = H.weapon(1, 1, "glace")
	e.apply_status(hero, "rage", 1)
	H.play(e, hero, "slash", e.boss)
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["physique", 2], ["glace", 2]])


func test_rage_never_adds_a_missing_element() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	hero.weapon = H.weapon(2)
	e.apply_status(hero, "rage", 3)
	H.play(e, hero, "slash", e.boss)
	assert_eq(H.last_hit(e).lines.size(), 1, "une arme physique ne reçoit pas de Rage magique")


func test_rage_does_not_apply_to_skills() -> void:
	# Potion Vampirique : COMPÉTENCE, pas de Rage (GDD §6).
	var e := H.setup()
	var hero := e.heroes[0]
	e.apply_status(hero, "rage", 5)
	H.play(e, hero, "potion_vampirique", e.boss)
	var line: Dictionary = H.last_hit(e).lines[0]
	assert_eq(line.before_mult, line.roll)


func test_multipliers_multiply_then_round_up_once() -> void:
	var e := H.setup()
	var boss := e.boss
	boss.damage_taken_mult["physique"] = 1.5
	var r := e.resolve_hit(e.heroes[0], boss, [{"element": "physique", "value": 3}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(r.total, 5, "3 × 1,5 = 4,5 arrondi à 5")
	boss.damage_taken_mult["feu"] = 2.0
	e.heroes[0].damage_dealt_mult["feu"] = 2.0
	r = e.resolve_hit(e.heroes[0], boss, [{"element": "feu", "value": 3}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(r.total, 12, "×2 × ×2 = ×4")


func test_immunity_always_wins() -> void:
	var e := H.setup()
	e.boss.damage_taken_mult["physique"] = 0.0
	e.boss.damage_taken_mult["feu"] = 2.0
	var r := e.resolve_hit(e.heroes[0], e.boss, [{"element": "physique", "value": 9}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(r.total, 0)


func test_liche_takes_double_fire() -> void:
	var e := H.setup()
	var r := e.resolve_hit(e.heroes[0], e.boss, [{"element": "feu", "value": 3}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(r.total, 6)


func test_attacker_multiplier_only_on_cards() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	hero.damage_dealt_mult["physique"] = 2.0
	var before := e.boss.hp
	H.play(e, hero, "slash", e.boss)  # Bâton stylé : 2
	assert_eq(before - e.boss.hp, 4, "carte : ×2")
	var r := e.resolve_hit(hero, e.boss, [{"element": "physique", "value": 2}], CombatEngine.ORIGIN_STATUS, false, {"ignore_block": true})
	assert_eq(r.total, 2, "état : pas de multiplicateur de l'attaquant")


func test_block_absorbs_then_hp() -> void:
	var e := H.setup()
	e.boss.block = 3
	var r := e.resolve_hit(e.heroes[0], e.boss, [{"element": "physique", "value": 5}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq([r.blocked, r.hp_lost, e.boss.block, e.boss.hp], [3, 2, 0, 28])


func test_brulure_example_from_gdd() -> void:
	# Brûlure 6, 5 block, glace ×2, coup de glace de 4 :
	# Brûlure 2, le coup fait 8, le block en absorbe 5, 3 passent en PV.
	var e := H.setup()
	var boss := e.boss
	e.apply_status(boss, "brulure", 6)
	boss.block = 5
	boss.damage_taken_mult["glace"] = 2.0
	var r := e.resolve_hit(e.heroes[0], boss, [{"element": "glace", "value": 4}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(boss.status("brulure"), 2)
	assert_eq([r.total, r.blocked, r.hp_lost], [8, 5, 3])


func test_brulure_drops_even_if_immune_to_ice() -> void:
	var e := H.setup()
	e.apply_status(e.boss, "brulure", 5)
	e.boss.damage_taken_mult["glace"] = 0.0
	e.resolve_hit(e.heroes[0], e.boss, [{"element": "glace", "value": 3}], CombatEngine.ORIGIN_ATTACK, true)
	assert_eq(e.boss.status("brulure"), 2)


func test_ice_block_lowers_brulure_when_gained() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	e.apply_status(hero, "brulure", 4)
	H.play(e, hero, "poing_crystal", e.boss)  # +2 block de glace
	assert_eq(hero.status("brulure"), 2)
	assert_eq(hero.block, 2)


func test_lose_hp_is_not_damage() -> void:
	var e := H.setup()
	e.boss.block = 10
	e.lose_hp(e.boss, 4)
	assert_eq([e.boss.hp, e.boss.block], [26, 10])


# --- Décisions du 18/12 : bonus de carte sur arme magique, Goudron Enflammé ---

func test_card_bonus_takes_the_type_of_a_magic_weapon() -> void:
	# Lyre des Démons (2 ténèbres) + Focus : 2 + 4 = 6 ténèbres.
	var e := H.setup(1, "liche", "lyre_demons")
	H.play(e, e.heroes[0], "focus", e.boss)
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["tenebres", 6]])


func test_extra_scaling_takes_the_type_of_a_magic_weapon() -> void:
	# Lyre + Violence! avec FOR 1 : 2 + 2 = 4 ténèbres par coup.
	var e := H.setup(1, "liche", "lyre_demons")
	e.heroes[0].strength = 1
	H.play(e, e.heroes[0], "violence", e.boss)
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["tenebres", 4]])


func test_card_bonus_goes_to_physical_part_of_a_mixed_weapon() -> void:
	# Lame Incandescente (2 + 2 feu) + Focus : 6 physique + 2 feu.
	var e := H.setup(1, "demon_torus", "lame_incandescente")
	H.play(e, e.heroes[0], "focus", e.boss)
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["physique", 6], ["feu", 2]])


func test_goudron_adds_fire_without_rage() -> void:
	# Bâton stylé (2) + Rage 2 + Goudron : 4 physique + 2 feu (la Rage ne touche pas le feu du Goudron).
	var e := H.setup(1, "demon_torus")
	var hero := e.heroes[0]
	H.play(e, hero, "rage")
	H.play(e, hero, "goudron_enflamme")
	H.play(e, hero, "slash", e.boss)
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["physique", 4], ["feu", 2]])


func test_goudron_stacks_and_hits_every_blow() -> void:
	var e := H.setup(1, "demon_torus")
	var hero := e.heroes[0]
	H.play(e, hero, "goudron_enflamme")
	H.play(e, hero, "goudron_enflamme")
	var before := e.boss.hp
	H.play(e, hero, "combo", e.boss)
	assert_eq(before - e.boss.hp, 18, "3 coups de 2 physique + 4 feu")


func test_goudron_uses_target_multipliers_and_ends_with_turn() -> void:
	var e := H.setup(1, "liche")  # feu subi ×2
	var hero := e.heroes[0]
	H.play(e, hero, "goudron_enflamme")
	H.play(e, hero, "kunai_shabi", e.boss)  # cartes à dégâts propres comprises
	var lines: Array = H.last_hit(e).lines
	assert_eq(lines.map(func(l): return [l.element, l.value]), [["physique", 2], ["feu", 4]])
	e.end_turn(hero)
	assert_true(hero.turn_bonus_damage.is_empty())


func test_goudron_does_not_apply_to_skills() -> void:
	var e := H.setup(1, "demon_torus")
	var hero := e.heroes[0]
	H.play(e, hero, "goudron_enflamme")
	H.play(e, hero, "potion_vampirique", e.boss)
	assert_eq(H.last_hit(e).lines.size(), 1)


# --- Rouleau des Profondeurs (formule validée le 18/12) ---

func _rouleau(setup_hero: Callable = func(_h, _e): pass) -> Dictionary:
	var e := H.setup(1, "demon_torus")
	var hero := e.heroes[0]
	setup_hero.call(hero, e)
	H.play(e, hero, "rouleau_profondeurs", e.boss)
	var hits := H.events(e, "hit_resolved")
	return {"e": e, "hero": hero, "on_boss": hits[0], "on_self": hits[1] if hits.size() > 1 else {}}


func test_rouleau_caster_takes_half_rounded_up_in_darkness() -> void:
	var r := _rouleau(func(_h, e): e.boss.block = 5)
	var t: int = r.on_boss.total
	assert_eq(r.on_self.lines.map(func(l): return [l.element, l.value]), [["tenebres", ceili(t / 2.0)]])
	assert_eq(r.hero.hp, 25 - ceili(t / 2.0), "la moitié d'avant le block de la cible")


func test_rouleau_counts_rage_once() -> void:
	var r := _rouleau(func(h, e): e.apply_status(h, "rage", 2))
	var t: int = r.on_boss.total
	assert_eq(t, r.on_boss.lines[0].roll + 2)
	assert_eq(r.on_self.total, ceili(t / 2.0), "pas de Rage ajoutée au retour")


func test_rouleau_counts_inflicted_multiplier_once() -> void:
	# Le Rouleau inflige des Ténèbres (GDD v0.7.4) : seul ce multiplicateur compte.
	var r := _rouleau(func(h, _e): h.damage_dealt_mult["physique"] = 3.0; h.damage_dealt_mult["tenebres"] = 1.5)
	var t: int = r.on_boss.total
	assert_eq(r.on_boss.lines[0].element, "tenebres")
	assert_eq(t, ceili(r.on_boss.lines[0].roll * 1.5))
	assert_eq(r.on_self.total, ceili(t / 2.0), "pas de multiplicateur infligé sur le retour")


func test_rouleau_uses_caster_block_and_received_multipliers() -> void:
	var r := _rouleau(func(h, _e): h.damage_taken_mult["tenebres"] = 0.0)
	assert_eq(r.hero.hp, 25, "Nekololicon : immunité aux ténèbres")
	var r2 := _rouleau(func(h, _e): h.block = 99)
	assert_eq(r2.hero.hp, 25, "le block du lanceur absorbe")


func test_rouleau_does_not_trigger_caster_reaction() -> void:
	var r := _rouleau(func(h, e): H.play(e, h, "bouclier_soldat"))
	assert_not_null(r.hero.armed_reaction)


func test_rouleau_cancelled_hit_costs_nothing() -> void:
	var r := _rouleau(func(_h, e): e.boss.armed_reaction = e.data.new_card("parade"))
	assert_true(r.on_boss.cancelled)
	assert_eq(r.hero.hp, 25)


# --- Nouvelles cartes Trésor (GDD v0.7.4) ---

func test_acupuncture_hits_five_times() -> void:
	var e := H.setup()
	H.play(e, e.heroes[0], "acupuncture", e.boss)
	assert_eq(H.events(e, "hit_resolved").size(), 5, "5 coups")
	assert_eq(e.boss.hp, 30 - 5)


func test_rusty_dagger_poisons() -> void:
	var e := H.setup()
	H.play(e, e.heroes[0], "vieux_poignard", e.boss)
	assert_eq(e.boss.hp, 30 - 2)
	assert_eq(e.boss.statuses.get("poison", 0), 2)
