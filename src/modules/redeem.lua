-- modules/redeem.lua
-- Auto Redeem: cada codigo da lista e enviado uma vez por sessao

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local now    = ctx.now
    local state  = ctx.state

    local attempted = {}
    local index     = 1
    local lastAt    = 0

    local function step()
        local cfg = getCFG()
        if not (cfg.AutoRedeemEnabled and R.Action) then return end
        local codes = cfg.AutoRedeemCodes
        if type(codes) ~= "table" or #codes == 0 then return end

        local delay = math.max(1, tonumber(cfg.AutoRedeemDelay) or 5)
        if (now() - lastAt) < delay then return end
        lastAt = now()

        while index <= #codes and attempted[tostring(codes[index])] do
            index = index + 1
        end
        if index > #codes then
            state.redeemStatus = "DONE (" .. #codes .. " codes)"
            return
        end

        local code = tostring(codes[index])
        attempted[code] = true
        index = index + 1
        if code == "" then return end

        local ok = pcall(function() R.Action:FireServer("RedeemCode", code) end)
        state.redeemStatus = ok and ("SENT: " .. code) or ("FAILED: " .. code)
    end

    local function reset()
        attempted = {}
        index     = 1
        lastAt    = 0
        state.redeemStatus = "-"
    end

    return { step = step, reset = reset }
end

return init
