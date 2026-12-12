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

    local function step()
        local cfg = getCFG()
        local secs = getSecsUntilNext()
        state.nextTrialSeconds = secs
        if not cfg.AutoTrialEnabled then
            state.trialState = "IDLE"; menuEnterAt = nil; return
        end

        local activeId = LP:GetAttribute("ActiveTrialId")
        local inLobby  = LP:GetAttribute("InTrialLobby") == true

        local room = tonumber(LP:GetAttribute("TrialRoom")) or 0
        if activeId and room > 0 then
            menuEnterAt = nil
            state.trialState = "FIGHTING"
            if clearedRoom ~= room then
                clearedRoom = room
                combatTarget = nil
            end

            local range = tonumber(cfg.AutoTrialRange) or 140
            local hrp   = G.getHRP()
            local enemies = {}
            local live = G.getLiveFolder()
            if live and hrp then
                for _, m in ipairs(live:GetChildren()) do
                    if G.isAliveModel(m) and m:GetAttribute("TrialId") == activeId
                        and m:GetAttribute("TrialRoomActive") ~= false then
                        local p = G.getModelPos(m)
                        if p then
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
                if combatTarget ~= t then
                    local p = G.getModelPos(t)
                    if p and (p - hrp.Position).Magnitude > range then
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
                -- An empty client-side list does not prove the room is clear:
                -- NPCs can stream out or spawn later. Never advance from this observation.
            end

        elseif inLobby or activeId then
            menuEnterAt = nil
            state.trialState = "LOBBY"
            if not activeId then
                clearedRoom = nil
                combatTarget = nil
            end

        elseif secs ~= nil then
            if secs <= 60 then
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

    return { step = step }
end

return init
