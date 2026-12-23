class_name CombatScreen
extends Control
## Écran de combat (Phase 3, placeholders) : choix de la partie, placement des héros, plateau, fiche du
## personnage, main de cartes, journal, fenêtres de choix. Render Layer : il affiche l'état et transmet
## les clics au CombatController (Input Layer), qui seul appelle le moteur.

const BG := Color("14111b")
const PANEL := Color("1f1a2b")
const PANEL2 := Color("2a2339")
const LINE := Color("3a3150")
const INK := Color("ece8f3")
const MUTE := Color("a59fb3")
const TORCH := Color("ff6b3d")
const TYPE_COLORS := {"ATTAQUE": Color("e5484d"), "COMPETENCE": Color("ca8a04"), "REACTION": Color("a855f7")}
const TYPE_NAMES := {"ATTAQUE": "Attaque", "COMPETENCE": "Compétence", "REACTION": "Réaction"}
const STATUS_NAMES := {"poison": "Poison", "brulure": "Brûlure", "rage": "Rage", "desarme": "Désarmé", "coince": "Coincé"}
## Délai entre deux tours joués par le pilote (boss, minions), en secondes.
const AI_DELAY := 0.6

var data: GameData
var controller: CombatController
var text_log: TextLog

var _board_area: Control
var _board_view: BoardView
var _order_box: HBoxContainer
var _round_label: Label
var _info: VBoxContainer
var _log: RichTextLabel
var _hand_box: HBoxContainer
var _pile_label: Label
var _hint: Label
var _end_button: Button
var _cancel_button: Button
var _path_button: Button
var _place_button: Button
var _setup_panel: Control
var _choice_panel: Control
var _over_panel: Control
var _ai_wait := 0.0
var _dragging := false
var _drag_from := Vector2.ZERO
var _setup_fields := {}


func _ready() -> void:
	data = GameData.load_from("res://data")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	_build_layout()
	_show_setup()


# ---------------------------------------------------------------------------
# Mise en page
# ---------------------------------------------------------------------------

func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# Barre du haut : titre, manche, ordre du tour.
	var top := _panel_box(PANEL, HBoxContainer.new())
	root.add_child(top.panel)
	var title := Label.new()
	title.text = "Combat"
	title.add_theme_font_size_override("font_size", 22)
	top.box.add_child(title)
	_round_label = Label.new()
	_round_label.add_theme_color_override("font_color", TORCH)
	top.box.add_child(_round_label)
	_order_box = HBoxContainer.new()
	_order_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order_box.alignment = BoxContainer.ALIGNMENT_END
	top.box.add_child(_order_box)

	# Milieu : fiche, plateau, journal.
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 0)
	root.add_child(middle)
	var left := _panel_box(PANEL, VBoxContainer.new())
	left.panel.custom_minimum_size = Vector2(270, 0)
	middle.add_child(left.panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.box.add_child(scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_info)

	_board_area = Control.new()
	_board_area.clip_contents = true
	_board_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_area.gui_input.connect(_on_board_input)
	_board_area.resized.connect(_fit_board)
	middle.add_child(_board_area)
	_board_view = BoardView.new()
	_board_area.add_child(_board_view)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", Color("d9d1e8"))
	_hint.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 8))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = 12
	_hint.offset_right = -12
	_hint.offset_top = -44
	_hint.offset_bottom = -10
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_area.add_child(_hint)

	var right := _panel_box(PANEL, VBoxContainer.new())
	right.panel.custom_minimum_size = Vector2(320, 0)
	middle.add_child(right.panel)
	var log_title := Label.new()
	log_title.text = "Journal"
	log_title.add_theme_color_override("font_color", MUTE)
	right.box.add_child(log_title)
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 13)
	right.box.add_child(_log)

	# Bas : pioche, main, défausse, boutons.
	var bottom := _panel_box(PANEL, HBoxContainer.new())
	bottom.panel.custom_minimum_size = Vector2(0, 220)
	root.add_child(bottom.panel)
	_pile_label = Label.new()
	_pile_label.custom_minimum_size = Vector2(110, 0)
	_pile_label.add_theme_color_override("font_color", MUTE)
	bottom.box.add_child(_pile_label)
	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bottom.box.add_child(hand_scroll)
	_hand_box = HBoxContainer.new()
	_hand_box.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(_hand_box)
	var buttons := VBoxContainer.new()
	buttons.custom_minimum_size = Vector2(170, 0)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.box.add_child(buttons)
	_path_button = _button("Valider le trajet", func(): controller.confirm_path())
	buttons.add_child(_path_button)
	_cancel_button = _button("Annuler (clic droit)", func(): controller.cancel())
	buttons.add_child(_cancel_button)
	_place_button = _button("Placement au hasard", func(): controller.auto_place(_setup_fields.seed.value))
	buttons.add_child(_place_button)
	_end_button = _button("Fin du tour", func(): controller.end_turn())
	_end_button.custom_minimum_size = Vector2(0, 56)
	_end_button.add_theme_stylebox_override("normal", _style(TORCH.darkened(0.2), TORCH, 8))
	buttons.add_child(_end_button)

	_choice_panel = _overlay()
	_over_panel = _overlay()
	_setup_panel = _overlay()


