class_name BoardAutopilot
extends RefCounted
## Input Layer de démonstration sur un plateau : des choix très simples pour faire tourner un combat
## sur une vraie salle. Ce n'est PAS l'IA du jeu (Phase 4). Il passe uniquement par l'API publique du moteur.

## Ordre de préférence des cartes.
const PRIORITY := ["reaction", "rage", "venin", "soin", "invocation", "attaque", "defense"]
## Cases où l'on évite de finir sa marche.
const AVOID_TILES := ["rune_tenebres", "piege", "piege_empoisonne", "rune_feu"]


## Joue le tour du personnage actif, puis finit son tour.
static func play_turn(engine: CombatEngine) -> void:
	var actor := engine.current_actor()
	if actor == null:
		return
	if engine.board != null and engine.board.is_on_board(actor) and not actor.invulnerable:
		if actor.is_minion:
			_minion_turn(engine, actor)
		else:
			_card_turn(engine, actor)
	if engine.state == CombatEngine.State.RUNNING and engine.current_actor() == actor:
		engine.end_turn(actor)


# --- Héros et boss : des cartes, une marche vers l'ennemi si rien n'est jouable ---

static func _card_turn(engine: CombatEngine, actor: Combatant) -> void:
	var moved := false
	var guard := 0
	while engine.state == CombatEngine.State.RUNNING and engine.current_actor() == actor and guard < 30:
		guard += 1
		# La Défense attend la fin de la marche.
		var choice := _pick(engine, actor, moved or actor.pm <= 0 or engine.is_stuck(actor))
		if not choice.is_empty():
			# Démo : on répond toujours « oui » aux confirmations.
			var res := engine.play_card_at(actor, choice.card.uid, choice.cell, true)
			if not res.ok:
				break
			continue
		if moved or actor.pm <= 0 or engine.is_stuck(actor):
			break
		moved = true
		_approach(engine, actor)


static func _pick(engine: CombatEngine, actor: Combatant, allow_defense: bool) -> Dictionary:
	for kind in PRIORITY:
		if kind == "defense" and not allow_defense:
			continue
		for card in actor.hand:
			if _kind(card.def, actor) != kind:
				continue
			for cell in _candidate_cells(engine, actor, card.def):
				if engine.can_play_at(actor, card, cell) == "":
					return {"card": card, "cell": cell}
	return {}


static func _kind(def: CardDef, actor: Combatant) -> String:
	if def.is_reaction():
		return "reaction" if actor.armed_reaction == null else ""
	if def.has_effect("invoque_minion:"):
		return "invocation"
	if def.is_attack():
		return "attaque"
	if def.has_effect("etat:rage"):
		return "rage"
	if def.has_effect("ce_tour:etat_par_coup_attaques"):
		return "venin"
	if def.has_effect("soin:") and actor.hp <= actor.hp_max - 4:
		return "soin"
	if def.has_effect("gain_block"):
		return "defense"
	return ""


## Cases à essayer pour une carte : soi, une case libre voisine, ou les ennemis (les plus faibles d'abord).
static func _candidate_cells(engine: CombatEngine, actor: Combatant, def: CardDef) -> Array[Vector2i]:
	var b := engine.board
	var pos := b.position_of(actor)
	var out: Array[Vector2i] = []
	match def.target:
		"soi":
			if not def.has_effect("deplacement_ligne_droite:"):
				out.append(pos)
		"trajet":
			pass
		"case_libre":
			if def.has_effect("invoque_minion:"):
				for d in Board.DIRS_4:
					if b.is_free(pos + d):
						out.append(pos + d)
		_:
			for e in _enemies(engine, actor):
				out.append(b.position_of(e))
	return out


# --- Minions : frapper si possible, sinon s'approcher puis frapper ---

static func _minion_turn(engine: CombatEngine, m: Combatant) -> void:
	if _minion_try_attack(engine, m):
		return
	if m.pm > 0 and not engine.is_stuck(m) and _approach(engine, m):
		if engine.current_actor() == m:
			_minion_try_attack(engine, m)


