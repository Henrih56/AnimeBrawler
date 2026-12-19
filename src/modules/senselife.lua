-- modules/senselife.lua
-- Sense Life: claim automatico das missoes diarias

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local now    = ctx.now
    local state  = ctx.state

    local lastAt = 0
    local busy   = false

    local function step()
        local cfg = getCFG()
        if not (cfg.AutoSenseLifeEnabled and R.SenseLifeDaily and R.SenseLifeAction) then return end
        if busy then return end

        local delay = math.max(5, tonumber(cfg.AutoSenseLifeDelay) or 30)
        if (now() - lastAt) < delay then return end
        lastAt = now()
        busy   = true

        task.spawn(function()
            local ok, data = pcall(function() return R.SenseLifeDaily:InvokeServer() end)
            if not ok or type(data) ~= "table" then
                state.senseStatus = "UNAVAILABLE"
                busy = false
                return
            end

            local quests  = type(data.Quests) == "table" and data.Quests or {}
            local claimed = 0
            for _, q in ipairs(quests) do
                if type(q) == "table" and q.Ready and not q.Claimed then
                    local payload = {
                        Day    = data.Day,
                        Id     = q.Id,
                        Through = q.ClaimThrough,
                    }
                    local sent = pcall(function()
                        R.SenseLifeAction:FireServer("ClaimDailyMission", payload)
                    end)
                    if sent then claimed = claimed + 1 end
                end
            end

            state.senseStatus  = string.format("SENT %d/%d", claimed, #quests)
            state.senseResetAt = data.ResetAt
            busy = false
        end)
    end

    return { step = step }
end

return init