# ---------------------------------------------------------------------------
# Nouvelle partie
# ---------------------------------------------------------------------------

func _show_setup() -> void:
	for c in _setup_panel.get_children():
		c.queue_free()
	var card := _panel_box(PANEL, VBoxContainer.new(), 20)
	card.panel.custom_minimum_size = Vector2(460, 0)
	_center(_setup_panel, card.panel)
	var title := Label.new()
	title.text = "Nouvelle partie"
	title.add_theme_font_size_override("font_size", 26)
	card.box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	card.box.add_child(grid)

	var rooms := OptionButton.new()
	var room_ids: Array[String] = []
	for f in DirAccess.get_files_at("res://data/salles"):
		if f.ends_with(".txt"):
			room_ids.append(f.get_basename())
	room_ids.sort()
	for id in room_ids:
		rooms.add_item(id.capitalize())
		rooms.set_item_metadata(rooms.item_count - 1, id)
	rooms.select(maxi(0, room_ids.find("le_premier_colisee")))
	_row(grid, "Salle", rooms)

	var bosses := OptionButton.new()
	var boss_ids: Array = data.bosses.keys()
	boss_ids.sort()
	for id in boss_ids:
		bosses.add_item(data.bosses[id]["nom"])
		bosses.set_item_metadata(bosses.item_count - 1, id)
	bosses.select(maxi(0, boss_ids.find("liche")))
	_row(grid, "Boss", bosses)

	var count := SpinBox.new()
	count.min_value = 1
	count.max_value = 5
	count.value = 2
	_row(grid, "Héros", count)
	var seed_box := SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = 999999
	seed_box.value = randi_range(1, 99999)
	_row(grid, "Graine", seed_box)

	var weapons_box := GridContainer.new()
	weapons_box.columns = 2
	weapons_box.add_theme_constant_override("h_separation", 12)
	card.box.add_child(weapons_box)
	_setup_fields = {"room": rooms, "boss": bosses, "count": count, "seed": seed_box, "weapons": weapons_box}
	count.value_changed.connect(func(_v): _refresh_weapon_rows())
	_refresh_weapon_rows()

	var start := _button("Commencer", _start_game)
	start.custom_minimum_size = Vector2(0, 48)
	card.box.add_child(start)
	_setup_panel.visible = true
	_over_panel.visible = false
	_choice_panel.visible = false


func _refresh_weapon_rows() -> void:
	var box: GridContainer = _setup_fields.weapons
	var previous: Array = []
	for c in box.get_children():
		if c is OptionButton:
			previous.append(c.get_item_metadata(c.selected))
		c.queue_free()
	var weapon_ids: Array = []
	for id in data.weapons:
		if not data.weapons[id].reserved_for_boss and not str(id).begins_with("arme_"):
			weapon_ids.append(id)
	weapon_ids.sort()
	var defaults := ["lance", "arc_roncier", "baton_style", "dagues_rituel", "martache"]
	for i in int(_setup_fields.count.value):
		var opt := OptionButton.new()
		for id in weapon_ids:
			opt.add_item(data.weapons[id].display_name)
			opt.set_item_metadata(opt.item_count - 1, id)
		var want: String = previous[i] if i < previous.size() else defaults[i % defaults.size()]
		opt.select(maxi(0, weapon_ids.find(want)))
		var l := Label.new()
		l.text = "Arme du héros %d" % (i + 1)
		box.add_child(l)
		box.add_child(opt)


