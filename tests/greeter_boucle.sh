#!/usr/bin/env bash
# L'écran de connexion ne doit pas boucler : deux sessions arrêtées en moins de
# 20 s → écran texte (tuigreet) ; une session qui a tenu remet le compteur à zéro.
# cage, qs, tuigreet et date sont factices (dossier temporaire en tête du PATH).
set -euo pipefail
ICI="$(cd "$(dirname "$0")" && pwd)"
GREETER="$ICI/../defaults/greeter/foyer-greeter"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/traces"
cat >"$t/bin/cage" <<'S'
#!/bin/sh
echo cage >>"$FAUX/appels"; exit "$(cat "$FAUX/code-cage" 2>/dev/null || echo 0)"
S
cat >"$t/bin/tuigreet" <<'S'
#!/bin/sh
echo "tuigreet $*" >>"$FAUX/appels"; exit 0
S
cat >"$t/bin/qs" <<'S'
#!/bin/sh
exit 0
S
cat >"$t/bin/date" <<'S'
#!/bin/sh
[ "$1" = "+%s" ] && { cat "$FAUX/maintenant"; exit 0; }
exec /bin/date "$@"
S
chmod +x "$t/bin/"*
export FAUX="$t" FOYER_GREETER_TMP="$t/traces" PATH="$t/bin:$PATH"
# Le greeter vérifie que son shell.qml est installé : on lui en donne un faux
# chemin en remplaçant /usr/share/foyer/greeter dans une copie.
sed "s#/usr/share/foyer/greeter#$t#g" "$GREETER" >"$t/greeter"; touch "$t/shell.qml"
lancer() { echo "$1" >"$t/maintenant"; : >"$t/appels"; sh "$t/greeter" || true; cat "$t/appels"; }

echoue=0
attendre() { if grep -q "$2" <<<"$1"; then echo "ok   $3"; else echo "ÉCHEC $3 (obtenu : $1)"; echoue=1; fi; }

r="$(lancer 1000)";  attendre "$r" '^cage' "1er passage : écran graphique"
r="$(lancer 1005)";  attendre "$r" '^cage' "session tombée en 5 s (1re fois) : encore l'écran graphique"
r="$(lancer 1010)";  attendre "$r" '^tuigreet.*foyer secours' "2e session tombée aussitôt : écran texte avec « foyer secours »"
r="$(lancer 2000)";  attendre "$r" '^cage' "après le secours : retour à l'écran graphique"
r="$(lancer 5000)";  attendre "$r" '^cage' "session longue : toujours graphique"
r="$(lancer 5003)";  attendre "$r" '^cage' "une seule session courte après une longue : pas de secours"
echo 1 >"$t/code-cage"
lancer 6000 >/dev/null; r="$(lancer 6001)"
r="$(lancer 6002)";  attendre "$r" '^tuigreet' "écran graphique planté deux fois : écran texte"
exit "$echoue"
