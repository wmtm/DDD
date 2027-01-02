# Assets graphiques (Phase 8)

> **Version 0.7.** Animation dessinée **image par image** (décidé) ; équipements accrochés grâce à **3 points par image** (décidé, §5). Ce document dit comment dessiner, nommer et animer les images du jeu.
> Les règles du jeu restent dans `GDD.md`. En cas de contradiction, le GDD l'emporte.
> **(proposé)** : choix technique modifiable après le test.
>
> **Méthode : un petit test d'abord (§8).** Rien d'autre n'est dessiné avant qu'il soit validé.

## 1. Style

| Sujet | Choix |
|---|---|
| Héros | robe et capuche noires, peau et armes **blanc pur** (décidé le 30/12/2026), contour noir à la main, bas de robe en dents |
| Marqueur du joueur | la **croix** du vêtement : J1 rouge, J2 bleu, J3 jaune, J4 vert, J5 violet (mêmes couleurs que le GDD §12) |
| Ambiance | donjon sombre, avec de l'humour |
| Proportions | environ **3,5 têtes** de haut : grosse tête, corps court |
| Traits | contour foncé épais, couleurs en aplats, une seule ombre |
| Décor | noir, blanc et légèrement violet, **peu saturé** |
| Personnages et magie | couleurs **très vives**, pour ressortir sur le décor |
| Qui dessine | **l'auteur**. Claude prépare les gabarits, le montage dans le jeu et le mouvement au repos, et ne crée un visuel que sur demande, avec références et indications |
| Vie | les personnages ne sont **jamais tout à fait immobiles** : respiration, bas de robe qui ondule |
| Références | l'auteur les donnera au cas par cas |

Repères (proposé) :
- **Contour** : environ 6 px sur le canevas de 512, soit un peu plus de 2 px à l'écran. Couleur noir, comme sur le premier héros.
- **Liseré clair** (décidé) : le jeu ajoute seul un fin contour blanc rosé autour du personnage équipé, pour qu'il ressorte sur un sol du même esprit.
- **Sol de la démo** : sombre, mais pas trop : dessus `#585168`, faces `#373244` et `#2D2938`, fond `#201C29` (proposé).
- **Croix** : dessinée en **rouge vif**, le jeu remplace ce rouge par la couleur du joueur. Aucun autre rouge sur le héros, sinon il changerait aussi.
- **Gris du décor** : `#16131D` · `#3A3545` · `#77718A` · `#C6C1D0` · `#F2F0F5`. Les couleurs vives sont réservées aux personnages, à la magie et aux cases spéciales.

### Palette (choisie par l'auteur le 01/01/2027, encore modifiable)

Couleurs à utiliser **exactement**, en aplats et sans dégradé : elles pourront alors être remplacées d'un coup. Image : `docs/palette_ddd.png`.

| Élément | ombre · base · clair |
|---|---|
| Glace | `#2374B3` · `#339DC6` · `#74D8FF` |
| Feu | `#BC2423` · `#DD5339` · `#FFA83F` |
| Foudre | `#DDA313` · `#FFDC10` · `#FFFF69` |
| Poison | `#86AD3A` · `#A0D142` · `#C0FF66` |
| Ténèbres | `#469B62` · `#42CD89` · `#88FEC1` |
| Rage | `#A22E55` · `#D33361` · `#EF5B71` |
| Violet | `#8744E1` · `#B24AF7` · `#DD8DFF` |
| Joueurs J1 à J5 | `#F34141` · `#45A4F4` · `#FFDC10` · `#2DD99F` · `#B24AF7` |
| Objets, obstacles, divers | `#A56E50` · `#D19F6E` · `#F3B65B` · `#FFE29C` · `#765544` · `#DEA391` · `#E77F38` · `#CCF4FE` · `#CC5A26` · `#5A0884` · `#275CE0` |
| Neutres | `#000000` · `#28222C` · `#817B87` · `#B9BACE` · `#F4F4F4` · `#FFFFFF` |

## 2. Tailles et format

Tout est dessiné **à la même échelle**, celle de la case du GDD (§3).

