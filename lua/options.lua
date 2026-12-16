local opt = vim.opt

vim.g.mapleader      = ' '
vim.g.maplocalleader = ' '

-- base options
opt.number         = true
opt.relativenumber = true
opt.cursorline     = true
opt.statuscolumn   = "%s%=%{v:relnum?v:relnum:v:lnum}▕ "
opt.signcolumn     = 'yes'
opt.termguicolors  = true
opt.wrap           = false
opt.scrolloff      = 4
opt.sidescrolloff  = 4
opt.showmode       = false
opt.cmdheight      = 0
opt.laststatus     = 3
opt.showtabline    = 2

opt.tabstop        = 2
opt.shiftwidth     = 2
opt.expandtab      = true
opt.autoindent     = true
opt.smartindent    = true
opt.list           = true
opt.listchars      = {
  tab            = "▏ ",
  leadmultispace = "▏ ",
  trail          = "·",
  nbsp           = "␣",
}

opt.fillchars = {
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
opt.autoread       = true
opt.showcmd        = true
opt.shell          = 'pwsh'
opt.clipboard      = 'unnamedplus'
opt.mouse          = 'a'
opt.undofile       = true
opt.swapfile       = false
opt.updatetime     = 250
opt.splitright     = true
opt.splitbelow     = true
opt.completeopt    = { 'menu', 'menuone', 'noselect' }
opt.pumheight      = 20
