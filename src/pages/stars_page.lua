-- pages/stars_page.lua
local RS = game:GetService("ReplicatedStorage")

local function init(page, ctx, farm, starsModule, clicker, trial, UI, state)
    local getCFG  = ctx.getCFG
    local R       = ctx.remotes
    local LP      = ctx.LP
    local T, F    = UI.T, UI.F
    local mk      = UI.mk
    local maxWorld = ctx.maxWorld or 9

    -- ── Auto Stars ──────────────────────────────────────────────────
    local _, mainBody = UI.makeSection(page, "Auto Stars", "rbxassetid://6031068426")
    UI.makeToggle(mainBody, "Enabled",   "AutoStarsEnabled", "Automatically opens stars", getCFG)
    UI.makeToggle(mainBody, "Fast Stars", "AutoStarsFastEnabled", "Uses the official Fast Open benefit when owned", getCFG)
    UI.makeSlider(mainBody, "Delay (s)", "AutoStarsDelay",   0.3, 10, 0.1, 1, "", getCFG)
    local _, setStarWorld = UI.makeSlider(mainBody,
        string.format("Star World (1-%d)", maxWorld), "AutoStarsWorld",
        1, maxWorld, 1, 0, "World to open stars in", getCFG)

    -- ── Selecionar Star ─────────────────────────────────────────────
    local _, selBody = UI.makeSection(page, "Select Star", "rbxassetid://6031068426")

    local starBtnRefs = {}
    local function refreshBtns()
        local cur = getCFG().AutoStarsMode or "Best Unlocked"
        if cur ~= "Best Unlocked" then
            local matchesWorld = false
            for _, option in ipairs(starsModule.STARS_OPTIONS) do
                if option[2] == cur and option[1] == tonumber(getCFG().AutoStarsWorld) then
                    matchesWorld = true
                    break
                end
            end
            if not matchesWorld then
                cur = "Best Unlocked"
                getCFG().AutoStarsMode = cur
            end
        end
        for _, info in ipairs(starBtnRefs) do
            local on = info.k == cur
            info.b.BackgroundColor3 = on and T.Accent or T.Card
            info.b.TextColor3       = on and T.Bg    or T.Text
        end
    end

    local OPTS = starsModule.STARS_OPTIONS
    local function addBtn(key, label, cost)
        local txt = label .. (cost and ("  ¥" .. math.floor(cost / 1000) .. "K") or "")
        local b = UI.makeButton(selBody, txt, T.Card, function()
            getCFG().AutoStarsMode = key
            for _, option in ipairs(OPTS) do
                if option[2] == key then setStarWorld(option[1]); break end
            end
            refreshBtns()
        end)
        table.insert(starBtnRefs, {k = key, b = b})
    end
    addBtn("Best Unlocked", "Best Unlocked (auto)", nil)
    for _, opt in ipairs(OPTS) do addBtn(opt[2], opt[3], opt[5]) end
    refreshBtns()

    -- ── Auto Feed ───────────────────────────────────────────────────
    local _, feedBody = UI.makeSection(page, "Auto Feed", "rbxassetid://6031225808")
    UI.makeToggle(feedBody, "Auto Feed",     "AutoFeedEnabled",   "Feeds fighters when the inventory fills up", getCFG)
    UI.makeSlider(feedBody, "Threshold (%)", "AutoFeedThreshold", 10, 100, 5, 0, "Inventory percentage before feeding", getCFG)

    -- Raridades que podem ser dadas de feed (Secret nunca)
    local rarCard = mk("Frame", {
        BackgroundColor3 = T.Card, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
    }, feedBody)
    UI.corner(rarCard, 8)
    UI.padding(rarCard, 10, 12, 14, 14)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, rarCard)
    mk("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1,
        Font = F.Semi, Text = "Feed rarities", TextColor3 = T.Text,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
    }, rarCard)

    local rarRow = mk("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 2,
    }, rarCard)
    mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4)}, rarRow)

    local rarBtns = {}
    local RAR_COLORS = {
        Common    = Color3.fromRGB(180, 180, 185),
        Rare      = Color3.fromRGB(80,  150, 255),
        Epic      = Color3.fromRGB(160, 70,  255),
        Legendary = Color3.fromRGB(255, 170, 30),
        Mythical  = Color3.fromRGB(255, 60,  60),
    }
    local feedRarities = ctx.feedRarities or {"Common","Rare","Epic","Legendary","Mythical"}

    local function isSelected(rar)
        local list = getCFG().AutoFeedRarities
        if type(list) ~= "table" then return false end
        for _, r in ipairs(list) do
            if r == rar then return true end
        end
        return false
    end

    local function syncRarBtns()
        for _, x in ipairs(rarBtns) do
            local on = isSelected(x.r)
            x.b.BackgroundColor3 = on and (RAR_COLORS[x.r] or T.Accent) or T.CardHov
            x.b.TextColor3       = on and Color3.new(0,0,0) or T.Text
        end
    end

    for _, rar in ipairs(feedRarities) do
        local rb = mk("TextButton", {
            Size = UDim2.new(1/#feedRarities, -4, 1, 0),
            BackgroundColor3 = isSelected(rar) and (RAR_COLORS[rar] or T.Accent) or T.CardHov,
            Text = rar, TextColor3 = isSelected(rar) and Color3.new(0,0,0) or T.Text,
            Font = F.Reg, TextSize = 10, AutoButtonColor = false,
        }, rarRow)
        UI.corner(rb, 5)
        table.insert(rarBtns, {r = rar, b = rb})
        rb.MouseButton1Click:Connect(function()
            local cfg = getCFG()
            local chosen = isSelected(rar)
            local nextList = {}
            for _, r in ipairs(feedRarities) do
                if (r == rar and not chosen) or (r ~= rar and isSelected(r)) then
                    table.insert(nextList, r)
                end
            end
            cfg.AutoFeedRarities = nextList
            syncRarBtns()
        end)
    end
    syncRarBtns()

    -- ── Picker do Fighter Alvo ──────────────────────────────────────
    mk("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3,
        Font = F.Semi, Text = "Feed target:", TextColor3 = T.Text,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
    }, rarCard)

    -- Linha: botao selecionado + botao refresh
    local pickerRow = mk("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 4,
    }, rarCard)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, pickerRow)

    local pickerBtn = mk("TextButton", {
        Size = UDim2.new(1, -44, 1, 0), LayoutOrder = 1,
        BackgroundColor3 = T.CardHov,
        Text = "  No fighter selected",
        TextColor3 = T.TextSub, Font = F.Reg, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
    }, pickerRow)
    UI.corner(pickerBtn, 6)
    mk("UIStroke", {Color = T.StrokeL, Thickness = 1}, pickerBtn)
    mk("UIPadding", {PaddingLeft = UDim.new(0, 8)}, pickerBtn)

    local refreshBtn = mk("TextButton", {
        Size = UDim2.new(0, 38, 1, 0), LayoutOrder = 2,
        BackgroundColor3 = T.Blue or Color3.fromRGB(50, 100, 220),
        Text = "⟳", TextColor3 = T.White or Color3.new(1,1,1),
        Font = F.Bold, TextSize = 15, AutoButtonColor = false,
    }, pickerRow)
    UI.corner(refreshBtn, 6)

    -- Dropdown da lista de fighters
    local pickerList = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 0), Visible = false, LayoutOrder = 5,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent,
        BackgroundColor3 = T.Card, BorderSizePixel = 0,
        ClipsDescendants = true, ScrollingDirection = Enum.ScrollingDirection.Y,
    }, rarCard)
    UI.corner(pickerList, 8)
    mk("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, pickerList)
    mk("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, pickerList)

    local pickerOpen = false

    -- Cor por raridade para o texto
    local RARITY_TEXT_COLOR = {
        Common    = Color3.fromRGB(200, 200, 205),
        Rare      = Color3.fromRGB(100, 170, 255),
        Epic      = Color3.fromRGB(190, 110, 255),
        Legendary = Color3.fromRGB(255, 190, 40),
        Mythical  = Color3.fromRGB(255, 90,  90),
        Secret    = Color3.fromRGB(255, 220, 20),
    }

    local function updatePickerBtn()
        local uid  = tostring(getCFG().AutoFeedTarget or "")
        local snap = state.cachedSnapshot
        local displayText = nil

        if uid ~= "" and snap and type(snap.Inventory) == "table" then
            for _, f in ipairs(snap.Inventory) do
                if tostring(f.UID or "") == uid then
                    local lvl  = tonumber(f.Level or 1) or 1
                    local nick = (type(f.Nickname) == "string" and f.Nickname ~= "") and f.Nickname
                                 or (type(f.Name) == "string" and f.Name ~= "") and f.Name
                                 or uid
                    displayText = string.format("[%s] %s  Lv%d",
                        f.Rarity or "?", nick, lvl)
                    pickerBtn.TextColor3 = RARITY_TEXT_COLOR[tostring(f.Rarity or "")] or T.Text
                    break
                end
            end
        end

        if displayText then
            pickerBtn.Text = "  " .. displayText
        else
            pickerBtn.Text = uid ~= "" and ("  UID: " .. uid) or "  No fighter selected"
            pickerBtn.TextColor3 = uid ~= "" and T.Warn or T.TextSub
        end
    end

    local function buildPickerList()
        -- Limpa itens anteriores
        for _, ch in ipairs(pickerList:GetChildren()) do
            if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then
                ch:Destroy()
            end
        end

        local snap = state.cachedSnapshot
        if type(snap) ~= "table" or type(snap.Inventory) ~= "table" or #snap.Inventory == 0 then
            local msg = mk("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36),
                Font = F.Reg, TextColor3 = T.TextSub, TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true,
                Text = "No fighters found.\nPress refresh to check your inventory.",
            }, pickerList)
            return
        end

        local RANK = {Common=1, Rare=2, Epic=3, Legendary=4, Mythical=5, Secret=6}
        local curUID = tostring(getCFG().AutoFeedTarget or "")

        -- Copia e ordena: raridade desc, nivel desc, nome asc
        local inv = {}
        for _, f in ipairs(snap.Inventory) do
            if tostring(f.UID or "") ~= "" then table.insert(inv, f) end
        end
        table.sort(inv, function(a, b)
            local ra = RANK[tostring(a.Rarity or "")] or 0
            local rb = RANK[tostring(b.Rarity or "")] or 0
            if ra ~= rb then return ra > rb end
            local la = tonumber(a.Level or 1) or 1
            local lb = tonumber(b.Level or 1) or 1
            if la ~= lb then return la > lb end
            local na = tostring(a.Name or a.UID or "")
            local nb = tostring(b.Name or b.UID or "")
            return na < nb
        end)

        for i, f in ipairs(inv) do
            local fuid    = tostring(f.UID)
            local isSel   = fuid == curUID
            local nick    = (type(f.Nickname)=="string" and f.Nickname~="") and f.Nickname
                           or (type(f.Name)=="string" and f.Name~="") and f.Name
                           or fuid
            local lvl     = tonumber(f.Level or 1) or 1
            local rar     = tostring(f.Rarity or "Common")
            local rarC    = RARITY_TEXT_COLOR[rar] or T.Text
            local flags   = {}
            if f.Equipped then table.insert(flags, "E") end
            if f.Starter  then table.insert(flags, "S") end
            if f.Locked   then table.insert(flags, "L") end
            local flagStr = #flags > 0 and (" [" .. table.concat(flags, ",") .. "]") or ""

            local row = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 30), LayoutOrder = i,
                BackgroundColor3 = isSel and T.AccentD or T.CardHov,
                Text = "", AutoButtonColor = false,
            }, pickerList)
            UI.corner(row, 5)
            if isSel then
                mk("UIStroke", {Color = T.Accent, Thickness = 1.5}, row)
            end

            -- Indicador de raridade (barra colorida na esquerda)
            local rarBar = mk("Frame", {
                Size = UDim2.new(0, 3, 1, -6),
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 4, 0.5, 0),
                BackgroundColor3 = rarC, BorderSizePixel = 0,
            }, row)
            UI.corner(rarBar, 2)

            -- Texto principal: [Raridade] Nome  Lv X flags
            mk("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 14, 0, 0),
                Size = UDim2.new(1, -18, 1, 0),
                Font = F.Reg, TextSize = 11,
                TextColor3 = isSel and T.White or rarC,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = string.format("[%s] %s  Lv%d%s", rar, nick, lvl, flagStr),
            }, row)

            row.MouseButton1Click:Connect(function()
                getCFG().AutoFeedTarget = fuid
                updatePickerBtn()
                -- Fecha picker
                pickerOpen = false
                pickerList.Visible = false
                pickerList.Size    = UDim2.new(1, 0, 0, 0)
                -- Rebuild para atualizar selecionado visualmente
                buildPickerList()
            end)
        end

        -- Conta no topo
        local countInfo = mk("TextLabel", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 0,
            Font = F.Semi, TextColor3 = T.TextSub, TextSize = 10,
            Text = string.format("  %d fighters in inventory", #inv),
            TextXAlignment = Enum.TextXAlignment.Left,
        }, pickerList)
    end

    -- Abre/fecha o dropdown
    local function togglePicker()
        pickerOpen = not pickerOpen
        if pickerOpen then
            buildPickerList()
        end
        pickerList.Visible = pickerOpen
        pickerList.Size    = pickerOpen and UDim2.new(1, 0, 0, 200) or UDim2.new(1, 0, 0, 0)
    end

    -- Busca snapshot e atualiza o picker
    local function fetchAndRefresh()
        refreshBtn.Text = "..."
        refreshBtn.BackgroundColor3 = T.CardHov or Color3.fromRGB(50, 50, 60)
        task.spawn(function()
            -- Tenta via remotes
            local fetched = false
            if R.GetSnapshot then
                local ok, snap = pcall(function() return R.GetSnapshot:InvokeServer() end)
                if ok and type(snap) == "table" then
                    state.cachedSnapshot = snap
                    local inv = snap.Inventory or {}
                    local cap = tonumber(snap.Capacity or 0) or 0
                    state.invCount = #inv
                    if cap > 0 then state.invMax = cap end
                    fetched = true
                end
            end
            updatePickerBtn()
            if pickerOpen then buildPickerList() end
            refreshBtn.Text = "⟳"
            refreshBtn.BackgroundColor3 = T.Blue or Color3.fromRGB(50, 100, 220)
            if not fetched then
                refreshBtn.Text = "!"
                task.delay(1.5, function()
                    if refreshBtn.Parent then refreshBtn.Text = "⟳" end
                end)
            end
        end)
    end

    pickerBtn.MouseButton1Click:Connect(function()
        -- Se nao tem snapshot, busca primeiro
        if not (state.cachedSnapshot and type(state.cachedSnapshot.Inventory) == "table") then
            fetchAndRefresh()
            task.delay(0.5, togglePicker)
        else
            togglePicker()
        end
    end)

    refreshBtn.MouseButton1Click:Connect(fetchAndRefresh)

    -- Botao manual de feed
    local feedManualBtn = UI.makeButton(feedBody, "Feed Now", T.Blue or Color3.fromRGB(50, 110, 220), function()
        if starsModule.doFeed then
            task.spawn(starsModule.doFeed)
        end
    end)

    -- Labels de status
    local feedStatusLbl = UI.makeLabel(feedBody, "Feed: -",          T.TextSub)
    local feedCountLbl  = UI.makeLabel(feedBody, "Inventory: -/-", T.TextSub)
    local feedNeedsLbl  = UI.makeLabel(feedBody, "",                  T.Warn)
    state.feedStatusLbl = feedStatusLbl

    -- ── Loop de atualização ─────────────────────────────────────────
    -- Setup snapshot listener (duplicado do snapshot.lua, mas garante UI atualizada)
    local gr = game:GetService("ReplicatedStorage"):FindFirstChild("GameRemotes")
    local sc = gr and gr:FindFirstChild("SnapshotChanged")
    if sc then
        sc.OnClientEvent:Connect(function(snap)
            if type(snap) ~= "table" or type(snap.Inventory) ~= "table" then return end
            state.cachedSnapshot = snap
            local inv = snap.Inventory or {}
            local cap = tonumber(snap.Capacity or 0) or 0
            state.invCount = #inv
            if cap > 0 then state.invMax = cap end
            -- Atualiza o picker se estiver aberto
            if pickerOpen then
                pcall(buildPickerList)
            end
            updatePickerBtn()
        end)
    end

    -- Busca snapshot inicial
    if R.GetSnapshot and not state.cachedSnapshot then
        task.spawn(function()
            task.wait(2)
            local ok, snap = pcall(function() return R.GetSnapshot:InvokeServer() end)
            if ok and type(snap) == "table" then
                state.cachedSnapshot = snap
                local inv = snap.Inventory or {}
                local cap = tonumber(snap.Capacity or 0) or 0
                state.invCount = #inv
                if cap > 0 then state.invMax = cap end
                updatePickerBtn()
            end
        end)
    end

    task.spawn(function()
        while state.RUNNING and page.Parent do
            -- Feed status
            local invC = state.invCount or 0
            local invM = state.invMax   or 0
            if invM > 0 then
                local pct = (invC / invM) * 100
                feedCountLbl.Text = string.format("Inventory: %d/%d  (%.0f%%)", invC, invM, pct)
                feedCountLbl.TextColor3 = pct >= (tonumber(getCFG().AutoFeedThreshold) or 90)
                    and T.Warn or T.Good
            else
                feedCountLbl.Text = "Inventory: waiting for snapshot..."
            end

            if state.needsFeed then
                feedNeedsLbl.Text = "Inventory full! Feed pending."
            else
                feedNeedsLbl.Text = ""
            end

            feedStatusLbl.Text = "Feed: " .. (state.feedStatus or "-")

            refreshBtns()
            task.wait(0.4)
        end
    end)
end

return init
