# AgentMenu.spoon

[English](README.md) | [中文说明](README.zh.md)

Hammerspoon 上に構築された、macOS 向け AI クイックメニュー＆ホットキーランチャーです。  
画面上でテキストを選択すると、すぐそばにアクションボタンが現れます — クリックするだけで AI を実行できます。  
OpenAI 互換の API であればどれでも動作します（OpenAI・Ollama・DeepSeek・Qwen など）。

## 機能

- **クイックメニュー** — テキストを選択すると近くに小さな点が現れ、ホバーするとボタンに展開、クリックでアクションを選択
- **ホットキーランチャー** — グローバルホットキーを押すと、全アクションの検索可能なリストが表示
- **ストリーミング応答** — 結果が Markdown レンダリング対応のフローティングチャットウィンドウにストリーミング表示
- **追加質問** — 同じウィンドウで AI との会話を継続
- **モデルフォールバックチェーン** — プライマリモデルが失敗した場合、自動的に次のモデルを試行
- **柔軟な出力モード** — ダイアログ表示・クリップボードコピー・選択テキストのインプレース置換
- **ローカライズ対応** — 英語・中国語・日本語を内蔵；`.lua` ファイル 1 つで任意の言語を追加可能
- **完全設定可能** — プロバイダー・モデル・プロファイル・アクション・プロンプト・パラメーターをすべて 1 つの設定ファイルで管理

## 必要環境

