-- core/config.lua
-- Config global compartilhada entre todos os modulos via getgenv().LunarFarm

local G = {}
local HttpService = game:GetService("HttpService")
local UI_SETTINGS_FILE = "LunarFarmUI.json"

G.MAX_WORLD = 9

function G.getCFG()
    local g = (type(getgenv) == "function" and getgenv()) or _G
    if type(g.LunarFarm) ~= "table" then g.LunarFarm = {} end
    return g.LunarFarm
end

local function def(k, v)
    local cfg = G.getCFG()
    if cfg[k] == nil then cfg[k] = v end
end

-- Farm
def("Enabled",             false)
def("AutoTeleport",        true)
def("AutoEquipBest",       true)
def("LockCamera",          false)
def("UseAttackRemote",     true)
def("UseDPC",              false)
def("FarmDist",            7)
def("AttackDelay",         0.12)
def("TPDelay",             0.08)
def("MaxDist",             1200)
def("SelectedMobs",        {})
def("AutoFarmWorld",       1)
def("UIOpen",              true)
def("UITheme",             "Dark")
def("UIAccent",            "Default")
def("UIKeybind",           "RightShift")
def("UIScale",             100)
def("UISidebarCollapsed",  false)

-- Auto Passive (identidade do brawler e passivas-alvo são escolhidas pelo jogador)
def("AutoPassiveEnabled",  false)
def("AutoPassiveUID",      "")
def("AutoPassiveCurrency", "Shards")
def("AutoPassiveTargets",  {})
def("AutoPassiveReplaceProtected", true)

if type(readfile) == "function" then
    local ok, text = pcall(readfile,UI_SETTINGS_FILE)
    if ok and type(text) == "string" then
        local decoded, values = pcall(function() return HttpService:JSONDecode(text) end)
        if decoded and type(values) == "table" then
            local cfg = G.getCFG()
            for _,key in ipairs({"UITheme","UIAccent","UIKeybind"}) do
                if type(values[key]) == "string" then cfg[key] = values[key] end
            end
            if type(values.UIScale) == "number" and values.UIScale == values.UIScale then
                cfg.UIScale = math.clamp(values.UIScale,70,125)
            end
            if type(values.UISidebarCollapsed) == "boolean" then
                cfg.UISidebarCollapsed = values.UISidebarCollapsed
            end
        end
    end
end

function G.saveUI()
    if type(writefile) ~= "function" then return end
    local cfg = G.getCFG()
    local data = {
        UITheme=cfg.UITheme,UIAccent=cfg.UIAccent,UIKeybind=cfg.UIKeybind,
        UIScale=cfg.UIScale,UISidebarCollapsed=cfg.UISidebarCollapsed,
    }
    local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
    if ok then pcall(writefile,UI_SETTINGS_FILE,encoded) end
end

-- Fighter Mode
def("FighterModeEnabled",    false)
def("FighterModeRange",      200)
def("FighterModeDelay",      0.15)
def("FighterModeMaxTargets", 5)

-- Auto Clicker & Rapid Click
def("AutoClickerEnabled", false)
def("AutoClickerCPS",     20)
def("RapidFireEnabled",   false)
def("RapidFireDelay",     0.01)

-- Auto Stars
def("AutoStarsEnabled", false)
def("AutoStarsFastEnabled", false)
def("AutoStarsMode",    "Best Unlocked")
def("AutoStarsWorld",   1)
def("AutoStarsDelay",   1.2)

-- Auto Feed
def("AutoFeedEnabled",     false)
def("AutoFeedTarget",      "")
def("AutoFeedThreshold",   90)
def("AutoFeedRarities",    {"Common","Rare","Epic"})

-- Secret nunca e candidato a feed; o filtro vai ate Mythical
G.FEED_RARITIES = {"Common","Rare","Epic","Legendary","Mythical"}

function G.getFeedSet()
    local list = G.getCFG().AutoFeedRarities
    if type(list) ~= "table" then list = {"Common","Rare","Epic"} end
    local set = {}
    for _, allowed in ipairs(G.FEED_RARITIES) do
        for _, r in ipairs(list) do
            if r == allowed then set[allowed] = true; break end
        end
    end
    return set
end

-- Redeem Codes
def("AutoRedeemEnabled",  false)
def("AutoRedeemCodes",    {})
def("AutoRedeemDelay",    5)

-- Sense Life (evento)
def("AutoSenseLifeEnabled", false)
def("AutoSenseLifeDelay",   30)

-- Demon Craft
def("AutoDemonCraftEnabled",  false)
def("AutoDemonCraftRecipe",   "MantisTape")
def("AutoDemonCraftDelay",    60)

-- Auto Trial
def("AutoTrialEnabled",      false)
def("AutoTrialMode",         "Full Auto")
def("AutoTrialRange",        140)
def("AutoTrialAttackDelay",  0.12)
def("AutoTrialPressButton",  true)
def("AutoTrialButtonDelay",  0.5)

-- Auto Raid
def("AutoRaidEnabled",     false)
def("AutoRaidAttackDelay", 0.12)
def("AutoRaidRange",       200)

-- Auto Rift
def("AutoRiftEnabled",     false)
def("AutoRiftAttackDelay", 0.12)
def("AutoRiftRange",       200)

-- Auto Castle
def("AutoCastleEnabled",     false)
def("AutoCastleAttackDelay", 0.12)
def("AutoCastleRange",       200)
def("AutoCastleAutoChoose",  true)

-- Auto Quest
def("AutoQuestEnabled",     false)
def("AutoQuestAutoAccept",  true)
def("AutoQuestRange",       80)

-- Estado global de controle
G.RUNNING = true

-- Estado compartilhado entre loops (evita globais implícitas)
G.trialState     = "IDLE"
G.trialWaveClear = false
G.trialBtnSent   = false
G.lastTrialAtk   = 0
G.lastTrialClear = 0
G.autoClickerServerEnabled = false

return G
