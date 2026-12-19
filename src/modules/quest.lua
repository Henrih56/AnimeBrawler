-- modules/quest.lua
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local farm   = ctx.farm
    local LP     = ctx.LP
    local state  = ctx.state

    local GameCfg      = nil
    local gameCfgTried = false
    local lastAtk      = 0
    local lastTP       = 0
    local lastNpcTP    = 0

    -- Tenta require(GameConfig) uma única vez; falha silenciosa
    local function resolveGameCfg()
        if gameCfgTried then return end
        gameCfgTried = true
        local ok, cfg = pcall(function()
            local mod = RS:FindFirstChild("GameConfig")
            if not mod then return nil end
            return require(mod)
        end)
        if ok and type(cfg) == "table" then GameCfg = cfg end
    end

    -- Lê o alvo da quest atual via GameConfig (se disponível)
    -- Retorna mobName, done, required  ou nil
    local function getTargetFromGameCfg()
        resolveGameCfg()
        if not GameCfg then return nil end
        local snap  = state.cachedSnapshot
        if not snap then return nil end
        local world = tonumber(LP:GetAttribute("VisibleIslandWorld")
            or LP:GetAttribute("CurrentWorld")
            or snap.CurrentWorld
            or LP:GetAttribute("World")
            or snap.World)
        if not world or world % 1 ~= 0 then return nil end
        local prog = (snap.IslandQuestProgress or {})[tostring(world)] or {}
        if not prog.Active then return nil end
        local quests = GameCfg.IslandQuests
        if not (GameCfg.Worlds and GameCfg.Worlds[world] and quests and quests[world]) then return nil end
        local mission = (quests[world].Missions or {})[(tonumber(prog.Completed) or 0) + 1]
        if not mission then return nil end
        for _, obj in ipairs(mission.Objectives or {}) do
            local done = tonumber((prog.Current or {})[obj.Role]) or 0
            if done < (obj.Required or 0) then
                local npcName = obj.Role
                if GameCfg.Worlds and GameCfg.Worlds[world] then
                    for _, npc in ipairs(GameCfg.Worlds[world].NPCs or {}) do
                        if npc.Role == obj.Role then npcName = npc.Name; break end
                    end
                end
                return npcName, done, obj.Required or 0
            end
        end
        return nil
    end

    -- Fallback: lê o alvo diretamente dos atributos do LocalPlayer
    -- (alguns jogos expõem QuestTarget / QuestObjective como atributo)
    local function getTargetFromAttribs()
        local t = LP:GetAttribute("QuestTarget") or LP:GetAttribute("QuestObjective")
        if t and t ~= "" then
            local done = tonumber(LP:GetAttribute("QuestDone") or 0) or 0
            local req  = tonumber(LP:GetAttribute("QuestRequired") or 0) or 0
            return tostring(t), done, req
        end
        return nil
    end

    local function getTarget()
        local a, b, c = getTargetFromGameCfg()
        if a then return a, b, c end
        return getTargetFromAttribs()
    end

    local function goToNearestNpc(hrp, range)
        if (now() - lastNpcTP) < 2 then return end
        local npcFolder = WS:FindFirstChild("NPC Quests")
        if not npcFolder then return end
        local best, bestD = nil, math.huge
        for _, npc in ipairs(npcFolder:GetChildren()) do
            if npc:IsA("Model") then
                local p = G.getModelPos(npc)
                if p then
                    local d = (p - hrp.Position).Magnitude
                    if d < bestD then bestD = d; best = p end
                end
            end
        end
        if best and bestD > range then
            lastNpcTP = now()
            pcall(function() hrp.CFrame = CFrame.new(best + Vector3.new(0, 3, 4)) end)
        end
    end

    local function step()
        local cfg = getCFG()
        if not cfg.AutoQuestEnabled then state.questStatus = "OFF"; state.questTarget = nil; return end

        local targetMob, done, req = getTarget()
        state.questTarget = targetMob

        local hrp = G.getHRP()
        if not hrp then return end

        if not targetMob then
            -- Sem alvo ativo: vai ao NPC para pegar/entregar quest
            if cfg.AutoQuestAutoAccept then
                goToNearestNpc(hrp, tonumber(cfg.AutoQuestRange) or 80)
            end
            state.questStatus = "FINDING NPC"
            return
        end

        -- Busca o mob alvo em LiveNPCs
        local live = G.getLiveFolder()
        if not live then state.questStatus = "LiveNPCs NOT FOUND"; return end

        local best, bestD = nil, math.huge
        for _, m in ipairs(live:GetChildren()) do
            if G.isAliveModel(m) and m.Name == targetMob then
                local p = G.getModelPos(m)
                if p then
                    local d = (p - hrp.Position).Magnitude
                    if d < bestD then bestD = d; best = m end
                end
            end
        end

        if best then
            farm.teleportNear(best)
            if (now() - lastAtk) >= (tonumber(cfg.AttackDelay) or 0.12) then
                farm.sendAttack(best)
                if cfg.UseDPC then farm.sendDPC() end
                lastAtk = now()
            end
            local progress = (req and req > 0)
                and string.format(" (%d/%d)", done or 0, req)
                or ""
            state.questStatus = "ATTACKING " .. targetMob .. progress
        else
            -- Mob não encontrado no mundo atual — pode precisar trocar de mundo
            if (now() - lastTP) > 5 then
                lastTP = now()
                state.questStatus = "SEARCHING FOR " .. targetMob
            end
        end
    end

    return { step = step }
end

return init