func _start_game() -> void:
	var weapons: Array = []
	for c in _setup_fields.weapons.get_children():
		if c is OptionButton and not c.is_queued_for_deletion():
			weapons.append(c.get_item_metadata(c.selected))
	var room: OptionButton = _setup_fields.room
	var boss_opt: OptionButton = _setup_fields.boss
	start({"room": room.get_item_metadata(room.selected), "boss": boss_opt.get_item_metadata(boss_opt.selected),
		"weapons": weapons, "seed": int(_setup_fields.seed.value)})


## Lance une partie (aussi utilisé par les tests et les captures d'écran).
func start(setup: Dictionary) -> void:
	controller = CombatController.create(data, setup)
	controller.changed.connect(_refresh)
	controller.choice_needed.connect(_show_choice)
	text_log = TextLog.new_for(data, controller.heroes, controller.boss())
	for c in controller.everyone():
		text_log.add(c)
	controller.engine.event_emitted.connect(_on_event)
	_log.clear()
	_log.append_text("[color=#a59fb3]Graine %d — %s[/color]\n" % [setup.seed, setup.room])
	_board_view.setup(controller)
	_setup_panel.visible = false
	_over_panel.visible = false
	_fit_board()
	_refresh()


# ---------------------------------------------------------------------------
# Boucle : tours du pilote (boss, minions)
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if controller == null or controller.phase != CombatController.Phase.COMBAT or _choice_panel.visible:
		return
	var a := controller.actor()
	if a == null or a.is_hero() or _board_view.busy():
		_ai_wait = 0.0
		return
	_ai_wait += delta
	if _ai_wait >= AI_DELAY:
		_ai_wait = 0.0
		controller.run_ai_turn()


# ---------------------------------------------------------------------------
# Affichage
# ---------------------------------------------------------------------------

func _refresh() -> void:
	if controller == null:
		return
	_board_view.highlights = controller.highlights()
	_board_view.preview = controller.preview(_board_view.hover)
	_board_view.queue_redraw()
	_refresh_order()
	_refresh_info()
	_refresh_hand()
	_refresh_hint()
	if controller.phase == CombatController.Phase.OVER and not _over_panel.visible:
		_show_over()


func _refresh_order() -> void:
	for c in _order_box.get_children():
		c.queue_free()
	var round_number := controller.engine.round_number
	_round_label.text = "Manche %d" % round_number if round_number > 0 else "Placement"
	var current := controller.actor()
	for c in controller.everyone():
		var chip := Label.new()
		chip.text = " %s " % c.display_name
		var on := c == current
		chip.add_theme_stylebox_override("normal", _style(Color("3a2230") if on else PANEL2, TORCH if on else LINE, 12))
		chip.add_theme_font_size_override("font_size", 13)
		if not c.alive:
			chip.add_theme_color_override("font_color", Color(MUTE, 0.5))
		_order_box.add_child(chip)


