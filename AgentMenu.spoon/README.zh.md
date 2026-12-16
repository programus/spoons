# AgentMenu.spoon

[English](README.md) | [日本語](README.ja.md)

一个基于 Hammerspoon 的 macOS AI 快捷菜单与热键选择器。  
在屏幕上选中任意文字，旁边会立即出现一个操作按钮 — 点击即可对选中内容执行 AI 操作。  
支持任何 OpenAI 兼容的 API（OpenAI、Ollama、DeepSeek、通义千问等）。

## 功能特性

- **快速菜单** — 选中文字后，附近出现一个悬浮小圆点；鼠标悬停可展开为按钮，点击选择操作
- **热键选择器** — 按下全局热键，弹出可搜索的操作列表
- **流式响应** — 结果以流式方式输出到悬浮聊天窗口，支持 Markdown 渲染
- **追问对话** — 在同一窗口内继续与 AI 对话
- **模型备用链** — 主模型失败时自动依次尝试后备模型
- **灵活输出模式** — 弹窗显示、复制到剪贴板，或直接替换选中文字
- **界面本地化** — 内置英文和中文；只需一个 `.lua` 文件即可添加更多语言
- **完全可配置** — 提供商、模型、配置组合、操作、Prompt、参数均在一个配置文件中定义

## 系统要求

