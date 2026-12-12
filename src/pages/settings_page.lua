-- pages/settings_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T = UI.T

    local _, interfaceBody = UI.makeSection(page,"Interface")
    local themeRow = UI.mk("Frame", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,56), ClipsDescendants=true,
    }, interfaceBody)
    UI.mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,20),
        Font=UI.F.Reg,Text="Tema",TextColor3=T.Text,TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left},themeRow)
    local themeButton = UI.mk("TextButton",{Position=UDim2.fromOffset(0,22),
        Size=UDim2.new(1,0,0,30),BackgroundColor3=T.CardHov,
        BorderSizePixel=0,AutoButtonColor=false,Font=UI.F.Reg,
        Text=UI.getTheme().."  ▾",TextColor3=T.Text,TextSize=12},themeRow)
    UI.corner(themeButton,6)
    UI.stroke(themeButton,T.StrokeL)
    local options = UI.mk("Frame",{Position=UDim2.fromOffset(0,56),
        Size=UDim2.new(1,0,0,0),BackgroundTransparency=1},themeRow)
    UI.mk("UIListLayout",{Padding=UDim.new(0,2)},options)
    local expanded=false
    local function showOptions(visible)
        expanded=visible
        local height=visible and #UI.getThemes()*30 or 0
        themeRow.Size=UDim2.new(1,0,0,56+height)
        options.Size=UDim2.new(1,0,0,height)
        themeButton.Text=UI.getTheme()..(visible and "  ▴" or "  ▾")
    end
    for _, name in ipairs(UI.getThemes()) do
        local option = UI.mk("TextButton",{Size=UDim2.new(1,0,0,28),
            BackgroundColor3=T.CardHov,BorderSizePixel=0,AutoButtonColor=false,
            Font=UI.F.Reg,Text=name,TextColor3=T.Text,TextSize=12},options)
        UI.corner(option,5)
        option.Activated:Connect(function()
            local ok, applied = pcall(state.setUITheme,name)
            if not ok then
                warn("[Lunar Farm] Theme error: "..tostring(applied))
            elseif applied then
                showOptions(false)
            end
        end)
    end
    themeButton.MouseButton1Click:Connect(function() showOptions(not expanded) end)

    local bindRow = UI.mk("Frame",{BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,32)},interfaceBody)
    UI.mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,-110,1,0),
        Font=UI.F.Reg,Text="Ocultar / mostrar UI",TextColor3=T.Text,
        TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},bindRow)
    local bindButton = UI.mk("TextButton",{AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(100,26),
        BackgroundColor3=T.CardHov,BorderSizePixel=0,AutoButtonColor=false,
        Font=UI.F.Mono,Text=state.getUIKeybind().Name,TextColor3=T.Text,
        TextSize=12},bindRow)
    UI.corner(bindButton,5)
    UI.stroke(bindButton,T.StrokeL)
    bindButton.MouseButton1Click:Connect(function()
        bindButton.Text="Pressione..."
        state.beginUIKeybind(function(key)
            if bindButton.Parent then bindButton.Text=(key or state.getUIKeybind()).Name end
        end)
    end)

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
        farm.equipBest(true)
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
