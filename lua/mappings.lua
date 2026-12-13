require "nvchad.mappings"

-- Tab 切换 buffer, shift + tab 反切换

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

-- Ctrl+Backspace 按词删除（终端可能分别发送 <C-BS> 或 <C-H>）
map("i", "<C-S-BS>", "<C-W>", { desc = "delete word backward" })
-- map("i", "<C-H>", "<C-W>", { desc = "delete word backward" })

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")
map('n', '<A-m>', '<Cmd>:NvimTreeToggle<CR>', { silent = true })
map('n', '<A-f>', '<Cmd>:Telescope find_files<CR>', { silent = true })


--[[
-- 目前呼出悬浮终端使用 alt + i, 水平终端为 <leader>h, 垂直终端为 <leader>v
-- 查看终端列表 <leader>pt
map('t', '<Esc>', '<C-\\><C-n>', { desc = 'term escape' })
map({ "n", "t" }, "<C-\\>", function() term().toggle { pos =   "float", id = "floatTerm" } end, { desc = "term float" })
map("n", "<leader>tt", function() term().new { pos = "sp", size =   0.25 } end, { desc = "term horizontal" })
]]

-- Nvdash


-- java used
-- map('n', '<F5>',  dap.continue,   { desc = 'DAP continue' })
-- map('n', '<F10>', dap.step_over,  { desc = 'DAP step over' })
-- map('n', '<F11>', dap.step_into,  { desc = 'DAP step into' })
-- map('n', '<F12>', dap.step_out,   { desc = 'DAP step out' })
-- map('n', '<leader>db', dap.toggle_breakpoint, { desc = 'DAP toggle breakpoint' })
-- map('n', '<leader>du', function() require('dapui').toggle() end, { desc = 'DAP toggle UI'})

-- markdown
map('n', '<leader>mr', '<cmd>RenderMarkdown toggle<CR>', { desc = 'markdown render toggle' } )

-- 切换窗口
map("n", "<A-Left>",  "<C-w>h")
map("n", "<A-Down>",  "<C-w>j")
map("n", "<A-Up>",    "<C-w>k")
map("n", "<A-Right>", "<C-w>l")

-- menu
map({ 'n', 'v', 'i' }, '<RightMouse>', function()
  require('menu.utils').delete_old_menus()
  vim.cmd.exec '"normal! \\<RightMouse>"'

  local buf     = vim.api.nvim_win_get_buf(vim.fn.getmousepos().winid)
  local options = vim.bo[buf].ft == 'NvimTree' and 'nvimtree' or 'default'
  require('menu').open(options, { mouse = true })
end, {})

-- terminal -> nterminal keymap override
map('t', '<C-z>', '<C-\\><C-n>')
