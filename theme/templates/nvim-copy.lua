-- copying like everywhere else. Loaded next to your own init.lua, a key you have mapped yourself stays as it is
if vim.o.clipboard == "" then vim.o.clipboard = "unnamedplus" end   -- y, d and p use the clipboard

local function map(key, action, about)
    if vim.fn.maparg(key, "x") == "" then vim.keymap.set("x", key, action, { desc = about, silent = true }) end
end
map("<C-c>", '"+y', "copy")
-- what the mouse selects is copied when the button is let go, and stays selected. Double click takes a word, triple a line
for _, clicks in ipairs({ "", "2-", "3-" }) do map("<" .. clicks .. "LeftRelease>", '"+ygv', "copy what the mouse selected") end
