class_name CardDef
extends RefCounted
## Une carte, lue depuis data/cards.csv (GDD §6).

const TYPE_ATTACK := "ATTAQUE"
const TYPE_SKILL := "COMPETENCE"
const TYPE_REACTION := "REACTION"

## Cibles possibles en Phase 1 (sans plateau) : soi-même ou une entité choisie.
const PHASE1_TARGETS := ["soi", "case", "entite", "personnage"]
## États que le moteur sait poser en Phase 1. Coincé a besoin du plateau (adjacence).
const PHASE1_STATUSES := ["rage", "poison", "brulure", "desarme"]
## Avec le plateau (Phase 2) : cibles et effets en plus.
const BOARD_TARGETS := ["soi", "case", "entite", "personnage", "case_libre", "trajet"]
const BOARD_STATUSES := ["rage", "poison", "brulure", "desarme", "coince"]
const BOARD_EFFECT_PREFIXES := [
	"poussee:", "poussee_personnages_touches:", "attraction:", "ignore_ligne_de_tir", "cible_survole_trous",
	"etat_case_ciblee:", "teleportation", "deplacement_traversant:", "deplacement_traversant_exact:",
	"degats_a_chaque_passage", "deplacement_ligne_droite:", "degats_case_devant", "exclut_lanceur",
	"depuis_epee_volante", "deplace_epee_volante_traversant_exact:", "deplace_epee_volante_exact:",
	"fin_tour_si_epee_adjacente:", "etat_tous_champions:", "soin_pv_partages:", "invoque_minion:",
]
## Débuts d'effets gérés en Phase 1. Tout autre effet rend la carte injouable pour l'instant.
const PHASE1_EFFECT_PREFIXES := [
	"gain_block:", "gain_block_glace:", "gain_pm:", "gain_pa:", "soin:",
	"soin_lanceur:valeur_du_jet", "etat:", "etat_lanceur:", "etat_si_pv_perdus:",
	"fin_carte:etat:", "fin_carte:pioche:", "si_touche_personnage:gain_or:", "vol_or_cible:",
	"ce_tour:etat_par_coup_attaques:poison:", "ce_tour:bonus_par_coup_attaques:", "degats_soi:",
	"annule_coup", "recul_porteur:", "degats_attaquant:", "renvoie_degats_attaquant:",
	"etat_tous_champions:", "soin_pv_partages:",
]

var id: String
var display_name: String
## Texte de la carte (data/cards.csv), pour l'affichage.
var description := ""
var type: String
var cost_pa := 0
var cost_pm := 0
var target := ""
var retained := false
var lost := false
var exhausted := false
var base_deck_copies := 0
var source := ""
var gold_value := 0
var hits := 1
## Zone (GDD §3) : `zone_mode` = "ARME" (zone de l'arme), "AUCUNE" (case ciblée seule) ou "" (décalages propres).
var zone_mode := ""
var zone_offsets: Array[Vector2i] = []
## "cac", "distance", "ARME" (type de l'arme) ou "" (pas une attaque).
var range_type := ""
## Portée (GDD §3) : "ARME" = celle de l'arme ; "SOI" = le lanceur ; sinon min-max.
var uses_weapon_range := false
var range_min := 0
var range_max := 0
var straight_line := false
## Dégâts en plus de ceux de l'arme, d'un autre élément (Sprint Électrique : ARME+1-4:foudre).
var extra_min := 0
var extra_max := 0
var extra_element := ""
## Vide si la carte est jouable sur le plateau, sinon la raison.
var board_unsupported_reason := ""
var effects: PackedStringArray = []
## Réactions
var trigger := ""
var conditions: PackedStringArray = []

## Dégâts : soit ceux de l'arme (+ bonus), soit des dégâts propres.
var has_damage := false
var uses_weapon_damage := false
var damage_bonus := 0
var own_min := 0
var own_max := 0
var own_element := "physique"
var uses_weapon_scaling := false
## Scaling propre à la carte, ou en plus de celui de l'arme (Violence! : FOR ×2).
var extra_scaling: Dictionary = {}

## Vide si la carte est jouable en Phase 1, sinon la raison.
var unsupported_reason := ""


