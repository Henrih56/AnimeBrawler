-- modules/trial.lua
-- Auto Trial: detecta countdown, teleporta ao portal, luta e aperta botao

local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local LP     = ctx.LP
    local state  = ctx.state
    local farm   = ctx.farm  -- para teleportNear/sendAttack

    local lastAtk   = 0
    local lastMenuEnter = -math.huge
    local menuEnterAt = nil
    local lastPortalMove = -math.huge
    local combatTarget = nil
    local clearedRoom = nil
    local lastRoomEntry = -math.huge
    local lobbyId = nil
    local lobbyObservedAt = nil
    local lastContinueAttempt = -math.huge
    local lastButtonApproach = -math.huge
    local wasInActiveTrial = false
    local trialAbsentSince = nil
    local resultConnection = nil

    local function watchResult()
        if resultConnection or not (R.TrialAction and R.TrialAction:IsA("RemoteEvent")) then return end
        resultConnection = R.TrialAction.OnClientEvent:Connect(function(kind)
            local cfg = getCFG()
            if kind == "Result" and wasInActiveTrial
                and (cfg.Enabled or cfg.FighterModeEnabled or cfg.AutoStarsEnabled) then
                wasInActiveTrial = false
                trialAbsentSince = nil
                state.postTrialReturnPending = true
            end
        end)
    end

    local function getContinuePrompt(trialId, roomNumber)
        local runtime = WS:FindFirstChild("TrialRuntime")
        local trial = runtime and runtime:FindFirstChild(tostring(trialId))
        for _, index in ipairs({roomNumber + 1, roomNumber}) do
            local room = trial and trial:FindFirstChild("Room" .. tostring(index))
            local geometry = room and room:FindFirstChild("CriticalGeometry")
            local button = geometry and geometry:FindFirstChild("TrialButton")
            local prompt = button and button:FindFirstChildWhichIsA("ProximityPrompt")
            if prompt and prompt.Enabled and prompt.ActionText == "Continue" then
                return prompt
            end
        end
        return nil
    end

    local function getOpenNextButton(trialId, roomNumber)
        local runtime = WS:FindFirstChild("TrialRuntime")
        local trial = runtime and runtime:FindFirstChild(tostring(trialId))
        local nextRoom = trial and trial:FindFirstChild("Room" .. tostring(roomNumber + 1))
        local geometry = nextRoom and nextRoom:FindFirstChild("CriticalGeometry")
        local button = geometry and geometry:FindFirstChild("TrialButton")
        local gate = geometry and geometry:FindFirstChild("RearGate")
        local closed = gate and gate:GetAttribute("TrialGateClosed")
        if button and button:IsA("BasePart") and gate and gate:IsA("BasePart")
            and typeof(closed) == "CFrame" and (gate.Position - closed.Position).Magnitude > 4 then
            return button
        end
        return nil
    end

    local function getSecsUntilNext()
        local ts = RS:FindFirstChild("TrialState")
        if not ts then return nil end
        local nextAt = ts:GetAttribute("NextAt")
        if type(nextAt) ~= "number" then return nil end
        local ok, t = pcall(function() return WS:GetServerTimeNow() end)
        if not ok then return nil end
        return math.max(0, math.ceil(nextAt - t))
    end

    local function getPortal()
        for _, d in ipairs(WS:GetDescendants()) do
            if d:IsA("BasePart") then
                local n = d.Name:lower()
                if n:find("trialchamberportal") or (n:find("trial") and n:find("portal")) then
                    return d
                end
            end
        end
        return nil
    end

    local function enterReadyRoom()
        local waitingId = LP:GetAttribute("TrialWaitingLobbyId")
        local trialState = RS:FindFirstChild("TrialState")
        local startedAt = trialState and trialState:GetAttribute("LastStartedAt")
        if type(waitingId) ~= "string" or waitingId == ""
            or type(startedAt) ~= "number" then return end
        if lobbyId ~= waitingId then
            lobbyId = waitingId
            lobbyObservedAt = WS:GetServerTimeNow()
        end

        local runtime = WS:FindFirstChild("TrialRuntime")
        local trial = runtime and runtime:FindFirstChild(waitingId)
        local room = trial and trial:FindFirstChild("Room1")
        if not (room and room:GetAttribute("TrialNPCsReady") == true) then return end
        local startedSinceLobby = startedAt >= lobbyObservedAt
        if not startedSinceLobby then
            local live = G.getLiveFolder()
            local activeEnemy = false
            if live then
                for _, npc in ipairs(live:GetChildren()) do
                    if npc:GetAttribute("TrialId") == waitingId
                        and npc:GetAttribute("TrialRoomActive") == true then
                        activeEnemy = true
                        break
                    end
                end
            end
            if not activeEnemy then return end
        end
        local decoration = room:FindFirstChild("Decoration")
        local spawners = decoration and decoration:FindFirstChild("Spawners")
        local spawnPart = spawners and spawners:FindFirstChild("LacaioPartSpawner")
        local hrp = G.getHRP()
        if not (spawnPart and spawnPart:IsA("BasePart") and hrp) then return end
        local n = now()
        if n - lastRoomEntry < 2 then return end
        if (hrp.Position - spawnPart.Position).Magnitude > 12 then
            local ok = pcall(function()
                hrp.CFrame = CFrame.new(spawnPart.Position + Vector3.new(0,4,0))
            end)
            if ok then lastRoomEntry = n end
        end
    end

    local function step()
        local cfg = getCFG()
        local secs = getSecsUntilNext()
        state.nextTrialSeconds = secs
        watchResult()
        local activeId = LP:GetAttribute("ActiveTrialId")
        if activeId then wasInActiveTrial = true end
        if state.postTrialReturnPending or state.postEventReturnPending then
            state.trialState = "RETURNING"
            return
        end
        if not cfg.AutoTrialEnabled then
            state.trialState = "IDLE"; menuEnterAt = nil
            lobbyId = nil; lobbyObservedAt = nil
            return
        end
        local fullAuto = cfg.AutoTrialMode ~= "Attack Only"

        local inLobby  = LP:GetAttribute("InTrialLobby") == true
        if activeId then
            wasInActiveTrial = true
            trialAbsentSince = nil
        elseif wasInActiveTrial then
            if inLobby then
                trialAbsentSince = nil
            else
                trialAbsentSince = trialAbsentSince or now()
                if now() - trialAbsentSince >= 2 then
                    wasInActiveTrial = false
                    trialAbsentSince = nil
                    state.postTrialReturnPending = true
                end
            end
        end

        local room = tonumber(LP:GetAttribute("TrialRoom")) or 0
        if activeId and room > 0 then
            menuEnterAt = nil
            state.trialState = "FIGHTING"
            if clearedRoom ~= room then
                clearedRoom = room
                combatTarget = nil
            end

            local prompt = fullAuto and getContinuePrompt(activeId, room) or nil
            if prompt and now() - lastContinueAttempt >= 2 then
                lastContinueAttempt = now()
                local hrp = G.getHRP()
                local part = prompt.Parent
                if hrp and part and part:IsA("BasePart") then
                    local distance = (hrp.Position - part.Position).Magnitude
                    if distance > prompt.MaxActivationDistance - 2 then
                        pcall(function()
                            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0,3,0))
                        end)
                        task.wait(0.2)
                    end
                    if prompt.Enabled and LP:GetAttribute("ActiveTrialId") == activeId
                        and tonumber(LP:GetAttribute("TrialRoom")) == room
                        and hrp.Parent and (hrp.Position - part.Position).Magnitude <= prompt.MaxActivationDistance
                        and type(fireproximityprompt) == "function" then
                        local ok, err = pcall(fireproximityprompt, prompt)
                        if not ok then
                            warn("[Lunar Farm] Trial continue prompt failed: " .. tostring(err))
                        end
                    end
                end
            end

            local range = tonumber(cfg.AutoTrialRange) or 140
            local hrp   = G.getHRP()
            local enemies = {}
            local live = G.getLiveFolder()
            if live and hrp then
                for _, m in ipairs(live:GetChildren()) do
                    if G.isAliveModel(m) and m:GetAttribute("TrialId") == activeId
                        and m:GetAttribute("TrialRoomActive") == true then
                        local p = G.getModelPos(m)
                        if p and (fullAuto or (p - hrp.Position).Magnitude <= range) then
                            table.insert(enemies, m)
                        end
                    end
                end
            end
            table.sort(enemies, function(a,b)
                local pa = G.getModelPos(a); local pb = G.getModelPos(b)
                local hp = hrp and hrp.Position or Vector3.new()
                return pa and pb and (pa-hp).Magnitude < (pb-hp).Magnitude
            end)

            if #enemies > 0 then
                local t = enemies[1]
                for _, enemy in ipairs(enemies) do
                    if enemy == combatTarget then t = enemy; break end
                end
                if fullAuto and combatTarget ~= t then
                    local p = G.getModelPos(t)
                    if p and (p - hrp.Position).Magnitude > 12 then
                        local ok = pcall(function()
                            hrp.CFrame = CFrame.lookAt(p + Vector3.new(0,3,7), p)
                        end)
                        if ok then combatTarget = t end
                    else
                        combatTarget = t
                    end
                end
                if (now() - lastAtk) >= (tonumber(cfg.AutoTrialAttackDelay) or 0.12) then
                    farm.sendAttack(t); farm.sendDPC(); lastAtk = now()
                end
            else
                combatTarget = nil
                if fullAuto and not prompt and hrp and now() - lastButtonApproach >= 2 then
                    local button = getOpenNextButton(activeId, room)
                    if button and (hrp.Position - button.Position).Magnitude > 9 then
                        lastButtonApproach = now()
                        pcall(function()
                            hrp.CFrame = CFrame.new(button.Position + Vector3.new(0,3,0))
                        end)
                    end
                end
                -- An empty client-side list does not prove the room is clear:
                -- NPCs can stream out or spawn later. Never advance from this observation.
            end

        elseif inLobby or activeId then
            menuEnterAt = nil
            state.trialState = "LOBBY"
            if not activeId then
                clearedRoom = nil
                combatTarget = nil
                if fullAuto then enterReadyRoom() end
            end

        elseif secs ~= nil then
            lobbyId = nil
            lobbyObservedAt = nil
            if fullAuto and secs <= 60 then
                state.trialState = "GOING"
                local n = now()
                if R.TrialAction and not menuEnterAt and n - lastMenuEnter >= 3 then
                    local ok = pcall(function() R.TrialAction:FireServer("MenuEnter") end)
                    if ok then lastMenuEnter = n; menuEnterAt = n end
                end
                -- MenuEnter is the same request as the game's teleport menu.
                -- Without a lobby/active attribute after 3s, try the physical portal.
                if (not R.TrialAction or (menuEnterAt and n - menuEnterAt >= 3))
                    and n - lastPortalMove >= 2 then
                    local portal, hrp = getPortal(), G.getHRP()
                    if portal and hrp then
                        local ok = pcall(function()
                            hrp.CFrame = CFrame.new(portal.Position + Vector3.new(0,3,0))
                        end)
                        if ok then lastPortalMove = n end
                    end
                end
            else
                menuEnterAt = nil
                state.trialState = "WAITING"
            end
        else
            state.trialState = "IDLE"
        end
    end

    return {
        step = step,
        stop = function()
            if resultConnection then
                resultConnection:Disconnect()
                resultConnection = nil
            end
        end,
    }
end

return init
