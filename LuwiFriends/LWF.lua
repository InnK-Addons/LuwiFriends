local ADDON_NAME = ...

---@class LWF
LWF = LibStub("AceAddon-3.0"):NewAddon(ADDON_NAME, "AceConsole-3.0")

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFEventHandler
local LWFEventHandler = LWFLoader:ImportModule("LWFEventHandler")
---@type LWFSlash
local LWFSlash = LWFLoader:ImportModule("LWFSlash")
---@type LWFMinimapButton
local LWFMinimapButton = LWFLoader:ImportModule("LWFMinimapButton")
---@type LWFDebug
local LWFDebug = LWFLoader:ImportModule("LWFDebug")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")

---@param module table
---@param method string
---@param ... any
local function start(module, method, ...)
    local ok, err = pcall(module[method], module, ...)
    if not ok then geterrorhandler()(err) end
end

function LWF:OnInitialize()
    LWFConfig:Initialize()
    start(LWFEventHandler, "Initialize")
    start(LWFSlash, "RegisterCommands")
    start(LWFMinimapButton, "Initialize")
    start(LWFDebug, "HookMessageBus", LWFMessageBus.shared)
end

function LWF:OnEnable()
end

function LWF:OnDisable()
end
