# GDD : Jeu de cartes tactique (deckbuilding + grille isométrique)

> **Statut : v0.2, document vivant.** (v0.2 : décisions de cadrage Phase 1, voir §15.) Contient les règles validées et, en fin de document, les points encore ouverts.
> Les sections marquées **(défaut)** sont des propositions retenues par défaut, modifiables.
> Les cartes, équipements, tatouages et boss cités sont des **exemples**, pas du contenu final.

---

## 1. Vision

Jeu de combat **tour par tour** avec **deckbuilding** (type Slay the Spire) sur **plateau en grille isométrique** (type Dofus). 1 à 5 héros affrontent 1 boss et ses minions.

On peut jouer un **HÉROS** ou un **BOSS**. Chaque personnage a des PV et meurt à 0.

### Modes de jeu (choisis au début de la partie)
1. Joueur HÉROS vs BOSS (ordi)
2. Joueur HÉROS + HÉROS vs BOSS (ordi)
3. HÉROS (ordi, jusqu'à 5) vs joueur BOSS
4. Plusieurs joueurs HÉROS (jusqu'à 5) vs BOSS

Les PV et attaques du boss **scalent** avec le nombre de héros (formule à définir, voir §14).

### Boucle de jeu (méta)
Les héros traversent un donjon procédural (map par map), tuent le boss de chaque map, rencontrent des événements, jusqu'à la salle du trône (victoire) ou une sortie. Après chaque combat : de l'or, qui sert à acheter des cartes à ajouter au deck.

---

## 2. Stack et architecture

- **Moteur : Godot 4** (GDScript, ou C# si préféré). 2D isométrique. Export PC + Mac pour Steam.
- **Séparation stricte en trois couches :**
  - **Engine** : toutes les règles. Ne sait pas qui pilote quoi, ne connaît ni l'affichage ni le réseau.
  - **Input Layer** : humain local, IA, plus tard réseau. Un personnage reçoit des *actions*, sans savoir si la source est un humain ou une IA.
  - **Render Layer** : affichage uniquement. Ne modifie jamais l'état directement.
- **Événements** : l'Engine émet un événement à chaque changement (`PA_changed`, `PV_changed`, `card_played`, `collision`...), en **signals** Godot. Le rendu les consomme dans une **file** et les rejoue dans l'ordre (animations, temps réel visible pour les valeurs reçues hors tour).
- **Nombre de joueurs variable** (1 à 5 héros) : jamais "2 héros" en dur, toujours une liste.
- **RNG seedé** : un seul générateur aléatoire, avec graine, pour initiative, direction aléatoire, donjon, pioche. Permet de rejouer un combat à l'identique (debug) et prépare le multijoueur.
- **Data-driven** : cartes, armes, équipements, tatouages, états, boss sont des **données** (CSV/JSON), pas du code. Équilibrer = modifier une cellule. Constantes globales (ex. le `3` de la collision) dans un fichier de réglages.
- **Multijoueur réseau : en dernier.** On développe d'abord en solo/hotseat. Le serveur réutilisera le même Engine.
- **Langage : GDScript** (typage statique). **Tests : GUT** (Godot Unit Test), exécutables en ligne de commande.
- **Langue** : code, identifiants et commentaires en **anglais** ; GDD, données de cartes (noms, descriptions) et échanges en **français**.

---

## 3. Plateau et map

### Grille et rendu isométrique
- Tuile de sol : losange **2:1**. Taille de travail : **256×128 px** (empreinte au sol).
- Chaque tuile est une image unique contenant le dessus et les faces latérales ("bloc"). Canevas de référence : **256×328 px** (128 de losange + 200 de face), losange toujours au même endroit en haut. Les tuiles fines laissent le bas transparent.
- Origine de la tuile : pieds / losange du dessus aligné sur la cellule. À régler **une seule fois** dans le TileSet (mode isométrique, cellule 256×128).
- Position écran d'une case (colonne c, ligne r) : `X = (c − r) × 128`, `Y = (c + r) × 64`.
- Filtrage de texture **linéaire** (dessin vectoriel lissé, pas du pixel art). Zoom géré par la `Camera2D`. Tous les assets à la même échelle.
- **Sol** : `TileMapLayer`. **Objets (buissons, rochers, arbres)** : scènes placées sur la grille. **Persos et objets dans le même conteneur Y-sorted**, avec **point d'ancrage aux pieds** (point de tri du décor légèrement décalé vers le bas de la case).
- Décor animé : boucle "idle" légère (vent, idéalement via shader avec phase décalée par instance) et animation "rustle" déclenchée quand un personnage entre dans la case. Formats : PNG transparents, spritesheet ou dossier de PNG numérotés.
- **Trous** : une case vide laisse voir les faces des cases du fond, avec un calque "vide/fond" sombre en dessous. La case est non marchable.

### Données de map (séparées du rendu)
Chaque case est une donnée, l'affichage est généré à partir d'elle :
`x, y, z (hauteur), type_sol, marchable, obstacle {destructible, PV}, entrées_autorisées, effet_de_case`

- **Hauteur** : champ `z` présent dès la V1, **toujours 0**. Coordonnées de jeu en **(x, y, z)**. Règle de dénivelé prévue mais **désactivée** en V1.
- **Sens unique** : une case peut n'être franchissable que depuis certaines directions (`entrées_autorisées`). Le pathfinding utilise un graphe orienté. Exemples : glissade, rebord.
- **Mouvement forcé de case** possible (la glissade peut emporter le personnage plus loin).
- Pathfinding (A*) : **4 directions**. Les mêmes règles valent pour joueurs et IA.
- Maps procédurales : **salles préfabriquées** assemblées par un script.

---

## 4. Entités

### Héros
PV, PM, PA, deck, une **arme** (§8), stats **FOR** et **DEX**, équipements, **3 tatouages** tirés au sort à la création (bonus/malus liés au héros jusqu'à sa mort).

### Boss
PV, PM, PA, deck (ATK, DEF, COMPÉTENCE, ÉQUIPEMENT), **deux passifs** : un propre au boss, un qui permet d'invoquer des minions. Il a aussi une arme et les stats FOR/DEX pour que le moteur de dégâts soit identique.

### Minions
Contrôlés par le boss, jouent **pendant le tour du boss** avec ses cartes et ses PM. Stats actuelles : **1 PA, 1 PM, 1 PV** (à revoir).

### Obstacles
Fixes. **Destructibles** (ont des PV, subissent les dégâts comme un personnage, disparaissent à 0 PV) ou **indestructibles**.

### Initiative
Stat à **0 pour tout le monde** (héros, monstres, PNJ). Modifiable par équipement/arme. Égalité : tirage aléatoire. L'ordre est **fixé au début du combat** et ne change plus, puis relancé au combat suivant.
Le boss joue **un seul tour** par round, avec ses minions.

---

## 5. Tour de jeu

> "Si un effet s'applique" = une carte ÉQUIPEMENT, TATOUAGE, ARME ou COMPÉTENCE peut modifier la valeur.

### Début du tour d'un personnage (dans cet ordre)
1. La **réaction armée** non déclenchée est défaussée.
2. Le **block** disparaît (sauf effet).
3. Défausse de la main (sauf effet).
4. **États** résolus (poison, brûlure...). Les dégâts d'état ignorent le block. Si un état tue le personnage : son tour est sauté et on vérifie la fin du combat.
5. **+3 PA** (ou plus si un effet s'applique). Les PA s'**ajoutent** à ceux déjà reçus hors tour.
6. **+1 PM** (ou plus, idem).
7. **Pioche 5 cartes** (ou plus).

### Pendant le tour
- Chaque carte a un **coût en PA** (0, 1, 2, 3 ou plus). Il faut avoir les PA pour la jouer.
- Déplacement sur cases adjacentes (4 directions), 1 PM par case.
- Cartes et déplacements dans **n'importe quel ordre**, entrelacés. On peut ne rien faire.

### Fin du tour
PA et PM remis à **0**, y compris ceux reçus hors tour (aucun report au-delà du prochain tour du porteur).

### Ressources reçues hors tour
PA, PM, PV, block et **Rage** peuvent être reçus pendant le tour d'un autre. Ils s'accumulent et sont visibles en temps réel (événements, §2). PA/PM/Rage reçus hors tour restent jusqu'à la fin du **prochain** tour du porteur.

---

## 6. Cartes

### Types
- **ATTAQUE** : inflige des dégâts (portée X, effets bonus possibles).
- **DÉFENSE** : donne du **block** (à soi ou une cible), comme Slay the Spire.
- **COMPÉTENCE** : mouvement supplémentaire (convertir des PA en PM), soin, autres effets.
- **ÉQUIPEMENT** : posée devant soi, **buff permanent**, reste équipée tout le jeu (ne retourne pas dans le deck après le combat).
- **RÉACTION** : voir §7.

L'**arme** n'est pas un type de carte : c'est un attribut du héros (§8).

### Données et tags
Une ligne = une carte, dans un fichier unique chargé par le jeu :
`id, nom, type, coût_PA, portée, effets, produit, exploite, description`

- Les tags `produit` / `exploite` servent à repérer les synergies.
- **Tags de dégâts** : chaque instance de dégâts porte une **origine** (`attaque`, `état`, `collision`, `effet_de_carte`...) et un **élément** (`physique`, `feu`, `glace`, `foudre`, `ténèbres`, `poison`). "Magique" est une famille regroupant feu, glace, foudre, ténèbres.
- Les tags sont portés **par effet**, pas par carte entière (une carte de pur block peut être taguée glace).

### Écoles de magie (règle générale, exceptions possibles)
| École | Identité |
|---|---|
| Glace | Block |
| Feu | Attaques puissantes, gain de PA |
| Foudre | Déplacements, gain de PA/PM |
| Ténèbres | Double tranchant, peut coûter des PV |

Une carte qui coûte des PV ne peut pas être jouée si elle tuerait le joueur **(défaut)**.
**Coût en PV = perte directe**, payée comme un coût (comme les PA) : ce n'est pas un dégât. Ni block, ni réaction, ni Rage, ni multiplicateur.

### Deck, pioche et main
- **Pioche vide** : la défausse est remélangée (RNG seedé) pour former une nouvelle pioche, puis on continue de piocher.
- **Main max : 10 cartes** (constante dans le fichier de réglages). Une carte piochée au-delà va directement en défausse.
- Cartes retirées du jeu et deck de départ : encore ouverts (§14).

---

## 7. Réactions

- Une carte RÉACTION se **joue pendant son propre tour** en payant son **coût en PA**, puis reste **armée**.
- Elle se déclenche **automatiquement** quand sa condition est remplie, applique son effet, puis part en défausse.
- Si elle n'est pas déclenchée **avant le début du prochain tour du porteur**, elle est défaussée, PA perdus.
- Si la condition est remplie mais l'effet impossible (ex. case de recul bloquée), elle **ne fait rien et reste armée**.
- **Un seul emplacement** par personnage : jouer une deuxième réaction remplace la première (défaussée). L'interface affiche un pop-up de confirmation ("jouer cette réaction défaussera la réaction déjà armée"). L'IA décide directement.
- **Une réaction ne déclenche jamais de réaction** (étiquette `source = réaction` ignorée par les déclencheurs).
- Une réaction déclenchée **annule le coup entier**, même s'il contient plusieurs éléments. Le filtre sert à décider si elle se déclenche.
- Une réaction agit **avant** le block (le block n'est pas consommé).
- La réaction armée est défaussée **avant** la résolution des états : aucune réaction ne peut intervenir sur poison/brûlure.
- Armées en fin de combat : supprimées **(défaut)**.
- Champs d'une carte réaction : `déclencheur, moment (avant/après), condition, portée, effet`. Le moment est décidé carte par carte.
- **Coups multiples** : une carte qui frappe N fois produit N **coups** distincts. Une réaction déclenchée n'annule que le coup qui l'a déclenchée, puis part en défausse ; les coups suivants se résolvent normalement.
- **Phase 1 (sans plateau)** : Esquive ! est testée sur son déclenchement et l'annulation des dégâts uniquement. Le pas de recul (et le cas « case bloquée ») arrive en Phase 2.

### Exemples (non définitifs)
- **Esquive !** : si le porteur subit des dégâts **physiques**, annule-les et se déplace de 1 case dans la direction opposée. Si la case est bloquée : rien, reste armée. Si le porteur est lui-même **poussé** : ne se déclenche pas. Sans source directionnelle : direction valide **aléatoire** (RNG seedé), sinon rien.
- **Parade !** : si le porteur subit des dégâts dont l'**origine est une attaque**, annule-les et gagne 1 PA.
- **Comme un Roc** : annule une poussée.

---

## 8. Dégâts

### Arme
Chaque héros est généré avec une arme qui fixe les dégâts de base de ses attaques : une valeur **physique** et une valeur **magique** (l'une peut être 0), un **type** (FOR ou DEX) et éventuellement un **passif**.
- La stat FOR/DEX du héros s'ajoute à la **composante physique uniquement**. Une arme purement magique n'a pas de type FOR/DEX **(défaut)**.
- Exemples : Arc 4 (DEX) avec −2 DEX = 2. Marteau 4 (FOR) avec +1 FOR = 5.
- Question ouverte : l'arme est-elle fixe toute la partie ? Tirage lié au héros ou aléatoire ?

### Un coup = une liste d'instances
Chaque instance est `(élément, valeur, cible)`. Tout se calcule **instance par instance**. Une carte peut contenir plusieurs coups (ex. « frappe 3 fois » = 3 coups) ; chaque coup est résolu entièrement (Rage, multiplicateurs, réactions, block) avant le suivant.

### Origines de dégâts
| Origine | Rage et bonus de cartes d'attaque | Block | Réactions |
|---|---|---|---|
| `attaque` | oui | oui | oui |
| `effet_de_carte` | oui (traité **comme une attaque**) | oui | oui |
| `collision` | non | oui | oui |
| `état` | non | non (ignore) | non |

`effet_de_carte` = dégâts infligés par une carte qui n'est pas une ATTAQUE (COMPÉTENCE, ÉQUIPEMENT, réaction offensive, traversée…). Il est traité comme une attaque. Le coût en PV d'une carte n'est **pas** un dégât (§6).

```
base (arme ou valeur propre à la carte)
+ stat FOR/DEX          (composante physique de l'arme seulement)
+ bonus de la carte
+ bonus d'élément       (équipements, tatouages, arme)
+ Rage                  (dans l'élément de l'instance)
→ plancher à 0
→ multiplicateurs de la cible (×2 feu, immunité = 0...)
→ réactions (avant)
→ block
→ PV
```

- **Attaque basique** : dégâts de l'arme. Carte "+1" : +1 sur ce total.
- **Carte de magie pure** (ex. Jet de flamme, 4 feu) : valeur propre à la carte, indépendante de l'arme.
- Un équipement (ex. anneau de feu : +1 feu sur les attaques physiques) précise ce qu'il touche. Épée 3 + anneau = 3 physique + 1 feu.
- Les bonus/malus de plusieurs sources **s'additionnent**.
- **Pas de stat INT.** Les bonus/malus par élément viennent des équipements, tatouages et armes.
- **Les dégâts ne sont jamais négatifs** (plancher à 0).
- Les dégâts d'état et de collision ne reçoivent ni la Rage ni les bonus de cartes d'attaque.

---

## 9. Déplacement, traversée, poussée

### Déplacement volontaire
Coûte des PM. Interdit sur un obstacle. On ne s'arrête jamais sur une case occupée. Il faut que chaque case soit franchissable dans ce sens (sens uniques).

### Traversée
- Traverser un personnage est **interdit** sauf effet. Certains équipements permettent de traverser avec des PM normaux.
- Traverser **n'inflige pas de dégâts par défaut**. Seuls certains effets (ex. attaques) infligent des dégâts aux personnages traversés. Champs indépendants : `peut_traverser` et `dégâts_de_traversée`.
- Même en traversant, la **destination doit être libre**.
- Poussée et traversée sont deux mécaniques **distinctes**.

### Déplacement forcé
Gratuit en PM. S'arrête sur la **dernière case libre** du trajet (obstacle, case occupée, sens interdit).

### Poussée et collision
Ordre de calcul :
1. **Distance** = valeur de la carte + bonus du pousseur + modificateurs du poussé, jamais sous 0. À 0, aucun trajet, donc ni collision ni dégâts.
2. **Trajet** case par case jusqu'à la distance ou jusqu'à l'obstacle. S'il y a collision, **R** = nombre de cases non effectuées (la case de la collision compte pour 1).
3. **Dégâts de collision** = `3` (constante, modifiable par effets) `+ (R − 1)` `+ bonus de dégâts du pousseur`. Calculé une seule fois.
4. Chaque victime applique ensuite ses **modificateurs défensifs**, puis son **block**.

Règles associées :
- Le poussé s'arrête sur la case libre avant l'obstacle, et **les deux** parties subissent les dégâts.
- **Obstacle destructible** : subit les dégâts. **Indestructible** : seul le poussé subit.
- Alliés et obstacles destructibles sont concernés comme tout le monde.
- Dégâts de collision : élément **physique**, origine **collision**. Le block les absorbe.
- Modificateurs possibles côté pousseur **et** côté poussé (distance, dégâts).
- La collision est un événement qui peut déclencher des réactions.

Exemples : A pile sur B : 3. A devait aller 1 case plus loin : 4. A au contact de B et poussé de 4 : 3+1+1+1 = 6.

---

## 10. États

Trame pour chaque état : nom, déclenchement, durée, cumul, retrait, type (positif/négatif), exemple chiffré.

### Poison (négatif)
- **Début du tour du porteur** : subit X dégâts, puis X diminue de 1. À 0, l'état s'arrête.
- Cumul : les valeurs s'additionnent. Retrait : cartes spécifiques.
- Dégâts : élément poison, origine état, **ignorent le block**, aucune réaction possible.

### Brûlure (négatif)
- **Début du tour du porteur** : subit X dégâts de **feu**. Dure jusqu'à la fin du combat ou jusqu'à retrait. Les valeurs s'additionnent.
- **Retrait** : elle baisse de la valeur de chaque effet **glace appliqué au porteur**, à tout moment :
  - block de glace gagné : baisse de la valeur du block
  - dégâts de glace subis : baisse de la valeur du coup (après plancher et multiplicateurs, **avant** block), qu'il soit bloqué ou non
  - dégâts de glace infligés à un autre : aucun effet
  - coup annulé ou immunité (0) : aucun effet
- Ne descend jamais sous 0. À 0, l'état s'arrête. Ignore le block.

### Rage (positif)
- **Chaque dégât infligé par une attaque jouée** reçoit +X, **dans son propre élément**.
- Cumul additionné. Disparaît à la **fin du tour du porteur** (reçue hors tour : fin de son prochain tour).
- S'ajoute à chaque instance, sur chaque cible. N'ajoute pas de composante absente (une arme physique ne reçoit pas de Rage magique) **(défaut)**.
- Exemples avec 1 Rage : 1 physique × 3 coups = 6. 1 physique + 1 glace = 2 physique + 2 glace.

### Gel (à définir)
Idée de départ : réduit les PM du porteur de X par tour, X diminue chaque tour. Proposition : appliqué une seule fois au début du tour, plancher à 0 PM.

---

## 11. Équipements et tatouages

- **Équipements** : cartes posées, buffs permanents, restent équipés (voir §14 pour les emplacements).
- **Tatouages** : 3 par héros, tirés au hasard à la création, bénédictions ou malédictions, liés au héros jusqu'à sa mort. Peuvent donner stats, passifs, bonus et malus (y compris par élément).

---

## 12. Méta-progression

- Donjon procédural (salles préfabriquées, événements, boss de fin de map, salle du trône ou sortie).
- Or gagné après chaque combat, dépensé pour acheter des cartes ajoutées au deck.

---

## 13. Plan de développement

| Phase | Contenu |
|---|---|
| 1 | Moteur de combat **sans plateau** (1 à 5 héros vs 1 boss, console/logs) : PV, PA, pioche/défausse, cartes, états, dégâts, réactions |
| 2 | Plateau, déplacement, pathfinding, portée, poussée/collision |
| 3 | Interface visuelle minimale (placeholders) |
| 4 | IA du boss et des minions, puis IA des héros |
| 5 | Équipements et tatouages |
| 6 | Donjon procédural et shop |
| 7 | Contenu (héros, boss, cartes, événements) |
| 8 | Multijoueur réseau (en dernier) |

**Jalon visé : Phase 1 fonctionnelle**, avec des tests automatiques sur la logique de dégâts, de collision et de réactions.

---

## 14. Points ouverts

1. **États** : Gel et tous les autres à décrire.
2. **Deck** : cartes retirées du jeu, deck de départ définitif. (Main max et pioche vide : décidés, §6.)
3. **Portée, ciblage, ligne de vue, zones d'effet.**
4. ~~Mort et fin de combat~~ : décidé (§15).
5. **Boss et minions** : capacités passives, règles d'invocation (nombre, placement, limite), stats des minions, formule de scaling selon le nombre de héros.
6. **Héros** : PV et stats de base définitifs, différences entre héros. (Valeurs de test : §15.)
7. **Équipements** : nombre d'emplacements, limite, remplacement.
8. **Tatouages** : liste et règles de tirage.
9. **Donjon** : types de salles, événements, condition de victoire ou de sortie.
10. **Économie** : or, prix, contenu du shop, choix de cartes en récompense.
11. **Arme** : fixe pour la partie ? tirage aléatoire ou lié au héros ?
12. **Information cachée en hotseat** (mains des joueurs, main du boss humain).
13. **Périmètre de la V1** : 1 boss, 2 héros, une arène, un combat.
14. **Fichier de cartes** à fournir plus tard par l'auteur. En attendant : `cards.csv` provisoire (§15).

---

## 15. Décisions de cadrage Phase 1 (v0.2)

| Sujet | Décision |
|---|---|
| Pioche vide | Remélange de la défausse (RNG seedé) |
| Main max | 10 cartes, l'excédent pioché va en défausse |
| Mort d'un héros | **Définitive** pour toute la partie |
| Victoire | Le boss meurt (ses minions disparaissent) |
| Défaite | Tous les héros sont morts |
| `effet_de_carte` | Traité comme une attaque : Rage, bonus, block, réactions (Parade ! l'annule aussi) |
| Coût en PV | Perte directe, pas un dégât |
| Coups multiples | N coups = N résolutions ; une réaction n'annule que le coup déclencheur |
| PA/PM/Rage hors tour | Utilisables au prochain tour du porteur, remis à 0 à sa fin |
| Esquive ! en Phase 1 | Annulation seule ; le recul arrive en Phase 2 |
| Langage / tests | GDScript (typage statique) / GUT |
| Langue | Code en anglais ; GDD et données en français |

### Valeurs de test (provisoires, dans les fichiers de données, marquées « test »)
- **Héros test** : 40 PV, FOR 0, DEX 0, arme Épée 3 physique (FOR).
- **Boss test** : 120 PV pour 1 héros (scaling à définir, §14.5), mêmes PA/PM de base que les héros (confirmé).
- **cards.csv provisoire** : 10 à 15 cartes couvrant ATTAQUE, DÉFENSE, COMPÉTENCE, RÉACTION, Poison, Brûlure et Rage, à partir des exemples du GDD. Remplacé par le fichier de l'auteur.
