class_name IceSpikes
extends Node2D
## Render Layer : effet « Pics de glace » sur UNE case. Origine du nœud = centre du dessus de la case,
## à l'échelle du GDD §3 (case de 256 x 128) ; mettre `scale` pour une case plus petite.
## Affichage seulement : le hasard vient d'une graine donnée par l'appelant, jamais du RNG du moteur.
## Tout est dessiné depuis une seule planche, donc les cases se regroupent en très peu d'appels au GPU.

signal finished

const SHEET := "res://assets/effets/pics_de_glace.png"
const REGIONS := "res://assets/effets/pics_de_glace.json"
const SETTINGS := "res://assets/effets/pics_de_glace_reglages.json"
const HALF_W := 128.0
const HALF_H := 64.0

static var _sheet: Texture2D
static var _regions: Dictionary
static var _settings: Dictionary

## Faux : l'appelant fait avancer l'effet lui-même avec `advance()` (tests, captures).
var auto_play := true
var elapsed := 0.0
var duration := 0.0
## {pos, size, angle (rad), shape} ; triés du fond vers l'avant.
var spikes: Array[Dictionary] = []
## {pos, life, period, cross, circle, angle, spin}
var sparks: Array[Dictionary] = []


## Même case + même numéro d'effet = même dessin.
static func seed_for(cell: Vector2i, serial: int) -> int:
	return hash([cell.x, cell.y, serial])


static func settings() -> Dictionary:
	_load_shared()
	return _settings


static func _load_shared() -> void:
	if _sheet != null:
		return
	_sheet = load(SHEET)
	_regions = JSON.parse_string(FileAccess.get_file_as_string(REGIONS))
	_settings = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))


func setup(effect_seed: int) -> void:
	_load_shared()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rng := RandomNumberGenerator.new()
	rng.seed = effect_seed
	elapsed = 0.0
	_make_spikes(rng)
	_make_sparks(rng)
	duration = float(_settings["pic_duree_s"])
	for s in sparks:
		duration = maxf(duration, float(s["life"]))
	queue_redraw()


func _make_spikes(rng: RandomNumberGenerator) -> void:
	spikes.clear()
	var tilt := deg_to_rad(float(_settings["pic_inclinaison_deg"]))
	var shapes: int = (_regions["pic"] as Array).size()
	spikes.append({"pos": Vector2.ZERO, "size": 1.0, "angle": rng.randf_range(-tilt, tilt), "shape": rng.randi_range(0, shapes - 1)})
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var depth := -1.0 if rng.randf() < 0.5 else 1.0
	for i in _pick_int(rng, "petits_pics_nombre"):
		# un de chaque côté, le 3e à une autre profondeur ; toujours dans le losange
		var u := rng.randf_range(0.5, 0.8)
		var v := (1.0 - u) * rng.randf_range(0.25, 0.8) * (depth if i < 2 else -depth)
		var angle := rng.randf_range(0.0, tilt) * side   # vers l'extérieur
		spikes.append({"pos": Vector2(u * side * HALF_W, v * HALF_H), "size": _pick(rng, "petits_pics_taille"),
			"angle": angle, "shape": rng.randi_range(0, shapes - 1)})
		side = -side
	spikes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["pos"].y < b["pos"].y)


func _make_sparks(rng: RandomNumberGenerator) -> void:
	sparks.clear()
	for i in _pick_int(rng, "croix_nombre"):
		var u := rng.randf_range(-0.85, 0.85)
		var v := rng.randf_range(-1.0, 1.0) * (1.0 - absf(u))
		sparks.append({"pos": Vector2(u * HALF_W, v * HALF_H - rng.randf() * float(_settings["croix_hauteur_px"])),
			"life": _pick(rng, "croix_duree_s"), "period": _pick(rng, "croix_periode_s"),
			"cross": rng.randi_range(0, (_regions["croix"] as Array).size() - 1),
			"circle": rng.randi_range(0, (_regions["cercle"] as Array).size() - 1),
			"angle": rng.randf_range(0.0, TAU),
			"spin": deg_to_rad(_pick(rng, "cercle_rotation_deg_s")) * (-1.0 if rng.randf() < 0.5 else 1.0)})


func _pick(rng: RandomNumberGenerator, key: String) -> float:
	return rng.randf_range(float(_settings[key][0]), float(_settings[key][1]))


func _pick_int(rng: RandomNumberGenerator, key: String) -> int:
	return rng.randi_range(int(_settings[key][0]), int(_settings[key][1]))


func _process(delta: float) -> void:
	if auto_play:
		advance(delta)


func advance(delta: float) -> void:
	if duration <= 0.0 or elapsed >= duration:
		return
	elapsed += delta
	queue_redraw()
	if elapsed >= duration:
		finished.emit()
		if auto_play:
			queue_free()


## Taille des pics (0 à 1) : part très vite et ralentit à la fin.
func spike_growth(t: float) -> float:
	var grow := clampf(t / float(_settings["pic_apparition_s"]), 0.0, 1.0)
	var fade := clampf((float(_settings["pic_duree_s"]) - t) / float(_settings["pic_disparition_s"]), 0.0, 1.0)
	return (1.0 - pow(1.0 - grow, 3.0)) * fade * fade


## Taille d'une croix et de son cercle : grossit, oscille en douceur entre 60 % et 100 %, rétrécit à 0.
func spark_size(s: Dictionary, t: float) -> float:
	var t_in := float(_settings["croix_apparition_s"])
	var lo := float(_settings["croix_taille"][0])
	var hi := float(_settings["croix_taille"][1])
	var size := hi * smoothstep(0.0, t_in, t)
	if t > t_in:
		size = lerpf(lo, hi, 0.5 + 0.5 * cos(TAU * (t - t_in) / float(s["period"])))
	return size * smoothstep(0.0, float(_settings["croix_disparition_s"]), float(s["life"]) - t)


func _draw() -> void:
	if duration <= 0.0 or elapsed >= duration:
		return
	var g := spike_growth(elapsed)
	for s in spikes:
		_stamp("pic", s["shape"], s["pos"], s["angle"], g * float(s["size"]))
	for s in sparks:
		var size := spark_size(s, elapsed)
		_stamp("cercle", s["circle"], s["pos"], float(s["angle"]) + float(s["spin"]) * elapsed, size)
		_stamp("croix", s["cross"], s["pos"], 0.0, size)


func _stamp(kind: String, index: int, pos: Vector2, angle: float, size: float) -> void:
	if size <= 0.001:
		return
	var r: Dictionary = _regions[kind][index]
	var region := Rect2(r["region"][0], r["region"][1], r["region"][2], r["region"][3])
	draw_set_transform(pos, angle, Vector2(size, size))
	draw_texture_rect_region(_sheet, Rect2(Vector2(r["decalage"][0], r["decalage"][1]), region.size), region)
