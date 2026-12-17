local api = vim.api
local uv = vim.uv or vim.loop
local icons = require("icons")

local M = {}

local PICKER_NS = api.nvim_create_namespace("find_picker")
local PROMPT = "> "
local NETRW_WIDTH = 28
local MAX_RECENT_TERMINALS = 30
local SCAN_BATCH = 300
local SCAN_PROGRESS_DELAY = 80
local FILTER_DELAY = 15
local PREVIEW_DELAY = 35

local IGNORE_DIRS = {
  [".git"]          = true,
  [".hg"]           = true,
  [".svn"]          = true,
  [".gradle"]       = true,
  [".idea"]         = true,
  [".vscode"]       = true,
  [".cache"]        = true,
  [".venv"]         = true,
  [".next"]         = true,
  [".nuxt"]         = true,
  ["node_modules"] = true,
  ["target"]       = true,
  ["build"]        = true,
  ["out"]          = true,
  ["dist"]         = true,
  ["coverage"]     = true,
  ["__pycache__"]  = true,
  ["venv"]         = true,
  ["vendor"]       = true,
}

local state
local terminal_meta = {}
local recent_terminals = {}
local recent_loaded = false
local terminal_dirty = false
local terminal_save_pending = false

local function set_highlights()
  api.nvim_set_hl(0, "FindNormal",      { link = "NormalFloat" })
  api.nvim_set_hl(0, "FindBorder",      { link = "FloatBorder" })
  api.nvim_set_hl(0, "FindTitle",       { link = "Directory" })
  api.nvim_set_hl(0, "FindPrompt",      { link = "Function" })
  api.nvim_set_hl(0, "FindPromptLine",  { link = "Visual" })
  api.nvim_set_hl(0, "FindSelection",   { link = "Visual" })
  api.nvim_set_hl(0, "FindMuted",       { link = "Comment" })
end

local function slash(path)
  return (path:gsub("\\", "/"))
end

local function join_path(root, rel)
  if root:sub(-1) == "/" then
    return root .. rel
  end
  return root .. "/" .. rel
end

local function normalize_dir(path)
  if not path or path == "" then
    path = vim.fn.getcwd()
  else
    path = vim.fn.expand(path)
  end

  local ok, normalized = pcall(vim.fs.normalize, path)
  return slash((ok and normalized) or path)
end

local function display_path(path)
  local ok, result = pcall(vim.fn.fnamemodify, path, ":~:.")
  return ok and result or path
end

local function strip_quotes(value)
  local quoted = value:match('^"(.*)"$')
  return quoted or value
end

local function base_name(path)
  local ok, result = pcall(vim.fn.fnamemodify, path, ":t")
  if ok and result and result ~= "" then return result end
  return path
end

local function truncate_display(text, width)
  if width <= 0 then return "" end
  if width <= 3 then return string.rep(".", width) end
  if vim.fn.strdisplaywidth(text) <= width then return text end

  local low, high = 0, vim.fn.strchars(text)
  while low < high do
    local mid = math.floor((low + high + 1) / 2)
    local part = vim.fn.strcharpart(text, 0, mid)
    if vim.fn.strdisplaywidth(part) <= width - 3 then
      low = mid
    else
      high = mid - 1
    end
  end
  return vim.fn.strcharpart(text, 0, low) .. "..."
end

local function clean_line(line)
  return line:gsub("\r$", ""):gsub("%z", " ")
end

local function read_file_lines(path, max_lines)
  max_lines = math.max(1, tonumber(max_lines) or 200)

  local ok, lines = pcall(vim.fn.readfile, path, "", max_lines)
  if not ok then
    ok, lines = pcall(vim.fn.readfile, path)
    if ok and type(lines) == "table" and #lines > max_lines then
      for i = #lines, max_lines + 1, -1 do
        lines[i] = nil
      end
    end
  end
  if not ok or type(lines) ~= "table" then return {} end

  for i, line in ipairs(lines) do
    lines[i] = clean_line(line)
  end
  return lines
end

local function read_buffer_lines(buf, max_lines, from_end)
  max_lines = math.max(1, tonumber(max_lines) or 200)
  if not api.nvim_buf_is_valid(buf) then return {} end

  if not api.nvim_buf_is_loaded(buf) then
    local path = api.nvim_buf_get_name(buf)
    if path ~= "" and vim.fn.filereadable(path) == 1 then
      return read_file_lines(path, max_lines)
    end
    return { "[unloaded buffer]" }
  end

  local count = api.nvim_buf_line_count(buf)
  if count == 0 then return {} end

  local first, last
  if from_end then
    first = math.max(0, count - max_lines)
    last  = -1
  else
    first = 0
    last  = math.min(count, max_lines)
  end

  local ok, lines = pcall(api.nvim_buf_get_lines, buf, first, last, false)
  if not ok or type(lines) ~= "table" then return {} end

  for i, line in ipairs(lines) do
    lines[i] = clean_line(line)
  end
  return lines
end

local function terminal_shell_name()
  local shell = vim.o.shell or "shell"
  return base_name(shell)
end

local function terminal_status(buf)
  if not api.nvim_buf_is_valid(buf) then return "finished" end

  local channel = vim.bo[buf].channel
  if type(channel) ~= "number" or channel <= 0 then return "finished" end

  local ok, result = pcall(vim.fn.jobwait, { channel }, 0)
  if ok and type(result) == "table" and result[1] == -1 then
    return "running"
  end
  return "finished"
