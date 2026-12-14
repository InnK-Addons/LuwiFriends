---@class LWFStore
local LWFStore = LWFLoader:CreateModule("LWFStore")
local private = LWFStore.private

---@type LWFLib
local LWFLib = LWFLoader:ImportModule("LWFLib")
---@type LWFMessageBus
local LWFMessageBus = LWFLoader:ImportModule("LWFMessageBus")
---@type LWFConfig
local LWFConfig = LWFLoader:ImportModule("LWFConfig")

local DB_VERSION = 1
local TRASH_SECONDS = 7 * 86400
LWFStore.GROUP_NAME_MAX = 24

local function groupName(name)
    name = name and name:match("^%s*(.-)%s*$") or ""
    return (LWFLib:Cut(name, LWFStore.GROUP_NAME_MAX):match("^(.-)%s*$"))
end

---@class LWFPerson
---@field id number
---@field title string|nil
---@field chars string[]
---@field note string|nil
---@field group number|nil
---@field owner string|nil
---@field expanded boolean|nil
---@field added number

local function copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = copy(v) end
    return c
end

local function changed()
    LWFMessageBus.shared:Fire("DataChanged")
end

function LWFStore:Initialize()
    LWFDataDB = type(LWFDataDB) == "table" and LWFDataDB or {}
    LWFDataDB.version = LWFDataDB.version or DB_VERSION
    LWFDataDB.realms = LWFDataDB.realms or {}
    local realm = LWFLib:Realm()
    local R = LWFDataDB.realms[realm] or {}
    R.nextId = R.nextId or 1
    R.people = R.people or {}
    R.chars = R.chars or {}
    R.groups = R.groups or {}
    R.trash = R.trash or {}
    R.snapshots = R.snapshots or {}
    R.ungrouped = R.ungrouped or { collapsed = false }
    LWFDataDB.realms[realm] = R
    for _, g in pairs(R.groups) do
        local short = groupName(g.name)
        if short ~= "" then g.name = short end
    end
    private.R = R
    private.me = LWFLib:Me()
    self:PurgeTrash()
end

---@return table
function LWFStore:Data()
    return private.R
end

---@return string
function LWFStore:Me()
    return private.me
end

---@param p LWFPerson
---@param viewer string
---@return boolean
function LWFStore:IsVisible(p, viewer)
    return p.owner == nil or p.owner == viewer
end

