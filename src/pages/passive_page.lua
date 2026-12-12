-- Lua / src/pages/passive_page.lua / executor Roblox / seleção de UID e passivas-alvo.
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F = UI.T, UI.F
    local mk = UI.mk
    local passive = ctx.passive

    local _, picker = UI.makeSection(page,"Brawler para passiva")
    local selectedLabel = UI.makeLabel(picker,"Selecione um brawler",T.TextSub)
    local list = mk("ScrollingFrame",{BackgroundColor3=T.CardHov,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,160),CanvasSize=UDim2.fromOffset(0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
        ScrollBarImageColor3=T.Accent},picker)
    UI.corner(list,7)
    UI.padding(list,6,6,6,6)
    mk("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)

    local function refreshFighters()
        for _,node in ipairs(list:GetChildren()) do
            if node:IsA("GuiObject") then node:Destroy() end
        end
        local snap = state.cachedSnapshot
        local inventory = snap and snap.Inventory
        local selected = tostring(getCFG().AutoPassiveUID or "")
        local display = nil
        if type(inventory) == "table" then
            for _, fighter in ipairs(inventory) do
                local uid = tostring(fighter.UID or "")
                if uid ~= "" then
                    local name = (type(fighter.Nickname) == "string" and fighter.Nickname ~= "")
                        and fighter.Nickname or tostring(fighter.Name or uid)
                    local passiveId = tostring(fighter.PassiveId or "sem passiva")
                    local text = name .. "  ·  " .. passiveId .. "  [" .. uid .. "]"
                    local row = mk("TextButton",{Size=UDim2.new(1,-6,0,30),
                        BackgroundColor3=uid == selected and T.AccentD or T.Card,
                        BorderSizePixel=0,AutoButtonColor=false,Text=text,
                        Font=F.Reg,TextColor3=T.Text,TextSize=11,
                        TextTruncate=Enum.TextTruncate.AtEnd,
                        TextXAlignment=Enum.TextXAlignment.Left},list)
                    UI.corner(row,5)
                    UI.padding(row,0,0,8,8)
                    row.MouseButton1Click:Connect(function()
                        getCFG().AutoPassiveUID=uid
                        selectedLabel.Text="Selecionado: " .. name
                        refreshFighters()
                    end)
                    if uid == selected then display = name end
                end
            end
        end
        selectedLabel.Text=display and ("Selecionado: " .. display)
            or "Selecione um brawler do inventário"
    end

    UI.makeButton(picker,"Atualizar inventário",T.Card,function()
        if ctx.snapshot then ctx.snapshot.refresh() end
        refreshFighters()
    end)

    local _, mode = UI.makeSection(page,"Moeda para reroll")
    local currencyRow = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,36)},mode)
    mk("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,8)},currencyRow)
    local currencyButtons = {}
    for _,currency in ipairs({"Shards","Crystal"}) do
        local button = mk("TextButton",{Size=UDim2.new(0.5,-4,1,0),
            BackgroundColor3=T.Card,BorderSizePixel=0,AutoButtonColor=false,
            Text=currency == "Shards" and "Universal Shards" or "World Crystal",
            Font=F.Reg,TextColor3=T.Text,TextSize=12},currencyRow)
        UI.corner(button,6)
        currencyButtons[currency]=button
        button.MouseButton1Click:Connect(function()
            getCFG().AutoPassiveCurrency=currency
            for name, choice in pairs(currencyButtons) do
                choice.BackgroundColor3=name == currency and T.AccentD or T.Card
            end
        end)
    end
    local chosen = getCFG().AutoPassiveCurrency
    if currencyButtons[chosen] then currencyButtons[chosen].BackgroundColor3=T.AccentD end
    UI.makeLabel(mode,"Shards universais ou o crystal do mundo do brawler.",T.TextSub)

    local _, targets = UI.makeSection(page,"Parar nestas passivas")
    UI.makeLabel(targets,"Marque uma ou mais; para na primeira obtida.",T.TextSub)
    local passiveList = mk("ScrollingFrame",{BackgroundColor3=T.CardHov,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,190),CanvasSize=UDim2.fromOffset(0,0),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
        ScrollBarImageColor3=T.Accent},targets)
    UI.corner(passiveList,7)
    UI.padding(passiveList,6,6,6,6)
    mk("UIListLayout",{Padding=UDim.new(0,4)},passiveList)
    local choices = {}
    for _,definition in ipairs(passive and passive.definitions or {}) do
        local id = definition.Id
        local button = mk("TextButton",{Size=UDim2.new(1,-6,0,28),
            BackgroundColor3=T.Card,BorderSizePixel=0,AutoButtonColor=false,
            Font=F.Reg,Text=definition.Name .. "  ·  " .. definition.Rarity,
            TextColor3=T.Text,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left},passiveList)
        UI.corner(button,5)
        UI.padding(button,0,0,9,9)
        choices[id]=button
        button.MouseButton1Click:Connect(function()
            local selected=getCFG().AutoPassiveTargets
            if type(selected) ~= "table" then selected={}; getCFG().AutoPassiveTargets=selected end
            selected[id]=not selected[id]
            button.BackgroundColor3=selected[id] and T.AccentD or T.Card
        end)
    end
    if not next(choices) then
        UI.makeLabel(targets,"PassiveConfig não disponível neste jogo.",T.Bad)
    end

    local _, control = UI.makeSection(page,"Auto Passive")
    local _, refreshToggle = UI.makeToggle(control,"Ativar Auto Passive",
        "AutoPassiveEnabled","Para ao obter qualquer passiva selecionada",getCFG)
    UI.makeToggle(control,"Trocar passivas protegidas",
        "AutoPassiveReplaceProtected","Continua com míticas que não são seu alvo",getCFG)
    local status = UI.makeLabel(control,"Status: aguardando",T.TextSub)
    status.Size=UDim2.new(1,0,0,36)
    local rolls = UI.makeLabel(control,"Rerolls: 0",T.TextSub)
    UI.makeButton(control,"Parar",T.Card,function()
        if passive then passive.cancel()
        else
            getCFG().AutoPassiveEnabled=false
            state.passiveStatus="Parado pelo jogador"
        end
        refreshToggle()
    end)

    refreshFighters()
    task.spawn(function()
        local lastInventory
        while state.RUNNING and page.Parent do
            local snap = state.cachedSnapshot
            local inventory = snap and snap.Inventory
            if inventory ~= lastInventory then
                lastInventory=inventory
                refreshFighters()
            end
            for id,button in pairs(choices) do
                button.BackgroundColor3=type(getCFG().AutoPassiveTargets)=="table"
                    and getCFG().AutoPassiveTargets[id] and T.AccentD or T.Card
            end
            refreshToggle()
            status.Text="Status: " .. tostring(state.passiveStatus or "aguardando")
            rolls.Text="Rerolls: " .. tostring(state.passiveRollCount or 0)
            task.wait(0.6)
        end
    end)
end

return init
