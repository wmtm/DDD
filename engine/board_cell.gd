class_name BoardCell
extends RefCounted
## Une case du plateau (GDD §3, « Données de map »). Donnée pure : l'affichage est généré à partir d'elle.

const FLOOR := "sol"
const WALL := "mur"
const OBSTACLE := "obstacle"
const HOLE := "trou"

var pos: Vector2i
var z := 0                     # hauteur (niveau 0 à 20, GDD §3)
var kind := FLOOR              # sol, mur, obstacle, trou
var obstacle_hp := 0           # PV d'un obstacle destructible
## Directions de déplacement autorisées pour ENTRER dans la case. Vide = toutes (GDD §3, sens unique).
var entries: Array[Vector2i] = []
## Effet de case (id de data/cases.csv), "" si aucun.
var tile_effect := ""
## Case désactivée pour le reste du combat (Fouiller après usage).
var tile_disabled := false


func _init(p: Vector2i = Vector2i.ZERO, k: String = FLOOR) -> void:
	pos = p
	kind = k


func is_obstacle() -> bool:
	return kind == WALL or kind == OBSTACLE


func is_destructible() -> bool:
	return kind == OBSTACLE


func is_hole() -> bool:
	return kind == HOLE


## On peut s'y tenir : ni obstacle, ni trou.
func is_walkable() -> bool:
	return kind == FLOOR


## Bloque la ligne de tir (les trous ne bloquent pas, GDD §3).
func blocks_line_of_sight() -> bool:
	return is_obstacle()


## Entrer dans la case en se déplaçant dans la direction `dir` est permis par les sens uniques.
func allows_entry(dir: Vector2i) -> bool:
	return entries.is_empty() or entries.has(dir)
