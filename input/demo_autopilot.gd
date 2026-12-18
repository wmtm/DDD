class_name DemoAutopilot
extends RefCounted
## Input Layer de démonstration : choisit des actions très simples pour faire tourner un combat.
## Ce n'est PAS l'IA du jeu (Phase 4). Il passe uniquement par l'API publique du moteur.

## Ordre de préférence des cartes.
const PRIORITY := ["reaction", "rage", "venin", "soin", "attaque", "defense"]


## Joue tout ce qu'il peut pour le personnage actif, puis finit son tour.
static func play_turn(engine: CombatEngine) -> void:
	var actor := engine.current_actor()
	if actor == null:
		return
	var guard := 0
	while engine.state == CombatEngine.State.RUNNING and engine.current_actor() == actor and guard < 30:
		guard += 1
		var choice := _pick(engine, actor)
		if choice.is_empty():
			break
		var res := engine.play_card(actor, choice.card.uid, choice.target)
		# Démo : on répond toujours « oui » aux confirmations.
		if res.has("choice"):
			engine.play_card(actor, choice.card.uid, choice.target, true)
		# Dagues de Rituel : la démo prend toujours le Slash bonus.
		var spare := engine.bonus_slash_options(actor)
		if not spare.is_empty() and choice.target != null and choice.target.alive:
			engine.bonus_slash(actor, spare[0].uid, choice.target)
	if engine.state == CombatEngine.State.RUNNING and engine.current_actor() == actor:
		engine.end_turn(actor)


static func _pick(engine: CombatEngine, actor: Combatant) -> Dictionary:
	var enemy := _weakest_enemy(engine, actor)
	for kind in PRIORITY:
		for card in actor.hand:
			var def := card.def
			if _kind(def, actor) != kind:
				continue
			var target := enemy if def.is_attack() or def.has_damage else actor
			if engine.can_play(actor, card, target) == "":
				return {"card": card, "target": target}
	return {}


static func _kind(def: CardDef, actor: Combatant) -> String:
	if def.is_reaction():
		return "reaction" if actor.armed_reaction == null else ""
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


static func _weakest_enemy(engine: CombatEngine, actor: Combatant) -> Combatant:
	if actor.is_hero():
		return engine.boss
	var best: Combatant = null
	for h in engine.heroes:
		if h.alive and (best == null or h.hp < best.hp):
			best = h
	return best