func _refresh_info() -> void:
	for c in _info.get_children():
		c.queue_free()
	var who := controller.inspected if controller.inspected != null else controller.actor()
	if who == null:
		who = controller.hero_to_place()
	if who == null:
		return
	var name_label := Label.new()
	name_label.text = who.display_name
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(name_label)
	if controller.inspected != null and controller.inspected != controller.actor():
		var back := _button("← Revenir à celui qui joue", func():
			controller.inspected = null
			_refresh())
		_info.add_child(back)
	var kind := "Héros" if who.is_hero() else ("Minion" if who.is_minion else ("Épée volante" if who.invulnerable else "Boss"))
	_info.add_child(_text(kind, MUTE, 13))
	if not who.invulnerable:
		_info.add_child(_text("PV %d / %d" % [who.hp, who.hp_max]))
		var bar := ProgressBar.new()
		bar.max_value = maxi(1, who.hp_max)
		bar.value = who.hp
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 12)
		bar.add_theme_stylebox_override("fill", _style(Color("e5484d"), Color(0, 0, 0, 0), 4))
		bar.add_theme_stylebox_override("background", _style(PANEL2, Color(0, 0, 0, 0), 4))
		_info.add_child(bar)
	_info.add_child(_text("Block %d" % who.block, Color("8cc4ff")))
	_info.add_child(_text("PA %d    PM %d" % [who.pa, who.pm], Color("f5b342"), 22))
	var states: Array[String] = []
	for s in who.statuses:
		if who.statuses[s] > 0:
			states.append("%s %d" % [STATUS_NAMES.get(s, s), who.statuses[s]])
	if who.disarmed_pending or who.disarmed_active:
		states.append("Désarmé")
	if not states.is_empty():
		_info.add_child(_text("États : " + ", ".join(states), TORCH))
	if who.is_minion:
		var rng_text := "%d" % who.attack_range_max if who.attack_range_min == who.attack_range_max else "%d-%d" % [who.attack_range_min, who.attack_range_max]
		_info.add_child(_text("Attaque : %d %s, portée %s" % [who.attack_damage, who.attack_element, rng_text], INK, 14))
	elif who.weapon != null:
		var w := who.weapon
		var dmg: Array[String] = []
		for comp in w.components():
			dmg.append("%d-%d %s" % [comp.min, comp.max, comp.element] if comp.min != comp.max else "%d %s" % [comp.min, comp.element])
		_info.add_child(_text("Arme : %s" % w.display_name, INK, 14))
		_info.add_child(_text("%s, portée %d-%d" % [" + ".join(dmg), w.range_min, w.range_max], MUTE, 13))
		if w.description != "":
			_info.add_child(_text(w.description, MUTE, 12))
	if who.armed_reaction != null:
		_info.add_child(_text("Réaction armée : %s" % who.armed_reaction.def.display_name, Color("c084fc")))
	if not who.is_hero() and not who.is_minion and not who.invulnerable:
		_info.add_child(_text("Main : %d cartes" % who.hand.size(), MUTE, 13))


func _refresh_hand() -> void:
	for c in _hand_box.get_children():
		c.queue_free()
	var a := controller.actor()
	var human := controller.is_human_turn()
	var selected := controller.selected_card()
	var placing := controller.phase == CombatController.Phase.PLACEMENT
	_place_button.visible = placing
	_end_button.disabled = not human
	_cancel_button.disabled = not human or (selected == null and controller.path.is_empty())
	_path_button.visible = selected != null and selected.def.target == "trajet"
	if a == null or not a.is_hero():
		_pile_label.text = ""
		return
	_pile_label.text = "Pioche %d\nDéfausse %d\nÉpuisées %d" % [a.draw_pile.size(), a.discard_pile.size(), a.exhausted_pile.size()]
	for card in a.hand:
		_hand_box.add_child(_card_button(card, card == selected, human))


func _card_button(card: CardInstance, selected: bool, enabled: bool) -> Button:
	var def := card.def
	var b := Button.new()
	b.custom_minimum_size = Vector2(156, 188)
	b.clip_contents = true
	var col: Color = TYPE_COLORS.get(def.type, LINE)
	var bg := Color("3a2a3a") if selected else Color("efe7da")
	b.add_theme_stylebox_override("normal", _style(bg, col, 10, 3))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.08), col.lightened(0.3), 10, 4))
	b.add_theme_stylebox_override("pressed", _style(bg, TORCH, 10, 3))
	b.add_theme_stylebox_override("disabled", _style(bg.darkened(0.25), col.darkened(0.4), 10, 3))
	b.disabled = not enabled
	b.tooltip_text = def.description
	var ink := INK if selected else Color("1b1512")
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10
	box.offset_right = -10
	box.offset_top = 8
	box.offset_bottom = -8
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var name_label := _text(def.display_name, ink, 15)
	box.add_child(name_label)
	var cost := "%d PA" % def.cost_pa
	if def.cost_pm > 0:
		cost += " + %d PM" % def.cost_pm
	box.add_child(_text("%s · %s" % [TYPE_NAMES.get(def.type, def.type), cost], col.darkened(0.15) if not selected else col.lightened(0.3), 12))
	var desc := _text(def.description, ink, 12)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc.max_lines_visible = 8
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(desc)
	for c in box.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var uid := card.uid
	b.pressed.connect(func(): controller.select_card(uid))
	return b


