-- modules/clicker.lua
-- Auto Clicker (SetSetting server-side) + Rapid Click (DPC spam)

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local now    = ctx.now
    local LP     = ctx.LP
    local state  = ctx.state

    local lastClick    = 0
    local clickActive  = false
    local clickEnabled = false  -- se ja enviou SetSetting ao servidor

    local lastRapid    = 0
    local dpcButton    = nil

    -- Encontra o DPCButton no PlayerGui (botao redondo de ataque)
    local function findDPC()
        if dpcButton and dpcButton.Parent then return dpcButton end
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return nil end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("ImageButton") and d.Name == "DPCButton" then
                dpcButton = d; return d
            end
        end
        return nil
    end

    local function enableServer()
        if clickEnabled or not R.Action then return end
        local isFree = LP:GetAttribute("FreeAutoClickerGroupMember") == true
        if R.CheckFreeAutoClickerGroup then
            pcall(function() R.CheckFreeAutoClickerGroup:InvokeServer() end)
            task.wait(0.5)
            isFree = LP:GetAttribute("FreeAutoClickerGroupMember") == true
        end
        if isFree then
            pcall(function() R.Action:FireServer("SetSetting","FreeAutoClicker",true) end)
        else
            pcall(function() R.Action:FireServer("SetSetting","AutoClicker",true) end)
        end
        clickEnabled = true
    end

    local function disableServer()
        if not (clickEnabled and R.Action) then return end
        local isFree = LP:GetAttribute("FreeAutoClickerGroupMember") == true
        if isFree then
            pcall(function() R.Action:FireServer("SetSetting","FreeAutoClicker",false) end)
        else
            pcall(function() R.Action:FireServer("SetSetting","AutoClicker",false) end)
        end
        clickEnabled = false
    end

    -- Loop Auto Clicker
    local function clickStep()
        local cfg = getCFG()
        if not cfg.AutoClickerEnabled then
            if clickActive then disableServer(); clickActive = false end
            return false  -- indica: espera mais
        end
        if not clickActive then
            clickActive = true
            task.spawn(enableServer)
        end
        local delay = 1 / (tonumber(cfg.AutoClickerCPS) or 20)
        if (now() - lastClick) < delay then return true end
        lastClick = now()
        local ok = pcall(function() mouse1click() end)
        if not ok then
            pcall(function() mouse1press(); mouse1release() end)
        end
        return true
    end

    -- Loop Rapid Click (spam DPC)
    local function rapidStep()
        local cfg = getCFG()
        if not cfg.RapidFireEnabled then return false end
        local delay = tonumber(cfg.RapidFireDelay) or 0.01
        if (now() - lastRapid) < delay then return true end
        lastRapid = now()
        if R.Action then pcall(function() R.Action:FireServer("DPC") end) end
        local btn = findDPC()
        if btn then pcall(function() btn:Activate() end) end
        return true
    end

    return {
        clickStep    = clickStep,
        rapidStep    = rapidStep,
        enableServer = enableServer,
        disableServer= disableServer,
        forceEnable  = function()
            clickEnabled = false
            task.spawn(enableServer)
        end,
    }
end

return init
