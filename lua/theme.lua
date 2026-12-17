-- onenord colorscheme + persistent UI overrides
local api = vim.api

local M = {}

local transparent = false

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

M.colors = c

local function set_highlights(groups)
  for group, opts in pairs(groups) do
    api.nvim_set_hl(0, group, opts)
  end
end

local function base_highlights(colors)
  local bg = transparent and colors.none or colors.bg

  return {
    Normal          = { fg = colors.fg, bg = bg },
    NormalNC        = { fg = colors.fg, bg = bg },
    NormalFloat     = { fg = colors.fg, bg = transparent and colors.none or colors.bg_alt },
    FloatBorder     = { fg = colors.blue, bg = transparent and colors.none or colors.bg_alt },
    SignColumn      = { bg = bg },
    EndOfBuffer     = { fg = colors.selection, bg = bg },
    LineNr          = { fg = colors.comment, bg = bg },
    CursorLineNr    = { fg = colors.yellow, bold = true, bg = bg },
    CursorLine      = { bg = colors.bg_alt },
    Visual          = { bg = colors.selection },
    Search          = { fg = colors.bg, bg = colors.yellow },
    IncSearch       = { fg = colors.bg, bg = colors.orange },
    WinSeparator    = { fg = colors.selection, bg = bg },
    Whitespace      = { fg = colors.bg_alt },
    NonText         = { fg = colors.bg_alt },

    Pmenu           = { fg = colors.fg, bg = colors.bg_alt },
    PmenuSel        = { fg = colors.bg, bg = colors.cyan, bold = true },
    PmenuSbar       = { bg = colors.bg_alt },
    PmenuThumb      = { bg = colors.comment },

    Comment         = { fg = colors.comment, italic = true },
    Constant        = { fg = colors.orange },
    String          = { fg = colors.green },
    Character       = { fg = colors.green },
    Number          = { fg = colors.purple },
    Boolean         = { fg = colors.orange },
    Identifier      = { fg = colors.fg_light },
    Function        = { fg = colors.cyan },
    Statement       = { fg = colors.blue },
    Conditional     = { fg = colors.blue },
    Repeat          = { fg = colors.blue },
    Operator        = { fg = colors.blue },
    Keyword         = { fg = colors.purple },
    PreProc         = { fg = colors.purple },
    Type            = { fg = colors.yellow },
    Special         = { fg = colors.orange },
    Error           = { fg = colors.red, bold = true },
    Todo            = { fg = colors.bg, bg = colors.yellow, bold = true },
    Directory       = { fg = colors.cyan, bold = true },
  }
end

local function resolve_color(name, key)
  local seen = {}
  local current = name

  while current and not seen[current] do
    seen[current] = true

    local own = api.nvim_get_hl(0, { name = current, link = false })
    if own[key] ~= nil then
      return own[key]
    end

    local linked = api.nvim_get_hl(0, { name = current, link = true })
    if type(linked.link) ~= "string" then
      break
    end
    current = linked.link
  end
end

local function darken(color, factor)
  if type(color) ~= "number" then return nil end

  local r = math.floor(color / 65536) % 256
  local g = math.floor(color / 256) % 256
  local b = color % 256
  return math.floor(r * factor) * 65536
    + math.floor(g * factor) * 256
    + math.floor(b * factor)
end

local function ui_palette()
  if vim.g.colors_name == "onenord" then
    return c
  end

  local fg = resolve_color("Normal", "fg") or c.fg
  local bg = resolve_color("Normal", "bg") or c.bg
  local fg_light = resolve_color("Identifier", "fg") or fg
  local comment = resolve_color("Comment", "fg") or c.comment
  local bg_alt = resolve_color("CursorLine", "bg")
    or resolve_color("Pmenu", "bg")
    or resolve_color("NormalFloat", "bg")
    or darken(bg, 0.9)
    or c.bg_alt
  local bg_dark = darken(bg, 0.82) or c.bg_dark
  local selection = resolve_color("Visual", "bg")
    or resolve_color("CursorLine", "bg")
    or c.selection

  return {
    bg        = bg,
    bg_alt    = bg_alt,
    bg_dark   = bg_dark,
    selection = selection,
    comment   = comment,
    fg        = fg,
    fg_light  = fg_light,
    cyan      = resolve_color("Function", "fg") or resolve_color("Directory", "fg") or c.cyan,
    blue      = resolve_color("Statement", "fg") or resolve_color("Directory", "fg") or c.blue,
    dark_blue = resolve_color("Special", "fg") or c.dark_blue,
    red       = resolve_color("Error", "fg") or resolve_color("DiagnosticError", "fg") or c.red,
    orange    = resolve_color("Constant", "fg") or c.orange,
    yellow    = resolve_color("Type", "fg") or resolve_color("Constant", "fg") or c.yellow,
    green     = resolve_color("String", "fg") or c.green,
    purple    = resolve_color("Keyword", "fg") or c.purple,
    none      = "NONE",
  }
