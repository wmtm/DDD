class_name CombatEngine
extends RefCounted
## Moteur de combat, en logique pure (GDD §13). Phase 1 : sans plateau. Phase 2 : plateau optionnel (`board`).
## Il ne connaît ni l'affichage, ni le réseau, ni qui pilote les personnages (GDD §2).
## Chaque changement d'état émet un événement (signal event_emitted), aussi gardé dans event_log.
##
## Sans plateau, une carte vise directement une entité : pas de portée, de ligne de tir,
## de poussée : cela arrive avec la suite de la Phase 2 (zones : zone_cells_for).

signal event_emitted(event: Dictionary)

enum State { NOT_STARTED, RUNNING, VICTORY, DEFEAT }

const ORIGIN_ATTACK := "attaque"
const ORIGIN_CARD_EFFECT := "effet_de_carte"
const ORIGIN_STATUS := "etat"
const ORIGIN_REACTION := "reaction"
const ORIGIN_WEAPON := "arme"
const ORIGIN_HEIGHT_FALL := "chute_hauteur"
const ORIGIN_COLLISION := "collision"
const ORIGIN_FALL := "chute"
const ORIGIN_TILE := "case"
## Effet de mort d'un minion (Orizuru : 1 feu aux entités adjacentes).
const ORIGIN_DEATH := "mort"
## Origines qui ne déclenchent jamais de réaction (GDD §3, §7, §9, §11).
const ORIGINS_WITHOUT_REACTION := ["etat", "reaction", "equipement", "chute", "chute_hauteur", "case", "mort"]

var data: GameData
var rng: SeededRng
var state: State = State.NOT_STARTED
var heroes: Array[Combatant] = []
var boss: Combatant
## Tous les corps du boss (GDD §4) : le boss, les autres Champions, l'épée volante.
var boss_bodies: Array[Combatant] = []
## Minions de départ et invocations (GDD §4), morts compris.
var minions: Array[Combatant] = []
var turn_order: Array[Combatant] = []
var round_number := 0
var event_log: Array[Dictionary] = []
## Plateau du combat (Phase 2). null : combat sans plateau, comme en Phase 1.
var board: Board = null
var _turn_index := -1
## Rapière Maudite : un personnage a-t-il perdu des PV pendant le tour en cours ?
var _hp_lost_this_turn := false
## Dagues de Rituel : porteur qui peut encore prendre son Slash bonus (juste après son attaque).
var _bonus_slash_actor: Combatant = null
## La Martache : poussée d'1 case proposée après la carte ({actor, target}), vide sinon.
var _optional_push: Dictionary = {}
## Personnages tombés dans un trou -> la dernière case où ils se trouvaient (GDD §9).
var _fallen: Dictionary = {}
## Trésors trouvés sur une case Fouiller pendant ce combat : {actor, boss_sans_armes} (GDD §3).
## Le tirage du Trésor lui-même arrivera avec les récompenses (Phase 6).
var found_treasures: Array[Dictionary] = []


func _init(p_data: GameData, seed_value: int) -> void:
	data = p_data
	rng = SeededRng.new(seed_value)


# ---------------------------------------------------------------------------
# Début et fin du combat
# ---------------------------------------------------------------------------

## Démarre le combat. fixed_order sert aux tests ; sinon l'initiative décide (GDD §4).
## `extra_bodies` : les autres corps du boss (GameData.make_boss_party : Champions, épée volante).
## `minion_list` : les minions de départ (GameData.make_starting_minions) ; ils tirent leur place dans
## l'initiative comme les héros.
func start_combat(hero_list: Array[Combatant], the_boss: Combatant, fixed_order: Array[Combatant] = [],
		extra_bodies: Array[Combatant] = [], minion_list: Array[Combatant] = []) -> void:
	assert(hero_list.size() >= 1 and hero_list.size() <= 5, "1 à 5 héros")
	heroes = hero_list.duplicate()
	boss = the_boss
	boss_bodies = [the_boss] as Array[Combatant]
	boss_bodies.append_array(extra_bodies)
	minions = minion_list.duplicate()
	state = State.RUNNING
	round_number = 0
	_turn_index = -1

	# Scaling du boss : +X PV (et PV max) par héros au-delà de 2 (GDD §4). Réserve commune : une fois.
	var extra := maxi(0, heroes.size() - 2) * boss.hp_per_extra_hero
	if boss.shared_hp != null:
		boss.shared_hp.hp_max += extra
		boss.shared_hp.hp += extra
		for m in boss.shared_hp.members:
			m.hp_max = boss.shared_hp.hp_max
			m.hp = boss.shared_hp.hp
	else:
		boss.hp_max += extra
		boss.hp += extra

	var everyone: Array[Combatant] = heroes.duplicate()
	everyone.append_array(boss_bodies)
	everyone.append_array(minions)
	for c in everyone:
		_reset_for_combat(c)
	# Champions : une seule pioche et une seule défausse (celles du premier), une main chacun.
	if boss.shared_hp != null:
		for m in boss.shared_hp.members:
			if m != boss:
				m.draw_pile = boss.draw_pile
				m.discard_pile = boss.discard_pile
				m.exhausted_pile = boss.exhausted_pile

	if not fixed_order.is_empty():
		turn_order = fixed_order.duplicate()
	else:
		# L'épée volante n'a pas d'initiative : elle joue juste avant le Renégat.
		var rolled: Array[Combatant] = everyone.filter(func(c: Combatant) -> bool:
			return not (c.invulnerable and c.linked != null)) as Array[Combatant]
		turn_order = _roll_initiative(rolled)
		for c in everyone:
			if c.invulnerable and c.linked != null:
				turn_order.insert(turn_order.find(c.linked), c)
	_emit("combat_started", {
		"order": turn_order.map(func(c): return c.id),
		"boss_hp": boss.hp,
	})

	# Effets de début de combat (GDD §5) : ex. la Lance ajoute Lancer à la main.
	for c in everyone:
		if c.weapon == null:
			continue
		if c.weapon.passive == "debut_combat_ajoute_carte:lancer":
			var lancer := data.new_card("lancer", true)
			c.hand.append(lancer)
			_emit("card_added_to_hand", {"actor": c.id, "card": lancer.def.id})
		elif not c.weapon.passive_supported():
			_emit("warning", {"actor": c.id, "message": "passif d'arme pas encore géré : " + c.weapon.passive})

	_begin_next_turn()


func _reset_for_combat(c: Combatant) -> void:
	c.alive = c.hp > 0
	c.pa = 0
	c.pm = 0
	c.block = 0
	c.statuses.clear()
	c.disarmed_pending = false
	c.disarmed_active = false
	c.clear_turn_counters()
	c.armed_reaction = null
	c.hand.clear()
	c.discard_pile.clear()
	c.exhausted_pile.clear()
	c.draw_pile = c.deck.duplicate()
	rng.shuffle(c.draw_pile)


## Initiative : la plus haute d'abord ; égalité tirée au sort (RNG seedé).
func _roll_initiative(everyone: Array[Combatant]) -> Array[Combatant]:
	var keyed: Array = []
	for c in everyone:
		keyed.append({"c": c, "tie": rng.roll(0, 1_000_000)})
	keyed.sort_custom(func(a, b):
		if a.c.initiative != b.c.initiative:
			return a.c.initiative > b.c.initiative
		return a.tie < b.tie)
	var order: Array[Combatant] = []
	for k in keyed:
		order.append(k.c)
	return order


func _end_combat(result: State) -> void:
	if state != State.RUNNING:
		return
	state = result
	var everyone: Array[Combatant] = heroes.duplicate()
	everyone.append_array(boss_bodies)
	everyone.append_array(minions)
	# Victoire : les minions restants disparaissent (GDD §5).
	if result == State.VICTORY:
		for m in minions:
			if m.alive:
				m.alive = false
				if board != null:
					board.remove(m)
				_emit("disappeared", {"actor": m.id})
	for c in everyone:
		# Réactions armées retirées ; toutes les cartes non Perdues reviennent dans le deck (GDD §5).
		c.armed_reaction = null
		c.hand.clear()
		c.draw_pile.clear()
		c.discard_pile.clear()
		c.exhausted_pile.clear()
		c.statuses.clear()
		c.block = 0
		c.pa = 0
		c.pm = 0
	if result == State.VICTORY:
		var percent := data.setting("retour_mort_pv_pourcent")
		for h in heroes:
			if not h.alive:
				# Retour avec 30 % des PV max, arrondi au supérieur (GDD §5).
				h.alive = true
				h.hp = ceili(h.hp_max * percent / 100.0)
				_emit("hero_revived", {"actor": h.id, "hp": h.hp})
	_emit("combat_ended", {"result": "victoire" if result == State.VICTORY else "defaite"})


# ---------------------------------------------------------------------------
# Tours
# ---------------------------------------------------------------------------

func current_actor() -> Combatant:
	if state != State.RUNNING or _turn_index < 0:
		return null
	return turn_order[_turn_index]


func _begin_next_turn() -> void:
	var guard := 0
	while state == State.RUNNING:
		guard += 1
		assert(guard < 1000, "Boucle de tours infinie")
		_turn_index += 1
		if _turn_index >= turn_order.size() or round_number == 0:
			if _turn_index >= turn_order.size():
				_turn_index = 0
			round_number += 1
			_emit("round_started", {"round": round_number})
		var actor := turn_order[_turn_index]
		if not actor.alive:
			continue
		if _start_turn(actor):
			return


## Début du tour (GDD §5). Renvoie false si le personnage meurt (tour sauté).
func _start_turn(c: Combatant) -> bool:
	_hp_lost_this_turn = false
	_emit("turn_started", {"actor": c.id, "round": round_number})
	# Coincé reçu hors de son tour : il finira à la fin de ce tour-ci.
	if is_stuck(c):
		c.stuck_ends_this_turn = true
	# 0. Un personnage tombé dans un trou réapparaît.
	if _fallen.has(c):
		_reappear(c)
	# 1. Réaction armée non déclenchée : défaussée.
	if c.armed_reaction != null:
		var r := c.armed_reaction
		c.armed_reaction = null
		_put_away_card(c, r, "reaction_expiree")
	# 1 bis. Piège : avant que le block disparaisse.
	_apply_tile(c, "debut_tour_avant_block")
	if not c.alive:
		_emit("turn_skipped", {"actor": c.id, "reason": "mort_par_case"})
		return false
	# 2. Le block disparaît.
	_set_block(c, 0)
	# 3. Défausse de la main, sauf cartes Retenues.
	for card in c.hand.duplicate():
		if not card.def.retained:
			c.hand.erase(card)
			c.discard_pile.append(card)
			_emit("card_discarded", {"actor": c.id, "card": card.def.id, "reason": "debut_de_tour"})
	# 4. États. Dégâts d'état : ignorent le block, aucune réaction.
	if c.status("poison") > 0:
		var x := c.status("poison")
		resolve_hit(null, c, [{"element": "poison", "value": x}], ORIGIN_STATUS, false, {"ignore_block": true, "status": "poison"})
		if c.alive:
			_set_status(c, "poison", x - 1)
	if c.alive and c.status("brulure") > 0:
		resolve_hit(null, c, [{"element": "feu", "value": c.status("brulure")}], ORIGIN_STATUS, false, {"ignore_block": true, "status": "brulure"})
	if not c.alive:
		_emit("turn_skipped", {"actor": c.id, "reason": "mort_par_etat"})
		return false
	# 5. Effets de début de tour des équipements : Phase 5.
	# Désarmé posé avant ce tour : actif pendant ce tour.
	if c.disarmed_pending:
		c.disarmed_pending = false
		c.disarmed_active = true
		_emit("status_changed", {"actor": c.id, "status": "desarme", "value": 1})
	# 6 et 7. PA et PM (ils s'ajoutent à ceux reçus hors tour).
	_set_pa(c, c.pa + c.pa_per_turn)
	_set_pm(c, c.pm + c.pm_per_turn + c.pending_linked_pm)
	c.pending_linked_pm = 0
	# 8. Pioche.
	draw_cards(c, c.draw_per_turn if c.draw_per_turn >= 0 else data.setting("pioche_par_tour"))
	# 9. Effet de case de début de tour.
	_apply_tile(c, "debut_tour")
	if not c.alive:
		_emit("turn_skipped", {"actor": c.id, "reason": "mort_par_case"})
		return false
	return true


