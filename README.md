# Foyer

*English · [Français](README.fr.md)*

An Arch Linux + Hyprland desktop installed with one command, built around a
single entry point (the Super key), privacy-friendly defaults, and an analog,
hi-fi-inspired look.

- **Hub** (Super key): a floating panel with search that opens its results
  (maths, apps, settings, windows, files, text inside documents, web), pinned
  apps, a music player, desktops and windows, calendar, weather, radio, mixer,
  notes, clipboard history. Every module can be moved, resized or put away.
- **Pill** at the bottom center: notifications and history, microphone / camera
  / screen-sharing indicators, volume, brightness, low battery, presentation
  tools.
- **One theme** for the whole desktop (windows, terminal, launcher, lock screen,
  GTK apps). The *Atelier* theme is a light, retro-hardware design: LED keys, a
  cassette player, VU meters.
- **Settings** for Wi-Fi, Bluetooth, sound, screens and projectors, power,
  keyboard and touchpad, notifications, privacy, default apps, calendars,
  printers, snapshots.
- **Safety nets**: Btrfs snapshots before and after every package change, a
  fallback hub, a fallback login screen, a rescue menu, a fallback kernel.

The interface is available in **English and French**.

> **Docs**: this README (install, usage) ·
> [Troubleshooting](docs/DEPANNAGE.md) · [Architecture](docs/ARCHITECTURE.md) ·
> [Tests](tests/README.md) *(those three are in French for now)*

## Install

### Express install (one command, from the Arch USB stick)

Boot the official Arch install USB (Secure Boot off), connect to the Internet
(cable, or Wi-Fi with `iwctl`, see below), then:

```
bash <(curl -fsSL https://raw.githubusercontent.com/E-Paroxysme/Foyer/main/live.sh)
```

It first asks for your **language** and **keyboard layout**, then the disk to
erase, your account, the disk encryption passphrase, the machine name and your
Foyer choices. It shows a summary and touches nothing until you type the disk
name. It installs Arch (encrypted Btrfs, GRUB, your language and keyboard, time
zone guessed from your connection) and copies your Wi-Fi; after the reboot,
Foyer installs itself at first login.

> The installer's own messages are still in French; your choice of English
> applies to the installed system.

### Step by step (archinstall)

1. **USB stick**: download the ISO from <https://archlinux.org/download/> and
   write it to a USB stick (Fedora Media Writer, Ventoy, or
   `sudo dd if=archlinux.iso of=/dev/sdX bs=4M status=progress`).
2. **Boot from it**: the boot-menu key is often **F12**, **F11**, **F8** or
   **Esc** depending on the brand. UEFI preferred; Legacy works too.
3. **Internet**: Ethernet just works. Wi-Fi: check `rfkill list`
   (`rfkill unblock wifi` if needed), then:
   ```
   iwctl
   station wlan0 connect "NetworkName"
   exit
   ```
4. **archinstall**, with these choices:

   | Section | Choice |
   | --- | --- |
   | Language / keyboard | yours |
   | Disk | wipe the disk, default partitioning |
   | File system | **btrfs** with the default subvolumes (needed for snapshots) |
   | Encryption | **yes** |
   | Bootloader | **GRUB** (works in UEFI and Legacy, can boot snapshots) |
   | User | your user, with sudo rights |
   | Profile | **Minimal** (no desktop: Foyer takes care of it) |
   | Audio | PipeWire |
   | Network | **NetworkManager** |
   | Time zone | yours |

5. **Foyer**: log in as your user (Wi-Fi: `nmtui`), then:
   ```
   curl -fsSL https://raw.githubusercontent.com/E-Paroxysme/Foyer/main/install.sh | bash
   ```
   The installer asks four questions: extra **software groups** (office,
   creative, development, games, sciences), the **theme**, the optional
   **animated boot screen** and **login screen**, then shows a summary. Count 15
   to 60 minutes. Reboot at the end: Hyprland starts after you log in.

## Usage

