# box.sh と toggle.sh が共通で使う値。
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
herdr="${HERDR_BIN_PATH:-herdr}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state="${HERDR_PLUGIN_STATE_DIR:-$HOME/.local/state/herdr/plugins/asaty94.sendbox}"
config="${HERDR_PLUGIN_CONFIG_DIR:-$HOME/.config/herdr/plugins/config/asaty94.sendbox}"
boxes="$state/boxes"   # 送り先ごとに、紐づく sendbox のペインIDを 1 ファイルで持つ
mkdir -p "$boxes"

# 送り先のペインIDを、ファイル名に使える形にする
box_file() { printf '%s/%s' "$boxes" "${1//[^A-Za-z0-9_-]/_}"; }

pane_alive() { "$herdr" pane get "$1" >/dev/null 2>&1; }

# プラグインの config.toml から key = value の値を読む。無ければ $2 を返す。
conf_get() {
  local v
  v="$(sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\{0,1\}\([^\"#[:space:]]*\).*/\1/p" "$config/config.toml" 2>/dev/null | head -1)"
  printf '%s' "${v:-$2}"
}

# 送り先に紐づく sendbox が開いていれば、そのペインIDを出す
live_box() {
  local f box
  f="$(box_file "$1")"
  [ -f "$f" ] || return 1
  box="$(cat "$f")"
  if pane_alive "$box"; then printf '%s' "$box"; else rm -f "$f"; return 1; fi
}

# 送り先の下に sendbox を開く。$2 が focus ならフォーカスを sendbox に移す。
open_box() {
  local target="$1" focus="--no-focus" height res box
  [ "${2:-}" = "focus" ] && focus="--focus"
  # 高さは、送り先と sendbox を合わせた高さに対する割合
  height="$(conf_get height 0.2)"
  res="$("$herdr" plugin pane open --plugin asaty94.sendbox --entrypoint box \
    --placement split --direction down --target-pane "$target" \
    --env "SENDBOX_TARGET=$target" "$focus")" || { echo "$res" >&2; return 1; }
  box="$(jq -r '.result.plugin_pane.pane.pane_id // empty' <<<"$res")"
  [ -n "$box" ] || return 1
  echo "$box" >"$(box_file "$target")"
  # 分割は半分ずつで開くので、境目を下げて sendbox を height の割合にする
  "$herdr" pane resize --pane "$box" --direction down \
    --amount "$(awk -v h="$height" 'BEGIN{print 0.5-h}')" >/dev/null 2>&1
  return 0
}

# 閉じた sendbox の記録を消す（ワークスペースごと閉じたときなどに残る）
sweep_boxes() {
  local f
  for f in "$boxes"/*; do
    [ -f "$f" ] || continue
    pane_alive "$(cat "$f")" || rm -f "$f"
  done
}
