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
---@type LWFLegacy
local LWFLegacy = LWFLoader:ImportModule("LWFLegacy")
---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFServer
local LWFServer = LWFLoader:ImportModule("LWFServer")
---@type LWFWho
local LWFWho = LWFLoader:ImportModule("LWFWho")
---@type LWFPresence
local LWFPresence = LWFLoader:ImportModule("LWFPresence")
---@type LWFIgnore
local LWFIgnore = LWFLoader:ImportModule("LWFIgnore")
---@type LWFNotify
local LWFNotify = LWFLoader:ImportModule("LWFNotify")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")
---@type LWFTrash
local LWFTrash = LWFLoader:ImportModule("LWFTrash")
---@type LWFUnitMenu
local LWFUnitMenu = LWFLoader:ImportModule("LWFUnitMenu")
---@type LWFFriendsHook
local LWFFriendsHook = LWFLoader:ImportModule("LWFFriendsHook")
---@type LWFSettings
local LWFSettings = LWFLoader:ImportModule("LWFSettings")

---@param module table
---@param method string
---@param ... any
local function start(module, method, ...)
    local ok, err = pcall(module[method], module, ...)
    if not ok then geterrorhandler()(err) end
end

function LWF:OnInitialize()
    LWFConfig:Initialize()
    start(LWFSlash, "RegisterCommands")
    if LWFLegacy:IsLegacy() then
        self.legacy = true
        return
    end
    start(LWFEventHandler, "Initialize")
    start(LWFDebug, "HookMessageBus", LWFMessageBus.shared)
    start(LWFMinimapButton, "Initialize")
end

function LWF:OnEnable()
    if self.legacy then
        LWFLegacy:Warn()
        LWFLegacy:ShowWindow()
        return
    end
    start(LWFStore, "Initialize")
    start(LWFServer, "Initialize")
    start(LWFWho, "Initialize")
    start(LWFPresence, "Initialize")
    start(LWFIgnore, "Initialize")
    start(LWFNotify, "Initialize")
    start(LWFWindow, "Initialize")
    start(LWFTrash, "Initialize")
    start(LWFUnitMenu, "Initialize")
    start(LWFFriendsHook, "Initialize")
    start(LWFSettings, "Initialize")
end

function LWF:OnDisable()
end
