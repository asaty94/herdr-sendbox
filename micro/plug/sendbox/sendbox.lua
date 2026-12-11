-- sendbox の micro プラグイン。
-- Enter で書いた文章を送り先へ送り、送れたら欄を空にする。改行は bindings.json の Ctrl+J。
-- マウスで選んだ範囲は、ボタンを離したときにクリップボードへコピーする。
-- 1 行目で ↑、最終行で ↓ を押すと、送った文章の履歴を呼び出す。
VERSION = "0.2.0"

local micro = import("micro")
local shell = import("micro/shell")
local util = import("micro/util")
local os = import("os")
local ioutil = import("ioutil")

-- 履歴をたどっているあいだの状態。idx が nil なら、たどっていない。
local hist = {}
local idx = nil
local draft = ""

local function bufText(bp)
    return util.String(bp.Buf:Bytes())
end

local function setText(bp, text, atEnd)
    bp.Cursor:ResetSelection()
    bp.Buf:Remove(bp.Buf:Start(), bp.Buf:End())
    bp.Buf:Insert(bp.Buf:Start(), text)
    if atEnd then
        bp.Cursor:GotoLoc(bp.Buf:End())
    else
        bp.Cursor:GotoLoc(bp.Buf:Start())
    end
    bp:Relocate()
end

-- 履歴のファイルは 1 行に 1 件。文章の中の \ と改行は send.sh が \\ と \n にしている。
local function loadHistory()
    hist = {}
    local path = os.Getenv("SENDBOX_HISTORY")
    if path == "" then
        return
    end
    local data, err = ioutil.ReadFile(path)
    if err ~= nil then
        return
    end
    for line in string.gmatch(util.String(data), "[^\n]+") do
        local text = string.gsub(line, "\\(.)", function(c)
            if c == "n" then
                return "\n"
            end
            return c
        end)
        table.insert(hist, text)
    end
end

function send(bp)
    local text = bufText(bp)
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
    idx = nil
    draft = ""
    return true
end

-- 1 行目で ↑: ひとつ古い履歴へ。たどり始めるときは、書いていた文章を覚えておく。
function preCursorUp(bp)
    if bp.Cursor.Y ~= 0 then
        return true
    end
    if idx == nil then
        loadHistory()
        if #hist == 0 then
            return true
        end
        draft = bufText(bp)
        idx = #hist + 1
    end
    if idx <= 1 then
        return true
    end
    idx = idx - 1
    setText(bp, hist[idx], false)
    return false
end

-- 最終行で ↓: ひとつ新しい履歴へ。いちばん新しい履歴の先は、書いていた文章に戻る。
function preCursorDown(bp)
    if idx == nil or bp.Cursor.Y ~= bp.Buf:LinesNum() - 1 then
        return true
    end
    idx = idx + 1
    if idx > #hist then
        idx = nil
        setText(bp, draft, true)
    else
        setText(bp, hist[idx], true)
    end
    return false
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
