# Custom Neovim Config

  这是一个自己的 Neovim 配置，该部分是不依赖外部插件的配置。

  > 本配置仅供测试，有能力还请正常安装插件来进行配置。本配置的部分内容修改较为麻烦。

## 截图

  如图所示

  <img title="" src="./pics/main2.png" alt="PREVIEW" width="725" />

  <img title="" src="./pics/main3.png" alt="PREVIEW" width="480" />


## 特性

1. 界面使用原生的 Neovim 实现
    1.  NetrwTreeListing 经过针对性修改，使得可以符合 NvimTree 的（NvChad ）样式和操作习惯。

    2. 状态栏使用单文件进行简化，显示基本的信息。在演示上经过修改使得呈现接近立体的效果。

    3. 界面风格化设计，使得接近于类似 NvChad 的效果同时不依靠大量插件来实现。

    4. 部分插件的功能还原和简化、替代。

2. 模块化设计

    文件内容如下
    
    ```
    nvim/
    | lua/
    | | autopairs.lua    括号自动匹配
    | | completion.lua   自动补全的键位映射
    | | dashboard.lua    启动界面 ※ 暂时不使用
    | | find.lua         单文件 Neovim 内功能修改式 telescope
    | | git.lua          git status 的本地实现
    | | icons.lua        图标库
    | | keymaps.lua      键位映射
    | | lsp.lua          LSP 设置
    | | markdown.lua     md 文件的 override 配置
    | | multicursor.lua  多光标的配置（需要版本 >= 0.13.0）
    | | netrw.lua        NvimTree 化的 Netrw 文件管理器
    | | options.lua      主要配置
    | | statusline.lua   状态栏
    | | tabline.lua      tab 栏
    | | theme.lua        界面主题
    | 
    | colors/
    | | onenord.lua      Colorscheme 独立挂载
    |
    | README.md
    | init.lua           入口
    ```

    使用单文件替代插件，尽力调用 Neovim 原生模块。

## 自定义

1. 入口
    入口文件内通过 `require()` 来调用各个模块（见上面的文件图），若需要关闭部分模块请直接在对应的 `require()` 语句面前加上注释

2. `lua/options.lua`

