-- environment for everything started from here. Programs are started by systemd, see units/
local wrappers = ROOT .. "/wrappers"
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if not (":" .. path .. ":"):find(":" .. wrappers .. ":", 1, true) then hl.env("PATH", wrappers .. ":" .. path) end
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
    ecosystem = { no_update_news = true, no_donation_nag = true },
    misc = {
        disable_autoreload = true,            -- apply.sh and alt+shift+c reload
        allow_session_lock_restore = true,    -- a crashed lock screen may start again, the screen stays locked meanwhile
        key_press_enables_dpms = true,
        mouse_move_enables_dpms = true,
        focus_on_activate = false,            -- the workspace turns red instead
    },
    xwayland = { force_zero_scaling = true }, -- X11 programs draw sharp at full resolution, their size comes from Xft.dpi
})

-- Hyprland starts this target itself at a normal login. Asking again does nothing then, and makes sure of it otherwise:
-- after a crash it comes back in safe mode, and loading this config from there is only a reload
-- Hyprland --verify-config runs this file too, possibly inside i3. Only a real session has the socket
local function start_services()
    hl.exec_cmd("test -S \"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock\" || exit 0; systemctl --user is-active -q hyprland-session.target || { systemctl --user import-environment"
        .. " DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP PATH QT_QPA_PLATFORM ELECTRON_OZONE_PLATFORM_HINT;"
        .. " systemctl --user reset-failed 'hyprdots-*'; systemctl --user start hyprland-session.target; }")
end
hl.on("hyprland.start", start_services)
hl.on("config.reloaded", start_services)
