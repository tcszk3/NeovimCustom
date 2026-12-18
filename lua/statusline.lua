local mode_names = {
  n       = 'NORMAL',
  i       = 'INSERT',
  v       = 'VISUAL',
  V       = 'V-LINE',
  ['\22'] = 'V-BLOCK',
  c       = 'COMMAND',
  R       = 'REPLACE',
  t       = 'TERMINAL',
}

function _G.SimpleStatusLine()
  local m   = mode_names[vim.fn.mode()] or vim.fn.mode()
  local ft  = vim.bo.filetype ~= '' and vim.bo.filetype or ' '
  local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding or vim.o.encoding

  return table.concat({
    " ", m, " ",
    vim.b.git_status or '',
    "%f",
    "%m%r",
    "%= | ",
    ft, " | ",
    enc, " | ",
    "(%l:%c) ",
    " %p%% ",
  })
end


vim.opt.statusline = '%!v:lua.SimpleStatusLine()'
