local opt_local = vim.opt_local

vim.api.nvim_create_autocmd('FileType', {
  pattern  = { 'markdown', 'text' },
  callback = function()
    opt_local.wrap          = true
    opt_local.linebreak     = true
    opt_local.textwidth     = 0
    opt_local.showbreak     = '↪ '
    opt_local.conceallevel  = 2
    opt_local.concealcursor = 'nc'
  end,
})
