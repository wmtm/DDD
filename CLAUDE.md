# Instructions pour Claude Code

Projet : jeu de cartes tactique tour par tour (deckbuilding + grille isométrique), sous **Godot 4**, cible PC + Mac (Steam).

## À lire en premier
Lis `GDD.md` à la racine avant toute tâche. C'est la source de vérité des règles. En cas de contradiction entre une demande et le GDD, signale-le avant de coder.
Les données de jeu sont dans `data/` (`cards.csv`, `weapons.csv`, `equipements.csv`, `tatouages.csv`, `insultes.csv`, `boss.csv`, `minions.csv`, `cases.csv`) ; les salles dans `data/salles/` (légende : `data/legende_salles.csv`). Le GDD décrit les règles, `data/` contient le contenu.
Respecte le vocabulaire du GDD (§4) : **Personnage** (héros, boss, minions, invocations), **Obstacle destructible**, **Entité** (tout ce qui a des PV), **Trésor** (carte de récompense).

## Règles de travail
- **Architecture** : Engine (règles) / Input Layer / Render Layer, strictement séparés. L'Engine ne dépend ni de l'affichage ni du réseau.
- **Phase actuelle : Phase 2** (plateau en logique pure : grille, déplacement, pathfinding, ligne de tir, zones, poussée et collision, cases spéciales, CaC/Distance). La Phase 1 (moteur de combat sans plateau) est terminée. Ne pas commencer par l'interface ni le réseau.
- **Data-driven** : cartes, armes, états, équipements en CSV/JSON. Aucune carte codée en dur. Constantes dans un fichier de réglages.
- **RNG** : un seul générateur seedé, jamais d'aléatoire libre (jets de dégâts compris).
- **Langage** : GDScript avec typage statique ; tests avec GUT. Code en anglais, GDD et données en français (GDD §15).
- **Événements** : tout changement d'état (PV, PA, PM, block, états) passe par l'Engine, qui émet un événement. Le rendu écoute.
- **Pas de "2 héros" en dur** : le nombre de héros est variable (1 à 5).
- **Tests** : écris des tests automatiques sur les formules de dégâts, la collision, les réactions et les états. Les exemples chiffrés du GDD servent de cas de test.
- Quand une règle manque dans le GDD, **pose la question** plutôt que d'inventer, et propose une mise à jour du GDD.
- Garde le GDD à jour quand une décision est prise. Les règles marquées "(défaut)" sont modifiables.
- **Visualiseur de cartes** : `cartes.html` affiche tout `data/` (il lit les CSV, rien n'y est recopié). Après **chaque** modification d'un CSV de `data/` (ou de `cartes.html`), republie l'artifact « Cartes du jeu » (slug `68b5f457-2864-4024-89a5-30b4261e9f13`) avec `publish_files` : `index.html` = `cartes.html`, et chaque CSV sous `data/<nom>.csv`. Si une nouvelle catégorie ou mécanique apparaît dans les données, ajoute son filtre.
- **Simulation de combat** : `simulation.html` est une maquette jouable (2 héros contre le Liche sur une petite carte). Elle lit `data/` mais **réécrit les règles en JavaScript** : quand une règle qu'elle utilise change dans le GDD, mets-la à jour. Republie ensuite l'artifact « Simulation de combat » (slug `54b3b039-1757-4caa-8ad9-10afd10c37aa`) avec `publish_files` : `index.html` = `simulation.html`, et sous `data/` les CSV qu'elle lit (`cards`, `weapons`, `boss`, `minions`, `reglages`, `cases`).
- **Éditeur de salles** : `salles.html` (artifact « Éditeur de salles », slug `0a50c4e2-c0c6-4d0b-9f84-66a47b2b4de7`). L'utilisateur y dessine ses salles ; elles sont gardées dans la base de l'artifact (collection `salles`, un document par salle : `nom`, `description`, `lignes`, `hauteurs`). Pour récupérer ses salles, lis-les avec `db_list` (slug ci-dessus, collection `salles`) et écris-les dans `data/salles/<nom>.txt`. Après une modification de `salles.html`, de `data/legende_salles.csv` ou de `data/cases.csv`, republie l'artifact avec `publish_files` : `index.html` = `salles.html`, `data/legende_salles.csv`, `data/cases.csv`, `data/salles/salle_essai.txt`. Un nouveau symbole de la légende a besoin d'une apparence dans `LOOK` (salles.html).
- **Minions en réserve** : quand on prépare un **nouveau boss**, rappelle à l'utilisateur les minions en réserve (GDD §4, `boss = reserve` dans `minions.csv` : Bandit…) et propose-les.
- **Roadmap** : après chaque étape importante, mets à jour `roadmap.html` (statuts, tâches, inventaire du contenu compté dans `data/`, questions ouvertes) sans changer son style.

## Code
- `engine/` : le moteur (règles seules). `input/` : qui choisit les actions. `render/` : l'affichage. `tests/unit/` : tests GUT. `tools/` : scripts à lancer.
- Constantes du jeu dans `data/reglages.csv`.
- Plateau (Phase 2) : `engine/board.gd` (cases, occupants, distances, sens uniques, hauteurs, direction d'un effet, ligne de tir, `targeting_problem` pour savoir si une case peut être visée, `find_path` / `reachable_cells` pour la marche, `zone_cells` pour les zones d'effet) et `engine/board_cell.gd`. `CombatEngine.board` (optionnel) et `CombatEngine.move()` pour se déplacer, `CombatEngine.zone_cells_for()` pour les cases touchées par une carte (zone de la carte ou de l'arme). Déplacement forcé : `CombatEngine.push()`, `pull()`, `forced_move()` (collision, chute dans un trou, flèches, hauteurs) ; réapparition après une chute au début du tour. Cases spéciales de début de tour : `CombatEngine._apply_tile()` (étapes 1 bis et 9) ; les Trésors de Fouiller sont notés dans `found_treasures` (tirage en Phase 6). Coincé : `apply_stuck()`, `free_from_stuck()`, `is_stuck()`. Déplacements spéciaux : `teleport()`, `jump_zone()` (Grand Allegro), `charge()`, `traversal_problem()` / `traverse()` (Récit, Sprint Électrique, Tango), `harpoon()`. Jouer une carte sur le plateau : `can_play_at()` / `play_card_at(actor, uid, case, confirmed, options)` (options : `path` pour les trajets, `dir` pour Charge), `card_range()` ; La Martache : `optional_push()`. `play_card(actor, uid, cible)` reste pour les combats sans plateau. Boss à plusieurs corps : `GameData.make_boss_party(id)` (corps principal en premier), `start_combat(..., extra_bodies)`, `CombatEngine.boss_bodies` ; réserve de PV commune `SharedHp` (`engine/shared_hp.gd`), `kill()` pour une mort directe ; épée volante : `Combatant.invulnerable` et `linked`. `GameData.load_room("salle_essai")` charge une salle de `data/salles/`.
- Lancer les tests : `godot --headless -s addons/gut/gut_cmdln.gd`
- Combat de démonstration en texte : `godot --headless -s tools/demo_combat.gd` (graine au choix : `-- 1234`)
- Une carte dont un effet n'est pas encore géré est **refusée avec sa raison**, jamais jouée à moitié.
