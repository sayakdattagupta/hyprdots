-- written by theme/apply.sh
local function c(hex, alpha) return tonumber((alpha or "ff") .. hex:gsub("#", ""), 16) end
local v, g = swayimg.viewer, swayimg.gallery
swayimg.decoration = false
swayimg.imagelist.adjacent = true          -- the other pictures of the folder, with the arrow keys
swayimg.text.font = "{{font}}"
swayimg.text.size = {{view_text}}
swayimg.text.padding = 16
swayimg.text.color = c("{{fg}}")
swayimg.text.background = c("{{bg}}", "b0")
swayimg.text.shadow = 0
swayimg.text.timeout = 3
v.set_window_background(c("{{bg}}"))
v.set_image_chessboard(16, c("{{bg}}"), c("{{surface}}"))
v.mark_color = c("{{accent}}")
v.text = { topleft = { "{name}" }, topright = { "{list.index} of {list.total}" }, bottomleft = { "{frame.width}x{frame.height}  {sizehr}" }, bottomright = { "{scale}" } }

local function trash(path)   -- into the bin, not gone
    if path and os.execute("gio trash -- '" .. path:gsub("'", "'\\''") .. "'") then swayimg.imagelist.remove(path); swayimg.text.status = "Moved to the bin" end
end
local function run(command, path) if path then os.execute(command:gsub("FILE", function() return "'" .. path:gsub("'", "'\\''") .. "'" end) .. " &") end end
for _, key in ipairs({ "Right", "space", "Next" }) do v.on_key(key, function() v.switch_image("next") end) end
for _, key in ipairs({ "Left", "BackSpace", "Prior" }) do v.on_key(key, function() v.switch_image("prev") end) end
v.on_key("Escape", function() swayimg.exit() end)
v.on_key("q", function() swayimg.exit() end)
v.on_key("Return", function() swayimg.mode = "gallery" end)
v.on_key("f", function() swayimg.fullscreen = not swayimg.fullscreen end)
v.on_key("0", function() v.set_fix_scale("optimal") end)
v.on_key("1", function() v.set_fix_scale("real") end)
v.on_key("r", function() v.rotate(90) end)
v.on_key("i", function() swayimg.text.visible = not swayimg.text.visible end)
v.on_key("Delete", function() trash(v.get_image().path) end)
v.on_key("e", function() run("satty --filename FILE --copy-command wl-copy --early-exit --corner-radius 0", v.get_image().path) end)
v.on_key("c", function() run("wl-copy < FILE", v.get_image().path); swayimg.text.status = "Copied" end)
v.on_scroll(function(_, _, vertical)
    local pos = swayimg.get_mouse_pos()
    v.set_abs_scale(v.scale * (vertical < 0 and 1.12 or 1 / 1.12), pos.x, pos.y)
end)
g.on_key("Escape", function() swayimg.mode = "viewer" end)
g.on_key("q", function() swayimg.exit() end)
g.window_color = c("{{bg}}")
g.unselected_color = c("{{surface}}")
g.selected_color = c("{{overlay}}")
g.border_color = c("{{accent}}")
g.border_size = 3
g.selected_scale = 1.0
g.text = { topleft = { "{name}" }, topright = { "{list.index} of {list.total}" } }
g.on_key("Return", function() swayimg.mode = "viewer" end)
