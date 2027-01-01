# Foyer

*[English](README.md) · Français*

Un bureau Arch Linux + Hyprland installé en une commande, pensé autour d'un point
d'entrée unique (la touche Super) et du respect de la vie privée.

**Version 0.5** : système de base, pilotes, logiciels, réglages de vie privée,
instantanés Btrfs, et la nouvelle identité visuelle « braise » :

- **hub v3** (touche Super) : panneau flottant, recherche qui ouvre ses résultats
  (calcul, applications, tuiles, fenêtres, fichiers, web), tuiles, lecteur de
  musique avec égaliseur, fenêtres par bureau, calendrier (clic sur la date) ;
- **pastille** en bas au centre : notifications et historique, témoins micro /
  caméra / partage d'écran, volume, luminosité, batterie faible ;
- **thème unique** pour tout le bureau (fenêtres, terminal, lanceur, écran de
  verrouillage, applications GTK) ;
- écran de verrouillage avec ton fond d'écran et l'icône du compte.

Si le hub ou la pastille rencontrent une erreur, une version de secours prend
le relais (hub simple, notifications par mako).

> **Documentation** : ce README (installation, utilisation) ·
> [Dépannage](docs/DEPANNAGE.md) (le bureau ne s'ouvre plus, démarrage cassé…) ·
> [Architecture](docs/ARCHITECTURE.md) (pour modifier Foyer) · [Tests](tests/README.md)

## Installation

### Installation express (tout en une commande, depuis la clé)

Démarre sur la clé d'installation Arch (Secure Boot désactivé dans le BIOS),
connecte-toi à Internet (câble, ou Wi-Fi avec `iwctl` comme plus bas), puis :

```
bash <(curl -fsSL https://raw.githubusercontent.com/E-Paroxysme/Foyer/main/live.sh)
```

L'installateur Atelier demande le disque à effacer, ton compte, la phrase de
chiffrement, le nom de la machine et les choix de Foyer, montre un récapitulatif
et ne touche à rien avant que tu aies tapé le nom du disque. Il installe Arch
(Btrfs chiffré, GRUB, dans ta langue et avec ton clavier), recopie ton Wi-Fi ; au redémarrage, Foyer
s'installe tout seul à la première connexion. La méthode pas à pas ci-dessous
(archinstall) reste valable.

### 1. Préparer la clé USB

Télécharge l'ISO officielle sur <https://archlinux.org/download/> et copie-la sur
une clé USB (par exemple avec Fedora Media Writer, Ventoy, ou
`sudo dd if=archlinux.iso of=/dev/sdX bs=4M status=progress`).

### 2. Démarrer sur la clé

Au démarrage, la touche du menu de démarrage (souvent **F12**, **F11**, **F8** ou
**Échap** selon la marque) permet de choisir la clé. Mode « UEFI » de préférence ;
« Legacy » fonctionne aussi.

### 3. Se connecter à Internet

Câble Ethernet : rien à faire, c'est le plus simple. Wi-Fi : sur certains
portables, un **interrupteur sans fil** doit être sur « marche » ; vérifie ensuite que la carte n'est pas bloquée avec `rfkill list` (sinon :
`rfkill unblock wifi`). Ensuite :

```
iwctl
station wlan0 connect "NomDuReseau"
exit
```

### 4. Installer Arch avec archinstall

```
archinstall
```

Choix à faire :

