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
- 送り先の名前が変わったら（claude を起動したときなど）、送信欄の名前も付け直します。

### worktree を開いたとき

herdr で worktree のワークスペースを作ったり開いたりすると、最初のペインの下に送信欄が自動で開きます。reviewr が右に自動で開く設定なら、reviewr が開くのを待ってから最初のペインだけを分割するので、送信欄は左側（AI のペイン）の下だけに収まります。フォーカスは最初のペインに残ります。すでに送信欄が開いていれば、新しくは開きません。

## 入れ方

herdr 0.9.5 以降で、macOS と Linux で動きます。

1. 使う道具を入れる
   - micro（送信欄の中で動くエディタ）: macOS は `brew install micro`、Linux は各ディストリビューションのパッケージか <https://micro-editor.github.io>
   - jq: macOS 15 以降は最初から入っている。無ければ `brew install jq`（Linux は `apt install jq` など）
2. プラグインを入れる: `herdr plugin install asaty94/herdr-sendbox`
3. `~/.config/herdr/config.toml` にキーを足して、`herdr server reload-config` を実行する

```toml
[[keys.command]]
key = "prefix+i"
type = "plugin_action"
command = "asaty94.sendbox.toggle"
```

新しい版にするときは `herdr plugin update asaty94.sendbox` を実行します。

### 手元のフォルダから使う（開発するとき）

リポジトリを clone して `herdr plugin link <このリポジトリのフォルダ>` でつなぎます。
`plugin install` で入れたものと同時には使えないので、先に `herdr plugin uninstall asaty94.sendbox` で外してください。

## 設定

`~/.config/herdr/plugins/config/asaty94.sendbox/config.toml` に書くと変えられます。送信欄の高さは、送り先と送信欄を合わせた高さに対する割合です。

```toml
height = 0.3       # 送信欄の高さ（既定 0.2）
auto_open = false  # worktree を開いたときに送信欄を自動で開かない（既定 true）
```

## しくみ

- `herdr-plugin.toml`: アクション `toggle` と、送信欄のペイン `box`
- `bin/toggle.sh`: 送信欄を開く・閉じる
- `bin/auto-open.sh`: worktree が開いたとき（`worktree.created`・`worktree.opened`）に送信欄を開く
- `bin/common.sh`: 送信欄を開く処理（送り先を `SENDBOX_TARGET` で渡す）と、送り先ごとの送信欄の記録
- `bin/box.sh`: 送信欄のペインで micro を動かす。送り先の名前に合わせて送信欄の名前を付け直し、送り先が閉じたら送信欄を閉じる
- `bin/send.sh`: 送り先へ送る。エージェントには `herdr agent prompt`、それ以外には `send-text` のあと Enter
- `micro/`: 送信欄専用の micro の設定と Lua プラグイン。普段の micro の設定（`~/.config/micro`）には触れない
