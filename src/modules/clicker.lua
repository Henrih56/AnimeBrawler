-- modules/clicker.lua
-- Auto Clicker (SetSetting server-side) + Rapid Click (DPC spam)

local function init(ctx)
    local Input = game:GetService("UserInputService")
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local now    = ctx.now
    local LP     = ctx.LP
    local state  = ctx.state

    local lastClick    = 0
    local clickActive  = false
    local clickEnabled = false  -- se ja enviou SetSetting ao servidor
    local serverEnabling = false
    local lastServerAttempt = -math.huge

    local lastRapid    = 0
    local dpcButton    = nil

    -- Encontra o DPCButton no PlayerGui (botao redondo de ataque)
    local function findDPC()
        if dpcButton and dpcButton.Parent then return dpcButton end
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return nil end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiButton") and d.Name == "DPCButton" then
                dpcButton = d; return d
            end
        end
        return nil
    end

    local function cursorOverMenu()
        local main = state.guiMain
        if not (main and main.Parent and main.Visible) then return false end
        local pointer = Input:GetMouseLocation()
        local pos, size = main.AbsolutePosition, main.AbsoluteSize
        return pointer.X >= pos.X - 32 and pointer.X <= pos.X + size.X + 32
            and pointer.Y >= pos.Y - 32 and pointer.Y <= pos.Y + size.Y + 32
    end

    local function enableServer()
        if clickEnabled or not R.Action then
            serverEnabling = false
            return
        end
        local isFree = LP:GetAttribute("FreeAutoClickerGroupMember") == true
        if R.CheckFreeAutoClickerGroup then
            pcall(function() R.CheckFreeAutoClickerGroup:InvokeServer() end)
            task.wait(0.5)
            isFree = LP:GetAttribute("FreeAutoClickerGroupMember") == true
        end
        if not (getCFG().AutoClickerEnabled and state.RUNNING and R.Action) then
            serverEnabling = false
            return
        end
        local ok
        if isFree then
            ok = pcall(function() R.Action:FireServer("SetSetting","FreeAutoClicker",true) end)
        else
            ok = pcall(function() R.Action:FireServer("SetSetting","AutoClicker",true) end)
        end
        clickEnabled = ok
        serverEnabling = false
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
        clickActive = true
        if R.Action and not clickEnabled and not serverEnabling
            and now() - lastServerAttempt >= 2 then
            serverEnabling = true
            lastServerAttempt = now()
            task.spawn(enableServer)
        end
        local delay = 1 / (tonumber(cfg.AutoClickerCPS) or 20)
        if (now() - lastClick) < delay then return true end
        lastClick = now()
        local button = findDPC()
        if button and button.Visible then
            local ok = pcall(function() button:Activate() end)
            if ok then return true end
        end
        if cursorOverMenu() then return true end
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
        disableServer= disableServer,
    }
end

return init
