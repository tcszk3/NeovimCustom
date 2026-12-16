vim.g.netrw_keepdir = 0

local icons = require("icons")

vim.g.netrw_banner       = 0
vim.g.netrw_liststyle    = 3
vim.g.netrw_browse_split = 4
vim.g.netrw_altv         = 1
vim.g.netrw_winsize      = -28

local netrw_ns = vim.api.nvim_create_namespace("nvchad_netrw")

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
    vim.api.nvim_win_set_width(0, 28)

    -- 隐藏 "|" 缩进符
    vim.wo.conceallevel  = 2
    vim.wo.concealcursor = "nvic"
    vim.fn.matchadd("Conceal", "|", 10, -1, { conceal = " " })

    -- 渲染图标
    render_netrw_icons(args.buf)
    vim.api.nvim_create_autocmd({ "TextChanged", "BufEnter" }, {
      buffer = args.buf,
      callback = function()
        render_netrw_icons(args.buf)
      end,
    })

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
      local dir = (vim.b.netrw_curdir or vim.fn.getcwd()):gsub("\\", "/"):gsub("/$", "")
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

    -- 删除文件或文件夹（支持非空目录）
    local function delete_node()
      local full_path, rel = get_node_path()
      if not full_path then return end

      if vim.fn.confirm("Delete " .. rel .. " ?", "&Yes\n&No", 2) == 1 then
        if vim.fn.delete(full_path, "rf") == 0 then
          refresh_netrw()
        else
          vim.notify("删除失败: " .. rel, vim.log.levels.ERROR)
        end
      end
    end

    -- 仿 NvChad (nvim-tree) 快捷键
    local bmap = function(lhs, rhs, remap)
      vim.keymap.set("n", lhs, rhs, { buffer = args.buf, remap = remap, silent = true })
    end

    bmap("a",     create_node,     false) -- 新建文件/文件夹（末尾加 / 为文件夹）
    bmap("r",     "R",             true)  -- 重命名
  --  bmap("d",     "D",             true)  -- 删除
    bmap("d",     delete_node,     false) -- 删除文件/文件夹
    bmap("H",     "gh",            true)  -- 显隐隐藏文件
    bmap("l",     "<CR>",          true)  -- 打开文件 / 展开折叠
    bmap("o",     "<CR>",          true)  -- 同上
    bmap("h",     "-",             true)  -- 返回上一级目录
    bmap("R",     refresh_netrw,   false) -- 刷新文件树
    bmap("<C-v>", "v",             true)  -- 垂直分屏打开
    bmap("<C-x>", "o",             true)  -- 水平分屏打开
    bmap("q",     ":Lexplore<CR>", false) -- 关闭文件树
  end,
})