end

local function ui_highlights(p)
  return {
    WindowPickHint  = { fg = p.bg, bg = p.yellow, bold = true },

    -- statusline
    StatusLine      = { fg = p.comment, bg = p.none, sp = p.bg_dark, underline = true, overline = true },
    StatusLineNC    = { fg = p.comment, bg = p.none, sp = p.bg_dark, underline = true, overline = true },
    StatusMode      = { fg = p.cyan, bold = true },
    StatusGit       = { fg = p.yellow },
    StatusFile      = { fg = p.fg_light },
    StatusMuted     = { fg = p.comment },
    StatusInfo      = { fg = p.fg },

    -- tabufline
    TabLineFill     = { bg = p.none },
    TabLine         = { fg = p.comment, bg = p.none },
    TabLineSel      = { fg = p.fg_light, bg = p.none },
    TabFill         = { bg = p.none },
    TabInactive     = { fg = p.comment, bg = p.none },
    TabActive       = { fg = p.fg_light, bg = p.none },
    TabActiveBar    = { fg = p.cyan, bg = p.none },
    TabModActive    = { fg = p.yellow, bg = p.none },
    TabModInact     = { fg = p.yellow, bg = p.none },

    -- netrw
    NetrwNormal     = { fg = p.fg, bg = p.bg_dark },
    NetrwCursorLine = { bg = p.bg },
    NetrwFolder     = { fg = p.blue, bg = p.bg_dark },
    NetrwArrow      = { fg = p.comment, bg = p.bg_dark },
    NetrwFile       = { fg = p.fg, bg = p.bg_dark },

    -- git signs
    GitAdd          = { fg = p.green },
    GitChange       = { fg = p.yellow },
    GitDelete       = { fg = p.red },

    -- find picker
    FindNormal      = { link = "NormalFloat" },
    FindBorder      = { link = "FloatBorder" },
    FindTitle       = { link = "Directory" },
    FindPrompt      = { link = "Function" },
    FindPromptLine  = { link = "Visual" },
    FindSelection   = { link = "Visual" },
    FindMuted       = { link = "Comment" },
  }
end

local function apply_icons(p)
  local ok, icons = pcall(require, "icons")
  if not ok or type(icons.setup) ~= "function" then return end

  icons.setup({
    blue    = p.blue,
    cyan    = p.cyan,
    yellow  = p.yellow,
    orange  = p.orange,
    green   = p.green,
    red     = p.red,
    purple  = p.purple,
    gray    = p.comment,
    white   = p.fg_light,
    default = p.fg,
  }, {
    netrw     = p.bg_dark,
    tab_act   = p.none,
    tab_inact = p.none,
    find      = p.none,
  })
end

function M.apply_ui(colors)
  local palette = colors or ui_palette()
  set_highlights(ui_highlights(palette))
  apply_icons(palette)
end

function M.load_onenord()
  vim.o.background = "dark"
  vim.cmd("hi clear")
  if vim.fn.exists("syntax_on") == 1 then
    vim.cmd("syntax reset")
  end
  vim.g.colors_name = "onenord"

  set_highlights(base_highlights(c))
  M.apply_ui(c)
end

function M.setup(default_colorscheme)
  local group = api.nvim_create_augroup("ThemeColorSchemeUI", { clear = true })
  api.nvim_create_autocmd("ColorScheme", {
    group    = group,
    callback = function()
      M.apply_ui()
    end,
  })

  local name = default_colorscheme or vim.g.theme_colorscheme or "onenord"
  local ok = pcall(vim.cmd.colorscheme, name)
  if not ok then
    vim.cmd.colorscheme("onenord")
  end
  M.apply_ui()
end

return M
