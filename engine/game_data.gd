class_name GameData
extends RefCounted
## Toutes les données du jeu, chargées depuis data/. Aucune carte n'est codée en dur.

var cards: Dictionary = {}     # id -> CardDef
var weapons: Dictionary = {}   # id -> WeaponDef
var bosses: Dictionary = {}    # id -> ligne de boss.csv
var settings: Dictionary = {}  # cle -> int
var tile_effects: Dictionary = {}  # id -> ligne de cases.csv (cases spéciales)
var room_legend: Dictionary = {}   # symbole -> ligne de legende_salles.csv
var minions: Dictionary = {}       # id -> ligne de minions.csv
var _next_uid := 1


static func load_from(dir: String = "res://data") -> GameData:
	var d := GameData.new()
	for row in DataUtil.read_csv(dir + "/cards.csv"):
		var c := CardDef.from_row(row)
		d.cards[c.id] = c
	for row in DataUtil.read_csv(dir + "/weapons.csv"):
		var w := WeaponDef.from_row(row)
		d.weapons[w.id] = w
	for row in DataUtil.read_csv(dir + "/boss.csv"):
		d.bosses[row["id"]] = row
	for row in DataUtil.read_csv(dir + "/reglages.csv"):
		d.settings[row["cle"]] = DataUtil.to_int(row["valeur"])
	for row in DataUtil.read_csv(dir + "/cases.csv"):
		d.tile_effects[row["id"]] = row
	for row in DataUtil.read_csv(dir + "/legende_salles.csv"):
		d.room_legend[row["symbole"]] = row
	for row in DataUtil.read_csv(dir + "/minions.csv"):
		d.minions[row["id"]] = row
	return d


func setting(key: String) -> int:
	assert(settings.has(key), "Réglage manquant dans data/reglages.csv : " + key)
	return settings[key]


func new_card(card_id: String, created_in_combat := false) -> CardInstance:
	assert(cards.has(card_id), "Carte inconnue : " + card_id)
	var inst := CardInstance.new(_next_uid, cards[card_id], created_in_combat)
	_next_uid += 1
	return inst


## Un héros de base (GDD §4) avec le deck de base (GDD §6).
func make_hero(hero_id: String, display_name: String, weapon_id: String) -> Combatant:
	assert(weapons.has(weapon_id), "Arme inconnue : " + weapon_id)
	var h := Combatant.new()
	h.id = hero_id
	h.display_name = display_name
	h.team = Combatant.TEAM_HEROES
	h.hp_max = setting("heros_pv")
	h.hp = h.hp_max
	h.strength = setting("heros_for")
	h.dexterity = setting("heros_dex")
	h.pa_per_turn = setting("heros_pa_par_tour")
	h.pm_per_turn = setting("heros_pm_par_tour")
	h.weapon = weapons[weapon_id]
	var ids := cards.keys()
	ids.sort()
	for card_id in ids:
		var def: CardDef = cards[card_id]
		if def.source == "deck_base":
			for i in def.base_deck_copies:
				h.deck.append(new_card(card_id))
	return h


## Un boss d'après data/boss.csv. Le scaling selon le nombre de héros est fait au début du combat.
func make_boss(boss_id: String) -> Combatant:
	assert(bosses.has(boss_id), "Boss inconnu : " + boss_id)
	var row: Dictionary = bosses[boss_id]
	var b := Combatant.new()
	b.id = boss_id
	b.display_name = row["nom"]
	b.team = Combatant.TEAM_BOSS
	b.is_boss = true
	b.hp_max = DataUtil.to_int(row["pv"])
	b.hp = b.hp_max
	b.pa_per_turn = DataUtil.to_int(row["pa"])
	b.pm_per_turn = DataUtil.to_int(row["pm"])
	b.hp_per_extra_hero = DataUtil.to_int(row["pv_par_heros_au_dela_de_2"])
	b.weapon = weapons[row["arme"]]
	b.summon_type = row.get("minion", "")
	var deck_spec: String = row["deck"]
	for part in deck_spec.split(";", false):
		var bits := part.split(":")
		for i in DataUtil.to_int(bits[1], 1):
			b.deck.append(new_card(bits[0]))
	# Passifs séparés par « ; ». « mult_subi:élément:valeur » : faiblesse (GDD §4).
	var passive: String = row["passif"]
	for part in passive.split(";", false):
		var p := part.split(":")
		if p.size() == 3 and p[0] == "mult_subi":
			b.damage_taken_mult[p[1]] = float(p[2])
	return b


