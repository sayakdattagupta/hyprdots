hl.config({
    general = { layout = "dwindle" },
    dwindle = { preserve_split = true, force_split = 2 },   -- new windows open right or below, and stay where they are
    binds = { movefocus_cycles_groupfirst = true },         -- left and right walk through tabs first
})

-- programs may not maximise themselves, this is a tiling desktop
hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })
-- dragging inside some X11 programs opens empty windows
hl.window_rule({ name = "x11-drag", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })

-- what floats stays inside the screen, and begins smaller than that. Made larger by hand it can fill nearly all of it
hl.window_rule({ name = "float-size", match = { float = true, xwayland = false }, max_size = { "monitor_w*0.96", "monitor_h*0.92" } })
function SMALLER(w, all)      -- all: only what does not fit. Otherwise 1100 x 760 is always fine, on a large screen more
    if not w or not w.floating or w.xwayland or not w.monitor or (w.fullscreen or 0) > 0 then return end
    local m, turned = w.monitor, (w.monitor.transform or 0) % 2 == 1
    local wide, high = (turned and m.height or m.width) / m.scale, (turned and m.width or m.height) / m.scale
    if all then wide, high = wide * 0.96, high * 0.92
    else wide, high = math.max(wide * 0.7, math.min(1100, wide * 0.96)), math.max(high * 0.76, math.min(760, high * 0.92)) end
    if w.size.x <= wide + 1 and w.size.y <= high + 1 then return end
    local it = "address:" .. w.address
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(math.min(w.size.x, wide) + 0.5), y = math.floor(math.min(w.size.y, high) + 0.5), window = it }))
    hl.dispatch(hl.dsp.window.center({ window = it }))
end
-- a moment later, when it is where it belongs
function SOON_SMALLER(w, all) if w then hl.timer(function() SMALLER(w, all) end, { timeout = 60, type = "oneshot" }) end end
hl.on("window.open", function(w) if w and w.class ~= "scrcpy" then SMALLER(w) end end)      -- the screen of a phone is tall
-- coming from a larger screen
hl.on("window.move_to_workspace", function(w) SOON_SMALLER(w, true) end)

local function dialog(name, match, size)
    hl.window_rule({ name = name, match = match, float = true, center = true, size = size })
end
dialog("modal", { modal = true })
dialog("mixer", { class = "^(org\\.pulseaudio\\.)?[Pp]avucontrol$" }, { 720, 480 })
dialog("network-editor", { class = "^(nm-connection-editor|nm-applet)$" })
dialog("settings", { title = "^hyprdots settings$" }, { 1020, 720 })
dialog("task", { class = "^hyprdots-task$" }, { 900, 560 })
dialog("phone", { class = "^(scrcpy|com\\.genymobile\\.scrcpy)$" })      -- the screen or camera of a phone
dialog("calendar", { title = "^hyprdots calendar$" }, { 1100, 760 })
dialog("files-small", { class = "^([Tt]hunar|xarchiver)$", title = "^(File Operation Progress|Rename.*|.*- Properties|Create.*|Extract.*|Confirm.*|Attention.*)$" })
dialog("portal", { class = "^xdg-desktop-portal-gtk$" }, { 720, 480 })
dialog("file-chooser", { title = "^(Open|Save|Select|Choose)( a| an)?( File| Files| Folder| As| Image).*$" }, { 720, 480 })