| Rubrique | Choix |
| --- | --- |
| Langue / clavier | la tienne (`fr`, `us`…) |
| Disque | Effacer tout le disque, partitionnement par défaut |
| Système de fichiers | **btrfs**, avec les sous-volumes par défaut (nécessaire aux instantanés) |
| Chiffrement | **Oui** (mot de passe demandé à chaque démarrage) |
| Chargeur de démarrage | **GRUB** (fonctionne en UEFI comme en Legacy, permet de démarrer sur un instantané) |
| Nom de machine | neutre, par exemple `foyer` |
| Utilisateur | ton utilisateur, avec les droits sudo |
| Profil | **Minimal** (pas de bureau : Foyer s'en charge) |
| Audio | PipeWire |
| Réseau | **NetworkManager** (« Use NetworkManager ») : sans ça, pas de réseau après le redémarrage |
| Fuseau horaire | le tien |

Lance l'installation, puis redémarre et retire la clé.

### 5. Installer Foyer

Connecte-toi avec ton utilisateur. Si tu es en Wi-Fi : `nmtui`. Puis :

```
curl -fsSL https://raw.githubusercontent.com/E-Paroxysme/Foyer/main/install.sh | bash
```

L'installateur (écran texte aux couleurs Atelier) pose quatre questions : les
**groupes de logiciels** en plus (bureautique, création, développement, jeux,
sciences), le **thème**, l'**écran de démarrage animé** et l'**écran de connexion**
(facultatifs), puis un récapitulatif. Une barre de progression globale indique
ensuite l'avancement, et il propose de redémarrer à la fin. Compte 15 à 60 minutes selon la connexion
et les groupes choisis. Redémarre à la fin : Hyprland se
lance tout seul après la connexion.

## Utilisation

| Raccourci | Action |
| --- | --- |
| Super (seul) | Hub : recherche, tuiles, musique, fenêtres ouvertes par bureau (✕ pour fermer d'un clic) |
| Dans le hub | Flèches pour naviguer, Entrée pour ouvrir, Suppr pour fermer la fenêtre choisie, Échap |
| Clic sur la date du hub | Calendrier (← → pour changer de mois, Échap pour revenir) |
| Clic sur la pastille | Historique des notifications |
| Super + Espace | Lanceur de secours (fuzzel) |
| Super + Entrée | Terminal |
| Super + B | Navigateur (LibreWolf) |
| Super + E | Fichiers |
| Super + Q | Fermer la fenêtre |
| Super + Ctrl + Q | Forcer à quitter la fenêtre (application bloquée) |
| Ctrl + Alt + Suppr | Verrouiller, se déconnecter, veille, redémarrer, éteindre, gestionnaire de tâches |
| Ctrl + Maj + Échap | Gestionnaire de tâches (vumètres, applications, « Arrêter ») |
| Super + W | Toutes les fenêtres en vignettes (Entrée pour y aller, Suppr pour fermer) |
| Super + F | Fenêtre flottante |
| Super + T | Bureau entier : fenêtres en tuiles ou flottantes (aussi la touche FLOTTANT du hub) |
| Super + L | Verrouiller |
| Super + V | Presse-papier dans le hub : ce qui a été copié, textes épinglés (Entrée pour recopier, Ctrl+E pour épingler) |
| Super + ² | Terminal déroulant : descend du haut de l'écran, remonte à la même touche |
| Super + & é " ' … | Aller au bureau 1, 2, 3… |
| Super + Maj + & é " ' … | Envoyer la fenêtre au bureau 1, 2, 3… |
| Impr. écran / Super + Maj + S | Capture plein écran / d'une zone |
| Super + Maj + T | Copier le texte d'une zone (reconnaissance locale) |
| Super + Ctrl + Espace | Carrousel des fonds d'écran (← → puis Entrée) |
| Alt + Tab / Super + Tab | Fenêtre suivante du bureau / bureau suivant (en boucle) |
| Super + P | Vidéoprojecteur : écran du PC, dupliquer, étendre, projecteur seul (rappuyer pour changer) |
| Super + Alt + R / + Maj | Enregistrer l'écran / une zone (Vidéos/Enregistrements) ; même raccourci pour arrêter |
| Super + ; ou « : » dans le hub | Emojis et caractères spéciaux (œ, É, « », ², Ω…) |
| Super + Maj + E / clic droit dans le hub | Modifier le hub : glisser les modules, tailles, position |
| Super + Alt + B / F / Z | Projecteur : écran noir / image figée / loupe |

### Applis web

Réglages › Applications › **Applis web** : un site (messagerie, Office,
Outlook, Teams…) devient une application : sa propre fenêtre sans onglets ni barre
d'adresse, son icône dans le hub, la recherche et Alt+Tab, et sa connexion gardée à
part de ton navigateur. Chromium est installé à la première ouverture (seul
navigateur qui sait ouvrir un site « en appli »). En ligne de commande :
`foyer-webapp ajouter "Wikipédia" https://fr.wikipedia.org/`.

### Écran 4K, écran tactile, pavé tactile

- **Taille de l'affichage automatique** : Hyprland choisit selon la finesse de
  l'écran (2 sur un 4K de portable). Réglages › Écran pour forcer 100–200 %.
- **Pavé tactile** : 3 doigts gauche/droite pour changer de bureau, 4 doigts vers
  le haut pour le hub, vers le bas pour toutes les fenêtres.
- **Écran tactile** : toucher = clic, glisser = défiler ; clavier à l'écran
  (installé seulement si l'écran est tactile) avec la touche CLAVIER de l'atelier.
- **ScreenPad** (Zenbook) : luminosité ou extinction dans Réglages › Écran ; les
  touches de luminosité agissent toujours sur l'écran principal.

### Personnaliser le hub

Clic droit dans le hub › **Modifier le hub** (ou Super + Maj + E, ou Réglages › Thème) :

- **Glisser un module** (en-tête, recherche, touches, musique, instruments, atelier,
  bureaux, fenêtres, calendrier, météo, radio, disque, notes, mixeur) : sur le côté
  d'un autre pour les mettre **côte à côte** (3 par ligne au plus ; s'ils ne tiennent
  pas, l'un passe à la ligne), au-dessus ou en dessous pour le mettre seul.
- **Poignée du coin** (deux petits traits en biais) : vers le bas petit / normal / grand (chaque module a sa version :
  cassette réduite à l'afficheur, mini-vumètres, fenêtres en icônes ou en vignettes,
  météo heure par heure…) ; vers la droite, plus de place dans la ligne.
- **✕** range le module dans le **tiroir** ; on l'en ressort en le glissant ou avec « + ».
- **Position** : au centre, panneau gauche ou droit (toute la hauteur), store du haut,
  ou large en deux colonnes (grands écrans). **Par défaut** remet tout comme avant.
- **Épingler** une appli (clic droit dans Toutes les applications ou sur un résultat de
  recherche), un dossier ou un fichier (Fichiers : clic droit › Scripts › Épingler au
  hub), un site ou une commande (champ « Épingler au hub » du mode édition). En mode
  édition, les touches se réordonnent en les glissant ; ✕ les désépingle.

Au clavier aussi (mode édition) : flèches pour choisir un module, Entrée pour le
prendre puis flèches pour le déplacer (Maj+←/→ : largeur, + / − : hauteur),
Entrée pour le poser, Suppr pour le ranger, Échap pour terminer.

Tout est enregistré dans `~/.config/foyer/disposition.json` (et les touches dans
`tuiles.json`) : facile à sauvegarder ou à copier sur un autre PC.

Écran externe branché : **mode présentation** automatique (notifications coupées,
pas de mise en veille) et choix de l'affichage (Super+P : écran du PC, dupliquer,
étendre, projecteur seul). Clic sur le témoin « Présentation » pour les outils :

- **Écran noir** (Super+Alt+B) : le projecteur passe au noir, ton écran reste normal ;
- **Figer** (Super+Alt+F) : le projecteur garde l'image du moment pendant que tu
  prépares la suite (en « Dupliquer », passage d'une seconde en « Étendre ») ;
- **Loupe** (Super+Alt+Z, Super+Alt+molette ou +/−) : zoom autour du pointeur ;
- **Fin** : coupe le mode présentation jusqu'au prochain branchement.

Un témoin orange « Projecteur noir / figé ▶ » le rappelle sur ton écran ; clic (ou
le même raccourci) pour reprendre.
Dans le hub : « rester éveillé », « mise à jour », « enregistrer »… Les mises à
jour disponibles sont signalées par une notification (vérification toutes les 3 h).
Réglages › Système : stockage (« Libérer de la place »), sauvegarde sur USB
(Déjà Dup) et liaison avec le téléphone (KDE Connect, réseaux locaux seulement ; une
notification annonce chaque fichier reçu, avec « Ouvrir »).
Toutes les applications : clic droit pour désinstaller.

**Logithèque** (bouton « Logithèque » du hub, touche LOGICIELS en Atelier, ou
« installer » dans la recherche) : une sélection par catégories (internet, école,
création, sciences, jeux, outils) et la recherche dans Flathub, les dépôts d'Arch
et l'AUR. Installer, ouvrir, retirer d'un clic ; le mot de passe est demandé par
la fenêtre du système. Les paquets AUR viennent de la communauté (non vérifiés par
Arch). `foyer update` met aussi à jour l'AUR et les Flatpak. En ligne de commande :
`foyer-logitheque chercher <mots>`.

**AppImage** : un double-clic les lance (fuse2) ; Gear Lever les range dans les
applications. **Firefox** est installé à côté de LibreWolf (sans télémétrie ;
Netflix, Disney+ et les sites à lecture protégée y marchent).

**Jeux** : `foyer installer jeux` active les bibliothèques 32 bits d'Arch
(multilib) et installe Steam, Heroic (Epic, GOG, Amazon), Lutris, ProtonPlus,
gamemode et MangoHud, avec les pilotes 32 bits de la carte graphique. Les jeux à
anti-triche intégré au noyau de Windows (Valorant, League of Legends, Fortnite…)
ne marchent pas sous Linux. Sur un portable avec carte NVIDIA, le bureau reste
sur la puce Intel/AMD ; `prime-run <jeu>` lance un jeu sur la NVIDIA.

La recherche du hub fouille aussi **dans le texte** des documents (PDF, Word,
LibreOffice… de Documents, Bureau et Téléchargements), avec ripgrep-all : les
résultats arrivent sous « Dans les documents », avec le passage trouvé.

### Thème Atelier (rétro clair)

`foyer theme atelier` : fond clair, touches à LED (allumée quand l'application a
une fenêtre ouverte), lecteur cassette pour toute application qui joue du son
(Spotify, LibreWolf, mpv… via MPRIS), molette de volume, vumètres CPU / GPU et
bargraphe de mémoire, animation d'allumage à l'ouverture du hub. Touches du bas :

- **Mixeur** : volume de la sortie, du micro et de chaque application qui joue.
- **Radio** : FIP, France Inter, France Culture, France Musique, Nova (avec le
  titre en cours). Ajoute tes stations dans `~/.config/foyer/radios.json`.
- **Calcul** : calculatrice (clavier accepté ; clic sur l'afficheur pour copier).
- **Météo** : Open-Meteo, sans compte ; ville réglée dans la vue météo.
- **Envoi** : LocalSend, pour envoyer des fichiers vers un téléphone ou un autre
  ordinateur du même réseau (sans compte ni Internet).
- **Fenêtres** : la vue en vignettes (Super + W).

Clés USB et disques branchés : petite disquette dans la pastille ; clic pour
éjecter. Sons du système (clic des touches, notifications) : Réglages › Son,
désactivés par défaut. Imprimantes et scanners : Réglages › Imprimantes.

### Fonds d'écran et ambiances

**Fonds** : Réglages › Thème › Fond d'écran, ou le carrousel (Super + Ctrl +
Espace). Dépose tes images dans `Images/Fonds` : elles passent en premier. Un GIF
s'anime (awww) ; une vidéo aussi si le paquet AUR `mpvpaper` est installé (sans
son, en boucle ; à toi de voir sur batterie). Les couleurs du bureau peuvent
venir du fond (sobre, fidèle, expressif), contrastes vérifiés.

**Ambiances** : tout un bureau d'un coup (Réglages › Thème › Ambiance, ou
`foyer ambiance`). « Garder ce bureau » enregistre le tien ; le premier changement
garde aussi « Mon bureau ». Une ambiance est un dossier dans
`~/.config/foyer/ambiances/<nom>/` :

| Fichier | Rôle |
|---|---|
| `ambiance.json` | nom, description, `theme` (comme `~/.config/foyer/theme.json`), `disposition` (hub), `fond` (`"theme"` : fond dessiné) |
| `fond.jpg` / `.gif` / `.mp4` | le fond d'écran |
| `sons/*.wav` | `touche`, `ouverture`, `notification`, `capture`, `alerte` |
| `elements/*.qml` | éléments sur mesure (barre en haut, widgets…) ; `import "../.."` donne Theme, Langue, Icone… |
| `hyprland.lua` | effets d'Hyprland (animations, flou, marges), retirés au changement d'ambiance |
| `modeles/` + `cibles.json` | colorer d'autres applications : `{ "kitty.tpl": "~/.config/kitty/couleurs.conf" }`, repères `@@couleurs.accent@@` (`.nu` sans #, `.rgb` en « r, g, b ») |

Le thème colore aussi le terminal (ses 16 couleurs font partie du thème, section
`terminal`), btop, Neovim (`:colorscheme foyer`, d'office s'il n'a pas encore de
configuration), fzf et bat. Tes propres modèles, hors ambiance :
`~/.config/foyer/modeles/` avec le même `cibles.json` (cibles dans `~/.config`).

Firefox, les applications GTK (Fichiers…) et KDE (KDE Connect…) suivent aussi le
thème, sans rien installer de plus : `bin/foyer-applis` écrit un thème GTK 3
« Foyer », une feuille GTK 4 et les couleurs de `kdeglobals`. Il faut fermer et
rouvrir les applications ; Firefox doit garder son thème « Système ». À couper
dans Réglages › Apparence (`applis.couleurs`). Une application Qt sans KDE ne
suit que le clair ou le sombre. Un `gtk.css` ou des couleurs KDE déjà à toi sont
gardés.

Exemple complet : `defaults/ambiances/barre-du-haut` (une barre en haut de
l'écran). Partager : `foyer ambiance installer <adresse git>`. Comme pour les
thèmes d'Omarchy, le code d'une ambiance installée (éléments, `hyprland.lua`) ne
s'exécute qu'après `foyer ambiance autoriser <id>` (ou le bouton Autoriser) ;
avant, elle s'applique sans lui.

### Bibelots du bureau

De petits objets posés sur le fond d'écran, sous les fenêtres : **piles** (PC,
téléphone par KDE Connect, souris…), **éphéméride** (prochain rendez-vous),
**carnet** (les notes du hub), **chapitres**, **horloge**. Clic droit sur l'un
d'eux, ou Réglages › Hub et bureaux › « Ranger le bureau » : une grille, comme sur
un téléphone. On glisse, on tire un bord pour changer la taille, deux bibelots ne
se chevauchent jamais. La grille s'adapte à l'écran, le rangement suit.

Chacun peut créer les siens (Réglages › Hub et bureaux › Créer un bibelot) : une
commande suffit, Foyer dessine. Guide : [docs/BIBELOTS.md](docs/BIBELOTS.md).

### Nouveaux chapitres

Clic droit sur le bibelot « Chapitres » (ou le titre du module du hub) : le tableau
des séries, avec le dernier chapitre lu (modifiable à la main), le dernier sorti et
le nombre à lire. « 2 à lire » ouvre le premier des deux.

Une série s'ajoute par son titre si elle passe sur la page d'accueil de Scan-Manga,
sinon par le lien de sa page. Elle peut avoir plusieurs sources : page d'un autre
site qui liste ses chapitres, flux RSS… Un chapitre n'est annoncé qu'une fois, par
la première qui le sort. Une source est testée avant d'être acceptée ; une page qui
charge sa liste après coup ou refuse les robots ne marche pas. Page d'accueil lue
toutes les 30 minutes, sources toutes les 2 heures.

## Mettre à jour

```
foyer update             # tout
foyer update vie-privee  # un seul module
foyer update --tout      # relance aussi les modules sans changement (sautés sinon)
foyer modules            # liste des modules
foyer groupes            # groupes de logiciels optionnels (✔ = installé)
foyer installer sciences # ajoute un groupe plus tard
foyer theme liste        # thèmes disponibles (braise, ocean, foret, aube, ardoise, atelier)
foyer theme ocean        # choisit un thème
foyer theme              # réapplique après avoir modifié ~/.config/foyer/theme.json
foyer connexion graphique  # écran de connexion Foyer (au prochain démarrage)
foyer connexion directe    # disque chiffré : bureau dès la phrase du disque, sans écran de connexion
foyer connexion console    # revient à la connexion en console
foyer demarrage anime      # écran de démarrage animé (Plymouth)
foyer demarrage texte      # revient au démarrage en texte
foyer version            # version installée
foyer history            # versions installées sur cet ordinateur
foyer rollback           # revient à la version précédente de Foyer
foyer rollback 2d72f49   # revient à une version précise
```

Écran de connexion et de démarrage : **facultatifs**, car ils touchent au
démarrage. L'écran de connexion Foyer (greetd) bascule tout seul sur un écran
texte (tuigreet) s'il échoue deux fois ; en dernier recours, Ctrl + Alt + F2,
se connecter, puis `foyer connexion console`. L'écran de démarrage (Plymouth)
montre un lecteur où entre la disquette « FOYER », puis le logo disquette dont la barre suit l'avancement réel (l'animation ne ralentit jamais le démarrage) ; l'écran suivant s'ouvre avec un effet de vieux téléviseur. Il affiche aussi la demande du mot de passe du disque chiffré ; `foyer demarrage
texte` défait tout (copie de l'ancienne config : `/etc/mkinitcpio.conf.avant-foyer`).

`foyer rollback` (ou la tuile « Version précédente ») remet Foyer et ses fichiers
de config sur la version d'avant ; tes fichiers de `~/.config/foyer` ne sont pas
touchés. Plusieurs `rollback` d'affilée remontent pas à pas ; `foyer update`
revient à la dernière version. Les logiciels d'Arch, eux, se restaurent avec les
instantanés Btrfs (voir plus bas).

La mise à jour se répare seule : le dossier `~/.local/share/foyer` est toujours
réaligné sur la version publiée (une modification faite à la main dedans est
sauvegardée dans `~/.local/state/foyer/` puis remplacée), et la commande
`foyer` restaure son propre programme s'il a été abîmé. En dernier recours :
`bash ~/.local/share/foyer/bin/foyer update`.

Tuiles du hub : modifie `~/.config/foyer/tuiles.json` (jamais écrasé) ; le hub
relit le fichier tout seul.

Disposition du hub : `~/.config/foyer/disposition.json` (jamais écrasé, relu tout
seul) : en-tête `compacte`, `ligne` ou `centree` ; bureaux `titres`, `segments`
ou `badges` ; égaliseur `colonnes` ou `aucun` ; widgets à afficher.

Thème : `foyer theme <nom>` choisit un thème tout prêt. Pour l'ajuster,
`~/.config/foyer/theme.json` (jamais écrasé, il retient le thème choisi dans
`base`) : mets-y seulement ce que tu veux changer, avec les noms du thème par défaut
(`~/.local/share/foyer/defaults/foyer/theme.json`), puis `foyer theme`. Exemple :

```json
{ "couleurs": { "accent": "#5aa0e8" } }
```

Le thème colore aussi les dossiers de l'explorateur de fichiers (icônes Papirus,
clé `icones.dossiers` : orange, blue, green, pink, bluegrey…) ; les icônes des
applications restent les officielles.

