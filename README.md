# herdr-sendbox

AI エージェントの出力を読もうと上にスクロールすると、入力欄が画面の外に出てしまいます。
このプラグインは、エージェントのペインの下に小さな**送信欄**を開きます。上のペインをスクロールしていても、送信欄で文章を書いて送れます。
用語は [GLOSSARY.md](GLOSSARY.md) にまとめています。

## 使い方

| 操作 | キー |
|---|---|
| 送信欄を開く・閉じる | `prefix+i`（Ctrl+B を押してから i） |
| 送る | Enter |
| 改行 | Ctrl+J（Terminal.app で「Option キーを Meta キーとして使用」をオンにしていれば Opt+Enter でも改行できる） |
| 送信欄と送り先のあいだを移る | `prefix+k`（上へ）・`prefix+j`（下へ） |
| 送信欄を閉じる（書きかけは捨てる） | Ctrl+Q |

- 送信欄は、開いたときに選んでいたペイン（**送り先**）に紐づきます。送信欄の名前に送り先が出ます。
- 送ったら欄は空になり、フォーカスは送信欄に残ります。空のまま Enter を押しても何も送りません。
- 送り先のエージェントが承認待ちのときは送らず、文章を欄に残したまま知らせます。作業中のときはそのまま送ります。
- 送り先が閉じたら、送信欄も閉じます。

## 入れ方

1. micro を入れる: `brew install micro`
2. プラグインをつなぐ: `herdr plugin link <このリポジトリのフォルダ>`
3. `~/.config/herdr/config.toml` にキーを足して、`herdr server reload-config` を実行する

```toml
[[keys.command]]
key = "prefix+i"
type = "plugin_action"
command = "asaty94.sendbox.toggle"
```

## 設定

送信欄の高さは、送り先と送信欄を合わせた高さに対する割合で決まります（既定は 0.2）。
`~/.config/herdr/plugins/config/asaty94.sendbox/config.toml` に書くと変えられます。

```toml
height = 0.3
```

## しくみ

- `herdr-plugin.toml`: アクション `toggle` と、送信欄のペイン `box`
- `bin/toggle.sh`: 送信欄を開く・閉じる。送り先を `SENDBOX_TARGET` で送信欄に渡す
- `bin/box.sh`: 送信欄のペインで micro を動かす。送り先が閉じたら送信欄を閉じる
- `bin/send.sh`: 送り先へ送る。エージェントには `herdr agent prompt`、それ以外には `send-text` のあと Enter
- `micro/`: 送信欄専用の micro の設定と Lua プラグイン。普段の micro の設定（`~/.config/micro`）には触れない
