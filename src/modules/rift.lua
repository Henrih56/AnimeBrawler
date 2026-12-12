-- modules/rift.lua
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local farm   = ctx.farm
    local state  = ctx.state

    local RiftStateObj = nil
    local lastAtk = 0

    local function resolveRift()
        if RiftStateObj and RiftStateObj.Parent then return end
        RiftStateObj = RS:FindFirstChild("RiftState")
    end

    local function getPortal()
        local hrp = G.getHRP()
        if not hrp then return nil end
        local best, bestD = nil, math.huge
        local cs = game:GetService("CollectionService")
        for _, obj in ipairs(cs:GetTagged("VacuumRiftVisual")) do
            local origin = obj:FindFirstChild("RiftOrigin") or obj:FindFirstChildWhichIsA("BasePart")
            if origin then
                local d = (origin.Position - hrp.Position).Magnitude
                if d < bestD then bestD = d; best = origin end
            end
        end
        return best
    end

    local function step()
        local cfg = getCFG()
        if not cfg.AutoRiftEnabled then state.riftStatus = "OFF"; return end
        if state.postEventReturnPending or state.postTrialReturnPending then return end
        resolveRift()
        if not (RiftStateObj and R.Action) then return end

        local rstate   = RiftStateObj:GetAttribute("State") or ""
        local riftId   = RiftStateObj:GetAttribute("RiftId") or ""
        local activeId = ctx.LP:GetAttribute("ActiveRiftId") or ""
        local isIn     = activeId ~= "" and activeId == riftId
        local srv      = WS:GetServerTimeNow()
        local portalOk = rstate == "RIFT_FORMING" and srv < (RiftStateObj:GetAttribute("PortalClosesAt") or 0)
        local isActive = rstate == "RIFT_ACTIVE"

        if isIn and isActive then
            local range = tonumber(cfg.AutoRiftRange) or 200
            local hrp   = G.getHRP()
            if hrp then
                for _, m in ipairs(G.getMobList()) do
                    local p = G.getModelPos(m)
                    if p and (p - hrp.Position).Magnitude <= range then
                        if (now() - lastAtk) >= (tonumber(cfg.AutoRiftAttackDelay) or 0.12) then
                            farm.sendAttack(m); farm.sendDPC(); lastAtk = now()
                        end
                        break
                    end
                end
            end
            state.riftStatus = "ATTACKING"
        elseif portalOk and not isIn then
            local portal = getPortal(); local hrp = G.getHRP()
            if portal and hrp then
                pcall(function() hrp.CFrame = CFrame.new(portal.Position + Vector3.new(0,3,0)) end)
            end
            state.riftStatus = "MOVING TO PORTAL"
        else
            state.riftStatus = "WAITING"
        end
    end

    return { step = step }
end

return init
