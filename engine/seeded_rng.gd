class_name SeededRng
extends RefCounted
## Le seul générateur aléatoire du combat (GDD §2). Même graine = même combat.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	_rng.seed = seed_value


## Tirage entier entre min_value et max_value inclus.
func roll(min_value: int, max_value: int) -> int:
	if min_value >= max_value:
		return min_value
	return _rng.randi_range(min_value, max_value)


## Mélange un tableau sur place (Fisher-Yates).
func shuffle(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
