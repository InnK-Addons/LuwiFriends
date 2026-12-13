---@class LWFMessageBus
local LWFMessageBus = setmetatable(
    LWFLoader:CreateModule("LWFMessageBus"),
    { __call = function(self) return self.New() end }
)

local insert = table.insert
local wipe = wipe
local pcall = pcall

local function call(callback, ...)
    local ok, err = pcall(callback, ...)
    if not ok then geterrorhandler()(err) end
end

---@return LWFMessageBusInstance
function LWFMessageBus.New()
    ---@class LWFMessageBusInstance
    local bus = {}

    ---@type table<string, function[]>
    bus.repeatEvents = {}
    ---@type table<string, function[]>
    bus.onceEvents = {}
    ---@type table<string, boolean>
    bus.executing = {}

    local function fire(eventName, ...)
        if bus.executing[eventName] then
            error("LWFMessageBus: event '" .. eventName .. "' is already being executed", 2)
        end

        bus.executing[eventName] = true

        local onceList = bus.onceEvents[eventName]
        if onceList then
            bus.onceEvents[eventName] = nil
            for i = 1, #onceList do
                call(onceList[i], ...)
            end
        end

        local eventList = bus.repeatEvents[eventName]
        if eventList then
            for i = 1, #eventList do
                call(eventList[i], ...)
            end
        end

        bus.executing[eventName] = nil
    end

    function bus:Fire(eventName, ...)
        return fire(eventName, ...)
    end

    function bus:RegisterRepeating(eventName, callback)
        if type(callback) ~= "function" then
            error("LWFMessageBus:RegisterRepeating: callback must be a function", 2)
        end
        if type(eventName) ~= "string" then
            error("LWFMessageBus:RegisterRepeating: eventName must be a string", 2)
        end
        if not self.repeatEvents[eventName] then
            self.repeatEvents[eventName] = {}
        end
        insert(self.repeatEvents[eventName], callback)
    end

    function bus:RegisterOnce(eventName, callback)
        if type(callback) ~= "function" then
            error("LWFMessageBus:RegisterOnce: callback must be a function", 2)
        end
        if type(eventName) ~= "string" then
            error("LWFMessageBus:RegisterOnce: eventName must be a string", 2)
        end
        if not self.onceEvents[eventName] then
            self.onceEvents[eventName] = {}
        end
        insert(self.onceEvents[eventName], callback)
    end

    function bus:UnregisterRepeating(eventName, callback)
        local eventList = self.repeatEvents[eventName]
        if not eventList then return end
        for i = #eventList, 1, -1 do
            if eventList[i] == callback then
                table.remove(eventList, i)
            end
        end
    end

    function bus:UnregisterAll(eventName)
        if self.repeatEvents[eventName] then
            wipe(self.repeatEvents[eventName])
        end
        if self.onceEvents[eventName] then
            wipe(self.onceEvents[eventName])
        end
    end

    return bus
end

LWFMessageBus.shared = LWFMessageBus:New()
