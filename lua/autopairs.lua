local map = vim.keymap.set

local pairs_map = {
  ["("] = "()<Left>",
  ["["] = "[]<Left>",
  ["{"] = "{}<Left>",
  ['"'] = '""<Left>',
  ["'"] = "''<Left>",
}
for open, close in pairs(pairs_map) do
  map('i', open, close, { noremap = true })
end