| Shortcut | Action |
| --- | --- |
| Super | Hub (search, apps, settings…) |
| Click on the pill | Notification history |
| Super + Space | Fallback launcher (fuzzel) |
| Super + Enter | Terminal |
| Super + B | Web browser (LibreWolf) |
| Super + E | Files |
| Super + Q | Close the window |
| Super + Ctrl + Q | Force-quit a frozen window |
| Ctrl + Alt + Del | Lock, log out, sleep, restart, shut down, task manager |
| Ctrl + Shift + Esc | Task manager |
| Super + W | All windows as thumbnails |
| Super + F | Floating window |
| Super + T | Whole desktop: tiled or floating windows (also the FLOATING key in the hub) |
| Super + L | Lock |
| Super + V | Clipboard history in the hub (Enter to copy again, Ctrl+E to pin) |
| Super + key below Esc | Drop-down terminal |
| Super + 1, 2, 3… | Go to desktop 1, 2, 3… (number row, whatever the layout) |
| Print / Super + Shift + S | Screenshot of the screen / of an area |
| Super + Shift + T | Copy the text of an area (local recognition) |
| Super + Ctrl + Space | Wallpaper carousel (← → then Enter) |
| Alt + Tab / Super + Tab | Next window / next desktop |
| Super + P | Projector: laptop screen, mirror, extend, projector only |
| Super + Alt + R (+ Shift) | Record the screen (an area) ; same shortcut to stop |
| Super + ; or “:” in the hub | Emoji and special characters |
| Super + Shift + E / right-click in the hub | Edit the hub: drag modules, sizes, position |
| Super + Alt + B / F / Z | Projector: blank / freeze / zoom |

Touchpad: 3 fingers left/right to switch desktops, 4 fingers up for the hub,
down for all windows. Touchscreen: tap to click, swipe to scroll, on-screen
keyboard from the hub's KEYBOARD key. 4K laptop screens are scaled
automatically (Settings › Screens to force 100–200 %).

### Editing the hub

Right-click in the hub › **Edit the hub** (or Super + Shift + E):

- **Drag a module** onto the side of another to put them side by side (3 per
  row at most), above or below to give it its own row.
- **Corner handle**: drag down for small / normal / large (each module has its
  own versions: mini meters, window thumbnails, hourly weather…), right for
  wider.
- **✕** puts a module in the **drawer**; drag it back or use “+”.
- **Position**: centered, left or right panel, top shade, or wide in two
  columns. **Default** puts everything back.
- **Pin** an app (right-click in All apps or on a search result), a folder or
  file (Files: right-click › Scripts › Pin to hub), a website or a command.

Keyboard works too: arrows to choose, Enter to pick up and drop, Shift+←/→ for
width, + / − for height, Del for the drawer, Esc to finish. The layout lives in
`~/.config/foyer/disposition.json`, pinned items in `tuiles.json`.

### Presentations

Plugging in a screen turns on **presentation mode** (no notifications, no
sleep) and Super+P picks the layout. From the “Presenting” indicator: **blank**
the projector, **freeze** its image while you prepare the next thing, **zoom**
around the pointer, **end** presentation mode.

### More

- **Web apps** (Settings › Apps › Web apps): any website becomes an app with its
  own window, icon and separate sign-in. `foyer-webapp ajouter "Name" https://…`
- **App store** (hub button or “install” in the search): a curated selection
  plus search across Flathub, Arch and the AUR. AUR packages come from the
  community and are not vetted by Arch.
- **Games**: `foyer installer jeux` enables multilib and installs Steam, Heroic,
  Lutris, ProtonPlus, gamemode and MangoHud. On NVIDIA laptops the desktop
  stays on the integrated GPU; `prime-run <game>` uses the NVIDIA card.
- **Calendar**: click the date in the hub, add an event in one sentence. Connect
  an iCal link (read-only) or a CalDAV account (Nextcloud, Google, iCloud…) with
  `foyer agenda brancher`.
- **Document search**: the hub search also looks inside PDFs and office
  documents in Documents, Desktop and Downloads (ripgrep-all).

### Wallpapers and ambiences

- **Wallpapers**: Settings › Theme › Wallpaper, or the carousel (Super + Ctrl +
  Space). Images in `Pictures/Wallpapers` come first. GIFs animate (awww); videos
  too with the AUR package `mpvpaper`. Desktop colours can come from the
  wallpaper (subtle, faithful, expressive), with contrast checked.
