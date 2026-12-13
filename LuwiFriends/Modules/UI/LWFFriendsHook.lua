---@class LWFFriendsHook
local LWFFriendsHook = LWFLoader:CreateModule("LWFFriendsHook")
local private = LWFFriendsHook.private

---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

private.suppress = false

local function friendsTabShown()
    if PanelTemplates_GetSelectedTab(FriendsFrame) ~= 1 then return false end
    local header = FriendsTabHeader
    if not header or header.friendsTabID == nil then return true end
    return header.selectedTab == nil or header.selectedTab == header.friendsTabID
end

local function onShow()
    if private.suppress or not LWFConfig:GetProfileConfig("general.replaceFriendsFrame") then return end
    if not friendsTabShown() then return end
    HideUIPanel(FriendsFrame)
    LWFWindow:Toggle()
end

function LWFFriendsHook:Initialize()
    if not FriendsFrame then return end
    FriendsFrame:HookScript("OnShow", onShow)
end

function LWFFriendsHook:OpenStandard()
    private.suppress = true
    if FriendsFrame:IsShown() then
        PanelTemplates_SetTab(FriendsFrame, 1)
    else
        ToggleFriendsFrame(1)
    end
    private.suppress = false
end

return LWFFriendsHook
