-- 依靠原版 neovim statusline 制作的自定义 statusline
-- 需要在 init.lua 文件内进行 require

local api = vim.api
local uv = vim.uv or vim.loop

local M = {}

local lsp_progress = ""

local mode_labels = {
  n   = "NORMAL",
  no  = "NORMAL",
  nov = "NORMAL",
  noV = "NORMAL",
  ["no\22"] = "NORMAL",
  niI = "NORMAL",
  niR = "NORMAL",
  niV = "NORMAL",
  nt  = "TERMINAL",
  ntT = "TERMINAL",

  v  = "VISUAL",
  vs = "V-LINE",
  V  = "V-LINE",
  Vs = "V-LINE",

  ["\22"] = "V-BLOCK",

  i  = "INSERT",
  ic = "INSERT",
  ix = "INSERT",

  t   = "TERMINAL",
  R   = "REPLACE",
  Rc  = "REPLACE",
  Rx  = "REPLACE",
  Rv  = "V-REPLACE",
  Rvc = "V-REPLACE",
  Rvx = "V-REPLACE",

  s       = "SELECT",
  S       = "S-LINE",
  ["\19"] = "S-BLOCK",

  c   = "COMMAND",
  cv  = "COMMAND",
  ce  = "COMMAND",
  cr  = "COMMAND",

  r   = "PROMPT",
  rm  = "MORE",
  ["r?"]  = "CONFIRM",
  x       = "CONFIRM",

  ["!"]= "SHELL",
}

local function context()
  local winid = tonumber(vim.g.statusline_winid) or api.nvim_get_current_win()
  if not api.nvim_win_is_valid(winid) then
    winid = api.nvim_get_current_win()
  end

  return winid, api.nvim_win_get_buf(winid)
end

local function mode_text()
  local winid = context()
  if winid ~= api.nvim_get_current_win() then
    return ""
  end

  local current = api.nvim_get_mode().mode
  local label = mode_labels[current] or mode_labels[current:sub(1, 1)] or current:upper()
  return " " .. label .. " "
end

local function file_text()
  local _, bufnr = context()
  local path = api.nvim_buf_get_name(bufnr)

  if path == "" then
    return " Empty "
  end

  local name = vim.fs.basename(path)
  local ok, devicons = pcall(require, "nvim-web-devicons")
  local icon = ok and devicons.get_icon(name, vim.bo[bufnr].filetype, { default = true })

  return icon and (" " .. icon .. " " .. name .. " ") or (" " .. name .. " ")
end

