# Architecture de Foyer

Pour qui veut modifier Foyer. L'utilisation est dans le [README](../README.md),
les pannes dans [DEPANNAGE.md](DEPANNAGE.md), l'emplacement de chaque fichier
(et ce qu'il faut sauvegarder) dans [FICHIERS.md](FICHIERS.md).

## Vue d'ensemble

```
 dépôt (~/.local/share/foyer)        ce qu'il produit sur la machine
 ─────────────────────────────       ──────────────────────────────────────────
 bin/foyer  ── lance ──►  modules/NN-*.sh ──►  paquets, services, /etc (sudo)
                                         └──►  ~/.config (copies de defaults/)
 defaults/quickshell/foyer  ──────────────►  ~/.config/quickshell/foyer  (hub, pastille…)
 defaults/greeter, plymouth ──────────────►  /usr/share/foyer, /usr/local/bin
 bin/foyer-*  (Python/sh)   ◄── appelés par le hub, les modules, systemd
```

Principe : **le dépôt appartient à Foyer, `~/.config/foyer` à la personne**. `foyer
update` aligne le dépôt sur GitHub (les modifications locales sont sauvegardées
puis remplacées) et relance les modules ; les fichiers de `~/.config/foyer`
(choix, disposition du hub, tuiles, `perso.lua`) ne sont jamais écrasés.

## La commande `foyer` (bin/foyer)

- `install` : installateur (choix des logiciels, thème, démarrage), tous les modules, migrations.
- `update` : met à jour le dépôt, **se relance** avec la nouvelle version, lit les
  news d'Arch (`foyer-nouvelles`), lance les modules, puis les migrations.
- Modules **sautés** s'ils n'ont pas changé : empreinte (`empreinte_module`) = code
  du module + `commun.sh` + choix de `~/.config/foyer` + ce dont il dépend (dossiers
  de `defaults/`, version d'Hyprland, `lspci`…). Notée après chaque réussite dans
  `~/.local/state/foyer/empreintes/`. Toujours lancés : `depots`, `sante`. Relance
  forcée après 14 jours ou avec `--tout`. **Un module qui lit un nouveau fichier
  doit l'ajouter à son empreinte**, sinon un changement de ce fichier passera inaperçu.
- `rollback`, `history` : versions de Foyer (git). `secours` : menu de dépannage.

## Les modules (modules/NN-nom.sh)

Exécutés dans l'ordre des numéros, chacun dans son propre bash (`set -euo pipefail`),
avec `modules/commun.sh` (affichage, `pacman_installer`, `ecrire_systeme`,
`deposer`, `activer_service`…). Règles :

- **idempotents** : relancer un module ne casse rien et ne refait que le nécessaire ;
- n'écrire dans `/etc` qu'avec `ecrire_systeme` (écrit seulement si le contenu change) ;
- noter ce qui est ajouté au démarrage (paramètres, MODULES) dans `~/.local/state/foyer`
  pour pouvoir le retirer (`foyer demarrage texte`) ;
- tout ce qui peut empêcher de démarrer ou de se connecter est **opt-in** ou a une
  voie de secours (greeter → tuigreet, noyau LTS, instantanés).

| Module | Rôle |
|---|---|
| 10-depots | pacman, miroirs (reflector), mise à jour système, yay, AUR, Flatpak |
| 20-pilotes | microcode, pilotes graphiques (détection par identifiant PCI), profil graphique |
| 30-paquets | listes `paquets/*.txt` et groupes choisis (exclus/ajouts) |
| 40-vie-privee | pare-feu, DNS chiffré, MAC aléatoire, Firefox |
| 45-theme | thème (couleurs → Hyprland, GTK, terminal, Quickshell…) ; `foyer-applis` (Firefox, GTK, KDE) |
| 50-bureau | Hyprland, hub, pastille, verrouillage, Nautilus |
| 55-barres | compile hyprbars pour la version d'Hyprland installée |
| 56-agenda | khal / vdirsyncer, minuteries ; minuteur des nouveaux chapitres ; bibelots perso (`foyer-bibelots`, voir BIBELOTS.md) ; `foyer-telephone` (fichiers reçus) |
| 60-services | services système, extinction rapide |
| 65-sante | fwupd, smartd, earlyoom + `foyer-memoire` |
| 70-instantanes | snapper, snap-pac, grub-btrfs |
| 80-connexion | greetd + greeter Foyer, Plymouth, démarrage propre, image allégée |
| 85-secours | noyau LTS dans GRUB |

Une **migration** (`migrations/NNNN-*.sh`) est un changement à faire **une seule
fois** sur les machines déjà installées (renommer un réglage…).

## L'interface (defaults/quickshell/foyer)

Quickshell (QML). `shell.qml` crée les fenêtres : `Hub.qml` (Super), `Pastille.qml`
(notifications, volume…), `Securite.qml` (Ctrl+Alt+Suppr), `Apercu.qml` (Super+W)…
`Theme.qml` lit `~/.config/quickshell/foyer/theme.json` (écrit par le module thème). Pour
qu'un élément s'accorde aux thèmes rétro et classiques sans « Theme.retro ? … : … »,
utiliser les jetons : `encreModule`, `paleModule`, `fondModule`, `fondCreux`,
`bordModule`, `bordTouche`, `arrondiModule`, `policeDonnees`, et `accentTexte`
pour de l'accent en couleur de texte (contraste AA).

**Hub** : l'accueil est fait de modules (`ModuleHub` + contenu) placés par
`Disposition.js` (fonctions pures : normaliser le fichier, placer, cible du
glisser-déposer). La disposition vit dans `~/.config/foyer/disposition.json`,
écrite par `foyer-reglages disposition modules=…` (une écriture regroupée 400 ms
après le dernier changement). Les touches épinglées : `tuiles.json`, via `foyer-epingler`.
**Hub.qml est la source** (les anciens scripts de génération ne servent plus).
Un fichier par partie, pour savoir où intervenir :

| Partie | Fichier |
|---|---|
| cadre d'un module (taille, glisser-déposer, mode édition) | `ModuleHub.qml` |
| en-tête (heure, date, batterie, arrêt) | `ModEntete.qml` |
| barre de recherche | `Hub.qml` (tout le clavier du hub passe par elle) |
| navigation et édition au clavier (flèches, Entrée, Échap) | `ClavierHub.qml` |
| pastille (haut d'écran) : pilule, témoins, historique des notifications | `Pastille.qml`, `PilulePastille.qml`, `Pilule.qml`, `Temoin.qml`, `HistoriquePastille.qml` |
| résultats de la recherche | `ResultatsRecherche.qml` |
| touches épinglées | `ModTouches.qml` |
| musique | `ModMusique.qml` (+ `Cassette.qml` en Atelier) |
| instruments | `ModInstruments.qml` |
| atelier (touches au choix) | `ModAtelier.qml` |
| bureaux | `ModBureaux.qml` |
| fenêtres, calendrier, météo, radio, disque, notes, mixeur, réglages rapides | `ModFenetres.qml`, `ModCalendrier.qml`… `ModRapides.qml` (+ `BulleRapide.qml`) |
| rangées de touches centrées | `GrilleCentree.qml` |
| réglages : données et actions | `Reglages.qml` ; chaque rubrique : `Rubrique*.qml` (affichage seul) ; éléments communs : `Carte`, `Ligne`, `LigneInter`, `LigneSegments`, `Etiquette`, `ChoixRadio`, `Lien`, `ChampWeb` |

Chaque partie reçoit le hub par `hub: soiMeme` (ou `hub: contenuMod.hub` depuis
une partie) : écrire `hub: hub` viserait la propriété de la partie elle-même.
Même règle dans les réglages avec `reglages: soi`.

**Couleurs : toujours un jeton de `Theme.qml`, par rôle.** `accent` (surfaces),
`accentTexte` (texte ou lien orange), `surAccent` (texte posé sur l'accent),
`alerte` (rouge), `surSombre` (texte sur touche sombre), etc. Aucune couleur
`"#rrggbb"` dans un fichier QML : `tests/couleurs.py` le refuse (exceptions
justifiées dans le test, ou ligne marquée `// couleur fixe : <raison>`). Sinon,
changer de thème laisse des morceaux aux couleurs d'un autre.

**Lire un état : toujours `Commande`.** Une lecture (sondes, météo, Wi-Fi,
recherche…) passe par `Commande.qml`, jamais par un `Process` écrit à la main :
délai maximal, pas de lecture en double, cadence seulement quand c'est utile
(`actif`), décodage de la sortie, et les échecs notés dans `JournalHub`
(`~/.local/state/foyer/hub-erreurs.json`, résumé par `foyer verifier`). Restent
des `Process` directs : les programmes qui tournent en continu par nature
(`mpv`, `systemd-inhibit`, enregistrement d'écran) et quelques actions
ponctuelles qui affichent leur propre message d'erreur.

**Le hub ne porte pas les tâches longues.** Il tourne en service systemd
utilisateur (`foyer-hub.service`, relancé s'il plante ; après 5 plantages en
2 minutes, `foyer-hub-echec.service` prévient). Les installations et retraits de
la Logithèque passent par `bin/foyer-taches` : une unité systemd par tâche, une
tâche à la fois, état et sortie dans `~/.local/state/foyer/taches/`. Le hub ne
fait que lancer et relire la liste : une installation continue si le hub
redémarre, et il retrouve où elle en est. Toute nouvelle action longue
(plus de quelques secondes) doit passer par `foyer-taches`.

**Écran de connexion** : `defaults/greeter/shell.qml` dans `cage`, lancé par
`foyer-greeter` (greetd). Il lance la session par `uwsm start hyprland-uwsm.desktop`
directement (voir `tests/banc/greeter.py`).

## Tests

`tests/lancer.sh` (et GitHub Actions à chaque envoi) — détail dans
[tests/README.md](../tests/README.md). Avant d'envoyer une modification d'interface :
`QT_QPA_PLATFORM=offscreen python3 tests/banc/banc.py atelier accueil` doit finir
par `ERREURS 0`.

## Fichiers d'état

Détail fichier par fichier, et règles pour en ajouter : [FICHIERS.md](FICHIERS.md).

| Où | Quoi |
|---|---|
| `~/.config/foyer/` | choix et réglages de la personne (jamais écrasés) |
| `~/.local/state/foyer/` | journal, empreintes, versions, tâches, fichiers fabriqués (`genere/`) |
| `$XDG_RUNTIME_DIR/foyer/` | fichiers de la session en cours |
| `/usr/share/foyer/`, `/usr/local/lib/foyer/` | greeter, alerte disque (installés par les modules) |

## Langues

- Interface : tout texte affiché passe par `Langue.t("texte français")`
  (singleton `Langue.qml`). Le français sert de clé ; les traductions sont dans
  `defaults/langues/<code>.json`. `tests/traductions.py` vérifie que chaque texte
  a sa traduction anglaise.
- Langue choisie : `~/.config/foyer/langue` (`fr` ou `en`), sinon `LANG`.
  `foyer langue en`, ou Réglages › Compte. Côté bash : `langue_foyer` et
  `t "texte"` (modules/commun.sh).
- Écran de connexion : le greeter ne lit pas `~/.config` ; `80-connexion.sh`
  écrit la langue et le clavier du compte dans `/usr/share/foyer/greeter/`.
- Ajouter une langue : copier `en.json`, traduire les valeurs, puis ajouter le
  code dans `Langue.qml`, `langue_foyer` et le choix de Réglages.
