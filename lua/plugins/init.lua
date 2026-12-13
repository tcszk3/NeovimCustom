return {
  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },


  -- nvim-treesitter 回退到 master 分支
  -- Lazynvim 使用的是 branch main 的 nvim-treesitter，与 NvChad 的集成指定 branch 不一样
  -- 在进行 Java 类环境工作区的时候，打开 java 文件不会有正常的 highlight
  -- 需要等到 NvChad 升级到支持 branch main 之后，才可以去掉 branch/lazy/build 的覆盖
  -- 改成 require('nvim-treesitter').install{} + Filetype 内 vim.treesitter.start()
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",   
    lazy = false,        
    build = ":TSUpdate", 

    opts = {
      -- 首次启动会自动异步安装：
      -- java / groovy 是 Java 开发必需（groovy 给 build.gradle 用）
      ensure_installed = {
        "java", "groovy",
        "lua", "vim", "vimdoc",
        "markdown", "markdown_inline", "c",
      },
      highlight = { enable = true }, -- master 的自动高亮开关
      indent    = { enable = true },
    },

    config = function(_, opts)
      -- NvChad 原本在 nvchad.configs.treesitter 里加载这两份 base46 缓存；
      -- opts 被覆盖后它不会再执行，这里显式补上，否则 @capture 组缺失
      pcall(dofile, vim.g.base46_cache .. "syntax")
      pcall(dofile, vim.g.base46_cache .. "treesitter")

      -- master 分支的配置入口
      require("nvim-treesitter.configs").setup(opts)
    end,
  },
 


  {
    'mfussenegger/nvim-jdtls', lazy = false,
    config = function() require('configs.jdtls').setup() end,
  },
  { 'mfussenegger/nvim-dap', lazy = false },
  {
    'rcarriga/nvim-dap-ui', lazy = false, dependencies = { 'nvim-neotest/nvim-nio' },
    config = function()
      local dap, dapui = require 'dap', require 'dapui'
      dapui.setup {}
      dap.listeners.after.event_initialized['dapui']  = dapui.open
      dap.listeners.before.event_terminated['dapui']  = dapui.close
      dap.listeners.before.event_exited['dapui']      = dapui.close
    end,
  },
  { 'theHamsta/nvim-dap-virtual-text', lazy = false, opts = {} },
  
  -- 多光标
  {
    "jake-stewart/multicursor.nvim",
    branch = "1.0",
    lazy   = false,
    config = function()
      local mc = require "multicursor-nvim"
      mc.setup()
      local set = vim.keymap.set

      set({ "n", "x" }, "<C-d>",            function() mc.matchAddCursor(1) end)
      set({ "n", "x" }, "<leader>sa",       function() mc.matchAllAddCursors() end)
      set({ "n", "x" }, "<C-Down>",         function() mc.lineAddCursor(1) end)
      set({ "n", "x" }, "<C-Up>",           function() mc.lineAddCursor(-1) end)
      set({ "n", "x" }, "<C-q>",            mc.toggleCursor)
      set("n",          "<C-LeftMouse>",    mc.handleMouse)
      set("n",          "<C-LeftDrag>",     mc.handleMouseDrag)
      set("n",          "<C-LeftRelease>",  mc.handleMouseRelease)

      mc.addKeymapLayer(function(layerSet)
        layerSet({ "n", "x" }, "<Left>", mc.prevCursor)
        layerSet({ "n", "x" }, "<Right>", mc.nextCursor)
        layerSet({ "n", "x" }, "<C-x>", mc.deleteCursor)
        layerSet("n", "<Esc>", function()
          if not mc.cursorsEnabled() then mc.enableCursors()
          else   mc.clearCursors()   end
        end)
      end)

      local hl = vim.api.nvim_set_hl
      hl(0, "MultiCursorCursor",          { reverse = true })
      hl(0, "MultiCursorVisual",          { link    = "Visual" })
      hl(0, "MultiCursorSign",            { link    = "SignColumn" })
      hl(0, "MultiCursorMatchPreview",    { link    = "Search" })
      hl(0, "MultiCursorDisabledCursor",  { reverse = true })
      hl(0, "MultiCursorDisabledVisual",  { link    = "Visual" })
      hl(0, "MultiCursorDisabledSign",    { link    = "SignColumn" })
    end,
  },
  {
    'nvim-tree/nvim-tree.lua',
    opts = function(_, opts)
      opts.renderer             = opts.renderer or {}
      opts.renderer.group_empty = true

      opts.git                  = { enable = false }

      opts.filesystem_watchers  = {
        enable         = true,
        debounce_delay = 100,
        ignore_dirs    = function(path)
          local p = path:gsub('\\', '/')
          return p:match('/run/')       ~= nil
              or p:match('/run$')       ~= nil
              or p:match('/build/')     ~= nil
              or p:match('/build$')     ~= nil
              or p:match('/out/')       ~= nil
              or p:match('/%.gradle/')  ~= nil
              or p:match('/logs/')      ~= nil
        end,
      }
      return opts
    end,
  },

  -- 风味 VSCode 补全
  {
    'hrsh7th/nvim-cmp',
    opts = function(_, opts)
      local cmp = require 'cmp'

      -- only highlight navs
      local nav = { behavior = cmp.SelectBehavior.Select }

      opts.mapping = vim.tbl_deep_extend('force', opts.mapping or {}, {
        ['<C-Space>'] = cmp.mapping.complete(),
        ['<C-@>']     = cmp.mapping.complete(),

        -- tab -> reseive sugs.
        ['<Tab>']     = cmp.mapping(function(fallback)
          if cmp.visible() then
            cmp.confirm { select = true, behavior = cmp.ConfirmBehavior.Insert }
          elseif require('luasnip').expand_or_jump() then require('luasnip').expand_or_jump()
          else fallback() end
        end, { 'i', 's' } ),

        -- enter -> reseive sugs.
        ['<CR>']      = cmp.mapping.confirm { select = true, behavior = cmp.ConfirmBehavior.Insert },

        ['<Up>']      = cmp.mapping(function(fallback)
          if cmp.visible() then cmp.select_prev_item(nav) else fallback() end end, { 'i', 's' } ),
        ['<Down>']    = cmp.mapping(function(fallback)
          if cmp.visible() then cmp.select_next_item(nav) else fallback() end end, { 'i', 's' } ),

        ['<Esc>']     = cmp.mapping(function(fallback) 
          if cmp.visible() then cmp.close() else fallback() end end, { 'i', 's' } ),
      })
      return opts
    end,
  },{
    'MeanderingProgrammer/render-markdown.nvim', ft = { 'markdown' },
    opts = {
      heading     = { sign = false },
      code        = { sign = false },
      bullet      = { enabled = true },
      checkbox    = { enabled = true },
      link        = { enabled = true },
      indent      = { enabled = true },
      win_options = {
        conceallevel = { default = 2, rendered = 2 },
      },
    },
  },
  { 'nvzone/volt', lazy = true },
  { 'nvzone/menu', lazy = true },
}
