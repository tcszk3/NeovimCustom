local git_ns = vim.api.nvim_create_namespace("native_git_signs")

local function update_git_signs(bufnr)
  local file = vim.api.nvim_buf_get_name(bufnr)
  if file == "" or vim.bo[bufnr].buftype ~= "" then return end
  local dir = vim.fn.fnamemodify(file, ":h")

  vim.system({ "git", "-C", dir, "diff", "--no-color", "-U0", "HEAD", "--", file }, { text = true }, function(res)
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(bufnr) then return end
      vim.api.nvim_buf_clear_namespace(bufnr, git_ns, 0, -1)
      if res.code ~= 0 or not res.stdout then return end

      local line_count = vim.api.nvim_buf_line_count(bufnr)
      for line in res.stdout:gmatch("[^\r\n]+") do
        local _, old_c, new_s, new_c = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
        if new_s then
          old_c = old_c == "" and 1 or tonumber(old_c)
          new_s = tonumber(new_s)
          new_c = new_c == "" and 1 or tonumber(new_c)

          if new_c == 0 then
            local row = math.max(0, math.min(new_s - 1, line_count - 1))
            vim.api.nvim_buf_set_extmark(bufnr, git_ns, row, 0, {
              sign_text = "▁",
              sign_hl_group = "GitDelete",
              number_hl_group = "GitDelete",
              priority = 10,
            })
          else
            local hl = old_c == 0 and "GitAdd" or "GitChange"
            for l = new_s, new_s + new_c - 1 do
              if l >= 1 and l <= line_count then
                vim.api.nvim_buf_set_extmark(bufnr, git_ns, l - 1, 0, {
                  sign_text = "┃",
                  sign_hl_group = hl,
                  number_hl_group = hl,
                  priority = 10,
                })
              end
            end
          end
        end
      end
    end)
  end)
end

local function update_git_status(bufnr)
  local file = vim.api.nvim_buf_get_name(bufnr)
  if file == "" then return end
  local dir = vim.fn.fnamemodify(file, ":h")

  vim.system({ "git", "-C", dir, "status", "--porcelain", "--branch" }, { text = true }, function(res)
    if res.code ~= 0 or not res.stdout then
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(bufnr) then vim.b[bufnr].git_status = "" end
      end)
      return
    end

    local lines = vim.split(res.stdout, "\n", { trimempty = true })
    local branch = (lines[1] or ""):match("^## ([^.]+)") or "HEAD"
    local dirty = #lines > 1 and "*" or ""

    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(bufnr) then
        vim.b[bufnr].git_status = "  " .. branch .. dirty .. " "
      end
    end)
  end)
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
  callback = function(args)
    update_git_signs(args.buf)
    update_git_status(args.buf)
  end,
})