- macOS（Sonoma 以降でテスト済み）
- [Hammerspoon](https://www.hammerspoon.org/) 0.9.100 以降
- OpenAI 互換の API キー（またはローカルの Ollama インスタンス）

## インストール方法

1. このリポジトリをクローンまたはダウンロードします。
2. `AgentMenu.spoon` を `~/.hammerspoon/Spoons/` にコピー（またはシンボリックリンクを作成）します。
3. `AgentMenu.spoon/config_example.lua` を `~/.hammerspoon/agentmenu_config.lua` にコピーし、API キーを設定します。
4. `~/.hammerspoon/init.lua` に以下を追記します：

```lua
hs.loadSpoon("AgentMenu")
local cfg = require("agentmenu_config")
spoon.AgentMenu:configure(cfg):start()
```

5. Hammerspoon をリロードします（Hammerspoon コンソールで `Cmd+Shift+R`、またはメニューバーアイコン → *Reload Config*）。

## 設定

設定はすべて `agentmenu_config.lua` ファイルに記述します（`config_example.lua` からコピー）。  
完全な注釈付きリファレンスは [config_example.lua](config_example.lua) を参照してください。

設定テーブルのトップレベルキーは以下のとおりです：

| キー | 説明 |
|------|------|
| `lang` | UI 言語 — `"en"`（デフォルト）・`"zh"`・`"ja"` など；[ローカライズ](#ローカライズ) を参照 |
| `preloadWebview` | 省略可能、デフォルト `true`。結果ウィンドウを初回使用時ではなく `start()` の約 2 秒後に生成します。呼び出しごとの WebView コールドスタートがなくなる代わりに、常時約 40 MB を消費します |
| `axTimeout` | 省略可能、デフォルト `0.5`（秒）。選択テキスト取得時の Accessibility メッセージのタイムアウト。システム既定は 6 秒で、応答しないアプリではその間 Hammerspoon が停止します。`0` にするとシステム既定値を変更しません。注意：これは**グローバル**の AX 既定値を変更するため、他の Spoon にも影響します |
| `historyFile` | 省略可能、デフォルトは無効。AI の回答ごとに 1 行追記する [JSON Lines](https://jsonlines.org) ファイルのパス —— `ts`、`action`、`params`、`input`、`output`、`model`、`provider`、`conversation`/`turn`（追加質問は同じ id を共有）、`durationMs`、`incomplete`。送信したテキストをすべて保存するため、同期フォルダや git 管理下には置かないでください |
| `providers` | AI プロバイダーリスト — 名前・ベース URL・`apiKey` と `apiKeyEnv`（環境変数名）の一方または両方 |
| `models` | モデルリスト — 名前・プロバイダー・省略可能な id と `reasoningEffort`。設定時のみ `reasoning_effort` として送信します。対応する Ollama モデルでは `"none"` で思考を無効化できます。有効な値はプロバイダーとモデルによって異なります |
| `modelSetProfiles` | プライマリモデルとフォールバックチェーンを持つ名前付きプロファイル |
| `replaceFallback` | replace モードが使用できない場合のグローバルフォールバック（`"dialog"` または `"clipboard"`） |
| `actions` | カスタム AI アクション（下記参照） |
| `quick-menu` | フローティング選択メニューに表示するアクション |
| `hotkey` | グローバルホットキーとランチャーに表示するアクション |

空でない `apiKey` が優先されます。`apiKey` が未設定または空の場合、AgentMenu は `apiKeyEnv` が指定する Hammerspoon プロセスの環境変数を読み取ります。その変数も未設定または空の場合、プロバイダーをスキップし、設定済みのフォールバックを順に試します。Hammerspoon の起動後に変数を設定した場合は、値が引き継がれるよう、アプリを終了して開き直してください。

### アクションの定義

```lua
{
  name    = "translate",          -- 内部識別子
  label   = "翻訳",               -- メニューに表示する名前
  prompt  = [[以下の内容を{{language}}に翻訳してください。翻訳結果のみ出力してください：

{{selection|clipboard|テキストを選択するかコンテンツをコピーしてください}}]],
  parameters = {
    { name = "language", label = "翻訳先言語", default = "日本語",
      options = { "日本語", "英語", "中国語", "韓国語", "フランス語" } },
  },
  outputMode      = "dialog",     -- "dialog" | "clipboard" | "replace"
  replaceFallback = "dialog",     -- replace が使用できない場合のフォールバック
  modelSetProfile = "default",    -- 使用するプロファイル
},
```

### パラメーター入力

パラメーターは既定でネイティブの `hs.chooser` で入力します。即座に開き、入力しながら
絞り込めます。`options` を指定していても「入力した内容を使う」という行が追加されるので、
任意のテキストを送信できます。ただし単一行のみです。

Enter で決定されるのは常にハイライトされた先頭行で、その行は入力した内容そのものです
—— つまり `options` にない値でもマウスは不要です。選択肢をそのまま全部入力した場合は
先頭行がその選択肢になり、照合は大文字小文字を区別しません（`chinese` と入力すると
`Chinese` が送信されます）。入力内容を含むだけの選択肢はその下に並ぶので、↓ で選べます。

複数行がどうしても必要な場合は、そのパラメーターに `multiline = true` を付けます：

```lua
parameters = {
  { name = "instruction", label = "指示", default = "", multiline = true },
},
```

いずれか 1 つのパラメーターに `multiline` が付いていると、そのアクションの
**すべての**パラメーターが HTML フォーム（textarea を持つ WebView）で入力されます。
Hammerspoon にはネイティブの複数行テキスト入力が存在しないためです。フォームは
表示が明らかに遅いので、本当に必要なときだけ使ってください。

### プロンプトテンプレートの構文

| 構文 | 意味 |
|------|------|
| `{{name}}` | パラメーター `name` の値に置換 |
| `{{a\|b\|c}}` | パイプフォールバック：`a`・`b`・`c` の中で最初の空でない値を使用；最後のセグメントはリテラルのフォールバック文字列 |
| `{{selection}}` | 組み込み：現在の選択テキスト |
| `{{clipboard}}` | 組み込み：現在のクリップボードの内容 |

## ローカライズ

設定ファイルの `lang` フィールドで UI 言語を設定します：

```lua
lang = "ja",  -- 日本語に切り替え
```

内蔵言語：`"en"`・`"zh"`・`"ja"`。

新しい言語を追加するには、[`res/i18n/en.lua`](res/i18n/en.lua) を参考に `res/i18n/<lang>.lua` を作成してください。

## ディレクトリ構造

```
init.lua                 — Spoon エントリーポイント
config_example.lua       — 注釈付き設定リファレンス
lib/
  ai.lua                 — ストリーミングとフォールバック対応の非同期 AI クライアント
  config.lua             — 設定の検証と正規化
  param_chooser.lua      — ネイティブのパラメーター入力（hs.chooser）／既定
  param_dialog.lua       — パラメーター入力フォーム（hs.webview）／複数行のみ
  popup.lua              — フローティングドット → ボタン → クイックメニュー
  result_ui.lua          — ストリーミング結果ダイアログ
  selection.lua          — Accessibility API テキスト選択監視
  templates.lua          — HTML テンプレートローダー + i18n エンジン
  utils.lua              — 共通ヘルパー
res/
  templates/
    result_dialog.html   — チャット/結果ウィンドウテンプレート
    param_dialog.html    — パラメーター入力ダイアログテンプレート
  i18n/
    en.lua               — 英語 UI 文字列
    zh.lua               — 中国語 UI 文字列
    ja.lua               — 日本語 UI 文字列
```

## ライセンス

MIT — [LICENSE](../LICENSE) を参照。
