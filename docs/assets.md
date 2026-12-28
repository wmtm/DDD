# Assets graphiques (Phase 8)

> **Version 0.3.** Style choisi par l'auteur ; il reste à faire le test (§8). Ce document dit comment dessiner, nommer et animer les images du jeu.
> Les règles du jeu restent dans `GDD.md`. En cas de contradiction, le GDD l'emporte.
> **(proposé)** : choix technique modifiable après le test.
>
> **Méthode : un petit test d'abord (§8).** Rien d'autre n'est dessiné avant qu'il soit validé.

## 1. Style

| Sujet | Choix |
|---|---|
| Ambiance | donjon sombre, avec de l'humour |
| Proportions | environ **3,5 têtes** de haut : grosse tête, corps court |
| Traits | contour foncé épais, couleurs en aplats, une seule ombre |
| Décor | noir, blanc et légèrement violet, **peu saturé** |
| Personnages et magie | couleurs **très vives**, pour ressortir sur le décor |
| Qui dessine | **l'auteur**. Claude prépare les gabarits, le squelette et l'animation, et ne crée un visuel que sur demande, avec références et indications |
| Vie | les personnages ne sont **jamais tout à fait immobiles** : respiration, bas de robe qui ondule |
| Références | l'auteur les donnera au cas par cas |

Repères (proposé) :
- **Contour** : environ 6 px sur le canevas de 512, soit un peu plus de 2 px à l'écran. Couleur `#1B1624` (presque noir, un peu violet).
- **Gris du décor** : `#16131D` · `#3A3545` · `#77718A` · `#C6C1D0` · `#F2F0F5`. Les couleurs vives sont réservées aux personnages, à la magie et aux cases spéciales.

## 2. Tailles et format

Tout est dessiné **à la même échelle**, celle de la case du GDD (§3).

| Élément | Taille (px) | Remarque |
|---|---|---|
| Case, dessus | losange 256 × 128 | GDD §3 |
| Case, image complète | 256 × 328 | losange en haut, 200 px de faces dessous |
| Héros, hauteur visible | environ 240 (proposé) | 3,5 têtes, donc une tête d'environ 69 px |
| Héros, canevas | 512 × 512 (proposé) | la marge sert à la cape, aux armes et aux grands gestes |
| Boss, canevas | 768 × 768 (proposé) | plus grand qu'un héros, même échelle |
| Minion, canevas | 512 × 512 (proposé) | environ 160 px de haut |

- **Point d'ancrage** : le milieu entre les pieds, toujours en **(256, 448)** sur le canevas de 512. Dans le jeu, ce point se pose au centre de la case.
- **Fichier de travail** : celui de ton logiciel de dessin, avec **un calque par pièce**. Si le logiciel travaille en pixels, dessine en **1024 × 1024** (le double) : la réduction à 512 se fait ensuite.
- **Fichier du jeu** : PNG 32 bits, **fond transparent**, sRGB. Filtrage **linéaire** (GDD §3).
- **Lumière** : toujours en haut à gauche. L'ombre au sol est une image à part, jamais dessinée avec le personnage.
- L'écran de combat actuel affiche des cases de 96 × 48 : les images y seront réduites à 37,5 %. Un détail de moins de 6 px sur le dessin y disparaît.

## 3. Directions

On dessine **2 vues**. Les 2 autres sont leur **miroir**, fait par le jeu.

| Déplacement sur la grille | À l'écran | Image |
|---|---|---|
| x + 1 | bas à droite | `avant` (devant-droite) |
| y − 1 | haut à droite | `arriere` (arrière-droite) |
| y + 1 | bas à gauche | miroir de `avant` |
| x − 1 | haut à gauche | miroir de `arriere` |

Conséquences du miroir : l'arme change de main à gauche de l'écran (courant dans ce genre de jeu), et on n'écrit **jamais de texte** sur un personnage.

## 4. Personnage découpé en pièces

Le personnage est un **pantin** : chaque membre est une image, reliée aux autres par une articulation. On ne redessine pas le personnage à chaque geste, on fait tourner ses pièces.

**12 pièces par vue** (« droite » et « gauche » sont celles **du personnage**) :

`tete` · `torse` · `robe` · `robe_fond` · `bras_d` · `bras_g` · `avant_bras_d` · `avant_bras_g` (main comprise) · `cuisse_d` · `cuisse_g` · `jambe_d` · `jambe_g` (pied compris)

```
bassin (os sans image, porte robe et robe_fond)
├─ torse
│  ├─ tete              ● point « tete », ● point « visage »
│  ├─ bras_d
│  │  └─ avant_bras_d   ● point « main_d » (arme)
│  ├─ bras_g
│  │  └─ avant_bras_g   ● point « main_g »
│  └─                   ● point « dos » (cape), ● point « cou »
├─ cuisse_d ─ jambe_d
└─ cuisse_g ─ jambe_g
```

