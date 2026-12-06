-- This file needs to have same structure as nvconfig.lua 
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :( 

---@type ChadrcConfig

-- modified by tcszk3, date 2026/11/18

local M = {}

M.base46 = {
	theme         = "onenord",
  theme_toggle  = { "onenord", "onenord_light" },
  -- transparency  = true,

  -- integrations
  integrations  = { 'render-markdown' },
  
  -- highlight override
	hl_override = {

    -- all
	  Comment      = { italic = true },
	  ["@comment"] = { italic = true },
	},
}

M.ui = {
  cmp = {
    lspkind_text    = true,
    style           = 'default',
    format_colors   = { lsp = true, },
  },

  telescope = { style = 'bordered' },

  statusline = {
    enabled         = true,
    separator_style = "round" 
  },
}

M.nvdash = {
  load_on_startup = true,
  header = {
    "                                ..           ",
    "                            .++++:::.        ",
    "                          .++++++:::::::.    ",
    "                        :++++++++:::::::::   ",
    "                      :++++++++++:::::::::   ",
    "     .::.           +++++++++++++:::::::::   ",
    "   .++++++:       +++++++++++++ .:::::::::   ",
    "   :+++++++++. .++++++++++++.   .:::::::::   ",
    "     :+++++++++++++++++++:      .:::::::::   ",
    "       .+++++++++++++++.        .:::::::::   ",
    "         ++++++++++++.          .:::::::::   ",
    "       +++++++++++++++++        .:::::::::   ",
    "    .+++++++++++++++++++++:     .:::::::::   ",
    "   +++++++++:   :++++++++++++.  .:::::::::   ",
    "    :+++++        .++++++++++++:::::::::::   ",
    "      ..            .++++++++++++:::::::::   ",
    "                       ++++++++++:::::::::   ",
    "                         :+++++++:::::::::   ",
    "                           :+++++::::::      ",
    "                             .+++::.         ",
    "                                             ",
    "            Powered By  eovim              ",
    "                                             ",
  },

  buttons = {
    { txt = "  寻找文件...",         keys = "f", cmd = "Telescope find_files" },
    { txt = "  最近打开的文件...",   keys = "r", cmd = "Telescope oldfiles" },
    { txt = "󰈭  寻找键名",            keys = "w", cmd = "Telescope live_grep" },
    { txt = "󱥚  主题...",             keys = "t", cmd = ":lua require('nvchad.themes').open()" },
    { txt = "  键盘映射设置...",     keys = "m", cmd = "NvCheatsheet" },

    { txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },

    {
      txt = function()
        local stats = require("lazy").stats()
        local ms    = math.floor(stats.startuptime) .. " ms"
        return "  加载了 " .. stats.loaded .. "/" .. stats.count .. " 个插件, 用时 " .. ms
      end,
      hl      = "NvDashFooter",
      no_gap  = true,
      content = "fit",
    },

    { txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
  },
}

M.term = {
  base46_colors = true,
  winopts       = { number = false },
  sizes         = { sp = 0.3, vsp = 0.2, ['bo sp'] = 0.3, ['bo vsp'] = 0.2 },
  float = {
    relative  = 'editor',
    row       = 0.1,
    col       = 0.1,
    width     = 0.4,
    height    = 0.4,
    border    = 'rounded',
  },
}

M.cheatsheet = {
  theme           = 'grid',
  excluded_groups = { 'terminal (t)', 'autopairs', 'Nvim', 'Opens' },
}

return M
