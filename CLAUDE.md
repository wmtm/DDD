# Instructions pour Claude Code

Projet : jeu de cartes tactique tour par tour (deckbuilding + grille isométrique), sous **Godot 4**, cible PC + Mac (Steam).

## À lire en premier
Lis `GDD.md` à la racine avant toute tâche. C'est la source de vérité des règles. En cas de contradiction entre une demande et le GDD, signale-le avant de coder.

## Règles de travail
- **Architecture** : Engine (règles) / Input Layer / Render Layer, strictement séparés. L'Engine ne dépend ni de l'affichage ni du réseau.
- **Phase actuelle : Phase 1** (moteur de combat sans plateau, en logique pure). Ne pas commencer par l'interface ni le réseau.
- **Data-driven** : cartes, armes, états, équipements en CSV/JSON. Aucune carte codée en dur. Constantes dans un fichier de réglages.
- **RNG** : un seul générateur seedé, jamais d'aléatoire libre.
- **Événements** : tout changement d'état (PV, PA, PM, block, états) passe par l'Engine, qui émet un événement. Le rendu écoute.
- **Pas de "2 héros" en dur** : le nombre de héros est variable (1 à 5).
- **Tests** : écris des tests automatiques sur les formules de dégâts, la collision, les réactions et les états. Les exemples chiffrés du GDD servent de cas de test.
- Quand une règle manque dans le GDD, **pose la question** plutôt que d'inventer, et propose une mise à jour du GDD.
- Garde le GDD à jour quand une décision est prise.
