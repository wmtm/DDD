extends SceneTree
## Combat de démonstration en texte : 2 héros contre le Liche.
## Lancer depuis le dossier du projet :
##   godot --headless -s tools/demo_combat.gd
## Graine au choix : godot --headless -s tools/demo_combat.gd -- 1234


func _init() -> void:
	var seed_value := 42
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].is_valid_int():
		seed_value = int(args[0])

	var data := GameData.load_from("res://data")
	var hero_a := data.make_hero("heros_1", "Héros 1 (Lance)", "lance")
	var hero_b := data.make_hero("heros_2", "Héros 2 (Arc)", "arc_roncier")
	# Un Trésor dans chaque deck pour voir les réactions et la Rage en action.
	hero_a.deck.append(data.new_card("parade"))
	hero_b.deck.append(data.new_card("rage"))
	var liche := data.make_boss("liche")

	var engine := CombatEngine.new(data, seed_value)
	var heroes: Array[Combatant] = [hero_a, hero_b]
	var view := TextLog.new_for(data, heroes, liche)
	engine.event_emitted.connect(func(ev):
		var line := view.describe(ev)
		if line != "":
			print(line))

	print("Graine : %d" % seed_value)
	engine.start_combat(heroes, liche)
	var turns := 0
	while engine.state == CombatEngine.State.RUNNING and turns < 200:
		DemoAutopilot.play_turn(engine)
		turns += 1
	quit()
