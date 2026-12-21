extends SceneTree
## Combat de démonstration sur une vraie salle (data/salles/) : 2 héros contre un boss et ses minions.
## Lancer depuis le dossier du projet :
##   godot --headless -s tools/demo_salle.gd
## Au choix : graine, salle, boss :
##   godot --headless -s tools/demo_salle.gd -- 1234 la_fissure liche
## Les choix sont faits par BoardAutopilot (très simple ; la vraie IA viendra en Phase 4).

const MAX_TURNS := 400


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if args.size() > 0 and args[0].is_valid_int() else 42
	var room_id: String = args[1] if args.size() > 1 else "le_premier_colisee"
	var boss_id: String = args[2] if args.size() > 2 else "liche"

	var data := GameData.load_from("res://data")
	var errors: Array[String] = []
	var board := data.load_room(room_id, errors)
	if not errors.is_empty() or board.cells.is_empty():
		print("Salle « %s » : %s" % [room_id, "; ".join(errors) if not errors.is_empty() else "vide"])
		quit(1)
		return

	var hero_a := data.make_hero("heros_1", "Héros 1 (Lance)", "lance")
	var hero_b := data.make_hero("heros_2", "Héros 2 (Arc)", "arc_roncier")
	var heroes: Array[Combatant] = [hero_a, hero_b]
	var party := data.make_boss_party(boss_id)
	var boss: Combatant = party[0]
	var extras: Array[Combatant] = party.slice(1)
	var minions := data.make_starting_minions(boss_id)

	# Placement (GDD §5) : le boss d'abord, puis ses minions, puis les héros. En attendant l'IA
	# (Phase 4) et l'interface, les cases B et H sont tirées au hasard (graine de la démo).
	var place_rng := SeededRng.new(seed_value)
	for body in party:
		_place_on(board, body, board.boss_starts, place_rng)
	if not board.place_minions(minions, place_rng):
		print("Attention : la salle n'a pas de place pour tous les minions (cases m).")
	var placed: Array[Combatant] = minions.filter(func(m: Combatant) -> bool: return board.is_on_board(m)) as Array[Combatant]
	for h in heroes:
		_place_on(board, h, board.hero_starts, place_rng)

	var engine := CombatEngine.new(data, seed_value)
	engine.board = board
	var view := TextLog.new_for(data, heroes, boss)
	for c in extras + placed:
		view.add(c)
	engine.event_emitted.connect(func(ev):
		var line := view.describe(ev)
		if line != "":
			print(line))

	print("Graine : %d — salle : %s — boss : %s" % [seed_value, room_id, boss.display_name])
	_print_map(board, heroes, party, placed)
	engine.start_combat(heroes, boss, [], extras, placed)
	var turns := 0
	while engine.state == CombatEngine.State.RUNNING and turns < MAX_TURNS:
		BoardAutopilot.play_turn(engine)
		turns += 1
	if engine.state == CombatEngine.State.RUNNING:
		print("\n=== Combat arrêté après %d tours (pas de vainqueur)" % turns)
	_print_map(board, heroes, party, engine.minions)
	quit()


static func _place_on(board: Board, c: Combatant, starts: Array[Vector2i], rng: SeededRng) -> void:
	var free := board.free_starts(starts)
	if free.is_empty():
		board.place(c, board.nearest_free_cell(starts[0] if not starts.is_empty() else Vector2i.ZERO))
	else:
		board.place(c, free[rng.roll(0, free.size() - 1)])


## Carte en texte : 1-5 héros, B boss, m minion ; sinon le symbole du terrain.
static func _print_map(board: Board, heroes: Array[Combatant], party: Array[Combatant], minions: Array[Combatant]) -> void:
	var marks := {}
	for i in heroes.size():
		if heroes[i].alive and board.is_on_board(heroes[i]):
			marks[board.position_of(heroes[i])] = str(i + 1)
	for c in party:
		if c.alive and board.is_on_board(c):
			marks[board.position_of(c)] = "B"
	for m in minions:
		if m.alive and board.is_on_board(m):
			marks[board.position_of(m)] = "m"
	print("")
	for y in board.height:
		var line := ""
		for x in board.width:
			var p := Vector2i(x, y)
			if marks.has(p):
				line += marks[p]
				continue
			var c := board.cell(p)
			if c == null:
				line += " "
			elif c.kind == BoardCell.WALL:
				line += "#"
			elif c.kind == BoardCell.OBSTACLE:
				line += "o"
			elif c.kind == BoardCell.HOLE:
				line += "_"
			elif c.tile_effect != "":
				line += "+"
			else:
				line += "."
		print("  " + line)
	print("  (1, 2 : héros ; B : boss ; m : minion ; + : case spéciale)")
