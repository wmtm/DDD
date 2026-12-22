extends GutTest
## Les salles de data/salles/ (dessinées dans l'Éditeur de salles) se chargent sans erreur (GDD §3, §5).

const H := preload("res://tests/combat_helper.gd")


func _room_ids() -> Array[String]:
	var ids: Array[String] = []
	for f in DirAccess.get_files_at("res://data/salles"):
		if f.ends_with(".txt"):
			ids.append(f.get_basename())
	ids.sort()
	return ids


func test_every_room_loads_without_errors() -> void:
	assert_gt(_room_ids().size(), 1)
	for id in _room_ids():
		var errors: Array[String] = []
		var b := H.data().load_room(id, errors)
		assert_eq(errors, [] as Array[String], id)
		assert_gt(b.cells.size(), 0, id)


func test_drawn_rooms_have_hero_boss_and_minion_starts() -> void:
	for id in _room_ids():
		if id == "salle_essai":
			continue
		var b := H.data().load_room(id)
		assert_eq(b.hero_starts.size(), 5, id + " : 5 cases H")
		assert_eq(b.boss_starts.size(), 4, id + " : 4 cases B")
		assert_gt(b.minion_starts.size(), 0, id + " : au moins une case m")
