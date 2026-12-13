---@class LWFLoader
LWFLoader = {}

local modules = {}

LWFLoader._modules = modules

---@generic T
---@param name `T` @Module name
---@return T|{ private: table } @Module reference
function LWFLoader:CreateModule(name)
    if not modules[name] then
        modules[name] = { private = {} }
    end
    return modules[name]
end

---@generic T
---@param name `T` @Module name
---@return T|{ private: table } @Module reference
function LWFLoader:ImportModule(name)
    if not modules[name] then
        modules[name] = { private = {} }
    end
    return modules[name]
end
