class_name BoardView
extends Node2D
## Render Layer (Phase 3, placeholders) : dessine le plateau isométrique, les personnages, les cases mises
## en valeur et les nombres qui s'envolent. Il ne modifie jamais l'état du combat.
## Les vrais sprites arriveront en Phase 8 (GDD §3 : losange 2:1, 256×128) ; ici une échelle réduite.

const TILE_W := 96.0
const TILE_H := 48.0
## Pixels par niveau de hauteur.
const LEVEL_H := 10.0
## Épaisseur d'une case au niveau 0.
const BASE := 10.0
## Les murs et obstacles sont dessinés comme des blocs plus hauts.
const WALL_RISE := 34.0
const OBSTACLE_RISE := 22.0

## Une direction de la grille, vue en isométrique (x vers le bas à droite, y vers le bas à gauche).
const ISO_ARROWS := {Vector2i(1, 0): "↘", Vector2i(-1, 0): "↖", Vector2i(0, 1): "↙", Vector2i(0, -1): "↗"}
const HERO_COLORS := [Color("4aa3ff"), Color("ff6b5b"), Color("5bd17a"), Color("f5c542"), Color("c77dff")]
const TILE_COLORS := {
	"piege": Color("d94b4b"), "piege_empoisonne": Color("6fbf4a"), "rune_feu": Color("ff8a3d"),
	"rune_glace": Color("7fd6ff"), "rune_foudre": Color("ffe14d"), "rune_vent": Color("a8f0c8"),
	"rune_sang": Color("b3122e"), "rune_temps": Color("a78bfa"), "rune_tenebres": Color("2b1840"),
	"endroit_perche": Color("b58a5a"), "fouiller": Color("e8c45a"),
}
const HIGHLIGHT_COLORS := {
	"place": Color(0.35, 0.9, 0.45, 0.45), "move": Color(0.3, 0.6, 1.0, 0.35), "target": Color(1.0, 0.55, 0.2, 0.45),
	"path": Color(1.0, 0.9, 0.2, 0.6), "next": Color(1.0, 0.9, 0.2, 0.25), "zone": Color(1.0, 0.2, 0.2, 0.45),
	"route": Color(0.5, 0.8, 1.0, 0.6),
}

var controller: CombatController
var highlights: Dictionary = {}
var preview: Dictionary = {}
var hover := Vector2i(-1, -1)

var _order: Array[Vector2i] = []
var _tile_glyphs: Dictionary = {}
var _floats: Array[Dictionary] = []

## Animations temporaires (repères visuels pour tester la maquette, à retirer plus tard) : jouées une par
## une dans l'ordre des événements. Pas en avant vers la case attaquée, zone touchée en rouge, saut.
const LUNGE_TIME := 0.22
const LUNGE_DIST := 12.0
const FLASH_TIME := 0.125
const HOP_TIME := 0.28
const HOP_HEIGHT := 16.0
var _queue: Array[Dictionary] = []
var _step: Dictionary = {}
var _step_t := 0.0
var _unit_anims: Dictionary = {}   # Combatant -> {kind, dir, t, dur}
var _flash_cells: Array[Vector2i] = []
var _flash_t := 0.0


func setup(c: CombatController) -> void:
	controller = c
	_order.assign(c.board.cells.keys())
	_order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x + a.y < b.x + b.y if a.x + a.y != b.x + b.y else a.x < b.x)
	_tile_glyphs.clear()
	for sym in c.data.room_legend:
		var row: Dictionary = c.data.room_legend[sym]
		if row["type"] == "case":
			_tile_glyphs[row["valeur"]] = sym
	_floats.clear()
	_queue.clear()
	_step = {}
	_unit_anims.clear()
	_flash_cells.clear()
	queue_redraw()


## Position à l'écran (dans ce nœud) du centre du dessus de la case.
func cell_center(p: Vector2i) -> Vector2:
	var z := controller.board.z_at(p) if controller != null else 0
	return Vector2((p.x - p.y) * TILE_W / 2.0, (p.x + p.y) * TILE_H / 2.0 - z * LEVEL_H - _rise(p))


## Rectangle qui contient tout le plateau.
func bounds() -> Rect2:
	var r := Rect2()
	var first := true
	for p in _order:
		var c := cell_center(p)
		var box := Rect2(c - Vector2(TILE_W / 2.0, TILE_H / 2.0 + 30), Vector2(TILE_W, TILE_H + 30 + BASE + controller.board.z_at(p) * LEVEL_H + _rise(p)))
		r = box if first else r.merge(box)
		first = false
	return r


## La case sous un point (coordonnées de ce nœud), ou (-1, -1).
func pick(local: Vector2) -> Vector2i:
	for i in range(_order.size() - 1, -1, -1):
		var p := _order[i]
		if Geometry2D.is_point_in_polygon(local, _diamond(cell_center(p))):
			return p
	return Vector2i(-1, -1)


