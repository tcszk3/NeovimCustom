# Neovim Config 

个人自用 Neovim 设定，基于 Nvchad。

## 外观

![外观](./pics/main3.png)

## 结构

```
nvimConfig
  lua                   lua 存放地
    configs             配置
      conform.lua
      jdtls_pubilc.lua  Jdtls 配置，按照要求修改文件名称和内容
      lazy.lua          Lazy 配置
      lspconfig.lua     LSP 配置
      statusline.lua    自定 statusline 配置
    plugins             插件用配置
      init.lua
      nvim-tree.lua
    autocmds.lua
    chadrc.lua          界面等配置
    mappings.lua        快捷键映射配置
    options.lua         Neovim 设定
  init.lua              入口
```

## 安装

1. 首先需要 neovim 0.12+ 版本，在安装之后需要安装 Nvchad。安装办法请参考相关仓库

2. 在安装 Nvchad 之后 git 本仓库，同时备份原有的 nvim 配置文件夹。在安装之后请删除 .git 文件夹。

3. 按照文件结构内的文件进行对应的配置即可

> 目前仅在 Windows 环境下进行测试，测试环境包括 Windows Terminal 以及 Neovide。