end

local function terminal_cmd(value)
  value = strip_quotes(value or "")
  if value == "" then return terminal_shell_name() end

  if value:find("[/\\]") then
    local name = base_name(value)
    if name and name ~= "" then return name end
  end
  return value
end

local function terminal_buf_meta(buf)
  if terminal_meta[buf] then
    terminal_meta[buf].status = terminal_status(buf)
    return terminal_meta[buf]
  end

  local name = api.nvim_buf_get_name(buf)
  local cwd, cmd
  local rest = name:match("^term://(.+)$")
  if rest then
    rest = slash(rest)
    local dir, command = rest:match("^(.-)//%d+:(.*)$")
    if not dir then
      dir = rest:match("^(.-)//%d+$")
    end
    cwd = dir
    cmd = command
  end

  local meta = {
    buf    = buf,
    cwd    = normalize_dir(cwd),
    cmd    = terminal_cmd(cmd),
    status = terminal_status(buf),
  }
  terminal_meta[buf] = meta
  return meta
end

local function terminal_history_path()
  return join_path(vim.fn.stdpath("data"), "find_terminals.json")
end

local function load_terminal_history()
  if recent_loaded then return end
  recent_loaded = true

  local ok, lines = pcall(vim.fn.readfile, terminal_history_path())
  if not ok or type(lines) ~= "table" or #lines == 0 then return end

  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not decoded_ok or type(data) ~= "table" then return end

  local list = type(data.recent) == "table" and data.recent or data
  local seen = {}
  for _, entry in ipairs(list) do
    if type(entry) == "table" and type(entry.cwd) == "string" then
      local cwd = normalize_dir(entry.cwd)
      local cmd = type(entry.cmd) == "string" and entry.cmd or terminal_shell_name()
      local key = cwd:lower() .. "\0" .. cmd:lower()

      if not seen[key] and vim.fn.isdirectory(cwd) == 1 then
        seen[key] = true
        table.insert(recent_terminals, {
          cwd     = cwd,
          cmd     = cmd,
          updated = tonumber(entry.updated) or 0,
        })
      end
    end
  end

  table.sort(recent_terminals, function(a, b)
    return (a.updated or 0) > (b.updated or 0)
  end)
  while #recent_terminals > MAX_RECENT_TERMINALS do
    table.remove(recent_terminals)
  end
end

local function write_terminal_history()
  if not terminal_dirty then return end

  local payload = {
    version = 1,
    recent  = recent_terminals,
  }
  local ok, encoded = pcall(vim.json.encode, payload)
  if not ok then return end

  local written = pcall(vim.fn.writefile, { encoded }, terminal_history_path())
  if written then terminal_dirty = false end
end

local function schedule_terminal_history_save()
  terminal_dirty = true
  if terminal_save_pending then return end
  terminal_save_pending = true

  vim.defer_fn(function()
    terminal_save_pending = false
    write_terminal_history()
  end, 60)
end

local function remember_terminal(buf, cwd, cmd)
  if not api.nvim_buf_is_valid(buf) then return end
  load_terminal_history()

  local meta = terminal_meta[buf] or {
    buf    = buf,
    cwd    = normalize_dir(cwd),
    cmd    = terminal_cmd(cmd),
    status = terminal_status(buf),
  }
  meta.cwd = normalize_dir(cwd or meta.cwd)
  meta.cmd = terminal_cmd(cmd or meta.cmd)
  meta.status = terminal_status(buf)
  terminal_meta[buf] = meta

  for i, entry in ipairs(recent_terminals) do
    if entry.cwd:lower() == meta.cwd:lower() and entry.cmd:lower() == meta.cmd:lower() then
      table.remove(recent_terminals, i)
      break
    end
  end

  table.insert(recent_terminals, 1, {
    cwd     = meta.cwd,
    cmd     = meta.cmd,
    updated = os.time(),
  })
  while #recent_terminals > MAX_RECENT_TERMINALS do
    table.remove(recent_terminals)
  end

  schedule_terminal_history_save()
end

local function is_pickable_window(win)
  if not api.nvim_win_is_valid(win) then return false end
  if api.nvim_win_get_config(win).relative ~= "" then return false end

  local buf = api.nvim_win_get_buf(win)
  if not api.nvim_buf_is_valid(buf) then return false end

  return vim.bo[buf].filetype ~= "netrw" and vim.bo[buf].buftype == ""
end

local function pickable_windows()
  local wins = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if is_pickable_window(win) then
      table.insert(wins, win)
    end
  end

  table.sort(wins, function(a, b)
    local apos = api.nvim_win_get_position(a)
    local bpos = api.nvim_win_get_position(b)
    if apos[1] == bpos[1] then return apos[2] < bpos[2] end
    return apos[1] < bpos[1]
  end)
  return wins
end

local function find_netrw_window()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_is_valid(win) then
      local buf = api.nvim_win_get_buf(win)
      if api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "netrw" then
        return win
      end
    end
  end
end

local function find_window_for_buf(buf)
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).relative == ""
      and api.nvim_win_get_buf(win) == buf
    then
      return win
    end
  end
end