## Tous les corps d'un boss (GDD §4) : le corps principal en premier (celui dont la mort gagne le combat,
## ou le premier Champion), puis les autres. Champions des ombres (« champions:N ») : N corps, un seul
## deck (sur le premier) et une réserve de PV commune. Le Renégat (« personnage_lie:epee_volante ») :
## le Renégat et l'épée volante.
func make_boss_party(boss_id: String) -> Array[Combatant]:
	var main := make_boss(boss_id)
	var party: Array[Combatant] = [main]
	var passive: String = bosses[boss_id]["passif"]
	for part in passive.split(";", false):
		var p := part.split(":")
		match p[0]:
			"pioche_par_tour":
				main.draw_per_turn = int(p[1])
			"pm_par_tour":
				if p.size() > 1 and p[1] == "pm_restants_epee_volante":
					main.pm_from_linked = true
	for part in passive.split(";", false):
		var p := part.split(":")
		if p[0] == "champions":
			var pool := SharedHp.new()
			pool.hp_max = main.hp_max
			pool.hp = main.hp
			main.id = boss_id + "_1"
			main.display_name = "Champion 1"
			main.shared_hp = pool
			pool.members.append(main)
			for i in range(2, int(p[1]) + 1):
				var c := make_boss(boss_id)
				c.id = "%s_%d" % [boss_id, i]
				c.display_name = "Champion %d" % i
				c.deck.clear()  # un seul deck, sur le premier Champion
				c.draw_per_turn = main.draw_per_turn
				c.shared_hp = pool
				pool.members.append(c)
				party.append(c)
		elif p[0] == "personnage_lie" and p.size() > 1 and p[1] == "epee_volante":
			var sword := Combatant.new()
			sword.id = "epee_volante"
			sword.display_name = "Épée volante"
			sword.team = Combatant.TEAM_BOSS
			sword.invulnerable = true
			sword.hp = 1
			sword.hp_max = 1
			sword.pa_per_turn = setting("epee_volante_pa")
			sword.pm_per_turn = setting("epee_volante_pm")
			sword.draw_per_turn = 0
			sword.linked = main
			main.linked = sword
			party.append(sword)
	return party


## Un minion d'après data/minions.csv (GDD §4). `number` le distingue des autres du même type.
func make_minion(minion_id: String, number: int = 1) -> Combatant:
	assert(minions.has(minion_id), "Minion inconnu : " + minion_id)
	var row: Dictionary = minions[minion_id]
	var m := Combatant.new()
	m.id = "%s_%d" % [minion_id, number]
	m.display_name = "%s %d" % [row["nom"], number]
	m.team = Combatant.TEAM_BOSS
	m.is_minion = true
	m.minion_type = minion_id
	m.hp_max = DataUtil.to_int(row["pv"])
	m.hp = m.hp_max
	m.pa_per_turn = DataUtil.to_int(row["pa"])
	m.pm_per_turn = DataUtil.to_int(row["pm"])
	m.draw_per_turn = 0
	# Dégâts : « 1 » (physique) ou « 1:feu ».
	var dmg := str(row["attaque_degats"]).split(":")
	m.attack_damage = DataUtil.to_int(dmg[0])
	if dmg.size() > 1:
		m.attack_element = dmg[1]
	# Portée : « 1 », « 1-3 » ou « 0 ».
	var rng_bits := str(row["attaque_portee"]).split("-")
	m.attack_range_min = DataUtil.to_int(rng_bits[0])
	m.attack_range_max = DataUtil.to_int(rng_bits[-1])
	m.attack_type = row.get("attaque_type", "cac")
	for g in str(row["gimmick"]).split(";", false):
		m.gimmicks.append(g)
	m.fly_over_holes = m.gimmicks.has("survole_trous")
	m.ai = row["ia"]
	return m


## Les minions de départ d'un boss (colonne `minions_depart` de boss.csv), numérotés à partir de 1.
func make_starting_minions(boss_id: String) -> Array[Combatant]:
	var out: Array[Combatant] = []
	var row: Dictionary = bosses[boss_id]
	var type: String = row.get("minion", "")
	if type == "":
		return out
	for i in DataUtil.to_int(row["minions_depart"]):
		out.append(make_minion(type, i + 1))
	return out


## Charge une salle de data/salles/ (sans l'extension). `errors` reçoit les problèmes trouvés.
func load_room(room_id: String, errors: Array[String] = [], dir: String = "res://data/salles") -> Board:
	var b := Board.load_room("%s/%s.txt" % [dir, room_id], room_legend, errors)
	b.climb_max = setting("hauteur_montee_max")
	b.safe_drop = setting("hauteur_descente_sans_degats")
	b.height_fall_base = setting("hauteur_chute_base")
	b.melee_height_max = setting("hauteur_cac_ecart_max")
	b.range_height_step = setting("hauteur_portee_seuil")
	b.tile_defs = tile_effects
	for p in b.cells:
		var effect: String = b.cells[p].tile_effect
		if effect != "" and not tile_effects.has(effect):
			errors.append("Salle %s : case spéciale inconnue « %s »" % [room_id, effect])
	return b
