-- goes to ~/.config/hypr/hyprland.lua, everything else is in ~/.config/hyprdots/hypr
local home = os.getenv("HOME")
local config = os.getenv("XDG_CONFIG_HOME")
if not config or config == "" then config = home .. "/.config" end

ROOT = config .. "/hyprdots"

local problems = {}
local function load(file)
    local ok, result = pcall(dofile, ROOT .. "/" .. file)
    if ok then return result end
    problems[#problems + 1] = tostring(result)
end

local function read_theme()
    T = load("generated/theme.lua") or {}
    for name, value in pairs(T.core or {}) do T[name] = value end
end
read_theme()

-- apply.sh and the look panel call this: takes over a new look without a full reload.
-- RELOOK({ radius = 20 }) tries values that are not saved
function RELOOK(try)
    read_theme()
    for name, value in pairs(try or {}) do T[name] = value end
    dofile(ROOT .. "/hypr/look.lua")
end

function REINPUT()
    read_theme()
    INPUT()
    GESTURES()
end

-- the keys come first and do not depend on the look, so a mistake there never locks you out
for _, part in ipairs({ "keys", "session", "input", "gestures", "monitors", "windows", "look" }) do load("hypr/" .. part .. ".lua") end

if #problems > 0 then
    -- a way out, whatever went wrong above
    hl.bind("ALT + CTRL + Return", hl.dsp.exec_cmd("alacritty"))
    hl.bind("ALT + CTRL + BackSpace", hl.dsp.exit())
    error("hyprdots: " .. table.concat(problems, "\n")
        .. "\nALT+CTRL+Return opens a terminal, ALT+CTRL+BackSpace logs out", 0)
end