Icône du compte (écran de verrouillage) : une image carrée dans `~/.face`, puis
`foyer theme`. Sans elle, un rond aux couleurs du thème.

Réglages : tape « réglages » (ou « wifi », « son », « thème », « batterie »…) dans
la recherche du hub, ou `qs -c foyer ipc call hub reglages wifi`. Rubriques : compte
(photo, nom, mot de passe, fond d'écran), Wi-Fi et mode avion, Bluetooth, son,
écrans (luminosité, éclairage nocturne, taille, vidéoprojecteur en recopie ou
extension, résolution, orientation), énergie (veille, capot, mode d'énergie,
limite de charge), souris et clavier (dispositions, Alt+Maj pour changer),
notifications, thème, accessibilité, confidentialité, applications (par défaut,
au démarrage), agendas, système (mises à jour, instantanés Btrfs, infos). Ce qui est réglé ici est rangé dans
`~/.config/foyer/reglages.json` et survit aux mises à jour.

Agenda : clic sur la date du hub. Ajoute un événement en une phrase
(« lundi de 14h à 15h réunion https://… // salle 2 » : la date, les heures, le
lien de visio et la note après `//` sont reconnus). Les événements sont des
fichiers `.ics` dans `~/.local/share/foyer/agenda/personnel`. Pour brancher un
agenda extérieur : `foyer agenda brancher` (ou le lien en bas du calendrier).
Lien iCal (emploi du temps de l'école ou du travail, agenda partagé) = lecture seule ; compte CalDAV
(Nextcloud, Google, iCloud, Infomaniak…) = lecture et écriture. Synchronisation
toutes les 15 minutes, rappel dans la pastille 15 minutes avant chaque événement.
Autres commandes : `foyer agenda liste`, `foyer agenda retirer <nom>`,
`foyer agenda synchroniser`. Le mot de passe CalDAV est rangé dans
`~/.config/foyer/agendas/` (lisible par toi seul).

Barres de titre : toutes les fenêtres reçoivent réduire / agrandir / fermer grâce à
l'extension officielle hyprbars, compilée par `hyprpm` (module `barres`, à lancer
depuis la session : `foyer update barres`). Une fenêtre réduite se retrouve dans
le hub (« Fenêtres réduites ») ; un clic la ramène. Après une mise à jour
d'Hyprland, `foyer update` recompile l'extension ; tant que ce n'est pas fait,
Hyprland démarre normalement, sans barres. Journal : `~/.local/state/foyer/hyprpm.log`.

Fond d'écran : remplace `~/.config/foyer/fond.jpg` par l'image de ton choix.

Tes réglages personnels vont dans `~/.config/foyer/perso.lua` : ce fichier n'est
jamais écrasé. Les autres fichiers de config marqués « Géré par Foyer » sont
remplacés à chaque mise à jour.

## Vie privée, réglages par défaut

- Disque chiffré (choisi dans archinstall).
- Pare-feu : toutes les connexions entrantes bloquées.
- DNS chiffré vers Quad9, trois modes dans Réglages › Confidentialité : **souple**
  (par défaut : chiffré quand le réseau le permet, sinon en clair, Internet ne
  coupe jamais), **strict** (toujours chiffré ; plus rien ne marche si le réseau
  bloque le port 853) et **réseau** (DNS de la box, pour les Wi-Fi d'hôtel ou de
  gare à page de connexion). Si le mode strict bloque, `foyer update` repasse
  tout seul en souple.
- Adresse MAC différente par réseau et par démarrage.
- Avahi désactivé, Bluetooth éteint au démarrage.
- Télémétrie de VS Code désactivée.
- Historique du presse-papier vidé à chaque session.
- LibreWolf, suite Proton, Flatseal, Metadata Cleaner installés.

Pour aller vite, `foyer update` saute les modules dont rien n'a changé (code,
fichiers utilisés, choix, matériel) depuis leur dernière réussite, sauf la mise à
jour du système et les micrologiciels ; tout est relancé au moins tous les 14
jours. La durée de chaque module est notée dans le journal. Les miroirs Arch sont
choisis chaque semaine parmi les plus rapides (reflector), 10 téléchargements en
parallèle.

