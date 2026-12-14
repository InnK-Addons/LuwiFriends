---@class LWFEventHandler
local LWFEventHandler = LWFLoader:CreateModule("LWFEventHandler")
local private = LWFEventHandler.private

---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")

---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")

local CUSTOM_EVENTS = {
    PLAYER_INVISIBLE_STATE = true,
}

local SILENT_EVENTS = {
    COMBAT_LOG_EVENT_UNFILTERED = true,
}

private.frame = nil
private.registered = {}

local function logEvent(event, ...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring(select(i, ...))
    end
    local args = table.concat(parts, ", ")
    LWFDebug:Log("WOW_EVENT", event .. (args ~= "" and (" (" .. args .. ")") or ""))
end

local function onEvent(_, event, ...)
    if LWFDebug:IsEnabled() and not SILENT_EVENTS[event] then
        logEvent(event, ...)
    end
    LWFMessageBus.shared:Fire(event, ...)
end

function LWFEventHandler:Initialize()
    if private.frame then return end

    private.frame = CreateFrame("Frame")
    private.frame:SetScript("OnEvent", onEvent)
end

---@param event string
function LWFEventHandler:Register(event)
    if private.registered[event] then return end

    local frame = private.frame
    if CUSTOM_EVENTS[event] then
        if not frame.RegisterCustomEvent then
            LWFDebug:Log("ERROR", "RegisterCustomEvent недоступен, событие " .. event .. " не будет приходить")
            return
        end
        frame:RegisterCustomEvent(event)
    else
        frame:RegisterEvent(event)
    end
    private.registered[event] = true
end

---@param event string
---@param callback function
function LWFEventHandler:Subscribe(event, callback)
    self:Register(event)
    LWFMessageBus.shared:RegisterRepeating(event, callback)
end

---@param event string
---@param callback function
function LWFEventHandler:Unsubscribe(event, callback)
    LWFMessageBus.shared:UnregisterRepeating(event, callback)
end