## Effets de la case spéciale sous `c` pour le moment `moment` (data/cases.csv, GDD §3).
func _apply_tile(c: Combatant, moment: String) -> void:
	if board == null or not board.is_on_board(c):
		return
	var p := board.position_of(c)
	var cell := board.cell(p)
	if cell == null or cell.tile_effect == "" or cell.tile_disabled or not board.tile_defs.has(cell.tile_effect):
		return
	var def: Dictionary = board.tile_defs[cell.tile_effect]
	if def.get("moment", "") != moment:
		return
	var effects := String(def.get("effets", "")).split(";", false)
	if effects.has("heros_et_boss") and not (c in heroes or (c in boss_bodies and not c.invulnerable)):
		return
	_emit("tile_triggered", {"actor": c.id, "at": p, "tile": cell.tile_effect})
	for effect in effects:
		if not c.alive:
			return
		var bits := effect.split(":")
		var n := int(bits[1]) if bits.size() > 1 and bits[1].is_valid_int() else 0
		match bits[0]:
			"degats":
				var element := bits[2] if bits.size() > 2 else "physique"
				resolve_hit(null, c, [{"element": element, "value": n}], ORIGIN_TILE, false, {"no_reaction": true})
			"etat":
				apply_status(c, bits[1], int(bits[2]))
			"perte_pm":
				_set_pm(c, maxi(0, c.pm - n))
			"gain_pm":
				_set_pm(c, c.pm + n)
			"gain_pa":
				_set_pa(c, c.pa + n)
			"gain_block_glace":
				gain_block(c, n, true)
			"pioche":
				draw_cards(c, n)
			"soin":
				heal(c, n)
			"mort":
				if not c.invulnerable:
					_emit("killed_by_tile", {"actor": c.id, "at": p})
				kill(c)
			"tresor":
				for i in n:
					found_treasures.append({"actor": c.id, "boss_sans_armes": c in boss_bodies and effects.has("boss_sans_armes")})
				_emit("treasure_found", {"actor": c.id, "count": n})
			"desactivee_apres_usage":
				cell.tile_disabled = true
				_emit("tile_disabled", {"at": p})
			"heros_et_boss", "boss_sans_armes":
				pass
			_:
				push_warning("Effet de case inconnu : " + effect)


## Fin du tour du personnage actif (action de l'Input Layer).
func end_turn(actor: Combatant) -> Dictionary:
	if actor != current_actor():
		return _fail("ce n'est pas le tour de ce personnage")
	_bonus_slash_actor = null
	_optional_push = {}
	_finish_turn(actor)
	_begin_next_turn()
	return {"ok": true}


func _finish_turn(c: Combatant) -> void:
	# Rapière Maudite : si aucun personnage n'a perdu de PV ce tour, le porteur subit 2 Ténèbres (GDD §8).
	var rapiere := c.passive("fin_tour_si_aucune_perte_pv:")
	if rapiere > 0 and c.alive and not _hp_lost_this_turn:
		var bits := c.weapon.passive.split(":")
		resolve_hit(c, c, [{"element": bits[bits.size() - 1], "value": rapiere, "no_rage": true}],
			ORIGIN_WEAPON, false, {"no_reaction": true})
	# Protège ! : block si le personnage lié (l'épée) est adjacent à la fin du tour.
	for eff in c.turn_end_effects:
		if eff.kind == "block_si_lie_adjacent" and c.alive and c.linked != null and board != null \
				and board.is_on_board(c) and board.is_on_board(c.linked) \
				and Board.distance(board.position_of(c), board.position_of(c.linked)) == 1:
			gain_block(c, eff.value, false)
	# Épée volante : ses PM restants iront au Renégat.
	if c.linked != null and c.linked.pm_from_linked:
		c.linked.pending_linked_pm = c.pm
	_set_pa(c, 0)
	_set_pm(c, 0)
	# Coincé : finit à la fin du tour du porteur (reçu hors tour : à la fin de son prochain tour).
	if is_stuck(c) and c.stuck_ends_this_turn:
		_clear_stuck(c, "fin_de_tour")
	# Rage : disparaît à la fin du tour du porteur (reçue hors tour : fin de son prochain tour).
	if c.status("rage") > 0:
		_set_status(c, "rage", 0)
	if c.disarmed_active:
		c.disarmed_active = false
		_emit("status_changed", {"actor": c.id, "status": "desarme", "value": 0})
	c.clear_turn_counters()
	_emit("turn_ended", {"actor": c.id})


# ---------------------------------------------------------------------------
# Pioche
# ---------------------------------------------------------------------------

## Pioche n cartes (GDD §6) : pioche vide -> on mélange la défausse ; main pleine -> défausse.
func draw_cards(c: Combatant, n: int) -> void:
	var hand_max := data.setting("main_max")
	for i in n:
		if c.draw_pile.is_empty():
			if c.discard_pile.is_empty():
				_emit("draw_failed", {"actor": c.id})
				return
			# Sur place : la pioche commune des Champions reste partagée.
			c.draw_pile.append_array(c.discard_pile)
			c.discard_pile.clear()
			rng.shuffle(c.draw_pile)
			_emit("deck_shuffled", {"actor": c.id, "count": c.draw_pile.size()})
		var card: CardInstance = c.draw_pile.pop_back()
		if c.hand.size() >= hand_max:
			c.discard_pile.append(card)
			_emit("card_discarded", {"actor": c.id, "card": card.def.id, "reason": "main_pleine"})
		else:
			c.hand.append(card)
			_emit("card_drawn", {"actor": c.id, "card": card.def.id})


# ---------------------------------------------------------------------------
# Jouer une carte
# ---------------------------------------------------------------------------

## Vide si la carte peut être jouée, sinon la raison (en français, pour l'interface).
func can_play(actor: Combatant, card: CardInstance, target: Combatant = null) -> String:
	var base := _common_play_checks(actor, card)
	if base != "":
		return base
	if card.def.unsupported_reason != "":
		return card.def.unsupported_reason
	if card.def.target != "soi":
		if target == null or not target.alive or not _in_combat(target):
			return "cible invalide"
	return ""


## Vérifications communes (avec ou sans plateau) : tour, main, PA, PM, Désarmé, arme.
func _common_play_checks(actor: Combatant, card: CardInstance) -> String:
	if state != State.RUNNING:
		return "le combat est terminé"
	if actor != current_actor():
		return "ce n'est pas le tour de ce personnage"
	if not card in actor.hand:
		return "la carte n'est pas en main"
	var def := card.def
	if actor.pa < def.cost_pa:
		return "pas assez de PA"
	if actor.pm < def.cost_pm:
		return "pas assez de PM"
	if def.is_attack() and actor.disarmed_active:
		return "Désarmé : aucune carte ATTAQUE jouable"
	if def.is_attack() and def.uses_weapon_damage and (actor.weapon == null or actor.weapon.components().is_empty()):
		return "pas d'arme"
	var limit := actor.passive("limite_cartes_attaque_arme_par_tour:")
	if limit > 0 and def.is_attack() and def.uses_weapon_damage and actor.turn_weapon_attack_cards >= limit:
		return "%s : %d carte d'attaque avec l'arme par tour" % [actor.weapon.display_name, limit]
	return ""


func find_in_hand(actor: Combatant, card_uid: int) -> CardInstance:
	for card in actor.hand:
		if card.uid == card_uid:
			return card
	return null


## Joue une carte de la main. La cible est ignorée pour les cartes « soi ».
## Si une confirmation est nécessaire (GDD §2), rien n'est joué : le résultat contient
## « choice » (message et options). L'Input Layer rappelle alors avec confirmed = true
## si le joueur a choisi de jouer ; « Retour » : il ne rappelle pas, la carte reste en main.
func play_card(actor: Combatant, card_uid: int, target: Combatant = null, confirmed: bool = false) -> Dictionary:
	var card := find_in_hand(actor, card_uid)
	if card == null:
		return _fail("la carte n'est pas en main")
	var reason := can_play(actor, card, target)
	if reason != "":
		return _fail(reason)
	var def := card.def
	if def.target == "soi":
		target = actor
	if not confirmed:
		var choice := confirmation_needed(actor, card, target)
		if not choice.is_empty():
			_emit("choice_requested", choice)
			return {"ok": false, "reason": choice.message, "choice": choice}
	# Toute autre action ferme l'occasion du Slash bonus des Dagues.
	_bonus_slash_actor = null
	_optional_push = {}

	_set_pa(actor, actor.pa - def.cost_pa)
	_set_pm(actor, actor.pm - def.cost_pm)
	actor.hand.erase(card)
	_emit("card_played", {"actor": actor.id, "card": def.id, "target": target.id})

	if def.is_reaction():
		_arm_reaction(actor, card)
	else:
		_resolve_card(actor, card, target)
		_put_away_card(actor, card, "jouee")
		_open_bonus_slash(actor, def)
	_end_turn_if_dead(actor)
	return {"ok": true}


# ---------------------------------------------------------------------------
# Cartes sur le plateau (Phase 2)
# ---------------------------------------------------------------------------

## Portée d'une carte pour `actor` : {min, max, straight, square, ignore_sight, ranged}.
func card_range(actor: Combatant, def: CardDef) -> Dictionary:
	var w := actor.weapon
	var r := {"min": def.range_min, "max": def.range_max, "straight": def.straight_line, "square": false,
		"ignore_sight": def.has_effect("ignore_ligne_de_tir")}
	if def.uses_weapon_range and w != null:
		r.min = w.range_min
		r.max = w.range_max
		r.straight = r.straight or w.straight_line
		r.square = w.diagonals
		r.ignore_sight = r.ignore_sight or w.ignore_sight
	# Attaque : son type ; compétence : à distance si elle porte au-delà d'1 case.
	r["ranged"] = not is_melee_attack(actor, def) if def.is_attack() else r.max > 1
	return r


## Peut-on jouer cette carte sur la case `cell` ? "" si oui, sinon la raison. `options` :
## "path" (Array[Vector2i], cartes « trajet »), "dir" (Vector2i, Charge).
func can_play_at(actor: Combatant, card: CardInstance, cell: Vector2i, options: Dictionary = {}) -> String:
	if board == null:
		return "pas de plateau"
	var base := _common_play_checks(actor, card)
	if base != "":
		return base
	var def := card.def
	if def.board_unsupported_reason != "":
		return def.board_unsupported_reason
	if not board.is_on_board(actor):
		return "le lanceur n'est pas sur le plateau"
	# Cartes de l'épée volante : portée, direction et trajet comptés depuis l'épée.
	var source := _card_source(actor, def)
	if source == null:
		return "pas d'épée volante sur le plateau"
	var pos := board.position_of(source)
	match def.target:
		"soi":
			if def.has_effect("deplacement_ligne_droite:"):
				if is_stuck(actor):
					return "coincé"
				var d: Vector2i = options.get("dir", Vector2i.ZERO)
				if absi(d.x) + absi(d.y) != 1:
					return "choisissez une direction"
			return ""
		"trajet":
			var path: Array[Vector2i] = []
			path.assign(options.get("path", []))
			if def.uses_flying_sword():
				return _sword_path_problem(source, def, path)
			var n := _effect_int(def, "deplacement_traversant_exact:")
			var exact := n > 0
			if not exact:
				n = _effect_int(def, "deplacement_traversant:")
			return traversal_problem(actor, path, n, exact)
	var r := card_range(source, def)
	var problem := board.targeting_problem(pos, cell, r.min, r.max, r.ranged, r.straight, r.square,
		r.ignore_sight, 0)
	if problem != "":
		return problem
	var occupant := board.occupant_at(cell)
	match def.target:
		"personnage":
			if occupant == null:
				return "il faut viser un personnage"
		"entite":
			if occupant == null and not board.cell(cell).is_destructible():
				return "il faut viser une entité"
		"case_libre":
			if not board.is_free(cell):
				return "la case doit être libre"
			if def.has_effect("invoque_minion:") and not data.minions.has(actor.summon_type):
				return "aucun minion à invoquer"
			if def.has_effect("teleportation") and is_stuck(actor):
				return "coincé"
	return ""


