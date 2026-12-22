class_name WeaponDef
extends RefCounted
## Une arme, lue depuis data/weapons.csv (GDD §8).

## Passifs gérés par le moteur en Phase 1 (début du texte du passif).
## Bâton des tempêtes et Martache (poussée) : Phase 2. Pelle (Trésor) : Phase 6. Dagues : demandes de choix.
const SUPPORTED_PASSIVES := [
	"debut_combat_ajoute_carte:lancer", "fin_tour_si_aucune_perte_pv:", "limite_cartes_attaque_arme_par_tour:",
	"gain_block_glace_par_carte_attaque_arme:", "bonus_3e_attaque_meme_entite:", "pioche_par_entite_tuee:",
	"brise_block_si_absorbe", "slash_bonus_defausse_reaction:", "pousse_selon_degats",
	"poussee_optionnelle:", "coups_arme:",
]

var id: String
var display_name: String
## Texte de l'arme (data/weapons.csv), pour l'affichage.
var description := ""
var physical_min := 0
var physical_max := 0
var magic_min := 0
var magic_max := 0
var magic_element := "physique"
## Ex. {"FOR": 1, "DEX": 1}
var scaling: Dictionary = {}
var passive := ""
## Zone de l'arme : décalages « latéral,profondeur » autour de la case ciblée (GDD §3). Vide : case seule.
var zone_offsets: Array[Vector2i] = []
## "cac" ou "distance" (GDD §3).
var range_type := "cac"
## Portée (GDD §3, §8).
var range_min := 1
var range_max := 1
var diagonals := false
var straight_line := false
var ignore_sight := false
var reserved_for_boss := false


static func from_row(row: Dictionary) -> WeaponDef:
	var w := WeaponDef.new()
	w.id = row.get("id", "")
	w.display_name = row.get("nom", w.id)
	w.description = row.get("description", "")
	var phys := DataUtil.parse_range(row.get("degats_physiques", "0"))
	w.physical_min = phys.x
	w.physical_max = phys.y
	var magic := DataUtil.parse_range(row.get("degats_magiques", "0"))
	w.magic_min = magic.x
	w.magic_max = magic.y
	if row.get("element_magique", "") != "":
		w.magic_element = row["element_magique"]
	w.scaling = DataUtil.parse_scaling(row.get("scaling", ""))
	w.passive = row.get("passif", "")
	w.reserved_for_boss = row.get("reserve_boss", "") == "true"
	w.zone_offsets = DataUtil.parse_zone(row.get("zone", ""))
	var r := DataUtil.parse_range(row.get("portee", "1"))
	if r.x >= 0 and row.get("portee", "") != "":
		w.range_min = r.x
		w.range_max = r.y
	w.diagonals = row.get("diagonales", "") == "true"
	w.straight_line = row.get("ligne_droite", "") == "true"
	w.ignore_sight = row.get("ignore_ligne_de_tir", "") == "true"
	if String(row.get("type_portee", "")).strip_edges() != "":
		w.range_type = String(row["type_portee"]).strip_edges()
	return w


func has_physical() -> bool:
	return physical_max > 0


func has_magic() -> bool:
	return magic_max > 0


## Les composantes de dégâts de l'arme, la physique d'abord.
## Chaque composante : {element, min, max, physical}
func components() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if has_physical():
		result.append({"element": "physique", "min": physical_min, "max": physical_max, "physical": true})
	if has_magic():
		result.append({"element": magic_element, "min": magic_min, "max": magic_max, "physical": false})
	return result


func passive_supported() -> bool:
	if passive == "":
		return true
	for p in SUPPORTED_PASSIVES:
		if passive.begins_with(p):
			return true
	return false


## Valeur du passif s'il commence par `name` (le dernier nombre du texte, 1 s'il n'y en a pas), sinon 0.
func passive_value(name: String) -> int:
	if not passive.begins_with(name):
		return 0
	var bits := passive.split(":")
	for i in range(bits.size() - 1, -1, -1):
		if bits[i].is_valid_int():
			return int(bits[i])
	return 1
