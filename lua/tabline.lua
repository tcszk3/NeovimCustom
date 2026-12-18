local opt = vim.opt
local icons = require("icons")

function _G.CustomTabufLine()
  local s = ""

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].filetype == "netrw" then
      local w = vim.api.nvim_win_get_width(win)
      s = "%#NetrwNormal#" .. string.rep(" ", w + 1)
      break
    end
  end

  local current_buf = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted then
      local name = vim.api.nvim_buf_get_name(buf)
      name = name ~= "" and vim.fn.fnamemodify(name, ":t") or "[No Name]"
      local is_cur = (buf == current_buf)
      local is_mod = vim.bo[buf].modified
      local icon, icon_hl = icons.get(name, is_cur and "tab_act" or "tab_inact")

      if is_cur then
        local mod = is_mod and "%#TabModActive# ●" or ""
        s = s .. "%#TabActiveBar#▎%#TabActive# %#" .. icon_hl .. "#" .. icon .. "%#TabActive# " .. name .. mod .. "  "
      else
        local mod = is_mod and "%#TabModInact# ●" or ""
        s = s .. "%#TabInactive#  %#" .. icon_hl .. "#" .. icon .. "%#TabInactive# " .. name .. mod .. "  "
      end
    end
  end
  return s .. "%#TabFill#"
end
opt.tabline = '%!v:lua.CustomTabufLine()'
