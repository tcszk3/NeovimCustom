require "nvchad.options"

-- define
local o     = vim.o
local opt   = vim.opt
local g     = vim.g
local key   = vim.keymap
local fn    = vim.fn

-- 编辑使用
opt.clipboard         = 'unnamedplus'  -- 使用系统剪贴板
opt.mouse             = 'a'            -- 使用鼠标
opt.mousescroll       = 'ver:3,hor:6'
opt.hlsearch          = false

-- swap settings
opt.swapfile          = false

-- 编辑体验
opt.autoread          = true
opt.writebackup       = false

-- 界面用
opt.cursorline        = true
opt.number            = true
opt.relativenumber    = true
opt.numberwidth       = 6
opt.tabstop           = 2
opt.shiftwidth        = 2
opt.expandtab         = true
opt.winborder         = ''
opt.smartindent       = true
opt.linebreak         = false
opt.wrap              = false

opt.cmdheight         = 0
vim.opt.laststatus    = 3
vim.opt.showmode      = false

-- cmd / shell
opt.showcmd           = true
opt.shell             = 'pwsh'

-- markdown settings
vim.api.nvim_create_autocmd('FileType', {
  pattern  = { 'markdown', 'text' },
  callback = function()
    vim.opt_local.wrap       = true
    vim.opt_local.linebreak  = true
    vim.opt_local.textwidth  = 0
    vim.opt_local.showbreak  = '↪ '

    vim.opt_local.conceallevel  = 2                 -- 隐藏符号表示内容
    vim.opt_local.concealcursor = 'nc'              -- 插入模式保留内容
  end,
})

vim.treesitter.query.set("markdown", "injections", [=[
  (fenced_code_block
    (info_string
      (language) @injection.language)
    (code_fence_content) @injection.content)

  ((html_block) @injection.content
    (#set! injection.language "html")
    (#set! injection.combined)
    (#set! injection.include-children))

  ((minus_metadata) @injection.content
    (#set! injection.language "yaml")
    (#offset! @injection.content 1 0 -1 0)
    (#set! injection.include-children))

  ((plus_metadata) @injection.content
    (#set! injection.language "toml")
    (#offset! @injection.content 1 0 -1 0)
    (#set! injection.include-children))

  ([
    (inline)
    (pipe_table_cell)
  ] @injection.content
    (#set! injection.language "markdown_inline"))
  ]=])

-- chinese i18n

vim.o.encoding           = "utf-8"
vim.o.fileencoding       = "utf-8"

-- 慎用
-- vim.o.ambiwidth          = "double"

vim.o.langmenu           = "zh_CN.UTF-8"

vim.opt.fileencodings    = { "ucs-bom", "utf-8", "gb18030", "gbk", "cp936", "latin1" }
vim.opt.helplang         = { "cn", "en" }

