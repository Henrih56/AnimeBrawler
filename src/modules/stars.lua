-- modules/stars.lua
-- Auto Stars + Auto Feed

local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local STAR_OPEN_RANGE = 12

-- Stars confirmadas via Studio (GameConfig.Worlds + Workspace.PartStarAproximity)
local STARS_OPTIONS = {
    {1, "ZStar",               "W1 · Warrior Star",         "NamePlanetStarPart",    80      },
    {1, "DripStar",            "W1 · Drip Star",            "NamePlanetStarPart",    199     },
    {2, "NinjaStar",           "W2 · Ninja Star",           "PlantTownStarPart",     300     },
    {3, "WestwallStar",        "W3 · Brigade Star",         "PlantTownStarPart",     2500    },
    {4, "VacuumStar",          "W4 · Vacuum Star",          "VacuumWorldStarPart",   12500   },
    {5, "FunDistrictStar",     "W5 · Corps Star",           "DistrictofFunStarPart", 50000   },
    {6, "TrackerAdviceStar",   "W6 · Tracker Advice Star",  "DistrictofFunStarPart", 200000  },
    {7, "GhoulMetropolisStar", "W7 · Ghoul Star",           "DistrictofFunStarPart", 1150000 },
    {8, "NoisyCityStar",       "W8 · Bizarre Star",         "DistrictofFunStarPart", 5000000 },
    {9, "ElbafStar",           "W9 · Giant Star",            "ElbafStarPart",          10000000},
}