## Joue une carte en visant la case `cell` (GDD §3, §6). Comme play_card : une confirmation éventuelle
## revient dans « choice », et l'Input Layer rappelle avec confirmed = true.
func play_card_at(actor: Combatant, card_uid: int, cell: Vector2i, confirmed := false, options: Dictionary = {}) -> Dictionary:
	var card := find_in_hand(actor, card_uid)
	if card == null:
		return _fail("la carte n'est pas en main")
	var reason := can_play_at(actor, card, cell, options)
	if reason != "":
		return _fail(reason)
	var def := card.def
	var source := _card_source(actor, def)
	var pos := board.position_of(source)
	if def.target == "soi" or def.target == "trajet":
		cell = pos
	var primary := board.occupant_at(cell)
	if not confirmed:
		var choice := confirmation_needed(actor, card, primary)
		if not choice.is_empty():
			_emit("choice_requested", choice)
			return {"ok": false, "reason": choice.message, "choice": choice}
	_bonus_slash_actor = null
	_optional_push = {}
	_set_pa(actor, actor.pa - def.cost_pa)
	_set_pm(actor, actor.pm - def.cost_pm)
	actor.hand.erase(card)
	_emit("card_played", {"actor": actor.id, "card": def.id, "cell": cell, "target": _id(primary)})
	if def.is_reaction():
		_arm_reaction(actor, card)
	else:
		_resolve_on_board(source, def, cell, primary, options)
		_put_away_card(actor, card, "jouee")
		_open_bonus_slash(actor, def)
	_end_turn_if_dead(actor)
	return {"ok": true}


func _resolve_on_board(actor: Combatant, def: CardDef, cell: Vector2i, primary: Combatant, options: Dictionary) -> void:
	var b := board
	var pos := b.position_of(actor)
	var no_obstacles := func() -> Array[Vector2i]: return [] as Array[Vector2i]
	# Invocation, Origami : un minion apparaît sur la case libre visée.
	if def.has_effect("invoque_minion:"):
		summon_minion(actor, cell)
		return

	# Charge : avance, puis frappe la case juste devant.
	if def.has_effect("deplacement_ligne_droite:"):
		var r := charge(actor, options.get("dir", Vector2i.ZERO), _effect_int(def, "deplacement_ligne_droite:"))
		if not actor.alive or not r.ok or not b.is_on_board(actor):
			return
		var front: Vector2i = r.front
		_resolve_hits(actor, def, func() -> Array[Combatant]: return b.entities_in([front] as Array[Vector2i]),
			func() -> Array[Vector2i]: return b.obstacles_in([front] as Array[Vector2i]), null, false)
		return

	# Percée, Viens ! : l'épée volante (ici `actor`) fait le trajet.
	if def.has_effect("deplace_epee_volante"):
		var path: Array[Vector2i] = []
		path.assign(options.get("path", []))
		var dmg := 0
		for e in def.effects:
			if e.begins_with("degats_a_chaque_passage:"):
				dmg = int(e.split(":")[1])
		# Percée est une ATTAQUE : la Rage de l'épée s'ajoute à chaque passage.
		var origin := ORIGIN_ATTACK if def.is_attack() else ORIGIN_CARD_EFFECT
		var on_pass := func(p: Vector2i, who: Combatant, is_obstacle: bool) -> void:
			if state != State.RUNNING or dmg <= 0:
				return
			if who != null:
				resolve_hit(actor, who, [{"element": "physique", "value": dmg, "roll": -1}], origin, true)
			elif is_obstacle:
				damage_obstacle(p, dmg + (actor.status("rage") if def.is_attack() else 0))
		traverse(actor, path, path.size(), true, false, on_pass)
		return

	# Trajet qui traverse : un coup (un jet) à chaque passage sur une entité.
	if def.target == "trajet":
		var path: Array[Vector2i] = []
		path.assign(options.get("path", []))
		var n := _effect_int(def, "deplacement_traversant_exact:")
		var exact := n > 0
		if not exact:
			n = _effect_int(def, "deplacement_traversant:")
		var weapon_attack := def.is_attack() and def.uses_weapon_damage
		if weapon_attack:
			actor.turn_weapon_attack_cards += 1
		var on_pass := func(p: Vector2i, who: Combatant, is_obstacle: bool) -> void:
			if state != State.RUNNING:
				return
			var t: Array[Combatant] = []
			if who != null:
				t.append(who)
			var o: Array[Vector2i] = []
			if is_obstacle:
				o.append(p)
			_resolve_hits(actor, def, func() -> Array[Combatant]: return t, func() -> Array[Vector2i]: return o,
				who, false, true)
		traverse(actor, path, n, exact, false, on_pass)
		return

	# Téléportation (Pirouette, Grand Allegro) : la zone est calculée avant le saut.
	if def.has_effect("teleportation"):
		var jump: Array[Vector2i] = jump_zone(pos, cell, def.zone_offsets, is_melee_attack(actor, def))
		teleport(actor, cell)
		if def.has_damage and not jump.is_empty():
			_resolve_hits(actor, def, func() -> Array[Combatant]: return _others(b.entities_in(jump), actor),
				func() -> Array[Vector2i]: return b.obstacles_in(jump), null, false)
		return

	# Cas général : case ciblée et zone (ou zone autour de soi).
	var cells := zone_cells_for(actor, def, cell)
	var zone_effects := not def.is_attack() and cells.size() > 1
	var result := _resolve_hits(actor, def, func() -> Array[Combatant]: return b.entities_in(cells),
		func() -> Array[Vector2i]: return b.obstacles_in(cells),
		primary if def.target != "soi" else actor, zone_effects)
	if state != State.RUNNING:
		return
	var touched: Array[Combatant] = result.touched
	# La Martache : après la carte, on peut pousser la cible d'1 case (demande de choix).
	if def.is_attack() and def.uses_weapon_damage and actor.passive("poussee_optionnelle:") > 0 \
			and primary != null and primary != actor and touched.has(primary) and primary.alive and b.is_on_board(primary):
		_optional_push = {"actor": actor, "target": primary}
		_emit("choice_offered", {"kind": "poussee_martache", "actor": actor.id, "target": primary.id,
			"timeout": 0, "options": ["Pousser", "Non"]})
	# Effets de plateau après les dégâts.
	var attack_dir := Board.direction(pos, cell)
	for e in def.effects:
		var bits := e.split(":")
		match bits[0]:
			"poussee":
				# La cible de la case ciblée ; une ATTAQUE doit l'avoir touchée.
				var t := b.occupant_at(cell)
				if t != null and t != actor and (not def.is_attack() or touched.has(t)):
					push(actor, t, _effect_value(actor, def, bits[1]))
			"poussee_personnages_touches":
				# Case ciblée d'abord, puis l'ordre de la zone (gauche, droite).
				for t in touched:
					if t == actor or not t.alive or not b.is_on_board(t):
						continue
					var d := attack_dir if def.target != "soi" else Board.direction(pos, b.position_of(t))
					push(actor, t, int(bits[1]), d)
			"attraction":
				var t := b.occupant_at(cell)
				if t != null and t != actor and (not def.is_attack() or touched.has(t)):
					var dir := Board.direction(b.position_of(t), pos)
					forced_move(t, dir, _effect_value(actor, def, bits[1]),
						{"fly_over_holes": def.has_effect("cible_survole_trous"), "stop_before": actor})
					# Harpon : Coincé seulement s'il arrive adjacent (après l'attraction).
					if def.has_effect("etat:coince") and t.alive:
						apply_stuck(t, actor)
			"etat_case_ciblee":
				var t := b.occupant_at(cell)
				if t != null and touched.has(t):
					_apply_card_status(actor, t, bits[1], int(bits[2]) if bits.size() > 2 else 1)


## Réponse à la demande de la Martache : pousser (true) ou non. Toute autre action annule la demande.
func optional_push(actor: Combatant, accept: bool) -> Dictionary:
	if _optional_push.is_empty() or _optional_push.actor != actor:
		return _fail("aucune poussée proposée")
	var target: Combatant = _optional_push.target
	_optional_push = {}
	if accept and target.alive and board.is_on_board(target):
		push(actor, target, actor.passive("poussee_optionnelle:"))
	return {"ok": true}


## Qui joue la carte sur le plateau : le lanceur, ou son épée volante pour les cartes de l'épée.
## null si la carte demande l'épée et qu'elle n'est pas sur le plateau.
func _card_source(actor: Combatant, def: CardDef) -> Combatant:
	if not def.uses_flying_sword():
		return actor
	var sword := actor.linked
	if sword == null or not sword.alive or board == null or not board.is_on_board(sword):
		return null
	return sword


## Trajet de l'épée volante : Percée traverse les entités (exactement N cases) ; Viens ! demande un
## chemin libre (exactement N cases). Coincée, l'épée ne bouge pas.
func _sword_path_problem(sword: Combatant, def: CardDef, path: Array[Vector2i]) -> String:
	var n := _effect_int(def, "deplace_epee_volante_traversant_exact:")
	if n > 0:
		return traversal_problem(sword, path, n, true)
	n = _effect_int(def, "deplace_epee_volante_exact:")
	var problem := traversal_problem(sword, path, n, true)
	if problem != "":
		return problem
	var prev := board.position_of(sword)
	for p in path:
		if not board.can_step(prev, p):
			return "case %s : le chemin doit être libre" % p
		prev = p
	return ""


## Valeur d'un effet « N » ou « N+FOR » : N plus le scaling de la carte (Pousser, Grappin : FOR ×1).
func _effect_value(actor: Combatant, def: CardDef, text: String) -> int:
	return maxi(0, int(text) + _scaling_total(actor, def.extra_scaling))


func _effect_int(def: CardDef, prefix: String) -> int:
	for e in def.effects:
		if e.begins_with(prefix):
			return int(e.substr(prefix.length()).split(":")[0])
	return 0


func _others(list: Array[Combatant], who: Combatant) -> Array[Combatant]:
	return list.filter(func(c: Combatant) -> bool: return c != who) as Array[Combatant]


# ---------------------------------------------------------------------------
# Déplacement (GDD §9)
# ---------------------------------------------------------------------------

## Marche du personnage jusqu'à `target`, case par case, en dépensant 1 PM par case. Le chemin est choisi
## tout seul (Board.find_path) : sans dégâts si possible, puis sans flèche, puis le plus court, à égalité par
## l'horizontale. Sans confirmation, même s'il fait des dégâts de chute (GDD §9).
## Une marche qui entre sur une flèche de Déplacement immédiat s'y arrête ; le reste des PM est gardé.
## Se déplacer, jouer des cartes, puis se redéplacer : autant de fois que les PA et PM le permettent.
func move(actor: Combatant, target: Vector2i) -> Dictionary:
	if state != State.RUNNING:
		return _fail("le combat n'est pas en cours")
	if actor != current_actor():
		return _fail("ce n'est pas le tour de ce personnage")
	if board == null or not board.is_on_board(actor):
		return _fail("pas sur le plateau")
	if is_stuck(actor):
		return _fail("coincé : défaussez une carte ATTAQUE pour bouger (free_from_stuck)")
	var start := board.position_of(actor)
	var plan := board.find_path(start, target, actor.pm, actor.fly_over_holes)
	if plan.is_empty():
		return _fail("case inaccessible")
	var path: Array[Vector2i] = plan.path
	_bonus_slash_actor = null
	_optional_push = {}
	var from := start
	for step in path:
		_set_pm(actor, actor.pm - 1)
		board.place(actor, step)
		_emit("moved", {"actor": actor.id, "from": from, "to": step})
		_refresh_stuck()
		var fall := board.height_fall_damage(from, step)
		if fall > 0:
			resolve_hit(null, actor, [{"element": "physique", "value": fall}], ORIGIN_HEIGHT_FALL, false, {"no_reaction": true})
			if not actor.alive:
				break
		from = step
	# La marche s'est arrêtée sur une flèche : le déplacement forcé s'applique (GDD §3, §9).
	if actor.alive and plan.stopped_on_arrow and board.is_on_board(actor):
		_apply_arrow(actor, {})
	_end_turn_if_dead(actor)
	return {"ok": true, "path": path, "stopped_on_arrow": plan.stopped_on_arrow}


