-- pages/extras_page.lua
-- Redeem Codes, Sense Life e Demon Craft

local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F
    local mk     = UI.mk

    -- ── Redeem Codes ─────────────────────────────────────────────────
    local _, redeemBody = UI.makeSection(page, "Redeem Codes", "rbxassetid://6031225819")
    UI.makeToggle(redeemBody, "Auto Redeem", "AutoRedeemEnabled",
        "Redeems each code in the list once per session", getCFG)
    UI.makeSlider(redeemBody, "Delay (s)", "AutoRedeemDelay",
        1, 300, 1, 0, "Delay between codes", getCFG)

    local rebuildCodes

    local inputRow = mk("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34),
    }, redeemBody)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
    }, inputRow)

    local codeBox = mk("TextBox", {
        Size = UDim2.new(0.68, 0, 1, 0), BackgroundColor3 = T.Card,
        BorderSizePixel = 0, Text = "", PlaceholderText = "Código",
        Font = F.Reg, TextSize = 12, TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
    }, inputRow)
    UI.corner(codeBox, 6)
    UI.padding(codeBox, 0, 0, 8, 8)

    local addBtn = UI.makeButton(inputRow, "Add", T.AccentD, function()
        local code = codeBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if code == "" then return end
        local cfg = getCFG()
        if type(cfg.AutoRedeemCodes) ~= "table" then cfg.AutoRedeemCodes = {} end
        for _, existing in ipairs(cfg.AutoRedeemCodes) do
            if tostring(existing) == code then return end
        end
        table.insert(cfg.AutoRedeemCodes, code)
        codeBox.Text = ""
        if ctx.redeem and ctx.redeem.reset then pcall(ctx.redeem.reset) end
        rebuildCodes()
    end)
    addBtn.Size = UDim2.new(0.32, -6, 1, 0)

    local codesFrame = mk("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
    }, redeemBody)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4),
    }, codesFrame)

    local redeemStatus = mk("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
        Font = F.Reg, TextSize = 11, TextColor3 = T.TextSub,
        Text = "Status: -", TextXAlignment = Enum.TextXAlignment.Left,
    }, redeemBody)

    rebuildCodes = function()
        for _, child in ipairs(codesFrame:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        local list = getCFG().AutoRedeemCodes
        if type(list) ~= "table" or #list == 0 then
            mk("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
                Font = F.Reg, TextSize = 11, TextColor3 = T.TextSub,
                Text = "No codes added.", TextXAlignment = Enum.TextXAlignment.Left,
            }, codesFrame)
            return
        end
        for i, code in ipairs(list) do
            local row = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Card,
                BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            }, codesFrame)
            UI.corner(row, 5)
            mk("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 0),
                Size = UDim2.new(1, -44, 1, 0), Font = F.Reg, TextSize = 11,
                TextColor3 = T.Text, Text = tostring(code),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)
            mk("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.new(1, -34, 0, 0),
                Size = UDim2.new(0, 26, 1, 0), Font = F.Bold, TextSize = 13,
                TextColor3 = T.Bad, Text = "×",
            }, row)
            row.MouseButton1Click:Connect(function()
                table.remove(getCFG().AutoRedeemCodes, i)
                if ctx.redeem and ctx.redeem.reset then pcall(ctx.redeem.reset) end
                rebuildCodes()
            end)
        end
    end
    rebuildCodes()

    -- ── Sense Life ───────────────────────────────────────────────────
    local _, senseBody = UI.makeSection(page, "Sense Life", "rbxassetid://6031225808")
    UI.makeToggle(senseBody, "Auto Daily Missions", "AutoSenseLifeEnabled",
        "Claims Sense Life daily missions automatically", getCFG)
    UI.makeSlider(senseBody, "Delay (s)", "AutoSenseLifeDelay",
        5, 600, 5, 0, "Check interval", getCFG)
    local senseStatus = mk("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
        Font = F.Reg, TextSize = 11, TextColor3 = T.TextSub,
        Text = "Status: -", TextXAlignment = Enum.TextXAlignment.Left,
    }, senseBody)

    -- ── Demon Craft ──────────────────────────────────────────────────
    local _, craftBody = UI.makeSection(page, "Demon Craft", "rbxassetid://6031225808")
    UI.makeToggle(craftBody, "Auto Craft", "AutoDemonCraftEnabled",
        "Crafts using the fighters and material required by the recipe", getCFG)
    UI.makeSlider(craftBody, "Delay (s)", "AutoDemonCraftDelay",
        5, 600, 5, 0, "Check interval", getCFG)

    local recipeRow = mk("Frame", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30),
    }, craftBody)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
    }, recipeRow)

    local recipeBtns = {}
    local recipes = (ctx.craft and ctx.craft.recipes) or {}
    local recipeKeys = {}
    for key in pairs(recipes) do table.insert(recipeKeys, key) end
    table.sort(recipeKeys)
    if #recipeKeys == 0 then recipeKeys = {"MantisTape", "HeavenPriest"} end

    for _, key in ipairs(recipeKeys) do
        local label = recipes[key] and recipes[key].Result or key
        local btn = UI.makeButton(recipeRow, tostring(label), T.Card, function()
            getCFG().AutoDemonCraftRecipe = key
            for _, item in ipairs(recipeBtns) do
                item.b.BackgroundColor3 = item.k == key and T.AccentD or T.Card
            end
        end)
        btn.Size = UDim2.new(1 / #recipeKeys, -6, 1, 0)
        btn.MouseLeave:Connect(function()
            if getCFG().AutoDemonCraftRecipe == key then btn.BackgroundColor3 = T.AccentD end
        end)
        table.insert(recipeBtns, {k = key, b = btn})
    end
    local currentRecipe = tostring(getCFG().AutoDemonCraftRecipe or "MantisTape")
    for _, item in ipairs(recipeBtns) do
        item.b.BackgroundColor3 = item.k == currentRecipe and T.AccentD or T.Card
    end

    local craftStatus = mk("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
        Font = F.Reg, TextSize = 11, TextColor3 = T.TextSub,
        Text = "Status: -", TextXAlignment = Enum.TextXAlignment.Left,
    }, craftBody)

    task.spawn(function()
        while state.RUNNING and page.Parent do
            redeemStatus.Text = "Status: " .. tostring(state.redeemStatus or "-")
            senseStatus.Text  = "Status: " .. tostring(state.senseStatus or "-")
            craftStatus.Text  = "Status: " .. tostring(state.craftStatus or "-")
            task.wait(0.5)
        end
    end)
end

return init
