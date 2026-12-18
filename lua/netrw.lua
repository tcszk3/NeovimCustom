vim.g.netrw_keepdir = 0

local icons = require("icons")

local NETRW_WIDTH = 28
local PICK_KEYS   = "abcdefghijklmnopqrstuvwxyz"

vim.g.netrw_banner       = 0
vim.g.netrw_liststyle    = 3
vim.g.netrw_browse_split = 4
vim.g.netrw_altv         = 1
vim.g.netrw_winsize      = -NETRW_WIDTH

local netrw_ns = vim.api.nvim_create_namespace("Netrw")

local function is_pickable_window(win)
  if not vim.api.nvim_win_is_valid(win) then return false end
  if vim.api.nvim_win_get_config(win).relative ~= "" then return false end

  local buf = vim.api.nvim_win_get_buf(win)
  return vim.bo[buf].filetype ~= "netrw" and vim.bo[buf].buftype == ""
end

local function pickable_windows()
  local wins = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_pickable_window(win) then table.insert(wins, win) end
  end

  table.sort(wins, function(a, b)
    local apos = vim.api.nvim_win_get_position(a)
    local bpos = vim.api.nvim_win_get_position(b)
    if apos[1] == bpos[1] then return apos[2] < bpos[2] end
    return apos[1] < bpos[1]
  end)

  return wins
end

local function close_hint_windows(hints)
  for _, hint in ipairs(hints) do
    if vim.api.nvim_win_is_valid(hint.win) then
      pcall(vim.api.nvim_win_close, hint.win, true)
    end
    if vim.api.nvim_buf_is_valid(hint.buf) then
      pcall(vim.api.nvim_buf_delete, hint.buf, { force = true })
    end
  end
end

local function create_hint_window(target, key)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile  = false
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "[" .. key .. "]" })

  local height = vim.api.nvim_win_get_height(target)
  local ok, float = pcall(vim.api.nvim_open_win, buf, false, {
    relative   = "win",
    win        = target,
    row        = math.max(0, height - 1),
    col        = 0,
    width      = 3,
    height     = 1,
    style      = "minimal",
    focusable  = false,
    noautocmd  = true,
    zindex     = 60,
  })
  if not ok then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    return nil
  end

  vim.wo[float].winhl = "Normal:WindowPickHint"
  return {
    win = float,
    buf = buf,
  }
end

local function pick_target_window(wins)
  if #wins > #PICK_KEYS then
    vim.notify("Too many bufs", vim.log.levels.ERROR)
    return nil
  end

  local hints  = {}
  local by_key = {}

  for i, win in ipairs(wins) do
    local key  = PICK_KEYS:sub(i, i)
    local hint = create_hint_window(win, key)
    if hint then
      table.insert(hints, hint)
      by_key[key] = win
    end
  end

  if #hints == 0 then return nil end

  vim.cmd("redraw")

  local chosen = nil
  local ok = pcall(function()
    while true do
      local key = vim.fn.getcharstr()
      if key == "\27" or key == "\3" then return end

      chosen = by_key[key:lower()]
      if chosen then return end
    end
  end)

  close_hint_windows(hints)
  vim.cmd("redraw")

  if not ok then return nil end
  return chosen
end

local function enforce_netrw_width()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_is_valid(win) then
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == "netrw" then
        pcall(vim.api.nvim_win_set_width, win, NETRW_WIDTH)
      end
    end
  end
end

local function forward_netrw_open()
  local keys = vim.api.nvim_replace_termcodes("<Plug>NetrwLocalBrowseCheck", true, false, true)
  vim.api.nvim_feedkeys(keys, "m", false)
end

local function open_file_in_window(path, win)
  if not vim.api.nvim_win_is_valid(win) then return end

  local prev_win = vim.api.nvim_get_current_win()
  local ok, err = pcall(function()
    vim.api.nvim_set_current_win(win)
    vim.cmd("edit " .. vim.fn.fnameescape(path))
  end)

  if not ok then
    pcall(vim.api.nvim_set_current_win, prev_win)
    vim.notify("[netrw] " .. tostring(err), vim.log.levels.ERROR)
  end
end

local function restore_editor_window(win)
  vim.wo[win].number         = true
  vim.wo[win].relativenumber = true
  vim.wo[win].statuscolumn   = "%s%=%{v:relnum?v:relnum:v:lnum}  ▕ "
  vim.wo[win].signcolumn     = "yes"
  vim.wo[win].list           = true
  vim.wo[win].cursorline     = true
  vim.wo[win].fillchars      = vim.go.fillchars
  vim.wo[win].winfixwidth    = false
  vim.wo[win].winhighlight   = ""
  vim.wo[win].conceallevel   = 0
  vim.wo[win].concealcursor  = ""
  vim.wo[win].wrap           = false

  vim.api.nvim_win_call(win, function()
    vim.fn.clearmatches()
  end)
