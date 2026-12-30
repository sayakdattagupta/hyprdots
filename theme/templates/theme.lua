-- written by theme/apply.sh
return {
    core = { mod = "{{hypr_mod}}", terminal = "{{terminal}}", scale = {{scale}}, touchpad_speed = {{touchpad_speed}}, mouse_speed = {{mouse_speed}}, tearing = {{tearing}} },
    input = { natural = {{touchpad_natural}}, tap = {{touchpad_tap}}, typing = {{touchpad_typing}}, click = "{{touchpad_click}}", scroll = {{touchpad_scroll}},
              mouse_natural = {{mouse_natural}}, mouse_accel = {{mouse_accel}}, mouse_left = {{mouse_left}}, mouse_scroll = {{mouse_scroll}},
              layout = "{{kb_layout}}", variant = "{{kb_variant}}", caps = "{{kb_caps}}", compose = {{kb_compose}}, numlock = {{kb_numlock}}, delay = {{kb_delay}}, rate = {{kb_rate}} },
    font = "{{font}}", font_px = {{font_px}}, effects = {{effects}}, vrr = {{vrr}},
    gaps_inner = {{gaps_inner}}, gaps_outer = {{gaps_outer}}, smart_gaps = {{smart_gaps}},
    border = {{border}}, border_color = "{{border_color}}", border_idle = "{{border_idle}}",
    radius = {{radius}}, roundness = {{roundness}}, shadows = "{{shadows}}", shadow_size = {{shadow_size}},
    opacity_active = {{opacity_active}}, opacity_inactive = {{opacity_inactive}}, inactive_dim = {{inactive_dim}}, opacity_solid = "{{opacity_solid}}",
    blur = "{{blur}}", blur_size = {{blur_size}}, blur_passes = {{blur_passes}}, blur_variant = "{{blur_variant}}",
    wobble = "{{wobble}}", motion_blur = "{{motion_blur}}",
    animations = "{{animations}}", anim_speed = {{anim_speed}}, anim_open = "{{anim_open}}", anim_close = "{{anim_close}}", anim_move = "{{anim_move}}",
    anim_workspace = "{{anim_workspace}}", anim_layers = "{{anim_layers}}", anim_fade = "{{anim_fade}}",
    bg = "{{bg}}", bg_alt = "{{bg_alt}}", surface = "{{surface}}", overlay = "{{overlay}}",
    fg = "{{fg}}", fg_dim = "{{fg_dim}}", muted = "{{muted}}",
    accent = "{{accent}}", accent2 = "{{accent2}}", on_accent = "{{on_accent}}", urgent = "{{urgent}}",
}
