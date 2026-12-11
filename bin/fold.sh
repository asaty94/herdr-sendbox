#!/usr/bin/env bash
# sendbox を畳む・広げる。sendbox のボタン（micro）から呼ぶ。使い方: fold.sh <sendbox のペインID>
set -u
source "$(dirname "$0")/common.sh"
[ -n "${1:-}" ] || exit 1
toggle_fold "$1"
