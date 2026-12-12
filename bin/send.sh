#!/usr/bin/env bash
# sendbox の文章を送り先の入力欄へ届ける。送信はしない（送信は利用者が送り先のペインで Enter を押して行う）。
# 使い方: send.sh <送り先のペインID> <文章>
# 届けたら、sendbox の真上が送り先のときだけ、フォーカスを送り先へ移す。
# 届けられなかったときは理由を 1 行出して 1 で終わる（micro がその行を表示する）。
set -u
herdr="${HERDR_BIN_PATH:-herdr}"
target="$1"
text="$2"
me="${HERDR_PANE_ID:-}"
# micro が末尾に付ける改行は届けない
while [[ "$text" == *$'\n' ]]; do text="${text%$'\n'}"; done

if ! info="$("$herdr" pane get "$target" 2>/dev/null)"; then
  echo "送り先のペインが見つかりません"
  exit 1
fi

# 承認待ちの画面に打ち込むと、キーが選択肢を選んでしまうので届けない
if [ "$(jq -r '.result.pane.agent_status // empty' <<<"$info")" = "blocked" ]; then
  echo "送り先が承認待ちです。届けずに残しました"
  exit 1
fi

# AI には、貼り付けではなく打ち込んだのと同じ形で届ける。改行は Ctrl+J として入り、Enter は押さない。
# AI でないペイン（シェルなど）は Ctrl+J で実行してしまうので、貼り付けの形で包んで届ける。
if [ -z "$(jq -r '.result.pane.agent // empty' <<<"$info")" ]; then
  text=$'\e[200~'"$text"$'\e[201~'
fi
if ! err="$("$herdr" pane send-text "$target" "$text" 2>&1 >/dev/null)"; then
  echo "届けられませんでした: $(jq -r '.error.message // empty' <<<"$err" 2>/dev/null || echo "$err")"
  exit 1
fi

# 並べ替えなどで真上が送り先でなくなっていたら、ほかのペインへ移らないよう sendbox に残る
if [ -n "$me" ]; then
  above="$("$herdr" pane neighbor --pane "$me" --direction up 2>/dev/null | jq -r '.result.neighbor.neighbor_pane_id // empty' 2>/dev/null)"
  if [ "$above" = "$target" ]; then
    "$herdr" pane focus --pane "$me" --direction up >/dev/null 2>&1
  fi
fi

exit 0
