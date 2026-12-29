local function rgb(c, alpha) return "rgba(" .. (c or "#808080"):gsub("#", "") .. (alpha or "ff") .. ")" end
local inner, outer = T.gaps_inner or 6, T.gaps_outer or 0

hl.config({
    general = {
        gaps_in = inner / 2 // 1, gaps_out = inner + outer, float_gaps = 0,
        border_size = T.border or 4,
        col = { active_border = rgb(T.accent), inactive_border = rgb(T.overlay) },
    },
    decoration = {
        rounding = T.radius or 0,
        dim_inactive = (T.inactive_dim or 0) > 0, dim_strength = T.inactive_dim or 0,
        shadow = {
            enabled = T.shadows ~= "off",
            range = T.shadows == "hard" and 6 or 12, sharp = T.shadows == "hard",
            offset = T.shadows == "hard" and { 6, 6 } or { 0, 0 },
            color = T.shadows == "hard" and "rgba(0000008c)" or "rgba(00000059)",
        },
        blur = { enabled = T.blur or false },
    },
    group = {
        col = { border_active = rgb(T.accent), border_inactive = rgb(T.overlay),
                border_locked_active = rgb(T.accent), border_locked_inactive = rgb(T.overlay) },
        groupbar = {
            enabled = true, height = 24, gradients = true, indicator_height = 0, gaps_in = 0, gaps_out = 0,
            gradient_rounding = T.radius or 0,
            font_family = T.font, font_size = (T.font_px or 16) - 2,
            text_color = rgb(T.on_accent), text_color_inactive = rgb(T.muted),
            col = { active = rgb(T.accent), inactive = rgb(T.bg_alt), locked_active = rgb(T.accent), locked_inactive = rgb(T.bg_alt) },
        },
    },
    misc = {
        vrr = T.vrr or 2,
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        background_color = rgb(T.bg), font_family = T.font,
    },
})

-- one window alone on a workspace needs no gaps
if T.smart_gaps then hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 }) end

-- animations: off, fade (only fades), appear, slide. ANIM_SPEED makes them longer (2) or shorter (0.5)
local style, speed = T.animations or "fade", math.max(0.1, tonumber(T.anim_speed) or 1)
hl.config({ animations = { enabled = style ~= "off" } })
hl.curve("soft", { type = "bezier", points = { { 0.25, 0.8 }, { 0.4, 1 } } })
local function animate(leaf, tenths, how)
    hl.animation({ leaf = leaf, enabled = tenths ~= nil, speed = (tenths or 1) * speed, bezier = "soft", style = how })
end
local moving = { appear = "popin 90%", slide = "slide", fly = "slide" }
animate("global", 1.5)
animate("fade", 1.2)
animate("border", nil)
animate("windows", moving[style] and 1.8 or nil, moving[style])
animate("layers", moving[style] and 1.5 or nil, "fade")
animate("workspaces", moving[style] and 2 or nil, "slide")