local function enforce_netrw_width()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_is_valid(win) then
      local buf = api.nvim_win_get_buf(win)
      if api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "netrw" then
        pcall(api.nvim_win_set_width, win, NETRW_WIDTH)
      end
    end
  end
end

local function restore_editor_window(win)
  local option_names = {
    "number",
    "relativenumber",
    "statuscolumn",
    "signcolumn",
    "list",
    "cursorline",
    "fillchars",
    "wrap",
    "conceallevel",
    "concealcursor",
  }

  for _, name in ipairs(option_names) do
    local ok, value = pcall(function() return vim.o[name] end)
    if ok then
      pcall(api.nvim_set_option_value, name, value, { win = win })
    end
  end

  pcall(api.nvim_set_option_value, "winfixwidth", false, { win = win })
  pcall(api.nvim_set_option_value, "winhighlight", "", { win = win })
  pcall(api.nvim_win_call, win, function()
    vim.fn.clearmatches()
  end)
end

local function create_editor_window(base_win, mode)
  if base_win and api.nvim_win_is_valid(base_win) then
    api.nvim_set_current_win(base_win)
  end

  vim.cmd(mode == "vsplit" and "rightbelow vsplit" or "rightbelow split")
  local win = api.nvim_get_current_win()
  restore_editor_window(win)
  enforce_netrw_width()
  return win
end

local function choose_target_window(origin_win, mode)
  if mode == "vsplit" or mode == "split" then
    local base = origin_win
    if not base or not api.nvim_win_is_valid(base)
      or api.nvim_win_get_config(base).relative ~= ""
    then
      base = pickable_windows()[1] or find_netrw_window() or api.nvim_get_current_win()
    end
    return create_editor_window(base, mode)
  end

  if origin_win and is_pickable_window(origin_win) then
    return origin_win
  end

  local wins = pickable_windows()
  if #wins > 0 then return wins[1] end

  local netrw_win = find_netrw_window()
  if netrw_win then
    return create_editor_window(netrw_win, "vsplit")
  end

  return create_editor_window(api.nvim_get_current_win(), "vsplit")
end

local function open_path(path, mode, origin_win)
  local win = choose_target_window(origin_win, mode)
  api.nvim_set_current_win(win)

  local ok, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(path))
  if not ok then
    vim.notify("[find] " .. tostring(err), vim.log.levels.ERROR)
  end
  enforce_netrw_width()
end

local function open_existing_buffer(buf, mode, origin_win)
  if mode == "edit" then
    local visible = find_window_for_buf(buf)
    if visible then
      api.nvim_set_current_win(visible)
      return visible
    end
  end

  local win = choose_target_window(origin_win, mode)
  api.nvim_set_current_win(win)
  api.nvim_win_set_buf(win, buf)
  return win
end

local function open_recent_terminal(cwd, mode, origin_win)
  local win = choose_target_window(origin_win, mode)
  api.nvim_set_current_win(win)

  local ok, err = pcall(function()
    local buf = api.nvim_create_buf(true, false)
    api.nvim_win_set_buf(win, buf)
    api.nvim_win_call(win, function()
      vim.cmd("lcd " .. vim.fn.fnameescape(cwd))
      vim.fn.termopen({ vim.o.shell }, { cwd = cwd })
    end)
  end)

  if not ok then
    vim.notify("[find] " .. tostring(err), vim.log.levels.ERROR)
    return
  end

  enforce_netrw_width()
  vim.cmd("startinsert")
end

local function close_picker()
  local current = state
  if not current then return nil end

  state = nil
  current.closed = true
  pcall(vim.cmd, "stopinsert")

  if current.preview_win and api.nvim_win_is_valid(current.preview_win) then
    pcall(api.nvim_win_close, current.preview_win, true)
  end
  if current.win and api.nvim_win_is_valid(current.win) then
    pcall(api.nvim_win_close, current.win, true)
  end
  if current.preview_buf and api.nvim_buf_is_valid(current.preview_buf) then
    pcall(api.nvim_buf_delete, current.preview_buf, { force = true })
  end
  if current.buf and api.nvim_buf_is_valid(current.buf) then
    pcall(api.nvim_buf_delete, current.buf, { force = true })
  end

  if current.origin_win and api.nvim_win_is_valid(current.origin_win) then
    pcall(api.nvim_set_current_win, current.origin_win)
  end
  return current
end

local function activate_item(item, mode)
  if not item then return end

  local previous = close_picker()
  local origin_win = previous and previous.origin_win
  if not origin_win or not api.nvim_win_is_valid(origin_win) then
    origin_win = api.nvim_get_current_win()
  end

  if item.buf and api.nvim_buf_is_valid(item.buf) then
    local win = open_existing_buffer(item.buf, mode, origin_win)
    if win and api.nvim_buf_is_valid(item.buf)
      and vim.bo[item.buf].buftype == "terminal"
      and terminal_status(item.buf) == "running"
    then
      vim.cmd("startinsert")
    end
    return
  end

  if item.recent and item.cwd then
    open_recent_terminal(item.cwd, mode, origin_win)
    return
  end

  if item.path then
    open_path(item.path, mode, origin_win)
  end
end

local function preview_body(item, max_lines)
  if not item then return {} end

  if item.preview then
    local ok, lines = pcall(item.preview, max_lines)
    if ok and type(lines) == "table" then return lines end
    return {}
  end

  if item.path then
    return read_file_lines(item.path, max_lines)
  end

  if item.buf then
    return read_buffer_lines(item.buf, max_lines, false)
  end

  return {}
