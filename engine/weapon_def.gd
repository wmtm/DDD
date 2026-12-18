class_name WeaponDef
extends RefCounted
## Une arme, lue depuis data/weapons.csv (GDD §8).

## Passifs gérés par le moteur en Phase 1. Les autres sont signalés au début du combat.
const SUPPORTED_PASSIVES := ["", "debut_combat_ajoute_carte:lancer"]

var id: String
var display_name: String
var physical_min := 0
var physical_max := 0
var magic_min := 0
var magic_max := 0
var magic_element := "physique"
## Ex. {"FOR": 1, "DEX": 1}
var scaling: Dictionary = {}
var passive := ""
var reserved_for_boss := false


static func from_row(row: Dictionary) -> WeaponDef:
	var w := WeaponDef.new()
	w.id = row.get("id", "")
	w.display_name = row.get("nom", w.id)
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
	return passive in SUPPORTED_PASSIVES
