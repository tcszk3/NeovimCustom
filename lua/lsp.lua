local capabilities = vim.lsp.protocol.make_client_capabilities()
local mason_bin     = vim.fn.stdpath("data") .. "/mason/bin"
local mason_pkg     = vim.fn.stdpath("data") .. "\\mason\\packages\\lua-language-server"

local ok, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok then
  capabilities = cmp_lsp.default_capabilities(capabilities)
end

vim.lsp.config("*", {
  capabilities = capabilities,
})

-- 2. 诊断（报错/警告）显示样式
vim.diagnostic.config({
  virtual_text = { prefix = "●", spacing = 2 },
  severity_sort = true,
  float = { border = "none", source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = " ",
      [vim.diagnostic.severity.WARN]  = " ",
      [vim.diagnostic.severity.HINT]  = " ",
      [vim.diagnostic.severity.INFO]  = " ",
    },
  },
})

-- 3. LSP 挂载后的快捷键与 VSCode 风格自动悬浮提示
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local map = function(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
    end

    map("gd",         vim.lsp.buf.definition,     "跳转到定义")
    map("gD",         vim.lsp.buf.declaration,    "跳转到声明")
    map("gi",         vim.lsp.buf.implementation, "跳转到实现")
    map("gr",         vim.lsp.buf.references,     "查看所有引用")
    map("K",          function() vim.lsp.buf.hover({ border = "none", max_width = 80, max_height = 20 }) end, "悬浮文档")
    map("<leader>rn", vim.lsp.buf.rename,         "重命名符号")
    map("<leader>ca", vim.lsp.buf.code_action,    "代码修复/操作")
    map("<leader>f",  function() vim.lsp.buf.format({ async = true }) end, "格式化代码")
    map("<leader>d",  function() vim.diagnostic.open_float(nil, { border = "none" }) end, "查看当前行报错详情")
    map("[d",         function() vim.diagnostic.jump({ count = -1 }) end, "上一个报错")
    map("]d",         function() vim.diagnostic.jump({ count = 1 }) end,  "下一个报错")

    -- VSCode 风格：光标停顿自动弹出诊断或符号文档
    local hover_group = vim.api.nvim_create_augroup("LspAutoHover_" .. args.buf, { clear = true })
    vim.api.nvim_create_autocmd("CursorHold", {
      group = hover_group,
      buffer = args.buf,
      callback = function()
        -- 仅在普通模式且当前屏幕无浮窗时触发，防止弹窗重叠
        if vim.fn.mode() ~= "n" then return end
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          if vim.api.nvim_win_get_config(win).relative ~= "" then
            return
          end
        end

        -- 判断光标是否落在当前行的报错/警告范围内
        local row, col = unpack(vim.api.nvim_win_get_cursor(0))
        local diags = vim.diagnostic.get(args.buf, { lnum = row - 1 })
        local on_diag = false
        for _, d in ipairs(diags) do
          if col >= d.col and col <= (d.end_col or d.col) then
            on_diag = true
            break
          end
        end

        if on_diag then
          vim.diagnostic.open_float(nil, {
            focus = false,
            scope = "cursor",
            border = "none",
          })
        else
          vim.lsp.buf.hover({
            border = "none",
            silent = true,
            focus = false,
            max_width = 80,
            max_height = 20,
          })
        end
      end,
    })
  end,
})

-- 4. 各语言服务器定义（前提是系统 PATH 中已安装对应可执行文件）
vim.lsp.config("lua_ls", {
  cmd = {
    mason_pkg .. "/bin/lua-language-server.exe",
    "--logpath=" .. vim.fn.stdpath("cache") .. "/lua-language-server/log",
    "--metapath=" .. vim.fn.stdpath("cache") .. "/lua-language-server/meta",
  },
  filetypes = { "lua" },
  root_markers = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", ".git" },
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      diagnostics = { globals = { "vim" } },
      workspace = {
        library = { vim.env.VIMRUNTIME },
        checkThirdParty = false,
      },
    },
  },
})

vim.lsp.config("pyright", {
  cmd = { "pyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = { "pyproject.toml", "setup.py", "requirements.txt", ".git" },
})

vim.lsp.config("clangd", {
  cmd = { mason_bin .. "/clangd.cmd" },
  filetypes = { "c", "cpp", "objc", "objcpp" },
  root_markers = { "compile_commands.json", ".clangd", ".git" },
})

vim.lsp.config("ts_ls", {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_markers = { "package.json", "tsconfig.json", "jsconfig.json", ".git" },
})

-- 5. 启用语言服务器（装了哪个自动启用哪个；Java 由 nvim-jdtls 单独启动）
local enabled = {}
if vim.fn.filereadable(mason_bin .. "/lua-language-server.cmd") == 1 then
  table.insert(enabled, "lua_ls")
end
if vim.fn.executable("pyright-langserver") == 1 then
  table.insert(enabled, "pyright")
end
if vim.fn.filereadable(mason_bin .. "/clangd.cmd") == 1 then
  table.insert(enabled, "clangd")
end
if vim.fn.executable("typescript-language-server") == 1 then
  table.insert(enabled, "ts_ls")
end

vim.lsp.enable(enabled)

-- color renderer
vim.lsp.document_color.enable(true, nil, { style = "virtual" })
