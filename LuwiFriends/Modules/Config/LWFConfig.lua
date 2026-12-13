---@class LWFConfig
local LWFConfig = LWFLoader:CreateModule("LWFConfig")

---@type LWFConfigDefaults
local LWFConfigDefaults = LWFLoader:ImportModule("LWFConfigDefaults")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFWindow
local LWFWindow = LWFLoader:ImportModule("LWFWindow")

local LATEST_DB_VERSION = 1

local SCOPES = {
    global = "global",
    profile = "profile",
}

local function getScopeRoot(scope)
    if scope == SCOPES.global then
        return LWFConfig.db.global
    elseif scope == SCOPES.profile then
        return LWFConfig.db.profile
    end
    error("LWFConfig: unknown scope '" .. tostring(scope) .. "'", 3)
end

---@type table<string, string[]>
local pathCache = {}

local function splitPath(path)
    local cached = pathCache[path]
    if cached then return cached end
    local parts = {}
    for part in path:gmatch("[^%.]+") do
        parts[#parts + 1] = part
    end
    if #parts == 0 then
        error("LWFConfig: empty path", 3)
    end
    pathCache[path] = parts
    return parts
end

local function traverse(root, path, createMissing)
    local node = root
    for i = 1, #path - 1 do
        local key = path[i]
        if type(node[key]) ~= "table" then
            if createMissing then
                node[key] = {}
            else
                return nil, path[#path]
            end
        end
        node = node[key]
    end
    return node, path[#path]
end

function LWFConfig:Initialize()
    if self.db then
        return
    end
    local freshInstall = rawget(_G, "LWFConfigDB") == nil
    self.db = LibStub("AceDB-3.0"):New("LWFConfigDB", LWFConfigDefaults:Load())
    if freshInstall then self.db.global.dbVersion = LATEST_DB_VERSION end
    LWF.db = self.db
    self.db.RegisterCallback(self, "OnProfileChanged", "OnProfileChanged")
    self.db.RegisterCallback(self, "OnProfileCopied", "OnProfileChanged")
    self.db.RegisterCallback(self, "OnProfileReset", "OnProfileChanged")
    self:RunMigrations()
end

local function migrateProfile(profile, version, commit)
    if version < 1 then
        commit(1)
    end
end

function LWFConfig:RunMigrations()
    local profile = self.db.profile
    migrateProfile(profile, profile.dbVersion or self.db.global.dbVersion or 0, function(version)
        if version > (self.db.global.dbVersion or 0) then self.db.global.dbVersion = version end
    end)
    profile.dbVersion = LATEST_DB_VERSION
end

function LWFConfig:MigrateActiveProfile()
    local profile = self.db.profile
    local version = profile.dbVersion or LATEST_DB_VERSION
    if version < LATEST_DB_VERSION then migrateProfile(profile, version, function() end) end
    profile.dbVersion = LATEST_DB_VERSION
end

function LWFConfig:Get(path, scope)
    local root = getScopeRoot(scope or SCOPES.profile)
    local node, key = traverse(root, splitPath(path), false)
    if not node then
        return nil
    end
    return node[key]
end

function LWFConfig:Set(path, value, scope)
    local root = getScopeRoot(scope or SCOPES.profile)
    local node, key = traverse(root, splitPath(path), true)
    node[key] = value
    return value
end

function LWFConfig:UpdateProfileConfig(path, value)
    return self:Set(path, value, SCOPES.profile)
end

function LWFConfig:GetProfileConfig(path)
    return self:Get(path, SCOPES.profile)
end

function LWFConfig:GetGlobalConfig(path)
    return self:Get(path, SCOPES.global)
end

function LWFConfig:UpdateGlobalConfig(path, value)
    return self:Set(path, value, SCOPES.global)
end

---@param path string
---@param value any
function LWFConfig:Apply(path, value)
    self:UpdateProfileConfig(path, value)
    LWFMessageBus.shared:Fire("ConfigChanged", path, value)
end

function LWFConfig:OnProfileChanged()
    self:MigrateActiveProfile()
    LWFMessageBus.shared:Fire("ConfigChanged")
end

function LWFConfig:Open()
    LWFWindow:OpenSettings()
end
