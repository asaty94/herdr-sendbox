# herdr-sendbox

AI エージェントの出力を読もうと上にスクロールすると、入力欄が画面の外に出てしまいます。
このプラグインは、エージェントのペインの下に小さな **sendbox** を開きます。上のペインをスクロールしていても、sendbox で文章を書いて送れます。
用語は [GLOSSARY.md](GLOSSARY.md) にまとめています。

## 使い方

| 操作 | キー |
|---|---|
| sendbox を開く | `prefix+i`（Ctrl+B を押してから i） |
| sendbox を畳む・広げる | sendbox の右下の `[ ▼ ]`・`[ ▲ ]` を押す、または `prefix+i` |
| 送る | Enter |
| 改行 | Ctrl+J（Terminal.app で「Option キーを Meta キーとして使用」をオンにしていれば Opt+Enter でも改行できる） |
| sendbox と送り先のあいだを移る | `prefix+k`（上へ）・`prefix+j`（下へ） |
| 選んだ範囲をコピーする | マウスでドラッグする（ボタンを離すとコピーされる） |
| sendbox を閉じる（書きかけは捨てる） | Ctrl+Q |

- sendbox は、開いたときに選んでいたペイン（**送り先**）に紐づきます。sendbox の名前に送り先が出ます。
- 送ったら sendbox は空になり、フォーカスは sendbox に残ります。空のまま Enter を押しても何も送りません。
- 送り先のエージェントが承認待ちのときは送らず、文章を欄に残したまま、右下のボタンの行に理由を出します。作業中のときはそのまま送ります。
- 送り先が閉じたら、sendbox も閉じます。
- sendbox の最下行はボタンの行で、右端に `[ ▼ ]`（畳む）か `[ ▲ ]`（広げる）が出ます。**畳む**と、herdr が許すいちばん低い高さ（送り先と合わせた高さの 1 割）まで縮みます。書きかけの文章は残り、畳んだままでも書いて送れます。フォーカスが移っても、勝手に畳んだり広げたりはしません。
- `prefix+i` は、sendbox か、sendbox を開いている送り先を選んでいるときは畳む・広げる、それ以外のペインでは sendbox を開きます。sendbox を閉じるのは Ctrl+Q だけです。
- マウスで選んだ範囲は、herdr のほかのペインと同じように自動でコピーされます（OSC52 を使うので、`herdr --remote` でつないでいても手元のクリップボードに入ります）。
- 送り先の名前が変わったら（claude を起動したときなど）、sendbox の名前も付け直します。

### worktree を開いたとき

herdr で worktree のワークスペースを作ったり開いたりすると、最初のペインの下に sendbox が自動で開きます。reviewr が右に自動で開く設定なら、reviewr が開くのを待ってから最初のペインだけを分割するので、sendbox は左側（AI のペイン）の下だけに収まります。フォーカスは最初のペインに残ります。すでに sendbox が開いていれば、新しくは開きません。

## 入れ方

herdr 0.9.5 以降で、macOS と Linux で動きます。

1. 使う道具を入れる
   - micro（sendbox の中で動くエディタ）: macOS は `brew install micro`、Linux は各ディストリビューションのパッケージか <https://micro-editor.github.io>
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

`~/.config/herdr/plugins/config/asaty94.sendbox/config.toml` に書くと変えられます。sendbox の高さは、送り先と sendbox を合わせた高さに対する割合です。

```toml
height = 0.3       # sendbox の高さ（既定 0.2）
auto_open = false  # worktree を開いたときに sendbox を自動で開かない（既定 true）
```

## しくみ

- `herdr-plugin.toml`: アクション `toggle` と、sendbox のペイン `box`
- `bin/toggle.sh`: sendbox を開く・畳む・広げる
- `bin/fold.sh`: sendbox を畳む・広げる（sendbox のボタンから呼ぶ）
- `bin/auto-open.sh`: worktree が開いたとき（`worktree.created`・`worktree.opened`）に sendbox を開く
- `bin/common.sh`: sendbox を開く処理（送り先を `SENDBOX_TARGET` で渡す）、畳む・広げる処理、送り先ごとの sendbox の記録と畳んでいる印
- `bin/box.sh`: sendbox のペインで micro を動かす。送り先の名前に合わせて sendbox の名前を付け直し、送り先が閉じたら sendbox を閉じる
- `bin/send.sh`: 送り先へ送る。エージェントには `herdr agent prompt`、それ以外には `send-text` のあと Enter
- `micro/`: sendbox 専用の micro の設定と Lua プラグイン。普段の micro の設定（`~/.config/micro`）には触れない
