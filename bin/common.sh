# box.sh・toggle.sh・auto-open.sh・fold.sh が共通で使う値と処理。
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
herdr="${HERDR_BIN_PATH:-herdr}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state="${HERDR_PLUGIN_STATE_DIR:-$HOME/.local/state/herdr/plugins/asaty94.sendbox}"
config="${HERDR_PLUGIN_CONFIG_DIR:-$HOME/.config/herdr/plugins/config/asaty94.sendbox}"
boxes="$state/boxes"   # 送り先ごとに、紐づく sendbox のペインIDを 1 ファイルで持つ
folded="$state/folded" # 畳んでいる sendbox の印
mkdir -p "$boxes" "$folded"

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

# 畳んでいる sendbox の印。sendbox ごとに 1 ファイルで、中身はその sendbox のペインID。
fold_file() { printf '%s/%s' "$folded" "${1//[^A-Za-z0-9_-]/_}"; }

# sendbox の高さを、真上のペインと合わせた高さに対する割合 $2 にする。
# herdr の分割は 1 割〜9 割に収まるので、0 を渡すといちばん低くなる。
# resize は向きに指定した辺を外へ動かす（--amount の符号は使われない）。
# そこで、広げるときは sendbox の上の辺を上げ、縮めるときは真上のペインの下の辺を下げる。
resize_box() {
  local box="$1" want="$2" res above d
  res="$("$herdr" pane neighbor --pane "$box" --direction up 2>/dev/null)" || return 1
  above="$(jq -r '.result.neighbor.neighbor_pane_id // empty' <<<"$res")"
  [ -n "$above" ] || return 1
  # sendbox を下側に持つ分割のうち、いちばん内側のものの比率（上側の割合）
  d="$(jq -r --arg id "$box" --arg want "$want" '
    .result.neighbor.layout as $l
    | ($l.panes[] | select(.pane_id == $id) | .rect) as $b
    | [$l.splits[] | select(.direction == "down"
        and .rect.x <= $b.x and .rect.x + .rect.width >= $b.x + $b.width
        and .rect.y < $b.y and .rect.y + .rect.height == $b.y + $b.height)]
    | min_by(.rect.height) | .ratio // empty
    | (1 - ($want | tonumber)) - .' <<<"$res")"
  [ -n "$d" ] || return 1
  if awk -v d="$d" 'BEGIN{exit !(d > 0)}'; then
    "$herdr" pane resize --pane "$above" --direction down --amount "$d" >/dev/null 2>&1
  else
    "$herdr" pane resize --pane "$box" --direction up --amount "$(awk -v d="$d" 'BEGIN{print -d}')" >/dev/null 2>&1
  fi
}

# sendbox を畳む・広げる（今と逆の状態にする）。印を先に書くので、
# 高さが変わって micro が描き直すときには、ボタンの向きも変わっている。
toggle_fold() {
  local box="$1" f
  f="$(fold_file "$box")"
  # 高さを変えられなかったときは印を戻し、ボタンの向きと高さを食い違わせない
  if [ -f "$f" ]; then
    rm -f "$f"
    resize_box "$box" "$(conf_get height 0.2)" || echo "$box" >"$f"
  else
    echo "$box" >"$f"
    resize_box "$box" 0 || rm -f "$f"
  fi
}

# 閉じた sendbox の記録を消す（ワークスペースごと閉じたときなどに残る）
sweep_boxes() {
  local f
  for f in "$boxes"/* "$folded"/*; do
    [ -f "$f" ] || continue
    pane_alive "$(cat "$f")" || rm -f "$f"
  done
}