local function init(ctx)
    local getCFG  = ctx.getCFG
    local getFeedSet = ctx.getFeedSet
    local R       = ctx.remotes
    local G       = ctx.game
    local now     = ctx.now
    local LP      = ctx.LP
    local state   = ctx.state

    local lastOpen       = 0
    local openCount      = 0
    local rollsSinceFeed = 0
    local isFeedRunning  = false
    local openPending    = false
    local pendingSince   = 0

    local gachaRollVisual = nil
    local visualModule = RS:FindFirstChild("GachaRollVisual")
    if visualModule and visualModule:IsA("ModuleScript") then
        local ok, result = pcall(require, visualModule)
        if ok and type(result) == "table" then gachaRollVisual = result end
    end

    local fusionLimit = nil
    local limitModule = RS:FindFirstChild("FusionMaterialLimit")
    if limitModule and limitModule:IsA("ModuleScript") then
        local ok, result = pcall(require, limitModule)
        if ok and type(result) == "table" then fusionLimit = result end
    end

    local gameConfig = nil
    local configModule = RS:FindFirstChild("GameConfig")
    if configModule and configModule:IsA("ModuleScript") then
        local ok, result = pcall(require, configModule)
        if ok and type(result) == "table" then gameConfig = result end
    end

    if R.ActionResult then
        R.ActionResult.OnClientEvent:Connect(function(_, _, _, context)
            if context == "StarOpen" then openPending = false end
        end)
    end

    local function isRevealPlaying()
        if not (gachaRollVisual and type(gachaRollVisual.IsPlaying) == "function") then return false end
        local ok, playing = pcall(gachaRollVisual.IsPlaying)
        return ok and playing == true
    end

    -- Aproxima uma vez; aberturas seguintes não reposicionam quem já está no alcance.
    local function teleportToStarPart(opt)
        if not opt or not opt[4] then return false end
        local folder = WS:FindFirstChild("PartStarAproximity")
        if not folder then return false end
        local part = folder:FindFirstChild(opt[4])
        if not (part and part:IsA("BasePart")) then return false end
        local hrp = G.getHRP()
        if not hrp then return false end
        if (hrp.Position - part.Position).Magnitude <= STAR_OPEN_RANGE then return false end
        return pcall(function()
            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0,4,0))
        end)
    end

    local function getBestStar()
        local w = tonumber(getCFG().AutoStarsWorld) or 1
        for i = #STARS_OPTIONS, 1, -1 do
            if STARS_OPTIONS[i][1] == w and STARS_OPTIONS[i][2] ~= "DripStar" then
                return STARS_OPTIONS[i]
            end
        end
        return STARS_OPTIONS[1]
    end

    local function getSelectedStar()
        local mode = getCFG().AutoStarsMode or "Best Unlocked"
        if mode == "Best Unlocked" then return getBestStar() end
        for _, opt in ipairs(STARS_OPTIONS) do
            if opt[2] == mode and opt[1] == (tonumber(getCFG().AutoStarsWorld) or 1) then return opt end
        end
        return getBestStar()
    end

    local function doFeed()
        if isFeedRunning or not (R.Action and R.GetSnapshot) then return end
        local cfg = getCFG()
        local targetUID = tostring(cfg.AutoFeedTarget or "")
        if targetUID == "" then
            state.feedStatus = "NO TARGET: select a fighter in Stars"
            return
        end
        isFeedRunning = true
        state.feedStatus = "LOADING INVENTORY..."

        -- Pega snapshot fresco para garantir dados atualizados
        local snap = nil
        local ok, res = pcall(function() return R.GetSnapshot:InvokeServer() end)
        if ok and type(res) == "table" then
            snap = res
            state.cachedSnapshot = snap
            local inv = snap.Inventory or {}
            local cap = tonumber(snap.Capacity or 0) or 0
            state.invCount = #inv
            if cap > 0 then state.invMax = cap end
        else
            snap = state.cachedSnapshot
        end

        if type(snap) ~= "table" or type(snap.Inventory) ~= "table" then
            state.feedStatus = "ERROR: snapshot unavailable"
            isFeedRunning = false
            return
        end

        local inv     = snap.Inventory
        local feedSet = getFeedSet and getFeedSet() or {}

        local function canUse(f)
            if type(f) ~= "table" then return false end
            local uid = tostring(f.UID or "")
            return uid ~= "" and uid ~= targetUID and not f.Starter and not f.Equipped
                and not f.Locked and feedSet[tostring(f.Rarity or "Common")]
        end

        local uids = {}
        -- O jogo so funde material suficiente para levar o alvo ao level max (FusionMaterialLimit.Pick)
        if fusionLimit and fusionLimit.Pick and fusionLimit.XPToMax and gameConfig
            and type(gameConfig.GetFighterXPNeeded) == "function" then
            local target = nil
            for _, f in ipairs(inv) do
                if tostring(f.UID or "") == targetUID then target = f; break end
            end
            if not target then
                state.feedStatus = "ERROR: target not in inventory"
                isFeedRunning = false
                return
            end
            local maxLevel = math.max(1, math.floor(tonumber(gameConfig.Game and gameConfig.Game.MaxFighterLevel) or 100))
            local needed = fusionLimit.XPToMax(target, maxLevel, gameConfig.GetFighterXPNeeded)
            if needed <= 0 then
                state.feedStatus = "TARGET IS MAX LEVEL"
                isFeedRunning = false
                state.needsFeed = false
                return
            end
            local picked = fusionLimit.Pick(inv, needed, canUse, function(f) return tonumber(f.FeedXP) or 0 end)
            for i = #picked, 1, -1 do
                local f = inv[picked[i]]
                if f then table.insert(uids, tostring(f.UID)) end
            end
        else
            for _, f in ipairs(inv) do
                if canUse(f) then table.insert(uids, tostring(f.UID)) end
            end
        end

        if #uids == 0 then
            state.feedStatus = "NOTHING TO FEED (no candidates)"
            isFeedRunning  = false
            state.needsFeed = false
            return
        end

        state.feedStatus = string.format("FEEDING (%d fighters)...", #uids)
        pcall(function() R.Action:FireServer("Fuse", targetUID, uids) end)

        rollsSinceFeed  = 0
        isFeedRunning   = false
        state.needsFeed = false
        state.feedStatus = string.format("DONE (%d fighters sent)", #uids)
        state.feedLastTime = os.clock()
    end

    -- ── FastOpen spoof ───────────────────────────────────────────────
    -- GachaRollVisual.play() lê LocalPlayer:GetAttribute("FastOpenOwned") no momento
    -- em que é chamado (linha ~1858 do GachaRollVisual). Setamos true antes do Fire
    -- e restauramos o valor original logo depois, para a animação rodar em 2x sem
    -- precisar ter comprado a gamepass.
    local function applyFastOpenSpoof()
        local original = LP:GetAttribute("FastOpenOwned")
        LP:SetAttribute("FastOpenOwned", true)
        -- Restaura após 1 frame (Play() é chamado pelo GameClient em task.spawn logo após
        -- receber a resposta do servidor, então 0.1s é suficiente para o Play capturar)
        task.delay(0.1, function()
            LP:SetAttribute("FastOpenOwned", original)
        end)
    end

    local function step()
        local cfg = getCFG()
        if not (cfg.AutoStarsEnabled and R.Action) then return end
        if cfg.AutoTrialEnabled and (state.trialState == "FIGHTING" or state.trialState == "GOING" or state.trialState == "LOBBY") then return end
        if cfg.AutoFeedEnabled and state.needsFeed and not isFeedRunning then doFeed(); return end
        if isFeedRunning then return end

        if openPending then
            if (now() - pendingSince) < 15 then return end
            openPending = false
        end
        if isRevealPlaying() then return end

        local delay = tonumber(cfg.AutoStarsDelay) or 1.2
        if (now() - lastOpen) < delay then return end
        lastOpen = now()

        local opt = getSelectedStar()
        if not opt then return end

        local tpOk = teleportToStarPart(opt)
        if tpOk then task.wait(0.15) end

        -- Seta o atributo ANTES do FireServer para que quando o GameClient receber
        -- a resposta e chamar GachaRollVisual.Play, o atributo já esteja true.
        if cfg.AutoStarsFastEnabled then
            applyFastOpenSpoof()
        end

        openPending = true
        pendingSince = now()
        local ok = pcall(function() R.Action:FireServer("Gacha", opt[1], opt[2]) end)
        if ok then
            openCount      = openCount + 1
            rollsSinceFeed = rollsSinceFeed + 1
            state.lastOpenedStar = opt[3]
            state.starOpenCount  = openCount

            if cfg.AutoFeedEnabled and (state.invMax or 0) > 0 then
                local est = state.invCount + (rollsSinceFeed * 2)
                if (est / state.invMax * 100) >= (tonumber(cfg.AutoFeedThreshold) or 90) then
                    state.needsFeed = true
                end
            end
        else
            openPending = false
        end
    end

    return {
        step           = step,
        getSelectedStar = getSelectedStar,
        STARS_OPTIONS  = STARS_OPTIONS,
        doFeed         = doFeed,
    }
end

return init