## Santé de la machine

- **News d'Arch Linux** : `foyer update` les affiche avant de mettre le système à
  jour. Si l'une demande une intervention manuelle, la mise à jour s'arrête par
  défaut (`foyer nouvelles` pour les relire).
- **Micrologiciels** (fwupd) : BIOS/UEFI, SSD… proposés pendant `foyer update`
  quand le fabricant les publie (pas toutes les marques le font).
- **Disques** (smartd) : notification si un disque montre un signe de faiblesse.
- **Mémoire pleine** (earlyoom) : plutôt que de laisser l'ordinateur se figer, un
  programme est fermé (d'abord un onglet de navigateur, jamais le bureau) et une
  notification dit lequel et pourquoi. Historique : `~/.local/state/foyer/memoire.log`.
- **Rapidité** : `foyer mesure` chronomètre l'ouverture du hub (et les images
  perdues pendant les animations), le lancement de quelques applis jusqu'à leur
  fenêtre, la mémoire prise par le bureau et le démarrage. Les résultats sont
  gardés : la mesure suivante affiche l'écart (avant/après un changement).

## Quand le bureau ne s'ouvre plus

- **Écran de connexion** : si la session s'arrête juste après la connexion deux
  fois de suite, l'écran de connexion texte prend le relais au lieu de boucler.
