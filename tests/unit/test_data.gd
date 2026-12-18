extends GutTest
## Chargement des données de data/ (GDD §4, §6, §8).

const H := preload("res://tests/combat_helper.gd")


func test_counts_match_csv_files() -> void:
	var d := H.data()
	assert_eq(d.cards.size(), 52, "52 cartes dans cards.csv")
	assert_eq(d.weapons.size(), 20, "20 armes dans weapons.csv")
	assert_eq(d.bosses.size(), 3, "3 boss dans boss.csv")


func test_base_hero() -> void:
	var h := H.data().make_hero("h", "Héros", "lance")
	assert_eq(h.hp, 25)
	assert_eq(h.hp_max, 25)
	assert_eq(h.strength, 0)
	assert_eq(h.dexterity, 0)
	assert_eq(h.deck.size(), 10, "deck de base : 10 cartes")
	var counts := {}
	for c in h.deck:
		counts[c.def.id] = counts.get(c.def.id, 0) + 1
	assert_eq(counts, {"slash": 4, "defense": 3, "sprint": 1, "combo": 1, "focus": 1})


func test_liche() -> void:
	var b := H.data().make_boss("liche")
	assert_eq(b.hp, 30)
	assert_eq(b.pa_per_turn, 4)
	assert_eq(b.pm_per_turn, 2)
	assert_eq(b.deck.size(), 15, "deck de boss : 15 cartes")
	assert_eq(b.damage_taken_mult.get("feu"), 2.0, "passif : feu subi ×2")


func test_base_deck_is_playable_in_phase_1() -> void:
	for id in ["slash", "defense", "sprint", "combo", "focus"]:
		assert_eq(H.data().cards[id].unsupported_reason, "", id)


func test_board_cards_are_refused_with_a_reason() -> void:
	for id in ["pousser", "attirer", "invocation", "charge", "recit_tempetes", "plaquage"]:
		assert_ne(H.data().cards[id].unsupported_reason, "", id + " a besoin du plateau")
