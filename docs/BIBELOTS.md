# Créer un bibelot

Un bibelot est un dossier de `~/.config/foyer/bibelots/`. Il y a deux façons d'en
faire un : **une commande**, que Foyer dessine, ou **un fichier QML**, si tu veux
tout dessiner toi-même.

Le plus simple : Réglages › Hub et bureaux › **Créer un bibelot**. Ou au terminal :

```bash
~/.local/share/foyer/bin/foyer-bibelots nouveau "Vacances" valeur
```

Le modèle marche tout de suite. Il apparaît dans la barre du bas de « Ranger le
bureau », prêt à être posé. Après une modification : **Relire mes fichiers** dans
les Réglages, ou `foyer-bibelots recharger`.

## Avec une commande : `bibelot.json`

```json
{
  "nom": "Vacances",
  "affichage": "valeur",
  "commande": "echo $(( ($(date -d 2027-07-03 +%s) - $(date +%s)) / 86400 + 1 )); echo jours",
  "toutes": 3600,
  "taille": [4, 3]
}
```

| Clé | Rôle |
|---|---|
| `nom` | le titre |
| `description` | montrée dans les Réglages |
| `affichage` | `valeur` (un grand chiffre), `afficheur` (écran ambre en Atelier), `liste` (une ligne par élément), `jauge` (première ligne : un nombre de 0 à 100) |
| `commande` | lancée par `sh` ; première ligne en grand, la suite en petit |
| `texte` | un texte fixe, à la place d'une commande |
| `toutes` | la relancer toutes les N secondes (5 au moins, 60 par défaut) |
| `clic` | une adresse web ou une commande, au clic |
| `taille`, `mini`, `maxi` | largeur et hauteur, en cases |

Une commande qui échoue, ou qui dépasse 20 secondes, affiche son erreur dans le
bibelot. Pense à la batterie : pas toutes les 5 secondes sans raison.

## Tout dessiner : `Bibelot.qml`

`foyer-bibelots nouveau "Compteur" qml` crée un exemple qui marche. Il commence par :

```qml
import QtQuick
import "../.."          // les types de Foyer

SocleBibelot {
    titre: "Compteur"
    // … ton dessin, dans la zone utile
}
```

- **`SocleBibelot`** dessine la coque selon le thème : `titre`, `detail` (à droite),
  `allume` (voyant), `alerte` (détail en rouge).
- **`Theme`** donne les couleurs et les polices : `Theme.encreModule` (texte),
  `Theme.paleModule` (texte secondaire), `Theme.accent`, `Theme.alerte`,
  `Theme.police`, `Theme.retro` (vrai en Atelier). N'écris pas de couleur en dur :
  ton bibelot suivra tous les thèmes.
- **Pièces prêtes** : `Afficheur`, `Pile`, `Volet` (plaquette qui bascule), `Bargraphe`, `Vumetre`, `Touche`, `Icone`,
  `Commande` (lance un programme et lit sa réponse).
- Une case fait toujours **50 px pour toi** : Foyer met à l'échelle de l'écran. Sers-toi
  de `width` et `height` pour t'adapter à la taille choisie.
- Pour écrire dedans au clavier : `"clavier": true` dans `bibelot.json`.

Une erreur reste dans le cadre du bibelot. Le détail : `qs -c foyer log`.

## Partager

**Exporter :** Réglages › Hub et bureaux, bouton **Exporter** à côté du bibelot. Foyer
met un fichier `compteur.bibelot.zip` dans Téléchargements : envoie-le comme tu veux.
Relis d'abord ta commande : un mot de passe ou un lien privé partirait avec.

**Importer :** mets le `.zip` reçu dans Téléchargements, il apparaît tout seul dans les
mêmes réglages avec un bouton **Importer**. Le champ accepte aussi le chemin d'un `.zip`
ou d'un dossier, et un lien git.

```bash
~/.local/share/foyer/bin/foyer-bibelots exporter compteur
~/.local/share/foyer/bin/foyer-bibelots installer ~/Téléchargements/compteur.bibelot.zip
```

**Un bibelot importé n'exécute rien tant qu'on ne l'a pas autorisé.** Une commande ou
un fichier QML a les mêmes droits que toi : il peut lire tes fichiers et aller sur
Internet. Lis-les avant. Une nouvelle version importée est à autoriser de nouveau.
