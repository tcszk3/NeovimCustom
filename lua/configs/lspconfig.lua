require("nvchad.configs.lspconfig").defaults()

local clang_bin = vim.fn.stdpath('data') .. '/mason/packages/clangd/clangd_23.1.0/bin/clangd.exe'
if vim.uv.fs_stat(clang_bin) == nil then 
  local matches = vim.fn.glob(
    vim.fn.stdpath('data') .. '/mason/packages/clangd/clangd_*/bin/clangd.exe', 
    false, 
    true
  )
  table.sort(matches)
  clang_bin = matches[#matches] or 'clangd'
end

vim.lsp.config('clangd', {
  cmd = {
    clang_bin,
    '--background-index',
    '--completion-style=detailed',
    '--header-insertion=never',
    
    -- for keil projects
    '--query-driver=D:/Keil_v5/ARM/ARMCLANG/bin/armclang.exe',
  },
  root_markers = { 'clangd', 'compile_commands.json', '.git' },
})

local servers = { "html", "cssls", "clangd" }
vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers 

