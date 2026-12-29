# shared by the scripts in this folder
ROOT="$(dirname "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")")"
GEN="$ROOT/generated"
CONF="$ROOT/theme/theme.conf"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
RUN="${XDG_RUNTIME_DIR:-/tmp}/hyprdots"
mkdir -p "$RUN"

say() { timeout 2 notify-send -a hyprdots -h "string:x-canonical-private-synchronous:${2:-hyprdots}" "$1" "${3:-}" 2>/dev/null || true; }

conf_set() { # conf_set <NAME> <value>: changes one line of theme.conf, the value is quoted for the shell
    local name=$1 value=$2 new
    [[ $value =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || { value=${value//\\/\\\\}; value=${value//\"/\\\"}; value=${value//\$/\\\$}; value=${value//\`/\\\`}; value="\"$value\""; }
    new=$(NAME=$name VALUE=$value awk 'BEGIN { n = ENVIRON["NAME"]; v = ENVIRON["VALUE"] }
        index($0, n "=") == 1 { print n "=" v; done = 1; next } { print } END { if (!done) print n "=" v }' "$CONF")
    printf '%s\n' "$new" > "$CONF.new" && mv "$CONF.new" "$CONF"
}