Règles de dessin :
- Chaque pièce est dessinée **à sa place** sur le canevas complet : superposées, les 12 pièces redonnent le personnage debout. Un script pourra ensuite rogner le vide.
- Chaque pièce **dépasse sous sa voisine** d'environ 12 px, avec un bout arrondi, pour qu'aucun trou n'apparaisse quand elle tourne.
- L'articulation (**pivot**) est notée dans `pivots.csv` : `vue,piece,x,y`, en pixels sur le canevas.
- Dans les deux vues, le côté **droit** est le plus proche de nous : le bras droit passe **devant** le torse, le gauche **derrière**. L'arme en main droite reste donc bien visible.

Dans Godot : `Skeleton2D` et `Bone2D` pour les os, un `Sprite2D` par pièce, `AnimationPlayer` pour les gestes. Un squelette par vue, avec **les mêmes noms d'os**.

### La robe courte

- `robe` : le bas du vêtement, de la taille jusqu'au-dessus des genoux, en **une seule image**, dessinée **au repos et sans plis de mouvement**. Une ceinture cache bien la jonction avec le torse.
- `robe_fond` : l'intérieur de la robe, en couleur sombre, placé derrière les jambes. On le voit quand le bas se soulève.
- C'est le jeu qui la fait onduler : le haut reste fixe, le bas bouge doucement. Rien à dessiner en plus.
- Les cuisses sont presque cachées, mais il faut les dessiner : on les voit pendant la marche et les attaques.

### Gabarit du héros

Dans `docs/gabarits/`, à la bonne taille, avec les pièces et les articulations déjà placées :
- `gabarit_heros_explique.png` : le schéma avec les noms, à lire en premier ;
- `gabarit_heros_avant` et `gabarit_heros_arriere`, en **PNG** (1024 × 1024, à mettre en calque du dessous) ou en **SVG** (un groupe nommé par pièce, pour Illustrator) ;
- `mouvement_mannequin.gif` : l'idée du mouvement au repos ;
- `pivots.csv` : les articulations, sur le canevas de 512.

Le mannequin est un **guide** : la forme des pièces est libre (cheveux, vêtements, muscles). Il faut seulement garder les articulations à leur place, ou me dire lesquelles bougent. Avant d'exporter, masque le gabarit.

**Envoyer le dessin**, en un seul fichier avec un calque nommé par pièce :
- **Procreate** : Actions > Partager > **PSD** (les calques et leurs noms sont conservés). Canevas de 1024 × 1024 ;
- **Illustrator** : **SVG**, plan de travail de 512 × 512, textes et effets vectorisés. Le PSD d'Illustrator peut fusionner des calques.

Claude découpe ensuite ce fichier en PNG avec les bons noms.

Le gabarit est produit par `tools/gabarit_heros.py`, pour changer les proportions facilement.

## 5. Équipements accrochés

Un équipement est une image attachée à un point du squelette : il suit tout seul les mouvements. Il est dessiné sur le **même canevas** que le héros, dans les 2 vues.

| Point | Équipements (`data/equipements.csv`) |
|---|---|
| `tete` | Couronne de Petrikov |
| `visage` | Masque de l'Assassin Shabi, Œil de Vampire, Œil d'Elfe, Crocs de Vampire, Langue de Nain |
| `cou` | Amulette Givre, Amulette des Alizées |
| `torse` | Plastron de Givre |
| `dos` | Cape des Ombres, Cape du Zéphyr, Ailes de Vampire |
| avant-bras | Brassards Brûlants, Anneau foudroyant (simple éclat à la main) |
| ceinture (os `bassin`) | Topaze Étincelante, Saphir de Givre, Rubis de Salamandre, Crystal Coloré, Le Nekololicon |

- Le visage n'est pas visible en vue `arriere` : ces équipements n'y ont pas d'image.
- **Cape** : derrière le corps en vue `avant`, **devant** le corps en vue `arriere`. **Une seule image** par vue, déformée par 3 os pour onduler, comme la robe.
- **Deux équipements au même point** : on affiche le dernier équipé, l'autre garde ses effets (proposé). C'est de l'affichage, les règles ne changent pas.

## 6. Animations

### Une attaque par type d'arme (proposé)

| Animation | Geste | Armes |
|---|---|---|
| `attaque_estoc` | coup de pointe vers l'avant | Lance, Rapière Maudite |
| `attaque_tranche` | coup de lame rapide, à une main | Lame Incandescente, Katana des Montagnes |
| `attaque_lourde` | grand balayage, à deux mains | Trancheuse de Dragon, Espadon des Glaces Éternelles |
| `attaque_double_lame` | moulinet | Double Lame de Foudre |
| `attaque_frappe` | coup de haut en bas | Pelle, Morgenstern, La Martache, Bâton stylé |
| `attaque_dagues` | deux coups croisés | Dagues de Rituel |
| `attaque_arc` | bander, relâcher | Arc Elfique du Roncier |
| `attaque_baton` | lever le bâton, pointer | Bâton cerné d'un Rubis, Bâton des tempêtes |
| `attaque_lyre` | pincer les cordes | Lyre des Démons |
| `attaque_lancer` | jeter | « Je te présente Pierre » |