# --- Déplacement forcé : poussée, attraction, flèches, collision, chute (GDD §3, §9) ---

## Pousse `target` de `distance` cases, dans le sens `source` -> `target` (ou `dir` s'il est donné).
## Options : "bonus_damage" (bonus de dégâts de collision du pousseur), "fly_over_holes" (ne chute que
## s'il termine sur un trou), "stop_before" (Combatant : s'arrête sans collision en l'atteignant, Grappin).
## Renvoie {moved, collision, fell, path}.
func push(source: Combatant, target: Combatant, distance: int, dir := Vector2i.ZERO, options: Dictionary = {}) -> Dictionary:
	var result := {"moved": 0, "collision": false, "fell": false, "path": [] as Array[Vector2i]}
	if board == null or not board.is_on_board(target) or not target.alive or distance <= 0:
		return result
	if dir == Vector2i.ZERO:
		if source == null or not board.is_on_board(source):
			return result
		dir = Board.direction(board.position_of(source), board.position_of(target))
		if dir == Vector2i.ZERO:
			return result
	return forced_move(target, dir, distance, options)


## Attire `target` de `distance` cases vers `source` (Grappin, Harpon) : survole les trous, s'arrête
## sans collision contre le lanceur (GDD §6).
func pull(source: Combatant, target: Combatant, distance: int) -> Dictionary:
	if board == null or not board.is_on_board(source) or not board.is_on_board(target):
		return {"moved": 0, "collision": false, "fell": false, "path": [] as Array[Vector2i]}
	var dir := Board.direction(board.position_of(target), board.position_of(source))
	return forced_move(target, dir, distance, {"fly_over_holes": true, "stop_before": source})


## Déplacement forcé case par case (GDD §9). Gratuit en PM.
## - obstacle, personnage, sens interdit, bord du plateau, case 2 niveaux plus haute : collision,
##   R = cases non effectuées (celle de la collision comprise), dégâts 3 + (R - 1) + bonus ;
## - case 2 niveaux plus basse : continue, avec les dégâts de chute de hauteur ;
## - trou : chute (10 dégâts, sort du plateau), sans dégâts de hauteur ;
## - flèche : le déplacement s'arrête, puis la flèche le déplace d'1 case (et ainsi de suite) ;
## - Coincé : ne bouge pas, subit la collision, ne chute pas.
func forced_move(c: Combatant, dir: Vector2i, distance: int, options: Dictionary = {}) -> Dictionary:
	var result := {"moved": 0, "collision": false, "fell": false, "path": [] as Array[Vector2i]}
	if board == null or not board.is_on_board(c) or not c.alive or distance <= 0:
		return result
	var bonus: int = options.get("bonus_damage", 0)
	if is_stuck(c):
		_emit("forced_move_blocked", {"actor": c.id, "reason": "coince"})
		_collide(c, null, Vector2i(-1, -1), distance, bonus)
		result.collision = true
		return result
	var fly: bool = options.get("fly_over_holes", false)
	var stop_before: Combatant = options.get("stop_before", null)
	var visited: Dictionary = options.get("visited", {})
	var pos := board.position_of(c)
	visited[pos] = true
	var over_hole := false  # survole un trou (sa vraie case reste la dernière case solide)
	var flying_pos := pos
	for i in range(1, distance + 1):
		var next := flying_pos + dir
		var remaining := distance - i + 1
		var occupant := board.occupant_at(next)
		if stop_before != null and occupant == stop_before:
			break
		var blocker := _forced_step_blocker(flying_pos if not over_hole else pos, next, dir, c)
		if blocker != "":
			_emit("collision", {"actor": c.id, "at": next, "reason": blocker})
			_collide(c, occupant, next if blocker == "obstacle" else Vector2i(-1, -1), remaining, bonus)
			result.collision = true
			break
		var cell := board.cell(next)
		if cell.is_hole():
			if fly and i < distance:
				over_hole = true
				flying_pos = next
				continue
			result.fell = true
			result.path.append(next)
			result.moved = i
			_fall_into_hole(c, pos, next)
			break
		var from := pos
		board.place(c, next)
		_refresh_stuck()
		pos = next
		flying_pos = next
		over_hole = false
		result.path.append(next)
		result.moved = i
		_emit("forced_moved", {"actor": c.id, "from": from, "to": next})
		var drop := board.height_fall_damage(from, next)
		if drop > 0:
			resolve_hit(null, c, [{"element": "physique", "value": drop}], ORIGIN_HEIGHT_FALL, false, {"no_reaction": true})
			if not c.alive:
				break
		if board.is_immediate_move(next):
			if visited.has(next):
				break  # boucle de tapis roulant : on s'arrête là
			visited[next] = true
			_apply_arrow(c, visited)
			break
		visited[next] = true
	# Il survolait un trou et s'est arrêté au-dessus (collision, lanceur atteint) : il chute.
	if over_hole and c.alive and board.is_on_board(c):
		result.fell = true
		result.path.append(flying_pos)
		_fall_into_hole(c, pos, flying_pos)
	return result


## Ce qui arrête un déplacement forcé de `from` vers `to` : "" si rien, sinon la raison.
func _forced_step_blocker(from: Vector2i, to: Vector2i, dir: Vector2i, mover: Combatant) -> String:
	var cell := board.cell(to)
	if cell == null:
		return "bord"
	if cell.is_obstacle():
		return "obstacle"
	var occupant := board.occupant_at(to)
	if occupant != null and occupant != mover:
		return "personnage"
	if not cell.allows_entry(dir):
		return "sens_interdit"
	if not cell.is_hole() and board.is_height_wall(from, to):
		return "hauteur"
	return ""


## La flèche sous `c` le déplace d'1 case dans son sens (collision 3 si bloqué, une seule fois).
func _apply_arrow(c: Combatant, visited: Dictionary) -> void:
	var p := board.position_of(c)
	var dir := board.immediate_move_dir(p)
	if dir == Vector2i.ZERO:
		return
	visited[p] = true
	_emit("immediate_move", {"actor": c.id, "at": p, "dir": dir})
	forced_move(c, dir, 1, {"visited": visited})


## Collision (GDD §9) : 3 + (R - 1) + bonus, physique, origine collision, sans attaquant.
## Le poussé la subit, et aussi le personnage ou l'obstacle destructible qui le bloque.
func _collide(c: Combatant, other: Combatant, obstacle_pos: Vector2i, remaining: int, bonus: int) -> void:
	var dmg := maxi(0, data.setting("collision_base") + remaining - 1 + bonus)
	resolve_hit(null, c, [{"element": "physique", "value": dmg}], ORIGIN_COLLISION, false, {"pushed": true})
	if other != null and other.alive:
		resolve_hit(null, other, [{"element": "physique", "value": dmg}], ORIGIN_COLLISION, false)
	elif obstacle_pos != Vector2i(-1, -1):
		damage_obstacle(obstacle_pos, dmg)
	_end_turn_if_dead(c)


## Dégâts à un obstacle destructible. À 0 PV, il est détruit et la case devient du sol (défaut).
func damage_obstacle(p: Vector2i, amount: int) -> void:
	var cell := board.cell(p) if board != null else null
	if cell == null or not cell.is_destructible() or amount <= 0:
		return
	cell.obstacle_hp = maxi(0, cell.obstacle_hp - amount)
	_emit("obstacle_damaged", {"at": p, "value": amount, "hp": cell.obstacle_hp})
	if cell.obstacle_hp == 0:
		cell.kind = BoardCell.FLOOR
		_emit("obstacle_destroyed", {"at": p})


## Chute dans un trou (GDD §9) : 10 dégâts physiques, origine chute, sans réaction ; s'il survit,
## il quitte le plateau et réapparaîtra au début de son tour sur `last_cell`.
func _fall_into_hole(c: Combatant, last_cell: Vector2i, hole: Vector2i) -> void:
	_emit("fell", {"actor": c.id, "at": hole})
	board.remove(c)
	_refresh_stuck()
	resolve_hit(null, c, [{"element": "physique", "value": data.setting("chute_trou_degats")}], ORIGIN_FALL, false, {"no_reaction": true})
	if c.alive:
		_fallen[c] = last_cell
	_end_turn_if_dead(c)


## Est-il tombé dans un trou (hors du plateau jusqu'à son prochain tour) ?
func is_fallen(c: Combatant) -> bool:
	return _fallen.has(c)


## Réapparition (GDD §9) : sur sa dernière case ; occupée : la case libre la plus proche, choisie par le jeu.
func _reappear(c: Combatant) -> void:
	var p: Vector2i = _fallen[c]
	_fallen.erase(c)
	var spot := board.nearest_free_cell(p)
	if spot == Vector2i(-1, -1):
		return
	board.place(c, spot)
	_emit("reappeared", {"actor": c.id, "at": spot})


# --- Coincé (GDD §10) ---

func is_stuck(c: Combatant) -> bool:
	return c.stuck_source != null


## Pose Coincé sur `target`, tenu par `source` : seulement si la source est un ennemi adjacent
## (4 directions). Remplace un Coincé précédent. Renvoie false si rien n'est posé.
func apply_stuck(target: Combatant, source: Combatant) -> bool:
	if board == null or source == null or not target.alive or not source.alive:
		return false
	if source.team == target.team or not board.is_on_board(target) or not board.is_on_board(source):
		return false
	if Board.distance(board.position_of(target), board.position_of(source)) != 1:
		return false
	target.stuck_source = source
	target.stuck_ends_this_turn = target == current_actor()
	_set_status(target, "coince", 1)
	_emit("stuck", {"actor": target.id, "source": source.id})
	return true


## Pour bouger quand on est Coincé : défausser une carte ATTAQUE de sa main (gratuit). L'Input Layer
## l'appelle après la demande de choix (« Retour » : ne rien appeler).
## `who` : le personnage à libérer (par défaut `actor`). Le Renégat peut libérer son épée volante avec une
## ATTAQUE de sa main, pendant son tour comme pendant celui de l'épée.
func free_from_stuck(actor: Combatant, card_uid: int, who: Combatant = null) -> Dictionary:
	if who == null:
		who = actor
	if who != actor and who != actor.linked:
		return _fail("on ne peut libérer que soi-même (ou son épée volante)")
	if not is_stuck(who):
		return _fail("pas coincé")
	# La carte vient de la main de `actor` ; l'épée volante (sans main) utilise celle du Renégat.
	var holder := actor
	var card := find_in_hand(actor, card_uid)
	if card == null and actor.linked != null and actor.invulnerable:
		holder = actor.linked
		card = find_in_hand(holder, card_uid)
	if card == null or not card.def.is_attack():
		return _fail("il faut défausser une carte ATTAQUE de sa main")
	holder.hand.erase(card)
	holder.discard_pile.append(card)
	_emit("card_discarded", {"actor": holder.id, "card": card.def.id, "reason": "coince"})
	_clear_stuck(who, "defausse_attaque")
	return {"ok": true}


func _clear_stuck(c: Combatant, reason: String) -> void:
	if c.stuck_source == null:
		return
	c.stuck_source = null
	c.stuck_ends_this_turn = false
	_set_status(c, "coince", 0)
	_emit("stuck_ended", {"actor": c.id, "reason": reason})