func _refresh_hint() -> void:
	var c := controller
	var text := c.message
	if text == "":
		match c.phase:
			CombatController.Phase.PLACEMENT:
				var h := c.hero_to_place()
				text = "Placement : choisis la case de départ (en vert) de %s." % h.display_name if h != null else ""
			CombatController.Phase.OVER:
				text = "Combat terminé."
			_:
				var a := c.actor()
				var card := c.selected_card()
				if a == null:
					text = ""
				elif not a.is_hero():
					text = "%s joue…" % a.display_name
				elif card != null and card.def.target == "trajet":
					text = "Trace le trajet case par case (%d cases), puis « Valider le trajet »." % c._path_length(card.def)
				elif card != null:
					text = "%s : clique une case orange. Clic droit pour annuler." % card.def.display_name
				else:
					text = "%s : clique une case bleue pour te déplacer, une carte pour la jouer, ou un personnage pour voir sa fiche." % a.display_name
	_hint.text = text
	_hint.visible = text != ""


func _fit_board() -> void:
	if controller == null or _board_area.size.x <= 0:
		return
	var r := _board_view.bounds()
	var avail := _board_area.size - Vector2(40, 80)
	var s := minf(avail.x / maxf(1.0, r.size.x), avail.y / maxf(1.0, r.size.y))
	s = clampf(s, 0.3, 1.6)
	_board_view.scale = Vector2(s, s)
	_board_view.position = _board_area.size / 2.0 - (r.position + r.size / 2.0) * s - Vector2(0, 20)


# ---------------------------------------------------------------------------
# Entrées : souris sur le plateau
# ---------------------------------------------------------------------------

func _on_board_input(ev: InputEvent) -> void:
	if controller == null:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var cell := _board_view.pick(_to_board(mb.position))
			if cell != Vector2i(-1, -1):
				controller.click_cell(cell)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			controller.cancel()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
			_drag_from = mb.position
		elif mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and mb.pressed:
			var f := 1.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			var before := _to_board(mb.position)
			_board_view.scale = (_board_view.scale * f).clamp(Vector2(0.25, 0.25), Vector2(3, 3))
			_board_view.position = mb.position - before * _board_view.scale
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if _dragging:
			_board_view.position += mm.position - _drag_from
			_drag_from = mm.position
		var cell := _board_view.pick(_to_board(mm.position))
		if cell != _board_view.hover:
			_board_view.hover = cell
			_board_view.preview = controller.preview(cell)
			_board_view.queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if controller == null or not (ev is InputEventKey) or not ev.pressed:
		return
	match (ev as InputEventKey).keycode:
		KEY_ESCAPE:
			controller.cancel()
		KEY_ENTER, KEY_KP_ENTER:
			controller.end_turn()


func _to_board(p: Vector2) -> Vector2:
	return (p - _board_view.position) / _board_view.scale


# ---------------------------------------------------------------------------
# Événements du moteur : journal et nombres qui s'envolent
# ---------------------------------------------------------------------------

func _on_event(ev: Dictionary) -> void:
	var line := text_log.describe(ev)
	if line != "":
		_log.append_text(_escape(line.strip_edges(false, true)) + "\n")
	var b := controller.board
	match ev.type:
		"card_played":
			_animate_card(ev)
		"minion_attacked":
			var m := _find(ev.actor)
			if m != null:
				_board_view.add_lunge(m, ev.cell, [ev.cell] as Array[Vector2i])
		"minion_action":
			var m := _find(ev.actor)
			if m != null:
				_board_view.add_hop(m)
		"hit_resolved":
			var t := _find(ev.target)
			if t != null and b.is_on_board(t):
				if ev.get("immune", false):
					_board_view.add_float(b.position_of(t), "immunisé", MUTE)
				elif ev.cancelled:
					_board_view.add_float(b.position_of(t), "esquive", Color("c084fc"))
				elif ev.hp_lost > 0:
					_board_view.add_float(b.position_of(t), "-%d" % ev.hp_lost, Color("ff5a5a"))
				elif ev.blocked > 0:
					_board_view.add_float(b.position_of(t), "bloqué", Color("8cc4ff"))
		"hp_changed":
			var t := _find(ev.actor)
			if t != null and ev.delta > 0 and b.is_on_board(t):
				_board_view.add_float(b.position_of(t), "+%d" % ev.delta, Color("5bd17a"))
		"obstacle_damaged":
			_board_view.add_float(ev.at, "-%d" % ev.value, Color("e0a070"))


