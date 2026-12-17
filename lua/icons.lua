local M = {}

local default_colors = {
  blue    = "#81A1C1",
  cyan    = "#88C0D0",
  yellow  = "#EBCB8B",
  orange  = "#D08770",
  green   = "#A3BE8C",
  red     = "#BF616A",
  purple  = "#B48EAD",
  gray    = "#646A76",
  white   = "#E5E9F0",
  default = "#C8D0E0",
}

local default_bgs = {
  netrw     = "#222730",
  tab_act   = "NONE",
  tab_inact = "NONE",
  find      = "NONE",
}

local function set_highlights(colors, bgs)
  for ctx, bg in pairs(bgs) do
    for name, fg in pairs(colors) do
      vim.api.nvim_set_hl(0, "Icon_" .. ctx .. "_" .. name, { fg = fg, bg = bg })
    end
  end
end

function M.setup(colors, bgs)
  set_highlights(colors or default_colors, bgs or default_bgs)
end

M.setup()

local filename_icons = {
  [".gitignore"]          = { "", "orange" },
  [".gitattributes"]      = { "", "orange" },
  [".gitmodules"]         = { "", "orange" },
  [".env"]                = { "", "yellow" },
  [".env.local"]          = { "", "yellow" },
  [".editorconfig"]       = { "", "white" },
  ["dockerfile"]          = { "󰡨", "blue" },
  ["docker-compose.yml"]  = { "󰡨", "blue" },
  ["docker-compose.yaml"] = { "󰡨", "blue" },
  ["makefile"]            = { "", "orange" },
  ["cmakelists.txt"]      = { "", "blue" },
  ["license"]             = { "󰿃", "yellow" },
  ["license.md"]          = { "󰿃", "yellow" },
  ["license.txt"]         = { "󰿃", "yellow" },
  ["readme.md"]           = { "󰍔", "cyan" },
  ["package.json"]        = { "", "green" },
  ["package-lock.json"]   = { "", "red" },
  ["cargo.toml"]          = { "", "orange" },
  ["cargo.lock"]          = { "", "gray" },
  ["go.mod"]              = { "", "cyan" },
  ["go.sum"]              = { "", "gray" },
  ["terminal"]            = { "", "green" },
  ["buffer"]              = { "󰈚", "default" },
}

local ext_icons = {
  lua = { "", "blue" },   py = { "", "yellow" },  js = { "", "yellow" },
  mjs = { "", "yellow" }, cjs = { "", "yellow" }, ts = { "", "blue" },
  jsx = { "", "cyan" },   tsx = { "", "cyan" },   c = { "", "blue" },
  h = { "", "purple" },   cpp = { "", "blue" },   cc = { "", "blue" },
  cxx = { "", "blue" },   hpp = { "", "purple" }, rs = { "", "orange" },
  go = { "", "cyan" },    java = { "", "red" },   kt = { "", "purple" },
  cs = { "󰌛", "green" },   rb = { "", "red" },     php = { "", "purple" },
  swift = { "", "orange" }, dart = { "", "cyan" }, zig = { "", "yellow" },
  vim = { "", "green" },  sql = { "", "yellow" }, sh = { "", "green" },
  bash = { "", "green" }, zsh = { "", "green" },  fish = { "", "green" },
  ps1 = { "󰨊", "blue" },   bat = { "", "green" },  cmd = { "", "green" },
  html = { "", "orange" }, htm = { "", "orange" }, css = { "", "blue" },
  scss = { "", "purple" }, sass = { "", "purple" }, less = { "", "blue" },
  vue = { "", "green" },  svelte = { "", "orange" }, astro = { "", "orange" },
  xml = { "󰗀", "orange" }, svg = { "󰜡", "yellow" }, json = { "", "yellow" },
  jsonc = { "", "yellow" }, yaml = { "", "purple" }, yml = { "", "purple" },
  toml = { "", "orange" }, ini = { "", "gray" },  conf = { "", "gray" },
  cfg = { "", "gray" },   env = { "", "yellow" }, csv = { "", "green" },
  lock = { "", "gray" },  nix = { "", "cyan" },   md = { "󰍔", "white" },
  markdown = { "󰍔", "white" }, txt = { "󰈙", "white" }, log = { "", "gray" },
  pdf = { "", "red" },    doc = { "󰈬", "blue" },   docx = { "󰈬", "blue" },
  tex = { "", "green" },  org = { "", "cyan" },   png = { "󰋩", "purple" },
  jpg = { "󰋩", "purple" }, jpeg = { "󰋩", "purple" }, gif = { "󰋩", "purple" },
  webp = { "󰋩", "purple" }, ico = { "󰋩", "yellow" }, mp3 = { "󰝚", "cyan" },
  wav = { "󰝚", "cyan" },   flac = { "󰝚", "cyan" },  mp4 = { "󰕧", "orange" },
  mkv = { "󰕧", "orange" }, webm = { "󰕧", "orange" }, zip = { "", "yellow" },
  tar = { "", "yellow" }, gz = { "", "yellow" },  xz = { "", "yellow" },
  ["7z"] = { "", "yellow" }, rar = { "", "yellow" }, exe = { "", "red" },
  dll = { "", "gray" },   so = { "", "gray" },    bin = { "", "gray" },
  wasm = { "", "purple" }, ttf = { "", "white" }, otf = { "", "white" },
  woff = { "", "white" }, woff2 = { "", "white" }, db = { "", "yellow" },
  sqlite = { "", "yellow" },
}

-- ctx: "netrw" | "tab_act" | "tab_inact"
function M.get(name, ctx)
  local clean = name:gsub("[*@]$", ""):lower()
  local item = filename_icons[clean]
  if not item then
    local ext = clean:match("%.([^%.]+)$")
    item = ext and ext_icons[ext]
  end
  local icon  = item and item[1] or "󰈚"
  local color = item and item[2] or "default"
  return icon, "Icon_" .. (ctx or "netrw") .. "_" .. color
end

return M