## Coincé disparaît dès que la source n'est plus adjacente : elle bouge, meurt ou chute (GDD §10).
func _refresh_stuck() -> void:
	if board == null:
		return
	var everyone: Array[Combatant] = turn_order.duplicate()
	for c in board._positions.keys():
		if not everyone.has(c):
			everyone.append(c)
	for c in everyone:
		var src := c.stuck_source
		if src == null:
			continue
		if not src.alive or not c.alive or not board.is_on_board(src) or not board.is_on_board(c) \
				or Board.distance(board.position_of(src), board.position_of(c)) != 1:
			_clear_stuck(c, "source_plus_adjacente")


# --- Déplacements spéciaux (GDD §6, §9) ---

## Téléportation (Pirouette, Grand Allegro) : la case doit être libre ; la hauteur est ignorée.
## C'est un déplacement volontaire : Coincé l'empêche. Une flèche d'arrivée agit (en_entrant).
func teleport(c: Combatant, to: Vector2i) -> Dictionary:
	if board == null or not board.is_on_board(c):
		return _fail("pas sur le plateau")
	if is_stuck(c):
		return _fail("coincé")
	if not board.is_free(to):
		return _fail("case d'arrivée pas libre")
	var from := board.position_of(c)
	board.place(c, to)
	_emit("teleported", {"actor": c.id, "from": from, "to": to})
	_refresh_stuck()
	if board.is_immediate_move(to):
		_apply_arrow(c, {})
	return {"ok": true}


## Grand Allegro : les cases de la zone entre `from` et l'arrivée `to` (dessin pour un saut vers le haut,
## décalages relatifs à l'arrivée). Le lanceur n'est pas touché. À calculer avant le saut.
func jump_zone(from: Vector2i, to: Vector2i, offsets: Array[Vector2i], melee := true) -> Array[Vector2i]:
	if board == null:
		return []
	return board.zone_cells(from, to, offsets, false, melee, true)


## Charge : avance jusqu'à `max_steps` cases en ligne droite dans `dir`, en s'arrêtant devant un obstacle,
## un personnage, un trou, une paroi trop haute ou un sens interdit (descendre fait les dégâts habituels ;
## une flèche arrête la charge et la déplace). Déplacement volontaire (Coincé l'empêche).
## Renvoie {ok, moved, front} : `front` = la case juste devant à l'arrivée (celle qui subit les dégâts).
func charge(c: Combatant, dir: Vector2i, max_steps: int) -> Dictionary:
	if board == null or not board.is_on_board(c):
		return _fail("pas sur le plateau")
	if is_stuck(c):
		return _fail("coincé")
	if absi(dir.x) + absi(dir.y) != 1:
		return _fail("direction invalide")
	var moved := 0
	var pos := board.position_of(c)
	while moved < max_steps:
		var next := pos + dir
		if not board.can_step(pos, next):
			break
		board.place(c, next)
		_emit("moved", {"actor": c.id, "from": pos, "to": next})
		_refresh_stuck()
		var fall := board.height_fall_damage(pos, next)
		pos = next
		moved += 1
		if fall > 0:
			resolve_hit(null, c, [{"element": "physique", "value": fall}], ORIGIN_HEIGHT_FALL, false, {"no_reaction": true})
			if not c.alive:
				break
		if board.is_immediate_move(pos):
			_apply_arrow(c, {})
			break
	var front := (board.position_of(c) + dir) if board.is_on_board(c) else Vector2i(-1, -1)
	return {"ok": true, "moved": moved, "front": front}


## Trajet qui traverse (Récit des Tempêtes, Sprint Électrique, Tango) : `path` = les cases après le départ,
## en 4 directions, tracées par le joueur. On traverse les personnages et les obstacles destructibles,
## jamais un mur, un obstacle indestructible ni un trou (sauf `fly_over_holes`, Ailes de Vampire) ;
## la dernière case doit être libre. Hauteurs et sens uniques comme une marche. `exact` : longueur imposée.
## Renvoie "" si le trajet est valable, sinon la raison.
func traversal_problem(c: Combatant, path: Array[Vector2i], max_len: int, exact := false, fly_over_holes := false) -> String:
	if board == null or not board.is_on_board(c):
		return "pas sur le plateau"
	if is_stuck(c):
		return "coincé"
	if path.is_empty():
		return "trajet vide"
	if path.size() > max_len or (exact and path.size() != max_len):
		return "trajet de %d cases au lieu de %s%d" % [path.size(), "" if exact else "au plus ", max_len]
	var pos := board.position_of(c)
	for i in path.size():
		var next := path[i]
		var cell := board.cell(next)
		if Board.distance(pos, next) != 1 or cell == null:
			return "case %s : pas voisine" % next
		if cell.kind == BoardCell.WALL:
			return "case %s : mur" % next
		if cell.is_hole() and not (fly_over_holes and i < path.size() - 1):
			return "case %s : trou" % next
		if not cell.allows_entry(next - pos):
			return "case %s : sens interdit" % next
		if board.is_height_wall(pos, next):
			return "case %s : trop haute" % next
		pos = next
	if not board.is_free(path[-1]) and board.occupant_at(path[-1]) != c:
		return "la case d'arrivée doit être libre"
	return ""


## Fait le trajet qui traverse. `on_pass` (facultatif) est appelé à chaque passage sur une case occupée
## par une entité, avec (case, personnage ou null, obstacle : bool) : c'est là que la carte frappe,
## un jet par passage. Une flèche sur le trajet l'arrête et déplace le personnage (comme une marche).
func traverse(c: Combatant, path: Array[Vector2i], max_len: int, exact := false, fly_over_holes := false,
		on_pass: Callable = Callable()) -> Dictionary:
	var problem := traversal_problem(c, path, max_len, exact, fly_over_holes)
	if problem != "":
		return _fail(problem)
	var start := board.position_of(c)
	board.remove(c)
	var pos := start
	var stopped_on_arrow := false
	var last := start
	for i in path.size():
		var next := path[i]
		var occupant := board.occupant_at(next)
		var cell := board.cell(next)
		_emit("moved", {"actor": c.id, "from": pos, "to": next, "traversal": true})
		var fall := 0 if cell.is_hole() else board.height_fall_damage(last, next)
		if not cell.is_hole():
			last = next
		pos = next
		if fall > 0:
			resolve_hit(null, c, [{"element": "physique", "value": fall}], ORIGIN_HEIGHT_FALL, false, {"no_reaction": true})
			if not c.alive:
				return {"ok": true, "stopped_on_arrow": false}
		if on_pass.is_valid() and (occupant != null or cell.is_destructible()):
			on_pass.call(next, occupant, occupant == null)
		if board.is_immediate_move(next) and occupant == null and board.is_free(next):
			stopped_on_arrow = i < path.size() - 1
			board.place(c, next)
			_refresh_stuck()
			_apply_arrow(c, {})
			return {"ok": true, "stopped_on_arrow": stopped_on_arrow}
	board.place(c, path[-1])
	_refresh_stuck()
	return {"ok": true, "stopped_on_arrow": false}


## Harpon : attire la cible de `distance` cases, puis Coincé si elle arrive adjacente au lanceur.
func harpoon(source: Combatant, target: Combatant, distance: int) -> Dictionary:
	var r := pull(source, target, distance)
	if target.alive and board.is_on_board(target) and board.is_on_board(source):
		r["stuck"] = apply_stuck(target, source)
	return r


## L'attaque de `def` est-elle au corps à corps ? (type de la carte, ou celui de l'arme pour « ARME »)
func is_melee_attack(actor: Combatant, def: CardDef) -> bool:
	var t := def.range_type
	if t == "ARME" or t == "":
		t = actor.weapon.range_type if actor.weapon != null else "cac"
	return t == "cac"


## Les décalages de zone de `def` (GDD §3) : ceux de la carte, ou ceux de l'arme pour « ARME ».
func zone_offsets_for(actor: Combatant, def: CardDef) -> Array[Vector2i]:
	if def.zone_mode == "AUCUNE":
		return []
	if def.zone_mode == "ARME":
		return actor.weapon.zone_offsets if actor.weapon != null else []
	return def.zone_offsets


## Les cases touchées par `def` jouée par `actor` sur la case `target_cell` (case ciblée et zone).
## Carte « soi » : la zone est autour du lanceur. Vide s'il n'y a pas de plateau.
func zone_cells_for(actor: Combatant, def: CardDef, target_cell: Vector2i) -> Array[Vector2i]:
	if board == null or not board.is_on_board(actor):
		return []
	var from := board.position_of(actor)
	var self_zone := def.target == "soi"
	var center := from if self_zone else target_cell
	return board.zone_cells(from, center, zone_offsets_for(actor, def), not self_zone,
			is_melee_attack(actor, def), def.effects.has("exclut_lanceur"))


func _end_turn_if_dead(actor: Combatant) -> void:
	# Mort pendant son propre tour (ex. Rouleau, renvoi d'une réaction) : le tour s'arrête.
	if state == State.RUNNING and not actor.alive and actor == current_actor():
		_bonus_slash_actor = null
		_optional_push = {}
		_finish_turn(actor)
		_begin_next_turn()


# ---------------------------------------------------------------------------
# Demandes de confirmation (GDD §2, §6, §7)
# ---------------------------------------------------------------------------

## Renvoie la demande de choix à poser avant de jouer cette carte, ou {} si aucune.
func confirmation_needed(actor: Combatant, card: CardInstance, target: Combatant) -> Dictionary:
	var def := card.def
	if def.is_reaction() and actor.armed_reaction != null:
		return {"kind": "remplacer_reaction", "actor": actor.id, "card": def.id, "timeout": 0,
			"message": "Jouer cette réaction défaussera %s." % actor.armed_reaction.def.display_name,
			"options": ["Jouer", "Retour"]}
	match self_kill_risk(actor, def, target):
		"certain":
			return {"kind": "carte_mortelle", "actor": actor.id, "card": def.id, "timeout": 0,
				"message": "Cette carte vous tuera.", "options": ["Jouer quand même", "Retour"]}
		"possible":
			return {"kind": "carte_mortelle", "actor": actor.id, "card": def.id, "timeout": 0,
				"message": "Cette carte vous tuera peut-être...", "options": ["Jouer quand même", "Retour"]}
	return {}


## Risque que la carte tue son lanceur par les dégâts qu'elle lui inflige (Rouleau des Profondeurs) :
## "certain" (même le meilleur jet tue), "possible" (un jet pourrait tuer) ou "".
## Calculé sans lancer de dé. Une réaction de la cible qui pourrait annuler le coup rend la mort incertaine.
func self_kill_risk(actor: Combatant, def: CardDef, target: Combatant) -> String:
	if not def.has_effect("degats_soi:") or not def.has_damage or target == null:
		return ""
	var effect: String = Array(def.effects).filter(func(e): return e.begins_with("degats_soi:"))[0]
	var bits := effect.split(":")
	var percent := int(bits[1].split("%")[0])
	var self_mult := float(actor.damage_taken_mult.get(bits[2], 1.0))
	var origin := ORIGIN_ATTACK if def.is_attack() else ORIGIN_CARD_EFFECT
	var losses: Array[int] = []
	for extreme in ["min", "max"]:
		var total := 0
		for spec in card_damage_specs(actor, def):
			var v: int = maxi(0, spec[extreme] + spec.add + (actor.status("rage") if def.is_attack() else 0))
			total += _apply_mults(actor, target, spec.element, v)
		if def.is_attack():
			for element in actor.turn_bonus_damage:
				total += _apply_mults(actor, target, element, actor.turn_bonus_damage[element])
		var backlash := ceili(total * percent / 100.0)
		var per_hit := 0 if self_mult == 0.0 else ceili(backlash * self_mult - 0.000001)
		losses.append(maxi(0, per_hit * def.hits - actor.block))
	var may_be_cancelled := target.armed_reaction != null and target.armed_reaction.def.has_effect("annule_coup") \
		and _reaction_triggers(target, actor, origin)
	if losses[0] >= actor.hp and not may_be_cancelled:
		return "certain"
	if losses[1] >= actor.hp:
		return "possible"
	return ""