L'arme est une image à part, attachée à `main_d`.

### Animations communes

`repos` (boucle : respiration et tissus) · `marche` (boucle) · `competence` · `reaction` · `touche` · `poussee` · `chute` · `mort`

- **Tissus** (robe, cape) : ils ondulent dans toutes les animations, un peu plus fort pendant la marche et les attaques. Image découpée en maillage et déformée par des os ou un shader (proposé). Chaque personnage commence à un instant différent, pour qu'ils ne bougent pas tous ensemble.
- Durées de départ (proposé) : attaque 0,5 s, coup reçu 0,3 s, marche 0,3 s par case.
- Chaque attaque a un repère `impact` : c'est à cet instant que partent l'effet visuel et le chiffre de dégâts.
- Le rendu écoute les événements du moteur et ne modifie jamais l'état du combat (GDD §2).

## 7. Auras et effets en particules

Une particule est une petite image répétée beaucoup de fois. On dessine peu d'images et Godot les anime.

- Nœud : `GPUParticles2D` ; une image fixe ou une planche de quelques dessins.
- Une aura a **2 couches** : une derrière le personnage, une devant, pour qu'il soit dedans.
- Particules dessinées en **blanc ou gris**, puis teintées par le jeu : une image sert à plusieurs éléments.
- L'aura ne doit jamais cacher la silhouette ni la barre de vie.

| Effet | Idée | Sert à |
|---|---|---|
| Foudre | éclairs brefs autour du corps, étincelles | **test**, dégâts de foudre |
| Feu | flammèches qui montent | Brûlure, dégâts de feu |
| Glace | cristaux et buée au sol | block de glace, dégâts de glace |
| Ténèbres | fumée violette qui descend | dégâts de Ténèbres |
| Poison | bulles vertes | Poison |
| Rage | vapeur rouge | Rage |

## 8. Le test (à faire en premier)

Un héros, 2 vues, une couronne, une cape et un effet de foudre.

- [ ] Héros : 12 pièces × 2 vues = **24 images**
- [ ] Couronne de Petrikov : **2 images**
- [ ] Une cape : 1 image × 2 vues = **2 images**
- [ ] Foudre : éclair (planche de 4 dessins) et étincelle = **2 images**
- [ ] Ombre au sol : **1 image**
- [ ] Animation `repos` dans les 2 vues, pour voir bouger la robe et la cape (Claude)

Les images sont dessinées par l'auteur, le montage et l'animation sont faits par Claude.
**Ordre conseillé** : la vue `avant` du héros seule (12 images), montée et animée pour vérifier, puis le reste.

**31 images.** Questions pour valider : est-ce que le style plaît ? Le héros reste-t-il lisible à la taille du jeu ? La couronne et la cape suivent-elles bien ? L'effet de foudre gêne-t-il la lecture ?

## 9. Noms et rangement des fichiers

- Minuscules, sans accent ni espace, mots séparés par `_`.
- On reprend l'**`id` de `data/`** quand il existe (`couronne_petrikov`, `cape_zephyr`, `liche`) : le jeu retrouve l'image tout seul.
- Ordre du nom : **quoi, puis vue** (`tete_avant.png`, `cape_zephyr_arriere.png`).

```
assets/
  heros/<id>/            tete_avant.png … jambe_g_arriere.png, pivots.csv
  boss/<id>/   minions/<id>/
  equipements/           couronne_petrikov_avant.png …
  armes/                 lance_avant.png …
  cases/                 sol_1.png, mur_1.png, rune_feu.png …
  effets/                foudre_eclair.png, foudre_etincelle.png …
  icones/                cartes/, equipements/, tatouages/, etats/
  sources/               fichiers de travail, mêmes dossiers
```

## 10. Liste des images à faire après le test

Rien ici n'est commencé. Les nombres viennent de `data/`.

| Groupe | À faire |
|---|---|
| Héros | nombre et différences encore ouverts (GDD §14) |
| Armes des héros | 17 |
| Équipements visibles | 19, dont 2 dans le test (couronne, cape) |
| Boss | 8 (les Champions ont 4 corps identiques ou variés, à décider), plus l'épée volante du Renégat |
| Armes des boss | 8, dessinées avec leur boss si elles n'en sont pas séparées |
| Minions | 7, plus le Bandit en réserve |
| Cases spéciales | 15 dans `cases.csv`, dont 4 flèches |
| Décor | sol, mur, obstacle destructible, bord de trou, sens unique (plusieurs variantes) |
| Effets | les 6 du §7 |
| Icônes | cartes, équipements, tatouages, états |
| Interface | hors de ce document tant que l'écran de combat évolue |
