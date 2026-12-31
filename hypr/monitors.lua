-- any other screen: its own best mode, right of the others, scale from its size
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- the built-in screen: scale from theme.conf, refresh rate as last chosen (the same file the i3 menu uses)
local function first_line(file)
    local f = io.open(file); if not f then return end
    local line = f:read("l"); f:close(); return line
end
local rate
local state = os.getenv("XDG_STATE_HOME")
if not state or state == "" then state = os.getenv("HOME") .. "/.local/state" end
local f = io.open(state .. "/laptop-menu")
if f then
    for line in f:lines() do rate = line:match("^refresh=(%d+%.?%d*)$") or rate end
    f:close()
end
local built_in      -- its name, eDP-1 on most laptops. A second graphics card can have one too, with nothing connected to it
for card = 0, 9 do
    for output = 1, 2 do
        local size = first_line(("/sys/class/drm/card%d-eDP-%d/modes"):format(card, output))
        if size then
            built_in = built_in or "eDP-" .. output
            hl.monitor({ output = "eDP-" .. output, mode = rate and (size .. "@" .. rate) or "preferred",
                         position = "0x0", scale = T.scale or "auto" })
        end
    end
end

-- external screens as they were left, see bin/screens
local saved = io.open(ROOT .. "/screens.lua")
if saved then
    saved:close()
    local places = { right = "auto-right", left = "auto-left", up = "auto-up", down = "auto-down" }
    for _, s in ipairs(dofile(ROOT .. "/screens.lua")) do
        if s.place == "off" then hl.monitor({ output = s.output, disabled = true })
        elseif s.place == "mirror" and built_in then hl.monitor({ output = s.output, mode = s.mode, position = "auto", scale = 1, mirror = built_in })
        else hl.monitor({ output = s.output, mode = s.mode, position = places[s.place] or "auto", scale = tonumber(s.scale) or "auto" }) end
    end
end

-- a screen that is plugged in later needs its wallpaper too
hl.on("monitor.added", function()
    hl.timer(function() hl.exec_cmd(ROOT .. "/bin/wallpaper start") end, { timeout = 600, type = "oneshot" })
end)