func _apply_mults(source: Combatant, target: Combatant, element: String, value: int) -> int:
	var mult := float(source.damage_dealt_mult.get(element, 1.0)) * float(target.damage_taken_mult.get(element, 1.0))
	return 0 if mult == 0.0 else ceili(value * mult - 0.000001)


# ---------------------------------------------------------------------------
# Slash bonus des Dagues de Rituel (GDD §8)
# ---------------------------------------------------------------------------

func _open_bonus_slash(actor: Combatant, def: CardDef) -> void:
	if state != State.RUNNING or not actor.alive or not (def.is_attack() and def.uses_weapon_damage):
		return
	if actor.passive("slash_bonus_defausse_reaction:") <= 0:
		return
	_bonus_slash_actor = actor
	var options := bonus_slash_options(actor)
	if not options.is_empty():
		_emit("choice_offered", {"kind": "slash_bonus", "actor": actor.id, "timeout": 0,
			"cards": options.map(func(c): return c.def.id)})


## Réactions de la main utilisables pour le Slash bonus. Vide si l'occasion est passée.
func bonus_slash_options(actor: Combatant) -> Array:
	if _bonus_slash_actor != actor or actor != current_actor() or actor.disarmed_active:
		return []
	return actor.hand.filter(func(c): return c.def.is_reaction())


## Défausse une Réaction de la main pour un Slash bonus (0 PA), juste après une attaque avec les Dagues.
## La cible peut être différente de celle de l'attaque (la portée s'appliquera en Phase 2).
func bonus_slash(actor: Combatant, reaction_uid: int, target: Combatant) -> Dictionary:
	if state != State.RUNNING or actor != current_actor():
		return _fail("ce n'est pas le tour de ce personnage")
	var card := find_in_hand(actor, reaction_uid)
	if card == null or not card in bonus_slash_options(actor):
		return _fail("pas de Slash bonus possible maintenant")
	if target == null or not target.alive or not _in_combat(target):
		return _fail("cible invalide")
	_bonus_slash_actor = null  # un seul par attaque
	actor.hand.erase(card)
	_put_away_card(actor, card, "slash_bonus")
	var slash := data.new_card("slash", true)
	_emit("card_played", {"actor": actor.id, "card": "slash", "target": target.id, "bonus": true})
	_resolve_card(actor, slash, target)
	_end_turn_if_dead(actor)
	return {"ok": true}


func _arm_reaction(actor: Combatant, card: CardInstance) -> void:
	# Un seul emplacement : la réaction déjà armée est défaussée (GDD §7).
	if actor.armed_reaction != null:
		var old := actor.armed_reaction
		actor.armed_reaction = null
		_put_away_card(actor, old, "remplacee")
	actor.armed_reaction = card
	_emit("reaction_armed", {"actor": actor.id, "card": card.def.id})


## Range une carte après usage : Perdue, Épuisée ou défaussée (GDD §6).
func _put_away_card(c: Combatant, card: CardInstance, reason: String) -> void:
	if card.def.lost or card.created_in_combat:
		c.deck.erase(card)
		_emit("card_lost", {"actor": c.id, "card": card.def.id, "reason": reason})
	elif card.def.exhausted:
		c.exhausted_pile.append(card)
		_emit("card_exhausted", {"actor": c.id, "card": card.def.id, "reason": reason})
	else:
		c.discard_pile.append(card)
		_emit("card_discarded", {"actor": c.id, "card": card.def.id, "reason": reason})


func _resolve_card(actor: Combatant, card: CardInstance, target: Combatant) -> void:
	var t := target
	_resolve_hits(actor, card.def, func() -> Array[Combatant]: return [t] as Array[Combatant],
		func() -> Array[Vector2i]: return [] as Array[Vector2i], target, false)


## Résout une carte sur ses cibles (GDD §3, §6). `targets_fn` donne, au moment de chaque coup, les
## personnages touchés (un coup touche ce qui se trouve sur ses cases quand il est résolu) ;
## `obstacles_fn` les obstacles destructibles touchés. Un jet par coup, le même pour toute la zone.
## `primary` : la cible de la carte (case ciblée), qui reçoit les gains d'une COMPÉTENCE sans zone.
## `zone_effects` : sur une COMPÉTENCE à zone, les effets vont à chaque personnage de la zone.
## Renvoie {touched: Array[Combatant]} (personnages touchés au moins une fois, coup non annulé).
func _resolve_hits(actor: Combatant, def: CardDef, targets_fn: Callable, obstacles_fn: Callable,
		primary: Combatant, zone_effects: bool, weapon_attack_counted := false) -> Dictionary:
	var origin := ORIGIN_ATTACK if def.is_attack() else ORIGIN_CARD_EFFECT
	var touched: Array[Combatant] = []
	var lost_hp: Array[Combatant] = []
	var weapon_attack := def.is_attack() and def.uses_weapon_damage
	if weapon_attack and not weapon_attack_counted:
		actor.turn_weapon_attack_cards += 1
	var katana := actor.passive("bonus_3e_attaque_meme_entite:")

	# Dégâts : un coup après l'autre, un jet par coup (GDD §6), valable pour toute la zone.
	var hit_count := def.hits
	# Arme du Danseur de Foudre : chaque carte qui utilise l'arme multiplie ses coups (GDD §4).
	if weapon_attack and actor.passive("coups_arme:") > 1:
		hit_count *= actor.passive("coups_arme:")
	if def.has_damage:
		for h in hit_count:
			if state != State.RUNNING:
				break
			var instances := roll_card_instances(actor, def)
			# Goudron Enflammé : +X feu sur chaque coup des ATTAQUES de ce tour, sans Rage (GDD §6).
			if def.is_attack():
				for element in actor.turn_bonus_damage:
					instances.append({"element": element, "roll": -1, "value": actor.turn_bonus_damage[element], "no_rage": true})
			var targets: Array[Combatant] = []
			targets.assign(targets_fn.call())
			for target in targets:
				if not target.alive or state != State.RUNNING:
					continue
				var hit_instances: Array = instances.map(func(i: Dictionary) -> Dictionary: return i.duplicate())
				# Katana des Montagnes : la 3e attaque avec l'arme qui touche la même entité ce tour gagne +X par coup.
				if weapon_attack and katana > 0 and actor.turn_attack_cards_on.get(target.id, 0) == 2:
					_add_physical_bonus(hit_instances, katana)
				var res := resolve_hit(actor, target, hit_instances, origin, true)
				# Morgenstern : si le block de la cible a absorbé des dégâts du coup, elle perd tout son block.
				if weapon_attack and res.blocked > 0 and actor.passive("brise_block_si_absorbe") > 0 and target.alive:
					_set_block(target, 0)
				if not res.cancelled:
					if not touched.has(target):
						touched.append(target)
					if res.hp_lost > 0 and not lost_hp.has(target):
						lost_hp.append(target)
					# Venin : +1 Poison par coup d'attaque qui touche un personnage (GDD §6).
					if def.is_attack() and actor.turn_venom > 0 and target.alive:
						apply_status(target, "poison", actor.turn_venom)
					_self_damage_backlash(actor, def, res.total)
					# Bâton des tempêtes : poussée de la valeur du coup (après multiplicateurs, avant block).
					if weapon_attack and actor.passive("pousse_selon_degats") > 0 and target.alive and board != null:
						push(actor, target, res.total)
			# Obstacles destructibles : ni block ni multiplicateur ; la Rage d'une attaque compte.
			var obstacle_cells: Array[Vector2i] = []
			obstacle_cells.assign(obstacles_fn.call())
			if not obstacle_cells.is_empty():
				var rage := actor.status("rage") if def.is_attack() else 0
				var raw := 0
				for inst in instances:
					raw += maxi(0, inst.value + (0 if inst.get("no_rage", false) else rage))
				for p in obstacle_cells:
					damage_obstacle(p, raw)
			# Vampirisme, Potion Vampirique : le lanceur gagne la valeur du jet, quoi qu'il arrive.
			if def.has_effect("soin_lanceur:valeur_du_jet"):
				heal(actor, instances[0].roll)

	if state != State.RUNNING:
		return {"touched": touched}
	if weapon_attack:
		for t in touched:
			actor.turn_attack_cards_on[t.id] = actor.turn_attack_cards_on.get(t.id, 0) + 1
	# Espadon des Glaces Éternelles : +1 block de glace par carte d'attaque avec l'arme, même annulée.
	var espadon := actor.passive("gain_block_glace_par_carte_attaque_arme:")
	if weapon_attack and espadon > 0 and not weapon_attack_counted:
		gain_block(actor, espadon, true)

	# Qui reçoit les effets : sur une ATTAQUE, les états vont aux personnages touchés ;
	# sur une COMPÉTENCE, à sa cible (ou à chaque personnage de sa zone).
	var receivers: Array[Combatant] = []
	if def.is_attack():
		receivers = touched
	elif zone_effects:
		receivers.assign(targets_fn.call())
	elif primary != null:
		receivers = [primary] as Array[Combatant]
	# Les gains (block, PM, PA, soin) : au lanceur sur une ATTAQUE (Poing de Crystal), sinon aux receveurs.
	var gainers: Array[Combatant] = ([actor] as Array[Combatant]) if def.is_attack() else receivers
	for e in def.effects:
		var bits := e.split(":")
		match bits[0]:
			"gain_block":
				for g in gainers:
					gain_block(g, int(bits[1]), false)
			"gain_block_glace":
				for g in gainers:
					gain_block(g, int(bits[1]), true)
			"gain_pm":
				for g in gainers:
					_set_pm(g, g.pm + int(bits[1]))
			"gain_pa":
				for g in gainers:
					_set_pa(g, g.pa + int(bits[1]))
			"soin":
				for g in gainers:
					heal(g, int(bits[1]))
			"etat":
				# Harpon : Coincé est posé après l'attraction (_resolve_on_board).
				if bits[1] == "coince" and def.has_effect("attraction:"):
					continue
				for r in receivers:
					_apply_card_status(actor, r, bits[1], int(bits[2]) if bits.size() > 2 else 1)
			"etat_lanceur":
				apply_status(actor, bits[1], int(bits[2]) if bits.size() > 2 else 1)
			"etat_si_pv_perdus":
				for r in lost_hp:
					apply_status(r, bits[1], int(bits[2]))
			"si_touche_personnage":
				# Larcin : +10 or au lanceur si le coup touche un personnage.
				if not touched.is_empty() and bits[1] == "gain_or":
					actor.gold += int(bits[2])
					_emit("gold_changed", {"actor": actor.id, "value": actor.gold})
			"vol_or_cible":
				for t in touched:
					if t.gold > 0:
						t.gold = maxi(0, t.gold - int(bits[1]))
						_emit("gold_changed", {"actor": t.id, "value": t.gold})
			"etat_tous_champions":
				# Cri de Guerre : tous les Champions en vie, lanceur compris.
				var group: Array[Combatant] = actor.shared_hp.alive_members() if actor.shared_hp != null else [actor] as Array[Combatant]
				for m in group:
					apply_status(m, bits[1], int(bits[2]))
			"soin_pv_partages":
				# Cri de Courage : la réserve commune, sans dépasser son maximum.
				if actor.shared_hp != null:
					heal_shared(actor.shared_hp, int(bits[1]))
			"fin_tour_si_epee_adjacente":
				# Protège ! : à la fin du tour, si l'épée est adjacente.
				if bits[1] == "gain_block":
					actor.turn_end_effects.append({"kind": "block_si_lie_adjacent", "value": int(bits[2])})
			"ce_tour":
				if bits[1] == "etat_par_coup_attaques" and bits[2] == "poison":
					actor.turn_venom += int(bits[3])
				elif bits[1] == "bonus_par_coup_attaques":
					actor.turn_bonus_damage[bits[3]] = actor.turn_bonus_damage.get(bits[3], 0) + int(bits[2])
	# Effets de fin de carte.
	for e in def.effects:
		var bits := e.split(":")
		if bits[0] != "fin_carte":
			continue
		if bits[1] == "pioche":
			draw_cards(actor, int(bits[2]))
		elif bits[1] == "etat":
			var amount := int(bits[3]) if bits.size() > 3 and bits[3].is_valid_int() else 1
			for t in touched:
				_apply_card_status(actor, t, bits[2], amount)
	return {"touched": touched}


