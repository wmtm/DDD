class_name Combatant
extends RefCounted
## Un personnage du combat : héros ou boss (GDD §4). Les minions arrivent avec le plateau.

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

## Multiplicateurs par élément (GDD §8). Ex. Liche : {"feu": 2.0} subi.
var damage_taken_mult: Dictionary = {}
var damage_dealt_mult: Dictionary = {}

## Effets « ce tour » (ex. Venin : +1 Poison par coup d'attaque).
var turn_venom := 0
## Goudron Enflammé : dégâts en plus sur chaque coup d'attaque ce tour, par élément.
var turn_bonus_damage: Dictionary = {}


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
