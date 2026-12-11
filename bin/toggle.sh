#!/usr/bin/env bash
# sendbox を開く・閉じる。
#   選んでいるペインが sendbox なら、それを閉じる。
#   選んでいるペインに sendbox が開いていれば、それを閉じる。
#   どちらでもなければ、選んでいるペインを送り先にして、その下に sendbox を開く。
set -u
source "$(dirname "$0")/common.sh"
sweep_boxes
focused="$(jq -r '.focused_pane_id // empty' <<<"${HERDR_PLUGIN_CONTEXT_JSON:-}")"
[ -n "$focused" ] || { echo "選んでいるペインが分かりません" >&2; exit 1; }

for f in "$boxes"/*; do
  [ -f "$f" ] || continue
  if [ "$(cat "$f")" = "$focused" ]; then
    rm -f "$f"
    "$herdr" pane close "$focused" >/dev/null 2>&1
    exit 0
  fi
done

if box="$(live_box "$focused")"; then
  rm -f "$(box_file "$focused")"
  "$herdr" pane close "$box" >/dev/null 2>&1
  exit 0
fi

open_box "$focused" focus