# Animations temporaires : une ATTAQUE fait un pas vers la case visée et allume sa zone en rouge ;
# une COMPÉTENCE fait sauter le lanceur.
func _animate_card(ev: Dictionary) -> void:
	var a := _find(ev.actor)
	if a == null or not data.cards.has(ev.card):
		return
	var def: CardDef = data.cards[ev.card]
	var source := a.linked if def.uses_flying_sword() and a.linked != null else a
	var cell: Vector2i = ev.get("cell", controller.board.position_of(source))
	if def.is_attack():
		var zone: Array[Vector2i] = [cell]
		if def.target != "trajet" and controller.board.is_on_board(source):
			zone = controller.engine.zone_cells_for(source, def, cell)
		_board_view.add_lunge(source, cell, zone)
	elif def.type == "COMPETENCE":
		_board_view.add_hop(source)


func _find(id: String) -> Combatant:
	for c in controller.everyone():
		if c.id == id:
			return c
	return null


# ---------------------------------------------------------------------------
# Fenêtres : choix, fin du combat
# ---------------------------------------------------------------------------

func _show_choice(choice: Dictionary) -> void:
	for c in _choice_panel.get_children():
		c.queue_free()
	var card := _panel_box(PANEL, VBoxContainer.new(), 20)
	card.panel.custom_minimum_size = Vector2(420, 0)
	_center(_choice_panel, card.panel)
	var title := Label.new()
	title.text = choice.title
	title.add_theme_font_size_override("font_size", 22)
	card.box.add_child(title)
	var msg := _text(choice.message, INK, 16)
	card.box.add_child(msg)
	var options: Array = choice.options
	for i in options.size():
		var index := i
		card.box.add_child(_button(options[i], func():
			_choice_panel.visible = false
			controller.answer_choice(index)))
	_choice_panel.visible = true


func _show_over() -> void:
	for c in _over_panel.get_children():
		c.queue_free()
	var win := controller.engine.state == CombatEngine.State.VICTORY
	var card := _panel_box(PANEL, VBoxContainer.new(), 24)
	card.panel.custom_minimum_size = Vector2(380, 0)
	_center(_over_panel, card.panel)
	var title := Label.new()
	title.text = "Victoire !" if win else "Défaite"
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color("5bd17a") if win else Color("ff5a5a"))
	card.box.add_child(title)
	card.box.add_child(_text("Manche %d." % controller.engine.round_number, MUTE))
	card.box.add_child(_button("Nouvelle partie", _show_setup))
	card.box.add_child(_button("Voir le plateau", func(): _over_panel.visible = false))
	_over_panel.visible = true


# ---------------------------------------------------------------------------
# Petits outils d'interface
# ---------------------------------------------------------------------------

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", INK)
	t.set_stylebox("normal", "Button", _style(PANEL2, LINE, 8))
	t.set_stylebox("hover", "Button", _style(PANEL2.lightened(0.08), TORCH, 8))
	t.set_stylebox("pressed", "Button", _style(PANEL2.darkened(0.1), TORCH, 8))
	t.set_stylebox("disabled", "Button", _style(PANEL2.darkened(0.3), LINE, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	return t


func _style(bg: Color, border: Color, radius := 6, width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _panel_box(color: Color, box: BoxContainer, margin := 10) -> Dictionary:
	var panel := PanelContainer.new()
	var s := _style(color, LINE, 0)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	panel.add_theme_stylebox_override("panel", s)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	return {"panel": panel, "box": box}


func _overlay() -> Control:
	var o := ColorRect.new()
	o.color = Color(0, 0, 0, 0.6)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.visible = false
	add_child(o)
	return o


func _center(parent: Control, child: Control) -> void:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(c)
	c.add_child(child)


func _row(grid: GridContainer, label: String, field: Control) -> void:
	var l := Label.new()
	l.text = label
	grid.add_child(l)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(field)


func _button(label: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(on_press)
	return b


func _text(t: String, color := INK, size := 15) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	return l


func _escape(t: String) -> String:
	return t.replace("[", "[lb]")
