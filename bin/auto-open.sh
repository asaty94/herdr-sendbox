#!/usr/bin/env bash
# worktree のワークスペースが開いたら、最初のペインの下に sendbox を開く（フォーカスは移さない）。
# worktree.created と worktree.opened の両方で呼ばれ、同時に動くこともある。
# どちらから呼ばれても、sendbox は 1 つだけ開く。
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

# reviewr も worktree を開いたときに右へ自動で開く。sendbox が先に開くと、reviewr の分割が
# sendbox の上だけにかかり、sendbox が画面の横幅いっぱいに広がってしまう。
# そこで reviewr が自動で開く設定なら、reviewr のペインが現れるまで（最大 5 秒）待つ。
reviewr_expected() {
  "$herdr" plugin list --json 2>/dev/null \
    | jq -e '.result.plugins[] | select(.plugin_id == "persiyanov.reviewr" and .enabled)' >/dev/null || return 1
  local dir
  dir="$("$herdr" plugin config-dir persiyanov.reviewr 2>/dev/null)"
  ! grep -Eq '^[[:space:]]*auto_open[[:space:]]*=[[:space:]]*false' "$dir/config.toml" 2>/dev/null
}
has_reviewr() {
  "$herdr" pane list --workspace "$ws" 2>/dev/null | jq -e 'any(.result.panes[]; .label == "reviewr")' >/dev/null
}
if reviewr_expected; then
  for _ in $(seq 50); do has_reviewr && break; sleep 0.1; done
fi

# 送り先は、ワークスペースの今のタブで最初に作られたペイン（番号がいちばん小さいもの）
target="$("$herdr" pane list --workspace "$ws" 2>/dev/null | jq -r '
  .result.panes as $p
  | ($p | map(select(.focused)) | .[0].tab_id // $p[0].tab_id) as $tab
  | $p | map(select(.tab_id == $tab and .label != "reviewr"))
  | sort_by(.pane_id | capture(":p(?<n>[0-9]+)$").n | tonumber)
  | .[0].pane_id // empty')"
[ -n "$target" ] || exit 0

# すでに sendbox がある（自分自身が sendbox、または sendbox が開いている）なら何もしない
grep -qxF "$target" "$boxes"/* 2>/dev/null && exit 0
live_box "$target" >/dev/null && exit 0

# sendbox の横幅が送り先より広い（sendbox のあとで送り先の横が分割された）ときは、開き直す
width() { "$herdr" pane layout --pane "$target" 2>/dev/null | jq -r --arg id "$1" '.result.layout.panes[] | select(.pane_id == $id) | .rect.width'; }
for attempt in 1 2; do
  open_box "$target" || exit 1
  sleep 1.5
  box="$(live_box "$target")" || exit 0
  [ "$(width "$box")" = "$(width "$target")" ] && exit 0
  [ "$attempt" = 2 ] && exit 0
  rm -f "$(box_file "$target")"
  "$herdr" pane close "$box" >/dev/null 2>&1
  sleep 0.3
done
