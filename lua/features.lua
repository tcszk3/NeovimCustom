-- win border
vim.o.winborder = 'shadow'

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
