# Tests de Foyer

`tests/lancer.sh` lance tout (≈ 1 min) ; `tests/lancer.sh rapide` saute le banc QML.
GitHub Actions lance la même chose à chaque envoi (`.github/workflows/tests.yml`).

| Quoi | Fichier | Type |
|---|---|---|
| Syntaxe de tous les scripts bash/sh/Python, shellcheck (erreurs) | `lancer.sh` | statique |
| Placement des modules du hub, glisser-déposer, fichier abîmé | `disposition.test.js` | unitaire (node) |
| Épingler, news d'Arch, veille mémoire, disposition (foyer-reglages) | `test_scripts.py` | unitaire (Python) |
| Écran de connexion qui ne boucle pas (cage/qs/tuigreet factices) | `greeter_boucle.sh` | intégration |
| Hub et toutes ses vues, deux thèmes, mode édition : aucune erreur QML | `banc/banc.py` | intégration (Qt hors écran) |
| Connexion : mauvais mot de passe refusé, session lancée par `uwsm start` | `banc/greeter.py` | intégration |
| Modules du hub en petit / normal / grand, seuls et à trois par rangée : rien ne déborde ni n'est écrasé | `audit_hub.py` | intégration (deux thèmes) |

Pas couvert (à vérifier à la main sur une vraie machine) : modules d'installation
de bout en bout (pacman, sudo), démarrage (GRUB, Plymouth, initramfs), Hyprland.
Le banc QML utilise des modules Quickshell factices (`banc/stubs/`) : il trouve
les erreurs de QML et de logique, pas les différences de comportement du vrai
Quickshell.

Banc à la main : `QT_QPA_PLATFORM=offscreen python3 tests/banc/banc.py atelier accueil appel:hub.modifier cap:hub=edition`
(captures dans `tests/banc/travail/`).
