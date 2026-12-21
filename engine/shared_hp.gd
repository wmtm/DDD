class_name SharedHp
extends RefCounted
## Réserve de PV commune à plusieurs corps d'un boss (Champions des ombres, GDD §4).

var hp := 0
var hp_max := 0
## Les corps qui partagent la réserve.
var members: Array[Combatant] = []
## Ordre des derniers dégâts subis : le dernier de la liste est le dernier touché.
var damage_order: Array[Combatant] = []


func alive_members() -> Array[Combatant]:
	return members.filter(func(c: Combatant) -> bool: return c.alive) as Array[Combatant]


func note_damage(c: Combatant) -> void:
	damage_order.erase(c)
	damage_order.append(c)
