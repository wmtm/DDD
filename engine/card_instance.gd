class_name CardInstance
extends RefCounted
## Un exemplaire d'une carte dans un deck. Deux Slash sont deux instances distinctes.

var uid: int
var def: CardDef
## Carte créée pendant le combat (ex. Lancer) : disparaît à la fin du combat (GDD §5).
var created_in_combat := false


func _init(p_uid: int, p_def: CardDef, p_created := false) -> void:
	uid = p_uid
	def = p_def
	created_in_combat = p_created
