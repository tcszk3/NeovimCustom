local map = vim.keymap.set

-- netrw open
map('n', '<leader>e', ':Lexplore<CR>',  { silent = true })

-- tab / shift + tab => next buf / previous buf
map('n', '<S-Tab>',   ':bprevious<CR>', { silent = true })
map('n', '<Tab>',     ':bnext<CR>',     { silent = true })

-- space x => close buf
map('n', '<leader>x', ':bdelete<CR>',   { silent = true })

-- ctrl + s => save 
map('n', '<C-s>',     ':w<CR>',         { silent = true })

-- ; => :
map('n', ';',         ':',              { silent = true })

-- delete word
map('i', '<C-S-BS>',  '<C-W>')

-- alt + 方向键切换 buf
map('n', '<A-Left>',  '<C-w>h')
map('n', '<A-Down>',  '<C-w>j')
map('n', '<A-Up>',    '<C-w>k')
map('n', '<A-Right>', '<C-w>l')

-- turn t mode to n mode
map('t', '<C-z>',     '<C-\\><C-n>')

-- for tabufline
vim.keymap.set("n", "<leader>x", function()
  local cur = vim.api.nvim_get_current_buf()
  -- 防止误关 netrw 或未保存的文件
  if vim.bo[cur].filetype == "netrw" then return end
  if vim.bo[cur].modified then
    vim.notify("Please save this file. Run [:w]", vim.log.levels.WARN)
    return
  end

  -- 找一个其他的已列出 buffer 顶替当前窗口
  local listed = vim.tbl_filter(function(b)
    return b ~= cur and vim.bo[b].buflisted
  end, vim.api.nvim_list_bufs())

  if #listed > 0 then
    vim.api.nvim_win_set_buf(0, listed[1])
  else
    vim.cmd("enew") -- 最后一个标签时开个空白页占位，不破坏分屏和文件树
  end

  vim.api.nvim_buf_delete(cur, { force = false })
end, { silent = true, desc = "Close this buf" })

-- for terminal
local function open_term(cmd)
  if vim.bo.filetype == "netrw" then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype ~= "netrw" then
        vim.api.nvim_set_current_win(win)
        break
      end
    end
  end
  vim.cmd(cmd)
  vim.cmd("startinsert")
end

vim.keymap.set("n", "<leader>h", function()
  open_term("belowright 12split | term")
end, { silent = true, desc = "底部终端" })

vim.keymap.set("n", "<leader>v", function()
  open_term("belowright 40vsplit | term")
end, { silent = true, desc = "右侧终端" })

vim.keymap.set("t", "<C-q>", "<C-\\><C-n>", { silent = true })

-- 界面修改
vim.api.nvim_create_autocmd("TermOpen", {
  callback = function()
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.statuscolumn = ""
    vim.wo.signcolumn = "no"
  end,
})