- **Ambiences**: a whole desktop at once (Settings › Theme › Ambience, or
  `foyer ambiance`): theme, wallpaper, sounds, hub layout, custom QML elements
  (`elements/*.qml`, e.g. a top bar) and Hyprland effects (`hyprland.lua`). See
  `defaults/ambiances/barre-du-haut`. Code from an installed ambience
  (`foyer ambiance installer <git url>`) only runs after
  `foyer ambiance autoriser <id>`.
- **Coloured apps**: the theme also drives the terminal's 16 colours (`terminal`
  section of a theme), btop, Neovim (`:colorscheme foyer`), fzf and bat. Add your
  own templates in `~/.config/foyer/modeles/` (or an ambience's `modeles/`) with a
  `cibles.json` mapping each template to a file under `~/.config`. Firefox (with its
  "System theme"), GTK and KDE apps follow the theme too, with no extra package:
  `bin/foyer-applis` writes a GTK 3 theme, a GTK 4 stylesheet and the `kdeglobals`
  colours. Restart the apps to see it; turn it off in Settings › Appearance. Plain
  Qt apps only follow light/dark.

### Desktop trinkets ("bibelots")

Small objects on the wallpaper, below your windows: batteries (PC, phone through
KDE Connect, mouse…), day calendar, notepad, chapters, clock. Right-click one, or
Settings › Hub and workspaces › "Arrange the desktop": a phone-like grid to drag and
resize them, without overlaps. The grid adapts to the screen. Anyone can add their
own: one command is enough, Foyer draws it. Guide (French):
[docs/BIBELOTS.md](docs/BIBELOTS.md).

### New chapters

Right-click the "Chapters" trinket for the table of series: last read (editable),
latest released, how many are left. Add a series by title if it shows up on the
Scan-Manga home page, otherwise by the link to its page. A series can have several
sources (another site listing its chapters, an RSS feed): each chapter is announced
once, by whichever has it first.

## Updating and going back

```
foyer update             # everything (unchanged modules are skipped)
foyer update --tout      # rerun every module
foyer groupes            # optional software groups (✔ = installed)
foyer installer sciences # add a group later
foyer theme liste        # themes: braise, ocean, foret, aube, ardoise, atelier
foyer theme atelier      # pick a theme
foyer langue en          # interface language: en or fr
foyer connexion graphique|directe|console  # login screen, direct login after the disk passphrase, or console
foyer demarrage anime|texte        # animated boot screen, or text boot
foyer rollback           # previous version of Foyer
foyer mesure             # time the hub, app launches, memory
foyer secours            # rescue menu (from a console: Ctrl+Alt+F3)
```

The login and boot screens are **optional** because they touch the boot
process; both fall back to text if they fail. `foyer rollback` restores Foyer
and its config files without touching your files in `~/.config/foyer`. Arch
packages are restored with Btrfs snapshots (GRUB › “Arch Linux snapshots”).

Your own tweaks go in `~/.config/foyer/perso.lua` and
`~/.config/foyer/theme.json`: those files are never overwritten. Files marked
“Géré par Foyer” (managed by Foyer) are replaced on every update.

## Privacy defaults

- Encrypted disk, firewall blocking all incoming connections.
- Encrypted DNS to Quad9 with three modes (flexible, strict, network) in
  Settings › Privacy.
- A different MAC address per network and per boot.
- Avahi off, Bluetooth off at boot, VS Code telemetry off.
- Clipboard history cleared at every login; passwords copied from a password
  manager are not stored.
- LibreWolf, the Proton suite, Flatseal and Metadata Cleaner installed.

## Machine health

- **Arch news** are shown before updating; an update that needs manual action
  stops by default.
- **Firmware** (fwupd), **disks** (smartd) and **out-of-memory** events
  (earlyoom) are reported with a notification that says what happened.

## Language

English or French: Settings › Account › **Interface language**, or
`foyer langue en|fr`. The hub, pill and settings switch immediately. Translations
live in `defaults/langues/` (French text is the key): adding a language means
adding a file. Installer and command-line messages are mostly French for now.

## Status

Foyer is a personal project shared as is. It has been used on a small number of laptops;
expect rough edges on other hardware. Bug reports and pull
requests are welcome.

## License

MIT (see [LICENSE](LICENSE)). The VT323 font is under the SIL Open Font License
(`defaults/polices/VT323-OFL.txt`).
