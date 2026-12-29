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

T = load("generated/theme.lua") or {}

-- the keys come first and do not depend on the look, so a mistake there never locks you out
for _, part in ipairs({ "keys", "session", "input", "monitors", "windows", "look" }) do load("hypr/" .. part .. ".lua") end

if #problems > 0 then
    -- a way out, whatever went wrong above
    hl.bind("ALT + CTRL + Return", hl.dsp.exec_cmd("alacritty"))
    hl.bind("ALT + CTRL + BackSpace", hl.dsp.exit())
    error("hyprdots: " .. table.concat(problems, "\n")
        .. "\nALT+CTRL+Return opens a terminal, ALT+CTRL+BackSpace logs out", 0)
end
