-- core/config.lua
-- Config global compartilhada entre todos os modulos via getgenv().LunarFarm

local G = {}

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
def("UIKeybind",           "RightShift")
def("UIScale",             100)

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
def("AutoStarsMode",    "Best Unlocked")
def("AutoStarsWorld",   1)
def("AutoStarsDelay",   1.2)

-- Auto Feed
def("AutoFeedEnabled",     false)
def("AutoFeedTarget",      "")
def("AutoFeedThreshold",   90)
def("AutoFeedKeepRarity",  "Legendary")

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
