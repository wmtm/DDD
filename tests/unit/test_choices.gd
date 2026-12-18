extends GutTest
## Demandes de choix et confirmations (GDD §2, §6, §7, §8), décisions du 18/12.

const H := preload("res://tests/combat_helper.gd")


# --- Carte mortelle (Rouleau des Profondeurs : retour de 1 à 6 Ténèbres contre le Démon) ---

func _rouleau(hp: int, prepare: Callable = func(_h, _e): pass) -> Dictionary:
	var e := H.setup(1, "demon_torus")
	var hero := e.heroes[0]
	hero.hp = hp
	prepare.call(hero, e)
	var card := H.give(e, hero, "rouleau_profondeurs")
	var res := e.play_card(hero, card.uid, e.boss)
	return {"e": e, "hero": hero, "card": card, "res": res}


func test_sure_death_asks_this_card_will_kill_you() -> void:
	var r := _rouleau(1)
	assert_false(r.res.ok)
	assert_eq(r.res.choice.message, "Cette carte vous tuera.")
	assert_eq(r.res.choice.options, ["Jouer quand même", "Retour"])
	assert_true(r.card in r.hero.hand, "« Retour » : la carte reste en main")
	assert_eq(H.events(r.e, "card_played").size(), 0, "rien n'est joué")


func test_play_anyway_kills_the_caster() -> void:
	var r := _rouleau(1)
	assert_true(r.e.play_card(r.hero, r.card.uid, r.e.boss, true).ok)
	assert_false(r.hero.alive)
	assert_eq(r.e.state, CombatEngine.State.DEFEAT)


func test_possible_death_asks_maybe() -> void:
	var r := _rouleau(5)  # retour de 1 à 6
	assert_eq(r.res.choice.message, "Cette carte vous tuera peut-être...")


func test_no_question_when_safe() -> void:
	assert_true(_rouleau(7).res.ok, "au pire 6 Ténèbres")
	assert_true(_rouleau(1, func(h, _e): h.damage_taken_mult["tenebres"] = 0.0).res.ok, "Nekololicon")
	assert_true(_rouleau(1, func(h, _e): h.block = 6).res.ok, "le block absorbe tout")


func test_rage_and_block_change_the_risk() -> void:
	# Rage 2 : retour de 2 à 7 ; avec 1 block, perte de 1 à 6.
	assert_eq(_rouleau(1, func(h, e): e.apply_status(h, "rage", 2); h.block = 1).res.choice.message, "Cette carte vous tuera.")


func test_target_reaction_makes_death_uncertain() -> void:
	var r := _rouleau(1, func(_h, e): e.boss.armed_reaction = e.data.new_card("parade"))
	assert_eq(r.res.choice.message, "Cette carte vous tuera peut-être...")


# --- Remplacer une réaction armée ---

func test_replacing_a_reaction_asks_first() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.play(e, hero, "parade")
	hero.pa = 3
	var shield := H.give(e, hero, "bouclier_soldat")
	var res := e.play_card(hero, shield.uid)
	assert_eq(res.choice.message, "Jouer cette réaction défaussera Parade !.")
	assert_eq(res.choice.options, ["Jouer", "Retour"])
	assert_eq(hero.armed_reaction.def.id, "parade", "« Retour » : l'ancienne reste armée")
	assert_true(shield in hero.hand)
	assert_eq(hero.pa, 3, "rien n'est payé")
	assert_true(e.play_card(hero, shield.uid, null, true).ok)
	assert_eq(hero.armed_reaction.def.id, "bouclier_soldat")
	assert_eq(hero.pa, 1)


func test_replaced_exhausted_reaction_goes_to_exhausted_pile() -> void:
	var e := H.setup()
	var hero := e.heroes[0]
	H.play(e, hero, "bouclier_rafistole")
	H.play(e, hero, "parade", null, true)
	assert_true(hero.exhausted_pile.any(func(c): return c.def.id == "bouclier_rafistole"))


# --- Slash bonus des Dagues de Rituel (3 physique) ---

func _dagues(hero_count: int = 2) -> CombatEngine:
	var e := H.setup(hero_count, "demon_torus", "dagues_rituel")
	e.heroes[0].pa = 10
	return e


func test_bonus_slash_on_another_target_for_free() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	var parade := H.give(e, hero, "parade")
	H.play(e, hero, "slash", e.boss)
	assert_eq(e.bonus_slash_options(hero), [parade])
	assert_eq(H.events(e, "choice_offered").size(), 1)
	var pa := hero.pa
	assert_true(e.bonus_slash(hero, parade.uid, e.heroes[1]).ok, "une autre cible est permise")
	assert_eq(e.heroes[1].hp, 22)
	assert_eq(hero.pa, pa, "0 PA")
	assert_true(parade in hero.discard_pile)
	assert_true(e.bonus_slash_options(hero).is_empty(), "un seul par attaque")


func test_bonus_slash_only_right_after_the_attack() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	var parade := H.give(e, hero, "parade")
	H.play(e, hero, "slash", e.boss)
	H.play(e, hero, "defense")
	assert_false(e.bonus_slash(hero, parade.uid, e.boss).ok)


func test_bonus_slash_even_if_attack_was_cancelled() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	H.give(e, hero, "parade")
	e.boss.armed_reaction = e.data.new_card("parade")
	H.play(e, hero, "slash", e.boss)
	assert_true(H.last_hit(e).cancelled)
	assert_false(e.bonus_slash_options(hero).is_empty())


func test_one_bonus_slash_after_combo() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	var a := H.give(e, hero, "parade")
	var b := H.give(e, hero, "pavois_heros")
	H.play(e, hero, "combo", e.boss)
	assert_true(e.bonus_slash(hero, a.uid, e.boss).ok)
	assert_false(e.bonus_slash(hero, b.uid, e.boss).ok)


func test_bonus_slash_is_a_weapon_attack_with_rage() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	var r := H.give(e, hero, "bouclier_rafistole")  # Épuisée
	H.play(e, hero, "rage")
	H.play(e, hero, "slash", e.boss)
	var hp := e.boss.hp
	e.bonus_slash(hero, r.uid, e.boss)
	assert_eq(hp - e.boss.hp, 5, "3 + 2 Rage")
	assert_true(r in hero.exhausted_pile, "réaction Épuisée : cartes Épuisées")


func test_no_bonus_slash_after_own_damage_card_or_with_other_weapon() -> void:
	var e := _dagues()
	var hero := e.heroes[0]
	H.give(e, hero, "parade")
	H.play(e, hero, "kunai_shabi", e.boss)
	assert_true(e.bonus_slash_options(hero).is_empty(), "Kunai : pas une attaque avec l'arme")
	var e2 := H.setup(1, "demon_torus", "baton_style")
	H.give(e2, e2.heroes[0], "parade")
	H.play(e2, e2.heroes[0], "slash", e2.boss)
	assert_true(e2.bonus_slash_options(e2.heroes[0]).is_empty())
