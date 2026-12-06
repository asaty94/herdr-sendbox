#!/usr/bin/env bash
# 送信欄のペインで動く。送り先が閉じたら送信欄も閉じる。
set -u
source "$(dirname "$0")/common.sh"
me="${HERDR_PANE_ID:-}"
target="${SENDBOX_TARGET:-}"

wait_and_exit() {
  echo "$1"
  echo
  echo "Enter で閉じます"
  read -r _
  exit 1
}

[ -n "$target" ] || wait_and_exit "送り先が分かりません。herdr のアクション「Sendbox: 送信欄を開く・閉じる」から開いてください。"
command -v micro >/dev/null || wait_and_exit "micro が見つかりません。brew install micro を実行してから、もう一度開いてください。"

echo "$me" >"$(box_file "$target")"

# micro の設定は送信欄専用。普段の micro（~/.config/micro）には触れない。
mc="$state/micro"
mkdir -p "$mc"
cp "$root/micro/settings.json" "$root/micro/bindings.json" "$mc/"
rm -rf "$mc/plug" && cp -R "$root/micro/plug" "$mc/plug"

label="$("$herdr" pane get "$target" 2>/dev/null | jq -r '.result.pane | .display_agent // .agent // .pane_id' 2>/dev/null)"
"$herdr" pane rename "$me" "送信欄 → ${label:-$target}" >/dev/null 2>&1

( while pane_alive "$target"; do sleep 1; done
  rm -f "$(box_file "$target")"
  "$herdr" pane close "$me" >/dev/null 2>&1 ) &
watcher=$!

SENDBOX_SEND="$root/bin/send.sh" SENDBOX_TARGET="$target" micro -config-dir "$mc"

kill "$watcher" 2>/dev/null
[ "$(cat "$(box_file "$target")" 2>/dev/null)" = "$me" ] && rm -f "$(box_file "$target")"
