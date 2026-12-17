-- no plugin neovim config
-- by tcszk3 2026.12.16

require('options')     -- main settings
require('theme').setup() -- onenord colorscheme + UI overrides
-- require('dashboard')
require('autopairs')   -- autopairs settings
require('completion')  -- completion
require('keymaps')     -- key mappings
require('find')        -- find picker (like telescope.nvim)
require('tabline')     -- tabufline settings
require('statusline')  -- statusline settings
require('netrw')       -- filetree settings
require('git')         -- git status settings
require('multicursor') -- multicursor settings
require('markdown')
require('lsp')

-- for plugin install
require('config.lazy')
