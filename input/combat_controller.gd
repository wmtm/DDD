class_name CombatController
extends RefCounted
## Input Layer de l'écran de combat (Phase 3). Les héros sont joués par des humains, à tour de rôle sur
## le même écran ; le boss et les minions par le pilote de démo (BoardAutopilot) en attendant l'IA (Phase 4).
## Il ne change l'état du combat qu'à travers l'API publique du moteur. L'écran (render/) l'affiche.

## L'état à afficher a changé.
signal changed
## Une question pour le joueur : {title, message, options: Array[String]}. Réponse : answer_choice(index).
signal choice_needed(choice: Dictionary)

enum Phase { PLACEMENT, COMBAT, OVER }

var data: GameData
var engine: CombatEngine
var board: Board
var heroes: Array[Combatant] = []
var phase := Phase.PLACEMENT
## Carte choisie dans la main (-1 : aucune).
var selected_uid := -1
## Trajet en cours de tracé (cartes « trajet » : Récit, Tango, Percée…).
var path: Array[Vector2i] = []
## Dernier message pour le joueur (refus, astuce).
var message := ""
## Personnage dont on montre la fiche (null : celui qui joue).
var inspected: Combatant = null

var _party: Array[Combatant] = []
var _minions: Array[Combatant] = []
var _placing := 0
var _choice: Dictionary = {}
var _offer: Dictionary = {}
var _last_target: Combatant = null
var _reach_cache: Dictionary = {}
var _reach_key := ""


## Prépare un combat. `setup` : {room, boss, weapons: Array (une arme par héros), seed}.
## Le boss puis ses minions sont placés tout de suite ; les héros choisissent ensuite leur case H.
static func create(p_data: GameData, setup: Dictionary) -> CombatController:
	var c := CombatController.new()
	c.data = p_data
	var seed_value: int = setup.get("seed", 1)
	var errors: Array[String] = []
	c.board = p_data.load_room(setup.get("room", "le_premier_colisee"), errors)
	var weapons: Array = setup.get("weapons", ["lance", "arc_roncier"])
	for i in weapons.size():
		var w: String = weapons[i]
		c.heroes.append(p_data.make_hero("heros_%d" % (i + 1), "Héros %d" % (i + 1), w))
	var boss_id: String = setup.get("boss", "liche")
	c._party = p_data.make_boss_party(boss_id)
	var rng := SeededRng.new(seed_value)
	# Le boss choisit ses cases B (IA en Phase 4 : ici au hasard, avec la graine), puis ses minions.
	for body in c._party:
		var free := c.board.free_starts(c.board.boss_starts)
		if not free.is_empty():
			c.board.place(body, free[rng.roll(0, free.size() - 1)])
	var minions := p_data.make_starting_minions(boss_id)
	c.board.place_minions(minions, rng)
	for m in minions:
		if c.board.is_on_board(m):
			c._minions.append(m)
	c.engine = CombatEngine.new(p_data, seed_value)
	c.engine.board = c.board
	c.engine.event_emitted.connect(c._on_event)
	return c


# ---------------------------------------------------------------------------
# Ce que l'écran lit
# ---------------------------------------------------------------------------

func boss() -> Combatant:
	return _party[0]


## Tous les personnages du combat (pour l'affichage), dans l'ordre du tour une fois le combat lancé.
func everyone() -> Array[Combatant]:
	if not engine.turn_order.is_empty():
		var out: Array[Combatant] = engine.turn_order.duplicate()
		for c in board.occupants():
			if not out.has(c):
				out.append(c)
		return out
	var list: Array[Combatant] = heroes.duplicate()
	list.append_array(_party)
	list.append_array(_minions)
	return list


func actor() -> Combatant:
	return engine.current_actor() if phase == Phase.COMBAT else null


func is_human_turn() -> bool:
	var a := actor()
	return a != null and a.is_hero() and _choice.is_empty()


## Le personnage à placer (phase de placement).
func hero_to_place() -> Combatant:
	return heroes[_placing] if phase == Phase.PLACEMENT and _placing < heroes.size() else null


func selected_card() -> CardInstance:
	var a := actor()
	return engine.find_in_hand(a, selected_uid) if a != null and selected_uid >= 0 else null


## Cases à mettre en valeur : case -> "place", "move", "target", "path" ou "next".
func highlights() -> Dictionary:
	var out := {}
	if phase == Phase.PLACEMENT:
		for p in board.free_starts(board.hero_starts):
			out[p] = "place"
		return out
	if not is_human_turn():
		return out
	var a := actor()
	var card := selected_card()
	if card == null:
		for p in _reachable(a):
			out[p] = "move"
		return out
	var def := card.def
	if def.target == "trajet":
		for p in path:
			out[p] = "path"
		var from := path[-1] if not path.is_empty() else _source_pos(a, def)
		if path.size() < _path_length(def):
			for d in Board.DIRS_4:
				if board.has_cell(from + d) and not out.has(from + d):
					out[from + d] = "next"
		return out
	if _needs_direction(def):
		for d in Board.DIRS_4:
			if board.has_cell(board.position_of(a) + d):
				out[board.position_of(a) + d] = "target"
		return out
	for p in board.cells:
		if engine.can_play_at(a, card, p) == "":
			out[p] = "target"
	return out