local function git_text()
  local _, bufnr = context()
  local status = vim.b[bufnr].gitsigns_status_dict
  if type(status) ~= "table" then
    return ""
  end

  local parts = {}
  local head = status.head or vim.b[bufnr].gitsigns_head
  if head and head ~= "" then
    parts[#parts + 1] = tostring(head)
  end

  for _, item in ipairs {
    { "added", "+" },
    { "changed", "~" },
    { "removed", "-" },
  } do
    local count = tonumber(status[item[1]]) or 0
    if count > 0 then
      parts[#parts + 1] = item[2] .. count
    end
  end

  return #parts > 0 and (" " .. table.concat(parts, " ") .. " ") or ""
end

local function diagnostics_text()
  local _, bufnr = context()
  local ok, counts = pcall(vim.diagnostic.count, bufnr)
  if not ok or type(counts) ~= "table" then
    return ""
  end

  local parts = {}
  for _, item in ipairs {
    { vim.diagnostic.severity.ERROR, "StlDiagnosticError", "" },
    { vim.diagnostic.severity.WARN, "StlDiagnosticWarning", "" },
    { vim.diagnostic.severity.HINT, "StlDiagnosticHint", "󰛩" },
    { vim.diagnostic.severity.INFO, "StlDiagnosticInfo", "󰋼" },
  } do
    local count = counts[item[1]] or 0
    if count > 0 then
      parts[#parts + 1] = string.format("%%#%s#%s %d ", item[2], item[3], count)
    end
  end

  return table.concat(parts)
end

local function lsp_text()
  local _, bufnr = context()
  local clients = vim.lsp.get_clients { bufnr = bufnr }
  if #clients == 0 then
    return ""
  end

  if vim.o.columns > 100 then
    return " LSP ~ " .. clients[1].name .. " "
  end

  return " LSP "
end

local function cwd_text()
  if vim.o.columns <= 85 then
    return ""
  end

  local cwd = uv and uv.cwd() or vim.fn.getcwd()
  local name = vim.fs.basename(cwd or "")
  return name ~= "" and (" 󰉋 " .. name .. " ") or ""
end

local function update_lsp_progress(args)
  local value = args.data and args.data.params and args.data.params.value
  if not value then
    return
  end

  if value.kind == "end" then
    lsp_progress = ""
  else
    local parts = {}
    if value.percentage then
      parts[#parts + 1] = string.format("%d%%", math.floor(value.percentage))
    end
    if value.title and value.title ~= "" then
      parts[#parts + 1] = value.title
    end
    if value.message and value.message ~= "" then
      parts[#parts + 1] = value.message
    end
    lsp_progress = table.concat(parts, " ")
  end

  pcall(vim.cmd, "redrawstatus")
end

local function resolve_fg(group, fallback)
  local color = api.nvim_get_hl(0, { name = group, link = false })
  return color.fg or fallback
end

local function apply_highlights()
  local normal_fg = resolve_fg("Normal", 0xD8DEE9)
  local inactive_fg = resolve_fg("Comment", 0x777777)

  local groups = {
    StatusLine            = { fg = normal_fg,   bg = "NONE" },
    StatusLineNC          = { fg = inactive_fg, bg = "NONE" },
    StlMode               = { fg = resolve_fg("Special",          normal_fg), bg = "NONE", bold = true },
    StlFile               = { fg = normal_fg,   bg = "NONE" },
    StlGit                = { fg = resolve_fg("String",           normal_fg), bg = "NONE" },
    StlProgress           = { fg = resolve_fg("DiagnosticInfo",   normal_fg), bg = "NONE" },
    StlLsp                = { fg = resolve_fg("Function",         normal_fg), bg = "NONE" },
    StlCursor             = { fg = resolve_fg("LineNr",           normal_fg), bg = "NONE" },
    StlCwd                = { fg = resolve_fg("Directory",        normal_fg), bg = "NONE" },
    StlDiagnosticError    = { fg = resolve_fg("DiagnosticError",  normal_fg), bg = "NONE" },
    StlDiagnosticWarning  = { fg = resolve_fg("DiagnosticWarn",   normal_fg), bg = "NONE" },
    StlDiagnosticHint     = { fg = resolve_fg("DiagnosticHint",   normal_fg), bg = "NONE" },
    StlDiagnosticInfo     = { fg = resolve_fg("DiagnosticInfo",   normal_fg), bg = "NONE" },
  }

  for name, opts in pairs(groups) do
    api.nvim_set_hl(0, name, opts)
  end
end

function M.render()
  local progress = vim.o.columns >= 120 and lsp_progress or ""

  return table.concat {
    "%#StlMode#",
    mode_text(),
    "%#StlFile#",
    file_text(),
    "%#StlGit#",
    git_text(),
    "%=",
    "%#StlProgress#",
    progress ~= "" and (" " .. progress .. " ") or "",
    "%=",
    diagnostics_text(),
    "%#StlLsp#",
    lsp_text(),
    "%#StlCursor# %l 行 %v 列 ",
    "%#StlCwd#",
    cwd_text(),
  }
end

function M.setup()
  vim.o.statusline = "%!v:lua.require('configs.statusline').render()"
  apply_highlights()

  local group = api.nvim_create_augroup("NativeStatusline", { clear = true })

  api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = apply_highlights,
  })

  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "NvThemeReload",
    callback = apply_highlights,
  })

  api.nvim_create_autocmd("LspProgress", {
    group = group,
    callback = update_lsp_progress,
  })

  api.nvim_create_autocmd({ "DiagnosticChanged", "LspAttach", "LspDetach", "DirChanged", "WinResized" }, {
    group = group,
    callback = function()
      pcall(vim.cmd, "redrawstatus")
    end,
  })

  api.nvim_create_autocmd("User", {
    group = group,
    pattern = "GitSignsUpdate",
    callback = function()
      pcall(vim.cmd, "redrawstatus")
    end,
  })
end

return M
