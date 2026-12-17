vim.g.mapleader      = ' '
vim.g.maplocalleader = ' '

-- base vim.options
vim.opt.number         = true
vim.opt.relativenumber = true
vim.opt.cursorline     = false
vim.opt.statuscolumn   = "%s%=%{v:relnum?v:relnum:v:lnum}  ▕ "
vim.opt.signcolumn     = 'yes'
vim.opt.termguicolors  = true
vim.opt.wrap           = false
vim.opt.scrolloff      = 6
vim.opt.sidescrolloff  = 6
vim.opt.showmode       = false
vim.opt.cmdheight      = 1
vim.opt.laststatus     = 3
vim.opt.showtabline    = 2

vim.opt.tabstop        = 2
vim.opt.shiftwidth     = 2
vim.opt.expandtab      = true
vim.opt.autoindent     = true
vim.opt.smartindent    = true
vim.opt.list           = true
vim.opt.listchars      = {
  tab            = "▏ ",
  leadmultispace = "▏ ",
  trail          = "·",
  nbsp           = "␣",
}

vim.opt.fillchars = {
  vert      = "│",
  horiz     = "─",
  horizup   = "┴",
  horizdown = "┬",
  vertleft  = "┤",
  vertright = "├",
  verthoriz = "┼",
  eob       = " ",
  stl       = " ",
  stlnc     = " ",
  fold      = " ",
  foldopen  = "",
  foldclose = "",
  foldsep   = " ",
  diff      = "╱",
}
-- other settings
vim.opt.autoread       = true
vim.opt.showcmd        = true
vim.opt.shell          = 'pwsh'
vim.opt.clipboard      = 'unnamedplus'
vim.opt.mouse          = 'a'
vim.opt.undofile       = true
vim.opt.swapfile       = false
vim.opt.updatetime     = 250
vim.opt.splitright     = true
vim.opt.splitbelow     = true
vim.opt.completeopt    = { 'menu', 'menuone', 'noselect' }
vim.opt.pumheight      = 20

-- features

-- win border
vim.o.winborder = 'none'

-- undotree
vim.cmd.packadd('nvim.undotree')
vim.keymap.set('n', '<leader>u', '<Cmd>Undotree<CR>', { silent = true })

-- completion is handled by nvim-cmp
vim.opt.completeopt = { 'menu', 'menuone', 'noinsert', 'fuzzy', 'popup' }

-- grep
if vim.fn.executable('rg') == 1 then
  vim.opt.grepprg     = 'rg --vimgrep --smart-case'
  vim.opt.grepformat  = '%f:%l:%c:%m'
end

vim.api.nvim_create_autocmd('QuickFixCmdPost', {
  pattern = '[^l]*',
  command = 'cwindow'
})
