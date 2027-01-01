#!/bin/sh
# Géré par Foyer : produit par « foyer theme », lancé à l'ouverture de session.
# Applique le thème aux applications GTK (Fichiers, visionneuses…).
gsettings set org.gnome.desktop.interface color-scheme @@gtk.schema@@
gsettings set org.gnome.desktop.interface accent-color '@@gtk.accent@@' 2>/dev/null
gsettings set org.gnome.desktop.interface font-name '@@police.interface@@ @@police.taille@@'
gsettings set org.gnome.desktop.interface monospace-font-name '@@police.mono@@ @@police.taille@@'
# Thème GTK 3 et Firefox (aller-retour pour que les fenêtres ouvertes le relisent).
if [ -n '@@gtk.theme@@' ]; then
  gsettings set org.gnome.desktop.interface gtk-theme Adwaita
  gsettings set org.gnome.desktop.interface gtk-theme '@@gtk.theme@@'
elif [ "$(gsettings get org.gnome.desktop.interface gtk-theme)" = "'Foyer'" ]; then
  gsettings reset org.gnome.desktop.interface gtk-theme
fi
# Icônes (aller-retour pour que les fenêtres ouvertes relisent les dossiers).
gsettings set org.gnome.desktop.interface icon-theme Adwaita
gsettings set org.gnome.desktop.interface icon-theme '@@icones.theme@@'
gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Ice
gsettings set org.gnome.desktop.interface cursor-size 24
# Boutons réduire, agrandir et fermer sur les fenêtres GNOME
gsettings set org.gnome.desktop.wm.preferences button-layout ':minimize,maximize,close'
