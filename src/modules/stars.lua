-- modules/stars.lua
-- Auto Stars + Auto Feed

local WS = game:GetService("Workspace")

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
}

local RARITY_RANK = {Common=1, Rare=2, Epic=3, Legendary=4, Mythical=5, Secret=6}

local function init(ctx)
    local getCFG  = ctx.getCFG
    local R       = ctx.remotes
    local G       = ctx.game
    local now     = ctx.now
    local LP      = ctx.LP
    local state   = ctx.state

    local lastOpen       = 0
    local openCount      = 0
    local rollsSinceFeed = 0
    local isFeedRunning  = false

    -- Teleporta para o Part de proximidade (servidor valida distancia)
    local function teleportToStarPart(opt)
        if not opt or not opt[4] then return false end
        local folder = WS:FindFirstChild("PartStarAproximity")
        if not folder then return false end
        local part = folder:FindFirstChild(opt[4])
        if not (part and part:IsA("BasePart")) then return false end
        local hrp = G.getHRP()
        if not hrp then return false end
        pcall(function() hrp.CFrame = CFrame.new(part.Position + Vector3.new(0,4,0)) end)
        return true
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

        local inv       = snap.Inventory
        local keepRank  = RARITY_RANK[cfg.AutoFeedKeepRarity or "Legendary"] or 4
        local uids      = {}

        for _, f in ipairs(inv) do
            local uid = tostring(f.UID or "")
            if uid ~= "" and uid ~= targetUID and not f.Starter and not f.Equipped and not f.Locked then
                local rank = RARITY_RANK[tostring(f.Rarity or "Common")] or 1
                if rank < keepRank then
                    table.insert(uids, uid)
                end
            end
        end

        if #uids == 0 then
            state.feedStatus = "NOTHING TO FEED (no candidates)"
            isFeedRunning  = false
            state.needsFeed = false
            return
        end

        state.feedStatus = string.format("FEEDING (%d fighters)...", #uids)

        for i = 1, #uids, 10 do
            local batch = {}
            for j = i, math.min(i + 9, #uids) do
                table.insert(batch, uids[j])
            end
            pcall(function() R.Action:FireServer("Fuse", targetUID, batch) end)
            task.wait(0.4)
        end

        rollsSinceFeed  = 0
        isFeedRunning   = false
        state.needsFeed = false
        state.feedStatus = string.format("DONE (%d fighters sent)", #uids)
        state.feedLastTime = os.clock()
    end

    local function step()
        local cfg = getCFG()
        if not (cfg.AutoStarsEnabled and R.Action) then return end
        if cfg.AutoTrialEnabled and (state.trialState == "FIGHTING" or state.trialState == "GOING" or state.trialState == "LOBBY") then return end
        if cfg.AutoFeedEnabled and state.needsFeed and not isFeedRunning then doFeed(); return end
        if isFeedRunning then return end

        local delay = tonumber(cfg.AutoStarsDelay) or 1.2
        if cfg.AutoStarsFastEnabled and LP:GetAttribute("FastOpenOwned") == true then
            delay /= 2
        end
        if (now() - lastOpen) < delay then return end
        lastOpen = now()

        local opt = getSelectedStar()
        if not opt then return end

        local tpOk = teleportToStarPart(opt)
        if tpOk then task.wait(0.15) end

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
