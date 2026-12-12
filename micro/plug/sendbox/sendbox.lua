-- sendbox の micro プラグイン。
-- Enter で書いた文章を送り先の入力欄へ届け（送信はしない）、届けられたら sendbox を空にする。
-- フォーカスを送り先へ移すのは send.sh。改行は bindings.json の Ctrl+J。
-- マウスで選んだ範囲は、ボタンを離したときにクリップボードへコピーする。
VERSION = "0.4.0"

local micro = import("micro")
local shell = import("micro/shell")
local util = import("micro/util")
local os = import("os")

function send(bp)
    local text = util.String(bp.Buf:Bytes())
    if string.match(text, "^%s*$") then
        return true
    end
    local script = os.Getenv("SENDBOX_SEND")
    local target = os.Getenv("SENDBOX_TARGET")
    local out, err = shell.ExecCommand("bash", script, target, text)
    if err ~= nil then
        micro.InfoBar():Error(string.gsub(out, "%s+$", ""))
        return true
    end
    bp.Buf:Remove(bp.Buf:Start(), bp.Buf:End())
    return true
end

-- マウスのボタンを離したとき、範囲が選ばれていればコピーする。
-- コピー先は settings.json の clipboard = "terminal"（OSC52）。「コピーしました」は出さない。
function copySelection(bp)
    if bp.Cursor:HasSelection() then
        bp:Copy()
        micro.InfoBar():Reset()
    end
    return true
end
