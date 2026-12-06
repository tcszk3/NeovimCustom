
local M = {}

-- 部分代码使用 Claude 进行配置，遵循个人此前开发习惯。
-- 路径等信息在 pubilc 版本内请自行配置

-- 固定路径
local JDTLS   = ' '         -- for lsp
local JAVA21  = ' '         -- for jdtls
local JDK8    = ' '         -- for debug & build

-- 工程根目录存在 .nvim-java.json 时，用其中的 runtime / import 设置覆盖默认值。
-- 这样同一个 jdtls 配置可以同时服务：
local function load_project_profile(root)
  local path = root .. '/.nvim-java.json'
  if vim.fn.filereadable(path) == 0 then
    return nil
  end

  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok or type(lines) ~= 'table' then
    vim.notify('[jdtls] 无法读取 ' .. path, vim.log.levels.WARN)
    return nil
  end

  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, '\n'))
  if not decoded_ok or type(data) ~= 'table' then
    vim.notify('[jdtls] 无法解析 ' .. path .. ': ' .. tostring(data), vim.log.levels.WARN)
    return nil
  end

  return data
end

local function launcher_jar(root)
  -- 注意：glob 的第三个参数为 true 才返回列表；
  -- 只传两个参数返回字符串，[1] 会得到 nil
  return vim.fn.glob((root or JDTLS) .. '/plugins/org.eclipse.equinox.launcher_*.jar', false, true)[1]
end

local function data_dir(project)
  local dir = vim.fn.stdpath 'cache' .. '/jdtls/' .. project
  vim.fn.mkdir(dir, 'p')
  return dir
end

local function build_cmd(project, profile)
  local profile_jdtls = profile and profile.jdtls or {}
  local root = profile_jdtls.root or JDTLS
  local java = profile_jdtls.java or JAVA21

  return {
    java,
    "-Declipse.application=org.eclipse.jdt.ls.core.id1",
    "-Dosgi.bundles.defaultStartLevel=4",
    "-Declipse.product=org.eclipse.jdt.ls.core.product",
    "-Dosgi.checkConfiguration=true",
    "-Dosgi.sharedConfiguration.area=" .. root .. "/config_win",
    "-Dosgi.sharedConfiguration.area.readOnly=true",
    "-Dosgi.configuration.cascaded=true",
    "-Dlog.level=WARN",
    "-Xms512m", "-Xmx3G", -- for minecraft runClinet / Server
    "--add-modules=ALL-SYSTEM",
    "--add-opens", "java.base/java.util=ALL-UNNAMED",
    "--add-opens", "java.base/java.lang=ALL-UNNAMED",
    "-jar", launcher_jar(root),
    "-data", data_dir(project),
  }
end

-- DAP 所需的 Java 插件 jar（由 mason 安装）
-- nvim-jdtls 通过 init_options.bundles 把这些 jar 交给 jdtls；
-- LSP 本身不依赖它们，只有 DAP 需要：
--   :MasonInstall java-debug-adapter java-test
local function dap_bundles()
  local base = vim.fn.stdpath 'data' .. '/mason/packages'
  local bundles = {}

  -- java-debug-adapter：Java 的 DAP adapter（断点 / 单步 / 变量）
  -- 注意：vim.fn.glob() 的参数是 (pattern, nosuf, list)，第三个为 true 才返回表
  local debug_jar = vim.fn.glob(
    base .. '/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar',
    false,
    true
  )[1]
  if debug_jar then table.insert(bundles, debug_jar) end

  -- java-test -> JUnit support
  vim.list_extend(bundles, vim.fn.glob(base .. '/java-test/extension/server/*.jar', false, true))

  -- 没装 mason 包时返回空表
  return bundles
end

-- jdtls default settings
local base_settings = {
  java = {
    configuration ={
      updateBuildConfiguration = "disabled",
      runtimes = {
        { name = 'JavaSE-1.8', path = JDK8, default = true },
      },
    },
    import = {
      gradle  = { enabled = false },
      maven   = { enabled = false },
    },
    compile       = { nullAnalysis = { mode = 'disabled' } },
    signatureHelp = { enabled = true },
    completion    = { maxResults = 60, guessMethodArguments = 'insert' },
    format        = { enabled = true },
    -- jdtls 1.53 支持的键，默认全部关闭
    inlayHints = {
      parameterNames = { enabled = 'all' },  -- 'none' | 'literals' | 'all'
      parameterTypes = { enabled = true },
      variableTypes  = { enabled = true },
    },
  },
}