## Un nombre qui s'envole (dégâts, soins), à son tour dans la file des animations.
func add_float(p: Vector2i, text: String, color: Color) -> void:
	_queue.append({"kind": "float", "dur": 0.05, "pos": cell_center(p) + Vector2(0, -40), "text": text, "color": color})


## Attaque : léger pas vers la case visée ; les cases de la zone s'allument en rouge.
func add_lunge(u: Combatant, target: Vector2i, zone: Array[Vector2i]) -> void:
	var dir := Vector2.ZERO
	if controller.board.is_on_board(u):
		var from := controller.board.position_of(u)
		if from != target:
			dir = (cell_center(target) - cell_center(from)).normalized()
	_queue.append({"kind": "lunge", "dur": LUNGE_TIME, "unit": u, "dir": dir, "zone": zone.duplicate()})


## Compétence : petit saut sur place.
func add_hop(u: Combatant) -> void:
	_queue.append({"kind": "hop", "dur": HOP_TIME, "unit": u})


## Des animations sont en cours ou en attente.
func busy() -> bool:
	return not _queue.is_empty() or not _step.is_empty()


func _process(delta: float) -> void:
	var active := busy() or not _floats.is_empty() or not _unit_anims.is_empty() or _flash_t > 0.0
	if not active:
		return
	# File : l'étape suivante commence quand la précédente est finie.
	_step_t += delta
	while (_step.is_empty() or _step_t >= _step.dur) and not _queue.is_empty():
		_step_t = 0.0 if _step.is_empty() else _step_t - _step.dur
		_step = _queue.pop_front()
		_start_step(_step)
	if not _step.is_empty() and _step_t >= _step.dur and _queue.is_empty():
		_step = {}
		_step_t = 0.0
	for u in _unit_anims.keys():
		var a: Dictionary = _unit_anims[u]
		a.t += delta
		if a.t >= a.dur:
			_unit_anims.erase(u)
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash_cells.clear()
	for f in _floats:
		f.t += delta
	_floats = _floats.filter(func(f): return f.t < 1.2)
	queue_redraw()


func _start_step(s: Dictionary) -> void:
	match s.kind:
		"float":
			_floats.append({"pos": s.pos, "text": s.text, "color": s.color, "t": 0.0})
		"lunge":
			_unit_anims[s.unit] = {"kind": "lunge", "dir": s.dir, "t": 0.0, "dur": LUNGE_TIME}
			_flash_cells.assign(s.zone)
			_flash_t = FLASH_TIME
		"hop":
			_unit_anims[s.unit] = {"kind": "hop", "dir": Vector2.ZERO, "t": 0.0, "dur": HOP_TIME}


## Décalage d'un personnage pendant son animation.
func _unit_offset(u: Combatant) -> Vector2:
	if not _unit_anims.has(u):
		return Vector2.ZERO
	var a: Dictionary = _unit_anims[u]
	var k := sin(PI * clampf(a.t / a.dur, 0.0, 1.0))
	if a.kind == "lunge":
		return a.dir * LUNGE_DIST * k
	return Vector2(0, -HOP_HEIGHT * k)


