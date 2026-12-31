-- every key. The settings show them as a list, by group and with the descriptions from here. MOD is the main key.
-- Keys can be changed in the settings: bin/keys writes keys-own.lua, which wins over what stands here
local mod = T.mod or "SUPER"
local ok, own = pcall(dofile, ROOT .. "/keys-own.lua")
if not ok or type(own) ~= "table" then own = {} end
own.keys, own.programs = own.keys or {}, own.programs or {}
local terminal = T.terminal or "alacritty"
local bin = ROOT .. "/bin/"

local group = ""
local function section(name) group = name end
-- what each key does, by its description, so the search can do the same: PRESS("Files")
local actions = {}
function PRESS(about)
    local action = actions[about]
    if type(action) == "function" then action() elseif action then hl.dispatch(action) end
end
local bound, changed = {}, {}
local function put(keys, action, options)
    local copy = {}      -- Hyprland keeps the table
    for k, v in pairs(options) do copy[k] = v end
    bound[#bound + 1] = hl.bind(keys:gsub("MOD", mod), action, copy)
end
-- options.fixed: these belong together and cannot be changed one by one
local function bind(keys, about, action, options)
    options = options or {}
    local fixed = options.fixed
    options.fixed = nil
    actions[about] = actions[about] or action
    options.description = group .. ": " .. about
    local mine = not fixed and own.keys[about]
    if not mine then return put(keys, action, options) end
    if changed[about] then return end      -- all of its keys are set the first time
    changed[about] = true
    local worked = #mine == 0
    for _, k in ipairs(mine) do worked = pcall(put, k, action, options) or worked end
    if not worked then put(keys, action, options) end      -- nothing in there could be used
end
-- after a change in the settings. The screens are left alone, a reload would set them up again
function REKEYS()
    for _, b in ipairs(bound) do pcall(function() b:remove() end) end
    dofile(ROOT .. "/hypr/keys.lua")
    GESTURES()
end
local function run(command) return hl.dsp.exec_cmd(command) end
local function go(action) return hl.dispatch(action) end

-- shell(name, plan_b): opens a part of the shell. When the shell is not there, plan_b runs instead,
-- so the important things never depend on it
local function shell(name, plan_b)
    return function()
        if #hl.get_layers({ namespace = "hyprdots-bar" }) > 0 then go(hl.dsp.global("hyprdots:" .. name))
        elseif plan_b then go(run(plan_b))
        else hl.notification.create({ text = "The shell is not running, it should be back in a moment", timeout = 3000 }) end
    end
end

-- programs
section("Programs")
bind("MOD + Return", "Terminal", run(terminal))
bind("MOD + SHIFT + Return", "Files", run(bin .. "defaults files"))
bind("MOD + space", "Search", shell("search", bin .. "fuzzel"))
bind("MOD + D", "Launcher", shell("launcher", bin .. "fuzzel"))
bind("MOD + SHIFT + D", "Plain launcher", run(bin .. "fuzzel"))
bind("MOD + Tab", "Window switcher", shell("windows"))
if mod ~= "ALT" then bind("ALT + Tab", "Window switcher", shell("windows")) end      -- everybody expects it, and no program uses it
bind("MOD + T", "Calendar", shell("calendar"))
bind("MOD + O", "Overview", shell("overview"))
section("Session")
bind("MOD + Escape", "Power menu", shell("power", bin .. "power-menu"))
bind("MOD + SHIFT + E", "Power menu", shell("power", bin .. "power-menu"))
bind("MOD + SHIFT + X", "Lock", run(bin .. "lock"))
section("Settings")
bind("MOD + SHIFT + T", "Theme", shell("theme"))
bind("MOD + F1", "Keyboard shortcuts", shell("keys"))
bind("MOD + slash", "Keyboard shortcuts", shell("keys"))
bind("MOD + SHIFT + W", "Next wallpaper", run(bin .. "wallpaper next"))
bind("MOD + SHIFT + P", "Settings", shell("settings"))
bind("XF86Launch1", "Settings", shell("settings"))
bind("MOD + SHIFT + N", "Night light", shell("night"))
bind("MOD + I", "Next keyboard language", run(bin .. "controls next"))
section("Session")
bind("MOD + B", "Bar with the keyboard", shell("bar"))
section("Notifications")
bind("MOD + CTRL + N", "Answer the notification on the screen", shell("notifications-answer"))
bind("MOD + N", "Notifications", shell("notifications"))
bind("MOD + SHIFT + M", "Close all notifications", shell("notifications-close"))
bind("MOD + grave", "Show last notification", shell("notifications-last"))

-- volume and brightness, also on the lock screen. The shell shows the new value
section("Sound and brightness")
local function level(command, what)
    return function()
        go(run(command))
        if #hl.get_layers({ namespace = "hyprdots-bar" }) > 0 then go(hl.dsp.global("hyprdots:show-" .. what)) end
    end
end
local held, once = { locked = true, repeating = true }, { locked = true }
local function options(from) local copy = {}; for k, v in pairs(from) do copy[k] = v end; return copy end
bind("XF86AudioRaiseVolume", "Louder", level("pactl set-sink-volume @DEFAULT_SINK@ +5%", "volume"), options(held))
bind("XF86AudioLowerVolume", "Quieter", level("pactl set-sink-volume @DEFAULT_SINK@ -5%", "volume"), options(held))
bind("XF86AudioMute", "Mute", level("pactl set-sink-mute @DEFAULT_SINK@ toggle", "volume"), options(once))
bind("XF86AudioMicMute", "Mute the microphone", level("pactl set-source-mute @DEFAULT_SOURCE@ toggle", "microphone"), options(once))
bind("XF86MonBrightnessUp", "Brighter", level(bin .. "brightness up", "brightness"), options(held))
bind("XF86MonBrightnessDown", "Darker", level(bin .. "brightness down", "brightness"), options(held))
bind("XF86AudioPlay", "Play or pause", shell("media-play"), options(once))
bind("XF86AudioPause", "Play or pause", shell("media-play"), options(once))
bind("XF86AudioNext", "Next track", shell("media-next"), options(once))
bind("XF86AudioPrev", "Previous track", shell("media-previous"), options(once))

-- pictures, recordings, clipboard
section("Capture and clipboard")
bind("Print", "Screenshot of an area or window", run(bin .. "shot pick"))
bind("MOD + SHIFT + S", "Screenshot of an area or window", run(bin .. "shot pick"))
bind("SHIFT + Print", "Screenshot of the whole screen", run(bin .. "shot screen"))
bind("CTRL + Print", "Screenshot of this window", run(bin .. "shot window"))
bind("MOD + Print", "Screenshots and recording", shell("capture"))
-- the same for small keyboards, which have no Print key
bind("MOD + SHIFT + A", "Screenshots and recording", shell("capture"))
bind("MOD + SHIFT + V", "Start or stop recording", run(bin .. "record toggle sound"))
bind("MOD + SHIFT + O", "Copy text from the screen", run(bin .. "shot live"))
bind("MOD + C", "Clipboard history", shell("clipboard"))

-- focus and move
local function move(direction, dx, dy)
    return function()
        local w = hl.get_active_window()
        if not w then return end
        if w.floating then return go(hl.dsp.window.move({ x = dx, y = dy, relative = true })) end
        local g = w.group
        if g and g.size > 1 then   -- first along the tabs, then out of the group
            local at = g.current_index
            if direction == "left" and at > 1 then return go(hl.dsp.group.move_window({ forward = false })) end
            if direction == "right" and at < g.size then return go(hl.dsp.group.move_window({ forward = true })) end
            return go(hl.dsp.window.move({ out_of_group = direction }))
        end
        if not g then              -- into a neighbouring group, like moving into a tabbed container
            go(hl.dsp.window.move({ into_group = direction }))
            local now = hl.get_active_window()
            if now and now.group then return end
        end
        go(hl.dsp.window.move({ direction = direction }))
    end
end
section("Move around")
for _, d in ipairs({ { "left", "J", -10, 0 }, { "down", "K", 0, 10 }, { "up", "L", 0, -10 }, { "right", "semicolon", 10, 0 } }) do
    for _, key in ipairs({ d[1], d[2] }) do
        bind("MOD + " .. key, "Focus " .. d[1], hl.dsp.focus({ direction = d[1] }), { repeating = true })
        bind("MOD + SHIFT + " .. key, "Move window " .. d[1], move(d[1], d[3], d[4]), { repeating = true })
    end
end
bind("MOD + mouse:272", "Move with the mouse", hl.dsp.window.drag(), { mouse = true })
bind("MOD + mouse:273", "Resize with the mouse", hl.dsp.window.resize(), { mouse = true })

-- layout
section("Windows")
bind("MOD + SHIFT + Q", "Close window", hl.dsp.window.close())
bind("MOD + H", "Split right", hl.dsp.layout("preselect r"))
bind("MOD + V", "Split below", hl.dsp.layout("preselect d"))
bind("MOD + F", "Fullscreen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
local function grouped(stacked)   -- the first press makes a group of the window, more windows join it. Again: other look
    return function()
        local w = hl.get_active_window()
        if not w then return end
        hl.config({ group = { groupbar = { stacked = stacked } } })
        if not w.group then go(hl.dsp.group.toggle()) end
    end
end
bind("MOD + S", "Stacked group", grouped(true))
bind("MOD + W", "Tabbed group", grouped(false))
bind("MOD + E", "Ungroup, or rotate split", function()
    local w = hl.get_active_window()
    if w and w.group then go(hl.dsp.group.toggle()) else go(hl.dsp.layout("togglesplit")) end
end)
bind("MOD + SHIFT + space", "Float or tile", function() go(hl.dsp.window.float({ action = "toggle" })); SOON_SMALLER(hl.get_active_window()) end)
bind("MOD + CTRL + space", "Focus between floating and tiled", function()
    local ws, now = hl.get_active_workspace(), hl.get_active_window()
    if not ws then return end
    local want, best = not (now and now.floating), nil
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        if w.floating == want and w.mapped and (not best or w.focus_history_id < best.focus_history_id) then best = w end
    end
    if best then
        go(hl.dsp.focus({ window = "address:" .. best.address }))
        if want then go(hl.dsp.window.alter_zorder({ mode = "top" })) end
    end
end)

-- scratchpad: one window at a time, like i3
local function has_tag(w, tag)
    local tags = w.tags
    if type(tags) == "string" then return tags:find(tag, 1, true) ~= nil end
    for _, t in ipairs(tags or {}) do if t:gsub("%*$", "") == tag then return true end end
    return false
end
local function stash(w) go(hl.dsp.window.move({ workspace = "special:scratch", follow = false, window = "address:" .. w.address })) end
-- hidden windows wait in the scratchpad too, but come back the way they were
local function hidden(w) return has_tag(w, "scratch") or (w.workspace and w.workspace.name == "special:scratch") end
section("Windows")
bind("MOD + M", "Hide window", function() local w = hl.get_active_window(); if w then stash(w) end end)
section("Scratchpad")
bind("MOD + SHIFT + minus", "Send to the scratchpad", function()
    local w, screen = hl.get_active_window(), hl.get_active_monitor()
    if not w then return end
    local id = "address:" .. w.address
    if not w.floating then
        go(hl.dsp.window.float({ action = "set", window = id }))
        go(hl.dsp.window.resize({ x = screen.width / screen.scale * 0.5 // 1, y = screen.height / screen.scale * 0.75 // 1, window = id }))
    end
    if not has_tag(w, "scratch") then go(hl.dsp.window.tag({ tag = "+scratch", window = id })) end
    stash(w)
end)
bind("MOD + minus", "Show or hide the scratchpad", function()
    local now, ws = hl.get_active_window(), hl.get_active_workspace()
    if now and has_tag(now, "scratch") then return stash(now) end
    local best
    for _, w in ipairs(hl.get_windows()) do
        if hidden(w) then
            -- already on screen: go there. Otherwise the one that has waited longest
            if w.workspace and ws and w.workspace.id == ws.id then best = w; break end
            if not best or w.focus_history_id > best.focus_history_id then best = w end
        end
    end
    if not best then return end
    local id = "address:" .. best.address
    go(hl.dsp.window.move({ workspace = ws.id, follow = false, window = id }))
    go(hl.dsp.focus({ window = id }))
    if best.floating then
        go(hl.dsp.window.center({ window = id }))
        go(hl.dsp.window.alter_zorder({ mode = "top", window = id }))
    end
end)

-- gaps on this workspace
local closed = {}
section("Windows")
bind("MOD + SHIFT + G", "Gaps on or off", function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    closed[ws.id] = not closed[ws.id]
    local inner, outer = T.gaps_inner or 6, T.gaps_outer or 0
    if closed[ws.id] then hl.workspace_rule({ workspace = tostring(ws.id), gaps_in = 0, gaps_out = 0 })
    else hl.workspace_rule({ workspace = tostring(ws.id), gaps_in = inner / 2 // 1, gaps_out = inner + outer }) end
end)

-- magnifier: everything around the pointer gets larger
section("Zoom")
local factor = 1
local function zoom(by)
    return function()
        factor = by == 0 and 1 or math.max(1, math.min(10, factor * by))
        if factor < 1.05 then factor = 1 end
        hl.config({ cursor = { zoom_factor = factor } })
    end
end
hl.config({ binds = { scroll_event_delay = 20 } })     -- or only a few steps of the wheel count
bind("MOD + mouse_up", "Zoom in", zoom(1.15), { repeating = true })
bind("MOD + mouse_down", "Zoom out", zoom(1 / 1.15), { repeating = true })
bind("MOD + CTRL + equal", "Zoom in", zoom(1.3), { repeating = true })
bind("MOD + CTRL + minus", "Zoom out", zoom(1 / 1.3), { repeating = true })
bind("MOD + CTRL + 0", "Reset zoom", zoom(0))

-- workspaces
section("Workspaces")
for i = 1, 10 do
    local key = i % 10
    bind("MOD + " .. key, "Go to workspace 1 to 10", hl.dsp.focus({ workspace = i }), { fixed = true })
    bind("MOD + SHIFT + " .. key, "Move window to workspace 1 to 10", hl.dsp.window.move({ workspace = i, follow = false }), { fixed = true })
end

-- resize mode
local function resize(x, y)   -- a twentieth of the screen, floating windows in small steps
    return function()
        local w, screen = hl.get_active_window(), hl.get_active_monitor()
        if not w or not screen then return end
        local sx = w.floating and 10 or screen.width / screen.scale * 0.05 // 1
        local sy = w.floating and 10 or screen.height / screen.scale * 0.05 // 1
        go(hl.dsp.window.resize({ x = x * sx, y = y * sy, relative = true }))
    end
end
section("Resize mode")
bind("MOD + R", "Start resize mode", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    for _, r in ipairs({ { "left", "J", -1, 0, "Narrower" }, { "down", "K", 0, 1, "Taller" }, { "up", "L", 0, -1, "Shorter" }, { "right", "semicolon", 1, 0, "Wider" } }) do
        bind(r[1], r[5], resize(r[3], r[4]), { repeating = true, fixed = true })
        bind(r[2], r[5], resize(r[3], r[4]), { repeating = true, fixed = true })
    end
    for _, key in ipairs({ "Return", "Escape", "MOD + R" }) do bind(key, "Leave resize mode", hl.dsp.submap("reset"), { fixed = true }) end
end)

-- session
section("Session")
bind("MOD + SHIFT + C", "Reload config", run("hyprctl reload"))
bind("MOD + SHIFT + R", "Reload config and restart shell", run("hyprctl reload; systemctl --user restart hyprdots-shell.service"))
bind("MOD + CTRL + SHIFT + E", "Log out immediately", hl.dsp.exit())

-- your own, from the settings
section("Your own")
for _, p in ipairs(own.programs) do
    for _, k in ipairs(p.keys or {}) do pcall(function() put(k, run(p.run), { description = "Your own: " .. p.name }) end) end
    actions[p.name] = actions[p.name] or run(p.run)
end

-- while the settings wait for new keys nothing else may react to them. It ends by itself, whatever becomes of the settings
hl.define_submap("record", function() bound[#bound + 1] = hl.bind("Escape", hl.dsp.submap("reset"), { non_consuming = true }) end)
local waiting = 0
function RECORD(on)
    waiting = waiting + 1
    local mine = waiting
    go(hl.dsp.submap(on and "record" or "reset"))
    if on then hl.timer(function() if waiting == mine then go(hl.dsp.submap("reset")) end end, { timeout = 12000, type = "oneshot" }) end
end
