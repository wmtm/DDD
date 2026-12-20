extends GutTest
## Chargement des données de data/ (GDD §4, §6, §8).

const H := preload("res://tests/combat_helper.gd")


func test_counts_match_csv_files() -> void:
	var d := H.data()
	assert_eq(d.cards.size(), 79, "79 cartes dans cards.csv")
	assert_eq(d.weapons.size(), 25, "25 armes dans weapons.csv")
	assert_eq(d.bosses.size(), 8, "8 boss dans boss.csv")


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
	for id in ["pousser", "grappin", "invocation", "charge", "recit_tempetes", "plaquage"]:
		assert_ne(H.data().cards[id].unsupported_reason, "", id + " a besoin du plateau")


func test_every_attack_is_melee_or_ranged() -> void:
	# GDD §3 : chaque attaque est CaC ou Distance ; une carte ARME prend le type de l'arme.
	for row in DataUtil.read_csv("res://data/cards.csv"):
		var expected: Array = ["cac", "distance", "ARME"] if row["type"] == "ATTAQUE" else [""]
		assert_has(expected, row["type_portee"], row["id"])
	for row in DataUtil.read_csv("res://data/weapons.csv"):
		assert_has(["cac", "distance"], row["type_portee"], row["id"])
	for row in DataUtil.read_csv("res://data/minions.csv"):
		assert_has(["cac", "distance", "aucun"], row["attaque_type"], row["id"])


func test_special_tiles_file() -> void:
	# GDD §3 : 14 cases spéciales, chacune avec un moment connu et un effet.
	var rows := DataUtil.read_csv("res://data/cases.csv")
	assert_eq(rows.size(), 14, "14 cases spéciales dans cases.csv")
	for row in rows:
		assert_has(["debut_tour", "debut_tour_avant_block", "sur_la_case", "en_entrant"], row["moment"], row["id"])
		assert_ne(row["effets"], "", row["id"])


func test_boss_decks_have_15_known_cards() -> void:
	# GDD §4 : chaque boss a un deck de 15 cartes, toutes présentes dans cards.csv.
	var d := H.data()
	for id in d.bosses:
		var total := 0
		for part in String(d.bosses[id]["deck"]).split(";"):
			var bits := part.split(":")
			assert_true(d.cards.has(bits[0]), "%s : carte inconnue %s" % [id, bits[0]])
			total += int(bits[1])
		assert_eq(total, 15, id + " : 15 cartes")


func test_boss_with_two_passives() -> void:
	# Armure possédée : foudre subie ×2 (et 4 block de glace en fin de tour, Phase 2).
	var b := H.data().make_boss("armure_possedee")
	assert_eq([b.hp, b.pa_per_turn, b.pm_per_turn], [30, 2, 2])
	assert_eq(b.damage_taken_mult.get("foudre"), 2.0, "foudre subie ×2")
	assert_eq(b.deck.size(), 15)
