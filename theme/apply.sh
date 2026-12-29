#!/usr/bin/env bash
# usage: apply.sh [--no-reload | --list]
# writes ../generated from theme.conf, the palette and the templates, then applies it live
set -euo pipefail

THEME_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
ROOT="$(dirname "$THEME_DIR")"
OUT="$ROOT/generated"
RELOAD=1
case "${1:-}" in
    --no-reload) RELOAD=0 ;;
    --list) for p in "$THEME_DIR"/palettes/*.palette; do basename "$p" .palette; done; exit 0 ;;
    -h|--help) sed -n '2,3s/^# //p' "$0"; exit 0 ;;
esac

die()  { echo "theme: $*" >&2; [[ -z ${WAYLAND_DISPLAY:-} ]] || timeout 2 notify-send -a hyprdots -u critical "Theme error" "$*" 2>/dev/null || true; exit 1; }
warn() { echo "theme: warning: $*" >&2; }
on()   { [[ ${1,,} =~ ^(on|yes|true|1)$ ]]; }
bool() { on "$1" && echo true || echo false; }
num()  { [[ ${!1} =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || die "$1 must be a number, not '${!1}'"; }

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/hyprdots-apply.lock"; flock 9   # one at a time

source "$THEME_DIR/theme.conf"
palette_file="$THEME_DIR/palettes/$PALETTE.palette"
[[ -f $palette_file ]] || die "palette '$PALETTE' not found"
source "$palette_file"
for v in SCALE FONT_SIZE TERM_FONT_SIZE GAPS_INNER GAPS_OUTER BORDER RADIUS TERM_OPACITY BAR_OPACITY INACTIVE_DIM \
         ANIM_SPEED BAR_HEIGHT BAR_BORDER TOUCHPAD_SPEED MOUSE_SPEED; do num "$v"; done

# --- fonts and icons
families=$(fc-list : family | tr ',' '\n')
has_font() { grep -qxF -- "$1" <<< "$families"; }
if ! has_font "$FONT"; then
    warn "font '$FONT' is not installed, using '$FONT_FALLBACK'"
    [[ $TERM_FONT == "$FONT" ]] && TERM_FONT=$FONT_FALLBACK
    FONT=$FONT_FALLBACK
fi
has_font "$TERM_FONT" || TERM_FONT=$FONT
nerd=0; [[ $FONT == *"Nerd Font"* ]] && has_font "$FONT" && nerd=1
has_font "Symbols Nerd Font" || has_font "Symbols Nerd Font Mono" && nerd=1
if [[ $ICONS == auto ]]; then (( nerd )) && ICONS=nerd || ICONS=text
elif [[ $ICONS == nerd ]] && (( ! nerd )); then warn "no Nerd Font is installed, icons will show as boxes"; fi
source "$THEME_DIR/icons/$ICONS.sh"

# --- values for the templates
root=$ROOT scale=$SCALE font=$FONT term_font=$TERM_FONT font_size=$FONT_SIZE term_font_size=$TERM_FONT_SIZE
font_px=$(awk -v s="$FONT_SIZE" 'BEGIN { printf "%d", s * 96 / 72 + 0.5 }')
gaps_inner=$GAPS_INNER gaps_outer=$GAPS_OUTER border=$BORDER radius=$RADIUS
gap=$(awk -v a="$GAPS_INNER" -v b="$GAPS_OUTER" 'BEGIN { print a + b }')
smart_gaps=$(bool "$SMART_GAPS") blur=$(bool "$BLUR") shadows=$SHADOWS inactive_dim=$INACTIVE_DIM
animations=$ANIMATIONS anim_speed=$ANIM_SPEED term_opacity=$TERM_OPACITY
bar_position=$BAR_POSITION bar_height=$BAR_HEIGHT bar_border=$BAR_BORDER bar_opacity=$BAR_OPACITY
bar_modules=$BAR_MODULES ws_style=$WS_STYLE clock_format=$CLOCK_FORMAT clock_format_alt=$CLOCK_FORMAT_ALT
terminal=$TERMINAL touchpad_speed=$TOUCHPAD_SPEED mouse_speed=$MOUSE_SPEED
case $MOD in Mod1) hypr_mod=ALT ;; Mod4) hypr_mod=SUPER ;; *) hypr_mod=${MOD^^} ;; esac
case $VRR in off) vrr=0 ;; on) vrr=1 ;; *) vrr=2 ;; esac
(( dark )) && nvim_background=dark color_scheme=prefer-dark gtk_theme=Adwaita-dark \
           || nvim_background=light color_scheme=default gtk_theme=Adwaita
(( ${RADIUS%.*} > 0 )) && dots_rounding=-1 || dots_rounding=0
# X11 programs are drawn at the full resolution, so they need the scale themselves
dpi=$(awk -v s="$SCALE" 'BEGIN { printf "%d", 96 * s + 0.5 }')
x_cursor_size=$(awk -v s="$SCALE" 'BEGIN { printf "%d", 24 * s + 0.5 }')

ansi() { printf '38;2;%d;%d;%d' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"; }
ff_accent=$(ansi "$accent") ff_accent2=$(ansi "$accent2") ff_fg=$(ansi "$fg") ff_muted=$(ansi "$muted")
ff_ok=$(ansi "$ok") ff_warn=$(ansi "$warn") ff_urgent=$(ansi "$urgent") palette_name=$name

icons_json="" icon_vars=()
while IFS= read -r v; do
    icon_vars+=("$v")
    [[ $v == ic_ff_* ]] || icons_json+="\"${v#ic_}\": \"${!v}\", "
done < <(grep -o '^ic_[a-z0-9_]*' "$THEME_DIR/icons/$ICONS.sh")
icons_json=${icons_json%, }

colors=(bg bg_alt surface overlay fg fg_dim muted accent accent2 on_accent urgent warn ok)
for v in "${colors[@]}"; do printf -v "${v}_hex" %s "${!v#\#}"; done
vars=(root scale font term_font font_size term_font_size font_px gaps_inner gaps_outer gap border radius smart_gaps blur shadows
      inactive_dim animations anim_speed term_opacity bar_position bar_height bar_border bar_opacity bar_modules ws_style
      clock_format clock_format_alt terminal touchpad_speed mouse_speed hypr_mod vrr nvim_background color_scheme gtk_theme
      dots_rounding dpi x_cursor_size palette_name icons_json PALETTE WALLPAPER ICONS
      ff_accent ff_accent2 ff_fg ff_muted ff_ok ff_warn ff_urgent
      "${colors[@]}" "${colors[@]/%/_hex}" color{0..15} "${icon_vars[@]}")
for v in "${vars[@]}"; do export "TPL_$v=${!v}"; done

render() { # render <template> <file below generated/>. An unchanged file is left alone, so nothing reloads for no reason
    local out="$OUT/$2"
    mkdir -p "${out%/*}"
    perl -pe 's/\{\{(\w+)\}\}/exists $ENV{"TPL_$1"} ? $ENV{"TPL_$1"} : die "undefined placeholder {{$1}} in $ARGV\n"/ge' \
        "$THEME_DIR/templates/$1" > "$out.tmp" || die "could not write $2"
    if cmp -s "$out.tmp" "$out"; then rm "$out.tmp"; else mv "$out.tmp" "$out"; fi
}
render theme.lua        theme.lua
render shell.json       shell.json
render alacritty.toml   alacritty.toml
render fuzzel.ini       fuzzel.ini
render hyprlock.conf    hyprlock.conf
render fastfetch.jsonc  fastfetch.jsonc
render nvim-colors.lua  nvim/colors/palette.lua
render Xresources       Xresources
render session.env      session.env

echo "theme: wrote '$name' (scale $SCALE, font '$FONT', icons $ICONS) to $OUT"

# --- live, only when this copy belongs to the running session
(( RELOAD )) && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} && $ROOT == "${XDG_CONFIG_HOME:-$HOME/.config}/hyprdots" ]] || exit 0
hyprctl -q reload || warn "Hyprland did not reload"
"$ROOT/bin/session" theme || warn "could not set the GTK and X11 settings"
"$ROOT/bin/wallpaper" restore || warn "could not set the wallpaper"
while IFS= read -r sock; do
    timeout 2 nvim --server "$sock" --remote-expr \
        "execute(get(g:, 'colors_name', '') ==# 'palette' ? 'colorscheme palette' : '')" >/dev/null 2>&1 9>&- &
done < <(find "${XDG_RUNTIME_DIR:-/tmp}" -maxdepth 3 -type s -name 'nvim.*' 2>/dev/null)
wait
