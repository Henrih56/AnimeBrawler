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
    local waveClear = false
    local btnSent   = false
    local lastClear = 0

    local function getSecsUntilNext()
        local ts = RS:FindFirstChild("TrialState")
        if not ts then return nil end
        local nextAt = ts:GetAttribute("NextAt")
        if not nextAt then return nil end
        local ok, t = pcall(function() return WS:GetServerTimeNow() end)
        return nextAt - (ok and t or 0)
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
        if not cfg.AutoTrialEnabled then
            state.trialState = "IDLE"; return
        end
        if not R.Action then return end

        local activeId = LP:GetAttribute("ActiveTrialId")
        local inLobby  = LP:GetAttribute("InTrialLobby") == true
        local secs     = getSecsUntilNext()

        if activeId then
            state.trialState = "FIGHTING"
            waveClear = false

            local range = tonumber(cfg.AutoTrialRange) or 140
            local hrp   = G.getHRP()
            local enemies = {}
            local live = G.getLiveFolder()
            if live and hrp then
                for _, m in ipairs(live:GetChildren()) do
                    if G.isAliveModel(m) then
                        local p = G.getModelPos(m)
                        if p and (p - hrp.Position).Magnitude <= range then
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
                waveClear = false; btnSent = false
                local t = enemies[1]
                farm.teleportNear(t)
                if (now() - lastAtk) >= (tonumber(cfg.AutoTrialAttackDelay) or 0.12) then
                    farm.sendAttack(t); farm.sendDPC(); lastAtk = now()
                end
            else
                if not waveClear then waveClear = true; lastClear = now(); btnSent = false end
                local bd = tonumber(cfg.AutoTrialButtonDelay) or 0.5
                if cfg.AutoTrialPressButton and not btnSent and (now()-lastClear) >= bd then
                    btnSent = true
                    if R.TrialAction then pcall(function() R.TrialAction:FireServer("Enter") end) end
                end
            end

        elseif inLobby then
            state.trialState = "GOING"

        elseif secs ~= nil then
            if secs <= 10 and secs > 0 then
                state.trialState = "GOING"
                local portal = getPortal(); local hrp = G.getHRP()
                if portal and hrp then
                    pcall(function()
                        hrp.CFrame = CFrame.lookAt(portal.Position + Vector3.new(0,3,10), portal.Position)
                    end)
                end
            elseif secs <= 0 then
                state.trialState = "GOING"
                local deadline = now() + 15
                local portal = getPortal()
                while not LP:GetAttribute("ActiveTrialId") and now() < deadline do
                    local hrp = G.getHRP()
                    if portal and hrp then
                        pcall(function() hrp.CFrame = CFrame.new(portal.Position + Vector3.new(0,3,0)) end)
                        if R.TrialAction then pcall(function() R.TrialAction:FireServer("Enter") end) end
                    end
                    task.wait(0.2)
                end
            else
                state.trialState = "WAITING"
            end
        else
            state.trialState = "IDLE"
        end
    end

    return { step = step }
end

return init
