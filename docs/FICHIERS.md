# Où Foyer range ses fichiers

Foyer suit la règle habituelle de Linux (spécification XDG) : chaque fichier va
dans un dossier selon ce qu'il est, pas selon le programme qui l'écrit.

| Dossier | Ce qu'il contient | À sauvegarder ? | Si on le perd |
|---|---|---|---|
| `~/.config/foyer/` | **tes réglages et tes contenus** : disposition du hub, thème, langue, notes… | **oui** | on repart des réglages d'origine |
| `~/.local/state/foyer/` | **l'état de Foyer** : historique des mises à jour, journaux, mesures, fichiers fabriqués à partir du thème | non | Foyer le refait au prochain `foyer update` |
| `~/.cache/foyer/` | ce qui se retélécharge ou se recalcule (agendas, météo…) | non | rien : c'est refait à la demande |
| `$XDG_RUNTIME_DIR/foyer/` | fichiers de la session en cours (mesure du hub, image figée du projecteur, enceintes Sonos trouvées) | non | effacé à chaque extinction, c'est voulu |
| `/etc/foyer/reseaux-confiance` | système : réseaux de confiance (Réglages › Confidentialité), un identifiant de connexion par ligne | oui, si tu y tiens | les appareils du réseau local ne joignent plus le PC tant qu'on ne les a pas re-cochés |
| `/var/lib/foyer/` | système (écrit en administrateur) : copies d'avant régénération du démarrage, date de l'image de secours | non | la prochaine régénération les refait |
| `/boot/foyer-secours/` | image du dernier démarrage réussi (noyau + initramfs) | non | refaite au démarrage réussi suivant |

Le dépôt lui-même est dans `~/.local/share/foyer` ; `~/.config/hypr`,
`~/.config/quickshell/foyer`, `~/.config/foot`… sont des copies déposées par
Foyer depuis `defaults/` (refaites à chaque mise à jour : ne pas les modifier,
utiliser `~/.config/foyer/perso.lua` et les réglages).

**Pour sauvegarder Foyer, `~/.config/foyer/` suffit.** Pour repartir de zéro
sans rien perdre : `foyer-secours` (menu « mettre mes réglages de côté »).

## `~/.config/foyer/` : réglages et contenus

| Fichier | Rôle | Écrit par |
|---|---|---|
| `reglages.json` | réglages divers (écran, énergie, confidentialité…) | Réglages, `foyer-reglages` |
| `disposition.json` | disposition du hub (rangées, tailles, tiroir, touches de l'atelier) | Modifier le hub ; jamais écrasé par Foyer |
| `tuiles.json` | touches épinglées du hub | hub |
| `bureaux.json` | mode par défaut des bureaux et mode de chaque bureau (tuiles / flottant) | hub, Super+T, `foyer-bureaux` |
| `theme.json` | personnalisation du thème (couleurs, police…) par-dessus le thème choisi | Réglages › Apparence, `foyer theme` |
| `fond.jpg`, `fond.auto` | fond d'écran ; `fond.auto` : fond choisi par Foyer (suit le thème) tant que tu n'en as pas choisi un | Réglages › Apparence |
| `langue` | langue de l'interface (`fr`, `en`) | `foyer langue` |
| `connexion` | ouverture de session : `graphique`, `directe` ou `console` | `foyer connexion`, Réglages › Système |
| `demarrage` | animation au démarrage (`anime` ou rien) | `foyer demarrage` |
| `profil-graphique` | `eco` ou `normal` (effets graphiques) | Réglages, détection du matériel |
| `dns` | mode DNS : `souple`, `strict` ou `reseau` | Réglages › Confidentialité |
| `noyau-secours` | `non` pour ne pas installer le noyau de secours | à la main |
| `groupes`, `exclus`, `ajouts` | groupes de logiciels choisis, paquets décochés, paquets ajoutés | installateur, `foyer groupe` |
| `perso.lua` | tes réglages Hyprland en plus (raccourcis, règles de fenêtres) | toi |
| `sans-barre.txt` | applications sans barre de titre (une classe par ligne) | toi |
| `hub.env` | variables d'environnement du hub (`NOM=valeur`) | toi ; Foyer en machine virtuelle |
| `radios.json` | radios ajoutées | hub › Radio |
| `notes.txt` | notes du hub | hub › Notes |
| `presse-papier.json` | éléments épinglés du presse-papier | hub › Presse-papier |
| `agendas.json`, `agendas/` | agendas abonnés et leurs identifiants (mode 600) | Agenda |

## `~/.local/state/foyer/` : état de Foyer

| Fichier | Rôle |
|---|---|
| `empreintes/` | empreinte de chaque module à la dernière installation (ne relancer que ce qui a changé) |
| `migrations-faites` | migrations déjà appliquées |
| `versions` | historique des versions installées (`foyer revenir`) |
| `journal.log` | journal des mises à jour |
| `modifs-locales-*.diff` | modifications du dépôt mises de côté avant une mise à jour |
| `mesures/` | résultats de `foyer mesure` (comparaison avec la fois précédente) |
| `memoire.log` | relevés de `foyer-memoire` |
| `bureaux-flottees.json` | fenêtres rendues flottantes par Foyer (pour les ranger en repassant en tuiles) |
| `agenda-rappels.json` | rappels d'agenda déjà montrés |
| `genere/` | fichiers fabriqués à partir du thème : `cava.conf` (égaliseur), `session-theme.sh` |
| `hub-erreurs.json` | 100 dernières lectures du hub en échec (délai dépassé, commande en erreur) ; résumé par `foyer verifier` |
| `taches/` | tâches longues (installations de la Logithèque) : état `ID.json` et sortie `ID.log`, gardés 7 jours (`foyer-taches`) |

## Règles pour le code

- Un **choix de l'utilisateur** ou un **contenu qu'il a créé** va dans
  `~/.config/foyer/`. Tout le reste va ailleurs.
- Un fichier **fabriqué** (à partir d'un modèle, d'une détection) va dans
  `~/.local/state/foyer/genere/` et n'est jamais à modifier à la main.
- Tout ce qui ne survit pas à l'extinction va dans `$XDG_RUNTIME_DIR/foyer/`
  (créé par `foyer-hub`), jamais directement dans `/tmp` ni à la racine de
  `$XDG_RUNTIME_DIR`.
- On écrit en **atomique** (fichier temporaire puis renommage) tout fichier
  relu par le hub, pour qu'il ne lise jamais un fichier à moitié écrit.
- Déplacer un fichier existant demande une **reprise de l'ancien emplacement**
  (lecture de l'ancien, écriture au nouveau) ou une migration (`migrations/`).
