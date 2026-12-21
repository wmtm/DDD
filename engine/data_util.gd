class_name DataUtil
extends RefCounted
## Lecture des fichiers CSV de data/ et des petites notations qu'ils utilisent.


## Lit un CSV avec en-tête. Renvoie une liste de lignes {colonne: valeur}.
static func read_csv(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Impossible d'ouvrir %s" % path)
		return rows
	var header := file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() == 1 and line[0].strip_edges() == "":
			continue
		var row := {}
		for i in header.size():
			row[header[i].strip_edges()] = line[i].strip_edges() if i < line.size() else ""
		rows.append(row)
	return rows


## "3" -> (3, 3) ; "2-5" -> (2, 5) ; "" -> (0, 0)
static func parse_range(text: String) -> Vector2i:
	var t := text.strip_edges()
	if t == "":
		return Vector2i.ZERO
	var parts := t.split("-")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return Vector2i(int(parts[0]), int(parts[1]))
	if t.is_valid_int():
		return Vector2i(int(t), int(t))
	return Vector2i(-1, -1)


## Zone "-1,0;1,0" -> [(-1, 0), (1, 0)] : décalages « latéral,profondeur » (GDD §3).
## Une paire mal écrite est ignorée ; "" ou "AUCUNE" -> liste vide.
static func parse_zone(text: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for part in text.strip_edges().split(";", false):
		var bits := part.strip_edges().split(",")
		if bits.size() == 2 and bits[0].strip_edges().is_valid_int() and bits[1].strip_edges().is_valid_int():
			var off := Vector2i(int(bits[0]), int(bits[1]))
			if not result.has(off):
				result.append(off)
	return result


## "FOR:1;DEX:2" -> {"FOR": 1, "DEX": 2}. Le mot "ARME" est ignoré ici.
static func parse_scaling(text: String) -> Dictionary:
	var result := {}
	for part in text.split(";", false):
		var bits := part.strip_edges().split(":")
		if bits.size() == 2 and bits[1].is_valid_int():
			result[bits[0]] = result.get(bits[0], 0) + int(bits[1])
	return result


static func to_int(text: String, default_value: int = 0) -> int:
	return int(text) if text.strip_edges().is_valid_int() else default_value
