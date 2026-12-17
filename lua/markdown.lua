local opt_local = vim.opt_local

local highlights = {
  markdownH1            = { bold = true },
  markdownH2            = { bold = true },
  markdownH3            = { bold = true },
  markdownH4            = { bold = true },
  markdownH5            = { bold = true },
  markdownH6            = { bold = true },
  markdownBold          = { bold = true },
  markdownItalic        = { italic = true },
  markdownCode          = { italic = true },
  markdownCodeBlock     = { italic = true },
  markdownLinkText      = { underline = true },
  markdownListMarker    = { bold = true },
  markdownRule          = { bold = true },
}

for group, opts in pairs(highlights) do
  vim.api.nvim_set_hl(0, group, opts)
end

vim.api.nvim_create_autocmd('FileType', {
  pattern  = { 'markdown', 'text' },
  callback = function()
    vim.bo.syntax = 'markdown'

    opt_local.wrap          = true
    opt_local.linebreak     = true
    opt_local.textwidth     = 0
    opt_local.showbreak     = '↪ '
    opt_local.conceallevel  = 2
    opt_local.concealcursor = 'nc'
  end,
})
