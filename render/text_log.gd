class_name TextLog
extends RefCounted
## Render Layer minimal : transforme les événements du moteur en lignes de texte.
## Il ne modifie jamais l'état du combat.

const STATUS_NAMES := {"poison": "Poison", "brulure": "Brûlure", "rage": "Rage", "desarme": "Désarmé"}
const ELEMENT_NAMES := {"tenebres": "ténèbres"}

var _names: Dictionary = {}
var _card_names: Dictionary = {}


static func new_for(data: GameData, heroes: Array[Combatant], boss: Combatant) -> TextLog:
	var view := TextLog.new()
	for c in heroes:
		view._names[c.id] = c.display_name
	view._names[boss.id] = boss.display_name
	for id in data.cards:
		view._card_names[id] = data.cards[id].display_name
	return view


func describe(ev: Dictionary) -> String:
	match ev.type:
		"combat_started":
			return "=== Début du combat. Ordre : %s" % ", ".join(ev.order.map(func(id): return _n(id)))
		"round_started":
			return "\n--- Manche %d ---" % ev.round
		"turn_started":
			return "\n> Tour de %s" % _n(ev.actor)
		"card_played":
			var on := "" if ev.target == ev.actor else " sur %s" % _n(ev.target)
			var what := "un Slash bonus" if ev.get("bonus", false) else _c(ev.card)
			return "  %s joue %s%s" % [_n(ev.actor), what, on]
		"choice_requested":
			return "  ? %s : « %s » (%s)" % [_n(ev.actor), ev.message, " / ".join(ev.options)]
		"choice_offered":
			return "    %s peut défausser une Réaction pour un Slash bonus" % _n(ev.actor)
		"hit_resolved":
			if ev.cancelled:
				return "    coup annulé sur %s" % _n(ev.target)
			var parts: Array = ev.lines.map(func(l): return "%d %s" % [l.value, ELEMENT_NAMES.get(l.element, l.element)])
			var why := " (%s)" % STATUS_NAMES.get(ev.status, ev.status) if ev.status != "" else (" (passif de l'arme)" if ev.origin == "arme" else "")
			var blk := ", %d bloqués" % ev.blocked if ev.blocked > 0 else ""
			return "    %s subit %s%s%s" % [_n(ev.target), " + ".join(parts), why, blk]
		"hp_changed":
			return "    %s : %d PV (%+d)" % [_n(ev.actor), ev.value, ev.delta]
		"block_changed":
			return "    %s : %d block" % [_n(ev.actor), ev.value]
		"status_changed":
			return "    %s : %s %d" % [_n(ev.actor), STATUS_NAMES.get(ev.status, ev.status), ev.value]
		"status_applied":
			return "    %s sera %s à son prochain tour" % [_n(ev.actor), STATUS_NAMES.get(ev.status, ev.status)]
		"reaction_armed":
			return "    %s arme %s" % [_n(ev.actor), _c(ev.card)]
		"reaction_triggered":
			return "    ! %s déclenche %s" % [_n(ev.actor), _c(ev.card)]
		"died":
			return "  ✝ %s meurt" % _n(ev.actor)
		"hero_revived":
			return "  %s revient avec %d PV" % [_n(ev.actor), ev.hp]
		"warning":
			return "  (à venir) %s : %s" % [_n(ev.actor), ev.message]
		"combat_ended":
			return "\n=== Fin du combat : %s" % ev.result.to_upper()
	return ""


func _n(id: String) -> String:
	return _names.get(id, id)


func _c(id: String) -> String:
	return _card_names.get(id, id)
