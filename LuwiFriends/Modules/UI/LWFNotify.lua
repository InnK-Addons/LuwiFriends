---@class LWFNotify
local LWFNotify = LWFLoader:CreateModule("LWFNotify")

---@type LWFStore
local LWFStore = LWFLoader:ImportModule("LWFStore")
---@type LWFServer
local LWFServer = LWFLoader:ImportModule("LWFServer")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")
---@type LWFSkin
local LWFSkin = LWFLoader:ImportModule("LWFSkin")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")

local function onPresence(name, status, old)
    if not old or old == status or LWFServer:IsServer(name) then return end
    if status ~= "online" and status ~= "offline" then return end
    if old ~= "online" and status ~= "online" then return end
    local p = LWFStore:FindByChar(name, LWFStore:Me())
    if not p then return end
    if LWFConfig:GetProfileConfig("notify.chat") then
        local title = LWFStore:Title(p)
        local who = "|Hplayer:" .. name .. "|h[" .. name .. "]|h" .. (title ~= name and (" (" .. title .. ")") or "")
        local text = status == "online" and (who .. " входит в игру.") or (who .. " выходит из игры.")
        DEFAULT_CHAT_FRAME:AddMessage("|c" .. LWFSkin:AccentHex() .. "[LuwiFriends]|r " .. text, 1, 1, 0)
    end
    if status == "online" and LWFConfig:GetProfileConfig("notify.sound") then
        pcall(PlaySound, "FriendJoinGame")
    end
end

function LWFNotify:Initialize()
    LWFMessageBus.shared:RegisterRepeating("PresenceChanged", onPresence)
end

return LWFNotify
