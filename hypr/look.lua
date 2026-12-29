-- everything that can be changed while you watch. Runs again for every change, so it always sets everything
local effects = T.effects ~= false   -- off while a power preset saves energy
local function num(v, default) return tonumber(v) or default end
local function on(v) return effects and v == "on" end
local function rgb(c, alpha) return "rgba(" .. (c or "#808080"):gsub("#", "") .. (alpha or "ff") .. ")" end
local function color(name, alpha)
    if name == "none" then return "rgba(00000000)" end
    if name == "blend" then return { colors = { rgb(T.accent, alpha), rgb(T.accent2, alpha) }, angle = 45 } end
    return rgb(name and name:sub(1, 1) == "#" and name or T[name] or T.accent, alpha)
end
local flat = function(name) return color(name == "blend" and "accent" or name) end

local inner, outer = num(T.gaps_inner, 8), num(T.gaps_outer, 0)
local radius, border = num(T.radius, 0), num(T.border, 2)
local soft, hard = effects and T.shadows == "soft", effects and T.shadows == "hard"
local size = num(T.shadow_size, 18)

hl.config({
    general = {
        gaps_in = inner / 2 // 1, gaps_out = inner + outer, float_gaps = 0, border_size = border // 1,
        col = { active_border = color(T.border_color), inactive_border = color(T.border_idle or "overlay") },
        allow_tearing = T.tearing or false,
        resize_on_border = true, extend_border_grab_area = 12,   -- thin borders are still easy to grab
    },
    decoration = {
        rounding = radius // 1, rounding_power = num(T.roundness, 2),
        active_opacity = num(T.opacity_active, 1), inactive_opacity = num(T.opacity_inactive, 1), fullscreen_opacity = 1,
        dim_inactive = num(T.inactive_dim, 0) > 0, dim_strength = num(T.inactive_dim, 0),
        shadow = {
            enabled = soft or hard, range = hard and size // 3 or size // 1, render_power = 3, sharp = hard,
            offset = hard and { size // 3, size // 3 } or { 0, size // 4 },
            color = hard and "rgba(0000008c)" or "rgba(00000066)", color_inactive = hard and "rgba(0000008c)" or "rgba(0000003a)",
        },
        blur = {
            enabled = on(T.blur), size = num(T.blur_size, 6) // 1, passes = num(T.blur_passes, 3) // 1, variant = T.blur_variant or "kawase",
            noise = 0.01, contrast = 1.0, brightness = 0.6, vibrancy = 0.12, vibrancy_darkness = 0.1, popups = true, popups_ignorealpha = 0.3,
        },
        wobble = { enabled = on(T.wobble) },
        motion_blur = { enabled = on(T.motion_blur) },
    },
    group = {
        col = { border_active = color(T.border_color), border_inactive = color(T.border_idle or "overlay"),
                border_locked_active = color(T.border_color), border_locked_inactive = color(T.border_idle or "overlay") },
        groupbar = {
            enabled = true, height = 26, gradients = true, indicator_height = 0,
            gaps_in = radius > 0 and 4 or 0, gaps_out = radius > 0 and 4 or 0, keep_upper_gap = false,
            rounding = math.min(radius, 10) // 1, gradient_rounding = math.min(radius, 10) // 1, round_only_edges = false, gradient_round_only_edges = false,
            font_family = T.font, font_size = num(T.font_px, 16) - 3,
            text_color = rgb(T.on_accent), text_color_inactive = rgb(T.fg_dim),
            col = { active = flat(T.border_color == "none" and "accent" or T.border_color), inactive = rgb(T.bg_alt, "e0"),
                    locked_active = rgb(T.accent), locked_inactive = rgb(T.bg_alt, "e0") },
        },
    },
    misc = {
        vrr = T.vrr or 2,
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        background_color = rgb(T.bg), font_family = T.font,
    },
})

-- one window alone on a workspace needs no gaps
hl.workspace_rule({ workspace = "w[tv1]", enabled = T.smart_gaps == true, gaps_out = 0, gaps_in = 0 })

-- these stay solid: what OPACITY_SOLID names, and anything that says it is a video or a game
local classes = {}
for class in (T.opacity_solid or ""):gmatch("%S+") do classes[#classes + 1] = class end
hl.window_rule({ name = "solid", enabled = #classes > 0, match = { class = "^(" .. (#classes > 0 and table.concat(classes, "|") or "-") .. ")$" },
                 opacity = "1 override 1 override 1 override", no_dim = true })
for _, kind in ipairs({ "video", "game" }) do
    hl.window_rule({ name = "solid-" .. kind, match = { content = kind }, opacity = "1 override 1 override 1 override", no_dim = true, no_blur = true })
end
hl.window_rule({ name = "tearing", enabled = T.tearing == true, match = { content = "game" }, immediate = true })

-- the shell draws its own movement, Hyprland only blurs what is behind it
hl.layer_rule({ name = "shell", match = { namespace = "^hyprdots-.*$" }, no_anim = true, blur = on(T.blur), ignore_alpha = 0.42 })
-- what helps choosing an area is there and gone at once, or it ends up in recordings
hl.layer_rule({ name = "choosing", match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })
hl.layer_rule({ name = "launcher", match = { namespace = "^launcher$" }, blur = on(T.blur), ignore_alpha = 0.42 })

-- animations. The numbers are tenths of a second and short on purpose. ANIM_SPEED makes them longer (2) or shorter (0.5)
local long = math.max(0.1, num(T.anim_speed, 1))
local moving = effects and T.animations ~= "off"
hl.config({ animations = { enabled = moving } })
local bezier = { smooth = { { 0.22, 1 }, { 0.36, 1 } }, snappy = { { 0.16, 1 }, { 0.3, 1 } }, linear = { { 0, 0 }, { 1, 1 } } }
for name, points in pairs(bezier) do hl.curve(name, { type = "bezier", points = points }) end
-- a longer animation needs a softer spring
hl.curve("spring", { type = "spring", mass = 1, stiffness = 1200 / long ^ 2, damping = 56 / long })
hl.curve("bouncy", { type = "spring", mass = 1, stiffness = 1000 / long ^ 2, damping = 34 / long })

local styles = { popin = "popin 88%", slide = "slide", slidevert = "slidevert", slidefade = "slidefade 18%", gnomed = "gnomed", fade = "fade" }
local function animate(leaves, setting, tenths, plain)   -- plain: styles that are only the fade of these leaves
    local style, curve = (setting or "off smooth"):match("^(%S+)%s+(%S+)$")
    local how = styles[style]
    if plain and style == "fade" then style, how = "off", nil end
    for _, leaf in ipairs(leaves) do
        local spec = { leaf = leaf, enabled = style ~= "off", speed = tenths * long, style = how }
        spec[(curve == "spring" or curve == "bouncy") and "spring" or "bezier"] = curve or "smooth"
        hl.animation(spec)
    end
end
hl.animation({ leaf = "global", enabled = true, speed = 1.5 * long, bezier = "smooth" })
animate({ "windowsIn" }, T.anim_open, 1.5, true)
animate({ "windowsOut" }, T.anim_close, 1.0, true)
animate({ "windowsMove" }, T.anim_move, 1.6)
animate({ "workspaces", "specialWorkspace" }, T.anim_workspace, 1.6)
animate({ "layers" }, T.anim_layers, 1.0)
animate({ "fade" }, T.anim_fade, 0.9)
animate({ "border" }, T.anim_fade, 0.9)
