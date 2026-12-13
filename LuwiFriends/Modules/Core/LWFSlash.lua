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

function LWFSlash:RegisterCommands()
    LWF:RegisterChatCommand("lwf", function(input)
        LWFSlash:HandleCommand(input)
    end)
end

---@param input string|nil
function LWFSlash:HandleCommand(input)
    input = input and input:match("^%s*(.-)%s*$") or ""

    if input == "" or input == "config" or input == "settings" then
        LWFConfig:Open()
        return
    end

    if input == "minimap" or input == "minimap show" then
        LWFMinimapButton:Show()
        LWF:Print("кнопка на миникарте включена.")
        return
    end

    if input == "minimap hide" then
        LWFMinimapButton:Hide()
        LWF:Print("кнопка на миникарте скрыта.")
        return
    end

    if input == "version" or input == "ver" then
        LWF:Print(LWFLib:GetAddonVersionString())
        return
    end

    if input == "help" or input == "?" then
        LWFSlash:PrintHelp()
        return
    end

    if input == "debug" then
        LWFDebug:Toggle()
        return
    end

    if input == "log" then
        LWFDebug:ToggleWindow()
        return
    end

    local dumpCount = input:match("^dump%s*(%d*)$")
    if dumpCount then
        LWFDebug:DumpToChat(tonumber(dumpCount) or 20)
        return
    end

    if input == "clear" then
        LWFDebug:Clear()
        LWF:Print("Лог очищен.")
        return
    end

    LWF:Print("Неизвестная команда. |cff00ff00/lwf help|r")
end

function LWFSlash:PrintHelp()
    LWF:Print(LWFLib:GetAddonVersionString())
    LWF:Print("|cff00ff00/lwf|r - открыть настройки")
    LWF:Print("|cff00ff00/lwf minimap|r - показать кнопку на миникарте")
    LWF:Print("|cff00ff00/lwf minimap hide|r - скрыть кнопку на миникарте")
    LWF:Print("|cff00ff00/lwf debug|r - вкл/выкл дебаг-логи")
    LWF:Print("|cff00ff00/lwf log|r - открыть окно логов")
    LWF:Print("|cff00ff00/lwf dump [N]|r - вывести последние N логов в чат")
    LWF:Print("|cff00ff00/lwf clear|r - очистить лог")
    LWF:Print("|cff00ff00/lwf version|r - версия аддона")
    LWF:Print("|cff00ff00/lwf help|r - эта справка")
end