end

local function open_file_right_of_netrw(path, netrw_win)
  if vim.api.nvim_win_is_valid(netrw_win) then
    vim.api.nvim_set_current_win(netrw_win)
  end

  vim.cmd("rightbelow vsplit")
  local new_win = vim.api.nvim_get_current_win()
  restore_editor_window(new_win)

  local ok, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(path))
  if not ok then
    pcall(vim.api.nvim_win_close, new_win, true)
    vim.notify("[netrw] " .. tostring(err), vim.log.levels.ERROR)
    return
  end

  enforce_netrw_width()
end

local function render_netrw_icons(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].filetype ~= "netrw" then
    return
  end
  vim.api.nvim_buf_clear_namespace(bufnr, netrw_ns, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  for i, line in ipairs(lines) do
    local prefix, name = line:match("^([|%s]*)(.+)$")
    if name and name ~= "../" and name ~= "./" then
      local col = #prefix
      if name:sub(-1) == "/" then
        local next_line = lines[i + 1] or ""
        local next_prefix = next_line:match("^([|%s]*)") or ""
        local is_open = #next_prefix > #prefix

        local arrow = is_open and " " or " "
        local folder = is_open and " " or " "
        vim.api.nvim_buf_set_extmark(bufnr, netrw_ns, i - 1, col, {
          virt_text = { { arrow, "NetrwArrow" }, { folder, "NetrwFolder" } },
          virt_text_pos = "inline",
        })
      else
        local icon, hl = icons.get(name, "netrw")
        vim.api.nvim_buf_set_extmark(bufnr, netrw_ns, i - 1, col, {
          virt_text = { { "  " .. icon .. " ", hl } },
          virt_text_pos = "inline",
        })
      end
    end
  end
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "netrw",
  callback = function(args)
    -- 窗口外观
    vim.wo.number         = false
    vim.wo.relativenumber = false
    vim.wo.statuscolumn   = " "
    vim.wo.signcolumn     = "no"
    vim.wo.list           = false
    vim.wo.cursorline     = true
    vim.wo.fillchars      = "eob: ,vert: "
    vim.wo.winfixwidth    = true

    vim.wo.winhighlight = table.concat({
      "Normal:NetrwNormal",
      "NormalNC:NetrwNormal",
      "EndOfBuffer:NetrwNormal",
      "WinSeparator:NetrwNormal",
      "CursorLine:NetrwCursorLine",
      "Directory:NetrwFolder",
      "LineNr:NetrwNormal",
      "CursorLineNr:NetrwCursorLine",
      "SignColumn:NetrwNormal",
    }, ",")
    vim.api.nvim_win_set_width(0, NETRW_WIDTH)

    -- 隐藏 "|" 缩进符
    vim.wo.conceallevel  = 2
    vim.wo.concealcursor = "nvic"
    vim.fn.matchadd("Conceal", "|", 10, -1, { conceal = " " })

    -- 渲染图标
    render_netrw_icons(args.buf)

    -- 安全刷新：关闭再重开 Lexplore，并顺手清理它生成的幽灵 [No Name] buffer
    local function refresh_netrw()
      local dir = vim.b.netrw_curdir or vim.fn.getcwd()
      local before = {}
      for _, b in ipairs(vim.api.nvim_list_bufs()) do
        before[b] = true
      end

      vim.schedule(function()
        vim.cmd("silent! Lexplore")
        vim.cmd("silent! Lexplore " .. vim.fn.fnameescape(dir))

        for _, b in ipairs(vim.api.nvim_list_bufs()) do
          if not before[b]
            and vim.api.nvim_buf_is_valid(b)
            and vim.bo[b].buflisted
            and vim.bo[b].filetype ~= "netrw"
            and vim.api.nvim_buf_get_name(b) == ""
            and not vim.bo[b].modified
          then
            pcall(vim.api.nvim_buf_delete, b, { force = true })
          end
        end
      end)
    end

    -- 新建文件/文件夹（不顶掉当前 netrw 窗口）
    local function create_node()
      local dir = vim.b.netrw_curdir or vim.fn.getcwd()
      vim.ui.input({ prompt = "New (end with / for dir): " }, function(name)
        if not name or name == "" then return end
        local path = dir .. "/" .. name
        if name:sub(-1) == "/" then
          vim.fn.mkdir(path, "p")
        else
          vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
          local f = io.open(path, "a")
          if f then f:close() end
        end
        refresh_netrw()
      end)
    end

    -- 解析光标所在行的完整路径
    local function get_node_path()
      local dir = (vim.w.netrw_treetop or vim.b.netrw_curdir or vim.fn.getcwd())
        :gsub("\\", "/"):gsub("/$", "")
      local root_name = vim.fn.fnamemodify(dir, ":t")
      local row = vim.api.nvim_win_get_cursor(0)[1]
      local lines = vim.api.nvim_buf_get_lines(0, 0, row, false)

      local cur_line = lines[row] or ""
      local prefix, name = cur_line:match("^([|%s]*)(.+)$")
      if not name or name == "../" or name == "./" then return nil end

      local clean_name = name:gsub("[*@]$", "")
      local parts = { clean_name }
      local cur_indent = #prefix

      for i = row - 1, 1, -1 do
        local p, n = lines[i]:match("^([|%s]*)(.+)$")
        if n and n:sub(-1) == "/" and n ~= "../" and n ~= "./" then
          local indent = #p
          if indent < cur_indent then
            local folder = n:sub(1, -2)
            if not (indent == 0 and folder == root_name) then
              table.insert(parts, 1, folder)
            end
            cur_indent = indent
            if indent == 0 then break end
          end
        end
      end

      local rel = table.concat(parts, "/")
      return dir .. "/" .. rel, rel
    end

    -- 打开文件
    -- 目录交给 netrw
    -- 普通文件按当前可见分屏选择目标窗口
    local function open_entry()
      local full_path = get_node_path()
      if not full_path or vim.fn.isdirectory(full_path) == 1 then
        forward_netrw_open()
        return
      end

      local netrw_win = vim.api.nvim_get_current_win()
      local targets   = pickable_windows()

      if #targets == 0 then
        open_file_right_of_netrw(full_path, netrw_win)
        return
      end

      local target = targets[1]
      if #targets > 1 then
        target = pick_target_window(targets)
        if not target then return end
      end

      open_file_in_window(full_path, target)
      enforce_netrw_width()
    end

    -- 删除文件或文件夹
    local function delete_node()
      local full_path, rel = get_node_path()
      if not full_path then return end

      if vim.fn.confirm("Delete " .. rel .. " ?", "&Yes\n&No", 2) == 1 then
        if vim.fn.delete(full_path, "rf") == 0 then
          refresh_netrw()
        else
          vim.notify("Can not delete: " .. rel, vim.log.levels.ERROR)
        end
      end
    end

    -- 仿 NvChad (nvim-tree) 快捷键
    local bmap = function(lhs, rhs, remap)
      vim.keymap.set("n", lhs, rhs, { buffer = args.buf, remap = remap, silent = true })
    end

    local function apply_maps()
      -- 让 netrw 重新生成默认映射时跳过 <CR>，保留打开入口
      vim.keymap.set("n", "<Plug>NetrwPickOpen", "<Plug>NetrwLocalBrowseCheck", {
        buffer = args.buf,
        silent = true,
      })

      bmap("a",     create_node,     false) -- 新建文件/文件夹（末尾加 / 为文件夹）
      bmap("r",     "R",             true)  -- 重命名
    --  bmap("d",     "D",             true)  -- 删除
      bmap("d",     delete_node,     false) -- 删除文件/文件夹
      bmap("H",     "gh",            true)  -- 显隐隐藏文件
      bmap("l",     open_entry,      false) -- 打开文件 / 展开折叠
      bmap("o",     open_entry,      false) -- 同上
      bmap("<CR>",  open_entry,      false) -- 打开文件 / 展开折叠
      bmap("<Tab>", "<Nop>",         false) -- 绕过全局 buffer 切换
      bmap("h",     "-",             true)  -- 返回上一级目录
      bmap("R",     refresh_netrw,   false) -- 刷新文件树
      bmap("<C-v>", "v",             true)  -- 垂直分屏打开
      bmap("<C-x>", "o",             true)  -- 水平分屏打开
      bmap("q",     ":Lexplore<CR>", false) -- 关闭文件树
    end

    apply_maps()
    vim.schedule(apply_maps)

    vim.api.nvim_create_autocmd({ "TextChanged", "BufEnter" }, {
      buffer = args.buf,
      callback = function()
        render_netrw_icons(args.buf)
        apply_maps()
      end,
    })
  end,
})