static func from_row(row: Dictionary) -> CardDef:
	var c := CardDef.new()
	c.id = row.get("id", "")
	c.display_name = row.get("nom", c.id)
	c.description = row.get("description", "")
	c.type = row.get("type", "")
	c.cost_pa = DataUtil.to_int(row.get("cout_pa", ""))
	c.cost_pm = DataUtil.to_int(row.get("cout_pm", ""))
	c.target = row.get("cible", "")
	c.retained = row.get("retenue", "") == "true"
	c.lost = row.get("perte", "") == "true"
	c.exhausted = row.get("epuisee", "") == "true"
	c.base_deck_copies = DataUtil.to_int(row.get("copies_deck_base", ""))
	c.source = row.get("source", "")
	c.gold_value = DataUtil.to_int(row.get("valeur", ""))
	c.hits = DataUtil.to_int(row.get("coups", ""), 1)
	c.range_type = String(row.get("type_portee", "")).strip_edges()
	var range_text := String(row.get("portee", "")).strip_edges()
	if range_text == "ARME":
		c.uses_weapon_range = true
	elif range_text != "SOI" and range_text != "":
		var r := DataUtil.parse_range(range_text)
		c.range_min = r.x
		c.range_max = r.y
	c.straight_line = row.get("ligne_droite", "") == "true"
	var zone_text: String = String(row.get("zone", "")).strip_edges()
	if zone_text == "ARME" or zone_text == "AUCUNE":
		c.zone_mode = zone_text
	else:
		c.zone_offsets = DataUtil.parse_zone(zone_text)
	c.effects = row.get("effets", "").split(";", false)
	c.trigger = row.get("declencheur", "")
	c.conditions = row.get("condition", "").split(";", false)
	c._parse_damage(row.get("degats", ""), row.get("scaling", ""))
	c._check_board_support()
	c._check_phase1_support()
	return c


func is_attack() -> bool:
	return type == TYPE_ATTACK


func is_reaction() -> bool:
	return type == TYPE_REACTION


## Carte jouée « depuis l'épée volante » ou qui la déplace (le Renégat, GDD §4).
func uses_flying_sword() -> bool:
	return has_effect("depuis_epee_volante") or has_effect("deplace_epee_volante")


func has_effect(prefix: String) -> bool:
	for e in effects:
		if e.begins_with(prefix):
			return true
	return false


func _parse_damage(spec: String, scaling_spec: String) -> void:
	var s := spec.strip_edges()
	uses_weapon_scaling = scaling_spec.split(";", false).has("ARME")
	extra_scaling = DataUtil.parse_scaling(scaling_spec)
	if s == "":
		return
	has_damage = true
	if s.begins_with("ARME"):
		uses_weapon_damage = true
		var rest := s.substr(4)
		if rest == "":
			return
		if rest.begins_with("+") and rest.substr(1).is_valid_int():
			damage_bonus = int(rest.substr(1))
		elif rest.begins_with("+") and rest.contains(":"):
			var extra := rest.substr(1).split(":")
			var er := DataUtil.parse_range(extra[0])
			if er.x < 0:
				unsupported_reason = "dégâts « %s » illisibles" % s
				return
			extra_min = er.x
			extra_max = er.y
			extra_element = extra[1]
		else:
			unsupported_reason = "dégâts « %s » pas encore gérés" % s
		return
	var parts := s.split(":")
	var r := DataUtil.parse_range(parts[0])
	if r.x < 0:
		unsupported_reason = "dégâts « %s » illisibles" % s
		return
	own_min = r.x
	own_max = r.y
	if parts.size() > 1:
		own_element = parts[1]


func _check_phase1_support() -> void:
	if unsupported_reason != "":
		return
	if not target in PHASE1_TARGETS:
		unsupported_reason = "cible « %s » : besoin du plateau (Phase 2) ou carte non jouable en combat" % target
		return
	for e in effects:
		var ok := false
		for p in PHASE1_EFFECT_PREFIXES:
			if e.begins_with(p):
				ok = true
				break
		if not ok:
			unsupported_reason = "effet « %s » pas encore géré (plateau ou phase suivante)" % e
			return
		var status := _status_in_effect(e)
		if status != "" and not status in PHASE1_STATUSES:
			unsupported_reason = "état « %s » : besoin du plateau (Phase 2)" % status
			return


func _check_board_support() -> void:
	if unsupported_reason != "":
		board_unsupported_reason = unsupported_reason
		return
	if not target in BOARD_TARGETS:
		board_unsupported_reason = "cible « %s » : pas encore gérée sur le plateau" % target
		return
	for e in effects:
		var ok := false
		for p in PHASE1_EFFECT_PREFIXES + BOARD_EFFECT_PREFIXES:
			if e.begins_with(p):
				ok = true
				break
		if not ok:
			board_unsupported_reason = "effet « %s » pas encore géré" % e
			return
		var status := _status_in_effect(e)
		if status != "" and not status in BOARD_STATUSES:
			board_unsupported_reason = "état « %s » pas encore géré" % status
			return


## Renvoie le nom de l'état posé par un effet, ou "".
static func _status_in_effect(e: String) -> String:
	var bits := e.split(":")
	for i in bits.size():
		if bits[i] in ["etat", "etat_lanceur", "etat_si_pv_perdus"] and i + 1 < bits.size():
			return bits[i + 1]
	return ""