## Aperçu sous la souris : case -> "zone" (cases touchées par la carte) ou "route" (chemin de marche).
func preview(cell: Vector2i) -> Dictionary:
	var out := {}
	if not is_human_turn():
		return out
	var a := actor()
	var card := selected_card()
	if card == null:
		if _reachable(a).has(cell):
			var plan := board.find_path(board.position_of(a), cell, a.pm, a.fly_over_holes)
			for p in plan.get("path", []):
				out[p] = "route"
		return out
	if card.def.target in ["trajet", "soi"] or _needs_direction(card.def):
		return out
	if engine.can_play_at(a, card, cell) == "":
		for p in engine.zone_cells_for(a, card.def, cell):
			out[p] = "zone"
	return out


# ---------------------------------------------------------------------------
# Actions du joueur
# ---------------------------------------------------------------------------

## Place le héros suivant sur une case H libre. Quand tous sont placés, le combat commence.
func place_hero(cell: Vector2i) -> void:
	var h := hero_to_place()
	if h == null:
		return
	if not board.free_starts(board.hero_starts).has(cell):
		message = "Choisis une case de départ de héros (en vert)."
		changed.emit()
		return
	board.place(h, cell)
	_placing += 1
	message = ""
	if _placing >= heroes.size():
		_start()
	changed.emit()


## Place les héros qui restent au hasard.
func auto_place(seed_value: int = 1) -> void:
	var rng := SeededRng.new(seed_value)
	while hero_to_place() != null:
		var free := board.free_starts(board.hero_starts)
		var cell := free[rng.roll(0, free.size() - 1)] if not free.is_empty() else board.nearest_free_cell(Vector2i.ZERO)
		board.place(heroes[_placing], cell)
		_placing += 1
	_start()
	changed.emit()


func select_card(uid: int) -> void:
	if not is_human_turn():
		return
	var a := actor()
	path.clear()
	message = ""
	if selected_uid == uid:
		selected_uid = -1
		changed.emit()
		return
	var card := engine.find_in_hand(a, uid)
	if card == null:
		return
	selected_uid = uid
	var def := card.def
	# Carte sur soi (Défense, Rage, réactions…) : jouée tout de suite.
	if def.target == "soi" and not _needs_direction(def):
		_play(card, board.position_of(a), {})
		return
	if def.target != "trajet" and not _needs_direction(def) and highlights().is_empty():
		var reason := engine.can_play_at(a, card, board.position_of(a))
		message = "%s : %s" % [def.display_name, reason if reason != "" else "aucune case possible"]
		selected_uid = -1
	changed.emit()


func cancel() -> void:
	selected_uid = -1
	path.clear()
	message = ""
	changed.emit()


func click_cell(cell: Vector2i) -> void:
	if phase == Phase.PLACEMENT:
		place_hero(cell)
		return
	var occupant := board.occupant_at(cell)
	if not is_human_turn():
		inspected = occupant
		changed.emit()
		return
	var a := actor()
	var card := selected_card()
	if card != null:
		var def := card.def
		if def.target == "trajet":
			_click_path(cell, def)
		elif _needs_direction(def):
			if Board.distance(board.position_of(a), cell) == 1:
				_play(card, cell, {"dir": cell - board.position_of(a)})
		else:
			_play(card, cell, {})
		return
	if _reachable(a).has(cell):
		if engine.is_stuck(a):
			_ask_free_from_stuck(a, cell)
		else:
			_after(engine.move(a, cell))
		return
	inspected = occupant
	changed.emit()


## Joue la carte trajet avec le chemin tracé.
func confirm_path() -> void:
	var card := selected_card()
	if card == null or card.def.target != "trajet":
		return
	_play(card, board.position_of(actor()), {"path": path.duplicate()})


func end_turn() -> void:
	if not is_human_turn():
		return
	selected_uid = -1
	path.clear()
	message = ""
	_offer = {}
	engine.end_turn(actor())
	_check_over()
	changed.emit()


## Le boss ou un minion joue (pilote de démo). L'écran l'appelle avec un petit délai.
func run_ai_turn() -> void:
	if phase != Phase.COMBAT or actor() == null or actor().is_hero():
		return
	BoardAutopilot.play_turn(engine)
	_check_over()
	changed.emit()


func answer_choice(index: int) -> void:
	var ch := _choice
	_choice = {}
	var a := actor()
	match ch.get("kind", ""):
		"confirm":
			if index == 0:
				_play(ch.card, ch.cell, ch.options, true)
				return
		"coince":
			var uids: Array = ch.uids
			if index < uids.size():
				var res := engine.free_from_stuck(a, uids[index])
				if res.ok:
					_after(engine.move(a, ch.cell))
					return
				message = res.reason
		"martache":
			engine.optional_push(a, index == 0)
		"slash_bonus":
			var uids: Array = ch.uids
			if index < uids.size() and _last_target != null and _last_target.alive:
				engine.bonus_slash(a, uids[index], _last_target)
	_check_over()
	_flush_offer()
	changed.emit()


