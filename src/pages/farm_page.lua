-- pages/farm_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local G      = ctx.game
    local T, F   = UI.T, UI.F
    local mk     = UI.mk

    local function sec(t, ico) return UI.makeSection(page, t, ico) end
    local function tog(p, l, k, d) return UI.makeToggle(p, l, k, d, getCFG) end
    local function sli(p, l, k, mn, mx, st, dc, d) return UI.makeSlider(p, l, k, mn, mx, st, dc, d, getCFG) end

    -- General
    local _, g = sec("General", "rbxassetid://6031068420")
    tog(g, "Auto Farm",       "Enabled",        "Automatically targets and attacks nearby enemies")
    tog(g, "Auto Teleport",   "AutoTeleport",   "Teleports close to the target")
    tog(g, "Attack Remote",   "UseAttackRemote","Sends attacks through the Action remote")
    tog(g, "Auto Equip Best", "AutoEquipBest",  "Equips your strongest fighters")
    tog(g, "Use DPC",         "UseDPC",         "Sends DPC alongside each attack")
    tog(g, "Lock Camera",     "LockCamera",     "")
    sli(g, "Farm World (1-8)", "AutoFarmWorld", 1, 8, 1, 0, "World to farm in")

    -- Auto Clicker & Rapid Click
    local _, cl = sec("Auto Clicker & Rapid Click", "rbxassetid://6031225819")
    tog(cl, "Auto Clicker",  "AutoClickerEnabled", "Clicks automatically")
    sli(cl, "CPS",           "AutoClickerCPS",     1, 60, 1, 0, "Clicks per second")
    tog(cl, "Rapid Click",   "RapidFireEnabled",   "Rapidly presses the DPC button")
    sli(cl, "Rapid Delay (s)","RapidFireDelay",    0.001, 0.1, 0.001, 3, "Time between clicks")
    local serverClickButton = UI.makeButton(cl, "Enable Server Auto Clicker", T.Blue, function()
        clicker.forceEnable()
    end)
    task.spawn(function()
        while state.RUNNING and page.Parent do
            UI.setDisabled(serverClickButton, not ctx.remotes.Action)
            task.wait(1)
        end
    end)

    -- Tuning
    local _, tu = sec("Tuning", "rbxassetid://6031225808")
    sli(tu, "Farm Distance",    "FarmDist",   2,   20,   1,    0, "Distance from target in studs")
    sli(tu, "Attack Delay (s)", "AttackDelay",0.03, 0.5, 0.01, 2, "")
    sli(tu, "Teleport Delay(s)","TPDelay",    0,    0.5, 0.01, 2, "")
    sli(tu, "Max Distance",     "MaxDist",    50,  5000, 50,   0, "Maximum target distance")

    -- Fighter Mode
    local _, fm = sec("Fighter Mode", "rbxassetid://6031068416")
    tog(fm, "Fighter Mode",          "FighterModeEnabled",    "Fighters attack without teleporting you")
    sli(fm, "Range (studs)",         "FighterModeRange",       20,  600,  10,   0, "")
    sli(fm, "Max Targets",           "FighterModeMaxTargets",  1,   20,   1,    0, "")
    sli(fm, "Attack Delay (s)",      "FighterModeDelay",       0.05, 1.0, 0.05, 2, "")

    -- Fighter status label
    local fmCard = mk("Frame",{BackgroundColor3=T.Card,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y},fm)
    UI.corner(fmCard,8); UI.padding(fmCard,10,10,14,14)
    state.fighterStatusLbl = UI.makeLabel(fmCard, "Fighter Mode: off", T.TextSub)

    -- Target (multi-select)
    local _, tg = sec("Target", "rbxassetid://6031225819")
    local selLbl = UI.makeLabel(tg, "Selected: Nearest (all)", T.TextSub)

    local function getSelText()
        local sel = getCFG().SelectedMobs
        if type(sel)~="table" or #sel==0 then return "Selected: Nearest (all)" end
        return "Selected: "..table.concat(sel,", ").." ("..#sel..")"
    end
    local function isSel(name)
        local sel = getCFG().SelectedMobs
        if type(sel)~="table" then return false end
        for _,n in ipairs(sel) do if n==name then return true end end
        return false
    end
    local function toggleSel(name)
        local cfg = getCFG()
        if type(cfg.SelectedMobs)~="table" then cfg.SelectedMobs={} end
        for i,n in ipairs(cfg.SelectedMobs) do
            if n==name then table.remove(cfg.SelectedMobs,i); return end
        end
        table.insert(cfg.SelectedMobs, name)
    end

    -- Container de checkboxes
    local holder = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y},tg)
    mk("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},holder)
    state.mobSelectHolder = holder
    state.mobSelectBtns   = {}
    local displayedNames = nil

    local function rebuildMobBtns()
        local names = G.getMobNames()
        displayedNames = table.concat(names, "\0")
        for _, b in ipairs(state.mobSelectBtns) do
            if b and b.Parent then b:Destroy() end
        end
        state.mobSelectBtns = {}

        -- Botao Nearest
        local allBtn = mk("TextButton",{Size=UDim2.new(1,0,0,30),LayoutOrder=0,
            BackgroundColor3=(#getCFG().SelectedMobs==0) and T.Accent or T.Card,
            Text="  Nearest (all)",TextColor3=(#getCFG().SelectedMobs==0) and T.Bg or T.Text,
            Font=F.Semi,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,
            AutoButtonColor=false},holder)
        UI.corner(allBtn,7)
        table.insert(state.mobSelectBtns,allBtn)
        allBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType~=Enum.UserInputType.MouseButton1 and
               inp.UserInputType~=Enum.UserInputType.Touch then return end
            getCFG().SelectedMobs={}
            selLbl.Text=getSelText()
            rebuildMobBtns()
        end)

        -- Um botao por nome de mob
        for i, name in ipairs(names) do
            local sel = isSel(name)
            local row = mk("TextButton",{Size=UDim2.new(1,0,0,30),LayoutOrder=i,
                BackgroundColor3=sel and T.Accent or T.Card,
                Text="",AutoButtonColor=false},holder)
            UI.corner(row,7)
            local chk = mk("Frame",{Size=UDim2.new(0,16,0,16),
                AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,10,0.5,0),
                BackgroundColor3=sel and T.Good or T.TogOff,BorderSizePixel=0},row)
            UI.corner(chk,4)
            mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),
                Font=F.Bold,Text=sel and "✓" or "",TextColor3=T.Bg,TextSize=11,
                TextXAlignment=Enum.TextXAlignment.Center},chk)
            mk("TextLabel",{BackgroundTransparency=1,
                Position=UDim2.new(0,34,0,0),Size=UDim2.new(1,-34,1,0),
                Font=F.Semi,Text=name,TextColor3=sel and T.Bg or T.Text,
                TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,
                TextTruncate=Enum.TextTruncate.AtEnd},row)
            table.insert(state.mobSelectBtns,row)
            row.InputBegan:Connect(function(inp)
                if inp.UserInputType~=Enum.UserInputType.MouseButton1 and
                   inp.UserInputType~=Enum.UserInputType.Touch then return end
                toggleSel(name)
                selLbl.Text=getSelText()
                rebuildMobBtns()
            end)
        end
    end

    -- Botoes de acao
    local btnRow = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,32)},tg)
    mk("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,8)},btnRow)
    local refBtn = mk("TextButton",{Size=UDim2.new(0.5,-4,1,0),
        BackgroundColor3=T.CardHov,Text="Refresh",
        TextColor3=T.Text,Font=F.Semi,TextSize=12,AutoButtonColor=false},btnRow)
    UI.corner(refBtn,7)
    local clrBtn = mk("TextButton",{Size=UDim2.new(0.5,-4,1,0),
        BackgroundColor3=T.CardHov,Text="Clear",
        TextColor3=T.Text,Font=F.Semi,TextSize=12,AutoButtonColor=false},btnRow)
    UI.corner(clrBtn,7)

    refBtn.InputBegan:Connect(function(inp)
        if inp.UserInputType~=Enum.UserInputType.MouseButton1 and
           inp.UserInputType~=Enum.UserInputType.Touch then return end
        rebuildMobBtns(); selLbl.Text=getSelText()
        refBtn.Text="OK!"; task.delay(0.8,function() if refBtn.Parent then refBtn.Text="Refresh" end end)
    end)
    clrBtn.InputBegan:Connect(function(inp)
        if inp.UserInputType~=Enum.UserInputType.MouseButton1 and
           inp.UserInputType~=Enum.UserInputType.Touch then return end
        getCFG().SelectedMobs={}; selLbl.Text=getSelText(); rebuildMobBtns()
    end)

    rebuildMobBtns()
    state.rebuildMobSelectBtns = rebuildMobBtns

    -- Atualiza lista de mobs a cada 1s
    task.spawn(function()
        while state.RUNNING and page.Parent do
            task.wait(1)
            local ok, names = pcall(G.getMobNames)
            if ok and table.concat(names, "\0") ~= displayedNames then
                pcall(rebuildMobBtns)
            end
        end
    end)
end

return init
