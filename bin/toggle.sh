#!/usr/bin/env bash
# 送信欄を開く・閉じる。
#   選んでいるペインが送信欄なら、それを閉じる。
#   選んでいるペインに送信欄が開いていれば、それを閉じる。
#   どちらでもなければ、選んでいるペインを送り先にして、その下に送信欄を開く。
set -u
source "$(dirname "$0")/common.sh"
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

f="$(box_file "$focused")"
if [ -f "$f" ]; then
  box="$(cat "$f")"
  rm -f "$f"
  if pane_alive "$box"; then
    "$herdr" pane close "$box" >/dev/null 2>&1
    exit 0
  fi
fi

# 送信欄の高さ（送り先と送信欄を合わせた高さに対する割合）。config.toml の height で変えられる。
height="$(sed -n 's/^[[:space:]]*height[[:space:]]*=[[:space:]]*\([0-9.]*\).*/\1/p' "$config/config.toml" 2>/dev/null | head -1)"
height="${height:-0.2}"

res="$("$herdr" plugin pane open --plugin asaty94.sendbox --entrypoint box \
  --placement split --direction down --target-pane "$focused" \
  --env "SENDBOX_TARGET=$focused" --focus)" || { echo "$res" >&2; exit 1; }
box="$(jq -r '.result.plugin_pane.pane.pane_id // empty' <<<"$res")"
echo "$box" >"$f"

# 分割は半分ずつで開くので、境目を下げて送信欄を height の割合にする
[ -n "$box" ] && "$herdr" pane resize --pane "$box" --direction down --amount "$(awk -v h="$height" 'BEGIN{print 0.5-h}')" >/dev/null 2>&1
exit 0
