hl.config({
    general = { layout = "dwindle" },
    dwindle = { preserve_split = true, force_split = 2 },   -- new windows open right or below, and stay where they are
    binds = { movefocus_cycles_groupfirst = true },         -- left and right walk through tabs first
})

-- programs may not maximise themselves, this is a tiling desktop
hl.window_rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })
-- dragging inside some X11 programs opens empty windows
hl.window_rule({ name = "x11-drag", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })

-- nothing that floats is larger than this
hl.window_rule({ name = "float-size", match = { float = true, xwayland = false }, max_size = { 1100, 760 } })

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
