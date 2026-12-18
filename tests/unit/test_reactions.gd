extends GutTest
## Réactions (GDD §7). Le boss (Liche, arme 5 ténèbres) attaque un héros qui a une réaction armée.

const H := preload("res://tests/combat_helper.gd")

var e: CombatEngine
var hero: Combatant
var boss: Combatant


## Le héros arme la réaction, puis c'est le tour du boss.
func _arm(reaction_id: String) -> void:
	e = H.setup()
	hero = e.heroes[0]
	boss = e.boss
	H.play(e, hero, reaction_id)
	H.pass_to(e, boss)
	boss.pa = 20


func test_parade_cancels_attack_and_gives_pa() -> void:
	_arm("parade")
	hero.block = 0
	H.play(e, boss, "slash", hero)
	assert_eq(hero.hp, 25)
	assert_eq(hero.pa, 1, "+1 PA reçu hors tour")
	assert_null(hero.armed_reaction)
	assert_true(hero.discard_pile.any(func(c): return c.def.id == "parade"))


func test_reaction_acts_before_block() -> void:
	_arm("parade")
	hero.block = 4
	H.play(e, boss, "slash", hero)
	assert_eq(hero.block, 4, "coup annulé : le block n'est pas consommé")


func test_parade_ignores_card_effects() -> void:
	# Potion Vampirique n'a pas l'origine « attaque » (GDD §15).
	_arm("parade")
	boss.hp = 20
	H.play(e, boss, "potion_vampirique", hero)
	assert_not_null(hero.armed_reaction, "Parade ne se déclenche pas")
	var roll: int = H.last_hit(e).lines[0].roll
	assert_eq(hero.hp, 25 - roll)
	assert_eq(boss.hp, 20 + roll, "le lanceur gagne la valeur du jet")


func test_reaction_ignores_own_damage() -> void:
	e = H.setup()
	hero = e.heroes[0]
	H.play(e, hero, "parade")
	H.play(e, hero, "slash", hero)  # se frapper soi-même
	assert_not_null(hero.armed_reaction)
	assert_eq(hero.hp, 23)


func test_reaction_never_triggers_on_status_damage() -> void:
	_arm("bouclier_soldat")
	e.resolve_hit(null, hero, [{"element": "poison", "value": 2}], CombatEngine.ORIGIN_STATUS, false, {"ignore_block": true})
	assert_not_null(hero.armed_reaction)
	assert_eq(hero.hp, 23)


func test_combo_only_first_hit_is_cancelled() -> void:
	_arm("parade")
	H.play(e, boss, "combo", hero)
	assert_eq(hero.hp, 15, "coups 2 et 3 : 5 + 5")


func test_bouclier_de_soldat_block_absorbs_the_hit() -> void:
	_arm("bouclier_soldat")
	H.play(e, boss, "slash", hero)
	assert_eq([hero.hp, hero.block], [25, 0])


func test_pavois_keeps_the_rest_of_its_block() -> void:
	_arm("pavois_heros")
	H.play(e, boss, "slash", hero)
	assert_eq([hero.hp, hero.block], [25, 5])


func test_bouclier_rafistole_hits_attacker_and_is_exhausted() -> void:
	_arm("bouclier_rafistole")
	H.play(e, boss, "slash", hero)
	assert_eq(boss.hp, 29, "1 physique à l'attaquant")
	assert_eq(hero.hp, 25)
	assert_true(hero.exhausted_pile.any(func(c): return c.def.id == "bouclier_rafistole"))


func test_barriere_de_glace_returns_ice_after_own_multipliers() -> void:
	_arm("barriere_glace")
	hero.damage_taken_mult["tenebres"] = 2.0
	e.apply_status(boss, "brulure", 4)
	H.play(e, boss, "slash", hero)
	assert_eq(hero.hp, 25, "coup annulé")
	assert_eq(boss.hp, 20, "renvoie 5 × 2 = 10 glace")
	assert_eq(boss.status("brulure"), 0, "la glace renvoyée éteint la Brûlure de l'attaquant")


func test_second_reaction_replaces_the_first() -> void:
	e = H.setup()
	hero = e.heroes[0]
	H.play(e, hero, "parade")
	H.play(e, hero, "bouclier_soldat", null, true)  # confirmé
	assert_eq(hero.armed_reaction.def.id, "bouclier_soldat")
	assert_true(hero.discard_pile.any(func(c): return c.def.id == "parade"))


func test_untriggered_reaction_is_discarded_before_states() -> void:
	e = H.setup()
	hero = e.heroes[0]
	H.play(e, hero, "parade")
	e.apply_status(hero, "poison", 2)
	H.pass_to(e, e.boss)
	H.pass_to(e, hero)
	assert_null(hero.armed_reaction)
	var types: Array = e.event_log.map(func(ev): return ev.type)
	var expired := -1
	for i in e.event_log.size():
		var ev: Dictionary = e.event_log[i]
		if ev.type == "card_discarded" and ev.get("reason") == "reaction_expiree":
			expired = i
	var poison_hit := types.rfind("hit_resolved")
	assert_true(expired >= 0 and expired < poison_hit, "réaction défaussée avant le poison")
