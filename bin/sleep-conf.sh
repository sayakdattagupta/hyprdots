# reads ~/.config/laptop-sleep.conf, which i3 uses too. Minutes, 0 = never. ac_ = plugged in, bat_ = on battery
SLEEP_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/laptop-sleep.conf"
AWAKE="${XDG_RUNTIME_DIR:-/tmp}/sleep-settings.awake"   # exists while "keep awake" is on, gone after a reboot
load_sleep() {
    local key value
    ac_screen=10 ac_sleep=0 ac_lid=sleep bat_screen=5 bat_sleep=15 bat_lid=sleep lid_open=lock lock=screen
    [[ -f $SLEEP_CONF ]] || return 0
    while IFS='=' read -r key value; do
        case $key in
            ac_screen|ac_sleep|bat_screen|bat_sleep) [[ $value =~ ^[0-9]{1,3}$ ]] && printf -v "$key" %d "$(( 10#$value ))" ;;
            ac_lid|bat_lid) [[ $value =~ ^(sleep|screen|nothing)$ ]] && printf -v "$key" %s "$value" ;;
            lid_open)       [[ $value =~ ^(lock|resume)$ ]] && lid_open=$value ;;
            lock)           [[ $value =~ ^(screen|sleep|never)$ ]] && lock=$value ;;
        esac
    done < "$SLEEP_CONF"
}
POWER_SUPPLY=${HYPRDOTS_POWER_SUPPLY:-/sys/class/power_supply}
on_ac() {
    local f type online
    for f in "$POWER_SUPPLY"/*/type; do
        read -r type < "$f" 2>/dev/null; [[ $type == Mains ]] || continue
        read -r online < "${f%type}online" 2>/dev/null; [[ $online == 1 ]] && return 0
    done
    return 1
}
