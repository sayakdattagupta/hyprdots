local function clamp(v) v = tonumber(v) or 0; return math.max(-1, math.min(1, v)) end

-- REINPUT() in hyprland.lua calls this again after a change in the settings
function INPUT()
    local i = T.input or {}
    local options = {}
    local caps = ({ escape = "caps:escape", control = "ctrl:nocaps", off = "caps:none" })[i.caps]
    if caps then options[#options + 1] = caps end
    if i.compose then options[#options + 1] = "compose:ralt" end
    local inside = table.concat(options, ",")      -- the keyboard of the laptop itself is never swapped
    if i.swap then options[#options + 1] = "altwin:swap_alt_win" end
    hl.config({
        input = {
            kb_layout = i.layout or "us", kb_variant = i.variant or "", kb_options = table.concat(options, ","),
            numlock_by_default = i.numlock or false, repeat_delay = i.delay or 600, repeat_rate = i.rate or 25,
            follow_mouse = 1,
            sensitivity = clamp(T.mouse_speed),   -- the touchpad gets its own below
            accel_profile = i.mouse_accel == false and "flat" or "adaptive",
            natural_scroll = i.mouse_natural or false, left_handed = i.mouse_left or false, scroll_factor = i.mouse_scroll or 1,
            touchpad = {
                tap_to_click = i.tap ~= false, natural_scroll = i.natural or false, disable_while_typing = i.typing ~= false,
                clickfinger_behavior = i.click == "fingers", scroll_factor = i.scroll or 1,
            },
        },
    })
    hl.device({ name = "at-translated-set-2-keyboard", kb_options = inside })
    local devices = io.open("/proc/bus/input/devices")
    if not devices then return end
    for line in devices:lines() do
        local name = line:match('^N: Name="(.*)"$')
        if name and (name:lower():find("touchpad", 1, true) or name:lower():find("trackpad", 1, true)) then
            hl.device({ name = name:lower():gsub(" ", "-"), sensitivity = clamp(T.touchpad_speed), accel_profile = "adaptive", natural_scroll = i.natural or false, left_handed = false })
        end
    end
    devices:close()
end
INPUT()
hl.config({ cursor = { no_warps = true, warp_on_monitor_change = 1 } })