static func _minion_try_attack(engine: CombatEngine, m: Combatant) -> bool:
	if m.attack_type == "aucun":
		return engine.minion_attack(m, engine.board.position_of(m)).ok
	for e in _enemies(engine, m):
		var cell := engine.board.position_of(e)
		if engine.minion_attack_problem(m, cell) == "":
			return engine.minion_attack(m, cell).ok
	return false


# --- Outils ---

## Ennemis vivants sur le plateau, les moins de PV d'abord (l'épée volante n'en est pas une cible utile).
## Les héros visent d'abord le boss : sa mort gagne le combat.
static func _enemies(engine: CombatEngine, actor: Combatant) -> Array[Combatant]:
	var b := engine.board
	var out: Array[Combatant] = []
	for c in engine.turn_order:
		if c.alive and c.team != actor.team and b.is_on_board(c) and not c.invulnerable:
			out.append(c)
	var from := b.position_of(actor)
	var bodies := engine.boss_bodies
	out.sort_custom(func(x: Combatant, y: Combatant) -> bool:
		if actor.is_hero() and (x in bodies) != (y in bodies):
			return x in bodies
		if x.hp != y.hp:
			return x.hp < y.hp
		return Board.distance(from, b.position_of(x)) < Board.distance(from, b.position_of(y)))
	return out


## Marche vers l'ennemi le plus proche, en évitant les cases dangereuses. Renvoie true s'il a bougé.
static func _approach(engine: CombatEngine, actor: Combatant) -> bool:
	var b := engine.board
	var enemies := _enemies(engine, actor)
	if enemies.is_empty():
		return false
	# Les héros marchent vers le boss.
	if actor.is_hero() and enemies[0] in engine.boss_bodies:
		enemies = enemies.filter(func(e: Combatant) -> bool: return e in engine.boss_bodies) as Array[Combatant]
	var pos := b.position_of(actor)
	var reach := b.reachable_cells(pos, actor.pm, actor.fly_over_holes)
	var walk := _walk_distances(b, enemies, actor.fly_over_holes)
	var dist := func(p: Vector2i) -> int:
		# Distance à pied (sans compter les personnages) ; sinon à vol d'oiseau, en plus loin.
		return walk[p] if walk.has(p) else 1000 + _distance_to(b, p, enemies)
	var best := pos
	var best_score: int = dist.call(pos) * 100
	var keys := reach.keys()
	keys.sort()
	for p: Vector2i in keys:
		var cell := b.cell(p)
		if cell.tile_effect in AVOID_TILES:
			continue
		var score: int = dist.call(p) * 100 + reach[p] * 10 + Board.distance(pos, p)
		if score < best_score:
			best_score = score
			best = p
	if best == pos:
		return false
	return engine.move(actor, best).ok


static func _distance_to(b: Board, p: Vector2i, enemies: Array[Combatant]) -> int:
	var best := 1 << 20
	for e in enemies:
		best = mini(best, Board.distance(p, b.position_of(e)))
	return best


## Nombre de pas pour aller de chaque case jusqu'à côté d'un ennemi (parcours en largeur depuis les ennemis),
## en respectant hauteurs et sens uniques, sans compter les personnages qui gênent.
static func _walk_distances(b: Board, enemies: Array[Combatant], fly: bool) -> Dictionary:
	var dist := {}
	var queue: Array[Vector2i] = []
	for e in enemies:
		var p := b.position_of(e)
		dist[p] = 0
		queue.append(p)
	var i := 0
	while i < queue.size():
		var q := queue[i]
		i += 1
		for d in Board.DIRS_4:
			var p := q + d  # on cherche les cases p d'où l'on peut faire un pas vers q
			if dist.has(p):
				continue
			var cell := b.cell(p)
			if cell == null or not (cell.is_walkable() or (fly and cell.is_hole())):
				continue
			var to := b.cell(q)
			if b.is_height_wall(p, q) or not to.allows_entry(q - p):
				continue
			dist[p] = dist[q] + 1
			queue.append(p)
	return dist