---@param viewer string
---@return LWFPerson[]
function LWFStore:People(viewer)
    local list = {}
    for _, p in pairs(private.R.people) do
        if self:IsVisible(p, viewer) then list[#list + 1] = p end
    end
    return list
end

---@param name string
---@param viewer string
---@return LWFPerson|nil
function LWFStore:FindByChar(name, viewer)
    local key = LWFLib:Lower(name)
    for _, p in pairs(private.R.people) do
        if self:IsVisible(p, viewer) then
            for _, c in ipairs(p.chars) do
                if LWFLib:Lower(c) == key then return p end
            end
        end
    end
    return nil
end

---@param name string
---@return table
function LWFStore:Char(name)
    local c = private.R.chars[name]
    if not c then
        c = {}
        private.R.chars[name] = c
    end
    return c
end

---@param p LWFPerson
---@return string
function LWFStore:Title(p)
    return p.title or p.chars[1] or "?"
end

---@param name string
---@param opts table|nil
---@return LWFPerson|nil, string|nil
function LWFStore:Add(name, opts)
    opts = opts or {}
    name = LWFLib:NormalizeName(name)
    if name == "" then return nil, "empty" end
    if LWFLib:Lower(name) == LWFLib:Lower(private.me) then return nil, "self" end
    local scope = opts.scope or LWFConfig:GetProfileConfig("general.newScope")
    local owner = scope ~= "global" and (opts.owner or private.me) or nil
    local existing = self:FindByChar(name, owner or private.me)
    if existing then return existing, "exists" end
    local R = private.R
    local p = {
        id = R.nextId,
        chars = { name },
        note = opts.note ~= "" and opts.note or nil,
        group = opts.group,
        owner = owner,
        added = time(),
    }
    R.nextId = R.nextId + 1
    R.people[p.id] = p
    self:Char(name)
    if not opts.silent then changed() end
    return p
end

---@param p LWFPerson
---@param server string[]|nil
function LWFStore:Remove(p, server)
    local R = private.R
    R.people[p.id] = nil
    table.insert(R.trash, 1, { person = copy(p), at = time(), server = server and #server > 0 and server or nil })
    changed()
end

---@param index number
---@return LWFPerson|nil, table|nil
function LWFStore:Restore(index)
    local R = private.R
    local entry = table.remove(R.trash, index)
    if not entry then return nil end
    local p = entry.person
    local viewer = p.owner or private.me
    for i = #p.chars, 1, -1 do
        if self:FindByChar(p.chars[i], viewer) then table.remove(p.chars, i) end
    end
    if #p.chars == 0 then
        changed()
        return nil, entry
    end
    p.id = R.nextId
    R.nextId = R.nextId + 1
    if p.group and not R.groups[p.group] then p.group = nil end
    R.people[p.id] = p
    changed()
    return p, entry
end

---@param index number|nil
function LWFStore:Forget(index)
    if index then
        table.remove(private.R.trash, index)
    else
        wipe(private.R.trash)
    end
    changed()
end

function LWFStore:PurgeTrash()
    local trash = private.R.trash
    local now = time()
    for i = #trash, 1, -1 do
        if now - (trash[i].at or 0) > TRASH_SECONDS then table.remove(trash, i) end
    end
end

---@param p LWFPerson
---@param note string|nil
function LWFStore:SetNote(p, note)
    p.note = note and note ~= "" and note or nil
    changed()
end

---@param p LWFPerson
---@param title string|nil
function LWFStore:SetTitle(p, title)
    title = title and title:match("^%s*(.-)%s*$") or ""
    p.title = title ~= "" and title ~= p.chars[1] and title or nil
    changed()
end

---@param p LWFPerson
---@param group number|nil
function LWFStore:SetGroup(p, group)
    p.group = group
    changed()
end

---@param p LWFPerson
---@param global boolean
---@return boolean, string|nil
function LWFStore:SetGlobal(p, global)
    local owner = not global and private.me or nil
    for _, c in ipairs(p.chars) do
        local other = self:FindByChar(c, owner or private.me)
        if other and other ~= p then return false, c end
    end
    p.owner = owner
    changed()
    return true
end

---@param p LWFPerson
---@param name string
---@return boolean, string|nil
function LWFStore:AddChar(p, name)
    name = LWFLib:NormalizeName(name)
    if name == "" then return false, "empty" end
    local other = self:FindByChar(name, p.owner or private.me)
    if other then return false, other == p and "same" or "exists" end
    p.chars[#p.chars + 1] = name
    self:Char(name)
    changed()
    return true
end

---@param src LWFPerson
---@param dst LWFPerson
function LWFStore:Merge(src, dst)
    for _, c in ipairs(src.chars) do dst.chars[#dst.chars + 1] = c end
    if not dst.title and src.title then dst.title = src.title end
    if not dst.note and src.note then dst.note = src.note end
    if not dst.group and src.group then dst.group = src.group end
    dst.expanded = true
    private.R.people[src.id] = nil
    changed()
end

---@param p LWFPerson
---@param name string
---@return LWFPerson|nil
function LWFStore:Split(p, name)
    if #p.chars < 2 then return nil end
    for i, c in ipairs(p.chars) do
        if c == name then
            table.remove(p.chars, i)
            local R = private.R
            local n = { id = R.nextId, chars = { name }, group = p.group, owner = p.owner, added = time() }
            R.nextId = R.nextId + 1
            R.people[n.id] = n
            changed()
            return n
        end
    end
    return nil
end

---@param p LWFPerson
---@param name string
function LWFStore:SetMain(p, name)
    for i, c in ipairs(p.chars) do
        if c == name then
            table.remove(p.chars, i)
            table.insert(p.chars, 1, name)
            changed()
            return
        end
    end
end

---@param p LWFPerson
function LWFStore:ToggleExpanded(p)
    p.expanded = not p.expanded
    changed()
end

---@return table[]
function LWFStore:Groups()
    local list = {}
    for _, g in pairs(private.R.groups) do list[#list + 1] = g end
    table.sort(list, function(a, b) return (a.order or 0) < (b.order or 0) end)
    return list
end

---@param name string
---@return table|nil
function LWFStore:CreateGroup(name)
    name = groupName(name)
    if name == "" then return nil end
    local R = private.R
    local maxOrder = 0
    for _, g in pairs(R.groups) do
        if LWFLib:Lower(g.name) == LWFLib:Lower(name) then return g end
        maxOrder = math.max(maxOrder, g.order or 0)
    end
    local g = { id = R.nextId, name = name, order = maxOrder + 1 }
    R.nextId = R.nextId + 1
    R.groups[g.id] = g
    changed()
    return g
end

---@param id number
---@param name string
function LWFStore:RenameGroup(id, name)
    local g = private.R.groups[id]
    name = groupName(name)
    if not g or name == "" then return end
    g.name = name
    changed()
end

---@param id number
function LWFStore:DeleteGroup(id)
    local R = private.R
    if not R.groups[id] then return end
    R.groups[id] = nil
    for _, p in pairs(R.people) do
        if p.group == id then p.group = nil end
    end
    changed()
end

---@param id number
---@param dir number
function LWFStore:MoveGroup(id, dir)
    local list = self:Groups()
    for i, g in ipairs(list) do
        if g.id == id then
            local other = list[i + dir]
            if other then
                g.order, other.order = other.order, g.order
                if g.order == other.order then g.order = g.order + dir end
                changed()
            end
            return
        end
    end
end

---@param id number
---@param before number|nil
function LWFStore:PlaceGroup(id, before)
    local list = self:Groups()
    local moving
    for i, g in ipairs(list) do
        if g.id == id then
            moving = table.remove(list, i)
            break
        end
    end
    if not moving then return end
    local at = #list + 1
    for i, g in ipairs(list) do
        if g.id == before then
            at = i
            break
        end
    end
    table.insert(list, at, moving)
    for i, g in ipairs(list) do g.order = i end
    changed()
end

---@param id number|nil
function LWFStore:ToggleGroup(id)
    local g = id and private.R.groups[id] or private.R.ungrouped
    g.collapsed = not g.collapsed
    changed()
end

---@param id number|nil
---@return boolean
function LWFStore:IsGroupCollapsed(id)
    local g = id and private.R.groups[id] or private.R.ungrouped
    return g and g.collapsed and true or false
end

---@param owner string
---@param list table[]
function LWFStore:SetSnapshot(owner, list)
    private.R.snapshots[owner] = { at = time(), list = list }
end

---@param owner string
---@return table|nil
function LWFStore:Snapshot(owner)
    return private.R.snapshots[owner]
end

---@return string[]
function LWFStore:Owners()
    local set, list = { [private.me] = true }, { private.me }
    local function add(name)
        if name and not set[name] then
            set[name] = true
            list[#list + 1] = name
        end
    end
    for owner in pairs(private.R.snapshots) do add(owner) end
    for _, p in pairs(private.R.people) do add(p.owner) end
    table.sort(list, function(a, b)
        if a == private.me then return true end
        if b == private.me then return false end
        return a < b
    end)
    return list
end

---@return table[]
function LWFStore:Trash()
    return private.R.trash
end

return LWFStore
