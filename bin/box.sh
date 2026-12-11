#!/usr/bin/env bash
# sendbox のペインで動く。送り先が閉じたら sendbox も閉じる。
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

[ -n "$target" ] || wait_and_exit "送り先が分かりません。herdr のアクション「Sendbox: 開く・閉じる」から開いてください。"
command -v micro >/dev/null || wait_and_exit "micro が見つかりません。brew install micro（Linux はパッケージか https://micro-editor.github.io）で入れてから、もう一度開いてください。"
command -v jq >/dev/null || wait_and_exit "jq が見つかりません。brew install jq（Linux は apt install jq など）を実行してから、もう一度開いてください。"

echo "$me" >"$(box_file "$target")"
# 以前の版が残した送信履歴は使わないので消す
rm -f "$state/history"

# micro の設定は sendbox 専用。普段の micro（~/.config/micro）には触れない。
mc="$state/micro"
mkdir -p "$mc"
cp "$root/micro/settings.json" "$root/micro/bindings.json" "$mc/"
rm -rf "$mc/plug" && cp -R "$root/micro/plug" "$mc/plug"

# 1 秒ごとに送り先を見る。名前が変わったら（claude を起動したなど）sendbox の名前を付け直し、
# 送り先が閉じたら sendbox も閉じる。
(
  shown=""
  while info="$("$herdr" pane get "$target" 2>/dev/null)"; do
    label="$(jq -r '.result.pane | .display_agent // .agent // .label // .pane_id' <<<"$info" 2>/dev/null)"
    if [ "$label" != "$shown" ]; then
      "$herdr" pane rename "$me" "sendbox → ${label:-$target}" >/dev/null 2>&1
      shown="$label"
    fi
    sleep 1
  done
  rm -f "$(box_file "$target")"
  "$herdr" pane close "$me" >/dev/null 2>&1
) &
watcher=$!

SENDBOX_SEND="$root/bin/send.sh" SENDBOX_TARGET="$target" micro -config-dir "$mc"

kill "$watcher" 2>/dev/null
[ "$(cat "$(box_file "$target")" 2>/dev/null)" = "$me" ] && rm -f "$(box_file "$target")"
