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

1. Redémarre et appuie sur **Échap** pendant le démarrage : le menu GRUB apparaît.
2. **Options avancées › linux-lts** (noyau de secours) : si ça démarre, c'est le
   noyau ou un pilote ; lance `foyer update` pour la suite.
3. Sinon : **Arch Linux snapshots** › l'état d'avant la mise à jour (lecture seule :
   sers-t'en pour récupérer ou diagnostiquer).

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