# ---------------------------------------------------------------------------
# Interne
# ---------------------------------------------------------------------------

func _start() -> void:
	phase = Phase.COMBAT
	var extras: Array[Combatant] = _party.slice(1)
	engine.start_combat(heroes, _party[0], [], extras, _minions)
	_check_over()


func _play(card: CardInstance, cell: Vector2i, options: Dictionary, confirmed := false) -> void:
	var a := actor()
	_last_target = board.occupant_at(cell)
	_offer = {}
	var res := engine.play_card_at(a, card.uid, cell, confirmed, options)
	if res.has("choice"):
		var ch: Dictionary = res.choice
		_ask({"kind": "confirm", "card": card, "cell": cell, "options": options,
			"title": card.def.display_name, "message": ch.message, "labels": ch.options})
		return
	selected_uid = -1
	path.clear()
	if not res.ok:
		message = "%s : %s" % [card.def.display_name, res.reason]
	else:
		message = ""
	_check_over()
	_flush_offer()
	changed.emit()


func _after(res: Dictionary) -> void:
	message = "" if res.ok else res.reason
	_check_over()
	changed.emit()


func _click_path(cell: Vector2i, def: CardDef) -> void:
	if not path.is_empty() and path[-1] == cell:
		path.pop_back()
	else:
		var from := path[-1] if not path.is_empty() else _source_pos(actor(), def)
		if Board.distance(from, cell) == 1 and path.size() < _path_length(def):
			path.append(cell)
	changed.emit()


func _ask_free_from_stuck(a: Combatant, cell: Vector2i) -> void:
	var labels: Array[String] = []
	var uids: Array = []
	for card in a.hand:
		if card.def.is_attack():
			labels.append("Défausser %s" % card.def.display_name)
			uids.append(card.uid)
	if uids.is_empty():
		message = "Coincé : il faut une carte ATTAQUE en main pour bouger."
		changed.emit()
		return
	labels.append("Retour")
	_ask({"kind": "coince", "cell": cell, "uids": uids, "title": "Coincé",
		"message": "Défausse une carte ATTAQUE pour pouvoir bouger.", "labels": labels})


func _ask(choice: Dictionary) -> void:
	_choice = choice
	changed.emit()
	choice_needed.emit({"title": choice.title, "message": choice.message, "options": choice.labels})


# Questions que le moteur pose après une carte (Martache, Slash bonus des Dagues).
func _on_event(ev: Dictionary) -> void:
	if ev.type == "choice_offered" and phase == Phase.COMBAT:
		var a := actor()
		if a != null and a.is_hero() and ev.actor == a.id:
			_offer = ev


func _flush_offer() -> void:
	if _offer.is_empty() or not is_human_turn():
		return
	var ev := _offer
	_offer = {}
	var a := actor()
	match ev.kind:
		"poussee_martache":
			_ask({"kind": "martache", "title": "La Martache", "message": "Pousser la cible ?",
				"labels": ["Pousser", "Non"]})
		"slash_bonus":
			var labels: Array[String] = []
			var uids: Array = []
			for card in engine.bonus_slash_options(a):
				labels.append("Défausser %s" % card.def.display_name)
				uids.append(card.uid)
			if uids.is_empty() or _last_target == null or not _last_target.alive:
				return
			labels.append("Non")
			_ask({"kind": "slash_bonus", "uids": uids, "title": "Dagues de Rituel",
				"message": "Défausser une Réaction pour un Slash bonus ?", "labels": labels})


func _check_over() -> void:
	if phase == Phase.COMBAT and engine.state != CombatEngine.State.RUNNING:
		phase = Phase.OVER
		selected_uid = -1
		_choice = {}


func _reachable(a: Combatant) -> Dictionary:
	var pos := board.position_of(a)
	var key := "%s|%s|%d|%d|%d" % [a.id, pos, a.pm, engine.event_log.size(), engine.round_number]
	if key != _reach_key:
		_reach_key = key
		_reach_cache = board.reachable_cells(pos, a.pm, a.fly_over_holes) if board.is_on_board(a) else {}
	return _reach_cache


func _needs_direction(def: CardDef) -> bool:
	return def.target == "soi" and def.has_effect("deplacement_ligne_droite:")


func _source_pos(a: Combatant, def: CardDef) -> Vector2i:
	if def.uses_flying_sword() and a.linked != null and board.is_on_board(a.linked):
		return board.position_of(a.linked)
	return board.position_of(a)


func _path_length(def: CardDef) -> int:
	for e in def.effects:
		for prefix in ["deplacement_traversant_exact:", "deplacement_traversant:",
				"deplace_epee_volante_traversant_exact:", "deplace_epee_volante_exact:"]:
			if e.begins_with(prefix):
				return int(e.substr(prefix.length()))
	return 0
