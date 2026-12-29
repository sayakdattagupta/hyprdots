# shared by shot and record
folder_of() { # folder_of <NAME in user-dirs.dirs> <default below ~>
    local dir=""
    [[ -f ${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs ]] && dir=$(source "${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs"; name=XDG_$1_DIR; printf %s "${!name:-}")
    printf %s "${dir:-$HOME/$2}"
}
# Every screen as it is right now. The picture is cut out of this later, so nothing that helps choosing can be in it
snapshot() {
    local name
    rm -f "$RUN"/snap-*
    hyprctl monitors -j > "$RUN/snap-screens"
    while IFS= read -r name; do grim -t ppm -o "$name" "$RUN/snap-$name" & done < <(jq -r '.[].name' "$RUN/snap-screens")
    wait
}
cut_out() { # cut_out "<x>,<y> <w>x<h>" <file>: from the snapshot of the screen that holds most of it
    local name crop
    IFS=$'\t' read -r name crop < <(jq -r --arg area "$1" '
        ($area | capture("^(?<x>-?[0-9]+),(?<y>-?[0-9]+) (?<w>[0-9]+)x(?<h>[0-9]+)$") | map_values(tonumber)) as $a
        | [ .[] | (.width / .scale) as $w | (.height / .scale) as $h
            | ([$a.x, .x] | max) as $l | ([$a.y, .y] | max) as $t
            | ([$a.x + $a.w, .x + $w] | min) as $r | ([$a.y + $a.h, .y + $h] | min) as $b
            | select($r > $l and $b > $t)
            | { name, size: (($r - $l) * ($b - $t)), l: (($l - .x) * .scale | round), t: (($t - .y) * .scale | round), r: (($r - .x) * .scale | round), b: (($b - .y) * .scale | round) } ]
        | max_by(.size) // empty | "\(.name)\tcrop=\(.r - .l):\(.b - .t):\(.l):\(.t)"' "$RUN/snap-screens")
    [[ $name ]] && ffmpeg -loglevel error -y -f ppm_pipe -i "$RUN/snap-$name" -vf "$crop" -frames:v 1 "$2"
}
# the screen stands still while you choose
freeze() { hyprpicker --render-inactive --no-zoom >/dev/null 2>&1 & frozen=$!; sleep 0.12; }
thaw()   { [[ -z ${frozen:-} ]] || kill "$frozen" 2>/dev/null; frozen=""; }
choose_area() { # drag an area, or click one of the windows that can be seen
    choose '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' "$@"
}
choose_window() { # click a window, says its address
    choose '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1]) \(.address)"' -r -f "${1:-%l}"
}
choose() { # choose <what jq prints for a window> <slurp options>
    local accent print=$1; shift
    accent=$(sed -n 's/.*"accent": "#\([0-9a-fA-F]*\)".*/\1/p' "$GEN/shell.json" | head -1)
    hyprctl monitors -j | jq -c '[.[] | .activeWorkspace.id, (.specialWorkspace.id | select(. != 0))]' > "$RUN/seen"
    hyprctl clients -j | jq -r --slurpfile seen "$RUN/seen" '.[] | select(.workspace.id as $w | $seen[0] | index($w)) | select(.hidden | not) | '"$print" \
        | slurp -b "#00000099" -c "#${accent:-ffffff}ff" -s "#00000000" -B "#00000000" -w 2 "$@"
}
# opens a file with the program that belongs to it. xdg-open does not know the list for this session
# In a scope of its own, or it would be closed together with the service that asked for it
open_file() { systemd-run --user --quiet --collect --scope gio open "$1" 2>/dev/null || gio open "$1" || say "Open" open "No program opens ${1##*/}"; }
