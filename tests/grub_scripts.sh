#!/usr/bin/env bash
# Les morceaux de menu GRUB écrits par Foyer (defaults/systeme/grub-*) produisent
# un script que GRUB accepte (grub-script-check), avec une entrée de secours
# complète : linux + initrd, identifiant « foyer-secours » visé par le menu.
set -euo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"
command -v grub-script-check >/dev/null || { echo "(grub-script-check absent : sauté)"; exit 0; }
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
mkdir -p "$t/lib" "$t/boot/foyer-secours"
touch "$t/boot/foyer-secours/vmlinuz" "$t/boot/foyer-secours/initramfs.img"
cat >"$t/lib/grub-mkconfig_lib" <<'LIB'
prepare_grub_to_access_device() { echo "insmod fat"; echo "search --no-floppy --fs-uuid --set=root ABCD-1234"; }
make_system_path_relative_to_its_root() { case "$1" in /) echo /@ ;; *) echo /foyer-secours ;; esac; }
LIB
sed "s|d=/boot/foyer-secours|d=$t/boot/foyer-secours|" "$R/defaults/systeme/grub-41_foyer_secours" >"$t/41"
sh "$R/defaults/systeme/grub-01_foyer_menu" >"$t/cfg"
pkgdatadir="$t/lib" GRUB_DEVICE_UUID=1111 GRUB_DEVICE_BOOT=/dev/sda1 GRUB_FS=btrfs \
  GRUB_CMDLINE_LINUX="rd.luks.name=x=cryptroot" GRUB_CMDLINE_LINUX_DEFAULT="quiet splash" sh "$t/41" >>"$t/cfg"
grub-script-check "$t/cfg"
grep -q "set default=\"foyer-secours\"" "$t/cfg"
grep -q -- "--id foyer-secours" "$t/cfg"
grep -qE "^\s*linux\s+/foyer-secours/vmlinuz root=UUID=1111 rw rootflags=subvol=@ " "$t/cfg"
grep -qE "^\s*initrd\s+/foyer-secours/initramfs.img" "$t/cfg"
grep -q "save_env foyer_ok" "$t/cfg"
echo "ok   menu GRUB de Foyer valide (attente nulle, secours après panne)"