end

local function update_preview(current)
  if state ~= current or current.closed then return end
  if not current.preview_win or not api.nvim_win_is_valid(current.preview_win) then return end
  if not current.preview_buf or not api.nvim_buf_is_valid(current.preview_buf) then return end

  local item = current.filtered[current.selected]
  local header
  if item then
    header = "  " .. (item.label or "")
    if item.detail and item.detail ~= "" then
      header = header .. "  " .. item.detail
    end
  else
    header = "  No selection"
  end
  header = truncate_display(header:gsub("[\r\n]", " "), current.preview_width or current.width)

  local max_body = math.max(1, current.height - 1)
  local body = preview_body(item, max_body)
  local lines = { header }
  for i = 1, math.min(#body, max_body) do
    lines[#lines + 1] = body[i]
  end
  if #lines == 1 then
    lines[2] = "  (empty or unavailable)"
  end

  vim.bo[current.preview_buf].modifiable = true
  pcall(api.nvim_buf_set_lines, current.preview_buf, 0, -1, false, lines)
  vim.bo[current.preview_buf].modifiable = false

  api.nvim_buf_clear_namespace(current.preview_buf, PICKER_NS, 0, -1)
  pcall(api.nvim_buf_set_extmark, current.preview_buf, PICKER_NS, 0, 0, {
    line_hl_group = "FindMuted",
    priority      = 10,
  })
end

local function schedule_preview(current)
  if state ~= current or current.closed then return end
  current.preview_token = (current.preview_token or 0) + 1
  local token = current.preview_token

  vim.defer_fn(function()
    if state ~= current or current.closed or token ~= current.preview_token then return end
    update_preview(current)
  end, PREVIEW_DELAY)
end

local function update_filter(current)
  local items = current.items or {}
  local query = current.query or ""

  if query == "" then
    current.filtered = {}
    for i, item in ipairs(items) do
      current.filtered[i] = item
    end
  else
    local keys = {}
    local grouped = {}
    for _, item in ipairs(items) do
      local key = item.search or item.label or ""
      key = key:gsub("[\r\n]", " ")
      if not grouped[key] then
        grouped[key] = {}
        table.insert(keys, key)
      end
      table.insert(grouped[key], item)
    end

    local ok, matched = pcall(vim.fn.matchfuzzy, keys, query)
    local filtered = {}
    if ok and type(matched) == "table" then
      for _, key in ipairs(matched) do
        for _, item in ipairs(grouped[key] or {}) do
          filtered[#filtered + 1] = item
        end
      end
    end
    current.filtered = filtered
  end

  local total = #current.filtered
  if total == 0 then
    current.selected = 1
    current.scroll = 0
  else
    current.selected = math.max(1, math.min(current.selected or 1, total))
  end
end

local function make_row(item, selected)
  local indicator = selected and "> " or "  "
  local icon = item.icon or ""
  local label = (item.label or ""):gsub("[\r\n]", " ")
  local detail = (item.detail or ""):gsub("[\r\n]", " ")

  local text = indicator .. icon .. " " .. label
  local detail_col
  if detail ~= "" then
    detail_col = #text + 2
    text = text .. "  " .. detail
  end

  return text, item.icon_hl or "FindNormal", detail_col
end

local function render(current)
  if state ~= current or current.closed then return end
  if not api.nvim_buf_is_valid(current.buf) then return end

  local total = #current.filtered
  local max_scroll = math.max(0, total - current.capacity)
  if current.scroll > max_scroll then current.scroll = max_scroll end
  if total > 0 then
    if current.selected <= current.scroll then
      current.scroll = current.selected - 1
    elseif current.selected > current.scroll + current.capacity then
      current.scroll = current.selected - current.capacity
    end
  end

  local lines = {}
  local metas = {}
  for row = 1, current.capacity do
    local index = current.scroll + row
    local item = current.filtered[index]

    if item then
      local selected = index == current.selected
      local text, icon_hl, detail_col = make_row(item, selected)
      lines[row] = text
      metas[#metas + 1] = {
        line        = row,
        selected    = selected,
        icon_hl     = icon_hl,
        detail_col  = detail_col,
        detail_end  = #text,
        icon_end    = 2 + #(item.icon or ""),
      }
    elseif row == 1 then
      if current.loading then
        lines[row] = "  Scanning... " .. tostring(current.scan_count or 0) .. " files"
      elseif current.query ~= "" then
        lines[row] = "  No matches"
      elseif #current.items == 0 then
        lines[row] = "  No items"
      else
        lines[row] = ""
      end
    else
      lines[row] = ""
    end
  end

  local count_text
  if current.loading then
    count_text = string.format("%d found, scanning...", current.scan_count or #current.items)
  else
    count_text = string.format("%d / %d results", total, #current.items)
  end
  local footer = "  " .. count_text
    .. "  <C-n/C-p> move  <CR> open  <C-v> vsplit  <C-x> split  <Esc> close"
  lines[#lines + 1] = truncate_display(footer, current.width)

  current.rendering = true
  local ok = pcall(api.nvim_buf_set_lines, current.buf, 1, -1, false, lines)
  current.rendering = false
  if not ok then return end

  api.nvim_buf_clear_namespace(current.buf, PICKER_NS, 0, -1)

  for _, meta in ipairs(metas) do
    if meta.selected then
      pcall(api.nvim_buf_set_extmark, current.buf, PICKER_NS, meta.line, 0, {
        line_hl_group = "FindSelection",
        priority      = 10,
      })
      pcall(api.nvim_buf_set_extmark, current.buf, PICKER_NS, meta.line, 0, {
        end_col   = 2,
        hl_group  = "FindPrompt",
        priority  = 30,
      })
    end

    if meta.icon_end > 2 then
      pcall(api.nvim_buf_set_extmark, current.buf, PICKER_NS, meta.line, 2, {
        end_col  = meta.icon_end,
        hl_group = meta.icon_hl,
        priority = 30,
      })
    end

    if meta.detail_col and meta.detail_end > meta.detail_col then
      pcall(api.nvim_buf_set_extmark, current.buf, PICKER_NS, meta.line, meta.detail_col, {
        end_col  = meta.detail_end,
        hl_group = "FindMuted",
        priority = 30,
      })
    end
  end

  local footer_line = current.capacity + 1
  pcall(api.nvim_buf_set_extmark, current.buf, PICKER_NS, footer_line, 0, {
    line_hl_group = "FindMuted",
    priority      = 10,
  })

  local selected_item = current.filtered[current.selected]
  if selected_item ~= current.previewed_item then
    current.previewed_item = selected_item
    schedule_preview(current)
  end
end

local function schedule_filter(current, immediate)
  if state ~= current or current.closed then return end
  current.filter_token = (current.filter_token or 0) + 1
  local token = current.filter_token

  local function run()
    if state ~= current or current.closed or token ~= current.filter_token then return end
    update_filter(current)
    render(current)
  end

  if immediate then
    run()
  else
    vim.defer_fn(run, FILTER_DELAY)
  end
end

local function normalize_prompt(line)
  line = line or ""
  local query
  if line:sub(1, #PROMPT) == PROMPT then
    query = line:sub(#PROMPT + 1)
  else
    query = line:gsub("^>[ ]?", "")
  end
  query = query:gsub("[\r\n]", " ")
  return PROMPT .. query, query
end

local function set_query(current, query)
  query = (query or ""):gsub("[\r\n]", " ")
  current.query = query
  current.filter_token = (current.filter_token or 0) + 1
  local line = PROMPT .. query
  current.prompt_line = line

  if api.nvim_buf_is_valid(current.buf) then
    current.rendering = true
    pcall(api.nvim_buf_set_lines, current.buf, 0, 1, false, { line })
    current.rendering = false
  end
  if api.nvim_win_is_valid(current.win) then
    pcall(api.nvim_win_set_cursor, current.win, { 1, #line })
  end
end

local function on_prompt_changed(current)
  if state ~= current or current.closed or current.rendering then return end
  if not api.nvim_buf_is_valid(current.buf) then return end

  local line = api.nvim_buf_get_lines(current.buf, 0, 1, false)[1] or ""
  if line == current.prompt_line then return end

  local normalized, query = normalize_prompt(line)
  current.prompt_line = normalized

  if normalized ~= line then
    current.rendering = true
    pcall(api.nvim_buf_set_lines, current.buf, 0, 1, false, { normalized })
    current.rendering = false
    if api.nvim_win_is_valid(current.win) then
      pcall(api.nvim_win_set_cursor, current.win, { 1, #normalized })
    end
  end

  current.query = query
  current.selected = 1
  current.scroll = 0
  schedule_filter(current, false)
end

local function move_selection(current, delta)
  local total = #current.filtered
  if total == 0 then return end

  current.selected = ((current.selected - 1 + delta) % total) + 1
  render(current)
end

local function open_selected(current, mode)
  local item = current.filtered[current.selected]
  if not item then return end
  activate_item(item, mode)
end

local function map_picker(buf, modes, lhs, callback, desc)
  vim.keymap.set(modes, lhs, callback, {
    buffer = buf,
    silent = true,
    nowait = true,
    desc   = desc,
  })
end

local function install_picker_maps(current)
  local buf = current.buf
  local function move(delta) return function() move_selection(current, delta) end end
  local function open(mode) return function() open_selected(current, mode) end end

  map_picker(buf, { "i", "n" }, "<Esc>",    function() close_picker() end, "Close finder")
  map_picker(buf, { "i", "n" }, "<C-c>",    function() close_picker() end, "Close finder")
  map_picker(buf, { "i", "n" }, "<CR>",     open("edit"),              "Open entry")
  map_picker(buf, { "i", "n" }, "<C-v>",    open("vsplit"),            "Open in vertical split")
  map_picker(buf, { "i", "n" }, "<C-x>",    open("split"),             "Open in horizontal split")
  map_picker(buf, { "i", "n" }, "<C-n>",    move(1),                   "Next entry")
  map_picker(buf, { "i", "n" }, "<C-p>",    move(-1),                  "Previous entry")
  map_picker(buf, { "i", "n" }, "<Down>",   move(1),                   "Next entry")
  map_picker(buf, { "i", "n" }, "<Up>",     move(-1),                  "Previous entry")
  map_picker(buf, { "i", "n" }, "<Tab>",    move(1),                   "Next entry")
  map_picker(buf, { "i", "n" }, "<S-Tab>",  move(-1),                  "Previous entry")
  map_picker(buf, { "i", "n" }, "<C-u>",    function()
    set_query(current, "")
    update_filter(current)
    render(current)
  end, "Clear query")
  map_picker(buf, "n", "j",                 move(1),                   "Next entry")
  map_picker(buf, "n", "k",                 move(-1),                  "Previous entry")
  map_picker(buf, "n", "q",                 function() close_picker() end, "Close finder")
end

local function open_picker(source)
  close_picker()

  local columns = vim.o.columns
  local lines_count = vim.o.lines
  local with_preview = source.preview ~= false and columns >= 110 and lines_count >= 16

  local available = math.max(8, math.min(columns - 2, 164))
  local height = math.max(3, math.min(26, lines_count - 6))
  local main_width
  local preview_width = 0
  local total_outer
  local gap = with_preview and 2 or 0

  if with_preview then
    local main_outer = math.floor((available - gap) * 0.44)
    local preview_outer = available - gap - main_outer
    main_width = math.max(1, main_outer - 2)
    preview_width = math.max(1, preview_outer - 2)
    total_outer = main_width + preview_width + gap + 4
  else
    local outer = math.min(available, 106)
    main_width = math.max(1, outer - 2)
    total_outer = main_width + 2
  end

  local start_col = math.max(0, math.floor((columns - total_outer) / 2))
  local row = math.max(0, math.floor((lines_count - height - 2) / 2))

  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].modifiable = true
  vim.bo[buf].undolevels = -1
  api.nvim_buf_set_lines(buf, 0, -1, false, { PROMPT })

  local current = {
    source         = source,
    title          = source.title or "Find",
    origin_win     = api.nvim_get_current_win(),
    origin_buf     = api.nvim_get_current_buf(),
    buf            = buf,
    width          = main_width,
    preview_width  = preview_width,
    height         = height,
    capacity       = math.max(1, height - 2),
    items          = source.items or {},
    filtered       = {},
    query          = "",
    prompt_line    = PROMPT,
    selected       = 1,
    scroll         = 0,
    loading        = source.async ~= nil,
    scan_count     = 0,
    closed         = false,
    rendering      = false,
    filter_token   = 0,
    preview_token  = 0,
  }

  state = current

  local open_ok, win_or_err = pcall(api.nvim_open_win, buf, true, {
    relative   = "editor",
    row        = row,
    col        = start_col,
    width      = main_width,
    height     = height,
    style      = "minimal",
    border     = "solid",
    title      = " " .. current.title .. " ",
    title_pos  = "center",
    zindex     = 50,
    noautocmd  = true,
  })
  if not open_ok then
    state = nil
    pcall(api.nvim_buf_delete, buf, { force = true })
    vim.notify("[find] " .. tostring(win_or_err), vim.log.levels.ERROR)
    return
  end
  current.win = win_or_err

  api.nvim_set_option_value("number", false, { win = current.win })
  api.nvim_set_option_value("relativenumber", false, { win = current.win })
  api.nvim_set_option_value("signcolumn", "no", { win = current.win })
  api.nvim_set_option_value("statuscolumn", "", { win = current.win })
  api.nvim_set_option_value("foldcolumn", "0", { win = current.win })
  api.nvim_set_option_value("list", false, { win = current.win })
  api.nvim_set_option_value("wrap", false, { win = current.win })
  api.nvim_set_option_value("cursorline", true, { win = current.win })
  api.nvim_set_option_value("cursorlineopt", "line", { win = current.win })
  api.nvim_set_option_value("scrolloff", 0, { win = current.win })
  api.nvim_set_option_value("fillchars", "eob: ", { win = current.win })
  api.nvim_set_option_value("winhighlight", table.concat({
    "Normal:FindNormal",
    "NormalFloat:FindNormal",
    "FloatBorder:FindBorder",
    "FloatTitle:FindTitle",
    "CursorLine:FindPromptLine",
    "EndOfBuffer:FindNormal",
  }, ","), { win = current.win })

  if with_preview then
    local preview_buf = api.nvim_create_buf(false, true)
    vim.bo[preview_buf].bufhidden = "wipe"
    vim.bo[preview_buf].swapfile = false
    vim.bo[preview_buf].buftype = "nofile"
    vim.bo[preview_buf].modifiable = false
    vim.bo[preview_buf].undolevels = -1

    local preview_col = start_col + main_width + 4
    local preview_ok, preview_win = pcall(api.nvim_open_win, preview_buf, false, {
      relative  = "editor",
      row       = row,
      col       = preview_col,
      width     = preview_width,
      height    = height,
      style     = "minimal",
      border    = "solid",
      title     = " Preview ",
      title_pos = "center",
      zindex    = 49,
      focusable = false,
      noautocmd = true,
    })
    if preview_ok then
      current.preview_buf = preview_buf
      current.preview_win = preview_win
      api.nvim_set_option_value("number", false, { win = preview_win })
      api.nvim_set_option_value("relativenumber", false, { win = preview_win })
      api.nvim_set_option_value("signcolumn", "no", { win = preview_win })
      api.nvim_set_option_value("statuscolumn", "", { win = preview_win })
      api.nvim_set_option_value("foldcolumn", "0", { win = preview_win })
      api.nvim_set_option_value("list", false, { win = preview_win })
      api.nvim_set_option_value("wrap", false, { win = preview_win })
      api.nvim_set_option_value("cursorline", false, { win = preview_win })
      api.nvim_set_option_value("fillchars", "eob: ", { win = preview_win })
      api.nvim_set_option_value("winhighlight", table.concat({
        "Normal:FindNormal",
        "NormalFloat:FindNormal",
        "FloatBorder:FindBorder",
        "FloatTitle:FindTitle",
        "EndOfBuffer:FindNormal",
      }, ","), { win = preview_win })
    else
      pcall(api.nvim_buf_delete, preview_buf, { force = true })
    end
  end

  install_picker_maps(current)

  api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    buffer   = buf,
    callback = function() on_prompt_changed(current) end,
  })

  update_filter(current)
  render(current)

  api.nvim_win_set_cursor(current.win, { 1, #PROMPT })
  vim.cmd("startinsert!")

  if source.async then
    local function cancelled()
      return state ~= current or current.closed
    end
    local function done(items)
      if cancelled() then return end
      current.items = items or {}
      current.loading = false
      current.selected = 1
      current.scroll = 0
      current.previewed_item = nil
      update_filter(current)
      render(current)
    end
    local last_progress = 0
    local function progress(count)
      if cancelled() then return end
      current.scan_count = count
      local now = uv.now()
      if now - last_progress >= SCAN_PROGRESS_DELAY then
        last_progress = now
        render(current)
      end
    end

    local ok, err = pcall(source.async, done, cancelled, progress)
    if not ok then
      current.loading = false
      render(current)
      vim.notify("[find] " .. tostring(err), vim.log.levels.ERROR)
    end
  end
end

local function scan_files(root, done, cancelled, progress)
  root = normalize_dir(root)
  local queue = { { abs = root, rel = "" } }
  local queue_index = 1
  local handle
  local current_dir
  local results = {}

  local function finish()
    table.sort(results, function(a, b)
      local al, bl = a:lower(), b:lower()
      if al == bl then return a < b end
      return al < bl
    end)
    done(results)
  end

  local function step()
    if cancelled and cancelled() then return end

    local budget = SCAN_BATCH
    while budget > 0 do
      if not handle then
        if queue_index > #queue then
          finish()
          return
        end

        current_dir = queue[queue_index]
        queue_index = queue_index + 1
        local ok, scanned = pcall(uv.fs_scandir, current_dir.abs)
        if ok and scanned then
          handle = scanned
        end
      else
        local ok, name, kind = pcall(uv.fs_scandir_next, handle)
        if not ok or not name then
          handle = nil
        else
          budget = budget - 1
          local rel = current_dir.rel == "" and name or (current_dir.rel .. "/" .. name)
          local abs = join_path(current_dir.abs, name)
          local lower_name = name:lower()

          if kind == "directory" then
            if not IGNORE_DIRS[lower_name] then
              queue[#queue + 1] = { abs = abs, rel = rel }
            end
          elseif kind == "file" then
            results[#results + 1] = rel
          elseif kind == "link" then
            local stat_ok, stat = pcall(uv.fs_stat, abs)
            if stat_ok and stat and stat.type == "file" then
              results[#results + 1] = rel
            end
          elseif kind == "unknown" then
            local stat_ok, stat = pcall(uv.fs_stat, abs)
            if stat_ok and stat then
              if stat.type == "directory" then
                if not IGNORE_DIRS[lower_name] then
                  queue[#queue + 1] = { abs = abs, rel = rel }
                end
              elseif stat.type == "file" then
                results[#results + 1] = rel
              end
            end
          end
        end
      end
    end

    if progress then progress(#results) end
    vim.schedule(step)
  end

  vim.schedule(step)
end

local function make_file_item(root, rel, label)
  local path = join_path(root, rel)
  local name = base_name(rel)
  local icon, icon_hl = icons.get(name, "find")
  label = label or rel

  return {
    label    = label,
    search   = label:lower(),
    icon     = icon,
    icon_hl  = icon_hl,
    path     = path,
    preview  = function(max_lines) return read_file_lines(path, max_lines) end,
  }
end

local function make_path_item(path, label)
  local label_text = label or display_path(path)
  local icon, icon_hl = icons.get(base_name(path), "find")

  return {
    label    = label_text,
    search   = label_text:lower(),
    icon     = icon,
    icon_hl  = icon_hl,
    path     = path,
    preview  = function(max_lines) return read_file_lines(path, max_lines) end,
  }
end

function M.find_files()
  local root = normalize_dir(vim.fn.getcwd())

  open_picker({
    title = "Find Files",
    async = function(done, cancelled, progress)
      scan_files(root, function(files)
        if cancelled and cancelled() then return end
        local items = {}
        for i, rel in ipairs(files) do
          items[i] = make_file_item(root, rel)
        end
        done(items)
      end, cancelled, progress)
    end,
  })
end

function M.old_files()
  local items = {}
  local seen = {}

  for _, raw in ipairs(vim.v.oldfiles or {}) do
    if type(raw) == "string" and raw ~= "" then
      local path = normalize_dir(raw)
      local key = path:lower()
      if not seen[key] and vim.fn.filereadable(path) == 1 then
        seen[key] = true
        items[#items + 1] = make_path_item(path, display_path(path))
      end
    end
  end

  open_picker({
    title = "Old Files",
    items = items,
  })
end

function M.buffers()
  local items = {}
  local current_buf = api.nvim_get_current_buf()

  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype ~= "find_picker" then
      local name = api.nvim_buf_get_name(buf)
      local buftype = vim.bo[buf].buftype
      local label
      local icon, icon_hl

      if buftype == "terminal" then
        local meta = terminal_buf_meta(buf)
        label = meta.cmd .. "  " .. display_path(meta.cwd)
        icon, icon_hl = icons.get("terminal", "find")
      elseif name ~= "" then
        local normalized = normalize_dir(name)
        label = display_path(normalized)
        icon, icon_hl = icons.get(base_name(normalized), "find")
      else
        label = "[No Name]"
        icon, icon_hl = icons.get("buffer", "find")
      end

      local tags = {}
      if buf == current_buf then tags[#tags + 1] = "current" end
      if vim.bo[buf].modified then tags[#tags + 1] = "modified" end
      if buftype == "terminal" then tags[#tags + 1] = "terminal" end
      if buftype == "nofile" and name == "" then tags[#tags + 1] = "scratch" end
      if not vim.bo[buf].buflisted then tags[#tags + 1] = "unlisted" end
      if not api.nvim_buf_is_loaded(buf) then tags[#tags + 1] = "unloaded" end

      local detail = #tags > 0 and ("[" .. table.concat(tags, ", ") .. "]") or ""
      items[#items + 1] = {
        label    = label,
        search   = (label .. " " .. detail):lower(),
        detail   = detail,
        icon     = icon,
        icon_hl  = icon_hl,
        buf      = buf,
        preview  = function(max_lines)
          return read_buffer_lines(buf, max_lines, buftype == "terminal")
        end,
      }
    end
  end

  open_picker({
    title = "Buffers",
    items = items,
  })
end

function M.terminals()
  load_terminal_history()

  local active = {}
  local seen = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "terminal" then
      local meta = terminal_buf_meta(buf)
      local label = meta.cmd .. "  " .. display_path(meta.cwd)
      local status = meta.status
      local key = meta.cwd:lower() .. "\0" .. meta.cmd:lower()
      seen[key] = true
      local icon, icon_hl = icons.get("terminal", "find")

      active[#active + 1] = {
        label      = label,
        search     = (label .. " " .. status):lower(),
        detail     = "[" .. status .. "] #" .. buf,
        icon       = icon,
        icon_hl    = icon_hl,
        buf        = buf,
        status     = status,
        preview    = function(max_lines)
          return read_buffer_lines(buf, max_lines, true)
        end,
      }
    end
  end

  table.sort(active, function(a, b)
    local ar = a.status == "running" and 0 or 1
    local br = b.status == "running" and 0 or 1
    if ar == br then return a.buf < b.buf end
    return ar < br
  end)

  local items = active
  for _, entry in ipairs(recent_terminals) do
    local record = entry
    local key = record.cwd:lower() .. "\0" .. record.cmd:lower()
    if not seen[key] and vim.fn.isdirectory(entry.cwd) == 1 then
      seen[key] = true
      local label = record.cmd .. "  " .. display_path(record.cwd)
      local icon, icon_hl = icons.get("terminal", "find")
      items[#items + 1] = {
        label    = label,
        search   = (label .. " recent"):lower(),
        detail   = "[recent]",
        icon     = icon,
        icon_hl  = icon_hl,
        cwd      = record.cwd,
        cmd      = record.cmd,
        recent   = true,
        preview  = function()
          return {
            "Recent terminal",
            "cwd: " .. record.cwd,
            "cmd: " .. record.cmd,
          }
        end,
      }
    end
  end

  open_picker({
    title = "Terminals",
    items = items,
  })
end

M.close = close_picker

set_highlights()
load_terminal_history()

local terminal_group = api.nvim_create_augroup("FindTerminalHistory", { clear = true })

api.nvim_create_autocmd("TermOpen", {
  group = terminal_group,
  callback = function(args)
    local cwd = normalize_dir(vim.fn.getcwd())
    vim.schedule(function()
      if not api.nvim_buf_is_valid(args.buf) or vim.bo[args.buf].buftype ~= "terminal" then
        return
      end
      terminal_meta[args.buf] = nil
      local meta = terminal_buf_meta(args.buf)
      if meta.cwd == "" then
        meta.cwd = cwd
      end
      remember_terminal(args.buf, meta.cwd, meta.cmd)
    end)
  end,
})

api.nvim_create_autocmd("TermClose", {
  group = terminal_group,
  callback = function(args)
    if not api.nvim_buf_is_valid(args.buf) then return end
    local meta = terminal_buf_meta(args.buf)
    meta.status = "finished"
    remember_terminal(args.buf, meta.cwd, meta.cmd)
  end,
})

api.nvim_create_autocmd("VimLeavePre", {
  group = terminal_group,
  callback = function()
    write_terminal_history()
  end,
})

vim.keymap.set("n", "<leader>ff", M.find_files, {
  silent = true,
  desc   = "Find files",
})
vim.keymap.set("n", "<leader>fo", M.old_files, {
  silent = true,
  desc   = "Old files",
})
vim.keymap.set("n", "<leader>fb", M.buffers, {
  silent = true,
  desc   = "Buffers",
})
vim.keymap.set("n", "<leader>pt", M.terminals, {
  silent = true,
  desc   = "Terminals",
})

return M
