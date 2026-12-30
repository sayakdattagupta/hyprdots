#!/usr/bin/env bash
# usage: ./install.sh [--fresh]
# Copies everything to ~/.config/hyprdots and ~/.config/hypr. Run it again after a change, theme.conf is kept.
# --fresh also replaces theme.conf. i3's files are not touched, and nothing here needs sudo.
set -euo pipefail
SRC="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$CONFIG/hyprdots"
UNITS="$CONFIG/systemd/user"
BACKUP="$CONFIG/hyprdots-backup-$(date +%Y%m%d-%H%M%S)"
[[ $EUID -ne 0 ]] || { echo "install: run this as your own user, not with sudo" >&2; exit 1; }
[[ $SRC != "$DEST" ]] || { echo "install: run it from the repository" >&2; exit 1; }

missing=()
for p in hyprland quickshell hyprlock hypridle awww fuzzel jq hyprshutdown wl-clipboard brightnessctl; do
    pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p")
done
all=$(grep -v '^#' "$SRC/packages")
(( ${#missing[@]} == 0 )) || { echo "install: missing packages. Run:  sudo pacman -Syu --needed" $all >&2; exit 1; }
missing=$(pacman -T $all || true)   # without these it runs, but not everything works

# --- backup: only what is replaced and differs. The last five are kept
kept=""
backup() { # backup <path below ~/.config>
    [[ -e $CONFIG/$1 ]] || return 0
    mkdir -p "$BACKUP/$(dirname "$1")"; cp -a "$CONFIG/$1" "$BACKUP/$1"; kept=1
}
if [[ -d $DEST ]]; then for d in theme hypr shell bin wrappers; do backup "hyprdots/$d"; done; fi
backup hypr
for f in "$SRC"/units/*.service "$SRC"/units/*.d/*.conf; do
    rel=${f#"$SRC/units/"}
    [[ -e $UNITS/$rel ]] && ! cmp -s "$f" "$UNITS/$rel" && backup "systemd/user/$rel"
done
[[ $kept ]] && echo "backup: $BACKUP"
shopt -s nullglob
old=("$CONFIG"/hyprdots-backup-*)
for (( i = 0; i < ${#old[@]} - 5; i++ )); do rm -r -- "${old[i]}"; done
shopt -u nullglob

# an included look that is in use, unchanged, follows its new version
using=""
[[ -x $DEST/bin/look ]] && using=$("$DEST/bin/look" json 2>/dev/null | jq -r '.current as $c | .looks[] | select(.name == $c and .fixed).name')
# --- files
conf=""
[[ -f $DEST/theme/theme.conf && ${1:-} != --fresh ]] && conf=$(<"$DEST/theme/theme.conf")
mkdir -p "$DEST/walls" "$CONFIG/hypr" "$UNITS"
own=$(mktemp -d)   # palettes you made yourself
[[ ! -d $DEST/theme/palettes ]] || cp -a "$DEST/theme/palettes/." "$own/"
for d in theme hypr shell bin wrappers; do rm -rf "${DEST:?}/$d"; cp -a "$SRC/$d" "$DEST/$d"; done
cp -an "$own/." "$DEST/theme/palettes/"; rm -r "$own"
cp -an "$SRC/walls/." "$DEST/walls/"
if [[ $conf ]]; then
    printf '%s\n' "$conf" > "$DEST/theme/theme.conf"
    if ! grep -q '^ANIM_OPEN=' "$DEST/theme/theme.conf"; then
        # from before the look panel: move to the new look once. The old one is still there as "Classic"
        ( source "$DEST/bin/lib.sh"; while IFS='=' read -r name value; do conf_set "$name" "$value"; done < "$SRC/theme/looks/Ink" )
        echo "New look: Ink. The old one is called Classic, in the settings under Look"
    fi
    # settings that are new since then
    while IFS= read -r line; do
        [[ $line =~ ^([A-Z0-9_]+)= ]] && ! grep -q "^${BASH_REMATCH[1]}=" "$DEST/theme/theme.conf" && printf '%s\n' "$line" >> "$DEST/theme/theme.conf"
    done < "$SRC/theme/theme.conf"
elif [[ -f $CONFIG/theme/theme.conf ]]; then
    # the first time: start with what i3 looks like now
    ( source "$DEST/bin/lib.sh"
      [[ -d $CONFIG/walls ]] && cp -an "$CONFIG/walls/." "$DEST/walls/"
      for name in WALLPAPER WALLPAPER_MODE SCALE FONT FONT_FALLBACK FONT_SIZE TERM_FONT_SIZE ICONS SMART_GAPS BAR_POSITION BAR_MODULES \
                  CLOCK_FORMAT CLOCK_FORMAT_ALT MOD TERMINAL TOUCHPAD_SPEED MOUSE_SPEED NIGHT_START NIGHT_END; do
          value=$(set +u; source "$CONFIG/theme/theme.conf"; printf %s "${!name}")
          [[ -z $value ]] || conf_set "$name" "$value"
      done )
    echo "theme.conf starts with your i3 settings, in a new look"
fi
# the bell came later. Only added when the list was never changed
sed -i 's/^BAR_MODULES="pulseaudio network bluetooth battery tray power"$/BAR_MODULES="pulseaudio network bluetooth battery notifications tray power"/' "$DEST/theme/theme.conf"
if [[ $using && -f $SRC/theme/looks/$using && ${1:-} != --fresh ]]; then
    ( source "$DEST/bin/lib.sh"; while IFS='=' read -r name value; do conf_set "$name" "$value"; done < "$SRC/theme/looks/$using" )
fi
cp "$SRC/hypr/hyprland.lua" "$CONFIG/hypr/hyprland.lua"
# what the portal for screen sharing asks. Only bin/record needs its own answer
asks=$(printf 'screencopy {\n    custom_picker_binary = %s\n}' "$DEST/bin/share-picker")
if [[ $(cat "$CONFIG/hypr/xdph.conf" 2>/dev/null) != "$asks" ]]; then
    printf '%s\n' "$asks" > "$CONFIG/hypr/xdph.conf"
    systemctl --user try-restart xdg-desktop-portal-hyprland.service 2>/dev/null || true   # it only reads this when it starts
fi
ln -sfn "$DEST/generated/hyprtoolkit.conf" "$CONFIG/hypr/hyprtoolkit.conf"   # colours of Hyprland's own dialogs
# the GTK theme and the folder icons. Only this session chooses them, i3 keeps its own
data="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$data/themes" "$data/icons" "$data/applications"
ln -sfn "$DEST/generated/gtk" "$data/themes/hyprdots"
ln -sfn "$DEST/generated/icons" "$data/icons/hyprdots"
cp "$SRC/theme/apps/"*.desktop "$data/applications/"
"$DEST/bin/defaults" write   # hyprland-mimeapps.list: which program opens what, only used under Hyprland
mkdir -p "$UNITS/dunst.service.d" "$UNITS/hyprland-session.target.d"
(cd "$SRC/units" && cp *.service "$UNITS/" && cp dunst.service.d/hyprdots.conf "$UNITS/dunst.service.d/" \
    && cp hyprland-session.target.d/hyprdots.conf "$UNITS/hyprland-session.target.d/")
# these two belong to i3, which starts them without systemd
for a in picom nm-applet; do ln -sfn /dev/null "$UNITS/app-$(systemd-escape "$a")@autostart.service"; done

"$DEST/theme/apply.sh" --no-reload
systemctl --user daemon-reload
systemctl --user -q enable hyprdots-{session,shell,wallpaper,idle,lid,night,clipboard,guard,equaliser,microphone}.service

# checking runs the config, so keep it away from the session you are in
empty=$(mktemp -d); trap 'rm -rf "$empty"' EXIT
result=$(env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR="$empty" Hyprland --verify-config 2>&1) || true
if [[ $result == *"config ok"* ]]; then echo "Hyprland accepts the config"
else echo "install: Hyprland does not like the config:" >&2; sed -n '/Config parsing result/,$p' <<< "$result" >&2; exit 1; fi

if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl -q reload   # the files are written already, so apply.sh would find nothing new
    "$DEST/bin/session" theme || true
    systemctl --user restart hyprdots-{shell,idle,lid}.service
    systemctl --user start hyprland-session.target   # services that are new since the last time
    # "active" only means that the shell runs, not that it shows something
    for (( i = 0; i < 40; i++ )); do grep -q 'namespace: hyprdots-bar' <<< "$(hyprctl layers)" && break; sleep 0.2; done
    if (( i < 40 )); then echo "Installed and running."
    else echo "install: installed, but the bar does not show. The one from before is in ${BACKUP}, the reason in: journalctl --user -u hyprdots-shell -b" >&2; exit 1; fi
else
    echo "Installed. Log out, choose \"Hyprland\" at the bottom of the login screen and log in."
fi
[[ -z ${HYPRDOTS_SETUP:-} ]] || exit 0   # setup looks after the rest itself
[[ -z $missing ]] || echo "Not everything will work yet. Run:  sudo pacman -Syu --needed" $missing
off=()
for unit in NetworkManager bluetooth; do systemctl -q is-enabled "$unit.service" 2>/dev/null || off+=("$unit"); done
systemctl -q is-enabled display-manager.service 2>/dev/null || off+=(sddm)   # the link of whichever login screen is on
(( ${#off[@]} == 0 )) || echo "Not switched on yet. Run:  sudo systemctl enable ${off[*]}"
