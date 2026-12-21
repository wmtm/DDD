class_name Combatant
extends RefCounted
## Un personnage du combat : héros, boss ou minion (GDD §4).

const TEAM_HEROES := "heros"
const TEAM_BOSS := "boss"

var id: String
var display_name: String
var team: String
var is_boss := false

var hp := 0
var hp_max := 0
var pa := 0
var pm := 0
var block := 0
var strength := 0   # FOR
var dexterity := 0  # DEX
var gold := 0
var initiative := 0
var pa_per_turn := 3
var pm_per_turn := 1
var alive := true

var weapon: WeaponDef
## Boss : PV en plus par héros au-delà de 2 (GDD §4).
var hp_per_extra_hero := 0

## Deck permanent (entre les combats). Les cartes Perdues en sont retirées.
var deck: Array[CardInstance] = []
## Piles du combat en cours.
var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var exhausted_pile: Array[CardInstance] = []
var armed_reaction: CardInstance = null

## États à valeur : "poison", "brulure", "rage".
var statuses: Dictionary = {}
## Désarmé (max 1) : posé maintenant, actif pendant le prochain tour du porteur (GDD §10).
var disarmed_pending := false
var disarmed_active := false

## Boss à plusieurs corps (GDD §4).
## Réserve de PV commune (Champions des ombres) ; null : PV propres.
var shared_hp: SharedHp = null
## Ne subit jamais de dégâts et ne peut pas mourir (épée volante).
var invulnerable := false
## Personnage lié : l'épée volante pour le Renégat, le Renégat pour l'épée.
var linked: Combatant = null
## Reçoit à chaque tour les PM qu'il reste à son personnage lié (le Renégat).
var pm_from_linked := false
var pending_linked_pm := 0
## Cartes piochées au début du tour (-1 : le réglage général).
var draw_per_turn := -1
## Effets de fin de tour posés par une carte (Protège !) : [{kind, value}].
var turn_end_effects: Array[Dictionary] = []

## Minions (GDD §4) : pas de deck, une attaque fixe (1 PA), un gimmick, une IA. Données : minions.csv.
var is_minion := false
var minion_type := ""
## Invocation : son invocateur (elle joue juste après lui). null pour un minion de départ.
var summoner: Combatant = null
var attack_damage := 0
var attack_element := "physique"
var attack_range_min := 1
var attack_range_max := 1
## "cac", "distance" ou "aucun" (Dynamo Musicale : une action sans dégâts).
var attack_type := "cac"
var gimmicks: Array[String] = []
var ai := ""
## Survole les trous en marchant (Orizuru) : passe au-dessus, ne s'y arrête pas.
var fly_over_holes := false
## Boss : le minion que ses cartes Invocation / Origami font apparaître (colonne `minion` de boss.csv).
var summon_type := ""

## Coincé (GDD §10) : l'ennemi adjacent qui le tient (null : pas Coincé). `stuck_ends_this_turn` :
## l'état finit à la fin du tour en cours du porteur (faux s'il l'a reçu hors de son tour).
var stuck_source: Combatant = null
var stuck_ends_this_turn := false

## Multiplicateurs par élément (GDD §8). Ex. Liche : {"feu": 2.0} subi.
var damage_taken_mult: Dictionary = {}
var damage_dealt_mult: Dictionary = {}

## Effets « ce tour » (ex. Venin : +1 Poison par coup d'attaque).
var turn_venom := 0
## Goudron Enflammé : dégâts en plus sur chaque coup d'attaque ce tour, par élément.
var turn_bonus_damage: Dictionary = {}
## Trancheuse de Dragon : cartes d'attaque avec l'arme jouées ce tour.
var turn_weapon_attack_cards := 0
## Katana des Montagnes : attaques avec l'arme qui ont touché chaque entité ce tour (id -> nombre).
var turn_attack_cards_on: Dictionary = {}


func passive(name: String) -> int:
	return weapon.passive_value(name) if weapon != null else 0


## Remise à zéro des compteurs « ce tour ».
func clear_turn_counters() -> void:
	turn_end_effects.clear()
	turn_venom = 0
	turn_bonus_damage.clear()
	turn_weapon_attack_cards = 0
	turn_attack_cards_on.clear()


## Gimmicks d'un minion qui commencent par `prefix` (le préfixe retiré).
func gimmicks_with(prefix: String) -> Array[String]:
	var out: Array[String] = []
	for g in gimmicks:
		if g.begins_with(prefix):
			out.append(g.substr(prefix.length()))
	return out


func stat(stat_name: String) -> int:
	match stat_name:
		"FOR":
			return strength
		"DEX":
			return dexterity
	return 0


func status(status_name: String) -> int:
	return statuses.get(status_name, 0)


func is_hero() -> bool:
	return team == TEAM_HEROES


func is_enemy_of(other: Combatant) -> bool:
	return other != null and other.team != team
