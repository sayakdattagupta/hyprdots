-- the touchpad. Three fingers are for the desktop, four for the window in use, all of it can be changed in the settings.
-- Hyprland itself only runs an action when the fingers are lifted, however little they moved. These act during the movement,
-- once it is clearly meant, and going back without lifting takes it back
local function go(action) return hl.dispatch(action) end
local function tell(text) go(hl.dsp.event("gesture " .. text)) end       -- the settings show what was recognised
local function locked()
    local file = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hyprdots/locked")      -- see bin/idle
    if file then file:close() end
    return file ~= nil
end
local function overview() return #hl.get_layers({ namespace = "hyprdots-overview" }) > 0 end

-- an empty workspace, and back again
local from
local function desktop()
    local now = hl.get_active_workspace()
    if not now then return end
    if #hl.get_workspace_windows(now) > 0 then from = now.id; go(hl.dsp.focus({ workspace = "empty" }))
    elseif from then go(hl.dsp.focus({ workspace = from })); from = nil end
end
local function next_to(by)     -- the number next to this workspace, from 1 to 10
    local now = hl.get_active_workspace()
    local id = now and now.id + by or 0
    return id >= 1 and id <= 10 and id or nil
end
local function big() local w = hl.get_active_window(); return w and (w.fullscreen or 0) > 0 end

-- one gesture. Everything else is the name of a shortcut from keys.lua
local own = {
    desktop = desktop,
    larger = function() if not big() then PRESS("Fullscreen") end end,
    smaller = function() PRESS(big() and "Fullscreen" or "Hide window") end,
}
-- to the side. by: 1 when the fingers go on to the next one
local side = {
    workspace = function(by) local id = next_to(by); if id then go(hl.dsp.focus({ workspace = id })) end end,
    carry = function(by) local id = next_to(by); if id and hl.get_active_window() then go(hl.dsp.window.move({ workspace = id, follow = true })) end end,
    windows = function(by) PRESS(by > 0 and "Focus right" or "Focus left") end,
    tracks = function(by) PRESS(by > 0 and "Next track" or "Previous track") end,
}
local back = { Overview = "Overview", Fullscreen = "Fullscreen", larger = "Fullscreen", desktop = "desktop", ["Float or tile"] = "Float or tile" }
local again = { Louder = true, Quieter = true, Brighter = true, Darker = true, ["Zoom in"] = true, ["Zoom out"] = true }      -- goes on while the fingers move

local practice = false
local function act(name)
    if practice or not name or name == "none" then return end
    if own[name] then own[name]() else PRESS(name) end
end

-- follows one movement. step(total): called with how far the fingers are by now
local function up_and_down(fingers, up, down, far)
    local total, done, edge
    local function step(by)
        total = total + by
        if not done then
            if math.abs(total) < far then return end
            local name, where = total < 0 and up or down, total < 0 and "up" or "down"
            if locked() then done, edge = "", total; return end
            tell(fingers .. " " .. where)
            if overview() and not practice then PRESS(where == "down" and "Overview" or ""); done = ""     -- down closes it, whatever down does otherwise
            else act(name); done = name or "" end
            edge = total
        elseif again[done] and (total - edge) * (edge < 0 and -1 or 1) >= far / 3 then act(done); edge = total
        elseif back[done] and (edge < 0 and total - edge or edge - total) >= far then act(back[done]); total, done = 0, nil
        elseif math.abs(total) > math.abs(edge) and total * edge > 0 and not again[done] then edge = total end
    end
    return { start = function() total, done, edge = 0, nil, 0 end, update = function(e) if total then step(e.delta.y) end end }
end
local function sideways(fingers, name, far, natural)
    local total
    return { start = function() total = 0 end, update = function(e)
        if not total then return end
        total = total + e.delta.x
        if math.abs(total) < far then return end
        local left = total < 0
        total = 0                       -- the next one after the same distance
        if locked() then return end
        tell(fingers .. " " .. (left and "left" or "right"))
        if not practice and side[name] then side[name](left == natural and 1 or -1) end
    end }
end
local function pinch(together, spread)
    local done
    return { start = function() done = false end, update = function(e)
        if done or not e.scale or (e.scale > 0.75 and e.scale < 1.3) then return end
        done = true
        if locked() then return end
        tell("pinch " .. (e.scale < 1 and "together" or "spread"))
        act(e.scale < 1 and together or spread)
    end }
end

-- GESTURES(true): only show them, for trying. Called again after every change
local set = {}
local function add(fingers, direction, action)
    hl.gesture({ fingers = fingers, direction = direction, action = action })
    set[#set + 1] = { fingers = fingers, direction = direction }
end
function GESTURES(try)
    for _, g in ipairs(set) do hl.gesture({ fingers = g.fingers, direction = g.direction, action = "unset" }) end
    set = {}
    if try ~= nil then practice = try end       -- a change in the settings does not end it
    local g = T.gestures or {}
    local natural, far = g.natural ~= false, 70 / math.max(0.3, math.min(3, g.reach or 1))
    hl.config({ gestures = {
        workspace_swipe_invert = natural, workspace_swipe_create_new = g.new ~= false,
        workspace_swipe_distance = math.floor(far * 4), workspace_swipe_cancel_ratio = 0.3, workspace_swipe_min_speed_to_force = 15,     -- a short flick is enough
    } })
    if g.on == false and not practice then return end
    for fingers, names in pairs({ [3] = g.three or {}, [4] = g.four or {} }) do
        if names.side == "workspace" and not practice then add(fingers, "horizontal", "workspace")       -- this one follows the fingers
        elseif practice or side[names.side] then add(fingers, "horizontal", sideways(fingers, names.side, far * 1.6, natural)) end
        add(fingers, "vertical", up_and_down(fingers, names.up, names.down, far))
    end
    -- two fingers belong to the programs: zooming in the browser. More are hard to tell apart, so they all count
    for fingers = 3, 5 do add(fingers, "pinch", pinch(g.together, g.spread)) end
end
GESTURES()

-- without a touchpad: TRY_GESTURE(3, "vertical", { -40, -40 }), and TRY_GESTURE({ 90 }) goes on with it
local trial
function TRY_GESTURE(fingers, direction, moves)
    if type(fingers) == "table" then moves = fingers
    else
        local g = T.gestures or {}
        local natural, far = g.natural ~= false, 70 / math.max(0.3, math.min(3, g.reach or 1))
        local names = fingers == 4 and g.four or g.three
        trial = direction == "vertical" and up_and_down(fingers, names.up, names.down, far) or direction == "pinch" and pinch(g.together, g.spread) or sideways(fingers, names.side, far * 1.6, natural)
        trial.start()
    end
    for _, by in ipairs(moves) do trial.update({ delta = { x = by, y = by }, scale = by }) end
end
