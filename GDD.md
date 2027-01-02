# GDD : Jeu de cartes tactique (deckbuilding + grille isométrique)

> **Version 0.7.21, document vivant.** Contient les règles validées et, en fin de document, les points encore ouverts.
> Les mentions **(défaut)** signalent une règle retenue par défaut, non confirmée explicitement, donc modifiable.
> Les cartes, équipements, tatouages et boss cités sont des **exemples**, sauf le deck de base (§6) et les armes (§8) qui sont du contenu réel.
> Données chiffrées : voir le dossier `data/` (`cards.csv`, `weapons.csv`, `equipements.csv`, `tatouages.csv`, `insultes.csv`, `boss.csv`, `minions.csv`, `cases.csv`).

> v0.7.21 : la **Phase 8** (graphismes) a commencé en parallèle de la Phase 3 ; règles de dessin dans `docs/assets.md`, chronologie en images dans `roadmap.html` (§13). Aucune règle de jeu changée.
> v0.7.20 : écran de combat : **animations temporaires** de repère et PA/PM plus visibles (§13).
> v0.7.19 : premier **écran de combat** (Phase 3, placeholders) ; choix par défaut de l'écran (§13).
> v0.7.18 : règles générales de l'IA : casser un obstacle qui bloque le passage ; un minion qui doit attaquer avance vers sa cible (§4). Début de la Phase 3 (interface).
> v0.7.17 : une salle a toujours **au moins une case `m`** ; l'Éditeur prévient s'il en manque (§5).
> v0.7.16 : les 7 salles de l'Éditeur sont dans `data/salles/` ; combat de démonstration sur une vraie salle ; **Phase 2 terminée** (§13).
> v0.7.15 : précisions sur les minions confirmées (Rage, déflagration de l'Orizuru, Dynamo) (§4).
> v0.7.14 : **minions et invocations** dans le moteur : les minions de départ tirent leur place dans l'initiative comme les héros ; plusieurs invocations jouent dans leur ordre d'arrivée, juste après leur invocateur ; précisions par défaut (Rage des minions, déflagration de l'Orizuru, Dynamo) (§4).
> v0.7.13 : **Percée** devient une ATTAQUE (corps à corps) : ses dégâts reçoivent la Rage de l'épée ; le Renégat peut libérer son épée Coincée en défaussant une ATTAQUE (§4).
> v0.7.12 : Harpon : la cible survole les trous ; **boss à plusieurs corps** dans le moteur, précisions par défaut sur l'épée volante (§4).
> v0.7.11 : **cartes jouées sur le plateau** (§9) et leurs règles par défaut ; recul d'Esquive !, Bâton des tempêtes, Martache, arme du Danseur.
> v0.7.10 : **déplacements spéciaux** (téléportation, trajets qui traversent, Charge, §9) ; phase **Graphismes et animations** ajoutée au plan (§13), le multijoueur devient la Phase 9.
> v0.7.9 : bord du plateau et obstacle détruit (même hauteur) confirmés ; réapparition sur la case libre la plus proche, choisie par le jeu (§9) ; cases spéciales de début de tour dans le moteur.
> v0.7.8 : **zones** autour de soi et sens latéral (§3) ; **flèche pendant une poussée** : agit tout de suite (§3) ; chute dans un trou : 10 dégâts quelle que soit la hauteur ; bord du plateau, obstacle détruit, réapparition (§9).
> v0.7.7 : case **Fouiller** ; **hauteurs** des cases (0 à 20) et leurs règles (monter, descendre, CaC, portée des attaques à distance, poussée, §3) ; case spéciale **Déplacement immédiat** ; format des **salles** en texte (`data/salles/`, légende `data/legende_salles.csv`, §3) ; obstacle destructible par défaut à 10 PV.
> v0.7.6 : Percée et Viens ! déplacent l'épée d'exactement 6 et 4 cases ; la Rune de Ténèbres n'a aucun effet sur l'épée volante (§4).
> v0.7.5 : arme gagnée en Trésor (§12) ; **Nouvelle Arme!** propose un choix entre 2 armes (§6) ; Attirer s'écrit **Grappin** ; Vieille Flasque et Souffle Putride précisés ; Renégat : carte **Estoc**, épée volante sur le plateau, Rage de l'épée et du Renégat, Percée et Viens ! (§4).
> v0.7.4 : les **équipements et armes** sont aussi des Trésors (§4, §12) ; Rouleau des Profondeurs en **Ténèbres** (§6) ; Attirer devient **Grappin** ; 5 cartes Trésor (Acupuncture, Vieux Poignard Rouillé, Vieille Flasque Inconnue, Souffle Putride, Double Salto) ; boss **Le Renégat** et son épée volante, avec les Gredins (§4).
> v0.7.3 : la carte Death Drop du Danseur de Foudre devient **Grand Allegro**.
> v0.7.2 : règles de détail des nouveaux boss (§4) : arme de l'Armure en glace et au corps à corps, arme du Danseur à 2 coups pour toutes les cartes d'arme, pioche des Champions, Harpon, Cri de Courage, Tango, Pirouette, Death Drop, Ombre, Dynamo.
> v0.7.1 : stats, armes, passifs et récompenses des 4 nouveaux boss (§4) ; un boss peut avoir plusieurs passifs.
> v0.7 : **4 nouveaux boss** (Armure possédée, Champions des ombres, Source des Ombres, Danseur de Foudre), leurs 16 cartes et 3 minions (§4). Stats encore à fixer (« ? »).
> v0.6.9 : cases spéciales confirmées (permanentes, Rune de Ténèbres tue aussi le boss, Piège résolu **avant** que le block disparaisse, étape 1 bis §5) ; Bandit et Gredin à 1 PV, or du Gredin précisé (§4) ; CaC / Distance indépendant de la portée (§3).
> v0.6.8 : héros à **+2 PM** par tour (§5) ; **cases spéciales** (pièges, runes, Endroit Perché, §3) ; attaques **CaC / Distance** (§3, §6), Chasseur reformulé (§11) ; **minions en réserve** Bandit et Gredin (§4).
> v0.6.7 : confirmations (carte mortelle sûre ou possible, réaction remplacée) et Slash bonus des Dagues précisés (§6, §7, §8).
> v0.6.6 : Katana des Montagnes, seules les attaques avec l'arme comptent (§8).
> v0.6.5 : formule complète du Rouleau des Profondeurs (§6).
> v0.6.4 : bonus de carte et scaling en plus prennent le type de dégâts de l'arme (§8) ; la Rage ne s'ajoute pas au feu du Goudron Enflammé (§6).
> v0.6.3 : §15, décisions techniques de la Phase 1 reprises du dépôt et mises à jour.
> v0.6.2 : IA de l'Orizuru, Plaquage ne Coince que la case ciblée.
> v0.6.1 : **minions** des 3 boss, carte **Origami**, Coincé exige un ennemi adjacent, Démon renommé **Tørüs**.
> v0.6 : **3 boss** (§4), mort et défaite (§5), scaling des boss (+15 PV par héros au-delà de 2), invocations.
> v0.5 : **35 tatouages** (§11), héros de base 25 PV / 0 FOR / 0 DEX / 0 or, multiplicateurs de l'attaquant et cumul des multiplicateurs (§8), « perdre des PV » ≠ « subir des dégâts », PA/PM jamais sous 0.
> v0.4.3 : **13 compétences** (§6), trous et chute (§9), Ailes de Vampire survolent les trous.
> v0.4.2 : **13 attaques** (§6), Focus +4 avec le scaling de l'arme, Lancer 2-9, Bouclier renommé **Défense**, scaling des cartes magiques, obstacles sans états, « subir des dégâts » inclut les dégâts bloqués.
> v0.4.1 : **6 réactions** (§7), un doublon d'équipement est converti en or.
> v0.4 : **19 équipements** (§11, `equipements.csv`), PV max (20 pour les héros), pas de doublon d'équipement, pas de boucle de dégâts d'équipement, étape « effets de début de tour » (§5).
> v0.3.2 : armes Katana, Double Lame de Foudre, Morgenstern et La Martache validées.
> v0.3.1 : vocabulaire **Personnage / Obstacle destructible / Entité** (§4), portée en carré, zone en ligne, **5 armes** de plus (17 au total), Rapière précisée, Lancer non joué disparaît en fin de combat.

### Changements depuis la v0.2
- Toutes les règles **(défaut)** de la v0.2 ont été tranchées (validées ou modifiées).
- Une carte qui coûte des PV **peut** être jouée même si elle tue son lanceur (§6).
- Réactions et coups multiples : une réaction n'affecte que le coup qui la déclenche (§7).
- Fin de combat : les cartes non Perdues reviennent dans le deck (§6, §7).
- Brûlure : la glace subie est lue **avant** les multiplicateurs (une cible immunisée peut quand même s'éteindre) (§10).
- Minions : peuvent être Coincés (§10). Désarmé : max 1 (§10).
- Zones d'effet : notation, un jet pour toute la zone, adjacence en 4 directions (§3).
- Scaling : `STAT ×N` multiplie la stat (§8). Élément par défaut : physique.
- **12 armes** ajoutées, Lance comprise (§8, `weapons.csv`).
- Récompenses : vocabulaire **Trésor**, départage des conflits complet (§12).

---

## 1. Vision

Jeu de combat **tour par tour** avec **deckbuilding** (type Slay the Spire) sur **plateau en grille isométrique** (type Dofus). 1 à 5 héros affrontent 1 boss et ses minions.

On peut jouer un **HÉROS** ou un **BOSS**. Chaque personnage a des PV et meurt à 0. Les PV ne dépassent jamais les **PV max** (soins compris).

### Modes de jeu (choisis au début de la partie)
1. Joueur HÉROS vs BOSS (ordi)
2. Joueur HÉROS + HÉROS vs BOSS (ordi)
3. HÉROS (ordi, jusqu'à 5) vs joueur BOSS
4. Plusieurs joueurs HÉROS (jusqu'à 5) vs BOSS

Les PV du boss **scalent** avec le nombre de héros : stats de base pour 1 ou 2 héros, **+15 PV** par héros supplémentaire (§4).

### Boucle de jeu (méta)
Les héros traversent un donjon procédural (map par map), tuent le boss de chaque map, rencontrent des événements, jusqu'à la salle du trône (victoire) ou une sortie. Après chaque combat : or et Trésors (§12).

---

## 2. Stack et architecture

- **Moteur : Godot 4** (GDScript, ou C# si préféré). 2D isométrique. Export PC + Mac pour Steam.
- **Séparation stricte en trois couches :**
  - **Engine** : toutes les règles. Ne connaît ni l'affichage, ni le réseau, ni qui pilote quoi.
  - **Input Layer** : humain local, IA, plus tard réseau. Un personnage reçoit des *actions*, sans savoir si la source est un humain ou une IA.
  - **Render Layer** : affichage uniquement. Ne modifie jamais l'état directement.
- **Événements** : l'Engine émet un événement à chaque changement (`PA_changed`, `PV_changed`, `card_played`, `collision`...), en **signals** Godot. Le rendu les consomme dans une **file** et les rejoue dans l'ordre (animations, valeurs reçues hors tour visibles en temps réel). Les jets de dés sont stockés dans l'événement.
- **Nombre de joueurs variable** (1 à 5 héros) : jamais "2 héros" en dur, toujours une liste.
- **RNG seedé** : un seul générateur, avec graine, pour initiative, jets de dégâts, mélange de la pioche, direction aléatoire, donjon, Trésors. Combats rejouables à l'identique, et prépare le multijoueur.
- **Data-driven** : cartes, armes, équipements, tatouages, états, boss sont des **données** (CSV/JSON), pas du code. Constantes globales (ex. le `3` de la collision) dans un fichier de réglages.
- **Multijoueur réseau : en dernier.** On développe d'abord en solo/hotseat. Le serveur réutilisera le même Engine.
- **Décisions avec délai** : l'Engine sait émettre une "demande de choix" avec timeout (réservée pour de futures cartes).
- **Demandes de confirmation** : certaines actions passent par une demande de choix à l'Input Layer (confirmer une carte mortelle, défausser une ATTAQUE quand on est Coincé, remplacer une réaction armée, Slash bonus des Dagues). Un humain voit une fenêtre avec « Retour » ; l'IA répond directement.

---

## 3. Plateau et map

### Grille et rendu isométrique
- Tuile de sol : losange **2:1**. Taille de travail : **256×128 px** (empreinte au sol).
- Chaque tuile est une image unique contenant le dessus et les faces latérales ("bloc"). Canevas de référence : **256×328 px** (128 de losange + 200 de face), losange toujours au même endroit en haut. Les tuiles fines laissent le bas transparent.
- Origine de la tuile : losange du dessus aligné sur la cellule. À régler **une seule fois** dans le TileSet (mode isométrique, cellule 256×128).
- Position écran d'une case (colonne c, ligne r) : `X = (c − r) × 128`, `Y = (c + r) × 64`. Voisine en bas à droite : +128/+64. En bas à gauche : −128/+64.
- Filtrage de texture **linéaire** (dessin vectoriel lissé). Zoom géré par la `Camera2D`. Tous les assets à la même échelle.
- **Sol** : `TileMapLayer`. **Objets (buissons, rochers, arbres)** : scènes placées sur la grille. **Persos et objets dans le même conteneur Y-sorted**, **point d'ancrage aux pieds** (point de tri du décor légèrement décalé vers le bas de la case).
- Décor animé : boucle "idle" légère (vent, idéalement shader avec phase décalée par instance) et animation "rustle" déclenchée quand un personnage entre dans la case. Formats : PNG transparents, spritesheet ou dossier de PNG numérotés.
- **Trous** : une case vide laisse voir les faces des cases du fond, avec un calque "vide/fond" sombre dessous. Non marchable, mais **ne bloque pas les tirs**. Un personnage qui y est poussé **chute** (§9).

### Données de map (séparées du rendu)
Chaque case est une donnée, l'affichage est généré à partir d'elle :
`x, y, z (hauteur), type_sol, marchable, obstacle {destructible, PV}, entrées_autorisées, effet_de_case`

- **Hauteur** : champ `z`, niveau **0 à 20** (0 = niveau du sol), réglé case par case dans la salle. Coordonnées de jeu en **(x, y, z)**. Règles de dénivelé : voir **Hauteurs** ci-dessous.
- **Sens unique** : une case peut n'être franchissable que depuis certaines directions. Le pathfinding utilise un graphe orienté (glissade, rebord).
- **Mouvement forcé de case** possible (la glissade peut emporter le personnage plus loin).
- Pathfinding (A*) en **4 directions**. Mêmes règles pour joueurs et IA.
- Maps procédurales : **salles préfabriquées** assemblées par un script.

### Fichiers de salle
- Une salle = un fichier texte dans `data/salles/` (ex. `salle_essai.txt`). **Une ligne = une rangée** de cases (de haut en bas), **un caractère = une case**. Les lignes qui commencent par `//` sont des commentaires.
- La légende des caractères est dans `data/legende_salles.csv` : `.` sol, `#` mur (indestructible), `o` obstacle destructible, `_` trou, `-` pas de case (salles non rectangulaires), `> < v ^` sens unique (on n'y entre qu'en allant dans ce sens), une lettre par case spéciale (`?` Fouiller, `→ ← ↑ ↓` Déplacement immédiat, `P` Piège, `E` Piège empoisonné, `F` `G` `Z` `V` `S` `T` `N` runes de Feu, Glace, Foudre, Vent, Sang, Temps, Ténèbres, `*` Endroit Perché), `H` départ d'un héros, `B` départ du boss, `m` départ d'un minion.
- Coordonnées : `x` = colonne (vers la droite), `y` = rangée (vers le bas), en partant de 0 en haut à gauche.
- **Hauteurs** (optionnel) : après une ligne `[hauteurs]`, une seconde grille de même forme donne la hauteur de chaque case par un caractère : `0` à `9`, puis `A` (10) à `K` (20). Sans cette grille, tout est à 0.
- Obstacle destructible : **10 PV**, réglable dans la légende (colonne `valeur`). Plusieurs sprites d'obstacles (cassables ou non) sont prévus : on pourra ajouter un symbole par sorte d'obstacle.

### Hauteurs
Réglages dans `data/reglages.csv` (`hauteur_montee_max`, `hauteur_descente_sans_degats`, `hauteur_chute_base`, `hauteur_cac_ecart_max`, `hauteur_portee_seuil`).
- **Monter** : on peut monter d'**1 niveau** au maximum d'une case à sa voisine. Plus haut, c'est une paroi : on ne passe pas.
- **Descendre** : autant de niveaux qu'on veut. **1 niveau** : rien. **2 niveaux ou plus** : **dégâts de chute de hauteur** = `3` + 1 par niveau au-delà de 2 (2 niveaux : 3 ; 3 niveaux : 4 ; du niveau 4 au niveau 0 : 5). Dégâts **physiques**, origine **chute de hauteur** ; le **block** les absorbe ; ils ne déclenchent pas de réaction.
- **Coût** : monter ou descendre ne coûte **aucun PM** en plus.
- **Corps à corps** : une attaque **CaC** ne touche que les cibles dont la hauteur diffère de **2 niveaux au plus** de celle de l'attaquant (attaquant au niveau 0 : une cible au niveau 2 est touchée, au niveau 3 non). L'écart compte dans les deux sens (vers le haut ou vers le bas). Pour une attaque CaC à zone, chaque case touchée est vérifiée de la même façon.
- **Distance et hauteur** (réglage `hauteur_portee_seuil` = 3) : pour une attaque **à distance**, la hauteur change la **portée nécessaire** (en PO) pour atteindre une case :
  - case **4 niveaux ou plus au-dessus** de l'attaquant : **+1 PO**, puis **+1 par niveau en plus** (cible à 3 cases et 5 niveaux plus haut : 3 + 2 = **5 PO**) ;
  - case **4 niveaux ou plus en dessous** : **−1 PO**, puis **−1 par niveau en plus** (cible à 5 cases et 5 niveaux plus bas : 5 − 2 = **3 PO**) ;
  - jusqu'à 3 niveaux d'écart : rien ne change.
  - La portée nécessaire ne descend jamais **sous 1**. Elle n'est comparée qu'à la **portée max** : la **portée minimum** se vérifie toujours avec la distance réelle, sans la hauteur (Arc 2-4 : une cible à 2 cases mais 5 niveaux plus bas reste à portée, elle n'est pas « trop près »).
- **Corps à corps** : la portée ne change pas avec la hauteur ; seule la règle des 2 niveaux d'écart ci-dessus s'applique.
- **Ligne de tir et zones** : la hauteur ne les bloque **pas**, sauf une exception : une case **adjacente à l'attaquant** (4 directions) et **4 niveaux ou plus au-dessus** de lui **bloque la ligne de tir** comme un obstacle, et une zone **ne la touche pas** (les autres cases de la zone sont touchées normalement). Plus loin, les cases hautes ne bloquent rien. Et un mur, un obstacle ou un personnage **4 niveaux ou plus sous la cible** ne bloque pas la ligne de tir. La hauteur ne donne aucun bonus de dégâts ; l'Endroit Perché reste à **+2 portée max**.
- **Déplacement forcé** (poussée, Grappin, Déplacement immédiat), case par case :
  - case suivante **plus haute de 2 niveaux ou plus** que la case où se trouve le personnage : c'est une **collision**, comme contre un obstacle indestructible (§9). Le déplacement s'arrête **avant** cette case. Plus haute d'1 niveau : il passe normalement.
  - case suivante **plus basse de 2 niveaux ou plus** : le déplacement **continue**, mais il subit les **dégâts de chute de hauteur** (même formule) à chaque descente de ce genre.
- La **téléportation** ignore la hauteur (aucune limite, aucun dégât).

### Cases spéciales
- Certaines cases ont un **effet de case**, montré par une icône ou un sprite **visible par tout le monde** (visuel à définir).
- Elles touchent **toutes les entités** de la même façon : héros, boss, minions, invocations.
- **Effets de début de tour** : s'appliquent au personnage qui **commence son tour** sur la case, à l'étape 9 du début de tour (§5), donc après le gain de PA, de PM et la pioche. **Exception : le Piège** agit à l'étape 1 bis, **avant que le block disparaisse** : le block gardé depuis le tour précédent peut l'absorber. Un personnage qui ne fait que traverser une case n'est pas touché.
- Les cases sont **permanentes** : elles agissent à chaque tour commencé dessus.
- Données : `data/cases.csv` (colonne `moment` : `debut_tour`, `debut_tour_avant_block` pour le Piège, `sur_la_case` pour l'Endroit Perché, ou `en_entrant` pour le Déplacement immédiat).

| Case | Effet |
|---|---|
| Piège | Inflige **4 dégâts** physiques |
| Piège empoisonné | Inflige **3 Poison** |
| Rune de Feu | Inflige **2 Brûlure** |
| Rune de Glace | **−1 PM**, gagne **3 block de glace** |
| Rune de Foudre | **Pioche 1** carte (donc 6 au lieu de 5) |
| Rune de Vent | **+2 PM** |
| Rune de Sang | **+4 PV** (plafonné aux PV max) |
| Rune de Temps | **+1 PA** |
| Rune de Ténèbres | **Mort**, pour tout personnage, **boss compris** |
| Endroit Perché | **+2 portée max** aux attaques **à distance**, tant que l'attaquant est sur la case (le bonus s'arrête dès qu'il la quitte) |
| Fouiller (?) | Un **héros** ou le **boss** qui commence son tour dessus reçoit **1 Trésor** ; la case est ensuite **désactivée** |
| Déplacement immédiat (→ ← ↑ ↓) | Le personnage qui **entre** sur la case est aussitôt **déplacé d'1 case** dans le sens de la flèche, **même hors de son tour** (en marchant, poussé, attiré…) |

- **Déplacement immédiat** (moment `en_entrant`) : c'est un **déplacement forcé** (§9), gratuit en PM.
  - Si la case suivante est bloquée (obstacle, personnage, sens interdit), le personnage reste sur la case et subit une **collision** comme une poussée d'1 case (§9 : `3` dégâts, origine collision ; un obstacle destructible ou un personnage qui bloque les subit aussi). Cette collision n'a lieu **qu'une fois**, au moment où il entre sur la case : rester coincé dessus ne la répète pas.
  - S'il arrive sur une **autre** case de Déplacement immédiat, il est **déplacé à nouveau** (tapis roulant). Si la chaîne le ramène sur une case déjà traversée pendant ce même déplacement, il s'arrête là, pour éviter une boucle sans fin.
  - S'il arrive sur un **trou**, il **chute**.
  - **Pendant une poussée ou une attraction** : la flèche agit **dès qu'il entre** sur elle. La poussée s'arrête là (le reste de la distance est perdu), puis la flèche le déplace d'1 case.
  - Pendant une **marche**, le déplacement **arrête la marche** sur la case d'arrivée ; il garde ses PM non utilisés et peut repartir.
- **Fouiller** (moment `debut_tour`, étape 9) : pour un **héros** ou le **boss** (les minions et les invocations ne fouillent pas). *(Moteur : la fouille et la désactivation sont gérées ; le tirage du Trésor viendra avec les récompenses, Phase 6.)* Le Trésor est tiré au hasard dans la même réserve que les récompenses de boss. La case est ensuite **désactivée** pour le reste du combat.
  - **Héros** : il reçoit aussitôt **1 Trésor** (§12 : carte de deck, équipement ou arme), qu'il peut **ajouter à son deck** (une carte va directement dans sa **main** et peut être jouée ce tour-ci ; un équipement est équipé tout de suite ; une arme remplace aussitôt la sienne, l'ancienne est perdue sans or, §12) ou **convertir en or** à sa valeur. Main pleine (10 cartes) : la carte va dans la défausse, toujours ajoutée au deck.
  - **Boss** : son Trésor est tiré **sans les armes** (cartes de deck et équipements seulement). Il l'ajoute à son deck **pour ce combat** : une carte va dans sa **main** et il peut la jouer ce tour-ci ; un équipement est équipé tout de suite, pour ce combat. Si le boss est **vaincu**, ce Trésor **s'ajoute aux Trésors de sa récompense** (§12) : il fait partie du choix proposé aux héros, en plus des Trésors habituels du boss.
- Les dégâts du Piège sont **physiques**, origine **case** : block et multiplicateurs subis s'appliquent, pas de Rage ni de réaction (la réaction armée a été défaussée à l'étape 1).

### Portée et ligne de tir
- **Distance** : Manhattan (`|dx| + |dy|`).
- **Portée** : celle de l'**arme équipée** par défaut, sauf indication de la carte. Notation : `N` = de 1 à N ; `min-max` = de min à max (ex. Arc 2-4, Lancer 2-9). Défense et Sprint : soi uniquement.
- **Portée en carré** : une arme marquée `diagonales` peut aussi viser les cases en diagonale (Morgenstern : les 8 cases autour du porteur). Ses distances se comptent alors en Chebyshev (`max(|dx|, |dy|)`) au lieu de Manhattan.
- **Ligne de tir** : tracé en ligne droite du **centre** de la case source au **centre** de la case cible (toutes les cases traversées comptent). Quand le tracé passe **exactement par le coin** entre deux cases, il n'est bloqué que si **les deux** cases bloquent. Le **premier personnage** (allié ou ennemi) ou le **premier obstacle** (mur compris) sur ce tracé bloque l'attaque, sauf s'il se trouve **4 niveaux ou plus plus bas que la cible** (§3, Hauteurs). Les **trous ne bloquent pas**, ni les cases « pas de case » (`-`) **(défaut)**. Une carte ou une arme qui ignore cette règle le précise (ex. Lyre des Démons : **rien** ne bloque le tir, obstacles compris).
- **Corps à corps (CaC) ou Distance** : chaque attaque est l'un ou l'autre (colonne `type_portee` de `cards.csv` et `weapons.csv`, `attaque_type` de `minions.csv`). Une carte `ARME` prend le type de l'arme. Ce type est une **étiquette choisie à la main**, indépendante de la portée : une arme CaC peut frapper loin (ex. Lance 1-3) et une arme à distance peut frapper au contact (ex. Lyre 1-3). Il sert aux effets « attaques à distance » ou « au corps à corps » (Chasseur, Endroit Perché) et ne change **jamais** la portée. **(défaut)** Valeurs remplies au départ d'après la portée max (1 = CaC, 2 ou plus = Distance), à corriger carte par carte et arme par arme. Confirmés : **Lance** CaC (sa carte **Lancer** est Distance), **Conte du Blizzard** CaC, **Odyssée**, **Rouleau des Profondeurs** et **Foudre du Mage** Distance.
- **Ligne droite stricte** (4 axes de la grille) pour les cartes ou armes qui l'indiquent (Lancer, Bâton des tempêtes).
- On peut attaquer une **case vide**. On peut cibler un **allié**.

### Zones d'effet
- **Notation (pour le design)** : un petit dessin. **A** = attaquant, **C** = case ciblée, **X** = autre case touchée, `.` = non touchée. Le dessin **tourne avec la direction** de l'attaque (A est toujours en bas).

  Balayage (Trancheuse de Dragon, Espadon des Glaces Éternelles) :
  ```
  X C X
  . A .
  ```
  Croix (Bâton cerné d'un Rubis) :
  ```
  . X .
  X C X
  . X .
  ```
  Ligne de 3 (Double Lame de Foudre) :
  ```
  . X .
  . X .
  . C .
  . A .
  ```
- **Notation (pour les données)** : liste de décalages `latéral,profondeur` par rapport à C, séparés par `;` (profondeur positive = en s'éloignant de l'attaquant). Balayage : `-1,0;1,0`. Croix : `0,1;0,-1;-1,0;1,0`. Ligne de 3 : `0,1;0,2`.
- **Zone autour de soi** (cartes « soi » : Pique de Glace, Mosh-Pit, Break Dance, Fumée) : les décalages partent de la case du lanceur ; elle n'est touchée que si `0,0` est dans la liste (Fumée). Les cases **hors plateau** (ou « rien ») sont ignorées ; un trou reste dans la zone mais il n'y a rien à toucher.
- **Latéral** : positif = à droite de l'attaquant quand il regarde vers C (les zones actuelles sont symétriques).
- **Adjacent** = les 4 cases haut, bas, gauche, droite (comme le déplacement), jamais les diagonales.
- **Un seul jet pour toute la zone** : la valeur est tirée une fois, puis chaque cible applique **séparément** sa Rage reçue, ses multiplicateurs, ses réactions et son block. Une carte à plusieurs coups tire **un jet par coup**, valable pour toute la zone.
- Les cases X sont touchées **même si C est vide**. La **ligne de tir** ne concerne que C.
- Une zone touche **toutes les entités** qui s'y trouvent : alliés, obstacles destructibles, et l'attaquant lui-même s'il est dans une case X.
- **Direction d'un effet** (zone qui tourne, poussée « en s'éloignant », recul d'Esquive) quand la cible n'est pas alignée avec la source : le **plus grand écart** décide (3 à droite et 1 en haut : vers la droite). **Diagonale parfaite** (écarts égaux) : toujours la direction **horizontale**.

---

## 4. Entités

### Héros
PV, PM, PA, deck, une **arme**, stats **FOR** et **DEX**, jusqu'à **5 équipements**, **3 tatouages** tirés au sort à la création (bonus/malus liés au héros jusqu'à sa mort).

**Héros de base** (pour le moment) : **25 PV** (25 PV max), **FOR 0**, **DEX 0**.

### Boss
- **PV, PA, PM** propres (PA et PM gagnés à chaque tour, à la place des +3 PA / +2 PM des héros), **FOR 0, DEX 0**, ni équipement ni tatouage.
- Une **arme propre**, fixe pour toute la partie ; ses Slash l'utilisent comme pour un héros.
- Un **passif** propre.
- **Minions au départ** : nombre propre à chaque boss (colonne `minions_depart`), placés sur le plateau au début du combat.
- **Récompense** : un montant d'**or** (versé à chaque héros) et un nombre de **Trésors** (le choix commun, §12).
- **Deck de 15 cartes** : Slash ×4, Défense ×4 et **7 cartes propres**, qui n'apparaissent jamais en Trésor. Mêmes règles de tour que les héros (pioche 5, main max 10).
- **Nombre de héros** : stats de base pour 1 ou 2 héros ; **+15 PV** (et PV max) par héros au-delà de 2.
- Données : `data/boss.csv` (stats, deck) ; armes dans `weapons.csv` (`reserve_boss = true`) ; cartes dans `cards.csv` (`source = boss:<id>`).

### Liste des boss (v0.7)
| Boss | PV | PA | PM | Arme | Passif | Or | Trésors |
|---|---|---|---|---|---|---|---|
| Le Liche | 30 | 4 | 2 | 5 Ténèbres, portée 1-4 | Feu subi ×2 | 30 | 4 |
| Démon Tørüs | 40 | 3 | 2 | 5 physique, portée 1, balayage | Glace subie ×2 | 30 | 3 |
| Grand Mage des Archives | 30 | 3 | 4 | 4 feu, portée 1-5 en ligne droite, gerbe | Ténèbres subies ×2 | 40 | 3 |
| Armure possédée | 30 | 2 | 2 | 6 glace, portée 1-2 (corps à corps) | Foudre subie ×2 ; fin de son tour : +4 block de glace | 40 | 4 |
| Champions des ombres | 30 (réserve commune) | 2 par Champion | 3 par Champion | 5 physique, portée 1 (chaque Champion) | 4 corps, PV partagés | 20 | 5 |
| Source des Ombres | 20 | 2 | 2 | 3 Ténèbres, portée 1-5 (distance) | Reste à plus de 5 cases des héros (IA) | 40 | 3 |
| Danseur de Foudre | 25 | 1 | 4 | 1-4 foudre, **2 coups**, portée 1 (corps à corps) | Glace subie ×2 | 40 | 4 |
| Le Renégat | 30 | 3 | PM restants de l'épée | 2 physique, portée 1-2 (corps à corps) | Contrôle l'épée volante ; reste à distance des héros (IA) | 40 | 4 |

- Un boss peut avoir **plusieurs passifs** (séparés par `;` dans `boss.csv`).

**Le Liche** : 5 Slash (4 + 1 propre), 4 Défense, Reconstruction, Invocation ×3, Vampirisme, Pourriture.
- **Reconstruction** (COMPÉTENCE, 2 PA, soi) : +4 PV.
- **Invocation** (COMPÉTENCE, 1 PA) : invoque un minion sur une case libre adjacente. Impossible à jouer sans case libre.
- **Vampirisme** (ATTAQUE, 2 PA, portée 1) : 1-5 Ténèbres ; le Liche gagne la **valeur du jet** en PV, quoi qu'il arrive à la cible.
- **Pourriture** (COMPÉTENCE, 2 PA, portée 1-3, ligne de tir) : Poison 2 à un personnage. Pas de dégâts, donc aucune réaction.

**Démon Tørüs** : 5 Slash, 4 Défense, Mandale ×2, Plaquage, Charge, Rage, Se servir de sa tête.
- **Mandale** (ATTAQUE, 2 PA) : dégâts de l'arme +3, puis **chaque personnage touché** par le balayage est poussé de 3 cases dans le sens de l'attaque (case ciblée d'abord, puis gauche, puis droite). Pas de poussée pour un coup annulé.
- **Plaquage** (ATTAQUE, 1 PA) : dégâts de l'arme (balayage compris), puis Coincé au personnage de la **case ciblée** uniquement (coup non annulé). Les cases latérales sont en diagonale du Démon, donc pas adjacentes.
- **Charge** (ATTAQUE, 0 PA + 2 PM, soi) : avance **jusqu'à** 3 cases en ligne droite (s'arrête devant un obstacle, une entité ou un trou), puis inflige 3 dégâts physiques à l'entité sur la case juste devant. Déplacement volontaire (Coincé l'empêche). La Rage s'applique.
- **Rage** : la carte des héros (+2 Rage, 1 PA).
- **Se servir de sa tête** (ATTAQUE, 2 PA, portée 1) : 3 dégâts physiques, 3 coups (dégâts propres, sans la zone de l'arme), puis Désarmé à la cible.

**Grand Mage des Archives** : 4 Slash, 4 Défense, Armure de Glace, Pique de Glace, Origami, Foudre ×2, Grandes Flammes, ZAAAP.
- **Arme** : zone en **gerbe** (case ciblée + 3 cases derrière), comme le Tromblon.
- **Armure de Glace** (COMPÉTENCE, 1 PA, soi) : +6 block de glace.
- **Pique de Glace** (ATTAQUE, 2 PA, soi) : 2-6 glace sur les **8 cases autour** du Mage (diagonales comprises), toutes les entités, **sauf le Mage**.
- **Foudre** (ATTAQUE, 3 PA, portée 1-4 en ligne droite) : 4-6 foudre, case ciblée + 2 cases derrière.
- **Grandes Flammes** (ATTAQUE, 2 PA, portée 1) : comme Mains Brûlantes (3-6 feu en cône), mais **Brûlure 4**.
- **ZAAAP** (COMPÉTENCE, 2 PA, soi) : +3 PM.
- **Origami** (COMPÉTENCE, 1 PA, portée 1) : invoque un minion sur une case libre adjacente. Impossible à jouer sans case libre.

**Armure possédée** : 4 Slash, 4 Défense, Embrochage ×2, Balayage, Pique de Glace, Javelot de Givre, Pousser, Permafrost. 5 Soldats des Ombres au départ.
- **Embrochage** (ATTAQUE, 2 PA, portée 1-3 en ligne droite, corps à corps) : dégâts de l'arme ; case ciblée + 2 cases derrière (comme le Papyrus du Tonnerre).
- **Balayage** (ATTAQUE, 2 PA, portée 1) : dégâts de l'arme +3 ; case ciblée et ses 2 voisines latérales.
- **Pique de Glace** : la carte du Grand Mage.
- **Javelot de Givre** (ATTAQUE, 2 PA, portée 1-10 en ligne droite, distance) : dégâts de l'arme, puis pousse la cible de 3 cases.
- **Pousser** : la carte Trésor.
- **Permafrost** (COMPÉTENCE, 2 PA, soi) : +10 block de glace.

**Champions des ombres** : un boss à **4 corps**, sans minion.
- Chaque Champion joue **son propre tour** (2 PA, 3 PM) ; sa place dans l'ordre d'initiative est tirée au hasard, comme un héros.
- **Un seul deck de 15 cartes** partagé : une pioche commune, une main par Champion. Chaque Champion pioche **3 cartes** au début de son tour (main max 10, comme tout le monde). États et block **individuels**.
- **PV partagés** : une réserve commune de 30 PV (+15 par héros au-delà de 2). Les dégâts subis par n'importe quel Champion la diminuent. Une zone qui touche plusieurs Champions retire les dégâts **une fois par Champion touché**.
- Si la réserve est **inférieure au nombre de Champions en vie**, le **dernier Champion à avoir subi des dégâts** meurt (règle revérifiée après chaque mort).
- Un Champion tué autrement (ex. Rune de Ténèbres) meurt seul : la réserve ne change pas.
- Le combat est gagné quand **tous** les Champions sont morts.
- Deck : 4 Slash, 4 Défense, Pousser, Cri de Guerre, Harpon, Cri de Courage, Coup de Bouclier, Sprint ×2.
- **Cri de Guerre** (COMPÉTENCE, 2 PA, soi) : tous les Champions en vie, lanceur compris, gagnent 2 Rage.
- **Harpon** (ATTAQUE, 1 PA, portée 1-6 en ligne droite) : 6 physique ; attire la cible de 5 cases vers le lanceur ; la cible est Coincée **si elle arrive adjacente** au lanceur (règle normale de Coincé, §10).
- **Cri de Courage** (COMPÉTENCE, 2 PA, soi) : +5 PV à la réserve commune, sans dépasser son maximum de départ.
- **Coup de Bouclier** (ATTAQUE, 1 PA, portée 1) : le lanceur gagne 3 block ; 3 physique.

**Source des Ombres** : 4 Slash, 4 Défense, Pousser ×2, Invocation ×5. 6 Ombres au départ.
- **Invocation** : la carte du Liche ; ici elle invoque une Ombre. Aucune limite au nombre d'Ombres (règle générale des invocations).

**Danseur de Foudre** : son arme frappe **2 coups** : chaque carte qui utilise l'arme double ses coups (Slash : 2, Combo : 6 ; Tango, Grand Allegro et Kathak Spins : 2 coups par entité touchée).

Deck : 4 Slash, 3 Défense, Tango, Mosh-Pit, Sega, Pirouette, Grand Allegro, Flamenco, Kathak Spins, Break Dance. 3 Dynamos Musicales au départ.
- **Tango** (ATTAQUE, 0 PA + 2 PM, soi) : déplacement d'**exactement 4 cases** (pas forcément en ligne droite), en **traversant les personnages** comme Récit des Tempêtes ; chaque entité traversée subit les dégâts de l'arme. Corps à corps.
- **Mosh-Pit** (ATTAQUE, 1 PA + 4 PM, soi) : 2 physique, 4 coups, sur les 8 cases autour du lanceur (comme Pique de Glace), lanceur exclu.
- **Sega** (ATTAQUE, 1 PA + 2 PM, portée de l'arme) : 2-6 foudre, 2 coups. Corps à corps.
- **Pirouette** (COMPÉTENCE, 0 PA + 2 PM, portée 1-6) : téléporte le lanceur sur la case ciblée, qui doit être libre. Pas besoin de ligne de tir. Compte comme un déplacement volontaire (Coincé l'empêche).
- **Grand Allegro** (ATTAQUE, 0 PA + 4 PM, portée 5 exactement, **ligne droite**) : téléporte le lanceur sur la case ciblée, qui doit être libre (pas besoin de ligne de tir) ; chaque entité de la zone subit les dégâts de l'arme. Corps à corps. La zone est le losange **entre** le départ et l'arrivée ; le Danseur n'est pas touché. Elle pivote avec la direction du saut (dessin pour un saut vers le haut) :
  ```
  . . . C . . .
  . . X X X . .
  . X X X X X .
  . . X X X . .
  . . . X . . .
  . . . A . . .
  ```
- **Flamenco** (ATTAQUE, 0 PA + 3 PM, portée 1-4, corps à corps) : 1 foudre, 3 coups ; zone en croix (comme le Bâton cerné d'un Rubis).
- **Kathak Spins** (ATTAQUE, 1 PA + 3 PM, portée de l'arme) : dégâts de l'arme ; zone en croix, lanceur exclu.
- **Break Dance** (ATTAQUE, 0 PA + 2 PM, soi) : pousse de 2 cases, en s'éloignant du lanceur, tous les personnages des 4 cases autour de lui.

**Le Renégat** : contrôle **2 personnages**, le Renégat et l'**épée volante**. 4 Gredins au départ.
- **Épée volante** : n'a pas de PV et ne subit jamais de dégâts. Joue **juste avant** le Renégat, avec 0 PA et 4 PM ; ne pioche pas. Elle peut recevoir de la Rage et des pertes de PM, mais aucun effet qui ferait perdre des PV.
  - Sur le plateau, elle **occupe une case**, **bloque** les déplacements et la ligne de tir, et peut être **ciblée, poussée et Coincée** (une attaque ne lui fait rien d'autre).
  - Les **cases spéciales** la touchent (ex. Rune de Vent : +2 PM ; Rune de Glace : −1 PM), sauf les effets qui feraient perdre des PV. Elle ne peut pas mourir : la Rune de Ténèbres ne lui fait rien.
  - Les attaques **jouées depuis l'épée** (Fendoir, Tranche, Estoc, Percée) : portée et direction comptées **depuis l'épée** ; seule la **Rage de l'épée** s'y ajoute. La Rage du Renégat ne s'ajoute qu'à ses Slash.
  - Le combat est gagné quand le Renégat meurt ; l'épée disparaît avec lui.
- **PM du Renégat** : à chaque tour, il reçoit **les PM qu'il reste à l'épée** à la fin du tour de celle-ci.
- **IA** : le Renégat reste à distance des héros.
- Précisions **(défaut)** : l'épée volante ne **fouille** pas (case Fouiller : seuls les héros et le boss) ; **Coincée**, elle ne peut pas être déplacée par Percée ni Viens !, sauf si le Renégat **défausse une ATTAQUE** de sa main (même règle que pour tout Personnage Coincé, §10) ; le trajet de **Viens !** suit les règles d'une marche (hauteurs, sens uniques).
- Deck : 3 Slash, 3 Défense, Fendoir ×2, Tranche ×2, Estoc, Percée, Protège !, Viens !, Sprint.
- **Fendoir** (ATTAQUE, 2 PA) : l'épée volante inflige 6 dégâts, corps à corps, portée 1 depuis l'épée, en ligne ; case ciblée + 2 cases derrière (comme la Foudre du Grand Mage).
- **Tranche** (ATTAQUE, 1 PA) : l'épée volante inflige 4 dégâts, corps à corps, portée 1 depuis l'épée ; zone en balayage.
- **Estoc** (ATTAQUE, 1 PA) : l'épée volante inflige 2 dégâts, corps à corps, portée 1 depuis l'épée, puis pousse la cible de 2 cases.
- **Percée** (ATTAQUE, 3 PA, corps à corps) : déplace l'épée volante d'**exactement 6 cases** **en traversant les entités** ; chaque entité traversée subit 4 dégâts par passage, **+ la Rage de l'épée** (comme toute attaque jouée depuis l'épée).
- **Protège !** (COMPÉTENCE, 2 PA) : si l'épée est adjacente au Renégat à la fin du tour, le Renégat gagne 10 block.
- **Viens !** (COMPÉTENCE, 2 PA) : déplace l'épée volante d'**exactement 4 cases** ; il lui faut un **chemin libre**.

### Minions
- Contrôlés par l'**IA**, avec des stats, une attaque, un gimmick et un comportement **propres à leur boss**. Pas de deck : chaque minion a **une attaque fixe** (1 PA). PA et PM regagnés à chaque tour, comme un héros.
- **Placement de départ** : sur les cases de départ de minions de la salle, au hasard (§5, Début du combat).
- Données : `data/minions.csv`.

| Boss | Minion | PV | PA | PM | Attaque | Gimmick | Comportement IA |
|---|---|---|---|---|---|---|---|
| Le Liche | Squelette | 1 | 1 | 1 | 1 physique, portée 1 | Sa mort soigne le Liche de 1 PV. Dégâts non bloqués : Coincé | Fonce sur le héros le plus proche |
| Démon Tørüs | Kabris | 3 | 1 | 2 | 1 physique, portée 1 | Ses dégâts (bloqués compris) poussent d'1 case | Fonce sur le héros le plus proche |
| Grand Mage des Archives | Orizuru de Parchemin | 1 | 1 | 3 | 1 feu, portée 1-3 | Survole les trous. À sa mort : 1 feu aux entités adjacentes | Attaque le héros le plus proche, cherche à rester adjacent au héros le plus proche |
| Armure possédée | Soldat des Ombres | 1 | 1 | 3 | 1 physique, portée 1-3 | – | Attaque le héros le plus proche dans un rayon de 5 cases ; sinon va vers le héros qui a le moins de PV |
| Source des Ombres | Ombre | 1 | 1 | 3 | 3 physique, portée 1 | – | Protège le boss : reste à **3 cases max** de lui ; attaque les héros les plus proches d'elle |
| Danseur de Foudre | Dynamo Musicale | 3 | 1 | 3 | Aucun dégât : donne 1 PM et 1 Rage à **tous ses alliés du plateau** (elle comprise), portée 0 | – | Reste à distance des héros ; cherche à rester à 8-10 cases du boss |
| Le Renégat | Gredin | 1 | 1 | 2 | 1 physique, CaC, portée 1 | Chaque fois que sa cible **subit des dégâts** du Gredin (bloqués compris), elle perd **2 or** (valeur fixe, jamais sous 0) | Attaque le héros le plus proche s'il est à **3 cases** ou moins ; sinon se dirige vers le héros qui a le **moins de PV** |

- **Orizuru** : la déflagration de mort (4 cases adjacentes) touche alliés et ennemis ; elle peut tuer d'autres Orizuru, qui explosent à leur tour (**réaction en chaîne voulue**).
- **Règles générales de l'IA** (pour la Phase 4) :
  - Si un **obstacle destructible** bloque le passage entre un personnage contrôlé par l'IA et sa cible, il peut **détruire l'obstacle en l'attaquant**.
  - Un minion qui doit aller attaquer un héros (ex. **Squelette**, « fonce sur le héros le plus proche ») **avance** vers lui : il ne reste pas immobile et ne bouche pas un couloir.
### Minions en réserve (idées, pas encore liés à un boss)
À proposer quand on crée un **nouveau boss**. Dans `data/minions.csv`, `boss = reserve`.

| Minion | PV | PA | PM | Attaque | Gimmick | Comportement IA |
|---|---|---|---|---|---|---|
| Bandit | 1 | 1 | 2 | 1 physique, Distance, portée 1-10 | – | Attaque le héros le plus proche ; cherche à rester à **6-9 cases** des héros |

- **Invocations** (règle générale, tous personnages) : une entité invoquée **joue juste après son invocateur** ; pas de limite de nombre sur le plateau. Plusieurs invocations du même invocateur jouent **dans leur ordre d'arrivée**, toutes juste après lui. Une invocation arrive avec 0 PA et 0 PM : elle les reçoit au début de son tour (règle normale).
- Précisions (confirmées) : l'attaque d'un minion reçoit **sa Rage** (comme toute attaque) ; elle peut viser un obstacle destructible. La déflagration de l'Orizuru touche aussi les **obstacles destructibles** adjacents ; elle ne déclenche **aucune réaction** (comme les dégâts d'état). L'action de la Dynamo Musicale touche tous les personnages du camp du boss **présents sur le plateau** (épée volante comprise).

### Obstacles
Fixes. **Destructibles** (ont des PV, subissent les dégâts comme un personnage, disparaissent à 0 PV) ou **indestructibles**. Un obstacle n'est **pas** un personnage.

### Vocabulaire (utilisé partout dans ce document et sur les cartes)
| Terme | Désigne |
|---|---|
| **Personnage** | héros, boss, minions, et toute future créature ou invocation qui n'est pas un obstacle |
| **Obstacle destructible** | un obstacle qui a des PV |
| **Entité** | tout ce qui a des PV : personnages **et** obstacles destructibles |
| **Trésor** | une carte proposée en récompense : carte de deck, **équipement** ou **arme** (§12) |

### Initiative
Stat à **0 pour tout le monde**. Modifiable par équipement/arme. Égalité : tirage aléatoire. L'ordre est **fixé au début du combat**, relancé au combat suivant. Le boss joue **un seul tour** par round. Les **minions de départ** tirent leur place dans l'initiative **comme les héros** (au hasard, à initiative égale). Les **invocations** jouent juste après leur invocateur (§4).

---

## 5. Tour de jeu

> "Si un effet s'applique" = une carte ÉQUIPEMENT, TATOUAGE, ARME ou COMPÉTENCE peut modifier la valeur.

### Début du combat
**Placement** (juste avant le premier tour), sur les cases de départ de la salle (§3) :
- Chaque salle a **5 cases de départ de héros** (`H`), **4 de boss** (`B`) et des cases de départ de minions (`m`), **au moins une** (l'Éditeur de salles prévient s'il en manque).
- **Héros** : chaque héros **choisit** sa case parmi les cases `H` libres. Avec moins de 5 héros, des cases restent vides.
- **Boss** : le boss (son IA) **choisit** parmi les cases `B`. Un boss en plusieurs corps prend une case par corps : les **4 Champions des ombres** en occupent une chacun, **le Renégat et son épée volante** en choisissent deux.
- **Minions** : chaque minion apparaît sur une case `m` **libre tirée au hasard** (RNG seedé). Plus de minions que de cases `m` libres : les minions en trop apparaissent sur la case libre et marchable la plus proche d'une case `m`.
- Ordre : le boss se place d'abord, puis ses minions, puis les héros, qui voient donc où sont les ennemis avant de choisir.

Les effets de début de combat s'appliquent (ex. la Lance ajoute la carte **Lancer** à la main). Premier tour avec la Lance : 5 cartes piochées + Lancer déjà en main.

### Début du tour d'un personnage (dans cet ordre)
0. Un personnage tombé dans un trou **réapparaît** (§9).
1. La **réaction armée** non déclenchée est défaussée.
   1 bis. **Piège** (case spéciale, §3) : ses dégâts sont résolus maintenant, quand le block du tour précédent est encore là. S'il tue le personnage : tour sauté, vérification de fin de combat.
2. Le **block** disparaît (sauf effet).
3. Défausse de la main (sauf effet, et sauf cartes **retenues**).
4. **États** résolus (poison, brûlure...). Les dégâts d'état ignorent le block. Si un état tue le personnage : tour sauté, vérification de fin de combat.
5. **Effets de début de tour** des équipements (ex. block du Saphir de Givre).
6. **+3 PA** (ou plus si un effet s'applique). Les PA **s'ajoutent** à ceux reçus hors tour.
7. **+2 PM** (ou plus, idem).
8. **Pioche 5 cartes** (ou plus).
9. **Effet de case** de début de tour, si le personnage est sur une case spéciale (§3).

### Pendant le tour
- Chaque carte a un **coût en PA** et éventuellement un **coût en PM**. Il faut avoir les ressources pour la jouer.
- Déplacement sur cases adjacentes (4 directions), 1 PM par case.
- Cartes et déplacements dans **n'importe quel ordre**, entrelacés. On peut ne rien faire.

### Fin du tour
Effets de fin de tour (ex. passif de la Rapière Maudite), puis PA et PM remis à **0**.

Les PA et PM ne descendent **jamais sous 0**, même avec des malus (ex. Rune de Glace sur un personnage à 0 PM : il reste à 0).

### Ressources reçues hors tour
PA, PM, PV, block et **Rage** peuvent être reçus pendant le tour d'un autre. Ils s'accumulent et sont visibles en temps réel. PA/PM/Rage reçus hors tour restent jusqu'à la fin du **prochain** tour du porteur.

### Fin du combat
- Les **réactions armées** sont retirées.
- **Toutes les cartes non Perdues** reviennent dans le deck : main, pioche, défausse, cartes Épuisées et Retenues comprises.
- Les cartes créées pendant le combat et non jouées (ex. Lancer) **disparaissent**. La source les recrée au combat suivant.

### Victoire, mort et défaite
- **Victoire** : dès que le **boss** meurt. Les minions restants disparaissent.
- **Mort d'un héros** : il quitte le plateau jusqu'à la fin du combat. En cas de victoire, il revient **dès la fin du combat** avec **30 % de ses PV max** (arrondi au supérieur ; 8 PV pour 25 max). Il reçoit l'or et choisit son Trésor normalement, et garde deck, arme, équipements et tatouages.
- **Défaite** : tous les héros sont morts. Écran **« Défaite »** :
  - pour chaque héros : dégâts infligés, dégâts subis, soins, or gagné, personnages tués, salles traversées, Trésors ramassés ;
  - récapitulatif du héros : arme, tatouages, équipements, or actuels ;
  - on glisse à gauche ou à droite pour voir les autres héros de l'équipe ;
  - score : formule à définir ;
  - bouton **« Continuer »** : recommence une partie (pour l'instant).
- **Après une victoire** : salle suivante (combat, marchand, trésor ou événement spécial à définir).

---

## 6. Cartes

### Types
- **ATTAQUE** : inflige des dégâts.
- **COMPÉTENCE** : block, mouvement, soin, autres effets (le type DÉFENSE n'existe plus).
- **ÉQUIPEMENT** : voir §11.
- **RÉACTION** : voir §7.

L'**arme** n'est pas un type de carte : c'est un attribut du héros (§8).

### Mots-clés et zones de cartes
- **Retenue** : n'est pas défaussée en fin de tour.
- **Perte** : disparaît **définitivement** après usage, non récupérée après le combat.
- **Épuisée** : jouable **une seule fois par combat**, va dans une **défausse à part**, récupérée à la fin du combat.
- **Main maximale : 10 cartes**, cartes retenues comprises. Une carte piochée au-delà est défaussée.
- **Pioche vide** : on mélange la défausse (RNG seedé), on la place sur la pioche, puis on pioche. Les cartes perdues et épuisées n'y figurent pas.

### Coups
- Un **coup** est une frappe sur une case : il peut contenir plusieurs éléments (ex. 3 physique + 1 glace), et touche ce qui se trouve sur la case (et sa zone) **au moment où il est résolu**.
- Une carte à plusieurs coups (Combo) résout ses coups **un par un**, avec un jet par coup.

### Cartes qui coûtent des PV
- Elles **peuvent être jouées même si elles tuent** le lanceur. Une **confirmation** s'affiche (« Cette carte vous tuera »).
- **Confirmation de carte mortelle** (toute carte qui inflige des dégâts ou une perte de PV à son propre lanceur, ex. Rouleau des Profondeurs) :
  - mort **sûre**, même avec le meilleur jet : « **Cette carte vous tuera.** » ;
  - mort **possible** (un jet pourrait tuer, ou une réaction de la cible pourrait annuler le coup) : « **Cette carte vous tuera peut-être...** » ;
  - deux choix : « **Jouer quand même** » ou « **Retour** ». Retour : la carte reste en main, rien n'est payé.
  - Pas de confirmation quand on attaque soi-même ou un allié avec une carte ordinaire.
- Ordre : le coût en PV est payé, le lanceur meurt si ses PV tombent à 0, **puis l'effet s'applique s'il est encore possible**.

### Données et tags
Une ligne = une carte, dans `data/cards.csv`. Champs : `id, nom, type, cout_pa, cout_pm, portee, ligne_droite, cible, degats, scaling, effets, retenue, perte, epuisee, copies_deck_base, source, produit, exploite, valeur, description, declencheur, condition, moment, si_impossible, zone, coups` (`declencheur` à `si_impossible` pour les réactions ; `zone` : décalages comme les armes, `ARME` = zone de l'arme, `AUCUNE` = case ciblée seule ; `coups` : nombre de coups ; `type_portee` : `cac`, `distance` ou `ARME`, pour les attaques seulement, §3).

- Les tags `produit` / `exploite` servent à repérer les synergies.
- **Tags de dégâts** : chaque instance porte une **origine** (`attaque`, `état`, `collision`, `effet_de_carte`, `arme`...) et un **élément** (`physique`, `feu`, `glace`, `foudre`, `ténèbres`, `poison`). "Magique" est une famille regroupant feu, glace, foudre, ténèbres.
- **Sans élément précisé, des dégâts sont physiques.**
- **« Perdre X PV »** ≠ **« subir X dégâts »** : une perte de PV est directe (ignore block, multiplicateurs et réactions, ne compte pas comme des dégâts). Des dégâts passent par tout le calcul (§8).
- Les tags sont portés **par effet**, pas par carte entière (une carte de pur block peut être taguée glace).
- **« Subir des dégâts » / « être touché »** compte aussi les dégâts absorbés par le block. Une carte qui ne veut que les dégâts **non bloqués** le précise (« perdre des PV », « dégâts non bloqués »).
- **Attaque avec l'arme** : toute carte ATTAQUE dont les dégâts sont ceux de l'arme (`degats = ARME...`) : Slash, Combo, Focus, Violence!, Larcin, Récit des Tempêtes, Sprint Électrique, et le Slash bonus des Dagues. Une carte qui a ses propres dégâts (Lancer, Kunai…) n'en est pas une.

### Écoles de magie (règle générale, exceptions possibles)
| École | Identité |
|---|---|
| Glace | Block |
| Feu | Attaques puissantes, gain de PA |
| Foudre | Déplacements, gain de PA/PM |
| Ténèbres | Double tranchant, peut coûter des PV |

### Deck de base (10 cartes)
| Carte | Type | Coût | Portée | Effet | Copies |
|---|---|---|---|---|---|
| Slash | Attaque | 1 PA | arme | Dégâts de l'arme | ×4 |
| Défense | Compétence | 1 PA | soi | +3 block | ×3 |
| Sprint | Compétence | 1 PA | soi | +2 PM ce tour | ×1 |
| Combo | Attaque | 2 PA | arme | Dégâts de l'arme, 3 fois (3 jets séparés) | ×1 |
| Focus | Attaque | 2 PA + 1 PM | arme | Dégâts de l'arme +4 (scaling de l'arme) | ×1 |

Slash utilise la portée de l'arme, sa zone et son passif éventuel.

### Attaques (v0.4.2)
Toutes trouvables en Trésor ou chez le marchand. Sans élément précisé : physique.

| Carte | Coût | Portée | Zone | Dégâts | Coups | Effet | Mot-clé | Or |
|---|---|---|---|---|---|---|---|---|
| Kunai de Shabi | 1 PA | 2-5 | – | 2 + DEX ×1 | 1 | – | – | 10 |
| Poing de Crystal | 1 PA + 1 PM | 1 | – | 1-4 glace + FOR ×1 | 1 | +2 block de glace | – | 30 |
| Bombe Artisanale | 2 PA | 0-3 | Losange de rayon 2 | 2-8 feu | 1 | – | Épuisée | 20 |
| Parchemin - Odyssée des Enfers | 3 PA | 1-2 | Croix | 2-6 feu | 3 | Brûlure 2 aux personnages touchés | Épuisée | 60 |
| Parchemin - Papyrus du Tonnerre | 2 PA | 2-6, ligne droite | Ligne de 3 | 1-4 foudre | 2 | Pioche 2 | Épuisée | 70 |
| Parchemin - Conte du Blizzard | 2 PA + 1 PM | 1-4 | Croix | 1-6 glace | 2 | +6 block de glace | Épuisée | 70 |
| Parchemin - Rouleau des Profondeurs | 0 PA | 1-3 | – | 1-12 Ténèbres | 1 | Subit 50 % en Ténèbres | Épuisée | 70 |
| Parchemin - Récit des Tempêtes | 3 PA | soi | trajet | arme | – | Déplacement de 8, dégâts de l'arme sur le trajet | Épuisée | 70 |
| Larcin | 2 PA | 1 | case ciblée seule | arme | 1 | Vole 10 or | Épuisée | 50 |
| Violence! | 3 PA | arme | arme | arme + FOR ×2 | 2 | – | – | 30 |
| Mains Brûlantes | 2 PA | 1 | Cône | 3-6 feu | 1 | Brûlure 2 si PV perdus | – | 60 |
| Sprint Électrique | 2 PA + 2 PM | soi | trajet | arme + 1-4 foudre | – | Déplacement de 6, dégâts sur le trajet | – | 60 |
| Tromblon | 1 PA + 3 PM | 2-6, ligne droite | Gerbe | 5-8 feu | 1 | – | – | 50 |
| Acupuncture | 1 PA | 1 | – | 1 | 5 | – | – | 20 |
| Vieux Poignard Rouillé | 1 PA | 1 | – | 2 | 1 | Poison 2 | – | 10 |
| Souffle Putride | 2 PA | 1 | Cône | 2 | 1 | Poison 2 à chaque personnage touché, même si le block absorbe tout | – | 40 |

Zones (A = attaquant, C = case ciblée, X = touchée) :
```
Losange (Bombe)    Cône (Mains Brûlantes)    Gerbe (Tromblon)
. . X . .          X X X X X X X             . X X X .
. X X X .          . X X X X X .             . . C . .
X X C X X          . . X X X . .             . . . . .
. X X X .          . . . C . . .             . . A . .
. . X . .          . . . A . . .
```

### Précisions
- **Poing de Crystal** : le block est gagné même si le coup est annulé.
- **Bombe Artisanale** : la portée 0 permet de viser sa propre case ; le lanceur est alors au centre et subit l'explosion.
- **Odyssée des Enfers** : à la fin de la carte, Brûlure 2 posée **une seule fois** sur chaque **personnage** touché au moins une fois (dégâts bloqués compris).
- **Papyrus du Tonnerre** : la pioche de 2 a lieu une fois, après la carte.
- **Rouleau des Profondeurs** : la cible subit 1-12 **Ténèbres** ; le lanceur subit la moitié (arrondie au supérieur) de ce que la cible aurait subi **avant son block**, multiplicateurs compris, en Ténèbres. Coup annulé : rien. Passe par le block du lanceur, peut le tuer (avec confirmation). Le Nekololicon l'en protège.
  - Formule : moitié (arrondie au supérieur) de ce que la cible subit avant son block, en Ténèbres ; puis seulement les multiplicateurs **subis** du lanceur, son block, ses PV.
  - La **Rage** et les multiplicateurs **infligés** du lanceur comptent **une seule fois**, dans le coup porté à la cible. Ex. jet 9 + 2 Rage : la cible subit 11, le lanceur 6.
  - Ce retour ne déclenche **aucune réaction** du lanceur (dégâts venant de lui-même, §7).
- **Récit des Tempêtes / Sprint Électrique** :
  - Trajet **jusqu'à** 8 (ou 6) cases, tracé case par case en 4 directions, sans coût en PM. C'est un déplacement **volontaire** (Coincé s'applique).
  - On traverse les personnages **et** les obstacles destructibles, jamais les obstacles indestructibles ni les trous. On s'arrête sur une case libre.
  - Une entité est touchée **à chaque passage** sur sa case, avec un jet par passage.
  - La carte compte comme **une** attaque avec l'arme (Trancheuse, Dagues, Katana…). Le passif de l'arme s'applique, pas sa zone ni sa portée.
- **Larcin** : ignore la zone de l'arme. Si le coup touche un personnage (non annulé), le lanceur gagne 10 or immédiatement, et la cible en perd 10 si elle en a. On peut voler un allié. Le boss n'a pas d'or : contre lui, on gagne quand même 10 or.
- **Violence!** : le FOR ×2 s'ajoute **en plus** du scaling de l'arme. Ex. Pelle (3, FOR ×1) avec FOR 2 : 3 + 2 + 4 = 9 par coup.
- **Mains Brûlantes** : seule la case ciblée (adjacente) demande la ligne de tir. Brûlure 2 sur chaque personnage qui perd des PV. Alliés compris.
- **Tromblon** : 4 cases touchées, la case ciblée et les 3 cases derrière elle.

### Compétences (v0.4.3)
| Carte | Coût | Portée | Effet | Mot-clé | Or |
|---|---|---|---|---|---|
| Rage | 1 PA | soi | +2 Rage | – | 30 |
| Goudron Enflammé | 1 PA | soi | +2 feu sur chaque coup de vos attaques ce tour | – | 20 |
| Fumée en bouteille | 2 PA | soi | Brouillard en losange de rayon 3 : rend invisible | Perte | 10 |
| Nouvelle Arme! | – | – | À la réception : choix entre 2 armes au hasard, qui remplace votre arme | Perte | 0 |
| Pillage! | – | – | À la réception : 2 Trésors privés | Perte | 0 |
| Potion Vitalisante | 1 PA | 0-1 | +3 PV | Épuisée | 20 |
| Potion Revigorante | 1 PA | 0-1 | +1 PM, +4 PV | Épuisée | 30 |
| Potion Tonifiante | 2 PA | 0-1 | +3 block, +5 PV | Épuisée | 30 |
| Potion Vampirique | 2 PA | 0-3 | 2-5 Ténèbres à la cible, le lanceur gagne autant de PV | Épuisée | 30 |
| Intervention Divine | 1 PA | soi | +1 tatouage aléatoire | Perte | 30 |
| Pousser | 1 PA | 1 | Pousse de 3 + FOR ×1 | – | 30 |
| Grappin | 1 PA | 2-10, ligne droite, sans ligne de tir | Attire de 3 + FOR ×1 | – | 30 |
| Venin | 1 PA | soi | +1 Poison par coup de vos attaques ce tour | – | 40 |
| Vieille Flasque Inconnue | 1 PA | 1-5, zone en croix | 4 Poison et 4 Rage à chaque personnage de la zone (héros, boss, minions), lanceur compris **seulement s'il est dans la croix** | Perte | 10 |
| Double Salto | 0 PA + 1 PM | soi | Piochez 2 cartes | – | 30 |

### Précisions
- **Goudron Enflammé** : +2 feu sur **chaque coup** de vos cartes ATTAQUE ce tour, sur chaque cible, cartes à dégâts propres comprises. Contrairement à la Rage, il ajoute du feu même à une attaque purement physique. Crystal Coloré : +2 de plus. Cumulable. La Rage s'applique aux dégâts de l'arme ou de la carte, **pas** aux +2 feu du Goudron : avec 2 Rage, un Slash physique de 2 fait 4 physique + 2 feu.
- **Fumée en bouteille** :
  - Brouillard **fixe** sur les 25 cases du losange (rayon 3 autour du lanceur, sa case comprise).
  - Une entité est **invisible** tant qu'elle est **dans** le brouillard ; elle redevient visible en le quittant, et toute entité qui y entre devient invisible.
  - Une entité invisible ne peut pas être **ciblée**, n'est pas affichée chez les autres joueurs (**alliés compris**) et sa position est inconnue de l'IA. **Seul son propre joueur la voit** (silhouette en opacité réduite, sprite à fournir).
  - On peut viser une case du brouillard à l'aveugle, et une zone qui la recouvre la touche. Le brouillard ne bloque pas la ligne de tir.
  - Lancé au tour N du lanceur, il se dissipe au **début de son tour N+3**. Si le lanceur meurt, on compte ses tours comme s'il jouait encore.
- **Nouvelle Arme!** : se déclenche **à la réception** (comme Pillage!). La carte est perdue ; le héros choisit **1 arme parmi 2** tirées au hasard parmi toutes les autres, et elle remplace l'arme équipée. L'ancienne est perdue sans or. Les effets « début de combat » de la nouvelle arme s'appliqueront au combat suivant.
- **Pillage!** : se déclenche **à la réception**. La carte est perdue et le héros reçoit **2 Trésors privés** (§12), chacun ajouté au deck ou converti en or. Ils ne peuvent pas être un Pillage!.
- **Nouvelle Arme! et Pillage!** ne sont **jamais vendus** chez le marchand **(défaut pour Nouvelle Arme!)**.
- **Potions (portée 0-1)** : le lanceur ou une entité adjacente, alliée ou ennemie. Soins plafonnés aux PV max. PM et block donnés hors tour : règles habituelles (§5).
- **Potion Vampirique** : un seul jet de 2-5. La cible subit ce jet en Ténèbres (multiplicateurs, réactions, block). Le lanceur gagne **la valeur du jet** en PV, quoi qu'il arrive à la cible (immunité, block, réaction). Ex. : lancée sur soi avec le Nekololicon, elle soigne sans blesser. C'est une COMPÉTENCE : jouable si Désarmé, pas de Rage ni de bonus d'attaque, pas d'origine « attaque » (Parade et Barrière de Glace ne s'y déclenchent pas).
- **Intervention Divine** : la cible acquiert un **4e tatouage** aléatoire, gardé jusqu'à sa mort.
- **Pousser** : distance 3 + FOR ×1 (jamais sous 0), dans le sens lanceur → cible, règles normales de collision et de chute. Seuls les personnages sont poussés.
- **Grappin** :
  - Distance 3 + FOR ×1 vers le lanceur. **Pas de ligne de tir** : on peut viser un personnage derrière un obstacle ou un autre personnage de la ligne.
  - Une collision contre un obstacle ou une entité sur le trajet suit les règles normales (les deux subissent les dégâts).
  - Arrivé contre le lanceur avant la fin de la distance : il s'arrête **sans collision**.
  - Pendant ce déplacement, la cible **survole les trous** ; elle ne chute que si elle termine sur un trou.
- **Venin** : chaque coup de vos attaques ce tour qui **touche** un personnage (dégâts bloqués compris, coup non annulé) lui inflige +1 Poison. Combo = 3 Poison. Cumulable.

---

## 7. Réactions

- Une carte RÉACTION se **joue pendant son propre tour** en payant son **coût en PA**, puis reste **armée**.
- Elle se déclenche **automatiquement** quand sa condition est remplie, applique son effet, puis part en défausse.
- Non déclenchée **avant le début du prochain tour du porteur** : défaussée, PA perdus.
- Condition remplie mais effet impossible (ex. case de recul bloquée) : elle **ne fait rien et reste armée**.
- **Un seul emplacement** par personnage : jouer une deuxième réaction remplace la première (défaussée, ou Épuisée si elle l'est). Pop-up de confirmation côté interface (« Jouer cette réaction défaussera [réaction armée]. », choix « Jouer » ou « Retour »). Retour : la nouvelle réaction n'est ni jouée ni payée, elle reste en main, et l'ancienne reste armée. L'IA décide directement.
- **Une réaction ne déclenche jamais de réaction** (étiquette `source = réaction` ignorée par les déclencheurs). Les dégâts d'origine **équipement** ne déclenchent pas non plus de réaction (§11).
- Une réaction déclenchée **annule le coup entier**, même s'il contient plusieurs éléments. Le filtre sert à décider si elle se déclenche.
- **Coups multiples** : une réaction n'affecte **que le coup** qui l'a déclenchée. Si elle **déplace** le porteur (Esquive !), les coups suivants frappent la case qu'il a quittée, désormais vide, et ne l'atteignent pas.
- Un coup annulé par une réaction n'applique **aucun** de ses effets sur cette cible (état, poussée, baisse de Brûlure...).
- Une réaction agit **avant** le block (le block n'est pas consommé).
- La réaction armée est défaussée **avant** la résolution des états : aucune réaction ne peut intervenir sur poison/brûlure.
- **Fin de combat** : les réactions armées sont retirées ; les cartes réaction reviennent dans le deck comme les autres cartes non Perdues.
- Le moment (avant/après) est décidé carte par carte.
- Les réactions de **déplacement** ne se déclenchent pas tant que le porteur est **Coincé** (elles restent armées).

### Vocabulaire des réactions
- **« Ne venant pas de vous »** : la réaction ignore les dégâts dont le porteur est lui-même la source (coût en PV d'une carte, malus d'équipement, sa propre attaque de zone).
- **Attaquant** : le personnage qui a joué la carte ou l'arme à l'origine du coup. Une **collision n'a pas d'attaquant** (même après une poussée) : une réaction qui frappe « l'attaquant » se déclenche quand même, mais cette partie de l'effet ne fait rien.
- Les dégâts infligés par une réaction ont l'origine **réaction** : ils ne déclenchent pas la réaction de celui qui les subit.

### Liste des réactions (v0.4)
Données : `data/cards.csv` (type `REACTION`, colonnes `declencheur`, `condition`, `moment`, `si_impossible`).

| Réaction | Coût | Se déclenche sur | Moment | Effet | Mot-clé | Or |
|---|---|---|---|---|---|---|
| Esquive ! | 1 PA | tous les dégâts ne venant pas de vous | avant | Annule le coup, recule d'1 case | – | 50 |
| Parade ! | 2 PA | dégâts d'origine attaque ne venant pas de vous | avant | Annule le coup, +1 PA | – | 40 |
| Bouclier de Soldat | 2 PA | tous les dégâts ne venant pas de vous | avant | +5 block | – | 20 |
| Bouclier rafistolé | 2 PA | tous les dégâts ne venant pas de vous | avant | +5 block, 1 physique à l'attaquant | Épuisée | 10 |
| Pavois du Héros | 2 PA | tous les dégâts ne venant pas de vous | avant | +10 block | – | 30 |
| Barrière de Glace | 3 PA | dégâts d'origine attaque ne venant pas de vous | avant | Annule le coup, renvoie autant de glace à l'attaquant | Épuisée | 40 |

### Précisions
- **Esquive !** : recule d'une case dans la direction opposée à l'attaquant. Case bloquée : ne fait rien, reste armée. Ne se déclenche pas si le porteur est **poussé** (donc jamais sur une collision issue de sa propre poussée). Sans direction (pas d'attaquant) : direction valide **aléatoire** (RNG seedé), sinon rien.
- **Parade !** : le PA est gagné hors tour, il reste jusqu'à la fin du prochain tour du porteur.
- **Boucliers (Soldat, rafistolé, Pavois)** : ils n'annulent pas le coup. Le block est gagné **avant** le coup et l'absorbe aussitôt. Le reste protège jusqu'au début du prochain tour du porteur (coups suivants d'un Combo compris).
- **Bouclier rafistolé** : sur une collision, le block est gagné mais personne ne subit le 1 dégât.
- **Barrière de Glace** : renvoie la valeur que le porteur aurait subie **avant son block** (après ses propres multiplicateurs). Un coup à plusieurs éléments renvoie le **total** en glace (3 physique + 2 feu → 5 glace). Sur une zone, seule la part du porteur est renvoyée. Aucune limite de distance. L'attaquant applique ensuite ses multiplicateurs et son block ; cette glace réduit sa Brûlure.

### Exemple (non défini)
- **Comme un Roc** : annule une poussée.

---

## 8. Dégâts et armes

### Arme
Chaque héros a une arme (`data/weapons.csv`) : dégâts **physiques** et **magiques** (l'un peut être 0, fixe ou fourchette), une **liste de scaling**, une **portée**, éventuellement une **zone** et un **passif**.
- **Scaling** : `STAT ×N` ajoute **N fois** la stat. Ex. Rapière Maudite (4, DEX ×2) avec DEX 3 : 4 + 6 = 10. Plusieurs stats s'additionnent (Lame Incandescente : FOR ×1 + DEX ×1).
- Le scaling s'ajoute à la **composante physique** uniquement. Une arme purement magique n'a pas de scaling.
- **Bonus d'une carte d'attaque avec l'arme** (Focus +4, FOR ×2 de Violence!…) : il prend le **même type de dégâts que l'arme**. Sur la composante physique si l'arme en a une, sinon sur l'élément de l'arme. Ex. Lyre des Démons (2 ténèbres) + Focus = 6 ténèbres ; Lyre + Violence! avec FOR 1 = 4 ténèbres par coup.
- **Cartes à dégâts propres** : le scaling s'ajoute à la composante physique s'il y en a une, **sinon à l'élément de la carte** (Poing de Crystal : 1-4 + FOR en glace).
- Exemples : Arc 3 (DEX ×1) avec −2 DEX = 1. Pelle 3 (FOR ×1) avec +1 FOR = 4.
- À décider : arme fixe pour la partie ? tirage aléatoire ou liée au héros ?

### Liste des armes (v0.3)
| Arme | Dégâts | Scaling | Portée | Zone | Spécial | Or |
|---|---|---|---|---|---|---|
| Lance | 3 | FOR ×1 + DEX ×1 | 3 | – | Début de combat : ajoute **Lancer** à la main | ? |
| Pelle de chasseur de trésor | 3 | FOR ×1 | 1 | – | Son porteur reçoit **1 Trésor privé** en plus à la fin des combats | aléatoire* |
| Rapière Maudite | 4 | DEX ×2 | 1 | – | Fin de tour : si **aucun personnage n'a perdu de PV** pendant ce tour, subit 2 Ténèbres | 30 |
| Arc Elfique du Roncier | 3 | DEX ×1 | 2-4 | – | – | 20 |
| Bâton cerné d'un Rubis | 2-5 feu | – | 3 | Croix | Toutes les entités de la zone subissent le même jet (vous compris) | 40 |
| Bâton des tempêtes | 1-4 foudre | – | 3, ligne droite | – | Pousse la cible d'autant que les dégâts du coup | 40 |
| Trancheuse de Dragon | 5 | FOR ×3 | 1 | Balayage | **1 seule carte** d'attaque avec l'arme par tour | 20 |
| Lyre des Démons | 2 ténèbres | – | 3, **rien ne bloque le tir** | – | – | 40 |
| Bâton stylé | 2 | – | 1 | – | Texte d'ambiance : « Cool ! » | 5 |
| Dagues de Rituel | 3 | DEX ×1 | 1 | – | Slash bonus en défaussant une Réaction | 60 |
| Lame Incandescente | 2 + 2 feu | FOR ×1 + DEX ×1 | 1 | – | – | 60 |
| Espadon des Glaces Éternelles | 1 + 1-8 glace | FOR ×1 | 1 | Balayage | +1 **block de glace** par carte d'attaque avec l'arme | 60 |
| Katana des Montagnes | 2 | DEX ×2 | 1 | – | La **3e** attaque avec l'arme sur la même entité ce tour gagne +3 dégâts | 50 |
| Double Lame de Foudre | 1 + 1-4 foudre | DEX ×1 | 1 | Ligne de 3 | Quand vous tuez une entité, piochez 1 carte | 60 |
| Morgenstern | 3 | FOR ×1 | 1, **diagonales** | – | Si le block de la cible a absorbé des dégâts du coup, elle perd **tout** son block | 40 |
| « Je te présente Pierre » | 1 | FOR ×3 | 2 | – | – | 10 |
| La Martache | 4 | FOR ×1 | 1 | – | Après l'attaque, vous **pouvez** pousser la cible de 1 case | 40 |

\* La valeur de la Pelle reste à fixer ; la valeur du Trésor bonus dépend de la carte tirée.

### Passifs d'armes : précisions
- **Lance → Lancer** : 0 PA, 1 PM, portée 2-9 en ligne droite, 8 dégâts + DEX ×1. Retenue, disparaît après usage. Le lanceur devient **Désarmé** (§10).
- **Pelle** : le Trésor bonus est une carte que **seul** ce héros voit et peut prendre, en plus de son choix normal. Il n'entre pas dans le choix commun (§12).
- **Rapière Maudite** : vérifiée en fin de tour du porteur. Seule compte une **perte réelle de PV** d'un **personnage**, quel qu'il soit et quelle qu'en soit la cause : ennemi, allié, ou le porteur lui-même (coût en PV, poison ou brûlure au début du tour compris). Des dégâts entièrement absorbés par le block, ou infligés à un obstacle destructible, ne comptent pas. Les 2 Ténèbres subies passent par le block.
- **Bâton des tempêtes** : poussée dans le sens attaquant → cible. Distance = dégâts du coup **après multiplicateurs, avant block**. Coup annulé par une réaction : pas de poussée. Avec Combo, chaque coup pousse ; les coups suivants frappent la case d'origine, désormais vide.
- **Trancheuse de Dragon** : la limite porte sur les **cartes** (Combo compte pour une et frappe bien 3 fois). Les cartes à dégâts propres ne sont pas limitées.
- **Dagues de Rituel** : après une attaque avec cette arme, les Réactions de la main sont mises en surbrillance. En jouant l'une d'elles, le joueur choisit : l'**armer** normalement (en payant son coût) ou la **défausser** pour un **Slash bonus** (0 PA). Le Slash bonus peut viser **n'importe quelle case à portée de l'arme** (pas forcément la même), compte comme une attaque avec l'arme (Rage, Goudron, Venin compris), et n'ouvre **pas** droit à un autre Slash bonus : **un seul par attaque** (Combo : un seul, après la carte). Impossible si Désarmé.
  - L'occasion existe **juste après** l'attaque : dès que le joueur fait autre chose (carte, déplacement, fin de tour), elle est perdue.
  - L'attaque n'a **pas besoin d'avoir touché** (un coup annulé ouvre aussi le droit).
  - La réaction défaussée va dans la défausse, ou dans les cartes Épuisées si elle est Épuisée.
- **Espadon des Glaces Éternelles** : +1 block de glace **par carte** jouée (Combo = 1), même si le coup est annulé. Ce block réduit la Brûlure **au moment où il est gagné** (§10).
- **Katana des Montagnes** : on compte les **attaques avec l'arme** (§6 : Slash, Combo, Focus, Violence!…) jouées par le porteur ce tour qui ont touché la **même entité** (pas la même case). Les cartes à dégâts propres (Lancer, Kunai…) ne comptent pas et ne reçoivent pas le bonus. Combo compte pour une carte. La 3e carte reçoit +3 sur **chacun** de ses coups (Combo : +3 trois fois), en physique, comme un bonus de carte. La 4e et les suivantes n'ont pas le bonus.
- **Double Lame de Foudre** : 1 physique (qui reçoit le DEX ×1) + 1-4 foudre. « Tuer » = votre coup amène une entité à 0 PV, quelle que soit la carte, et zone comprise : une carte piochée **par entité tuée** (dans la limite de 10 cartes en main).
- **Morgenstern** : vise une des 8 cases autour du porteur (diagonales comprises). Après chaque coup, si le block de la cible a absorbé au moins 1 dégât, la cible perd tout son block restant. Avec Combo, les coups suivants frappent donc sans block. Fonctionne sur toute entité (alliés compris).
- **« Je te présente Pierre »** : une pierre lancée. Portée 1-2, ligne de tir normale.
- **La Martache** : une fois la carte résolue, une demande de choix propose de pousser la cible de **1 case**, dans le sens attaquant → cible, avec les règles normales de poussée et de collision. Une seule poussée par carte (Combo : après le 3e coup). Pas de poussée si le dernier coup a été annulé par une réaction ou si la cible est morte.

### Un coup = une liste d'instances
Chaque instance est `(élément, valeur, cible)`. Chaque instance est **fixe** ou une **fourchette `min-max`**.

```
JET (fixe, ou tirage dans la fourchette, RNG seedé, une fois par instance et par coup ;
     pour une zone, le même jet sert à toutes les cases)
+ scaling FOR/DEX       (composante physique de l'arme, ou scaling propre à la carte)
+ bonus de la carte
+ bonus d'élément       (équipements, tatouages, arme)
+ Rage                  (dans l'élément de l'instance)
→ plancher à 0                       ← valeur lue pour la Brûlure (glace)
→ multiplicateurs de l'attaquant puis de la cible (×2 feu, ×1,5 physique, immunité = 0...)
    tous multipliés entre eux, arrondi au supérieur une seule fois
→ réactions (avant)
→ block
→ PV
```

- **Attaque basique** : dégâts de l'arme. Carte "+1" : +1 sur ce total.
- **Carte de magie pure** : valeur propre à la carte, indépendante de l'arme.
- Un équipement précise ce qu'il touche (ex. anneau de feu : +1 feu sur les attaques physiques ; épée 3 + anneau = 3 physique + 1 feu).
- Plusieurs sources de bonus/malus **s'additionnent**.
- **Pas de stat INT.** Les bonus d'élément viennent des équipements, tatouages et armes.
- **Les dégâts ne sont jamais négatifs.**
- **Multiplicateurs** : ils se multiplient entre eux (Albinos + Pyromane = ×4 feu subi), puis on arrondit au supérieur une seule fois. Une **immunité l'emporte toujours** (×0).
- **Multiplicateurs de l'attaquant** (côté « infligés » d'Albinos, Double Tranchant) : seulement sur les dégâts des **cartes** du porteur (attaques et compétences), jamais sur les états, collisions, chutes ou dégâts d'équipement. Les multiplicateurs **subis** s'appliquent, eux, à toutes les origines (états compris).
- Les dégâts d'état et de collision ne reçoivent ni la Rage ni les bonus de cartes d'attaque.

---

## 9. Déplacement, traversée, poussée

### Déplacement volontaire
Coûte des PM. Interdit sur un obstacle. On monte d'1 niveau au plus ; descendre de 2 niveaux ou plus fait des dégâts (§3, Hauteurs). On ne s'arrête jamais sur une case occupée. Chaque case doit être franchissable dans ce sens (sens uniques).
- Le joueur **clique sur la case d'arrivée** ; son personnage y va **case par case** (sauf téléportation), 1 PM par case. Le chemin est choisi automatiquement, dans cet ordre :
  1. le chemin **sans effet négatif** (dégâts de chute de hauteur d'abord, puis flèches) ;
  2. le chemin **le plus court** ;
  3. à égalité parfaite, il **commence à l'horizontale**.
- Les **flèches** (Déplacement immédiat) comptent comme un effet négatif : le chemin les évite (après les dégâts, avant la longueur). Si le seul chemin possible avec ses PM passe sur une flèche, il y passe : la marche **s'arrête** sur la flèche, le **déplacement forcé** s'applique, et il peut ensuite dépenser ses PM restants depuis sa case d'arrivée, même si la case visée était au-delà.
- Si le seul chemin possible avec ses PM fait des dégâts de chute, il est pris **sans demande de confirmation**.
- On ne traverse jamais un personnage (allié compris).
- On peut se déplacer, jouer des cartes, puis se redéplacer, autant de fois que les PA et PM le permettent (§5).

### Traversée
- Traverser un personnage est **interdit** sauf effet. Certains équipements permettent de traverser avec des PM normaux.
- Traverser **n'inflige pas de dégâts par défaut**. Seuls certains effets (ex. attaques) en infligent. Champs indépendants : `peut_traverser` et `dégâts_de_traversée`.
- Même en traversant, la **destination doit être libre**.
- Poussée et traversée sont deux mécaniques **distinctes**.

### Déplacements spéciaux
- **Téléportation** (Pirouette, Grand Allegro) : case d'arrivée libre, hauteur ignorée, pas de ligne de tir. Déplacement volontaire (Coincé l'empêche). Arriver sur une flèche la déclenche.
- **Trajets qui traversent** (Récit des Tempêtes, Sprint Électrique, Tango) : le joueur trace le trajet case par case. **Tango** traverse comme Récit des Tempêtes : personnages **et** obstacles destructibles. Hauteurs (monter d'1 niveau au plus, dégâts en descendant) et sens uniques comme une marche. Une flèche sur le trajet l'arrête et déplace le personnage, comme une marche.
- **Charge** : s'arrête aussi devant une case trop haute ou un sens interdit ; une descente fait les dégâts habituels ; une flèche arrête la charge et déplace le personnage.

### Cartes jouées sur le plateau (moteur)
- Une carte vise une **case** (portée de la carte ou de l'arme, ligne droite, portée en carré, ligne de tir, hauteurs : §3). « Soi » : le lanceur ; « trajet » : le joueur trace le trajet ; Charge : le joueur choisit la direction.
- Un **obstacle destructible** touché par une carte subit la valeur du jet (Rage comprise sur une attaque), sans block ni multiplicateur.
- Une **COMPÉTENCE** compte comme « à distance » pour les règles de hauteur si sa portée max dépasse 1 case.
- **Harpon** : comme le Grappin, la cible **survole les trous** pendant l'attraction ; elle ne chute que si elle termine sur un trou.
- **Recul d'Esquive !** : comme un pas de marche (pas sur un trou, ni sur une case trop haute ou en sens interdit, dégâts en descendant, une flèche agit).

### Déplacement forcé
Gratuit en PM. S'arrête sur la **dernière case libre** du trajet (obstacle, case occupée, sens interdit, case 2 niveaux plus haute).
- Le **bord du plateau** (ou une case « pas de case » `-`) arrête un déplacement forcé comme un obstacle indestructible : collision.
- Une **flèche** traversée l'arrête aussitôt et le déplace d'1 case (§3, Déplacement immédiat).

### Trous et chute
- Un personnage **poussé dans un trou**, ou qui **termine un déplacement forcé sur un trou**, **chute** : il s'arrête dans le trou (le reste de la distance est perdu, pas de collision) et subit **10 dégâts physiques**, origine **chute**.
- Exception : un effet peut autoriser à **survoler** les trous pendant un déplacement (Ailes de Vampire en déplacement volontaire, cible du Grappin). Seule la case d'arrivée compte alors.
- Seuls ces **10 dégâts** comptent, **quelle que soit la hauteur** du trou : pas de dégâts de chute de hauteur en plus.
- Les dégâts de chute passent par le block. Ils ne déclenchent pas de réaction. (Descendre d'une hauteur n'est pas une chute dans un trou : voir Hauteurs, §3.)
- S'il survit, le personnage **quitte le plateau** : il ne peut être ni ciblé ni touché, et ne bloque rien. Il **réapparaît au début de son prochain tour** (étape 0, §5) sur la dernière case où il se trouvait avant de tomber.
- Case occupée : le jeu choisit **tout seul** la case libre et marchable **la plus proche** (à égalité : droite, gauche, bas, haut, puis la première dans l'ordre de lecture de la grille).
- Un personnage Coincé ne bouge pas quand on le pousse : il subit la collision normale et ne chute pas (R = toute la distance : poussé de 2, il subit 3 + 1 = 4).
- Les obstacles destructibles, fixes, ne chutent jamais.

### Poussée et collision
1. **Distance** = valeur de la carte + bonus du pousseur + modificateurs du poussé, jamais sous 0. À 0 : aucun trajet, ni collision ni dégâts.
2. **Trajet** case par case jusqu'à la distance ou l'obstacle. En cas de collision, **R** = nombre de cases non effectuées (la case de la collision compte pour 1).
3. **Dégâts de collision** = `3` (constante, modifiable par effets) `+ (R − 1)` `+ bonus de dégâts du pousseur`. Calculé une seule fois.
4. Chaque victime applique ses **modificateurs défensifs**, puis son **block**.

- Le poussé s'arrête sur la case libre avant l'obstacle, et **les deux** subissent les dégâts.
- **Obstacle destructible** : subit les dégâts. **Indestructible** : seul le poussé subit. Un obstacle détruit (0 PV) laisse une case de **sol**, à la **même hauteur**.
- Alliés et obstacles destructibles concernés comme tout le monde.
- Dégâts : **physique**, origine **collision**. Le block les absorbe.
- Modificateurs possibles côté pousseur **et** côté poussé (distance, dégâts).
- La collision est un événement qui peut déclencher des réactions.

Exemples : A pile sur B : 3. A devait aller 1 case plus loin : 4. A au contact de B et poussé de 4 : 3+1+1+1 = 6.

---

## 10. États

Trame : nom, déclenchement, durée, cumul, retrait, type, exemple chiffré.

| État | Type | Effet | Durée | Cumul | Retrait |
|---|---|---|---|---|---|
| Poison | négatif | X dégâts au début du tour | −1 à chaque application | additionné | cartes spécifiques |
| Brûlure | négatif | X dégâts de feu au début du tour | jusqu'à la fin du combat | additionné | effets de glace appliqués au porteur |
| Rage | positif | +X à chaque dégât d'une attaque jouée, dans son élément | fin du tour du porteur | additionné | fin du tour |
| Coincé | négatif | tenu par un ennemi adjacent : bloque tout déplacement ; collision en cas de déplacement forcé | fin du tour, défausse d'une ATTAQUE, ou la source n'est plus adjacente | max 1 | défausse d'une carte ATTAQUE |
| Désarmé | négatif | aucune carte ATTAQUE jouable | prochain tour du porteur | max 1 | fin de ce tour |
| Gel | – | mis de côté | | | |

### Poison (négatif)
- **Début du tour du porteur** : X dégâts, puis X diminue de 1. À 0, l'état s'arrête.
- Les valeurs s'additionnent. Retrait par cartes spécifiques.
- Dégâts : élément poison, origine état, **ignorent le block**, aucune réaction possible.

### Brûlure (négatif)
- **Début du tour du porteur** : X dégâts de **feu**. Dure jusqu'à la fin du combat ou jusqu'à retrait. Les valeurs s'additionnent. Ignore le block.
- **Retrait** : baisse de la valeur de chaque effet **glace appliqué au porteur**, au moment où il s'applique :
  - **block de glace gagné** : baisse de la valeur du block, **au moment où il est gagné**. Garder ce block ensuite ne protège pas de la Brûlure.
  - **dégâts de glace subis** : baisse de la valeur du coup lue **avant les multiplicateurs** (après jet, bonus, Rage et plancher), bloqué ou non. Une cible **immunisée** ou **résistante** à la glace s'éteint donc quand même.
  - dégâts de glace infligés à un autre : aucun effet.
  - coup **annulé par une réaction** : aucun effet.
- Jamais sous 0. À 0, l'état s'arrête.
- Exemple : Brûlure 6, 5 block, faible à la glace (×2), subit un coup de glace de 4 : la Brûlure baisse de 4 (reste 2), le coup fait 8, le block en absorbe 5, 3 passent en PV.

### Rage (positif)
- **Chaque dégât infligé par une attaque jouée** reçoit +X, **dans son propre élément**.
- Cumul additionné. Disparaît à la **fin du tour du porteur** (reçue hors tour : fin de son prochain tour).
- S'ajoute à chaque instance, sur chaque cible (zones comprises). N'ajoute pas de composante absente (arme physique : pas de Rage magique).
- Avec 1 Rage : 1 physique × 3 coups = 6. 1 physique + 1 glace = 2 physique + 2 glace.

### Coincé (négatif)
- **Principe** : un ennemi vous **tient** au corps à corps et vous empêche de partir.
- **Condition** : Coincé ne peut être posé que si le porteur est **adjacent** (4 directions) à la **source** de l'état, et que cette source est un **ennemi** du porteur (jamais un allié ni un obstacle). Sinon, rien n'est posé.
- **Fin immédiate** : Coincé disparaît dès que la source n'est plus adjacente au porteur : la source se **déplace** (volontairement ou non), **meurt**, ou **chute** dans un trou.
- **Cumul** : max 1. Un nouveau Coincé remplace l'ancien (nouvelle source). **Durée** : jusqu'à la fin du tour du porteur, ou jusqu'à la défausse d'une carte ATTAQUE. Reçu hors tour : reste jusqu'à la fin de son prochain tour.
- **Déplacement volontaire** : **absolument tout** déplacement est bloqué. Au moment où le personnage tente de bouger, l'interface lui demande de **défausser une carte ATTAQUE** de son choix (gratuit) : l'état est retiré et le déplacement continue. S'il n'en a pas ou refuse, il clique sur **« Retour »** et ne bouge pas.
- Un déplacement issu des cartes ou effets du porteur lui-même est traité comme volontaire.
- **Réactions de déplacement** (Esquive !) : ne se déclenchent pas, restent armées.
- **Déplacement forcé extérieur** (poussée, carte d'un allié ou ennemi, glissade, effet de case) : le porteur **ne bouge pas** et subit des dégâts de collision avec **R = la distance totale** : `3 + (R − 1) + bonus du pousseur`, puis modificateurs défensifs et block. **Seul le porteur** est touché. Physique, origine collision. Coincé n'est pas retiré par ces dégâts.
- Distance 0 (poussée annulée ou réduite à 0) : aucun dégât.
- Un coup annulé par une réaction n'applique pas Coincé.
- **Minions** : peuvent être Coincés. Un minion Coincé ne peut pas se déplacer volontairement jusqu'à la fin de son tour (il n'a pas de main à défausser). Déplacement forcé : il subit la collision.

### Désarmé (négatif)
- **Effet** : le porteur ne peut jouer **aucune carte ATTAQUE**.
- **Durée** : son **prochain tour** uniquement ; disparaît à la fin de ce tour.
- **Cumul** : max 1.
- **Source actuelle** : après avoir joué la carte **Lancer**.

### Obstacles et états
Les obstacles destructibles **ne reçoivent aucun état** (ils n'ont pas de tour). Une carte qui pose un état sur les entités touchées ne l'applique qu'aux personnages.

### Gel
Mis de côté pour le moment.

---

## 11. Équipements et tatouages

- **5 emplacements**, sans catégories : n'importe quel équipement dans n'importe quel emplacement.
- Un ÉQUIPEMENT peut être équipé au moment où il est reçu (récompense, achat, autre) et son bonus est **permanent**. Il reste équipé après le combat.
- Si les 5 emplacements sont pleins, il faut **défausser** un équipement, qui est **converti en or** pour le joueur concerné. Défausser un équipement, c'est le **retirer** (déclenche les effets « au retrait »).
- **Pas de doublon** : un porteur ne peut pas avoir deux fois le même équipement. S'il en reçoit un qu'il a déjà, le nouveau **remplace** l'ancien, qui est défaussé et converti en or.
- **Pas de boucle** : les dégâts d'origine **équipement** ne déclenchent ni équipement ni réaction (même principe que « une réaction ne déclenche jamais de réaction »).
- **Malus « à l'équipement »** (Œil et Crocs de Vampire) : les dégâts passent par le block et peuvent tuer, avec une confirmation (« Cet équipement vous tuera »).
- Données : `data/equipements.csv`. Champs : `id, nom, effet_permanent, declencheur, effet_declenche, condition, malus, valeur, description`.

### Liste des équipements (v0.3)
| Équipement | Permanent | Déclenché | Malus | Or |
|---|---|---|---|---|
| Ailes de Vampire | +1 PM par tour. Survole les trous | Tuer un personnage : +3 PM | – | 20 |
| Amulette Givre | – | Perdre des PV par une attaque : 1 glace à l'attaquant, s'il est à 1-3 cases | – | 30 |
| Amulette des Alizées | +1 PM par tour | – | – | 30 |
| Plastron de Givre | – | Premier gain de block pendant votre tour : +4 block de glace | – | 20 |
| Topaze Étincelante | +1 PA par tour | 1re carte ATTAQUE du tour : +1-5 foudre par coup | 1 foudre subi après cette carte | 70 |
| Saphir de Givre | – | Début du tour : +2 block de glace | – | 40 |
| Cape des Ombres | Traverse les personnages | – | – | 40 |
| Cape du Zéphyr | +2 PM par tour | – | – | 30 |
| Anneau foudroyant | +1 carte piochée par tour | – | – | 60 |
| Œil de Vampire | – | Tuer un personnage : +4 PV (1 fois par tour) | 5 Ténèbres à l'équipement | 50 |
| Couronne de Petrikov | – | Perdre des PV : 2 glace à tous les autres personnages à 1-3 cases | 2 glace au porteur quand elle est retirée | 70 |
| Rubis de Salamandre | – | 1re carte ATTAQUE du tour : +2-6 feu par coup | – | 60 |
| Crocs de Vampire | – | Faire perdre des PV à un personnage : +1 PV | 5 Ténèbres à l'équipement | 40 |
| Crystal Coloré | +2 aux dégâts magiques de vos attaques | – | – | 60 |
| Œil d'Elfe | +2 DEX | – | – | 30 |
| Langue de Nain | +2 FOR | – | – | 20 |
| Brassards Brûlants | – | Voir précisions | – | 50 |
| Masque de l'Assassin Shabi | +1 DEX, +1 PA par tour | – | – | 40 |
| Le Nekololicon | Immunité aux Ténèbres. Texte : « Vous irez en enfer. » | – | – | 70 |

### Précisions
- **Ailes de Vampire** : le porteur peut **traverser les trous** lors de ses déplacements volontaires (trajets de Récit des Tempêtes et Sprint Électrique compris), sans jamais s'y arrêter. Les +3 PM sont gagnés immédiatement. Gagnés hors tour : ils restent jusqu'à la fin du prochain tour du porteur. Pas de limite par tour.
- **Amulette Givre** : se déclenche à chaque **coup** d'attaque qui fait **perdre des PV** au porteur (Combo : jusqu'à 3 fois). Un coup entièrement bloqué ne la déclenche pas. Distance mesurée depuis l'attaquant, sans ligne de tir.
- **Plastron de Givre** : seul le block gagné **pendant le tour du porteur** compte. Le block du Saphir compte : à eux deux, 2 + 4 = 6 block de glace au début du tour. Les 4 block du Plastron ne le redéclenchent pas.
- **Saphir de Givre** : le block arrive **après** la résolution des états (§5) : la Brûlure inflige ses dégâts d'abord, puis le block de glace la réduit.
- **Topaze Étincelante / Rubis de Salamandre** : automatique sur la 1re carte ATTAQUE du tour. Le bonus est une instance de plus sur **chaque coup**, avec un jet par coup (Combo : 3 jets). Sur une zone, un seul jet pour toute la zone. Le 1 foudre de la Topaze est subi après la carte et passe par le block.
- **Cape des Ombres** : déplacements **volontaires** uniquement. On peut traverser un personnage, jamais un obstacle, et on ne s'arrête jamais sur une case occupée. Une poussée s'arrête toujours devant un personnage.
- **Œil / Crocs de Vampire** : « tuer » ou « faire perdre des PV » ne concerne que les **personnages**, jamais un obstacle. Crocs : +1 PV **par coup et par personnage** qui perd des PV, sans limite (une zone qui touche 3 ennemis donne +3). Les soins ne dépassent jamais les PV max.
- **Couronne de Petrikov** : se déclenche à chaque perte de PV du porteur, quelle qu'en soit la cause (attaque, poison, brûlure, collision), sauf les dégâts d'équipement. Touche **tous** les personnages à 1-3 cases, alliés compris, jamais les obstacles.
- **Crystal Coloré** : +2 sur **chaque instance magique** (feu, glace, foudre, ténèbres) des attaques jouées par le porteur, bonus de la Topaze et du Rubis compris. Ex. Lame Incandescente : 2 physique + 4 feu. Ne s'applique ni aux états, ni aux collisions, ni aux dégâts d'équipement.
- **Brassards Brûlants** : conditions : le porteur a **0 PA** et a joué **au moins une** carte ce tour, uniquement des cartes ATTAQUE. Sa prochaine carte ATTAQUE de ce tour coûte alors **1 dégât de feu par PA** au lieu des PA. Le coût en PM se paie normalement. Ce feu **passe par le block**, et une **immunité au feu** rend la carte gratuite. Une fois par tour. Peut tuer (règle des cartes qui coûtent des PV, avec confirmation).
- **Le Nekololicon** : immunité totale aux Ténèbres (×0) : coûts en PV de Ténèbres, Rapière Maudite, malus des Vampires compris.
### Tatouages
- **3 par héros**, tirés au hasard à la création dans toute la liste, **sans doublon**. Bénédictions et malédictions sont mélangées ; les combinaisons absurdes sont permises (une immunité l'emporte sur une faiblesse).
- Liés au héros jusqu'à sa mort. Intervention Divine en ajoute un 4e, jamais un tatouage déjà possédé.
- Les effets « à la réception » se déclenchent à la création ou quand le tatouage est reçu plus tard.
- Données : `data/tatouages.csv`. Liste de grossièretés partagée (Tourette, Serment de Pureté) : `data/insultes.csv`.

| Tatouage | Effet | Texte |
|---|---|---|
| Albinos | Feu subi ×2, feu infligé ×2 | « Attention au soleil » |
| Amnésique | 4 cartes au hasard du deck deviennent Épuisées pour la partie | « Hein ? » |
| Tourette | +1 FOR. Une grossièreté insérée dans la description de chaque carte | « BORDEL DE MERDE! » |
| Serment de Pureté | +1 FOR, +1 DEX. Perdez 1 PV en jurant ou en tuant un personnage | « F...fichtre. Jurer et tuer vous coûtera 1 PV » |
| Ambidextre | Deux armes équipées, on alterne pendant son tour | « Être versatile, c'est bien. » |
| Apathique | −2 FOR, −2 DEX. Début du tour : +3 block | « Meh... » |
| Œil du Maudit | +2 DEX. Portée max des attaques −1 (sauf portée 1) | « Je vois en détail, mais pas de loin. » |
| Insensibilité Congénitale | PV et PV max affichés « ? » | « Vous ne ressentez pas la douleur. » |
| Chasseur | Attaques à distance : +2 dégâts par coup, +1 portée max | « La marque d'Orion. » |
| Colon irritable | Bruit de pet en jouant une carte « Potion » | « C'est pas moi. » |
| Double Tranchant | Physique subi ×1,5, physique infligé ×1,5 | « Ça va faire mal. » |
| Dyslexiuqe | Impossible de jouer une carte « Parchemin » | « J'ai d'autres talnets ok ? » |
| Endomorphe | +1 FOR. Poussées et attractions subies −1 | « 214 kg sans équipements. » |
| Bonne Santé | +5 PV max | « Vous êtes plein de vitalité ! » |
| Faiblard | −2 FOR | « Il fallait faire des pompes » |
| Marque de la Foudre | Foudre subie ×2. Début du tour : pioche +1 | « Attendez, je suis pas censé résister à la foudre avec ça ? » |
| Malédiction du Gel | Glace subie ×2. Début du combat : +6 block de glace | « Il fait froid non ? » |
| Marque Bestiale | +2 FOR | « La force et l'odeur du fauve. » |
| Athlétique | +1 FOR, −2 DEX. Après chaque carte ATTAQUE : pousse la cible d'1 case | « Gros pecs ! » |
| Gracieux | Immunisé à Coincé. 1re foudre infligée du tour : pioche 1 | « Quelle grâce ! Quelle élégance ! » |
| Ectomorphe | +1 DEX. Chaque coup d'attaque reçu vous pousse d'1 case | « Attention aux coups de vent » |
| Hémophile | Début du tour : perdez 1 PV si PV < max et PV > 5 | « Faut pas se couper. » |
| Hypocondriaque | Poison subi ×2 | « Vous avez tendance à exagérer » |
| Corps Catalyseur | Magie subie ×2. +2 sur chaque instance magique de vos attaques | « Vous amplifiez la magie. » |
| Marque de la Terre | Immunisé à la foudre. −1 PM par tour | « Vous êtes leeeeeent... » |
| Bénédiction Magique | 1re magie infligée du tour : +3 | « Le signe d'un mage talentueux » |
| Maladroit | −2 DEX | « Faites attention ! » |
| Os de Verre | −5 PV max | « Vous êtes fragile » |
| Pyromane | Feu subi ×2. Infliger du feu pendant votre tour : +1 PV, +1 Rage | « Faut pas se brûler » |
| Bénédiction des Flammes | Immunisé au feu | « Mon père a baisé un dragon je crois... » |
| Riche Héritier | À la réception : 2 Trésors privés, +50 or | « Vous êtes né au bon endroit » |
| Pauvre Manant | L'or reçu est perdu, jusqu'à 30 or perdus ainsi | « L'esclave moderne n'a plus de chaînes. » |
| Devin | Cliquer sur la pioche montre la prochaine carte | « Je vois. » |
| Vampire | Tuer un personnage : +3 PV | « Vous êtes maudit ! » |
| Bénédiction des Vents | +1 PM par tour. PM tombés à 0 : +1 PA (renouvelable) | « Vous êtes rapide » |

### Précisions sur les tatouages
- **Albinos / Double Tranchant** : voir les multiplicateurs de l'attaquant (§8). Côté subi : toutes origines, Brûlure comprise.
- **Amnésique** : 4 cartes **au hasard** (RNG seedé) parmi celles qui ne sont pas déjà Épuisées, choisies à la réception du deck de base, ou dans le deck du moment si le tatouage est reçu plus tard.
- **Tourette** : un mot tiré au hasard dans `insultes.csv`, inséré **une fois** entre deux mots aléatoires de la description de chaque carte, puis fixe. Purement visuel, sauf avec le Serment.
- **Serment de Pureté** : perdez 1 PV (peut tuer) quand vous **tuez un personnage**, et quand vous **jouez une carte dont la description contient une grossièreté** de la liste (effet de Tourette). Déclencheur « écrire une grossièreté dans le chat » : en attente du chat.
- **Ambidextre** :
  - La 2e arme est tirée au hasard à la réception du tatouage. Les deux armes sont affichées côte à côte, l'arme active un peu plus grande. Pendant son tour, on clique sur l'autre pour la rendre active, sans limite. Hors tour, l'arme active est la dernière utilisée.
  - Nouvelle Arme! remplace l'arme **active**.
  - Effets de début et de fin de combat : ceux des **deux** armes (Lancer de la Lance, Trésor de la Pelle…). En combat, seuls le passif et la portée de l'arme **active** comptent.
- **Apathique** : block normal, gagné à l'étape « effets de début de tour » (§5).
- **Œil du Maudit / Chasseur** : cartes ATTAQUE uniquement. Ils modifient la **portée max** ; le min ne bouge jamais et le max ne descend jamais sous le min (2-3 avec −2 → 2-2). Une attaque à portée 1 ou « soi » n'est pas touchée par l'Œil. Chasseur : attaques **à distance** seulement (§3) ; +2 par coup dans l'élément principal de l'attaque (physique s'il y en a, sinon l'élément de la carte). Les deux ensemble s'annulent sur la portée.
- **Insensibilité Congénitale** : PV cachés **à tout le monde, porteur compris**. La confirmation « cette carte vous tuera » ne s'affiche pas.
- **Endomorphe / Ectomorphe** : modificateur côté poussé (§9), attractions comprises. Ectomorphe : chaque coup d'attaque qui touche le porteur (non annulé) le pousse d'1 case dans le sens attaquant → porteur (Combo : 3 poussées ; les coups suivants frappent la case vide). Les deux ensemble : aucune poussée.
- **Malédiction du Gel** : 6 block **de glace** au début du combat, qui restent jusqu'à la **fin du premier tour** du porteur.
- **Athlétique** : après chaque carte ATTAQUE, le personnage de la **case ciblée** est poussé d'1 case (pas la zone), une fois par carte. Rien si le coup est annulé ou si on se cible soi-même.
- **Gracieux** : 1re fois de chaque tour que le porteur inflige de la foudre (bloquée comprise, toute origine, bonus de la Topaze compris) : pioche 1.
- **Hémophile** : la perte a lieu à l'étape des états (§5).
- **Corps Catalyseur** : comme Crystal Coloré, cumulable avec lui (+4).
- **Marque de la Terre** : voulu, le héros tombe à 0 PM par tour.
- **Bénédiction Magique** : +3 sur la première instance magique de la première attaque du tour qui inflige de la magie, pour toutes les cibles de ce coup.
- **Pyromane** : +1 PV et +1 Rage **une fois par carte** qui inflige du feu, après la carte. La Rage dure jusqu'à la fin du tour.
- **Riche Héritier** : Trésors **privés** (comme la Pelle).
- **Pauvre Manant** : toute entrée d'or compte (récompenses, conversions, Larcin…). Ex. reste 10 à perdre, reçoit 50 : perd 10, garde 40.
- **Devin** : rien à voir si la pioche est vide (la défausse n'est mélangée qu'au moment de piocher).
- **Bénédiction des Vents** : +1 PA chaque fois que les PM tombent à 0 (déplacement ou coût de carte), s'il en a dépensé au moins 1 depuis le dernier déclenchement.

---

## 12. Récompenses, économie

### Vocabulaire
**Trésor** = une carte proposée en récompense (fin de combat, événement...) : carte de deck, **équipement** ou **arme**.

### Récompense de boss
- **Or de départ d'un héros : 0.**
- De l'**or** (défini par le boss), versé à **tous** les héros.
- Un **choix de X Trésors** (X défini par la carte boss ou l'événement), plus les Trésors que le boss a trouvés en **fouillant** pendant le combat (§3). Chaque héros peut en prendre **1** (sauf modificateur), quel que soit le nombre de héros.
- **Trésors privés** (ex. Pelle) : tirés en plus, visibles et prenables par un seul héros, hors du choix commun.
- Chaque héros marque sa carte dans **sa couleur** (rouge, bleu, jaune, vert, mauve, dans l'ordre des joueurs). Il peut changer sa sélection tant que le choix n'est pas validé. Le choix est validé quand tous ont choisi. Les Trésors non pris sont défaussés.
- Pour chaque Trésor obtenu : **ajout au deck** (ou équipement, §11) ou **conversion en or** à sa valeur.
- **Arme** prise en Trésor : elle **remplace** l'arme du héros ; l'ancienne est perdue sans or (comme Nouvelle Arme!). L'or de cette conversion va **uniquement** au héros qui a décidé.
- **Conflit** sur un même Trésor, départage dans l'ordre : le moins de **PV** (à la fin du combat), puis le moins d'**or**, puis la plus forte **initiative** du combat précédent. Le perdant choisit parmi les Trésors restants, ou repart sans rien. Hors combat, on compare les PV du moment.

### Marchand
- Prix = valeur de base × 1,5, arrondi à la **dizaine supérieure** : `ceil(valeur × 1.5 / 10) × 10`. Exemples : 20 donne 30, 12 donne 20.
- Pas assez d'or : achat impossible. Marchandage : plus tard.
- Jamais vendus : Pillage!, Nouvelle Arme!.
- Revendre une carte rapporte sa valeur pleine (pas d'abus possible puisque l'achat coûte +50 %).

---

## 13. Plan de développement

| Phase | Contenu |
|---|---|
| 1 | Moteur de combat **sans plateau** (1 à 5 héros vs 1 boss, console/logs) : PV, PA, pioche/défausse, cartes, états, dégâts, réactions **(terminée)** |
| 2 | Plateau, déplacement, pathfinding, ligne de tir, zones, poussée/collision **(terminée)** |
| 3 | Interface visuelle minimale (placeholders) **(en cours)** |
| 4 | IA du boss et des minions, puis IA des héros |
| 5 | Équipements et tatouages |
| 6 | Donjon procédural, récompenses, shop |
| 7 | Contenu (héros, boss, cartes, événements, sons et musique) |
| 8 | Graphismes et animations **(commencée en parallèle, voir `docs/assets.md`)** : direction artistique, sprites (cases, héros, boss, minions), animations, effets visuels, icônes, habillage de l'interface. Le rendu lit les événements de l'Engine, les placeholders de la Phase 3 sont remplacés au fur et à mesure |
| 9 | Multijoueur réseau (en dernier) |

**Écran de combat (Phase 3)**, choix **(défaut)** en attendant les phases suivantes :
- Les héros sont joués par des humains **à tour de rôle sur le même écran** (hotseat) ; le boss et les minions par un pilote simple, remplacé par l'IA en Phase 4. Les cases B du boss sont tirées au hasard (avec la graine).
- Avant le combat : choix de la salle, du boss, du nombre de héros (1 à 5) et de l'arme de chaque héros, puis chaque héros choisit sa case H (ou « placement au hasard »).
- Pendant son tour : cliquer une case bleue pour marcher (le chemin s'affiche au survol) ; cliquer une carte, puis une case orange (la zone touchée s'affiche au survol). Une carte « sur soi » se joue dès le clic. Trajets : tracer case par case puis « Valider ». Clic droit ou Échap : annuler ; Entrée : fin du tour. Molette : zoom ; clic du milieu : déplacer la vue.
- Les mains de tous les héros sont visibles (l'information cachée en hotseat reste un point ouvert, §14).
- Fiche du personnage : les PA et PM sont affichés en plus gros que le reste.
- **Animations temporaires** (repères visuels pour tester la maquette, elles seront retirées) :
  - **Attaque** (carte ATTAQUE ou attaque d'un minion) : le personnage fait un léger mouvement vers la case attaquée, et les cases touchées sont en **surbrillance rouge** pendant environ **1/8 de seconde**.
  - **Compétence** : le personnage fait un **petit saut** sur place.
  - Les animations se jouent **une par une**, dans l'ordre des événements ; les chiffres de dégâts et de soins suivent. Le boss et les minions attendent la fin d'une animation avant de continuer leur tour.
  - Les cartes RÉACTION n'ont pas d'animation **(défaut)**.

**Jalon visé : Phase 1 fonctionnelle**, avec des tests automatiques sur les dégâts, la collision, les réactions et les états. Les exemples chiffrés de ce document servent de cas de test.

---

## 14. Points ouverts

1. **États** : Gel et tous les autres à décrire.
2. **Score** de fin de partie.
3. **Héros** : différences entre héros.
4. **Donjon** : types de salles, événements, condition de victoire ou de sortie.
5. **Valeur des cartes** (or), contenu du marchand, marchandage. Valeur de la **Lance** et de la **Pelle**.
6. **Arme** : fixe pour la partie ? tirage aléatoire ou liée au héros ?
7. **Information cachée en hotseat** (mains des joueurs, main du boss humain, entités invisibles dans le brouillard).
8. **Périmètre de la V1** : 1 boss, 2 héros, une arène, un combat.
9. **Liste complète des cartes**, équipements et événements (à fournir).
10. **Chat** en jeu : à concevoir (déclencheur « jurer » du Serment de Pureté).
11. **CaC / Distance** : confirmer l'étiquette de chaque arme et carte d'attaque (valeurs de départ dans les données).

---

## 15. Décisions techniques (Phase 1)

Reprises du cadrage Phase 1 (GDD v0.2 du dépôt), mises à jour avec les règles décidées depuis.

| Sujet | Décision |
|---|---|
| Langage / tests | GDScript (typage statique) / GUT |
| Langue | Code en anglais ; GDD et données en français |
| Pioche vide | Remélange de la défausse (RNG seedé) |
| Main max | 10 cartes, l'excédent pioché va en défausse |
| Coups multiples | N coups = N résolutions ; une réaction n'affecte que le coup déclencheur (§7) |
| PA/PM/Rage hors tour | Utilisables jusqu'à la fin du prochain tour du porteur (§5) |
| Coût en PV | Perte directe, pas un dégât (§6) |
| Esquive ! sans plateau | Annulation seule (avec le plateau : annulation et recul) |

**Remplacé par des décisions plus récentes** (ne plus appliquer la version du cadrage) :
- **Mort d'un héros** : n'est plus définitive. Il revient après une victoire avec 30 % de ses PV max (§5).
- **`effet_de_carte`** : n'est plus traité comme une attaque. Seules les cartes ATTAQUE ont l'origine « attaque » (Rage, bonus d'attaque, Parade !, Barrière de Glace) ; une COMPÉTENCE qui inflige des dégâts (Potion Vampirique) ne l'est pas (§6).
- **Valeurs de test** (héros 40 PV, épée de test, boss 120 PV, `cards.csv` provisoire) : remplacées par les vraies données de `data/` (héros 25 PV, boss de `boss.csv`, cartes de `cards.csv`).
