-- pages/main_window.lua
-- Janela principal: topbar, sidebar, pages

local Players    = game:GetService("Players")
local TweenSvc   = game:GetService("TweenService")
local UIS        = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LP         = Players.LocalPlayer

local function init(ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local now    = ctx.now
    local T, F   = UI.T, UI.F
    local mk     = UI.mk

    local WIN_W, WIN_H = 760, 490
    local SIDE_W       = 220

    -- ── Protege GUI ──────────────────────────────────────────────────
    local gui = mk("ScreenGui", {
        Name="LunarFarmUI", ResetOnSpawn=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling, IgnoreGuiInset=true,
    })
    if gethui then pcall(function() gui.Parent = gethui() end) end
    if not gui.Parent then
        if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
            gui.Parent = LP:WaitForChild("PlayerGui")
        end
    end
    state.gui = gui

    -- ── Frame principal ──────────────────────────────────────────────
    local main = mk("Frame", {
        Size=UDim2.new(0,WIN_W,0,WIN_H),
        Position=UDim2.new(0.5,-WIN_W/2,0.5,-WIN_H/2),
        BackgroundColor3=T.Bg, BorderSizePixel=0, ClipsDescendants=true,
    }, gui)
    UI.corner(main,10)
    UI.stroke(main,T.StrokeL,0,1.5)

    -- ── Topbar ───────────────────────────────────────────────────────
    local top = mk("Frame", {
        Size=UDim2.new(1,0,0,46), BackgroundColor3=T.Sidebar, BorderSizePixel=0, ZIndex=10,
    }, main)
    UI.corner(top,10)
    mk("Frame",{BackgroundColor3=T.Sidebar,BorderSizePixel=0,
        Position=UDim2.new(0,0,1,-8),Size=UDim2.new(1,0,0,8),ZIndex=10},top)

    -- Linha accent
    local al = mk("Frame",{BackgroundColor3=T.Accent,BorderSizePixel=0,
        Position=UDim2.new(0,10,1,-3),Size=UDim2.new(1,-20,0,2),ZIndex=11},top)
    UI.corner(al,1)
    local ag = Instance.new("UIGradient")
    ag.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,T.AccentD),
        ColorSequenceKeypoint.new(0.5,T.AccentB),
        ColorSequenceKeypoint.new(1,T.AccentD),
    })
    ag.Parent = al

    -- Logo
    local logoBg = mk("Frame",{Size=UDim2.new(0,28,0,28),Position=UDim2.new(0,12,0.5,-14),
        BackgroundColor3=T.Accent,BorderSizePixel=0,ZIndex=11},top)
    UI.corner(logoBg,7)
    local lg = Instance.new("UIGradient")
    lg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0,T.Accent),ColorSequenceKeypoint.new(1,T.AccentB)})
    lg.Rotation=45; lg.Parent=logoBg
    UI.makeIcon(logoBg, UI.ICO.farm, "F", 18, T.White)

    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,48,0,5),
        Size=UDim2.new(0,180,0,18),Font=F.Title,Text="Lunar Farm",
        TextColor3=T.Text,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)
    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,48,0,23),
        Size=UDim2.new(0,220,0,13),Font=F.Reg,
        Text="Anime Brawlers Simulator  ·  v3.0",
        TextColor3=T.Muted,TextSize=10,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)

    local function mkWinBtn(xOff,sym,hoverC)
        local b = mk("TextButton",{AnchorPoint=Vector2.new(1,0.5),
            Position=UDim2.new(1,xOff,0.5,0),Size=UDim2.new(0,26,0,26),
            BackgroundColor3=T.Card,Text=sym,TextColor3=T.TextSub,
            Font=F.Bold,TextSize=12,AutoButtonColor=false,ZIndex=12},top)
        UI.corner(b,7)
        b.MouseEnter:Connect(function() b.BackgroundColor3=hoverC or T.CardHov end)
        b.MouseLeave:Connect(function() b.BackgroundColor3=T.Card end)
        return b
    end
    local closeBtn = mkWinBtn(-10,"x",Color3.fromRGB(180,50,60))
    local miniBtn  = mkWinBtn(-42,"-",T.CardHov)

    -- Drag
    do
        local dragging,dragStart,startPos
        top.InputBegan:Connect(function(inp)
            if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
                dragging=true; dragStart=inp.Position; startPos=main.Position
                inp.Changed:Connect(function()
                    if inp.UserInputState==Enum.UserInputState.End then dragging=false end
                end)
            end
        end)
        UIS.InputChanged:Connect(function(inp)
            if not dragging then return end
            if inp.UserInputType==Enum.UserInputType.MouseMovement or inp.UserInputType==Enum.UserInputType.Touch then
                local d=inp.Position-dragStart
                main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
            end
        end)
    end

    -- ── Body ─────────────────────────────────────────────────────────
    local body = mk("Frame",{BackgroundTransparency=1,
        Position=UDim2.new(0,0,0,46),Size=UDim2.new(1,0,1,-46)},main)

    -- Sidebar
    local sidebar = mk("ScrollingFrame",{
        BackgroundColor3=T.Sidebar,BorderSizePixel=0,
        Position=UDim2.new(0,0,0,0),Size=UDim2.new(0,SIDE_W,1,0),
        CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=2,ScrollBarImageColor3=T.Stroke,
        ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,
    },body)
    UI.padding(sidebar,8,12,0,0)
    mk("UIListLayout",{Padding=UDim.new(0,2),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)

    -- Divider
    mk("Frame",{BackgroundColor3=T.StrokeL,BorderSizePixel=0,
        Position=UDim2.new(0,SIDE_W,0,0),Size=UDim2.new(0,1,1,0)},body)

    -- Content
    local content = mk("Frame",{BackgroundColor3=T.Panel,BorderSizePixel=0,
        Position=UDim2.new(0,SIDE_W+1,0,0),Size=UDim2.new(1,-(SIDE_W+1),1,0),
        ClipsDescendants=true},body)
    local pages = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0)},content)

    -- ── Sidebar items ────────────────────────────────────────────────
    local sideItems = {}
    local activeItem = nil
    local sideOrder = 0

    local function setSideActive(name)
        if activeItem ~= name then
            for _, item in ipairs(sideItems) do
                if item.name == name then
                    item.page.CanvasPosition = Vector2.new(0,0)
                    break
                end
            end
        end
        activeItem = name
        for _, item in ipairs(sideItems) do
            local on = item.name == name
            TweenSvc:Create(item.btn,TweenInfo.new(0.12),{
                BackgroundColor3=on and T.Card or Color3.new(0,0,0),
                BackgroundTransparency=on and 0 or 1,
            }):Play()
            item.nameLbl.TextColor3 = on and T.Text or T.TextSub
            item.nameLbl.Font       = on and F.Semi or F.Reg
            TweenSvc:Create(item.iconBg,TweenInfo.new(0.12),{
                BackgroundColor3=on and T.Accent or T.Card}):Play()
            item.iconRef.TextColor3 = on and T.White or T.TextSub
            item.page.Visible = on
        end
    end

    local function makeSideGroup(title)
        sideOrder = sideOrder + 1
        local lbl = mk("TextLabel",{BackgroundTransparency=1,
            Size=UDim2.new(1,-16,0,22),Font=F.Bold,Text=title:upper(),
            TextColor3=T.Accent,TextSize=9,
            TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=sideOrder},sidebar)
        UI.padding(lbl,0,0,14,0)
    end

    local function makeSideItem(icon,name)
        sideOrder = sideOrder + 1
        local page = mk("ScrollingFrame",{Visible=false,BackgroundTransparency=1,
            Size=UDim2.new(1,0,1,0),CanvasSize=UDim2.new(0,0,0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
            ScrollBarImageColor3=T.Accent,BorderSizePixel=0},pages)
        UI.padding(page,14,20,16,16)
        mk("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},page)

        local btn = mk("TextButton",{Size=UDim2.new(1,-8,0,36),
            BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,
            Text="",AutoButtonColor=false,LayoutOrder=sideOrder},sidebar)
        UI.corner(btn,8); UI.padding(btn,0,0,10,8)

        local iconBg = mk("Frame",{Size=UDim2.new(0,26,0,26),
            AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,0,0.5,0),
            BackgroundColor3=T.Card,BorderSizePixel=0},btn)
        UI.corner(iconBg,7)

        local iconRef = UI.makeIcon(iconBg, icon, name:sub(1,1):upper(), 16)

        local nameLbl = mk("TextLabel",{BackgroundTransparency=1,
            Position=UDim2.new(0,34,0,0),Size=UDim2.new(1,-34,1,0),
            Font=F.Semi,Text=name,TextColor3=T.TextSub,TextSize=12,
            TextXAlignment=Enum.TextXAlignment.Left},btn)

        local entry = {name=name,page=page,btn=btn,nameLbl=nameLbl,iconBg=iconBg,
            iconRef=iconRef}
        table.insert(sideItems,entry)
        btn.MouseButton1Click:Connect(function() setSideActive(name) end)
        btn.MouseEnter:Connect(function()
            if activeItem~=name then btn.BackgroundTransparency=0.6; btn.BackgroundColor3=T.Card end
        end)
        btn.MouseLeave:Connect(function()
            if activeItem~=name then btn.BackgroundTransparency=1 end
        end)
        return page
    end

    local ICO = UI.ICO
    makeSideGroup("Farm")
    local farmPage    = makeSideItem(ICO.farm,    "Auto Farm")
    local targetsPage = makeSideItem(ICO.targets, "Targets")
    makeSideGroup("Automation")
    local starsPage   = makeSideItem(ICO.stars,   "Auto Stars")
    local trialPage   = makeSideItem(ICO.trial,   "Auto Trial")
    makeSideGroup("Events")
    local raidPage    = makeSideItem(ICO.raid,    "Auto Raid")
    local riftPage    = makeSideItem(ICO.rift,    "Auto Rift")
    local castlePage  = makeSideItem(ICO.castle,  "Auto Castle")
    local questPage   = makeSideItem(ICO.quest,   "Auto Quest")
    makeSideGroup("System")
    local miscPage    = makeSideItem(ICO.settings,"Settings")

    -- ── Carrega paginas ──────────────────────────────────────────────
    local BASE = ctx.BASE or ""
    local function loadPage(path, page, ...)
        local args = table.pack(...)
        local ok, fn = pcall(function()
            local chunk, compileError = loadstring(game:HttpGet(BASE .. path, true), "Lunar Farm/" .. path)
            if not chunk then error(compileError, 0) end
            return chunk()
        end)
        if not ok then
            warn("[Lunar Farm] Failed to load " .. path .. ": " .. tostring(fn))
        elseif type(fn) ~= "function" then
            warn("[Lunar Farm] " .. path .. " did not return a function")
        else
            local ran, err = pcall(fn, page, ctx, farm, stars, clicker, trial, UI, state,
                table.unpack(args, 1, args.n))
            if not ran then warn("[Lunar Farm] Page error " .. path .. ": " .. tostring(err)) end
        end
    end

    loadPage("pages/farm_page.lua",    farmPage)
    loadPage("pages/targets_page.lua", targetsPage)
    loadPage("pages/stars_page.lua",   starsPage)
    loadPage("pages/trial_page.lua",   trialPage)
    loadPage("pages/raid_page.lua",    raidPage)
    loadPage("pages/rift_page.lua",    riftPage)
    loadPage("pages/castle_page.lua",  castlePage)
    loadPage("pages/quest_page.lua",   questPage)
    loadPage("pages/settings_page.lua",miscPage)

    -- ── Minimize / Close ─────────────────────────────────────────────
    local minimized = false
    local fullSize  = main.Size
    local function setMin(v)
        minimized = v
        body.Visible = not v
        main.Size = v and UDim2.new(0,WIN_W,0,46) or fullSize
        miniBtn.Text = v and "+" or "-"
    end
    closeBtn.MouseButton1Click:Connect(function()
        state.RUNNING = false
        main.Visible  = false
    end)
    miniBtn.MouseButton1Click:Connect(function() setMin(not minimized) end)
    UIS.InputBegan:Connect(function(inp,gp)
        if gp then return end
        if inp.KeyCode == Enum.KeyCode.Insert then
            if not main.Visible then main.Visible = true end
            setMin(not minimized)
        end
    end)

    -- ── Loops principais ─────────────────────────────────────────────
    local function loopWhile(fn, delay)
        task.spawn(function()
            while state.RUNNING and gui.Parent do
                local ok, err = pcall(fn)
                if not ok then warn("[Lunar Farm] Loop error: " .. tostring(err)) end
                task.wait(delay)
            end
        end)
    end

    local returnStartedAt = nil
    local lastReturnRequest = -math.huge
    local function returnFromTrial()
        if not state.postTrialReturnPending then
            returnStartedAt = nil
            return false
        end
        local cfg = getCFG()
        local world
        if cfg.Enabled and cfg.AutoFarmReturnAfterTrial then
            world = tonumber(cfg.AutoFarmWorld)
        elseif cfg.AutoStarsEnabled and cfg.AutoStarsReturnAfterTrial then
            local star = stars.getSelectedStar()
            world = star and star[1]
        end
        if not world or world % 1 ~= 0 or world < 1 or world > 8 then
            state.postTrialReturnPending = false
            return false
        end
        local n = now()
        returnStartedAt = returnStartedAt or n
        if tonumber(LP:GetAttribute("VisibleIslandWorld")) == world then
            state.postTrialReturnPending = false
            return false
        end
        if n - returnStartedAt > 20 then
            state.postTrialReturnPending = false
            warn("[Lunar Farm] Travel to world " .. world .. " was not confirmed")
            return false
        end
        if R.Action and n - lastReturnRequest >= 2 then
            lastReturnRequest = n
            local ok, err = pcall(function() R.Action:FireServer("Travel", world) end)
            if not ok then warn("[Lunar Farm] World travel failed: " .. tostring(err)) end
        end
        return true
    end

    loopWhile(function()
        R.resolve()
        if not returnFromTrial() then farm.step() end
    end, 0.05)

    loopWhile(function()
        local cfg = getCFG()
        if not clicker.clickStep() then task.wait(0.05) end
    end, 0.016)

    loopWhile(function()
        local cfg = getCFG()
        if not clicker.rapidStep() then task.wait(0.05) end
    end, 0.001)

    loopWhile(function()
        if not state.postTrialReturnPending then stars.step() end
    end, 0.1)
    loopWhile(function() trial.step()  end, 0.1)

    -- Raid, Rift, Castle, Quest carregados se existirem no ctx
    if ctx.raid   then loopWhile(function() ctx.raid.step()   end, 0.1) end
    if ctx.rift   then loopWhile(function() ctx.rift.step()   end, 0.1) end
    if ctx.castle then loopWhile(function() ctx.castle.step() end, 0.1) end
    if ctx.quest  then loopWhile(function() ctx.quest.step()  end, 0.1) end

    -- Camera lock
    RunService.RenderStepped:Connect(function()
        local cfg = getCFG()
        if not (state.RUNNING and gui.Parent and cfg.Enabled and cfg.LockCamera) then return end
        local ct = state.currentTarget
        if not ct or not ct.Parent then return end
        local cam = game.Workspace.CurrentCamera
        local hrp = G.getHRP()
        local tp  = G.getModelPos(ct)
        if cam and hrp and tp then
            cam.CFrame = CFrame.new(cam.CFrame.Position, tp)
        end
    end)

    -- Ativa Farm por padrao
    setSideActive("Auto Farm")
    return gui
end

return init
