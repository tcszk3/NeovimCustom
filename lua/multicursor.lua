local map = vim.keymap.set

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

local function add_cursor_vertical(dir)
  local pos = vim.api.nvim_win_get_cursor(0)
  local last_line = vim.api.nvim_buf_line_count(0)
  if (dir == "k" and pos[1] <= 1) or (dir == "j" and pos[1] >= last_line) then
    return
  end
  vim.api.nvim_buf_set_extmark(0, mc_ns, pos[1] - 1, pos[2], {})
  vim.cmd("normal! " .. dir)
end

map("n", "<C-Up>",   function() add_cursor_vertical("k") end, { silent = true })
map("n", "<C-Down>", function() add_cursor_vertical("j") end, { silent = true })
map("n", "<C-d>", function()
  local pos = vim.api.nvim_win_get_cursor(0)
  vim.api.nvim_buf_set_extmark(0, mc_ns, pos[1] - 1, pos[2], {})
  vim.cmd("normal! *")
end, { silent = true })
map("n", "<Esc>", function()
  vim.cmd("nohlsearch")
  vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end, { silent = true })
