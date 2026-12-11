-- pages/trial_page.lua
local function init(page, ctx, farm, stars, clicker, trialModule, UI, state)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page, "Auto Trial", "rbxassetid://6031068433")
    UI.makeToggle(mainBody,"Enabled",          "AutoTrialEnabled",     "Automatically enters and clears trials", getCFG)
    UI.makeToggle(mainBody,"Auto Continue",    "AutoTrialPressButton","Continues after clearing a wave",        getCFG)

    local statusLbl = UI.makeLabel(mainBody,"Status: OFF",T.Muted)
    statusLbl.Font=F.Bold; statusLbl.TextSize=13
    local timerLbl = UI.makeLabel(mainBody,"Next trial: --:--",T.TextSub)
    local roomLbl = UI.makeLabel(mainBody,"Room: -",     T.TextSub)
    local waveLbl = UI.makeLabel(mainBody,"Enemies: -", T.TextSub)
    local btnLbl  = UI.makeLabel(mainBody,"Button: -",  T.TextSub)

    UI.makeSlider(mainBody,"Attack Delay (s)",      "AutoTrialAttackDelay",0.03,0.5,0.01,2,"",getCFG)
    UI.makeSlider(mainBody,"Clear Delay (s)", "AutoTrialButtonDelay",0.1, 3.0,0.1, 1,"",getCFG)
    UI.makeSlider(mainBody,"Detection Range", "AutoTrialRange",      30,  400,10,  0,"",getCFG)

    local _, actBody = UI.makeSection(page,"Manual Actions","rbxassetid://6031225819")
    UI.makeButton(actBody,"Enter Trial",T.Blue,function()
        if R.TrialAction then
            local ok = pcall(function() R.TrialAction:FireServer("MenuEnter") end)
            btnLbl.Text=ok and "Button: sent" or "Button: failed"
        end
    end)
    UI.makeButton(actBody,"Return",Color3.fromRGB(100,40,50),function()
        if R.TrialAction then pcall(function() R.TrialAction:FireServer("Return") end) end
    end)

    -- Atualiza labels
    task.spawn(function()
        while state.RUNNING and page.Parent do
            local seconds = state.nextTrialSeconds
            if type(seconds) == "number" then
                timerLbl.Text = string.format("Next trial: %02d:%02d", math.floor(seconds / 60), seconds % 60)
            else
                timerLbl.Text = "Next trial: --:--"
            end
            local ts = state.trialState or "IDLE"
            local lp = ctx.LP
            local room = tonumber(lp:GetAttribute("TrialRoom") or 0) or 0
            if ts=="FIGHTING" then
                statusLbl.Text="Status: FIGHTING"; statusLbl.TextColor3=T.Good
                roomLbl.Text="Room: "..room
            elseif ts=="GOING" then
                statusLbl.Text="Status: MOVING"; statusLbl.TextColor3=T.Warn
            elseif ts=="WAITING" then
                statusLbl.Text="Status: WAITING"; statusLbl.TextColor3=T.Muted
            else
                statusLbl.Text="Status: "..(getCFG().AutoTrialEnabled and "ON" or "OFF")
                statusLbl.TextColor3=getCFG().AutoTrialEnabled and T.Blue or T.Muted
            end
            task.wait(0.3)
        end
    end)
end

return init
