-- modules/farm.lua
-- Loop de auto farm: teleporte + ataque + fighter mode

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
        if not cfg.AutoTeleport then return end
        if (now() - lastTP) < (tonumber(cfg.TPDelay) or 0.08) then return end
        local hrp  = G.getHRP()
        local tpos = G.getModelPos(target)
        if not (hrp and tpos) then return end
        local dist = tonumber(cfg.FarmDist) or 7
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
        equipBest()
        local hrp = G.getHRP()
        if not hrp then
            state.currentTarget = nil
            return
        end
        local mob = state.currentTarget
        local maxDist = tonumber(cfg.MaxDist) or 1200
        local position = G.getModelPos(mob)
        if not (mob and mob.Parent == G.getLiveFolder() and G.isAliveModel(mob)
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
