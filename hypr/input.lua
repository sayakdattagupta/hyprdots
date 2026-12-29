local function clamp(v) v = tonumber(v) or 0; return math.max(-1, math.min(1, v)) end

hl.config({
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = clamp(T.mouse_speed),   -- the touchpad gets its own below
        touchpad = { tap_to_click = true, natural_scroll = false, disable_while_typing = true },
    },
    cursor = { no_warps = true, warp_on_monitor_change = 1 },
    gestures = { workspace_swipe_create_new = false },
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "up", action = function() hl.dispatch(hl.dsp.global("hyprdots:overview")) end })

local devices = io.open("/proc/bus/input/devices")
if devices then
    for line in devices:lines() do
        local name = line:match('^N: Name="(.*)"$')
        if name and (name:lower():find("touchpad", 1, true) or name:lower():find("trackpad", 1, true)) then
            hl.device({ name = name:lower():gsub(" ", "-"), sensitivity = clamp(T.touchpad_speed) })
        end
    end
    devices:close()
end
