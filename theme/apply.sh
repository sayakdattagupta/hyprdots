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
between() { local v; for v in "${@:3}"; do awk -v x="${!v}" -v a="$1" -v b="$2" 'BEGIN { exit !(x >= a && x <= b) }' || die "$v must be between $1 and $2, not ${!v}"; done; }   # wide limits: only what would make it unusable
quoted() { local v=${1//\\/\\\\}; printf %s "${v//\"/\\\"}"; }   # for a text in json

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/hyprdots-apply.lock"; flock 9   # one at a time

WALLPAPER_CHANGE=off WALLPAPER_ORDER=random KB_SWAP=off SHOT_COPY=on      # newer than some theme.conf
source "$THEME_DIR/theme.conf"
palette_file="$THEME_DIR/palettes/$PALETTE.palette"
[[ $PALETTE != wallpaper ]] || "$ROOT/bin/wallpaper-colours" || warn "the colours of the wallpaper could not be read"
[[ -f $palette_file ]] || die "palette '$PALETTE' not found"
source "$palette_file"
TERM_FONT=${TERM_FONT:-} BAR_FONT=${BAR_FONT:-} APP_FONT=${APP_FONT:-} LOCK_FONT=${LOCK_FONT:-} SUB_FONT=${SUB_FONT:-}
BAR_FONT_SIZE=${BAR_FONT_SIZE:-0} APP_FONT_SIZE=${APP_FONT_SIZE:-0} LOCK_CLOCK_SIZE=${LOCK_CLOCK_SIZE:-76} SUB_FONT_SIZE=${SUB_FONT_SIZE:-38}
for v in FONT TERM_FONT BAR_FONT APP_FONT LOCK_FONT SUB_FONT; do [[ ${!v} != *[\"\'\\{}]* ]] || die "$v cannot contain quotes or brackets"; done
for v in SCALE FONT_SIZE TERM_FONT_SIZE BAR_FONT_SIZE APP_FONT_SIZE LOCK_CLOCK_SIZE SUB_FONT_SIZE GAPS_INNER GAPS_OUTER BORDER RADIUS ROUNDNESS SHADOW_SIZE OPACITY_ACTIVE OPACITY_INACTIVE \
         TERM_OPACITY BAR_OPACITY POPUP_OPACITY INACTIVE_DIM BLUR_SIZE BLUR_PASSES ANIM_SPEED BAR_HEIGHT BAR_BORDER TOUCHPAD_SPEED MOUSE_SPEED TOUCHPAD_SCROLL MOUSE_SCROLL KB_DELAY KB_RATE GESTURE_REACH; do num "$v"; done
between 0.5 4 SCALE; between 5 60 FONT_SIZE TERM_FONT_SIZE; between 0 60 BAR_FONT_SIZE APP_FONT_SIZE; between 10 400 LOCK_CLOCK_SIZE; between 8 200 SUB_FONT_SIZE
between 0 400 GAPS_INNER GAPS_OUTER; between 0 40 BORDER BAR_BORDER; between 0 100 RADIUS SHADOW_SIZE; between 1 10 ROUNDNESS; between 0.1 1 OPACITY_ACTIVE OPACITY_INACTIVE TERM_OPACITY POPUP_OPACITY
between 0 1 BAR_OPACITY INACTIVE_DIM; between 1 60 BLUR_SIZE; between 1 10 BLUR_PASSES; between 0.05 20 ANIM_SPEED; between 14 200 BAR_HEIGHT; between -1 1 TOUCHPAD_SPEED MOUSE_SPEED; between 0.05 20 TOUCHPAD_SCROLL MOUSE_SCROLL
between 50 5000 KB_DELAY; between 1 200 KB_RATE; between 0.1 10 GESTURE_REACH
color() { [[ ${!1} =~ ^(accent|accent2|blend|overlay|muted|none|#[0-9a-fA-F]{6})$ ]] || die "$1 must be accent, accent2, blend, overlay, muted, none or #rrggbb"; }
color BORDER_COLOR; color BORDER_IDLE
one_of() { local v=$1 x; shift; for x in "$@"; do [[ ${!v} == "$x" ]] && return; done; die "$v must be one of: $*"; }
one_of SHADOWS off soft hard; one_of BAR_STYLE islands floating full; one_of POPUP_BORDER thin match; one_of VRR off fullscreen on; one_of BAR_POSITION top bottom
for v in GESTURE_{3,4}_{SIDE,UP,DOWN} GESTURE_TOGETHER GESTURE_SPREAD; do [[ ${!v} =~ ^[A-Za-z0-9\ ,/-]+$ ]] || die "$v is not the name of a shortcut"; done
one_of WALLPAPER_MODE fill max scale center; one_of WALLPAPER_CHANGE off unlock 30m 1h 3h 1d; one_of WALLPAPER_ORDER random name; one_of SHOT_COPY on off; one_of ICONS auto nerd text; one_of WS_STYLE numbers dots
for v in WALLPAPER CLOCK_FORMAT CLOCK_FORMAT_ALT OPACITY_SOLID; do [[ ${!v} != *[[:cntrl:]]* ]] || die "$v has to be one line"; done
[[ $TERMINAL =~ ^[A-Za-z0-9._/+-]+$ ]] || die "TERMINAL has to be the name of a program"
[[ $BAR_MODULES =~ ^[a-z\ ]*$ ]] || die "BAR_MODULES has to be a list of names"
[[ $MOD =~ ^[A-Za-z0-9]+$ ]] || die "MOD is not the name of a key"
for v in bg bg_alt surface overlay fg fg_dim muted accent accent2 on_accent urgent warn ok color{0..15}; do [[ ${!v:-} =~ ^#[0-9a-fA-F]{6}$ ]] || die "the palette $PALETTE has no valid colour for $v"; done
[[ ${dark:-} =~ ^[01]$ && ${name:-} && $name != *[[:cntrl:]\"\\]* ]] || die "the palette $PALETTE needs a name, and dark as 0 or 1"
one_of TOUCHPAD_CLICK fingers corners; one_of KB_CAPS normal escape control off
[[ $KB_LAYOUT =~ ^[a-z_]+(,[a-z_]+)*$ && $KB_VARIANT =~ ^[A-Za-z0-9_,-]*$ ]] || die "KB_LAYOUT or KB_VARIANT is not a list of keyboard languages"
one_of BLUR_VARIANT kawase frost prism acrylic haze aurora drops heat_shimmer fluid_jar ripple water
curves='(smooth|snappy|linear|spring|bouncy)'
[[ $ANIM_OPEN =~ ^(off|fade|popin|slide|gnomed)\ $curves$ && $ANIM_CLOSE =~ ^(off|fade|popin|slide|gnomed)\ $curves$ && $ANIM_MOVE =~ ^(on|off)\ $curves$ \
   && $ANIM_WORKSPACE =~ ^(off|fade|slide|slidevert|slidefade)\ $curves$ && $ANIM_LAYERS =~ ^(off|fade|popin|slide)\ $curves$ && $ANIM_FADE =~ ^(on|off)\ $curves$ && $ANIM_OVERVIEW =~ ^(off|fade|zoom)\ $curves$ ]] \
    || die "one of the ANIM_ settings is not a style and a curve"
[[ $OPACITY_SOLID != *[\"\\]* ]] || die "OPACITY_SOLID cannot contain quotes"

# the power preset can switch the expensive effects off, see bin/presets
effects=true
preset=$(cat "${XDG_STATE_HOME:-$HOME/.local/state}/laptop-preset" 2>/dev/null || true)
plain=$ROOT/effects-off; [[ -f $plain ]] || plain=$THEME_DIR/effects-off
[[ $preset ]] && grep -qxF -- "$preset" "$plain" 2>/dev/null && effects=false
if [[ $effects == false ]]; then BLUR=off OVERVIEW_BLUR=off SHADOWS=off TERM_OPACITY=1 BAR_OPACITY=1 POPUP_OPACITY=1; fi

# --- fonts and icons
families=$(fc-list : family | tr ',' '\n')
has_font() { grep -qxF -- "$1" <<< "$families"; }
if ! has_font "$FONT"; then
    for v in "$FONT_FALLBACK" "JetBrainsMono Nerd Font" "Noto Sans Mono" "Liberation Mono" monospace; do ! has_font "$v" || break; done; FONT_FALLBACK=$v
    warn "font '$FONT' is not installed, using '$FONT_FALLBACK'"
    [[ $TERM_FONT == "$FONT" ]] && TERM_FONT=""
    FONT=$FONT_FALLBACK
fi
for v in TERM_FONT BAR_FONT APP_FONT LOCK_FONT SUB_FONT; do
    [[ -z ${!v} ]] || has_font "${!v}" || { warn "font '${!v}' is not installed, using '$FONT'"; printf -v "$v" ""; }
    [[ ${!v} ]] || printf -v "$v" %s "$FONT"
done
nerd=0; grep -q "Nerd Font" <<< "$families" && nerd=1   # any of them will do, signs that a font lacks come from another one
if [[ $ICONS == auto ]]; then (( nerd )) && ICONS=nerd || ICONS=text
elif [[ $ICONS == nerd ]] && (( ! nerd )); then warn "no Nerd Font is installed, icons will show as boxes"; fi
source "$THEME_DIR/icons/$ICONS.sh"

# --- values for the templates
root=$ROOT scale=$SCALE font=$FONT term_font=$TERM_FONT font_size=$FONT_SIZE term_font_size=$TERM_FONT_SIZE
px() { awk -v s="$1" 'BEGIN { printf "%d", s * 96 / 72 + 0.5 }'; }
font_px=$(px "$FONT_SIZE") bar_font=$BAR_FONT app_font=$APP_FONT lock_font=$LOCK_FONT lock_clock_size=$LOCK_CLOCK_SIZE sub_font=$SUB_FONT sub_font_size=$SUB_FONT_SIZE
[[ $BAR_FONT_SIZE == 0 ]] && bar_font_px=$(( font_px - 1 )) || bar_font_px=$(px "$BAR_FONT_SIZE")   # the bar is a little smaller by itself
[[ $APP_FONT_SIZE == 0 ]] && app_font_size=$FONT_SIZE || app_font_size=$APP_FONT_SIZE
gaps_inner=$GAPS_INNER gaps_outer=$GAPS_OUTER border=$BORDER radius=$RADIUS
roundness=$ROUNDNESS shadow_size=$SHADOW_SIZE shadows=$SHADOWS border_color=$BORDER_COLOR border_idle=$BORDER_IDLE popup_border=$POPUP_BORDER
opacity_active=$OPACITY_ACTIVE opacity_inactive=$OPACITY_INACTIVE popup_opacity=$POPUP_OPACITY opacity_solid=$OPACITY_SOLID inactive_dim=$INACTIVE_DIM
smart_gaps=$(bool "$SMART_GAPS") tearing=$(bool "$TEARING") is_dark=$( (( dark )) && echo true || echo false)
blur=$(on "$BLUR" && echo on || echo off) blur_size=$BLUR_SIZE blur_passes=$BLUR_PASSES blur_variant=$BLUR_VARIANT
wobble=$(on "$WOBBLE" && echo on || echo off) motion_blur=$(on "$MOTION_BLUR" && echo on || echo off)
overview_blur=$(bool "$OVERVIEW_BLUR") anim_overview=$ANIM_OVERVIEW wallpaper_mode=$WALLPAPER_MODE
animations=$([[ $ANIMATIONS == off ]] && echo off || echo on) anim_speed=$ANIM_SPEED term_opacity=$TERM_OPACITY bar_style=$BAR_STYLE
anim_open=$ANIM_OPEN anim_close=$ANIM_CLOSE anim_move=$ANIM_MOVE anim_workspace=$ANIM_WORKSPACE anim_layers=$ANIM_LAYERS anim_fade=$ANIM_FADE
nvim_border=rounded; (( ${RADIUS%.*} > 0 )) || nvim_border=single
nvim_bg=$bg; [[ $TERM_OPACITY =~ ^1(\.0*)?$ ]] || nvim_bg=NONE
popup_alpha=$(awk -v o="$POPUP_OPACITY" 'BEGIN { printf "%02x", o * 255 + 0.5 }')
if [[ $POPUP_BORDER == thin ]]; then popup_px=1 popup_border_hex=${overlay#\#}; else popup_px=$BORDER popup_border_hex=${accent#\#}; fi
small_radius=$(( ${RADIUS%.*} > 9 ? 9 : ${RADIUS%.*} ))
lock_border=$(( ${BORDER%.*} > 0 ? ${BORDER%.*} : 1 ))
wall=$WALLPAPER; [[ $wall == /* ]] || wall=$ROOT/$wall
if [[ $blur == on && -f $wall ]]; then printf -v lock_picture '    path = %s\n    blur_passes = 3\n    blur_size = 7\n    brightness = 0.55' "${wall//#/##}"; else lock_picture=""; fi
bar_position=$BAR_POSITION bar_height=$BAR_HEIGHT bar_border=$BAR_BORDER bar_opacity=$BAR_OPACITY
bar_modules=$BAR_MODULES ws_style=$WS_STYLE clock_format=$(quoted "$CLOCK_FORMAT") clock_format_alt=$(quoted "$CLOCK_FORMAT_ALT") wallpaper=$(quoted "$WALLPAPER") wallpaper_change=$WALLPAPER_CHANGE wallpaper_order=$WALLPAPER_ORDER shot_copy=$(bool "$SHOT_COPY")
terminal=$TERMINAL touchpad_speed=$TOUCHPAD_SPEED mouse_speed=$MOUSE_SPEED
touchpad_natural=$(bool "$TOUCHPAD_NATURAL") touchpad_tap=$(bool "$TOUCHPAD_TAP") touchpad_typing=$(bool "$TOUCHPAD_TYPING") touchpad_click=$TOUCHPAD_CLICK touchpad_scroll=$TOUCHPAD_SCROLL
gestures=$(bool "$GESTURES") gesture_3_side=$GESTURE_3_SIDE gesture_3_up=$GESTURE_3_UP gesture_3_down=$GESTURE_3_DOWN gesture_4_side=$GESTURE_4_SIDE gesture_4_up=$GESTURE_4_UP gesture_4_down=$GESTURE_4_DOWN
gesture_together=$GESTURE_TOGETHER gesture_spread=$GESTURE_SPREAD gesture_reach=$GESTURE_REACH gesture_natural=$(bool "$GESTURE_NATURAL") gesture_new=$(bool "$GESTURE_NEW")
mouse_natural=$(bool "$MOUSE_NATURAL") mouse_accel=$(bool "$MOUSE_ACCEL") mouse_left=$(bool "$MOUSE_LEFT") mouse_scroll=$MOUSE_SCROLL
kb_layout=$KB_LAYOUT kb_variant=$KB_VARIANT kb_caps=$KB_CAPS kb_compose=$(bool "$KB_COMPOSE") kb_swap=$(bool "$KB_SWAP") kb_numlock=$(bool "$KB_NUMLOCK") kb_delay=${KB_DELAY%.*} kb_rate=${KB_RATE%.*}
[[ $CLOCK_FORMAT == *%[Il]* ]] && clock_twelve=true lock_time='cmd[update:1000] date +"%-I:%M %p"' qt_time="h:mm AP" || clock_twelve=false lock_time='$TIME' qt_time="HH:mm"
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
rgb_of() { printf "%d,%d,%d" "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"; }
accent_rgb=$(rgb_of "$accent") accent2_rgb=$(rgb_of "$accent2")
view_text=$(awk -v p="$font_px" -v s="$SCALE" 'BEGIN { printf "%d", p * s * 0.9 }')
vars=(bar_font bar_font_px app_font app_font_size lock_font lock_clock_size sub_font sub_font_size root scale font term_font font_size term_font_size font_px gaps_inner gaps_outer border radius roundness smart_gaps shadows shadow_size
      border_color border_idle popup_border popup_px popup_border_hex popup_alpha opacity_active opacity_inactive popup_opacity opacity_solid inactive_dim
      blur blur_size blur_passes blur_variant wobble motion_blur effects animations anim_speed anim_open anim_close anim_move anim_workspace anim_layers anim_fade
      term_opacity bar_style bar_position bar_height bar_border bar_opacity bar_modules ws_style is_dark tearing lock_picture lock_border
      clock_format clock_format_alt clock_twelve lock_time qt_time terminal touchpad_speed mouse_speed touchpad_natural touchpad_tap touchpad_typing touchpad_click touchpad_scroll
      gestures gesture_{3,4}_{side,up,down} gesture_together gesture_spread gesture_reach gesture_natural gesture_new
      mouse_natural mouse_accel mouse_left mouse_scroll kb_layout kb_variant kb_caps kb_compose kb_swap kb_numlock kb_delay kb_rate hypr_mod vrr nvim_background color_scheme gtk_theme
      dots_rounding overview_blur anim_overview wallpaper_mode accent_rgb accent2_rgb view_text nvim_bg nvim_border small_radius dpi x_cursor_size palette_name icons_json PALETTE wallpaper wallpaper_change wallpaper_order shot_copy ICONS
      ff_accent ff_accent2 ff_fg ff_muted ff_ok ff_warn ff_urgent
      "${colors[@]}" "${colors[@]/%/_hex}" color{0..15} "${icon_vars[@]}")
for v in "${vars[@]}"; do export "TPL_$v=${!v}"; done

if (( dark )); then export TPL_adwaita_css=gtk-contained-dark TPL_default_css=Default-dark; else export TPL_adwaita_css=gtk-contained TPL_default_css=Default-light; fi
render() { # render <template> <file below generated/> [more perl]. An unchanged file is left alone, so nothing reloads for no reason
    local out="$OUT/$2"
    mkdir -p "${out%/*}"
    perl -pe 's/\{\{(\w+)\}\}/exists $ENV{"TPL_$1"} ? $ENV{"TPL_$1"} : die "undefined placeholder {{$1}} in $ARGV\n"/ge;'"${3:-}" \
        "$THEME_DIR/templates/$1" > "$out.tmp" || die "could not write $2"
    if cmp -s "$out.tmp" "$out"; then rm "$out.tmp"; else mv "$out.tmp" "$out"; changed+=" $2 "; fi
}
changed="" core=$(grep -m1 'core = ' "$OUT/theme.lua" 2>/dev/null || true)
render theme.lua        theme.lua
render shell.json       shell.json
render alacritty.toml   alacritty.toml
render fuzzel.ini       fuzzel.ini
render hyprtoolkit.conf hyprtoolkit.conf
render hyprlock.conf    hyprlock.conf
render fastfetch.jsonc  fastfetch.jsonc
render nvim-colors.lua  nvim/colors/palette.lua
render nvim-copy.lua    nvim/plugin/copy.lua
render Xresources       Xresources
render session.env      session.env
render swayimg.lua       swayimg.lua
render mpv.conf          mpv/mpv.conf
render mpv-osc.conf      mpv/script-opts/osc.conf
render zathurarc         zathura/zathurarc
render sddm-Main.qml          sddm/Main.qml   # the login screen, "setup login" installs it
render sddm-theme.conf        sddm/theme.conf
render sddm-metadata.desktop  sddm/metadata.desktop
# GTK's own rules are very specific. An id that nothing has makes ours win against all of them
strong='if (/^([^\s@\/{}][^{}]*?)\s*\{/) { my $all = $1; my $new = join(", ", map { s/^\s+|\s+$//gr . ":not(#x)" } split /,/, $all); s/^\Q$all\E/$new/ }'
for dark_or_not in gtk gtk-dark; do   # GTK asks for either, both are this palette
    render gtk3.css "gtk/gtk-3.0/$dark_or_not.css" "$strong"
    render gtk4.css "gtk/gtk-4.0/$dark_or_not.css" "$strong"
done
render gtk-index.theme   gtk/index.theme
render icons-index.theme icons/index.theme
for icon in folder folder-open folder-documents folder-download folder-music folder-pictures folder-videos folder-publicshare folder-templates \
            user-home user-desktop user-trash user-trash-full folder-remote; do
    case $icon in
        *documents)   sign='<path d="M26 34h12M26 39h12M26 44h8"/>' ;;
        *download)    sign='<path d="M32 31v13M26 38l6 6 6-6"/>' ;;
        *music)       sign='<path d="M29 45V32l9-2v12M25 45h4v-3h-4zM34 42h4v-3h-4z"/>' ;;
        *pictures)    sign='<path d="M25 31h14v13H25zM25 42l5-5 4 4 2-2 3 3"/>' ;;
        *videos)      sign='<path d="M27 31l12 7-12 7z"/>' ;;
        user-home)    sign='<path d="M25 38l7-7 7 7M27 37v8h10v-8"/>' ;;
        user-desktop) sign='<path d="M25 31h14v10H25zM32 41v4M28 45h8"/>' ;;
        user-trash*)  sign='<path d="M26 33h12M28 33v12h8V33M31 30h2"/>' ;;
        *remote)      sign='<path d="M26 32h12v5H26zM26 40h12v5H26z"/>' ;;
        *)            sign="" ;;
    esac
    export TPL_sign=$sign
    render folder.svg "icons/scalable/places/$icon.svg"
done

echo "theme: wrote '$name' (scale $SCALE, font '$FONT', icons $ICONS) to $OUT"

# --- live, only when this copy belongs to the running session
(( RELOAD )) && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} && $ROOT == "${XDG_CONFIG_HOME:-$HOME/.config}/hyprdots" ]] || exit 0
touched() { [[ $changed == *" $1 "* ]]; }
if touched theme.lua; then
    # the look alone can change without a reload, which would also set up the screens again
    if [[ $core == "$(grep -m1 'core = ' "$OUT/theme.lua")" && $(hyprctl eval 'RELOOK()') == ok ]]; then :
    else hyprctl -q reload || warn "Hyprland did not reload"; fi
fi
# Firefox: its fonts follow GTK, only code on web pages needs setting. Both sessions share its profile, so this stays out
# as long as i3 uses the same fonts. If not, the theme that was applied last wins, after a restart of Firefox
i3_conf="${XDG_CONFIG_HOME:-$HOME/.config}/theme/theme.conf"
same=$( [[ -f $i3_conf ]] && ( set +u; source "$i3_conf"; [[ "$TERM_FONT $FONT_SIZE" == "$term_font $app_font_size" ]] ) && echo yes || true)
for prefs in "$HOME"/.config/mozilla/firefox/*/prefs.js "$HOME"/.mozilla/firefox/*/prefs.js; do
    [[ -f $prefs ]] || continue
    userjs="${prefs%/*}/user.js"
    if [[ $same ]]; then [[ ! -f $userjs ]] || ! grep -q '^// >>> hyprdots' "$userjs" || sed -i '/^\/\/ >>> hyprdots/,/^\/\/ <<< hyprdots/d' "$userjs"; continue; fi
    touch "$userjs"; sed -i '/^\/\/ >>> hyprdots/,/^\/\/ <<< hyprdots/d' "$userjs"
    printf '// >>> hyprdots (theme/apply.sh)\nuser_pref("font.name.monospace.x-western", "%s");\nuser_pref("font.size.monospace.x-western", %s);\n// <<< hyprdots\n' \
        "$term_font" "$(awk -v s="$app_font_size" 'BEGIN { printf "%d", s * 7 / 6 + 0.5 }')" >> "$userjs"
done
if touched session.env || touched Xresources || touched gtk/gtk-3.0/gtk.css || touched icons/scalable/places/folder.svg; then "$ROOT/bin/session" theme || warn "could not set the GTK and X11 settings"; fi
shown=$(cat "$OUT/.wallpaper" 2>/dev/null || true)
if [[ $shown != "$WALLPAPER|$WALLPAPER_MODE|$bg" ]]; then
    "$ROOT/bin/wallpaper" restore && echo "$WALLPAPER|$WALLPAPER_MODE|$bg" > "$OUT/.wallpaper" || warn "could not set the wallpaper"
fi
if touched nvim/colors/palette.lua; then
    while IFS= read -r sock; do
        timeout 2 nvim --server "$sock" --remote-expr \
            "execute(get(g:, 'colors_name', '') ==# 'palette' ? 'colorscheme palette' : '')" >/dev/null 2>&1 9>&- &
    done < <(find "${XDG_RUNTIME_DIR:-/tmp}" -maxdepth 3 -type s -name 'nvim.*' 2>/dev/null)
    wait
fi
exit 0