func _draw() -> void:
	if controller == null:
		return
	var board := controller.board
	var font := ThemeDB.fallback_font
	var current := controller.actor()
	var inspected := controller.inspected
	for p in _order:
		var cell := board.cell(p)
		var c := cell_center(p)
		_draw_cell(cell, p, c, font)
		var kind: String = preview.get(p, highlights.get(p, ""))
		if kind != "":
			var hc: Color = HIGHLIGHT_COLORS[kind]
			draw_colored_polygon(_diamond(c), hc)
			var inset := PackedVector2Array()
			for v in _diamond(c):
				inset.append(c + (v - c) * 0.9)
			draw_polyline(_closed(inset), Color(hc, 1.0), 2.5)
		if _flash_cells.has(p):
			draw_colored_polygon(_diamond(c), Color(1.0, 0.1, 0.1, 0.65))
		if p == hover:
			draw_polyline(_closed(_diamond(c)), Color(1, 1, 1, 0.9), 2.0)
		var who := board.occupant_at(p)
		if who != null:
			_draw_unit(who, c + _unit_offset(who), font, who == current, who == inspected)
	for f in _floats:
		var a := clampf(1.2 - f.t, 0.0, 1.0)
		var pos: Vector2 = f.pos + Vector2(0, -40 * f.t)
		draw_string_outline(font, pos + Vector2(-20, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 26, 6, Color(0, 0, 0, a))
		draw_string(font, pos + Vector2(-20, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 40, 26, Color(f.color, a))


func _draw_cell(cell: BoardCell, p: Vector2i, c: Vector2, font: Font) -> void:
	var top := _diamond(c)
	if cell.is_hole():
		draw_colored_polygon(top, Color("0b0a10"))
		draw_polyline(_closed(top), Color("2a2438"), 1.0)
		return
	var base_color := Color("6b6478")
	if cell.kind == BoardCell.WALL:
		base_color = Color("3b3548")
	elif cell.is_obstacle():
		base_color = Color("8a5a3c")
	var depth := BASE + controller.board.z_at(p) * LEVEL_H + _rise(p)
	var left := PackedVector2Array([top[3], top[2], top[2] + Vector2(0, depth), top[3] + Vector2(0, depth)])
	var right := PackedVector2Array([top[2], top[1], top[1] + Vector2(0, depth), top[2] + Vector2(0, depth)])
	draw_colored_polygon(left, base_color.darkened(0.45))
	draw_colored_polygon(right, base_color.darkened(0.3))
	draw_colored_polygon(top, base_color)
	draw_polyline(_closed(top), base_color.darkened(0.5), 1.0)
	if cell.is_obstacle() and cell.is_destructible():
		draw_string(font, c + Vector2(-20, 6), str(cell.obstacle_hp), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color.WHITE)
	if cell.tile_effect != "":
		var col: Color = TILE_COLORS.get(cell.tile_effect, Color("8fb3c8"))
		if cell.tile_disabled:
			col = col.darkened(0.6)
		var inner := PackedVector2Array()
		for v in top:
			inner.append(c + (v - c) * 0.55)
		draw_colored_polygon(inner, col)
		var glyph: String = _tile_glyphs.get(cell.tile_effect, "?")
		if cell.tile_effect.begins_with("deplacement_"):
			glyph = ISO_ARROWS.get(controller.board.immediate_move_dir(p), glyph)
		var ink := Color.BLACK if col.get_luminance() > 0.45 else Color.WHITE
		draw_string(font, c + Vector2(-20, 6), glyph, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, ink)
	if not cell.entries.is_empty():
		var d: Vector2i = cell.entries[0]
		draw_string(font, c + Vector2(-20, 6), ISO_ARROWS.get(d, "•"), HORIZONTAL_ALIGNMENT_CENTER, 40, 18, Color("e8e0ff"))


func _draw_unit(u: Combatant, c: Vector2, font: Font, is_current: bool, is_inspected: bool) -> void:
	var col := _unit_color(u)
	var center := c + Vector2(0, -18)
	draw_circle(c + Vector2(0, 2), 14, Color(0, 0, 0, 0.35))
	if is_current:
		draw_arc(center, 22, 0, TAU, 32, Color("ffb347"), 4.0)
	elif is_inspected:
		draw_arc(center, 21, 0, TAU, 32, Color.WHITE, 2.0)
	draw_circle(center, 17, col)
	draw_arc(center, 17, 0, TAU, 32, col.darkened(0.5), 2.0)
	var ink := Color.BLACK if col.get_luminance() > 0.5 else Color.WHITE
	draw_string(font, center + Vector2(-20, 6), short_label(u), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, ink)
	if u.invulnerable:
		return
	# Barre de PV (et de block) au-dessus.
	var w := 44.0
	var origin := center + Vector2(-w / 2.0, -30)
	draw_rect(Rect2(origin, Vector2(w, 6)), Color(0, 0, 0, 0.7))
	var ratio := clampf(float(u.hp) / maxf(1.0, u.hp_max), 0.0, 1.0)
	draw_rect(Rect2(origin, Vector2(w * ratio, 6)), Color("e5484d"))
	if u.block > 0:
		draw_string(font, origin + Vector2(w + 3, 7), "+%d" % u.block, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8cc4ff"))


func _unit_color(u: Combatant) -> Color:
	if u.is_hero():
		var i := controller.heroes.find(u)
		return HERO_COLORS[maxi(0, i) % HERO_COLORS.size()]
	if u.invulnerable:
		return Color("9fb3c8")
	if u.is_minion:
		return Color("d8d2c0")
	return Color("9b4dff")


## Étiquette courte d'un personnage : numéro du héros, « B » pour le boss, initiale + numéro pour un minion.
func short_label(u: Combatant) -> String:
	if u.is_hero():
		return str(controller.heroes.find(u) + 1)
	if u.invulnerable:
		return "É"
	if u.is_minion:
		return u.display_name.left(1) + u.id.get_slice("_", u.id.get_slice_count("_") - 1)
	return "B"


func _rise(p: Vector2i) -> float:
	var cell := controller.board.cell(p)
	if cell == null:
		return 0.0
	if cell.kind == BoardCell.WALL:
		return WALL_RISE
	if cell.is_obstacle():
		return OBSTACLE_RISE
	return 0.0


func _diamond(c: Vector2) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -TILE_H / 2.0), c + Vector2(TILE_W / 2.0, 0),
		c + Vector2(0, TILE_H / 2.0), c + Vector2(-TILE_W / 2.0, 0)])


func _closed(poly: PackedVector2Array) -> PackedVector2Array:
	var out := poly.duplicate()
	out.append(poly[0])
	return out
