local options = {
  formatters_by_ft = {
    lua    = { "stylua" },
    css    = { "prettier" },
    html   = { "prettier" },

    c      = { "clang-format" },
    cpp    = { "clang-format" },
  },

  -- format_on_save = {
  --   -- These options will be passed to conform.format()
  --   timeout_ms = 500,
  --   lsp_fallback = true,
  -- },
  
  formatters = {
    ["clang-format"] = { command = "D:/Keil_v5/ARM/ARMCLANG/bin/clang-format.exe", },
  },
}

return options
