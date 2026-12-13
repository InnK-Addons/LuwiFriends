---@class LWFConfigDefaults
local LWFConfigDefaults = LWFLoader:CreateModule("LWFConfigDefaults")

function LWFConfigDefaults:Load()
    return {
        global = {
            dbVersion = 1,
            minimap = {
                hide = false,
            },
        },
        profile = {
            general = {
                enabled = true,
            },
        },
    }
end

return LWFConfigDefaults