## Un état posé par une carte : Coincé passe par apply_stuck (source adjacente et ennemie).
func _apply_card_status(actor: Combatant, target: Combatant, status_name: String, amount: int) -> void:
	if status_name == "coince":
		apply_stuck(target, actor)
	else:
		apply_status(target, status_name, amount)


## Rouleau des Profondeurs (GDD §6) : le lanceur subit X % (arrondi au supérieur) de ce que la
## cible a subi avant son block, multiplicateurs et Rage compris. Ce retour ne reçoit ni Rage
## ni multiplicateur infligé ; seuls les multiplicateurs subis du lanceur, son block, puis ses PV.
## Aucune réaction : les dégâts viennent du lanceur lui-même.
func _self_damage_backlash(actor: Combatant, def: CardDef, target_total: int) -> void:
	for e in def.effects:
		var bits := e.split(":")
		if bits[0] != "degats_soi" or not actor.alive:
			continue
		var percent := int(bits[1].split("%")[0])
		var amount := ceili(target_total * percent / 100.0)
		if amount > 0:
			resolve_hit(actor, actor, [{"element": bits[2], "value": amount, "no_rage": true}],
				ORIGIN_CARD_EFFECT, false, {"no_reaction": true})


# ---------------------------------------------------------------------------
# Dégâts (GDD §8)
# ---------------------------------------------------------------------------

## Tire les instances d'un coup de carte : jet + scaling + bonus de la carte.
## Chaque instance : {element, roll, value}. La Rage est ajoutée plus tard, cible par cible.
func roll_card_instances(actor: Combatant, def: CardDef) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spec in card_damage_specs(actor, def):
		var r := rng.roll(spec.min, spec.max)
		result.append({"element": spec.element, "roll": r, "value": r + spec.add})
	return result


## Ce qu'un coup de la carte va tirer, sans lancer de dé : [{element, min, max, add}].
## add = scaling + bonus de la carte. Sert au tirage et aux prévisions (confirmations).
func card_damage_specs(actor: Combatant, def: CardDef) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if def.uses_weapon_damage:
		var comps := actor.weapon.components()
		# Bonus de carte et scaling en plus (Focus +4, Violence! FOR ×2) : même type de dégâts que
		# l'arme (GDD §8) : sur la composante physique, ou sur l'élément d'une arme purement magique.
		var bonus_index := 0
		for i in comps.size():
			if comps[i].physical:
				bonus_index = i
				break
		for i in comps.size():
			var comp: Dictionary = comps[i]
			var add := 0
			if comp.physical and def.uses_weapon_scaling:
				add += _scaling_total(actor, actor.weapon.scaling)
			if i == bonus_index:
				add += def.damage_bonus + _scaling_total(actor, def.extra_scaling)
			result.append({"element": comp.element, "min": comp.min, "max": comp.max, "add": add})
		if def.extra_element != "":
			result.append({"element": def.extra_element, "min": def.extra_min, "max": def.extra_max, "add": 0})
	else:
		result.append({"element": def.own_element, "min": def.own_min, "max": def.own_max, "add": _scaling_total(actor, def.extra_scaling)})
	return result


## Ajoute un bonus physique « comme un bonus de carte » : sur la composante physique, sinon en plus.
func _add_physical_bonus(instances: Array, amount: int) -> void:
	for inst in instances:
		if inst.element == "physique" and not inst.get("no_rage", false):
			inst.value += amount
			return
	instances.append({"element": "physique", "roll": -1, "value": amount, "no_rage": true})


func _scaling_total(actor: Combatant, scaling: Dictionary) -> int:
	var total := 0
	for stat_name in scaling:
		total += actor.stat(stat_name) * int(scaling[stat_name])
	return total


## Résout un coup sur une cible. instances : [{element, value}] (valeur avant Rage).
## Ordre (GDD §8) : + Rage -> plancher 0 -> multiplicateurs -> réaction -> block -> PV.
## options : ignore_block (états), status (nom de l'état à l'origine).
func resolve_hit(source: Combatant, target: Combatant, instances: Array, origin: String,
		from_card: bool, options: Dictionary = {}) -> Dictionary:
	var result := {"cancelled": false, "total": 0, "blocked": 0, "hp_lost": 0, "killed": false, "lines": []}
	if not target.alive:
		return result
	# Épée volante : ne subit jamais de dégâts (une attaque peut la viser, la pousser, la Coincer).
	if target.invulnerable:
		_emit("hit_resolved", {"source": _id(source), "target": target.id, "origin": origin, "cancelled": false,
			"lines": [], "total": 0, "blocked": 0, "hp_lost": 0, "immune": true})
		return result
	var rage := source.status("rage") if source != null and origin == ORIGIN_ATTACK else 0
	var total := 0
	var ice_before_mult := 0
	for inst in instances:
		var element: String = inst.element
		var v: int = inst.value + (0 if inst.get("no_rage", false) else rage)
		v = maxi(0, v)
		if element == "glace":
			ice_before_mult += v
		var mult := 1.0
		# Multiplicateurs de l'attaquant : seulement sur les dégâts de ses cartes.
		if from_card and source != null:
			mult *= float(source.damage_dealt_mult.get(element, 1.0))
		mult *= float(target.damage_taken_mult.get(element, 1.0))
		var final_value := 0 if mult == 0.0 else ceili(v * mult - 0.000001)
		total += final_value
		result.lines.append({"element": element, "before_mult": v, "value": final_value, "roll": inst.get("roll", -1)})
	result.total = total

	# Réaction (avant le block). Une réaction annule le coup entier.
	if target.armed_reaction != null and not options.get("no_reaction", false) \
			and _reaction_triggers(target, source, origin, options.get("pushed", false)):
		result.cancelled = _trigger_reaction(target, source, total)
	if result.cancelled:
		_emit("hit_resolved", {"source": _id(source), "target": target.id, "origin": origin, "cancelled": true, "lines": result.lines})
		return result

	# Brûlure : baisse de la glace subie, lue avant les multiplicateurs (GDD §10).
	if ice_before_mult > 0 and target.status("brulure") > 0:
		_set_status(target, "brulure", maxi(0, target.status("brulure") - ice_before_mult))

	var blocked := 0
	if not options.get("ignore_block", false):
		blocked = mini(target.block, total)
	result.blocked = blocked
	result.hp_lost = total - blocked
	_emit("hit_resolved", {
		"source": _id(source), "target": target.id, "origin": origin, "cancelled": false,
		"status": options.get("status", ""), "lines": result.lines, "total": total,
		"blocked": blocked, "hp_lost": result.hp_lost,
	})
	if blocked > 0:
		_set_block(target, target.block - blocked)
	if result.hp_lost > 0:
		lose_hp(target, result.hp_lost)
	result.killed = not target.alive
	# Double Lame de Foudre : votre carte tue une entité -> piochez 1 carte (GDD §8).
	if result.killed and from_card and source != null and source.alive and state == State.RUNNING:
		var draw := source.passive("pioche_par_entite_tuee:")
		if draw > 0:
			draw_cards(source, draw)
	return result


## Perte directe de PV : ni block, ni multiplicateur, ni réaction (GDD §6).
func lose_hp(c: Combatant, amount: int) -> void:
	if amount <= 0 or not c.alive or c.invulnerable:
		return
	if c.shared_hp != null:
		_lose_shared_hp(c, amount)
		return
	c.hp = maxi(0, c.hp - amount)
	_hp_lost_this_turn = true
	_emit("hp_changed", {"actor": c.id, "value": c.hp, "delta": -amount})
	if c.hp == 0:
		_on_death(c)


func heal(c: Combatant, amount: int) -> void:
	if amount <= 0 or not c.alive or c.invulnerable:
		return
	if c.shared_hp != null:
		heal_shared(c.shared_hp, amount)
		return
	var new_hp := mini(c.hp_max, c.hp + amount)
	if new_hp != c.hp:
		var delta := new_hp - c.hp
		c.hp = new_hp
		_emit("hp_changed", {"actor": c.id, "value": c.hp, "delta": delta})


# --- Boss à plusieurs corps (GDD §4) ---

## Perte de PV sur la réserve commune ; puis, tant que la réserve est sous le nombre de Champions en vie,
## le dernier Champion à avoir subi des dégâts meurt.
func _lose_shared_hp(c: Combatant, amount: int) -> void:
	var pool := c.shared_hp
	pool.hp = maxi(0, pool.hp - amount)
	pool.note_damage(c)
	_hp_lost_this_turn = true
	_sync_shared_hp(pool)
	_emit("hp_changed", {"actor": c.id, "value": pool.hp, "delta": -amount, "shared": true})
	_check_shared_deaths(pool)


func heal_shared(pool: SharedHp, amount: int) -> void:
	var new_hp := mini(pool.hp_max, pool.hp + amount)
	if new_hp == pool.hp:
		return
	var delta := new_hp - pool.hp
	pool.hp = new_hp
	_sync_shared_hp(pool)
	_emit("hp_changed", {"actor": pool.members[0].id, "value": pool.hp, "delta": delta, "shared": true})


func _sync_shared_hp(pool: SharedHp) -> void:
	for m in pool.members:
		if m.alive:
			m.hp = pool.hp


func _check_shared_deaths(pool: SharedHp) -> void:
	var guard := 0
	while state == State.RUNNING and pool.hp < pool.alive_members().size() and guard < 20:
		guard += 1
		var victim: Combatant = null
		for i in range(pool.damage_order.size() - 1, -1, -1):
			if pool.damage_order[i].alive:
				victim = pool.damage_order[i]
				break
		if victim == null:
			victim = pool.alive_members()[0]
		_emit("shared_hp_death", {"actor": victim.id, "pool": pool.hp})
		victim.hp = 0
		_on_death(victim)


## Mort directe (Rune de Ténèbres) : sans toucher à une réserve commune ; rien sur l'épée volante.
func kill(c: Combatant) -> void:
	if not c.alive or c.invulnerable:
		return
	c.hp = 0
	_emit("hp_changed", {"actor": c.id, "value": 0, "delta": 0})
	_on_death(c)
	if c.shared_hp != null:
		_check_shared_deaths(c.shared_hp)


## Le boss est vaincu : le corps principal est mort, ou, avec une réserve commune, tous les Champions.
func _boss_defeated() -> bool:
	if boss.shared_hp != null:
		return boss.shared_hp.alive_members().is_empty()
	return not boss.alive


## Gain de block. Le block de glace baisse la Brûlure au moment où il est gagné (GDD §10).
func gain_block(c: Combatant, amount: int, ice: bool) -> void:
	if amount <= 0 or not c.alive:
		return
	_set_block(c, c.block + amount)
	if ice and c.status("brulure") > 0:
		_set_status(c, "brulure", maxi(0, c.status("brulure") - amount))


## Pose un état (GDD §10). Poison, Brûlure et Rage s'additionnent ; Désarmé : max 1.
func apply_status(c: Combatant, status_name: String, amount: int) -> void:
	if not c.alive:
		return
	# Épée volante : seulement la Rage (rien qui ferait perdre des PV).
	if c.invulnerable and status_name != "rage":
		return
	if status_name == "desarme":
		if not c.disarmed_pending:
			c.disarmed_pending = true
			_emit("status_applied", {"actor": c.id, "status": "desarme"})
		return
	_set_status(c, status_name, c.status(status_name) + amount)


