-- sendbox の micro プラグイン。
-- Enter で書いた文章を送り先へ送り、送れたら欄を空にする。改行は bindings.json の Ctrl+J。
-- 最下行（micro のステータス行）は右端の [ ▼ ]・[ ▲ ] だけを出すボタンの行。押すと畳む・広げる。
-- 送れなかった理由も、この行の左に出す。
-- マウスで選んだ範囲は、ボタンを離したときにクリップボードへコピーする。
VERSION = "0.3.0"

local micro = import("micro")
local shell = import("micro/shell")
local util = import("micro/util")
local os = import("os")

-- ボタンの文字。▼ は畳む、▲ は広げる。どちらも同じ幅なので、位置は変わらない。
local FOLD = "[ ▼ ]"
local UNFOLD = "[ ▲ ]"
local BUTTON_WIDTH = 5

-- ボタンの行の左に出す文。送れなかった理由を出し、次に書き始めたら消す。
local message = ""

local function folded()
    local path = os.Getenv("SENDBOX_FOLDED")
    if path == "" then
        return false
    end
    local _, err = os.Stat(path)
    return err == nil
end

function button(b)
    if folded() then
        return UNFOLD .. " "
    end
    return FOLD .. " "
end

function status(b)
    if message == "" then
        return ""
    end
    return " " .. message
end

function init()
    micro.SetStatusInfoFn("sendbox.button")
    micro.SetStatusInfoFn("sendbox.status")
end

function send(bp)
    local text = util.String(bp.Buf:Bytes())
    if string.match(text, "^%s*$") then
        return true
    end
    local script = os.Getenv("SENDBOX_SEND")
    local target = os.Getenv("SENDBOX_TARGET")
    local out, err = shell.ExecCommand("bash", script, target, text)
    if err ~= nil then
        message = string.gsub(out, "%s+$", "")
        return true
    end
    message = ""
    bp.Buf:Remove(bp.Buf:Start(), bp.Buf:End())
    return true
end

function onRune(bp, r)
    message = ""
end

-- ボタンの行の右端を押したら、畳む・広げる。それ以外の場所はふつうのクリックとして扱う
-- （bindings.json で、false を返したら MousePress に進む）。
function click(bp, e)
    local x, y = e:Position()
    local v = bp:GetView()
    if y ~= v.Y + v.Height - 1 or x < v.X + v.Width - BUTTON_WIDTH - 1 then
        return false
    end
    shell.ExecCommand("bash", os.Getenv("SENDBOX_FOLD"), os.Getenv("HERDR_PANE_ID"))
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
