#!/usr/bin/env bash
# prefix+i で呼ぶ。
#   選んでいるペインが sendbox なら、それを畳む・広げる。
#   選んでいるペインに sendbox が開いていれば、それを畳む・広げる。
#   どちらでもなければ、選んでいるペインを送り先にして、その下に sendbox を開く。
# sendbox を閉じるのは、sendbox の中の Ctrl+Q だけ。
set -u
source "$(dirname "$0")/common.sh"
sweep_boxes
focused="$(jq -r '.focused_pane_id // empty' <<<"${HERDR_PLUGIN_CONTEXT_JSON:-}")"
[ -n "$focused" ] || { echo "選んでいるペインが分かりません" >&2; exit 1; }

if grep -qxF "$focused" "$boxes"/* 2>/dev/null; then
  toggle_fold "$focused"
  exit 0
fi

if box="$(live_box "$focused")"; then
  toggle_fold "$box"
  exit 0
fi

open_box "$focused" focus
