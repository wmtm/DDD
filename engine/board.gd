class_name Board
extends RefCounted
## Le plateau d'un combat (GDD §3, §9) : les cases et qui se trouve où. Logique pure, aucun affichage.
## Coordonnées : x = colonne (vers la droite), y = rangée (vers le bas), comme dans les fichiers de salle.

const DIRS_4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const HEIGHTS_MARKER := "[hauteurs]"
const MAX_HEIGHT := 20
const DIR_NAMES := {"droite": Vector2i(1, 0), "gauche": Vector2i(-1, 0), "bas": Vector2i(0, 1), "haut": Vector2i(0, -1)}

var name := ""
var width := 0
var height := 0
var cells: Dictionary = {}          # Vector2i -> BoardCell (les cases « rien » n'y sont pas)
var hero_starts: Array[Vector2i] = []
var boss_starts: Array[Vector2i] = []
var minion_starts: Array[Vector2i] = []
## Règles de hauteur (GDD §3), prises dans data/reglages.csv par GameData.load_room.
var climb_max := 1          # niveaux qu'on peut monter d'une case à la voisine
var safe_drop := 1          # niveaux qu'on peut descendre sans dégâts
var height_fall_base := 3   # dégâts de la première descente qui en fait, +1 par niveau en plus
var melee_height_max := 2   # écart de hauteur maximal pour une attaque au corps à corps
## Cases spéciales (lignes de data/cases.csv par id), pour les effets « sur la case » (Endroit Perché).
var tile_defs: Dictionary = {}
var range_height_step := 3  # au-delà de cet écart, la hauteur change la portée nécessaire (attaques à distance)
var _occupants: Dictionary = {}     # Vector2i -> Combatant
var _positions: Dictionary = {}     # Combatant -> Vector2i


## Construit un plateau depuis le texte d'une salle (voir data/salles/) et la légende
## Après la ligne [hauteurs], une seconde grille de chiffres donne la hauteur z de chaque case (0 par défaut).
## (lignes de data/legende_salles.csv, indexées par symbole). `errors` reçoit les problèmes trouvés.
static func from_text(text: String, legend: Dictionary, room_name: String = "", errors: Array[String] = []) -> Board:
	var b := Board.new()
	b.name = room_name
	var rows: Array[String] = []
	var heights: Array[String] = []
	var in_heights := false
	for raw in text.split("\n"):
		var line := raw.strip_edges(false, true)
		if line.strip_edges() == "" or line.strip_edges().begins_with("//"):
			continue
		if line.strip_edges().to_lower() == HEIGHTS_MARKER:
			in_heights = true
			continue
		if in_heights:
			heights.append(line)
		else:
			rows.append(line)
	b.height = rows.size()
	for y in rows.size():
		var line: String = rows[y]
		b.width = maxi(b.width, line.length())
		for x in line.length():
			var symbol := line[x]
			var p := Vector2i(x, y)
			if not legend.has(symbol):
				errors.append("Salle %s, ligne %d, colonne %d : symbole inconnu « %s »" % [room_name, y + 1, x + 1, symbol])
				continue
			var entry: Dictionary = legend[symbol]
			var kind: String = entry["type"]
			if kind == "rien":
				continue
			var c := BoardCell.new(p)
			match kind:
				"sol":
					pass
				"mur":
					c.kind = BoardCell.WALL
				"obstacle":
					c.kind = BoardCell.OBSTACLE
					c.obstacle_hp = DataUtil.to_int(entry["valeur"])
				"trou":
					c.kind = BoardCell.HOLE
				"sens_unique":
					c.entries.append(DIR_NAMES[entry["valeur"]])
				"case":
					c.tile_effect = entry["valeur"]
				"depart_heros":
					b.hero_starts.append(p)
				"depart_boss":
					b.boss_starts.append(p)
				"depart_minion":
					b.minion_starts.append(p)
				_:
					errors.append("Légende : type inconnu « %s » pour « %s »" % [kind, symbol])
			b.cells[p] = c
	# Hauteurs (optionnel) : une grille de la même forme, après la ligne [hauteurs] (0-9 puis A = 10 à K = 20).
	for y in heights.size():
		var line: String = heights[y]
		for x in line.length():
			var ch := line[x]
			if ch == "-" or ch == ".":
				continue
			var z := height_from_char(ch)
			if z < 0:
				errors.append("Salle %s, hauteurs, ligne %d, colonne %d : « %s » n'est pas une hauteur (0-9 ou A-K)" % [room_name, y + 1, x + 1, ch])
				continue
			var p := Vector2i(x, y)
			if b.cells.has(p):
				b.cells[p].z = z
	return b


