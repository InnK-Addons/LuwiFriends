---@class LWFMinimapButton
local LWFMinimapButton = LWFLoader:CreateModule("LWFMinimapButton")
local private = LWFMinimapButton.private

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")

---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local ICON = "Interface\\Icons\\INV_ValentinesCandy"

private.dataObject = nil
private.db = {}

function LWFMinimapButton:Initialize()
    if private.dataObject then return end

    private.db = LWFConfig:GetGlobalConfig("minimap")
    if type(private.db) ~= "table" then
        private.db = { hide = false }
        LWFConfig:UpdateGlobalConfig("minimap", private.db)
    end
    if private.db.minimapPos == nil then
        private.db.minimapPos = 220
    end

    private.dataObject = LibStub("LibDataBroker-1.1"):NewDataObject(LWFLib.AddonName, {
        type = "launcher",
        label = LWFLib.AddonName,
        icon = ICON,
        OnClick = function(_, button)
            if button == "RightButton" then
                LWFConfig:Open()
            elseif not LWF.legacy then
                LWFWindow:Toggle()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:SetText(LWFLib.Title, 1, 1, 1)
            tooltip:AddLine("ЛКМ - список друзей", 0.9, 0.9, 0.9)
            tooltip:AddLine("ПКМ - настройки", 0.9, 0.9, 0.9)
        end,
    })

    LibStub("LibDBIcon-1.0"):Register(LWFLib.AddonName, private.dataObject, private.db)
end

function LWFMinimapButton:Show()
    private.db.hide = false
    LWFConfig:UpdateGlobalConfig("minimap", private.db)
    LibStub("LibDBIcon-1.0"):Show(LWFLib.AddonName)
end

function LWFMinimapButton:Hide()
    private.db.hide = true
    LWFConfig:UpdateGlobalConfig("minimap", private.db)
    LibStub("LibDBIcon-1.0"):Hide(LWFLib.AddonName)
end

---@return boolean
function LWFMinimapButton:IsHidden()
    return private.db.hide == true
end
