-- 送信欄（sendbox）の micro プラグイン。
-- Enter で書いた文章を送り先へ送り、送れたら欄を空にする。改行は bindings.json の Ctrl+J。
VERSION = "0.1.0"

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
    micro.InfoBar():Message("送信しました")
    return true
end
