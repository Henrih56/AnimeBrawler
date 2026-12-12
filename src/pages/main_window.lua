-- pages/main_window.lua
-- Janela principal: topbar, sidebar, pages

local Players    = game:GetService("Players")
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
    local SIDE_W       = 150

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
    local main = mk("CanvasGroup", {
        Size=UDim2.new(0,WIN_W,0,WIN_H),
        Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),
        BackgroundColor3=T.Bg, BorderSizePixel=0, ClipsDescendants=true,
        GroupTransparency=1,
    }, gui)
    UI.corner(main,8)
    UI.stroke(main,T.Stroke,0.3,1)
    local dpi = mk("UIScale",{Scale=1},main)
    local camera = game.Workspace.CurrentCamera
    local function updateDpi()
        if not gui.Parent then return end
        local viewport = camera and camera.ViewportSize or Vector2.new(800,600)
        local fit = math.min(viewport.X/(WIN_W+24),viewport.Y/(WIN_H+24))
        local requested = math.clamp(tonumber(getCFG().UIScale) or 100,70,125)/100
        UI.animate(dpi,{Scale=math.min(requested,fit)},0.2)
    end
    state.setUIScale = function(value)
        getCFG().UIScale = value
        updateDpi()
    end
    if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateDpi) end
    updateDpi()

    -- ── Topbar ───────────────────────────────────────────────────────
    local top = mk("Frame", {
        Size=UDim2.new(1,0,0,48), BackgroundColor3=T.Sidebar, BorderSizePixel=0, ZIndex=10,
    }, main)
    UI.corner(top,8)
    mk("Frame",{BackgroundColor3=T.Sidebar,BorderSizePixel=0,
        Position=UDim2.new(0,0,1,-8),Size=UDim2.new(1,0,0,8),ZIndex=10},top)

    mk("Frame",{BackgroundColor3=T.Stroke,BorderSizePixel=0,
        Position=UDim2.new(0,0,1,-1),Size=UDim2.new(1,0,0,1),ZIndex=11},top)

    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,16,0,8),
        Size=UDim2.new(1,-136,0,18),Font=F.Bold,Text="Lunar Farm",
        TextColor3=T.Text,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)
    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,16,0,28),
        Size=UDim2.new(1,-136,0,13),Font=F.Reg,
        Text="Anime Brawlers Simulator  ·  v3.0",
        TextColor3=T.Muted,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)

    local function mkWinBtn(xOff,sym,hoverC)
        local b = mk("TextButton",{AnchorPoint=Vector2.new(1,0.5),
            Position=UDim2.new(1,xOff,0.5,0),Size=UDim2.new(0,26,0,26),
            BackgroundColor3=T.Card,Text=sym,TextColor3=T.TextSub,
            Font=F.Bold,TextSize=12,AutoButtonColor=false,ZIndex=12},top)
        UI.corner(b,7)
        b.MouseEnter:Connect(function() UI.animate(b,{BackgroundColor3=hoverC or T.CardHov},0.12) end)
        b.MouseLeave:Connect(function() UI.animate(b,{BackgroundColor3=T.Card},0.12) end)
        return b
    end
    local closeBtn = mkWinBtn(-12,"×",T.Bad)
    local miniBtn  = mkWinBtn(-46,"–",T.CardHov)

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
        Position=UDim2.new(0,0,0,48),Size=UDim2.new(1,0,1,-48)},main)

    -- Sidebar
    mk("Frame",{BackgroundColor3=T.Sidebar,BorderSizePixel=0,
        Size=UDim2.new(0,SIDE_W,1,-8),ZIndex=0},body)
    local sidebar = mk("ScrollingFrame",{
        BackgroundTransparency=1,BorderSizePixel=0,
        Position=UDim2.new(0,10,0,10),Size=UDim2.new(0,SIDE_W-20,1,-82),
        CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=2,ScrollBarImageColor3=T.Stroke,
        ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,
    },body)
    UI.padding(sidebar,0,8,0,0)
    mk("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)

    local profile = mk("Frame",{Name="ProfileCard",AnchorPoint=Vector2.new(0,1),
        Position=UDim2.new(0,0,1,-8),Size=UDim2.new(0,SIDE_W,0,64),
        BackgroundColor3=T.Sidebar,BorderSizePixel=0},body)
    mk("Frame",{Size=UDim2.new(1,0,0,1),BackgroundColor3=T.Stroke,BorderSizePixel=0},profile)
    local avatar = mk("ImageLabel",{Position=UDim2.new(0,10,0.5,-18),Size=UDim2.new(0,36,0,36),
        BackgroundColor3=T.Card,BorderSizePixel=0,Image="",ImageColor3=Color3.new(1,1,1)},profile)
    UI.corner(avatar,18)
    UI.stroke(avatar,T.Stroke,0.4)
    local online = mk("Frame",{AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,2,1,2),Size=UDim2.fromOffset(10,10),
        BackgroundColor3=T.Good,BorderSizePixel=0},avatar)
    UI.corner(online,5)
    UI.stroke(online,T.Sidebar,0,1)
    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,54,0,16),
        Size=UDim2.new(1,-62,0,16),Font=F.Med,Text=LP.DisplayName,TextColor3=T.Text,
        TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},profile)
    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,54,0,33),
        Size=UDim2.new(1,-62,0,12),Font=F.Reg,Text="@"..LP.Name,TextColor3=T.TextSub,
        TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},profile)
    task.spawn(function()
        local ok, image = pcall(function()
            return Players:GetUserThumbnailAsync(LP.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size48x48)
        end)
        if ok and avatar.Parent then avatar.Image=image end
    end)

    -- Content
    mk("Frame",{BackgroundColor3=T.Stroke,BorderSizePixel=0,
        Position=UDim2.new(0,SIDE_W,0,0),Size=UDim2.new(0,1,1,-8)},body)
    local content = mk("Frame",{BackgroundColor3=T.Panel,BorderSizePixel=0,
        Position=UDim2.new(0,SIDE_W+1,0,0),Size=UDim2.new(1,-(SIDE_W+1),1,-8),
        ClipsDescendants=true},body)
    local pages = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0)},content)

    -- ── Sidebar items ────────────────────────────────────────────────
    local sideItems = {}
    local activeItem = nil
    local sideOrder = 0

    local function setSideActive(name)
        if activeItem == name then return end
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
            UI.animate(item.btn,{
                BackgroundColor3=on and T.Card or Color3.new(0,0,0),
                BackgroundTransparency=on and 0 or 1,
            },0.12)
            item.nameLbl.TextColor3 = on and T.Text or T.TextSub
            item.nameLbl.Font       = on and F.Semi or F.Reg
            UI.animate(item.iconBg,{BackgroundTransparency=on and 0 or 1},0.12)
            UI.animate(item.glow,{Color=T.Accent,Transparency=on and 0.45 or 1},0.12)
            item.wrapper.Visible = on
            if on then
                item.wrapper.Position=UDim2.new(0.04,0,0,0)
                item.wrapper.GroupTransparency=1
                UI.animate(item.wrapper,{Position=UDim2.fromScale(0,0),GroupTransparency=0},0.18)
            end
        end
    end

    local function makeSideGroup(title)
        sideOrder = sideOrder + 1
        mk("TextLabel",{BackgroundTransparency=1,
            Size=UDim2.new(1,-16,0,22),Font=F.Bold,Text=title:upper(),
            TextColor3=T.TextSub,TextSize=9,
            TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=sideOrder},sidebar)
    end

    local function makeSideItem(_,name)
        sideOrder = sideOrder + 1
        local wrapper = mk("CanvasGroup",{Visible=false,BackgroundTransparency=1,
            BorderSizePixel=0,Size=UDim2.fromScale(1,1)},pages)
        local page = mk("ScrollingFrame",{BackgroundTransparency=1,
            Size=UDim2.new(1,0,1,0),CanvasSize=UDim2.new(0,0,0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
            ScrollBarImageColor3=T.Accent,BorderSizePixel=0},wrapper)
        UI.padding(page,12,12,12,12)
        mk("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},page)

        local btn = mk("TextButton",{Size=UDim2.new(1,0,0,34),
            BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,
            Text="",AutoButtonColor=false,LayoutOrder=sideOrder},sidebar)
        UI.corner(btn,6)

        local iconBg = mk("Frame",{Size=UDim2.new(0,3,1,-14),
            Position=UDim2.new(0,0,0,7),BackgroundColor3=T.Accent,
            BackgroundTransparency=1,BorderSizePixel=0},btn)
        UI.corner(iconBg,2)
        local glow=UI.stroke(iconBg,T.Accent,1,2)

        local nameLbl = mk("TextLabel",{BackgroundTransparency=1,
            Position=UDim2.new(0,14,0,0),Size=UDim2.new(1,-24,1,0),
            Font=F.Med,Text=name,TextColor3=T.TextSub,TextSize=13,
            TextXAlignment=Enum.TextXAlignment.Left},btn)

        local entry = {name=name,page=page,wrapper=wrapper,btn=btn,nameLbl=nameLbl,
            iconBg=iconBg,glow=glow}
        table.insert(sideItems,entry)
        btn.MouseButton1Click:Connect(function() setSideActive(name) end)
        btn.MouseEnter:Connect(function()
            if activeItem~=name then
                UI.animate(btn,{BackgroundTransparency=0.45,BackgroundColor3=T.CardHov},0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if activeItem~=name then UI.animate(btn,{BackgroundTransparency=1},0.12) end
        end)
        return page
    end

    makeSideGroup("Farm")
    local farmPage    = makeSideItem(nil, "Auto Farm")
    local targetsPage = makeSideItem(nil, "Targets")
    makeSideGroup("Automation")
    local starsPage   = makeSideItem(nil, "Auto Stars")
    local trialPage   = makeSideItem(nil, "Auto Trial")
    makeSideGroup("Events")
    local raidPage    = makeSideItem(nil, "Auto Raid")
    local riftPage    = makeSideItem(nil, "Auto Rift")
    local castlePage  = makeSideItem(nil, "Auto Castle")
    local questPage   = makeSideItem(nil, "Auto Quest")
    makeSideGroup("System")
    local miscPage    = makeSideItem(nil,"Settings")

    local toggleKey = Enum.KeyCode.RightShift
    local bindingKey = false
    local function validKey(name)
        if type(name) ~= "string" then return nil end
        local ok, key = pcall(function() return Enum.KeyCode[name] end)
        if ok and key and key ~= Enum.KeyCode.Unknown then return key end
        return nil
    end
    toggleKey = validKey(getCFG().UIKeybind) or toggleKey
    state.getUIKeybind = function() return toggleKey end
    state.beginUIKeybind = function(callback) bindingKey = callback end
    state.setUITheme = function(name)
        if UI.setTheme(name,gui) then
            avatar.ImageColor3=Color3.new(1,1,1)
            getCFG().UITheme = name
            return true
        end
        return false
    end
    local savedTheme = getCFG().UITheme
    if savedTheme and savedTheme ~= UI.getTheme() then state.setUITheme(savedTheme) end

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
    local windowOpen = true
    local visibilityRevision = 0
    local function setWindowVisible(visible)
        visibilityRevision = visibilityRevision + 1
        local revision = visibilityRevision
        windowOpen = visible
        if visible then main.Visible = true end
        UI.animate(main,{GroupTransparency=visible and 0 or 1},0.17)
        if not visible then
            task.delay(0.18,function()
                if revision == visibilityRevision and main.Parent then main.Visible=false end
            end)
        end
    end
    local function setMin(v)
        minimized = v
        if not v then body.Visible=true end
        UI.animate(main,{Size=v and UDim2.new(0,WIN_W,0,48) or fullSize},0.18)
        if v then
            task.delay(0.18,function()
                if minimized and body.Parent then body.Visible=false end
            end)
        end
        miniBtn.Text = v and "+" or "–"
    end
    closeBtn.MouseButton1Click:Connect(function()
        state.RUNNING = false
        trial.stop()
        setWindowVisible(false)
    end)
    miniBtn.MouseButton1Click:Connect(function() setMin(not minimized) end)
    UIS.InputBegan:Connect(function(inp,gp)
        if not gui.Parent then return end
        if bindingKey then
            if inp.UserInputType == Enum.UserInputType.Keyboard then
                local callback = bindingKey
                bindingKey = false
                if inp.KeyCode ~= Enum.KeyCode.Unknown and inp.KeyCode ~= Enum.KeyCode.Escape then
                    toggleKey = inp.KeyCode
                    getCFG().UIKeybind = toggleKey.Name
                    callback(toggleKey)
                else
                    callback(nil)
                end
            end
            return
        end
        if not gp and inp.KeyCode == toggleKey then setWindowVisible(not windowOpen) end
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
    local lastTrialExitRequest = -math.huge
    local observedEvent = false
    local eventAbsentSince = nil
    local blockedWorld = nil
    local lastWorldConflict = nil
    local function clickTrialReturn()
        local playerGui = LP:FindFirstChild("PlayerGui")
        local trialGui = playerGui and playerGui:FindFirstChild("TrialUI")
        local result = trialGui and trialGui:FindFirstChild("TrialResult")
        local body = result and result:FindFirstChild("ResultBody")
        local details = body and body:FindFirstChild("ResultDetails")
        local button = details and details:FindFirstChild("Return")
        if not (result and result.Visible and button and button:IsA("GuiButton")) then
            return false
        end
        local ok, err = pcall(function() button:Activate() end)
        if not ok then warn("[Lunar Farm] Trial return button failed: " .. tostring(err)) end
        return ok
    end
    local function returnFromEvent()
        local cfg = getCFG()
        local world
        if cfg.Enabled or cfg.FighterModeEnabled then
            world = tonumber(cfg.AutoFarmWorld)
        elseif cfg.AutoStarsEnabled then
            world = tonumber(cfg.AutoStarsWorld)
        end
        if not world or world % 1 ~= 0 or world < 1 or world > 8 then
            state.postTrialReturnPending = false
            state.postEventReturnPending = false
            returnStartedAt = nil
            return false
        end
        if blockedWorld and blockedWorld ~= world then
            blockedWorld = nil
            state.travelBlockedWorld = nil
        end
        local n = now()
        local activeEvent = LP:GetAttribute("ActiveTrialId")
            or LP:GetAttribute("ActiveRaidId")
            or LP:GetAttribute("ActiveRiftId")
            or LP:GetAttribute("ActiveCastleId")
        local storage = game:GetService("ReplicatedStorage")
        local raidState = storage:FindFirstChild("RaidState")
        local riftState = storage:FindFirstChild("RiftState")
        local eventForming = not (state.postTrialReturnPending or state.postEventReturnPending)
            and ((cfg.AutoRaidEnabled and raidState and raidState:GetAttribute("State") == "RAID_FORMING")
            or (cfg.AutoRiftEnabled and riftState and riftState:GetAttribute("State") == "RIFT_FORMING")
            or (cfg.AutoTrialEnabled and state.trialState == "GOING"))
        state.eventTravelSuspended = eventForming and true or false
        if (activeEvent or eventForming) and not state.postTrialReturnPending then
            returnStartedAt = nil
        end
        if activeEvent then
            observedEvent = true
            eventAbsentSince = nil
        elseif observedEvent then
            eventAbsentSince = eventAbsentSince or n
            if n - eventAbsentSince >= 2 then
                observedEvent = false
                eventAbsentSince = nil
                state.postEventReturnPending = true
                blockedWorld = nil
                state.travelBlockedWorld = nil
            end
        end
        if state.postTrialReturnPending then
            returnStartedAt = returnStartedAt or n
        end
        if returnStartedAt and n - returnStartedAt > 25 then
            state.postTrialReturnPending = false
            state.postEventReturnPending = false
            returnStartedAt = nil
            blockedWorld = world
            state.travelBlockedWorld = world
            warn("[Lunar Farm] Return to world " .. world .. " was not confirmed")
            return false
        end
        if state.postTrialReturnPending and (LP:GetAttribute("InTrialLobby") == true
            or LP:GetAttribute("ActiveTrialId")) then
            if n - lastTrialExitRequest >= 2 then
                lastTrialExitRequest = n
                if not clickTrialReturn() and R.TrialAction then
                    local ok, err = pcall(function() R.TrialAction:FireServer("Return") end)
                    if not ok then warn("[Lunar Farm] Trial exit failed: " .. tostring(err)) end
                end
            end
            return true
        end
        if activeEvent or eventAbsentSince or eventForming
            or LP:GetAttribute("InTrialLobby") == true then
            return true
        end
        if tonumber(LP:GetAttribute("VisibleIslandWorld")) == world then
            state.postTrialReturnPending = false
            state.postEventReturnPending = false
            returnStartedAt = nil
            blockedWorld = nil
            state.travelBlockedWorld = nil
            return false
        end
        if blockedWorld == world then return true end
        returnStartedAt = returnStartedAt or n
        if R.Action and n - lastReturnRequest >= 2 then
            lastReturnRequest = n
            local ok, err = pcall(function() R.Action:FireServer("Travel", world) end)
            if not ok then warn("[Lunar Farm] World travel failed: " .. tostring(err)) end
        end
        return true
    end

    loopWhile(function()
        R.resolve()
        if not returnFromEvent() then farm.step() end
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
        local cfg = getCFG()
        local conflict = (cfg.Enabled or cfg.FighterModeEnabled) and cfg.AutoStarsEnabled
            and tonumber(cfg.AutoFarmWorld) ~= tonumber(cfg.AutoStarsWorld)
        if conflict and lastWorldConflict ~= tostring(cfg.AutoFarmWorld) .. ":" .. tostring(cfg.AutoStarsWorld) then
            lastWorldConflict = tostring(cfg.AutoFarmWorld) .. ":" .. tostring(cfg.AutoStarsWorld)
            warn("[Lunar Farm] Farm and Stars worlds differ; Farm world takes priority")
        elseif not conflict then
            lastWorldConflict = nil
        end
        if not (conflict or state.postTrialReturnPending or state.postEventReturnPending
            or state.eventTravelSuspended
            or observedEvent or eventAbsentSince or state.travelBlockedWorld
            or LP:GetAttribute("InTrialLobby") == true) then stars.step() end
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
    UI.animate(main,{GroupTransparency=0},0.2)
    return gui
end

return init
