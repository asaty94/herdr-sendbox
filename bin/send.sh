#!/usr/bin/env bash
# sendbox の文章を送り先へ送る。使い方: send.sh <送り先のペインID> <文章>
# 送れなかったときは理由を 1 行出して 1 で終わる（micro がその行を表示する）。
set -u
herdr="${HERDR_BIN_PATH:-herdr}"
target="$1"
text="$2"
# micro が末尾に付ける改行は送らない
while [[ "$text" == *$'\n' ]]; do text="${text%$'\n'}"; done

if ! info="$("$herdr" pane get "$target" 2>/dev/null)"; then
  echo "送り先のペインが見つかりません"
  exit 1
fi
agent="$(jq -r '.result.pane.agent // empty' <<<"$info")"
status="$(jq -r '.result.pane.agent_status // empty' <<<"$info")"

if [ "$status" = "blocked" ]; then
  echo "送り先が承認待ちです。送らずに残しました"
  exit 1
fi

if [ -n "$agent" ]; then
  if ! err="$("$herdr" agent prompt "$target" "$text" 2>&1 >/dev/null)"; then
    case "$err" in
      *agent_blocked*) echo "送り先が承認待ちです。送らずに残しました" ;;
      *) echo "送れませんでした: $(jq -r '.error.message // empty' <<<"$err" 2>/dev/null || echo "$err")" ;;
    esac
    exit 1
  fi
else
  "$herdr" pane send-text "$target" "$text" >/dev/null 2>&1 \
    && "$herdr" pane send-keys "$target" enter >/dev/null 2>&1 \
    || { echo "送れませんでした"; exit 1; }
fi

# 送れた文章を履歴に足す（1 行に 1 件。\ と改行は \\ と \n にする）。
# 直前と同じ文章は足さず、新しい方から 100 件だけ残す。
history="${SENDBOX_HISTORY:-}"
if [ -n "$history" ]; then
  line="${text//\\/\\\\}"
  line="${line//$'\n'/\\n}"
  if [ "$(tail -n 1 "$history" 2>/dev/null)" != "$line" ]; then
    printf '%s\n' "$line" >>"$history"
    tail -n 100 "$history" >"$history.tmp" && mv "$history.tmp" "$history"
  fi
fi
exit 0
