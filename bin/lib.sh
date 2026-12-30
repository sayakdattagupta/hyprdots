# shared by the scripts in this folder
ROOT="$(dirname "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")")"
GEN="$ROOT/generated"
CONF="$ROOT/theme/theme.conf"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
RUN="${XDG_RUNTIME_DIR:-/tmp}/hyprdots"
mkdir -p "$RUN"

say() { timeout 2 notify-send -a hyprdots -h "string:x-canonical-private-synchronous:${2:-hyprdots}" "$1" "${3:-}" 2>/dev/null || true; }

conf_set() { # conf_set <NAME> <value>: changes one line of theme.conf, the value is quoted for the shell
    local name=$1 value=$2 new lock
    exec {lock}> "$RUN/conf.lock"; flock -w 5 "$lock"      # two at once would lose one of the changes
    [[ $value =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || { value=${value//\\/\\\\}; value=${value//\"/\\\"}; value=${value//\$/\\\$}; value=${value//\`/\\\`}; value="\"$value\""; }
    new=$(NAME=$name VALUE=$value awk 'BEGIN { n = ENVIRON["NAME"]; v = ENVIRON["VALUE"] }
        index($0, n "=") == 1 { print n "=" v; done = 1; next } { print } END { if (!done) print n "=" v }' "$CONF")
    [[ $new ]] && printf '%s\n' "$new" > "$CONF.new" && mv "$CONF.new" "$CONF"
    exec {lock}>&-
}

# what both sessions remember: refresh rate, night light and its warmth. i3's laptop-menu reads and writes the same file
SHARED="$STATE/laptop-menu"
recall()   { sed -n "s/^$1=//p" "$SHARED" 2>/dev/null | tail -1; }
remember() { # remember <name> <value>
    mkdir -p "$STATE"
    ( flock 8; { grep -v "^$1=" "$SHARED" 2>/dev/null; echo "$1=$2"; } > "$SHARED.new"; cat "$SHARED.new" > "$SHARED"; rm -f "$SHARED.new" ) 8> "$RUN/shared.lock"
}
conf_get() { ( source "$CONF"; printf '%s' "${!1:-}" ); }
fail() { echo "$1" >&2; exit 1; }   # the last line on stderr is what the shell shows

# is there a way out over IPv4? Names may still be remembered and IPv6 may still work, so it opens a real connection
resolves() { timeout "${1:-4}" getent ahosts archlinux.org >/dev/null 2>&1; }
online()   { local ip; ip=$(timeout 4 getent ahostsv4 archlinux.org | awk 'NR == 1 { print $1 }'); [[ $ip ]] && timeout "${1:-4}" bash -c 'exec 3<>"/dev/tcp/$1/443"' _ "$ip" 2>/dev/null; }
wifi_password() { nmcli -s -g 802-11-wireless-security.psk connection show uuid "$1" 2>/dev/null | sed 's/\\\(.\)/\1/g'; }
set_wifi_password() { printf 'set 802-11-wireless-security.psk %s\nsave persistent\nquit\n' "$2" | nmcli connection edit uuid "$1" >/dev/null 2>&1; }   # not as an argument, those can be seen
wifi_code() { # wifi_code <name> <password> [hidden]: the QR code phones understand, as rows of 0 and 1
    local safe='s/[\\;,:"]/\\&/g' kind=nopass   # these characters have a meaning in there
    [[ -z $2 ]] || kind=WPA
    printf 'WIFI:T:%s;S:%s;P:%s;%s;' $kind "$(sed "$safe" <<< "$1")" "$(sed "$safe" <<< "$2")" "${3:+H:true;}" | qrencode -m 0 -t ASCII -o - | sed 's/##/1/g; s/  /0/g'
}
