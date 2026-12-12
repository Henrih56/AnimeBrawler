-- pages/settings_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T = UI.T
    local refreshAccent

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
        Text=UI.getTheme().."  v",TextColor3=T.Text,TextSize=12},themeRow)
    UI.corner(themeButton,6)
    UI.stroke(themeButton,T.StrokeL)
    local options = UI.mk("CanvasGroup",{Position=UDim2.fromOffset(0,56),
        Size=UDim2.new(1,0,0,0),BackgroundTransparency=1,
        GroupTransparency=1,Visible=false},themeRow)
    UI.mk("UIListLayout",{Padding=UDim.new(0,2)},options)
    local expanded=false
    local popupRevision=0
    local function showOptions(visible)
        popupRevision=popupRevision+1
        local revision=popupRevision
        expanded=visible
        local height=visible and #UI.getThemes()*30 or 0
        if visible then options.Visible=true end
        UI.animate(themeRow,{Size=UDim2.new(1,0,0,56+height)},0.17)
        UI.animate(options,{Size=UDim2.new(1,0,0,height),
            GroupTransparency=visible and 0 or 1},0.17)
        if not visible then
            task.delay(0.18,function()
                if revision==popupRevision and options.Parent then options.Visible=false end
            end)
        end
        themeButton.Text=UI.getTheme()..(visible and "  ^" or "  v")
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
                if refreshAccent then refreshAccent() end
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

    UI.makeSlider(interfaceBody,"Tamanho do menu (%)","UIScale",70,125,5,0,
        "Ajusta o menu ao espaço disponível",getCFG,state.setUIScale)

    local accentLabel = UI.mk("TextLabel",{BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,20),Font=UI.F.Reg,Text="Accent Color",
        TextColor3=T.Text,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},interfaceBody)
    local accentRow = UI.mk("Frame",{BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,30)},interfaceBody)
    UI.mk("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,
        Padding=UDim.new(0,8)},accentRow)
    local swatches = {}
    refreshAccent=function()
        for name, swatch in pairs(swatches) do
            local selected = name==UI.getAccent()
            local border=swatch:FindFirstChildOfClass("UIStroke")
            UI.animate(swatch,{BackgroundColor3=UI.getAccentColor(name)},0.18)
            if border then UI.animate(border,{Color=T.Text,
                Transparency=selected and 0 or 1},0.18) end
        end
    end
    for _,name in ipairs(UI.getAccents()) do
        local swatch=UI.mk("TextButton",{Size=UDim2.fromOffset(26,26),
            BackgroundColor3=UI.getAccentColor(name),BorderSizePixel=0,
            Text="",AutoButtonColor=false},accentRow)
        UI.corner(swatch,7)
        UI.stroke(swatch,T.Text,1,2)
        swatches[name]=swatch
        swatch.MouseButton1Click:Connect(function()
            if state.setUIAccent(name) then refreshAccent() end
        end)
        swatch.MouseEnter:Connect(function()
            accentLabel.Text="Accent Color · "..name
        end)
        swatch.MouseLeave:Connect(function()
            accentLabel.Text="Accent Color"
        end)
    end
    refreshAccent()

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
    local function action(parent, text, color, callback, iconName)
        local button = UI.makeButton(parent, text, color, callback)
        button.Size = UDim2.new(0.5,-4,1,0)
        button.Text=""
        local icon=UI.Icons.create(button,iconName,color==T.Card and T.Accent or color,16)
        icon.Position=UDim2.new(0,12,0.5,-8)
        local label=UI.mk("TextLabel",{BackgroundTransparency=1,
            Position=UDim2.fromOffset(36,0),Size=UDim2.new(1,-44,1,0),
            Font=UI.F.Reg,Text=text,TextColor3=T.Text,TextSize=12,
            TextXAlignment=Enum.TextXAlignment.Left},button)
        return button,label,icon
    end

    local tools = row()
    local equipButton = action(tools,"Equip Best",T.Card,function()
        farm.equipBest(true)
    end,"raid")
    local clickButton = action(tools,"Enable Auto Clicker",T.Card,function()
        clicker.forceEnable()
    end,"bolt")
    task.spawn(function()
        while state.RUNNING and page.Parent do
            local unavailable = not ctx.remotes.Action
            UI.setDisabled(equipButton,unavailable)
            UI.setDisabled(clickButton,unavailable)
            task.wait(1)
        end
    end)

    local controls = row()
    local stop, stopLabel, stopIcon = action(controls,"Stop All",T.Card,function()
        local cfg = getCFG()
        cfg.Enabled=false; cfg.AutoStarsEnabled=false; cfg.AutoTrialEnabled=false
        cfg.AutoRaidEnabled=false; cfg.AutoRiftEnabled=false
        cfg.AutoCastleEnabled=false; cfg.AutoQuestEnabled=false
        cfg.FighterModeEnabled=false; cfg.AutoFeedEnabled=false
        cfg.AutoClickerEnabled=false; cfg.RapidFireEnabled=false
        state.RUNNING = false
        trial.stop()
        clicker.disableServer()
    end,"targets")
    stopLabel.TextColor3=T.Bad
    UI.Icons.setColor(stopIcon,T.Bad)
    local close, closeLabel, closeIcon = action(controls,"Close UI",T.Card,function()
        if state.gui and state.gui.Parent then
            state.RUNNING = false
            trial.stop()
            clicker.disableServer()
            task.wait(0.1)
            state.gui:Destroy()
        end
    end,"power")
    closeLabel.TextColor3=T.Bad
    UI.Icons.setColor(closeIcon,T.Bad)
end

return init
