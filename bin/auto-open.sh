#!/usr/bin/env bash
# worktree のワークスペースが開いたら、最初のペインの下に送信欄を開く（フォーカスは移さない）。
# worktree.created と worktree.opened の両方で呼ばれ、同時に動くこともある。
# どちらから呼ばれても、送信欄は 1 つだけ開く。
set -u
source "$(dirname "$0")/common.sh"
sweep_boxes
[ "$(conf_get auto_open true)" = "true" ] || exit 0

ws="$(jq -r '.data.workspace.workspace_id // .data.worktree.open_workspace_id // empty' <<<"${HERDR_PLUGIN_EVENT_JSON:-}")"
[ -n "$ws" ] || exit 0

# 同時に動いた 2 つ目は何もしない
lock="$state/auto-open-${ws//[^A-Za-z0-9_-]/_}.lock"
mkdir "$lock" 2>/dev/null || exit 0
trap 'rmdir "$lock"' EXIT

# 送り先は、ワークスペースの今のタブで最初に作られたペイン（番号がいちばん小さいもの）
target="$("$herdr" pane list --workspace "$ws" 2>/dev/null | jq -r '
  .result.panes as $p
  | ($p | map(select(.focused)) | .[0].tab_id // $p[0].tab_id) as $tab
  | $p | map(select(.tab_id == $tab))
  | sort_by(.pane_id | capture(":p(?<n>[0-9]+)$").n | tonumber)
  | .[0].pane_id // empty')"
[ -n "$target" ] || exit 0

# すでに送信欄がある（自分自身が送信欄、または送信欄が開いている）なら何もしない
grep -qxF "$target" "$boxes"/* 2>/dev/null && exit 0
live_box "$target" >/dev/null && exit 0

open_box "$target"
