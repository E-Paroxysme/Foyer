# Dépannage

Pour chaque situation : ce qu'on voit, quoi faire, dans l'ordre. Rien ici n'efface
tes fichiers.

> **Le réflexe** : si le bureau ne s'ouvre pas, **Ctrl+Alt+F3**, connexion avec ton
> nom d'utilisateur et ton mot de passe, puis `foyer secours`. Le menu propose le
> rapport d'erreurs (option 1) et presque toutes les réparations ci-dessous.

## L'écran de connexion revient après le mot de passe

C'est la session (Hyprland) qui s'arrête aussitôt. Au deuxième essai raté,
l'écran de connexion texte prend le relais tout seul.

1. Ctrl+Alt+F3, connexion, `foyer secours` › **1** (rapport) : photographie la fin.
2. `foyer secours` › **2** : ouvre le bureau d'ici ; s'il échoue, l'erreur reste affichée.
3. Si c'est arrivé après une mise à jour de Foyer : **6** (version précédente).
4. Si c'est arrivé après tes propres réglages (`perso.lua`…) : **4** (les mettre de côté).
5. Retour : `exit`, puis **Ctrl+Alt+F1**.

## L'ordinateur ne démarre plus après une mise à jour

1. Si le démarrage a échoué, le menu de démarrage s'affiche tout seul au
   démarrage suivant, sur **Foyer — dernier démarrage réussi**. Sinon, garde
   **Maj** enfoncée pendant le démarrage pour l'afficher.
2. **Foyer — dernier démarrage réussi** : le noyau et l'image de démarrage du
   dernier démarrage qui a marché. Si ça démarre, lance `foyer update`.
3. **Options avancées › linux-lts** (noyau de secours) : si ça démarre, c'est le
   noyau ou un pilote.
4. **Revenir à l'état d'avant la mise à jour** (snapper prend un instantané
   avant et après chaque installation de paquets) : depuis le système, même en
   console (Ctrl+Alt+F3), `foyer secours` › **9**. On choisit l'instantané
   « pre » de la mise à jour fautive ; Foyer en prend un de l'état actuel
   (pour annuler), revient en arrière, remet dans /boot le noyau qui va avec,
   refait les images de démarrage et le menu. Puis redémarrer.
   Si même la console ne s'ouvre pas : **Arch Linux snapshots** dans le menu
   de démarrage. Avec une image de démarrage « udev », on y travaille
   normalement (couche en mémoire, perdue à l'extinction). Avec une image
   « systemd » (le cas avec Plymouth et le déverrouillage du disque de Foyer),
   l'instantané reste en lecture seule : le bureau peut ne pas s'ouvrir, mais
   la console devrait suffire pour récupérer des fichiers (non testé ici).
5. Un logiciel ne se lance plus après une mise à jour (bibliothèque
   manquante) : `foyer recompiler` (`foyer verifier` le signale).

## La mise à jour s'arrête sur une news d'Arch Linux

Arch annonce une intervention manuelle. Lis la news (`foyer nouvelles`), fais ce
qu'elle demande, puis relance `foyer update`. Pour passer outre en connaissance
de cause : réponds CONTINUER, ou `FOYER_SANS_NEWS=1 foyer update`.

## Une notification « Mémoire pleine : … fermé »

La mémoire vive était saturée : un programme (souvent un onglet) a été fermé
avant que tout ne se fige. Historique : `~/.local/state/foyer/memoire.log`. Si ça
revient souvent : moins d'onglets, ou plus de mémoire.

## Une notification « Disque : sauvegarde tes fichiers »

Le disque montre un signe de faiblesse (smartd). **Sauvegarde tout de suite**
(clé, NAS). Détail : `sudo smartctl -a /dev/nvme0` (ou `/dev/sda`), journal :
`/var/log/foyer-disque.log`.

## Une mise à jour de micrologiciel est proposée

Elle n'est proposée qu'une fois. Portable **branché sur secteur**, puis
redémarrage (il peut redémarrer deux fois). Plus tard : `fwupdmgr update`.

## Le hub est vide ou absent

Une erreur QML : le hub de secours prend normalement le relais. `foyer secours` › **4**
remet le hub par défaut (ta disposition est mise de côté, pas effacée).

## Pas de Wi-Fi depuis la console

`foyer secours` › **7**, ou `nmtui`.

## Où sont les traces

| Quoi | Où |
|---|---|
| Journal de Foyer (modules, durées) | `~/.local/state/foyer/journal.log` |
| Écran de connexion | `/tmp/foyer-greeter.log` (jusqu'au redémarrage) |
| Erreurs de la session | `journalctl --user -b -p warning` |
| Plantages de Hyprland | `~/.cache/hyprland/hyprlandCrashReport*` |
| Programmes fermés faute de mémoire | `~/.local/state/foyer/memoire.log` |
| Alertes disque | `/var/log/foyer-disque.log` |