func _on_death(c: Combatant) -> void:
	if c.invulnerable or not c.alive:
		return
	c.alive = false
	c.armed_reaction = null
	var death_pos := Vector2i(-1, -1)
	if board != null:
		if board.is_on_board(c):
			death_pos = board.position_of(c)
		board.remove(c)
	_refresh_stuck()
	_emit("died", {"actor": c.id})
	if c.is_minion:
		_minion_death_effects(c, death_pos)
	# Le Renégat mort : l'épée volante disparaît avec lui.
	if c.linked != null and c.linked.invulnerable and c.linked.alive:
		var sword := c.linked
		sword.alive = false
		if board != null:
			board.remove(sword)
		_emit("disappeared", {"actor": sword.id})
	if c in boss_bodies and _boss_defeated():
		_end_combat(State.VICTORY)
	elif heroes.all(func(h): return not h.alive):
		_end_combat(State.DEFEAT)


# ---------------------------------------------------------------------------
# Minions et invocations (GDD §4)
# ---------------------------------------------------------------------------

## Fait apparaître un minion de `type` (par défaut celui de l'invocateur) sur `cell`. Il joue juste après
## son invocateur et ses invocations précédentes, dans leur ordre d'arrivée. Renvoie null si impossible.
func summon_minion(summoner: Combatant, cell: Vector2i, type := "") -> Combatant:
	if type == "":
		type = summoner.summon_type
	if board == null or not board.is_free(cell) or not data.minions.has(type):
		return null
	var number := 1
	for other in minions:
		if other.minion_type == type:
			number += 1
	var m := data.make_minion(type, number)
	m.team = summoner.team
	m.summoner = summoner
	minions.append(m)
	board.place(m, cell)
	var at := turn_order.find(summoner) + 1
	while at < turn_order.size() and turn_order[at].summoner == summoner:
		at += 1
	turn_order.insert(at, m)
	if at <= _turn_index:
		_turn_index += 1
	_emit("summoned", {"actor": m.id, "name": m.display_name, "summoner": summoner.id, "cell": cell, "order_index": at})
	return m


## Pourquoi le minion `m` ne peut pas attaquer la case `cell` ("" : il peut). Dynamo Musicale (attaque
## de type « aucun ») : son action n'a pas de cible, la case est ignorée.
func minion_attack_problem(m: Combatant, cell: Vector2i) -> String:
	if state != State.RUNNING:
		return "le combat n'est pas en cours"
	if m != current_actor():
		return "ce n'est pas le tour de ce personnage"
	if not m.is_minion:
		return "pas un minion"
	if board == null or not board.is_on_board(m):
		return "pas sur le plateau"
	if m.pa < 1:
		return "pas assez de PA"
	if m.attack_type == "aucun":
		return ""
	var problem := board.targeting_problem(board.position_of(m), cell, m.attack_range_min, m.attack_range_max,
		m.attack_type == "distance")
	if problem != "":
		return problem
	if board.occupant_at(cell) == null and not board.cell(cell).is_destructible():
		return "il faut viser une entité"
	return ""


## L'attaque fixe d'un minion (1 PA) : dégâts fixes + sa Rage, puis son gimmick.
func minion_attack(m: Combatant, cell: Vector2i) -> Dictionary:
	var problem := minion_attack_problem(m, cell)
	if problem != "":
		return _fail(problem)
	_bonus_slash_actor = null
	_optional_push = {}
	_set_pa(m, m.pa - 1)
	if m.attack_type == "aucun":
		_emit("minion_action", {"actor": m.id})
		_minion_action(m)
		return {"ok": true}
	var target := board.occupant_at(cell)
	_emit("minion_attacked", {"actor": m.id, "cell": cell, "target": _id(target)})
	if target == null:
		damage_obstacle(cell, m.attack_damage + m.status("rage"))
	else:
		var res := resolve_hit(m, target, [{"element": m.attack_element, "value": m.attack_damage, "roll": -1}],
			ORIGIN_ATTACK, false)
		if not res.cancelled and state == State.RUNNING:
			_minion_on_hit(m, target, res)
	_end_turn_if_dead(m)
	return {"ok": true}


# Gimmicks au moment où l'attaque touche (Squelette, Kabris, Gredin).
func _minion_on_hit(m: Combatant, target: Combatant, res: Dictionary) -> void:
	# Dégâts non bloqués : Coincé (Squelette).
	for g in m.gimmicks_with("degats_non_bloques:"):
		if g == "etat:coince" and res.hp_lost > 0 and target.alive:
			apply_stuck(target, m)
	# Dégâts subis, bloqués compris : poussée (Kabris), perte d'or (Gredin).
	for g in m.gimmicks_with("inflige_degats:"):
		if res.total <= 0:
			continue
		var p := g.split(":")
		match p[0]:
			"pousse":
				if target.alive and board.is_on_board(target) and m.alive and board.is_on_board(m):
					push(m, target, int(p[1]))
			"perte_or_cible":
				if target.gold > 0:
					target.gold = maxi(0, target.gold - int(p[1]))
					_emit("gold_changed", {"actor": target.id, "value": target.gold})


# Action sans dégâts (Dynamo Musicale) : effets sur tous ses alliés du plateau, elle comprise.
func _minion_action(m: Combatant) -> void:
	var all_allies := "tous_allies_du_plateau:"
	for g in m.gimmicks:
		var text := g.trim_prefix("action:")
		if not text.begins_with(all_allies):
			continue
		var p := text.substr(all_allies.length()).split(":")
		for ally in turn_order:
			if not ally.alive or ally.team != m.team or not board.is_on_board(ally):
				continue
			match p[0]:
				"gain_pm":
					_set_pm(ally, ally.pm + int(p[1]))
				"etat":
					apply_status(ally, p[1], int(p[2]))


# Effets de mort d'un minion : soin du boss (Squelette), déflagration (Orizuru, réaction en chaîne).
func _minion_death_effects(c: Combatant, death_pos: Vector2i) -> void:
	for g in c.gimmicks_with("a_la_mort:"):
		if state != State.RUNNING:
			return
		var p := g.split(":")
		match p[0]:
			"soin_boss":
				if c.team == Combatant.TEAM_BOSS:
					heal(boss, int(p[1]))
			"degats_adjacents":
				if board == null or death_pos == Vector2i(-1, -1):
					continue
				var value := int(p[1])
				var element: String = p[2] if p.size() > 2 else "physique"
				for d in Board.DIRS_4:
					if state != State.RUNNING:
						return
					var q := death_pos + d
					var who := board.occupant_at(q)
					if who != null:
						resolve_hit(c, who, [{"element": element, "value": value, "roll": -1}], ORIGIN_DEATH, false)
					elif board.has_cell(q) and board.cell(q).is_destructible():
						damage_obstacle(q, value)


# ---------------------------------------------------------------------------
# Réactions (GDD §7)
# ---------------------------------------------------------------------------

func _reaction_triggers(bearer: Combatant, source: Combatant, origin: String, pushed := false) -> bool:
	if origin in ORIGINS_WITHOUT_REACTION:
		return false
	var def := bearer.armed_reaction.def
	if def.trigger != "va_subir_degats":
		return false
	for cond in def.conditions:
		match cond:
			"pas_de_soi":
				if source == bearer:
					return false
			"origine:attaque":
				if origin != ORIGIN_ATTACK:
					return false
			"pas_si_pousse":
				if pushed:
					return false
			_:
				push_warning("Condition de réaction inconnue : " + cond)
				return false
	# Réaction de déplacement (Esquive !) : pas si le porteur est Coincé, ni si la case de recul est
	# bloquée (elle ne fait rien et reste armée, GDD §7).
	if def.has_effect("recul_porteur:") and board != null and board.is_on_board(bearer):
		if is_stuck(bearer) or _recoil_cell(bearer, source, false) == Vector2i(-1, -1):
			return false
	return true


## Déclenche la réaction armée. Renvoie true si le coup est annulé.
func _trigger_reaction(bearer: Combatant, attacker: Combatant, incoming: int) -> bool:
	var card := bearer.armed_reaction
	bearer.armed_reaction = null
	_emit("reaction_triggered", {"actor": bearer.id, "card": card.def.id, "attacker": _id(attacker)})
	var cancelled := false
	for e in card.def.effects:
		var bits := e.split(":")
		match bits[0]:
			"annule_coup":
				cancelled = true
			"recul_porteur":
				# Esquive ! : recule d'1 case à l'opposé de l'attaquant (sans plateau : annulation seule).
				if board != null and board.is_on_board(bearer):
					var to := _recoil_cell(bearer, attacker)
					if to != Vector2i(-1, -1):
						var from := board.position_of(bearer)
						board.place(bearer, to)
						_emit("moved", {"actor": bearer.id, "from": from, "to": to, "reaction": true})
						_refresh_stuck()
						var fall := board.height_fall_damage(from, to)
						if fall > 0:
							resolve_hit(null, bearer, [{"element": "physique", "value": fall}], ORIGIN_HEIGHT_FALL, false, {"no_reaction": true})
						if bearer.alive and board.is_on_board(bearer) and board.is_immediate_move(to):
							_apply_arrow(bearer, {})
			"gain_pa":
				_set_pa(bearer, bearer.pa + int(bits[1]))
			"gain_block":
				gain_block(bearer, int(bits[1]), false)
			"degats_attaquant":
				if attacker != null and attacker.alive:
					resolve_hit(bearer, attacker, [{"element": bits[2], "value": int(bits[1])}], ORIGIN_REACTION, false)
			"renvoie_degats_attaquant":
				# Barrière de Glace : renvoie ce que le porteur aurait subi avant son block.
				if attacker != null and attacker.alive:
					resolve_hit(bearer, attacker, [{"element": bits[1], "value": incoming}], ORIGIN_REACTION, false)
	_put_away_card(bearer, card, "reaction_declenchee")
	return cancelled


## Case de recul d'Esquive ! : 1 case à l'opposé de l'attaquant (direction du plus grand écart). Sans
## direction (pas d'attaquant sur le plateau) : une direction valide au hasard (RNG seedé). (-1, -1) : aucune.
## `pick` faux : on vérifie seulement qu'il existe une case, sans tirer au hasard.
func _recoil_cell(bearer: Combatant, attacker: Combatant, pick := true) -> Vector2i:
	var pos := board.position_of(bearer)
	var dir := Vector2i.ZERO
	if attacker != null and board.is_on_board(attacker):
		dir = Board.direction(board.position_of(attacker), pos)
	if dir != Vector2i.ZERO:
		return pos + dir if board.can_step(pos, pos + dir) else Vector2i(-1, -1)
	var options: Array[Vector2i] = []
	for d in Board.DIRS_4:
		if board.can_step(pos, pos + d):
			options.append(pos + d)
	if options.is_empty():
		return Vector2i(-1, -1)
	if not pick:
		return options[0]  # simple vérification : ne consomme pas le RNG
	return options[rng.roll(0, options.size() - 1)]


# ---------------------------------------------------------------------------
# Petits outils
# ---------------------------------------------------------------------------

func _in_combat(c: Combatant) -> bool:
	return c in boss_bodies or c in heroes or c in minions


func _set_pa(c: Combatant, value: int) -> void:
	value = maxi(0, value)  # Jamais sous 0 (GDD §5).
	if value != c.pa:
		c.pa = value
		_emit("pa_changed", {"actor": c.id, "value": value})


func _set_pm(c: Combatant, value: int) -> void:
	value = maxi(0, value)
	if value != c.pm:
		c.pm = value
		_emit("pm_changed", {"actor": c.id, "value": value})


func _set_block(c: Combatant, value: int) -> void:
	value = maxi(0, value)
	if value != c.block:
		c.block = value
		_emit("block_changed", {"actor": c.id, "value": value})


func _set_status(c: Combatant, status_name: String, value: int) -> void:
	value = maxi(0, value)
	if value == c.status(status_name):
		return
	if value == 0:
		c.statuses.erase(status_name)
	else:
		c.statuses[status_name] = value
	_emit("status_changed", {"actor": c.id, "status": status_name, "value": value})


func _id(c: Combatant) -> String:
	return c.id if c != null else ""


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


func _emit(type: String, payload: Dictionary = {}) -> void:
	var ev := payload.duplicate()
	ev["type"] = type
	ev["seq"] = event_log.size()
	event_log.append(ev)
	event_emitted.emit(ev)