- **`foyer secours`** : depuis une console (Ctrl+Alt+F3, connexion), un menu à
  chiffres : rapport d'erreurs, ouvrir le bureau en voyant les messages, écran
  de connexion texte, mettre ses réglages de côté, couper les barres de titre,
  revenir à la version précédente de Foyer, Wi-Fi, mise à jour, instantanés.
- **Noyau de secours** (linux-lts) : Échap pendant le démarrage › Options
  avancées › linux-lts, si une mise à jour du noyau ou d'un pilote empêche de
  démarrer. Pour ne pas l'installer : `echo non > ~/.config/foyer/noyau-secours`.

## Revenir en arrière

Un instantané du système est pris avant et après chaque installation de paquets.
Si une mise à jour casse le démarrage : au menu GRUB, choisis « Arch Linux
snapshots » et démarre sur l'instantané précédent. La restauration définitive
depuis cet instantané reste à valider sur la machine (la procédure dépend de
la disposition des sous-volumes créée par archinstall).

## Langue

Interface en français ou en anglais : Réglages › Compte › **Langue de
l'interface**, ou `foyer langue fr|en`. Le hub, la pastille et les réglages
changent tout de suite ; l'écran de verrouillage suit. L'installation depuis la
clé demande la langue et le clavier en premier. Les traductions sont dans
`defaults/langues/` (le texte français sert de clé) : ajouter une langue, c'est
ajouter un fichier.

## Journal

En cas de problème : `~/.local/state/foyer/journal.log`.

## Licence

MIT (voir [LICENSE](LICENSE)). Police VT323 : SIL Open Font License
(`defaults/polices/VT323-OFL.txt`).
