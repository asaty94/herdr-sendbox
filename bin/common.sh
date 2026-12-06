# box.sh と toggle.sh が共通で使う値。
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
herdr="${HERDR_BIN_PATH:-herdr}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
state="${HERDR_PLUGIN_STATE_DIR:-$HOME/.local/state/herdr/plugins/asaty94.sendbox}"
config="${HERDR_PLUGIN_CONFIG_DIR:-$HOME/.config/herdr/plugins/config/asaty94.sendbox}"
boxes="$state/boxes"   # 送り先ごとに、紐づく送信欄のペインIDを 1 ファイルで持つ
mkdir -p "$boxes"

# 送り先のペインIDを、ファイル名に使える形にする
box_file() { printf '%s/%s' "$boxes" "${1//[^A-Za-z0-9_-]/_}"; }

pane_alive() { "$herdr" pane get "$1" >/dev/null 2>&1; }
