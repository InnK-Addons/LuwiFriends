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
                font = "Expressway",
                newScope = "char",
                serverGlobal = false,
                replaceFriendsFrame = true,
                tabs = "bar",
            },
            ignore = {
                warnGroup = true,
            },
            who = {
                tab = false,
                replace = true,
                column = "zone",
            },
            presence = {
                enabled = true,
                interval = 60,
            },
            notify = {
                chat = true,
                sound = false,
                toast = "card",
                replaceSirus = true,
                toastPos = { point = "BOTTOMRIGHT", x = -24, y = 240 },
            },
            window = {
                scale = 1,
                point = "CENTER",
                x = -170,
                y = 20,
            },
        },
    }
end

return LWFConfigDefaults
