-- modules/raid.lua
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local farm   = ctx.farm
    local state  = ctx.state

    local RaidStateObj = nil
    local lastAtk = 0

    local function resolveRaid()
        if RaidStateObj and RaidStateObj.Parent then return end
        RaidStateObj = RS:FindFirstChild("RaidState")
        if not RaidStateObj then
            for _, d in ipairs(RS:GetDescendants()) do
                if d.Name == "RaidState" then RaidStateObj = d; break end
            end
        end
    end

    local function getPortal()
        local hrp = G.getHRP()
        if not hrp then return nil end
        local best, bestD = nil, math.huge
        for _, m in ipairs(WS:GetDescendants()) do
            if m:IsA("Model") and m:GetAttribute("PortalVisible") == true then
                local part = m:FindFirstChild("Entry", true) or m:FindFirstChildWhichIsA("BasePart", true)
                if part then
                    local d = (part.Position - hrp.Position).Magnitude
                    if d < bestD then bestD = d; best = part end
                end
            end
        end
        return best
    end

    local function step()
        local cfg = getCFG()
        if not cfg.AutoRaidEnabled then state.raidStatus = "OFF"; return end
        if state.postEventReturnPending or state.postTrialReturnPending then return end
        resolveRaid()
        if not (RaidStateObj and R.Action) then return end

        local rstate   = RaidStateObj:GetAttribute("State") or ""
        local raidId   = RaidStateObj:GetAttribute("RaidId") or ""
        local activeId = ctx.LP:GetAttribute("ActiveRaidId")
        local isIn     = activeId ~= nil and activeId == raidId and activeId ~= ""
        local srv      = WS:GetServerTimeNow()
        local portalOk = rstate == "RAID_FORMING" and srv < (RaidStateObj:GetAttribute("PortalClosesAt") or 0)
        local isActive = rstate == "RAID_ACTIVE_PORTAL_CLOSED"

        if isIn and isActive then
            -- Ataca inimigos no range
            local range = tonumber(cfg.AutoRaidRange) or 200
            local hrp   = G.getHRP()
            if hrp then
                for _, m in ipairs(G.getMobList()) do
                    local p = G.getModelPos(m)
                    if p and (p - hrp.Position).Magnitude <= range then
                        if (now() - lastAtk) >= (tonumber(cfg.AutoRaidAttackDelay) or 0.12) then
                            farm.sendAttack(m); farm.sendDPC(); lastAtk = now()
                        end
                        break
                    end
                end
            end
            state.raidStatus = "ATTACKING"
        elseif portalOk and not isIn then
            -- Vai ao portal
            local portal = getPortal()
            local hrp = G.getHRP()
            if portal and hrp then
                pcall(function() hrp.CFrame = CFrame.new(portal.Position + Vector3.new(0,3,0)) end)
            end
            state.raidStatus = "MOVING TO PORTAL"
        else
            state.raidStatus = "WAITING"
        end
    end

    return { step = step }
end

return init