-- 按工程根目录的 .nvim-java.json 生成该工程的 settings。
-- e.g.：
--   {
--     "runtime": { 
--       "name": "JavaSE-21",
--       "path": "C:/Program Files/Zulu/zulu-21",
--       "default": true
--     },
--     "import": { "gradle": false, "maven": false },
--     "updateBuildConfiguration": "disabled"
--   }

local function settings_for(profile)
  local s = vim.deepcopy(base_settings)
  if not profile then
    return s
  end

  if type(profile.runtime) == 'table'
      and type(profile.runtime.name) == 'string'
      and type(profile.runtime.path) == 'string' then
    s.java.configuration.runtimes = { profile.runtime }
  end

  if type(profile.import) == 'table' then
    s.java.import.gradle = { enabled = profile.import.gradle == true }
    s.java.import.maven  = { enabled = profile.import.maven  == true }
  end

  if type(profile.updateBuildConfiguration) == 'string' then
    s.java.configuration.updateBuildConfiguration = profile.updateBuildConfiguration
  end

  return s
end

-- key mappings
local dap_ready = false

local function on_attach(client, bufnr)
  local jdtls = require 'jdtls'
  local map   = function(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = 'Java: ' .. desc })
  end

  map('n', '<leader>jo', jdtls.organize_imports, 'organize imports')
  map('n', '<leader>jv', jdtls.extract_variable, 'extract variable')
  map('n', '<leader>jc', jdtls.extract_constant, 'extract constant')
  map('n', '<leader>jm', '<Esc><Cmd>lua require("jdtls").extract_method(true)<CR>', 'extract method')
  map('n', '<leader>jf', function() vim.lsp.buf.format { async = true } end, 'format file (jdtls)')

  -- inlay hints（参数名 / 参数类型 / 变量类型）
  -- 注意：jdtls 是动态注册 textDocument/inlayHint
  -- client.server_capabilities.inlayHintProvider 做判断，直接 enable 即可。
  vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })

  map('n', '<leader>jh', function()
    vim.lsp.inlay_hint.enable(
      not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }),
      { bufnr = bufnr }
    )
  end, 'toggle inlay hints')

  -- nvim-dap 存在时才配置调试
  if not dap_ready and pcall(require, 'dap') then
    dap_ready = true
    jdtls.setup_dap { hotcodereplace = 'auto' }

    local dap = require 'dap'
    dap.configurations.java = dap.configurations.java or {}
    table.insert(dap.configurations.java, {
    -- fellow VSCode debug mode settings
    type = 'java', request = 'attach', name = 'Attach :5005',
    hostName = '127.0.0.1', port = 5005
    })
  end
end

function M.setup()
  -- cmp_nvim_lsp.default_capabilities() 只返回 textDocument.completion，
  -- 会把 make_client_capabilities() 里的 inlayHint 等能力整体丢掉；
  -- nvim-jdtls 走 vim.lsp.start()，不经过 vim.lsp.config('*') 的合并，
  -- 不补回来 jdtls 就不会注册 textDocument/inlayHint。
  local capabilities = vim.tbl_deep_extend(
    'force',
    vim.lsp.protocol.make_client_capabilities(),
    require('cmp_nvim_lsp').default_capabilities()
  )
  vim.api.nvim_create_autocmd('FileType', {
    pattern   = 'java',
    callback  = function(args)
      local root = vim.fs.root(args.buf, {
        '.project',
        'gradlew',
        'build.gradle',
        'build.gradle.kts',
        '.git'
      })
      if not root then return end

      local project = vim.fs.basename(root):gsub('[^%w_.-]', '_')
      local profile = load_project_profile(root)
      local project_settings = settings_for(profile)

      require('jdtls').start_or_attach {
        name          = 'jdtls',
        cmd           = build_cmd(project, profile),
        root_dir      = root,
        capabilities  = capabilities,
        settings      = project_settings,
        -- settings 必须同时放进 init_options：
        -- jdtls 的 Gradle/Maven 工程导入发生在 initialize 阶段，而 Neovim 的
        -- workspace/didChangeConfiguration 要等 initialize 返回后才发出去；
        -- 只写上面那个 settings 的话，导入时 jdtls 读到的仍是默认值
        -- （java.import.gradle.enabled=true），于是每次都去同步 Gradle 4.9。
        init_options  = { bundles = dap_bundles(), settings = project_settings },
        on_attach     = on_attach,
      }
    end,
  })
end

return M
