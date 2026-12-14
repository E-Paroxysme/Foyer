#!/usr/bin/env python3
"""Aucune couleur écrite en dur dans l'interface (QML) hors de Theme.qml : chaque
couleur passe par un jeton du thème (Theme.accent, Theme.accentTexte, Theme.alerte…),
sinon changer de thème laisse des morceaux aux couleurs de l'Atelier ou de Braise.

Exceptions voulues : un fichier entier (EXCEPTIONS, avec sa raison), ou une
ligne marquée « // couleur fixe : <raison> »."""
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
QML = R / "defaults/quickshell/foyer"
EXCEPTIONS = {
    "Theme.qml": "c'est lui qui définit les couleurs (valeurs par défaut)",
    "Allumage.qml": "écran de démarrage partagé avec l'écran de connexion, sans thème (comme Plymouth)",
    "HubSecours.qml": "hub de secours : doit s'afficher même si le thème est cassé",
    "Cassette.qml": "dessin d'une cassette (objet réel : bandes, étiquette)",
    "Meteo.qml": "pictogrammes météo en pixels (soleil jaune, pluie bleue)",
    "RubriqueTheme.qml": "calcul des nuances proposées (mélange avec blanc, noir)",
}
motif = re.compile(r'"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?"')
fautes = []
for f in sorted(QML.glob("*.qml")):
    if f.name in EXCEPTIONS:
        continue
    for n, ligne in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
        if motif.search(ligne) and not ligne.lstrip().startswith("//") and "// couleur fixe" not in ligne:
            fautes.append(f"{f.name}:{n}: {ligne.strip()[:90]}")
if fautes:
    print("Couleurs en dur (utiliser un jeton de Theme.qml, ou en créer un) :")
    print("\n".join("  " + x for x in fautes))
    sys.exit(1)
print(f"Couleurs : aucune en dur ({len(EXCEPTIONS)} fichiers en exception justifiée).")
