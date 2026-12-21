extends RefCounted
## Outils communs aux tests du moteur de combat.

static var _data: GameData


static func data() -> GameData:
	if _data == null:
		_data = GameData.load_from("res://data")
	return _data


## Combat prêt : les héros jouent d'abord, puis le boss. C'est le tour du premier héros.
static func setup(hero_count: int = 1, boss_id: String = "liche", weapon_id: String = "baton_style", seed_value: int = 1) -> CombatEngine:
	var d := data()
	var heroes: Array[Combatant] = []
	for i in hero_count:
		heroes.append(d.make_hero("h%d" % (i + 1), "Héros %d" % (i + 1), weapon_id))
	var party := d.make_boss_party(boss_id)
	var boss: Combatant = party[0]
	var extras: Array[Combatant] = party.slice(1)
	var engine := CombatEngine.new(d, seed_value)
	# Ordre : les héros, puis les corps du boss (l'épée volante juste avant le Renégat).
	var order: Array[Combatant] = heroes.duplicate()
	for c in extras:
		if c.invulnerable:
			order.append(c)
	order.append(boss)
	for c in extras:
		if not c.invulnerable:
			order.append(c)
	engine.start_combat(heroes, boss, order, extras)
	return engine


## Met une carte dans la main (et le deck) du personnage.
static func give(engine: CombatEngine, c: Combatant, card_id: String) -> CardInstance:
	var card := engine.data.new_card(card_id)
	c.deck.append(card)
	c.hand.append(card)
	return card


## Donne une carte puis la joue. PA et PM sont complétés pour ne pas gêner le test.
static func play(engine: CombatEngine, c: Combatant, card_id: String, target: Combatant = null, confirmed: bool = false) -> Dictionary:
	var card := give(engine, c, card_id)
	c.pa = maxi(c.pa, card.def.cost_pa)
	c.pm = maxi(c.pm, card.def.cost_pm)
	return engine.play_card(c, card.uid, target, confirmed)


## Finit les tours jusqu'à celui du personnage voulu.
static func pass_to(engine: CombatEngine, c: Combatant) -> void:
	var guard := 0
	while engine.current_actor() != c and engine.state == CombatEngine.State.RUNNING and guard < 20:
		engine.end_turn(engine.current_actor())
		guard += 1


static func events(engine: CombatEngine, type: String) -> Array:
	return engine.event_log.filter(func(ev): return ev.type == type)


static func last_hit(engine: CombatEngine) -> Dictionary:
	var hits := events(engine, "hit_resolved")
	return hits[-1] if not hits.is_empty() else {}


## Une arme sur mesure pour les tests (valeurs fixes).
static func weapon(phys: int, magic: int = 0, element: String = "physique", scaling: Dictionary = {}) -> WeaponDef:
	var w := WeaponDef.new()
	w.id = "arme_test"
	w.display_name = "Arme de test"
	w.physical_min = phys
	w.physical_max = phys
	w.magic_min = magic
	w.magic_max = magic
	w.magic_element = element
	w.scaling = scaling
	return w
