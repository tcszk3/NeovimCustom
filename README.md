# Custom Neovim Config

  这是一个自己的 Neovim 配置，该部分是不依赖外部插件的配置。

## 截图

  如图所示

  <img title="" src="./pics/main2.png" alt="PREVIEW" width="725" />



## 特性

1. 界面使用原生的 Neovim 实现

    1.  NetrwTreeListing 经过针对性修改，使得可以符合 NvimTree 的（NvChad ）样式和操作习惯。

    2. 内建了 Onenord 主题，但是目前可能不支持外部主题，未来会对相关的控件进行修改。

    3. 括号匹配和缩进

    4. 优化的状态栏和行号显示，支持 git status

    5. 优化后的终端界面和操作，类似于 NvChad

   此 branch 的配置开箱即用，只需要 git 即可

2. （待补）



## 文件结构

```
nvim/
| lua/
| | autopairs.lua    括号自动匹配
| | completion.lua   自动补全的键位映射
| | git.lua          git status 的本地实现
| | icons.lua        图标库
| | keymaps.lua      键位映射
| | markdown.lua     md 文件的 override 配置
| | multicursor.lua  多光标的配置（需要版本 >= 0.13.0）
| | netrw.lua        NvimTree 化的 Netrw 文件管理器
| | options.lua      主要配置
| | statusline.lua   状态栏
| | tabline.lua      tab 栏
| | theme.lua        主题
| pics/
| | main1.png
| 
| README.md
| init.lua           入口
```