| Élément | Taille (px) | Remarque |
|---|---|---|
| Case, dessus | losange 256 × 128 | GDD §3 |
| Case, image complète | 256 × 328 | losange en haut, 200 px de faces dessous |
| Héros, hauteur visible | environ 240 (proposé) | 3,5 têtes, donc une tête d'environ 69 px |
| Héros, canevas | 768 × 768 (proposé) | dessiné en **1536 × 1536** ; la marge sert aux sauts et aux traînées |
| Boss, canevas | 768 × 768 (proposé) | plus grand qu'un héros, même échelle |
| Minion, canevas | 512 × 512 (proposé) | environ 160 px de haut |

- **Point d'ancrage** : le milieu entre les pieds, toujours en **(384, 600)** sur le canevas de 768, soit (768, 1200) sur le dessin. Il ne bouge pas pendant un saut : c'est le personnage qui s'en éloigne. Dans le jeu, ce point se pose au centre de la case.
- **Fichier de travail** : celui du logiciel de dessin, au **double** de la taille du jeu. Claude réduit et découpe.
- **Fichier du jeu** : PNG 32 bits, **fond transparent**, sRGB. Filtrage **linéaire** (GDD §3).
- **Lumière** : toujours en haut à gauche. L'ombre au sol est une image à part, jamais dessinée avec le personnage.
- L'écran de combat actuel affiche des cases de 96 × 48 : les images y seront réduites à 37,5 %. Un détail de moins de 6 px sur le dessin y disparaît.

### Même échelle, pas même taille

- **Personnage** : même hauteur et même point des pieds dans toutes ses animations. Le canevas de 768 couvre 3 cases de large. Si un geste en sort, on agrandit le canevas, jamais le personnage à l'intérieur.
- **Sort de zone** : le geste du lanceur et l'effet sont **deux animations séparées**. Deux façons de faire l'effet, au choix pour chaque sort (décidé le 30/12/2026) :
  - **Case par case** : dessiné pour **une case** (canevas 512 × 512, soit 1024 × 1024 sur le dessin), le jeu le répète sur chaque case touchée. Si la zone d'une carte change, il n'y a rien à redessiner.
  - Gabarit : `docs/gabarits/gabarit_effet.png` (et `.svg`). Le losange fait **512 × 256** et son centre est toujours en **(512, 768)** sur le dessin, soit (256, 384) dans le jeu. Un impact au sol est écrasé comme le losange ; un effet qui monte a sa base dans le losange.
  - **Un seul visuel** : un grand dessin à la taille de toute la zone.