## Charge une salle depuis un fichier (ex. res://data/salles/salle_essai.txt).
static func load_room(path: String, legend: Dictionary, errors: Array[String] = []) -> Board:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("Impossible d'ouvrir %s" % path)
		return Board.new()
	return from_text(file.get_as_text(), legend, path.get_file().get_basename(), errors)


## Hauteur d'un caractère de la grille [hauteurs] : 0-9, puis A (10) à K (20). -1 si invalide.
static func height_from_char(ch: String) -> int:
	if ch.is_valid_int():
		return int(ch)
	var code := ch.to_upper().unicode_at(0) - "A".unicode_at(0)
	if ch.length() == 1 and code >= 0 and code <= MAX_HEIGHT - 10:
		return 10 + code
	return -1


# --- Cases ---

func has_cell(p: Vector2i) -> bool:
	return cells.has(p)


func cell(p: Vector2i) -> BoardCell:
	return cells.get(p)


## Les cases voisines (4 directions) qui existent sur le plateau.
func neighbors(p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in DIRS_4:
		if cells.has(p + d):
			out.append(p + d)
	return out


## Distance de Manhattan (GDD §3).
static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Distance en carré, pour les armes « diagonales » (Chebyshev, GDD §3).
static func distance_square(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Position écran du losange d'une case (GDD §3) : X = (x − y) × 128, Y = (x + y) × 64.
static func to_screen(p: Vector2i) -> Vector2:
	return Vector2((p.x - p.y) * 128, (p.x + p.y) * 64)


# --- Occupants ---

func occupant_at(p: Vector2i) -> Combatant:
	return _occupants.get(p)


func is_occupied(p: Vector2i) -> bool:
	return _occupants.has(p)


func position_of(c: Combatant) -> Vector2i:
	return _positions.get(c, Vector2i(-1, -1))


## Tous les personnages posés sur le plateau.
func occupants() -> Array[Combatant]:
	var out: Array[Combatant] = []
	out.assign(_positions.keys())
	return out


func is_on_board(c: Combatant) -> bool:
	return _positions.has(c)


## Une case où un personnage peut se tenir : existe, marchable, libre.
func is_free(p: Vector2i) -> bool:
	var c := cell(p)
	return c != null and c.is_walkable() and not is_occupied(p)


## Pose un personnage sur une case libre. Renvoie false si c'est impossible.
func place(c: Combatant, p: Vector2i) -> bool:
	if not is_free(p):
		return false
	remove(c)
	_occupants[p] = c
	_positions[c] = p
	return true


## Retire un personnage du plateau (mort, chute).
func remove(c: Combatant) -> void:
	if _positions.has(c):
		_occupants.erase(_positions[c])
		_positions.erase(c)


# --- Marche (GDD §9) ---

const _PATH_INF := 1 << 40
const _DAMAGE_WEIGHT := 1 << 20  # éviter les dégâts passe avant tout
const _ARROW_WEIGHT := 1 << 12   # puis éviter les flèches, puis la longueur du chemin


## Case de Déplacement immédiat : une marche qui y entre s'y arrête (puis le déplacement forcé s'applique).
func is_immediate_move(p: Vector2i) -> bool:
	var c := cell(p)
	return c != null and c.tile_effect.begins_with("deplacement_")


## Sens d'une case de Déplacement immédiat (→ ← ↑ ↓), (0, 0) si ce n'en est pas une.
func immediate_move_dir(p: Vector2i) -> Vector2i:
	if not is_immediate_move(p):
		return Vector2i.ZERO
	var name_part := cell(p).tile_effect.trim_prefix("deplacement_")
	return DIR_NAMES.get(name_part, Vector2i.ZERO)


## La case libre et marchable la plus proche de `p` (`p` elle-même si possible), (-1, -1) si aucune.
## À égalité de distance : ordre droite, gauche, bas, haut, puis lecture de la grille.
func nearest_free_cell(p: Vector2i) -> Vector2i:
	if is_free(p):
		return p
	for d in DIRS_4:
		if is_free(p + d):
			return p + d
	var best := Vector2i(-1, -1)
	var best_d := 1 << 30
	for y in height:
		for x in width:
			var q := Vector2i(x, y)
			if is_free(q) and distance(p, q) < best_d:
				best = q
				best_d = distance(p, q)
	return best


# Marche en cours : survole les trous (find_path).
var _fly := false


## Chemin d'une marche de `start` à `target` en `max_steps` pas au plus (GDD §9) : le chemin sans effet
## négatif d'abord (dégâts de chute de hauteur, puis flèches de Déplacement immédiat), puis le plus court ;
## à égalité, on part à l'horizontale. Si le chemin passe par une flèche, il s'arrête sur elle : la marche
## y est interrompue par le déplacement forcé.
## Renvoie {"path": cases après le départ, "damage": dégâts de chute prévus, "stopped_on_arrow": bool},
## ou {} si impossible.
func find_path(start: Vector2i, target: Vector2i, max_steps: int, fly_over_holes := false) -> Dictionary:
	if start == target or not is_free(target):
		return {}
	var memo := {}
	_fly = fly_over_holes
	if _best_from(start, max_steps, target, memo) >= _PATH_INF:
		return {}
	var path: Array[Vector2i] = []
	var damage := 0
	var p := start
	var k := max_steps
	var stopped := false
	while p != target:
		var best := _PATH_INF
		var next := p
		for n in _walk_options(p, target):
			var cost := _step_cost(p, n, target) + _best_from(n, k - 1, target, memo)
			if cost < best:
				best = cost
				next = n
		damage += height_fall_damage(p, next)
		path.append(next)
		p = next
		k -= 1
		if p != target and is_immediate_move(p):
			stopped = true
			break
	return {"path": path, "damage": damage, "stopped_on_arrow": stopped}


## Toutes les cases qu'une marche de `max_steps` pas au plus peut atteindre : case -> dégâts minimum.
func reachable_cells(start: Vector2i, max_steps: int, fly_over_holes := false) -> Dictionary:
	var out := {}
	var keys := cells.keys()
	keys.sort()
	for p: Vector2i in keys:
		if p == start or distance(start, p) > max_steps:
			continue
		var r := find_path(start, p, max_steps, fly_over_holes)
		if not r.is_empty() and not r.stopped_on_arrow:
			out[p] = r.damage
	return out


# Voisins utilisables pendant une marche, dans l'ordre de préférence : horizontale d'abord.
func _walk_options(p: Vector2i, target: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in DIRS_4:
		var n := p + d
		if can_step(p, n) or (_fly and n != target and can_fly_over(p, n)):
			out.append(n)
	return out


## Survol (Orizuru) : passer au-dessus d'un trou libre ; on ne s'y arrête pas.
func can_fly_over(from: Vector2i, to: Vector2i) -> bool:
	var c := cell(to)
	if distance(from, to) != 1 or c == null or not c.is_hole() or is_occupied(to):
		return false
	return c.allows_entry(to - from)


func _step_cost(from: Vector2i, to: Vector2i, target: Vector2i) -> int:
	var arrow := 1 if to != target and is_immediate_move(to) else 0
	return 1 + height_fall_damage(from, to) * _DAMAGE_WEIGHT + arrow * _ARROW_WEIGHT


func _best_from(p: Vector2i, k: int, target: Vector2i, memo: Dictionary) -> int:
	if p == target:
		return 0
	if k <= 0 or distance(p, target) > k:
		return _PATH_INF
	var key := Vector3i(p.x, p.y, k)
	if memo.has(key):
		return memo[key]
	memo[key] = _PATH_INF  # garde-fou contre les boucles
	var best := _PATH_INF
	for n in _walk_options(p, target):
		var rest := _best_from(n, k - 1, target, memo)
		if rest < _PATH_INF:
			best = mini(best, _step_cost(p, n, target) + rest)
	memo[key] = best
	return best


# --- Placement de début de combat (GDD §5) ---

## Cases de départ encore libres parmi `starts`.
func free_starts(starts: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in starts:
		if is_free(p):
			out.append(p)
	return out


## Pose chaque minion sur une case de départ de minion libre tirée au hasard. S'il n'y en a plus :
## sur la case libre la plus proche d'une case de départ de minion. Renvoie false si un minion n'a pas pu être posé.
func place_minions(minions: Array[Combatant], rng: SeededRng) -> bool:
	var ok := true
	for m in minions:
		var options := free_starts(minion_starts)
		if not options.is_empty():
			place(m, options[rng.roll(0, options.size() - 1)])
			continue
		var best := Vector2i(-1, -1)
		var best_d := 1 << 30
		var keys := cells.keys()
		keys.sort()
		for p: Vector2i in keys:
			if not is_free(p):
				continue
			for s in minion_starts:
				var d := distance(p, s)
				if d < best_d:
					best_d = d
					best = p
		if best == Vector2i(-1, -1):
			ok = false
		else:
			place(m, best)
	return ok


## Pas d'une case vers une voisine : la case d'arrivée doit être libre, accepter ce sens (GDD §9)
## et ne pas être trop haute (GDD §3, Hauteurs).
func can_step(from: Vector2i, to: Vector2i) -> bool:
	var dir := to - from
	if distance(from, to) != 1 or not is_free(to):
		return false
	if is_height_wall(from, to):
		return false
	return cell(to).allows_entry(dir)


# --- Hauteurs (GDD §3) ---

func z_at(p: Vector2i) -> int:
	var c := cell(p)
	return c.z if c != null else 0


## La case `to` est trop haute pour y monter depuis `from` : une paroi (collision pour un déplacement forcé).
func is_height_wall(from: Vector2i, to: Vector2i) -> bool:
	return z_at(to) - z_at(from) > climb_max


## Dégâts de chute de hauteur en passant de `from` à `to` : 0 si on monte ou descend peu.
## Ex. (réglages de base) : 2 niveaux = 3, 3 niveaux = 4, du niveau 4 au niveau 0 = 5.
func height_fall_damage(from: Vector2i, to: Vector2i) -> int:
	var drop := z_at(from) - z_at(to)
	if drop <= safe_drop:
		return 0
	return height_fall_base + (drop - safe_drop - 1)


## Une attaque au corps à corps depuis `attacker` peut toucher la case `target` (écart de hauteur).
## Les attaques à distance ignorent la hauteur.
func melee_height_ok(attacker: Vector2i, target: Vector2i) -> bool:
	return absi(z_at(target) - z_at(attacker)) <= melee_height_max


## Portée nécessaire (PO) pour qu'une attaque à distance depuis `attacker` atteigne `target` (GDD §3) :
## la distance, +1 par niveau au-delà de 3 au-dessus, −1 par niveau au-delà de 3 en dessous, jamais sous 1.
## `square` : distance en carré (armes « diagonales »).
func ranged_range_needed(attacker: Vector2i, target: Vector2i, square := false) -> int:
	var d := distance_square(attacker, target) if square else distance(attacker, target)
	var dz := z_at(target) - z_at(attacker)
	if dz > range_height_step:
		d += dz - range_height_step
	elif dz < -range_height_step:
		d -= -dz - range_height_step
	return maxi(d, 1)


## La case `p` est adjacente à l'attaquant et 4 niveaux ou plus au-dessus de lui : elle bloque la ligne
## de tir comme un obstacle et une zone ne la touche pas (GDD §3). Aucune autre hauteur ne bloque.
func height_blocks_sight(attacker: Vector2i, p: Vector2i) -> bool:
	return distance(attacker, p) == 1 and z_at(p) - z_at(attacker) > range_height_step


## Une attaque à distance de portée `range_min`-`range_max` atteint `target` depuis `attacker` (GDD §3) :
## la portée max se compare à la portée nécessaire (hauteur comprise), la portée min à la distance réelle.
func ranged_in_range(attacker: Vector2i, target: Vector2i, range_min: int, range_max: int, square := false) -> bool:
	var d := distance_square(attacker, target) if square else distance(attacker, target)
	return d >= range_min and ranged_range_needed(attacker, target, square) <= range_max


# --- Direction, ligne de tir, portée (GDD §3) ---

## Direction d'un effet de `from` vers `to` (zone qui tourne, poussée, recul) : le plus grand écart décide ;
## diagonale parfaite : toujours l'horizontale. (0, 0) si c'est la même case.
static func direction(from: Vector2i, to: Vector2i) -> Vector2i:
	var dx := to.x - from.x
	var dy := to.y - from.y
	if dx == 0 and dy == 0:
		return Vector2i.ZERO
	if absi(dx) >= absi(dy):
		return Vector2i(signi(dx), 0)
	return Vector2i(0, signi(dy))


## Les cases traversées par le tir de `a` vers `b` (tracé de centre à centre), sans `a` ni `b`.
## Chaque étape est une liste : 1 case, ou 2 cases quand le tracé passe exactement par un coin.
static func line_steps(a: Vector2i, b: Vector2i) -> Array:
	var steps: Array = []
	var dx := absi(b.x - a.x)
	var dy := absi(b.y - a.y)
	var sx := signi(b.x - a.x)
	var sy := signi(b.y - a.y)
	var p := a
	var ix := 0
	var iy := 0
	while ix < dx or iy < dy:
		var cmp := (1 + 2 * ix) * dy - (1 + 2 * iy) * dx
		if cmp == 0:
			# Coin exact : les deux cases qui l'entourent, puis on passe en diagonale.
			steps.append([Vector2i(p.x + sx, p.y), Vector2i(p.x, p.y + sy)])
			p += Vector2i(sx, sy)
			ix += 1
			iy += 1
			steps.append([p])
		elif cmp < 0:
			p.x += sx
			ix += 1
			steps.append([p])
		else:
			p.y += sy
			iy += 1
			steps.append([p])
	if not steps.is_empty() and steps[-1].size() == 1 and steps[-1][0] == b:
		steps.pop_back()
	return steps


## La case `p` arrête un tir de `attacker` vers `target` : obstacle, personnage (allié compris),
## sauf s'il est 4 niveaux ou plus sous la cible ; ou case adjacente 4 niveaux plus haut que l'attaquant.
## Les trous et les cases hors plateau ne bloquent pas.
func blocks_shot(attacker: Vector2i, p: Vector2i, target: Vector2i) -> bool:
	var c := cell(p)
	if c == null:
		return false
	if height_blocks_sight(attacker, p):
		return true
	if not (c.blocks_line_of_sight() or is_occupied(p)):
		return false
	return z_at(target) - z_at(p) <= range_height_step


## Ligne de tir de `a` vers la case `b` (GDD §3). Un coin exact n'est bloqué que si ses deux cases bloquent.
func has_line_of_sight(a: Vector2i, b: Vector2i) -> bool:
	for step in line_steps(a, b):
		var blocked := true
		for p: Vector2i in step:
			if not blocks_shot(a, p, b):
				blocked = false
		if blocked:
			return false
	return true


# --- Zones d'effet (GDD §3) ---

## Case du plateau pour un décalage de zone (`latéral`, `profondeur`) autour de `target`, quand l'effet
## va dans la direction `dir` (le dessin est fait pour une attaque vers le haut, A en bas).
## Profondeur positive = en s'éloignant de l'attaquant ; latéral positif = à droite de l'attaquant.
static func zone_offset_cell(target: Vector2i, dir: Vector2i, offset: Vector2i) -> Vector2i:
	var right := Vector2i(-dir.y, dir.x)
	return target + right * offset.x + dir * offset.y


## Les cases touchées par une zone (GDD §3), dans l'ordre : la case ciblée puis les décalages.
## - `include_target` : la case ciblée fait partie de la zone (faux pour les zones « soi »,
##   dont les décalages disent eux-mêmes si la case du lanceur est touchée : 0,0).
## - `melee` : attaque au corps à corps, chaque case doit respecter l'écart de hauteur max.
## - `exclude_caster` : la case de l'attaquant n'est jamais touchée (« lanceur exclu »).
## Les cases hors plateau sont ignorées. Une case adjacente à l'attaquant et 4 niveaux plus haut
## n'est pas touchée. Les cases vides ou les trous restent dans la liste (rien à y toucher).
func zone_cells(attacker: Vector2i, target: Vector2i, offsets: Array[Vector2i], include_target := true,
		melee := false, exclude_caster := false) -> Array[Vector2i]:
	var dir := direction(attacker, target)
	if dir == Vector2i.ZERO:
		dir = Vector2i(0, -1)  # zone autour de soi : le dessin tel quel
	var candidates: Array[Vector2i] = []
	if include_target:
		candidates.append(target)
	for off in offsets:
		candidates.append(zone_offset_cell(target, dir, off))
	var result: Array[Vector2i] = []
	for p in candidates:
		if result.has(p) or not has_cell(p):
			continue
		if exclude_caster and p == attacker:
			continue
		if height_blocks_sight(attacker, p):
			continue
		if melee and p != attacker and not melee_height_ok(attacker, p):
			continue
		result.append(p)
	return result


## Les entités touchées par une zone : l'occupant de chaque case de `cells` (une fois chacun).
func entities_in(cells: Array[Vector2i]) -> Array[Combatant]:
	var result: Array[Combatant] = []
	for p in cells:
		var c := occupant_at(p)
		if c != null and not result.has(c):
			result.append(c)
	return result


## Les obstacles destructibles dans les cases d'une zone.
func obstacles_in(cells: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for p in cells:
		var c := cell(p)
		if c != null and c.is_destructible():
			result.append(p)
	return result


## Bonus de portée max donné par la case où se tient l'attaquant (Endroit Perché : attaques à distance).
func tile_range_bonus(attacker: Vector2i, ranged: bool) -> int:
	var c := cell(attacker)
	if c == null or c.tile_effect == "" or not tile_defs.has(c.tile_effect):
		return 0
	var bonus := 0
	for part in String(tile_defs[c.tile_effect].get("effets", "")).split(";", false):
		var bits := part.split(":")
		if bits.size() == 2 and bits[0] == "portee_max_attaques_distance" and ranged:
			bonus += int(bits[1])
	return bonus


## Peut-on viser la case `target` depuis `attacker` ? Renvoie "" si oui, sinon la raison (GDD §3).
## `ranged` : attaque à distance (sinon corps à corps). `extra_max` : autres bonus de portée max (tatouages…).
func targeting_problem(attacker: Vector2i, target: Vector2i, range_min: int, range_max: int, ranged: bool,
		straight_line := false, square := false, ignore_sight := false, extra_max := 0) -> String:
	if not has_cell(target):
		return "hors du plateau"
	if straight_line and attacker.x != target.x and attacker.y != target.y:
		return "pas en ligne droite"
	var d := distance_square(attacker, target) if square else distance(attacker, target)
	if d < range_min:
		return "trop près"
	var max_range := range_max + extra_max + tile_range_bonus(attacker, ranged)
	if ranged:
		if ranged_range_needed(attacker, target, square) > max_range:
			return "trop loin"
	else:
		if d > max_range:
			return "trop loin"
		if not melee_height_ok(attacker, target):
			return "trop grand écart de hauteur pour le corps à corps"
	if not ignore_sight and not has_line_of_sight(attacker, target):
		return "pas de ligne de tir"
	return ""
