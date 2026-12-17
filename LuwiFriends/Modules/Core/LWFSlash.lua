---@class LWFSlash
local LWFSlash = LWFLoader:CreateModule("LWFSlash")

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFMinimapButton
local LWFMinimapButton = LWFLoader:ImportModule("LWFMinimapButton")
---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")
---@type LWFLegacy
local LWFLegacy = LWFLoader:ImportModule("LWFLegacy")
---@type LWFNotify
local LWFNotify = LWFLoader:ImportModule("LWFNotify")
---@type LWFPages
local LWFPages = LWFLoader:ImportModule("LWFPages")

function LWFSlash:RegisterCommands()
    LWF:RegisterChatCommand("lwf", function(input)
        LWFSlash:HandleCommand(input)
    end)
end

---@param input string|nil
function LWFSlash:HandleCommand(input)
    input = input and input:match("^%s*(.-)%s*$") or ""
    local cmd, rest = input:match("^(%S*)%s*(.-)$")
    cmd = LWFLib:Lower(cmd or "")

    if LWF.legacy and cmd ~= "legacy" and cmd ~= "version" and cmd ~= "ver" then
        LWFLegacy:Warn()
        return
    end

    if cmd == "" then
        LWFWindow:Toggle()
    elseif cmd == "config" or cmd == "settings" then
        LWFConfig:Open()
    elseif cmd == "add" then
        LWFWindow:OpenAdd(rest ~= "" and rest or nil)
    elseif cmd == "ignore" then
        LWFPages:OpenIgnoreAdd(rest ~= "" and rest or nil)
    elseif cmd == "move" then
        LWFNotify:ToggleMover()
    elseif cmd == "legacy" then
        LWFLegacy:ShowWindow()
    elseif cmd == "minimap" then
        if rest == "hide" then
            LWFMinimapButton:Hide()
            LWF:Print("кнопка на миникарте скрыта.")
        else
            LWFMinimapButton:Show()
            LWF:Print("кнопка на миникарте включена.")
        end
    elseif cmd == "version" or cmd == "ver" then
        LWF:Print(LWFLib:GetAddonVersionString())
    elseif cmd == "help" or cmd == "?" then
        LWFSlash:PrintHelp()
    elseif cmd == "debug" then
        LWFDebug:Toggle()
    elseif cmd == "log" then
        LWFDebug:ToggleWindow()
    elseif cmd == "dump" then
        LWFDebug:DumpToChat(tonumber(rest) or 20)
    elseif cmd == "clear" then
        LWFDebug:Clear()
        LWF:Print("Лог очищен.")
    else
        LWF:Print("Неизвестная команда. |cff00ff00/lwf help|r")
    end
end

function LWFSlash:PrintHelp()
    LWF:Print(LWFLib:GetAddonVersionString())
    LWF:Print("|cff00ff00/lwf|r - открыть список друзей")
    LWF:Print("|cff00ff00/lwf add Имя|r - добавить друга")
    LWF:Print("|cff00ff00/lwf ignore Имя|r - добавить в чёрный список")
    LWF:Print("|cff00ff00/lwf config|r - настройки")
    LWF:Print("|cff00ff00/lwf minimap|r / |cff00ff00/lwf minimap hide|r - кнопка на миникарте")
    LWF:Print("|cff00ff00/lwf move|r - передвинуть всплывашки")
    LWF:Print("|cff00ff00/lwf legacy|r - показать окошко про Dragonflight UI")
    LWF:Print("|cff00ff00/lwf debug|r, |cff00ff00log|r, |cff00ff00dump [N]|r, |cff00ff00clear|r - отладка")
    LWF:Print("|cff00ff00/lwf version|r - версия аддона")
end