- **Varier le case par case** (idée de l'utilisateur) :
  - **Plusieurs dessins** du même effet, par exemple 2 ou 3 nuages de poison. Le jeu en choisit un par case. Noms : `effet_poison_a_01.png`, `effet_poison_b_01.png`.
  - **Un seul dessin, modifié par le jeu** : inclinaison, taille, miroir et départ légèrement différents. Par défaut : ± 10°, ± 10 % de taille, départ décalé de 0 à 0,15 s, à régler à l'œil. Un pic de glace s'incline autour de sa base : dessiner celle-ci au centre du losange.
  - Ces variations ne sont que de l'affichage. Elles se calculent à partir de la case, **jamais avec le générateur du moteur**, pour ne pas changer les tirages du combat.

### Cases du sol (proposé)

Gabarit : `docs/gabarits/gabarit_case.png` (et `.svg`), 1024 × 1024, centre du dessus en (512, 256). Claude découpe et assemble l'image de bloc 256 × 328 du GDD §3.

- **Dessus** : 512 × 256 sur le dessin, 3 ou 4 variantes de sol pour éviter la répétition.
- **Faces** : 1 gauche et 1 droite par matière, réutilisées sous tous les dessus. Visibles au bord du plateau, autour des trous et sous les cases hautes. Le bas se raccorde avec le haut, car une case peut monter jusqu'au niveau 20. Face gauche plus claire : la lumière vient d'en haut à gauche.
- **Cases spéciales** (runes, pièges, flèches) : seulement le motif, sur fond transparent, posé par le jeu sur un sol normal.
- **Murs, obstacles** : dessin à part, sur `gabarit_effet` (base dans le losange).

## 3. Directions

On dessine **2 vues**. Les 2 autres sont leur **miroir**, fait par le jeu.

| Déplacement sur la grille | À l'écran | Image |
|---|---|---|
| x + 1 | bas à droite | `avant` (devant-droite) |
| y − 1 | haut à droite | `arriere` (arrière-droite) |
| y + 1 | bas à gauche | miroir de `avant` |
| x − 1 | haut à gauche | miroir de `arriere` |

Conséquences du miroir : l'arme change de main à gauche de l'écran (courant dans ce genre de jeu), et on n'écrit **jamais de texte** sur un personnage.

## 4. Personnage dessiné image par image

Le style repose sur des silhouettes qui changent à chaque dessin, des **smear frames** (formes étirées) et des **motion lines** (traits de vitesse). Un squelette ne sait que tourner des pièces rigides : il ne peut ni enrouler le corps, ni étirer l'épée. On mélange donc deux méthodes :

| Quand | Méthode | Travail de dessin |
|---|---|---|
| Au repos | **1 seul dessin**, que le jeu déforme doucement (respiration, bas de robe, pointe de capuche) | 1 par vue et par type d'arme |
| Attaque, marche, coup reçu, mort… | **image par image** | voir §6 |

Le corps est **le même pour tous les joueurs** : seule la croix change de couleur. Chaque animation n'est donc dessinée qu'une fois.

### Calques d'une animation

Dans chaque image, si possible :
0. `points` : les 3 points de couleur du §5 (jamais affiché dans le jeu) ;
1. `fx` : motion lines, impact ;
2. `arme` : l'arme et sa traînée ;
3. `corps` : le héros, mains comprises.

Séparer l'arme permet de réutiliser le même corps pour deux armes du même type (Trancheuse et Espadon). Quand une main passe devant et l'autre derrière, un calque `corps_devant` règle le problème.

### Gabarit

`docs/gabarits/gabarit_animation.png` (et `.svg`), en 1536 × 1536 : la case, la ligne du sol, le point des pieds, la hauteur de tête et le bord à ne pas dépasser. À mettre en calque du dessous, puis à masquer avant l'export.

### Envoyer une animation

- **Procreate** : une image par groupe de calques, puis Actions > Partager > **PSD**. Sans calques séparés, un export en **fichiers PNG** suffit.
- **Illustrator** : un SVG ou un PNG transparent par image.
- **Vidéo d'une IA** : **fond vert vif uni** si la peau est blanche (sur fond blanc, le blanc disparaît au détourage) ; 720p suffit (960 × 960 en carré, pour 768 × 768 dans le jeu). Croix toujours dessinée en rouge, le jeu la recolore. `tools/nettoyer_animation.py` (fond blanc et peau rosée seulement, à adapter au fond vert) remet les images en 3 couleurs nettes sur fond transparent. Les lames étirées aux bords flous et les dessins ratés (mains) restent à reprendre à la main.
- **Fond transparent** obligatoire pour les images finales. Une vidéo MP4 est parfaite pour montrer le mouvement, mais elle n'a pas de transparence et abîme les traits fins.

## 5. Équipements accrochés

On ne redessine **pas** les équipements sur chaque image. Chaque équipement est dessiné **une fois par vue**, et le jeu le replace sur chaque dessin.

### Les 3 points

Sur un calque `points`, au-dessus de chaque image, 3 petits ronds de couleur :

| Point | Couleur | Sert à |
|---|---|---|
| menton | vert | avec le suivant : position, angle et taille de la tête |
| haut du crâne | jaune orangé | la couronne penche et rétrécit avec la tête |
| cou | bleu | départ de la cape, position des amulettes |

Exemple en image : `docs/gabarits/placer_les_points.png`.
- Rond plein, bord net, opacité 100 %, environ 20 px de large sur le canevas de 1536.
- **Haut du crâne** : le sommet de la tête **sans compter la pointe de la capuche**.
- Partie cachée par un bras : placer le point **là où elle devrait être**.
- Tête illisible (smear, dos) : pas de point vert ni jaune, la couronne sera cachée. Garder le **cou** sur toutes les images.

Claude lit ces points et remplit `points.csv` (`animation,vue,image,point,x,y`). Sans calque `points`, Claude les place à l'œil et l'auteur vérifie. Pour un équipement tenu ailleurs (brassards, ceinture), on ajoutera un point quand on en aura besoin, pas avant.

### Trois familles

| Famille | Comment elle suit | Dessin |
|---|---|---|
| **Rigide** : couronne, masque, amulette | collée aux points : position, angle, taille | 1 par vue |
| **Souple** : capes, ailes | attachée au cou ; le jeu la fait traîner et s'étirer avec la vitesse | 1 par vue, à plat et au repos |
| **Discret** : gemmes, langue, œil, crocs, anneau, brassards | petit détail au repos, caché pendant les grands gestes ; toujours visible en icône sur la fiche | 1 par vue, ou l'icône seule |

### Réglages par image

Pour chaque image et chaque famille, `points.csv` peut dire : `devant` (normal), `derriere` (un bras passe devant la couronne) ou `cache`.
- **Smear frame ou tête invisible** : l'équipement rigide est caché. À 1/24 s, l'œil ne le remarque pas.
- **Si une image reste moche** : l'auteur redessine l'équipement sur cette seule image, et le jeu prend ce dessin à la place.

Essai fait sur l'attaque de la Trancheuse (17 images) : couronne devant sur 13 images, derrière un bras sur 2, cachée sur 2.

### Où va chaque équipement

| Point | Équipements (`data/equipements.csv`) |
|---|---|
| `tete` | Couronne de Petrikov |
| `visage` | Masque de l'Assassin Shabi, Œil de Vampire, Œil d'Elfe, Crocs de Vampire, Langue de Nain |
| `cou` | Amulette Givre, Amulette des Alizées |
| `torse` | Plastron de Givre |
| `dos` | Cape des Ombres, Cape du Zéphyr, Ailes de Vampire |
| avant-bras | Brassards Brûlants, Anneau foudroyant (simple éclat à la main) |
| ceinture | Topaze Étincelante, Saphir de Givre, Rubis de Salamandre, Crystal Coloré, Le Nekololicon |

- Le visage n'est pas visible en vue `arriere` : ces équipements n'y ont pas d'image.
- **Cape** : derrière le corps en vue `avant`, **devant** le corps en vue `arriere`. Elle s'arrête au sol.
- **Deux équipements au même point** : on affiche le dernier équipé, l'autre garde ses effets (proposé). C'est de l'affichage, les règles ne changent pas.

## 6. Animations

### Une attaque par type d'arme (proposé)

| Animation | Geste | Armes |
|---|---|---|
| `attaque_lance` | longue poussée à deux mains | Lance |
| `attaque_rapiere` | fente rapide, à une main | Rapière Maudite |
| `attaque_tranche` | coup de lame rapide, à une main | Lame Incandescente, Katana des Montagnes |
| `attaque_lourde` | grand balayage, à deux mains | Trancheuse de Dragon, Espadon des Glaces Éternelles |
| `attaque_double_lame` | moulinet | Double Lame de Foudre |
| `attaque_frappe` | coup de haut en bas | Pelle, Morgenstern, La Martache, Bâton stylé |
| `attaque_dagues` | deux coups croisés | Dagues de Rituel |
| `attaque_arc` | bander, relâcher | Arc Elfique du Roncier |
| `attaque_baton` | lever le bâton, pointer | Bâton cerné d'un Rubis, Bâton des tempêtes |
| `attaque_lyre` | pincer les cordes | Lyre des Démons |
| `attaque_lancer` | jeter | « Je te présente Pierre » |

### Rythme (décidé)

- **Attaque normale : environ 1 seconde**, 24 images par seconde. L'essai garde 17 dessins de l'attaque de la Trancheuse.
- **Version longue** pour quelques coups fatals.

Repères : élan lent (tenir 3 images), coup très rapide (1 image par dessin), impact tenu (4 images), retour rapide.

### Animations communes

| Animation | Dessins (proposé) |
|---|---|
| `repos` | 1 |
| `marche` (boucle) | 6 |
| `competence` | 5 |
| `reaction` | 3 |
| `touche`, `poussee` | 2 à 3 |
| `chute`, `mort` | 4 à 6 |
| une attaque | 8 à 20 |


- Chaque héros au repos commence à un instant différent, pour qu'ils ne bougent pas tous ensemble.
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
| Pics de glace | voir ci-dessous | dégâts de glace |
| Block de glace | cristaux et buée au sol | block de glace |
| Ténèbres | fumée vert d'eau (palette §1) qui descend | dégâts de Ténèbres |
| Poison | bulles vertes | Poison |
| Rage | vapeur rouge | Rage |

### Pics de glace (règles de l'auteur, 30/12/2026)

Joué par (décidé) :

| Source | Cases où l'effet apparaît |
|---|---|
| Conte du Blizzard, Espadon des Glaces Éternelles, arme de l'Armure possédée | chaque case touchée |
| Pique de Glace (Grand Mage) | les 8 cases autour du Mage, pas la sienne |
| Amulette Givre | la case de l'attaquant puni |
| Couronne de Petrikov | la case de chaque personnage touché, à 1-3 cases |

**Ordre d'affichage, pour tous les effets (décidé)** : on dessine du fond vers l'avant (`x + y` croissant), et dans une même case le personnage puis l'effet. Un effet sur une case située derrière un personnage passe donc **derrière** lui.

- **Grand pic** : 1 dessin sur 5 au hasard, au centre, 100 %, incliné de −4° à +4°. Il grossit d'un coup et ralentit à la fin.
- **Petits pics** : 2 ou 3 en même temps, de 15 à 25 %, penchés vers l'extérieur de la case (−4° à 0° à gauche, 0° à +4° à droite).
- **Croix** : 1 à 3, au hasard dans la case autour du personnage. Elles oscillent en douceur entre 60 et 100 %, puis disparaissent au bout de 1 à 1,5 s.
- **Cercles** : un par croix, même centre, même taille, en rotation lente.
- **(proposé)** : apparition en 0,22 s ; pics visibles 1,2 s ; sur sa propre case, l'effet passe devant le personnage.

Code : `render/effects/ice_spikes.gd` ; réglages : `assets/effets/pics_de_glace_reglages.json` ; dessins d'origine : `assets/effets/sources/pics_de_glace/`, assemblés en une planche par `tools/planche_effet.py`. Pas encore branché à l'écran de combat.

## 8. Le test (à faire en premier)

Un héros, 2 vues, une couronne, une cape et un effet de foudre.

- [x] Repos, vue `avant` : Trancheuse et bâton
- [ ] Attaque de la Trancheuse, vue `avant` : mouvement montré en vidéo, à fournir en images transparentes
- [ ] Repos, vue `arriere` : 1 dessin (pose à décalquer fournie le 30/12/2026, dessin final de l'auteur attendu)
- [ ] Couronne de Petrikov : 2 images
- [ ] Une cape : 2 images
- [ ] Foudre : éclair (4 dessins) et étincelle
- [ ] Montage dans Godot (Claude)

Questions pour valider : le héros reste-t-il lisible à la taille du jeu ? La couronne et la cape suivent-elles bien ? L'effet de foudre gêne-t-il la lecture ? **Combien de temps a demandé une attaque ?** Il y a 11 types d'attaque et 2 vues : cette réponse décide de la suite.

## 9. Noms et rangement des fichiers

- Minuscules, sans accent ni espace, mots séparés par `_`.
- On reprend l'**`id` de `data/`** quand il existe (`couronne_petrikov`, `cape_zephyr`, `liche`) : le jeu retrouve l'image tout seul.
- Ordre du nom : **quoi, vue, numéro** (`repos_avant.png`, `attaque_lourde_avant_01.png`, `cape_zephyr_arriere.png`).

```
assets/
  heros/                 repos_baton_avant.png, attaque_lourde_avant_01.png …, points.csv
  boss/<id>/   minions/<id>/
  equipements/           couronne_petrikov_avant.png …
  armes/                 lance_avant.png …
  cases/                 sol_1.png, mur_1.png, rune_feu.png …
  effets/                foudre_eclair.png, foudre_etincelle.png …
  icones/                cartes/, equipements/, tatouages/, etats/
  sources/               fichiers de travail, mêmes dossiers
```

## 10. Liste des images à faire après le test

**Animations et équipements** : liste à cocher dans l'artifact « Animations à dessiner » (slug `22cdda4c-3360-4df2-a0d2-1fd61be1510b`). La liste est dans `docs/animations.csv`, la page dans `animations.html`. Les coches et les ajouts de l'auteur sont dans la base de l'artifact (collections `anims` et `perso`) : ne jamais changer un `id` existant. Après une modification, republier avec `publish_files` : `index.html` = `animations.html`, `animations.csv` = `docs/animations.csv`, `heros.png` = `docs/animations_heros.png`.

**Chronologie visuelle** (demandée le 02/01/2027) : chaque nouveau visuel de l'auteur est ajouté, avec sa date, à la chronologie de `roadmap.html` (artifact « Roadmap du jeu »).

État au 02/01/2027 : hors du test du §8, seuls les pics de glace sont dessinés et montés ; la première case du sol est attendue. Les nombres viennent de `data/`.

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
