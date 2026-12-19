-- modules/farm.lua
-- Loop de auto farm: teleporte + ataque + fighter mode

local WS = game:GetService("Workspace")

local function init(ctx)
    local getCFG  = ctx.getCFG
    local G       = ctx.game
    local R       = ctx.remotes
    local now     = ctx.now
    local state   = ctx.state  -- tabela de estado compartilhado

    local lastAttack  = 0
    local lastTP      = 0
    local lastEquip   = 0
    local fighterIdx  = 1
    local lastFighter = 0
    local teleportedTarget = nil

    -- Auto collect yen coins (server coleta por proximidade; nao existe remote
    -- de coleta, entao posicionamos o personagem dentro do alcance da moeda).
    local YEN_LAND_GRACE   = 1.5   -- tempo minimo antes de considerar a moeda pousada
    local YEN_HOP_SECONDS  = 0.3   -- quanto tempo fica perto da moeda
    local YEN_MIN_DIST    = 12    -- so teleporta se estiver fora do alcance base (16)
    local YEN_MAX_DIST    = 500
    local YEN_MAX_ATTEMPTS = 3
    local coinSeenAt   = {}  -- model -> timestamp da primeira vista
    local coinAttempts = {}  -- model -> tentativas
    local lastCoinRun  = 0

    local function pruneCoinCache()
        for model in pairs(coinSeenAt) do
            if not model.Parent then
                coinSeenAt[model]   = nil
                coinAttempts[model] = nil
            end
        end
    end

    local function collectYenCoins()
        local cfg = getCFG()
        if not cfg.Enabled then return end          -- ligado junto com o Auto Farm
        if not cfg.AutoTeleport then return end     -- respeita quem desligou teleportes
        local n = now()
        if (n - lastCoinRun) < 1 then return end
        local folder = WS:FindFirstChild("YenDrops")
        if not folder then return end
        local hrp = G.getHRP()
        if not hrp then return end
        local target, targetPos, targetDist
        for _, coin in ipairs(folder:GetChildren()) do
            if coin:IsA("Model") and coin.Name == "YenPickup"
                and coin:GetAttribute("Collecting") ~= true
                and (coinAttempts[coin] or 0) < YEN_MAX_ATTEMPTS then
                local owner = coin:GetAttribute("OwnerUserId")
                if owner == nil or owner == ctx.LP.UserId then
                    local seen = coinSeenAt[coin]
                    if not seen then seen = n; coinSeenAt[coin] = n end
                    if (n - seen) >= YEN_LAND_GRACE then
                        local okPos, pos = pcall(function()
                            return coin:GetPivot().Position
                        end)
                        if okPos and pos then
                            local d = (pos - hrp.Position).Magnitude
                            if d > YEN_MIN_DIST and d <= YEN_MAX_DIST
                                and (not targetDist or d < targetDist) then
                                target, targetPos, targetDist = coin, pos, d
                            end
                        end
                    end
                end
            end
        end
        pruneCoinCache()
        if not target then return end
        lastCoinRun = n
        coinAttempts[target] = (coinAttempts[target] or 0) + 1
        local original = hrp.CFrame
        pcall(function()
            hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 2.5, 0))
        end)
        task.wait(YEN_HOP_SECONDS)
        local root = G.getHRP()
        if root then pcall(function() root.CFrame = original end) end
    end

    local function equipBest(force)
        local cfg = getCFG()
        if not ((force or cfg.AutoEquipBest) and R.Action) then return end
        if (now() - lastEquip) < 2 then return end
        lastEquip = now()
        pcall(function() R.Action:FireServer("EquipBest") end)
    end

    local function sendAttack(target)
        if not (R.Action and target) then return false end
        if not getCFG().UseAttackRemote then return false end
        return pcall(function() R.Action:FireServer("AttackTarget", target) end)
    end

    local function sendDPC()
        if not (R.Action and getCFG().UseDPC) then return end
        pcall(function() R.Action:FireServer("DPC") end)
    end

    local function teleportNear(target)
        local cfg = getCFG()
        if not cfg.AutoTeleport then return false end
        local hrp  = G.getHRP()
        local tpos = G.getModelPos(target)
        if not (hrp and tpos) then return false end
        local dist = tonumber(cfg.FarmDist) or 7
        if (hrp.Position - tpos).Magnitude <= dist then return true end
        if (now() - lastTP) < (tonumber(cfg.TPDelay) or 0.08) then return false end
        local ok = pcall(function()
            hrp.CFrame = CFrame.lookAt(tpos + Vector3.new(0,0,math.max(2,dist)), tpos)
        end)
        if ok then lastTP = now() end
        return ok
    end

    local function fighterStep()
        local cfg = getCFG()
        if not cfg.FighterModeEnabled then return end
        if not R.Action then return end
        if cfg.AutoTrialEnabled and (state.trialState == "FIGHTING" or state.trialState == "GOING" or state.trialState == "LOBBY") then return end
        local delay = tonumber(cfg.FighterModeDelay) or 0.15
        if (now() - lastFighter) < delay then return end
        local mobs = G.getMobsInRange(tonumber(cfg.FighterModeRange) or 200, cfg.SelectedMobs)
        if #mobs == 0 then return end
        local count = math.min(tonumber(cfg.FighterModeMaxTargets) or 5, #mobs)
        if fighterIdx > count then fighterIdx = 1 end
        local t = mobs[fighterIdx]
        fighterIdx = (fighterIdx % count) + 1
        pcall(function() R.Action:FireServer("AttackTarget", t.model) end)
        if cfg.UseDPC then pcall(function() R.Action:FireServer("DPC") end) end
        lastFighter = now()
    end

    local function farmStep()
        local cfg = getCFG()
        if cfg.FighterModeEnabled then
            state.currentTarget = nil
            teleportedTarget = nil
            fighterStep(); return
        end
        if not cfg.Enabled then
            state.currentTarget = nil
            teleportedTarget = nil
            return
        end
        if cfg.AutoTrialEnabled and (state.trialState == "FIGHTING" or state.trialState == "GOING" or state.trialState == "LOBBY") then return end
        R.resolve()
        if not R.Action then return end
        local world = tonumber(cfg.AutoFarmWorld) or 1
        local curWorld = tonumber(ctx.LP:GetAttribute("CurrentWorld"))
        local visWorld = tonumber(ctx.LP:GetAttribute("VisibleIslandWorld"))
        if (curWorld and curWorld ~= world) or (not curWorld and visWorld and visWorld ~= world) then
            state.currentTarget = nil
            teleportedTarget = nil
            return
        end
        collectYenCoins()
        equipBest()
        local hrp = G.getHRP()
        if not hrp then
            state.currentTarget = nil
            return
        end
        local mob = state.currentTarget
        local maxDist = tonumber(cfg.MaxDist) or 1200
        local position = G.getModelPos(mob)
        if not (mob and G.isUnderLiveFolder(mob) and G.isValidMob(mob)
            and G.isMobSelected(mob.Name, cfg.SelectedMobs) and position
            and (position - hrp.Position).Magnitude <= maxDist) then
            mob = G.getNearestMob(cfg.SelectedMobs, maxDist)
            position = G.getModelPos(mob)
        end
        state.currentTarget = mob
        if not (mob and position) then return end
        if not cfg.AutoTeleport then
            teleportedTarget = nil
        elseif teleportedTarget ~= mob and teleportNear(mob) then
            teleportedTarget = mob
        end
        local n = now()
        if (n - lastAttack) >= (tonumber(cfg.AttackDelay) or 0.12) then
            sendAttack(mob); sendDPC(); lastAttack = n
        end
    end

    return {
        step     = farmStep,
        equipBest = equipBest,
        sendAttack = sendAttack,
        sendDPC   = sendDPC,
        teleportNear = teleportNear,
    }
end

return init
