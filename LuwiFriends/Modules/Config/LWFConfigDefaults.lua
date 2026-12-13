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
                skin = "fluent",
                accent = "FFC3A6FF",
                newScope = "char",
                serverGlobal = false,
                replaceFriendsFrame = false,
            },
            presence = {
                enabled = true,
                interval = 60,
            },
            notify = {
                chat = true,
                sound = false,
            },
            window = {
                point = "CENTER",
                x = -170,
                y = 20,
            },
        },
    }
end

return LWFConfigDefaults
