-- pages/settings_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T = UI.T

    local _, actBody = UI.makeSection(page,"Actions","rbxassetid://6031225819")
    local function row()
        local container = UI.mk("Frame", {
            BackgroundTransparency=1, Size=UDim2.new(1,0,0,34),
        }, actBody)
        UI.mk("UIListLayout", {
            FillDirection=Enum.FillDirection.Horizontal,
            Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder,
        }, container)
        return container
    end
    local function action(parent, text, color, callback)
        local button = UI.makeButton(parent, text, color, callback)
        button.Size = UDim2.new(0.5,-4,1,0)
        return button
    end

    local tools = row()
    action(tools,"Equip Best",T.Card,function()
        farm.equipBest()
    end)
    action(tools,"Enable Auto Clicker",T.Card,function()
        clicker.forceEnable()
    end)

    local controls = row()
    local stop = action(controls,"Stop All",T.Card,function()
        local cfg = getCFG()
        cfg.Enabled=false; cfg.AutoStarsEnabled=false; cfg.AutoTrialEnabled=false
        cfg.AutoRaidEnabled=false; cfg.AutoRiftEnabled=false
        cfg.AutoCastleEnabled=false; cfg.AutoQuestEnabled=false
        cfg.FighterModeEnabled=false; cfg.AutoFeedEnabled=false
        cfg.AutoClickerEnabled=false; cfg.RapidFireEnabled=false
        state.RUNNING = false
        trial.stop()
        clicker.disableServer()
    end)
    stop.TextColor3 = T.Bad
    local close = action(controls,"Close UI",T.Card,function()
        if state.gui and state.gui.Parent then
            state.RUNNING = false
            trial.stop()
            clicker.disableServer()
            task.wait(0.1)
            state.gui:Destroy()
        end
    end)
    close.TextColor3 = T.Bad
end

return init