- macOS（在 Sonoma 及更新版本上测试通过）
- [Hammerspoon](https://www.hammerspoon.org/) 0.9.100 或更新版本
- OpenAI 兼容的 API Key（或本地 Ollama 实例）

## 安装方法

1. 克隆或下载本仓库。
2. 将 `AgentMenu.spoon` 复制（或创建符号链接）到 `~/.hammerspoon/Spoons/` 目录。
3. 将 `AgentMenu.spoon/config_example.lua` 复制到 `~/.hammerspoon/agentmenu_config.lua`，并填入你的 API Key。
4. 在 `~/.hammerspoon/init.lua` 中添加以下内容：

```lua
hs.loadSpoon("AgentMenu")
local cfg = require("agentmenu_config")
spoon.AgentMenu:configure(cfg):start()
```

5. 重新加载 Hammerspoon（在 Hammerspoon 控制台按 `Cmd+Shift+R`，或点击菜单栏图标 → *Reload Config*）。

## 配置说明

所有配置均在你的 `agentmenu_config.lua` 文件中（从 `config_example.lua` 复制而来）。  
完整的注释参考请查看 [config_example.lua](config_example.lua)。

配置表包含以下顶级字段：

| 字段 | 说明 |
|------|------|
| `lang` | 界面语言 — `"en"`（默认）、`"zh"` 或 `"ja"`；详见[本地化](#本地化) |
| `preloadWebview` | 可选，默认 `true`。在 `start()` 后约 2 秒预先创建结果窗口，而不是首次使用时才建 —— 每次调用都省掉一次 WebView 冷启动，代价是常驻约 40 MB |
| `axTimeout` | 可选，默认 `0.5`（秒）。读取选中文字时的 Accessibility 消息超时。系统默认是 6 秒，遇到无响应的应用会卡住 Hammerspoon 那么久。设为 `0` 则不改动系统默认值。注意：该设置修改的是**全局** AX 默认值，会影响其他 Spoon |
| `historyFile` | 可选，默认关闭。一个 [JSON Lines](https://jsonlines.org) 文件路径，每次 AI 回答追加一行 —— `ts`、`action`、`params`、`input`、`output`、`model`、`provider`、`conversation`/`turn`（追问共用同一 id）、`durationMs`、`incomplete`。它会保存你发出的所有文字，请勿放在同步盘或 git 目录里 |
| `providers` | AI 提供商列表 — 名称、基础 URL，可设置 `apiKey`、`apiKeyEnv`（环境变量名）或两者 |
| `models` | 模型列表 — 名称、提供商、可选 id 与 `reasoningEffort`。仅配置时才发送 `reasoning_effort`；支持关闭思考的 Ollama 模型可设为 `"none"`。可用值取决于提供商和模型 |
| `modelSetProfiles` | 命名配置组合，含主模型和备用链 |
| `replaceFallback` | replace 模式不可用时的全局回退（`"dialog"` 或 `"clipboard"`） |
| `actions` | 你自定义的 AI 操作（见下方） |
| `quick-menu` | 哪些操作出现在悬浮选中菜单中 |
| `hotkey` | 全局热键及在选择器中显示的操作 |

非空的 `apiKey` 优先。`apiKey` 未设置或为空时，AgentMenu 读取 `apiKeyEnv` 指定的 Hammerspoon 进程环境变量。变量也未设置或为空时，AgentMenu 跳过该提供商，继续尝试已配置的备用模型。如果在 Hammerspoon 启动后才设置变量，请退出并重新打开 Hammerspoon，让它继承变量值。

### 定义一个操作（Action）

```lua
{
  name    = "translate",        -- 内部标识符
  label   = "翻译",              -- 菜单中显示的名称
  prompt  = [[将以下内容翻译成{{language}}：

{{selection|clipboard|请先选中文字或复制内容}}]],
  parameters = {
    { name = "language", label = "目标语言", default = "中文",
      options = { "中文", "英文", "日文" } },
  },
  outputMode      = "dialog",   -- "dialog" | "clipboard" | "replace"
  replaceFallback = "dialog",   -- replace 不可用时的回退
  modelSetProfile = "default",  -- 使用哪个模型配置组合
},
```

### 参数输入

参数默认使用原生 `hs.chooser` 收集：即时弹出、输入即筛选，并且即使设置了
`options`，也会额外提供一条「使用输入的内容」，因此任意文本都能提交。它只支持单行。

回车提交的永远是高亮的第一行，而第一行就是你输入的内容 —— 所以输入列表里没有的值
不需要再动鼠标。如果你把某个选项完整输入了，第一行会变成那个选项本身，匹配时忽略
大小写（输入 `chinese` 提交的是 `Chinese`）。仅仅包含你所输入内容的选项排在下面，
按 ↓ 即可选中。

确实需要多行时，给该参数加上 `multiline = true`：

```lua
parameters = {
  { name = "instruction", label = "你的指令", default = "", multiline = true },
},
```

只要某个 action 有任一参数设了 `multiline`，该 action 的**全部**参数都会改用 HTML
表单（带 textarea 的 WebView）收集 —— 因为 Hammerspoon 没有原生多行文本控件。
表单弹出明显更慢，所以只在真正需要时才加这个开关。

### Prompt 模板语法

| 语法 | 含义 |
|------|------|
| `{{name}}` | 替换为参数 `name` 的值 |
| `{{a\|b\|c}}` | Pipe 回退：依次取 `a`、`b`、`c` 中第一个非空值；最后一段作为字面量兜底 |
| `{{selection}}` | 内置：当前选中文字 |
| `{{clipboard}}` | 内置：当前剪贴板内容 |

## 本地化

在配置文件中通过 `lang` 字段设置界面语言：

```lua
lang = "zh",  -- 切换为中文
```

内置语言：`"en"`、`"zh"`、`"ja"`。

如需添加新语言，在 `res/i18n/` 目录下创建 `<lang>.lua` 文件，参照
[`res/i18n/en.lua`](res/i18n/en.lua) 的格式填写翻译即可。

## 目录结构

```
init.lua                 — Spoon 入口文件
config_example.lua       — 完整注释配置参考
lib/
  ai.lua                 — 异步 AI 客户端，支持流式传输与备用链
  config.lua             — 配置验证与规范化
  param_chooser.lua      — 原生参数输入（hs.chooser），默认走这条
  param_dialog.lua       — 参数输入表单（hs.webview），仅多行参数使用
  popup.lua              — 悬浮小圆点 → 按钮 → 快速菜单
  result_ui.lua          — 流式结果对话框
  selection.lua          — Accessibility API 文字选中监听
  templates.lua          — HTML 模板加载器 + i18n 引擎
  utils.lua              — 公共工具函数
res/
  templates/
    result_dialog.html   — 聊天/结果窗口模板
    param_dialog.html    — 参数输入对话框模板
  i18n/
    en.lua               — 英文界面字符串
    zh.lua               — 中文界面字符串
    ja.lua               — 日文界面字符串
```

## 许可证

MIT — 详见 [LICENSE](../LICENSE)。
