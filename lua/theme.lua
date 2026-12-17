-- onenord theme (must run before custom highlights)
local transparent = false

vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end
vim.g.colors_name = "onenord_lite"

local c = {
  bg        = "#2E3440",
  bg_alt    = "#3B4252",
  bg_dark   = "#222730",
  selection = "#434C5E",
  comment   = "#646A76",
  fg        = "#C8D0E0",
  fg_light  = "#E5E9F0",
  cyan      = "#88C0D0",
  blue      = "#81A1C1",
  dark_blue = "#5E81AC",
  red       = "#BF616A",
  orange    = "#D08770",
  yellow    = "#EBCB8B",
  green     = "#A3BE8C",
  purple    = "#B48EAD",
  none      = "NONE",
}

local bg = transparent and c.none or c.bg

local highlights = {
  Normal          = { fg = c.fg, bg = bg },
  NormalNC        = { fg = c.fg, bg = bg },
  NormalFloat     = { fg = c.fg, bg = transparent and c.none or c.bg_alt },
  FloatBorder     = { fg = c.blue, bg = transparent and c.none or c.bg_alt },
  SignColumn      = { bg = bg },
  EndOfBuffer     = { fg = c.selection, bg = bg },
  LineNr          = { fg = c.comment, bg = bg },
  CursorLineNr    = { fg = c.yellow, bold = true, bg = bg },
  CursorLine      = { bg = c.bg_alt },
  Visual          = { bg = c.selection },
  Search          = { fg = c.bg, bg = c.yellow },
  IncSearch       = { fg = c.bg, bg = c.orange },
  WindowPickHint  = { fg = c.bg, bg = c.yellow, bold = true },
  WinSeparator    = { fg = c.selection, bg = bg },
  Whitespace      = { fg = c.bg_alt },
  NonText         = { fg = c.bg_alt },

  Pmenu           = { fg = c.fg, bg = c.bg_alt },
  PmenuSel        = { fg = c.bg, bg = c.cyan, bold = true },
  PmenuSbar       = { bg = c.bg_alt },
  PmenuThumb      = { bg = c.comment },

  -- statusline (no bg)
  StatusLine      = { fg = c.fg_light, bg = c.none },
  StatusLineNC    = { fg = c.comment, bg = c.none },

  -- tabufline
  TabFill         = { bg = c.none },
  TabInactive     = { fg = c.comment, bg = c.none },
  TabActive       = { fg = c.fg_light, bg = c.bg_alt, bold = true },
  TabActiveBar    = { fg = c.cyan, bg = c.bg_alt },
  TabModActive    = { fg = c.yellow, bg = c.bg_alt },
  TabModInact     = { fg = c.yellow, bg = c.none },

  -- netrw
  NetrwNormal     = { fg = c.fg, bg = c.bg_dark },
  NetrwCursorLine = { bg = c.bg },
  NetrwFolder     = { fg = c.blue, bg = c.bg_dark },
  NetrwArrow      = { fg = c.comment, bg = c.bg_dark },
  NetrwFile       = { fg = c.fg, bg = c.bg_dark },

  -- git signs
  GitAdd          = { fg = c.green },
  GitChange       = { fg = c.yellow },
  GitDelete       = { fg = c.red },

  -- syntax
  Comment         = { fg = c.comment, italic = true },
  Constant        = { fg = c.orange },
  String          = { fg = c.green },
  Character       = { fg = c.green },
  Number          = { fg = c.purple },
  Boolean         = { fg = c.orange },
  Identifier      = { fg = c.fg_light },
  Function        = { fg = c.cyan },
  Statement       = { fg = c.blue },
  Conditional     = { fg = c.blue },
  Repeat          = { fg = c.blue },
  Operator        = { fg = c.blue },
  Keyword         = { fg = c.purple },
  PreProc         = { fg = c.purple },
  Type            = { fg = c.yellow },
  Special         = { fg = c.orange },
  Error           = { fg = c.red, bold = true },
  Todo            = { fg = c.bg, bg = c.yellow, bold = true },
  Directory       = { fg = c.cyan, bold = true },
}

for group, opts in pairs(highlights) do
  vim.api.nvim_set_hl(0, group, opts)
end
