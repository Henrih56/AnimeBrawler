-- pages/trial_page.lua
local function init(page, ctx, farm, stars, clicker, trialModule, UI, state)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page, "Auto Trial", "rbxassetid://6031068433")
    UI.makeToggle(mainBody,"Enabled", "AutoTrialEnabled", "", getCFG)
    local modeRow = UI.mk("Frame", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,34),
    }, mainBody)
    UI.mk("UIListLayout", {
        FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,8),
    }, modeRow)
    local modeButtons = {}
    local rangeCard
    local function refreshMode()
        local selected = getCFG().AutoTrialMode or "Full Auto"
        for mode, button in pairs(modeButtons) do
            button.BackgroundColor3 = mode == selected and T.Accent or T.Card
            button.TextColor3 = mode == selected and T.White or T.TextSub
        end
        if rangeCard then rangeCard.Visible = selected == "Attack Only" end
    end
    for _, mode in ipairs({"Full Auto", "Attack Only"}) do
        local button = UI.mk("TextButton", {
            Size=UDim2.new(0.5,-4,1,0), BackgroundColor3=T.Card,
            BorderSizePixel=0, AutoButtonColor=false,
            Text=mode, TextColor3=T.TextSub, Font=F.Semi, TextSize=12,
        }, modeRow)
        UI.corner(button,7)
        modeButtons[mode] = button
        button.MouseButton1Click:Connect(function()
            getCFG().AutoTrialMode = mode
            refreshMode()
        end)
    end
    refreshMode()

    local statusLbl = UI.makeLabel(mainBody,"Status: OFF",T.Muted)
    statusLbl.Font=F.Bold; statusLbl.TextSize=13
    local timerLbl = UI.makeLabel(mainBody,"Next trial: --:--",T.TextSub)
    local roomLbl = UI.makeLabel(mainBody,"Room: -",     T.TextSub)
    local waveLbl = UI.makeLabel(mainBody,"Enemies: -", T.TextSub)
    local btnLbl  = UI.makeLabel(mainBody,"Button: -",  T.TextSub)

    UI.makeSlider(mainBody,"Attack Delay (s)",      "AutoTrialAttackDelay",0.03,0.5,0.01,2,"",getCFG)
    rangeCard = UI.makeSlider(mainBody,"Attack Range (studs)", "AutoTrialRange",
        5, 400, 5, 0, "Attack Only: targets inside this radius", getCFG)
    refreshMode()

    local _, actBody = UI.makeSection(page,"Manual Actions","rbxassetid://6031225819")
    local actionRow = UI.mk("Frame", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,36),
    }, actBody)
    UI.mk("UIListLayout", {
        FillDirection=Enum.FillDirection.Horizontal,
        Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder,
    }, actionRow)
    local join = UI.makeButton(actionRow,"Join Lobby",T.AccentD,function()
        if R.TrialAction then
            local ok = pcall(function() R.TrialAction:FireServer("MenuEnter") end)
            btnLbl.Text=ok and "Button: sent" or "Button: failed"
        end
    end)
    join.Size = UDim2.new(0.5,-4,1,0)
    join.LayoutOrder = 1
    local leave = UI.makeButton(actionRow,"Leave Trial",T.Card,function()
        if R.TrialAction then pcall(function() R.TrialAction:FireServer("Return") end) end
    end)
    leave.Size = UDim2.new(0.5,-4,1,0)
    leave.LayoutOrder = 2
    leave.TextColor3 = T.Bad
    local outline = leave:FindFirstChildOfClass("UIStroke")
    if outline then outline.Color = T.Bad; outline.Transparency = 0.6 end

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
            refreshMode()
            local lp = ctx.LP
            local room = tonumber(lp:GetAttribute("TrialRoom") or 0) or 0
            if ts=="FIGHTING" then
                statusLbl.Text="Status: FIGHTING"; statusLbl.TextColor3=T.Good
                roomLbl.Text="Room: "..room
            elseif ts=="GOING" then
                statusLbl.Text="Status: MOVING"; statusLbl.TextColor3=T.Warn
            elseif ts=="LOBBY" then
                statusLbl.Text="Status: LOBBY"; statusLbl.TextColor3=T.Warn
            elseif ts=="RETURNING" then
                statusLbl.Text="Status: RETURNING"; statusLbl.TextColor3=T.Warn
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
