-- modules/castle.lua
local RS = game:GetService("ReplicatedStorage")

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local farm   = ctx.farm
    local state  = ctx.state

    local CastleRemote = nil
    local castleState  = nil
    local lastAtk      = 0

    local function resolve()
        if CastleRemote and CastleRemote.Parent then return end
        local gr = RS:FindFirstChild("GameRemotes")
        CastleRemote = gr and gr:FindFirstChild("CastleAction")
        if CastleRemote and not castleState then
            CastleRemote.OnClientEvent:Connect(function(key, data)
                if type(data) == "table" then castleState = data
                elseif key == "Hide" then castleState = nil end
            end)
            pcall(function() CastleRemote:FireServer("Sync") end)
        end
    end

    local function step()
        local cfg = getCFG()
        if not cfg.AutoCastleEnabled then state.castleStatus = "OFF"; return end
        if state.postEventReturnPending or state.postTrialReturnPending then return end
        resolve()
        if not CastleRemote then return end

        local cs = castleState
        if not cs then state.castleStatus = "WAITING FOR DATA"; return end

        local phase = cs.Phase or ""
        -- Expõe dados de wave/fase para a UI
        state.castlePhase = phase
        state.castleWave  = cs.Wave or cs.WaveNum or nil

        if phase == "ACTIVE" then
            local range = tonumber(cfg.AutoCastleRange) or 200
            local hrp   = G.getHRP()
            if hrp then
                for _, m in ipairs(G.getMobList()) do
                    local p = G.getModelPos(m)
                    if p and (p - hrp.Position).Magnitude <= range then
                        if (now() - lastAtk) >= (tonumber(cfg.AutoCastleAttackDelay) or 0.12) then
                            farm.sendAttack(m); farm.sendDPC(); lastAtk = now()
                        end
                        break
                    end
                end
            end
            state.castleStatus = "ATTACKING"
        elseif phase == "CARD_SELECTION" and cfg.AutoCastleAutoChoose then
            local cards = cs.Cards or {}
            if #cards > 0 then
                pcall(function() CastleRemote:FireServer("ChooseCard", cards[1].Id) end)
                state.castleStatus = "CHOOSING CARD"
            else
                state.castleStatus = "WAITING FOR CARDS"
            end
        elseif phase == "" or phase == "WAITING" then
            state.castleStatus = "WAITING"
        else
            state.castleStatus = "PHASE: " .. phase
        end
    end

    return { step = step }
end

return init
