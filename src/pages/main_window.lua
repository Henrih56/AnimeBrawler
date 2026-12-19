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

    local WIN_W, WIN_H = 780, 640
    local SIDE_W, NARROW_W = 280, 72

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
    UI.corner(main,16)
    UI.stroke(main,T.Stroke,0.3,1)
    state.guiMain = main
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
        ctx.saveUI()
    end
    if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateDpi) end
    updateDpi()

    -- ── Topbar ───────────────────────────────────────────────────────
    local top = mk("Frame", {
        Size=UDim2.new(1,0,0,76), BackgroundColor3=T.Bg, BorderSizePixel=0, ZIndex=10,
    }, main)
    UI.corner(top,16)
    local topbarFill = mk("Frame",{BackgroundColor3=T.Bg,BorderSizePixel=0,
        Position=UDim2.new(0,0,1,-16),Size=UDim2.new(1,0,0,16),ZIndex=10},top)

    local topbarDivider = mk("Frame",{BackgroundColor3=T.Stroke,BorderSizePixel=0,
        Position=UDim2.new(0,12,1,-1),Size=UDim2.new(1,-24,0,1),ZIndex=11},top)

    local brandIcon = UI.Icons.create(top,"moon",T.Accent,16)
    brandIcon.Position=UDim2.fromOffset(16,30)
    brandIcon.ZIndex=12

    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,44,0,20),
        Size=UDim2.new(1,-164,0,20),Font=F.Bold,Text="Lunar Farm",
        TextColor3=T.Text,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)
    mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,44,0,42),
        Size=UDim2.new(1,-164,0,16),Font=F.Reg,
        Text="Anime Brawlers Simulator  ·  v3.0",
        TextColor3=T.Muted,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=11},top)

    local function mkWinBtn(xOff,sym,hoverRole)
        local b = mk("TextButton",{AnchorPoint=Vector2.new(1,0.5),
            Position=UDim2.new(1,xOff,0.5,0),Size=UDim2.new(0,26,0,26),
            BackgroundColor3=T.Card,Text=sym,TextColor3=T.TextSub,
            Font=F.Bold,TextSize=12,AutoButtonColor=false,ZIndex=12},top)
        UI.corner(b,7)
        b.MouseEnter:Connect(function()
            UI.animate(b,{BackgroundColor3=T[hoverRole] or T.CardHov},0.12)
        end)
        b.MouseLeave:Connect(function() UI.animate(b,{BackgroundColor3=T.Card},0.12) end)
        return b
    end
    local closeBtn = mkWinBtn(-12,"×","Bad")
    local miniBtn  = mkWinBtn(-46,"–","CardHov")
    local collapseBtn = mkWinBtn(-80,"","CardHov")
    local searchBtn = mkWinBtn(-114,"","CardHov")
    local collapseIcon = UI.Icons.create(collapseBtn,"collapse",T.TextSub,16)
    collapseIcon.Position=UDim2.fromOffset(5,5)
    local searchIcon = UI.Icons.create(searchBtn,"search",T.TextSub,16)
    searchIcon.Position=UDim2.fromOffset(5,5)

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
        Position=UDim2.new(0,0,0,76),Size=UDim2.new(1,0,1,-76)},main)

    -- Sidebar
    local sidebarBackground = mk("Frame",{BackgroundColor3=T.Bg,BorderSizePixel=0,
        Size=UDim2.new(0,SIDE_W,1,-8),ZIndex=0},body)
    local searchFrame = mk("Frame",{BackgroundTransparency=1,Visible=false,
        Position=UDim2.fromOffset(14,10),Size=UDim2.new(0,SIDE_W-28,0,30)},body)
    local searchBox = mk("TextBox",{Size=UDim2.fromScale(1,1),BackgroundColor3=T.Card,
        BorderSizePixel=0,ClearTextOnFocus=false,PlaceholderText="Buscar funções...",
        PlaceholderColor3=T.TextSub,Text="",TextColor3=T.Text,Font=F.Reg,
        TextSize=12,TextXAlignment=Enum.TextXAlignment.Left},searchFrame)
    UI.corner(searchBox,6)
    UI.padding(searchBox,0,0,10,10)
    UI.stroke(searchBox,T.StrokeL)
    local sidebar = mk("ScrollingFrame",{
        BackgroundTransparency=1,BorderSizePixel=0,
        Position=UDim2.new(0,12,0,12),Size=UDim2.new(0,SIDE_W-24,1,-96),
        CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=2,ScrollBarImageColor3=T.Stroke,
        ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,
    },body)
    UI.padding(sidebar,0,8,0,0)
    mk("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)

    local profile = mk("Frame",{Name="ProfileCard",AnchorPoint=Vector2.new(0,1),
        Position=UDim2.new(0,0,1,-8),Size=UDim2.new(0,SIDE_W,0,72),
        BackgroundColor3=T.Bg,BorderSizePixel=0},body)
    mk("Frame",{Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-24,0,1),
        BackgroundColor3=T.Stroke,BorderSizePixel=0},profile)
    local avatar = mk("ImageLabel",{Position=UDim2.new(0,10,0.5,-18),Size=UDim2.new(0,36,0,36),
        BackgroundColor3=T.Card,BorderSizePixel=0,Image="",ImageColor3=Color3.new(1,1,1)},profile)
    UI.corner(avatar,18)
    UI.stroke(avatar,T.Stroke,0.4)
    local online = mk("Frame",{AnchorPoint=Vector2.new(1,1),
        Position=UDim2.new(1,2,1,2),Size=UDim2.fromOffset(10,10),
        BackgroundColor3=T.Good,BorderSizePixel=0},avatar)
    UI.corner(online,5)
    UI.stroke(online,T.Sidebar,0,1)
    local profileName=mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,54,0,16),
        Size=UDim2.new(1,-62,0,16),Font=F.Med,Text=LP.DisplayName,TextColor3=T.Text,
        TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},profile)
    local profileUser=mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,54,0,33),
        Size=UDim2.new(1,-62,0,12),Font=F.Reg,Text="@"..LP.Name,TextColor3=T.TextSub,
        TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left},profile)
    task.spawn(function()
        local ok, image = pcall(function()
            return Players:GetUserThumbnailAsync(LP.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size48x48)
        end)
        if ok and avatar.Parent then avatar.Image=image end
    end)

    -- Content
    local content = mk("Frame",{BackgroundColor3=T.Bg,BorderSizePixel=0,
        Position=UDim2.new(0,SIDE_W+12,0,0),Size=UDim2.new(1,-(SIDE_W+24),1,-8),
        ClipsDescendants=true},body)
    local pages = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,1,0)},content)

    -- ── Sidebar items ────────────────────────────────────────────────
    local sideItems = {}
    local sideGroups = {}
    local activeItem = nil
    local sideOrder = 0
    local currentGroup = nil
    local collapsed = false
    local searchOpen = false
    local tooltip = mk("TextLabel",{Visible=false,BackgroundColor3=T.Card,
        BorderSizePixel=0,Size=UDim2.fromOffset(126,26),Font=F.Reg,
        Text="",TextColor3=T.Text,TextSize=12,ZIndex=30},gui)
    UI.corner(tooltip,6)
    UI.stroke(tooltip,T.StrokeL)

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
            UI.Icons.setColor(item.icon,on and T.Accent or T.TextSub,UI.animate)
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
        local group=mk("TextLabel",{BackgroundTransparency=1,
            Size=UDim2.new(1,-16,0,24),Font=F.Bold,Text=title:upper(),
            TextColor3=T.TextSub,TextSize=10,
            TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=sideOrder},sidebar)
        currentGroup=group
        table.insert(sideGroups,group)
    end

    local function makeSideItem(iconName,name)
        sideOrder = sideOrder + 1
        local wrapper = mk("CanvasGroup",{Visible=false,BackgroundTransparency=1,
            BorderSizePixel=0,Size=UDim2.fromScale(1,1)},pages)
        local page = mk("ScrollingFrame",{BackgroundTransparency=1,
            Size=UDim2.new(1,0,1,0),CanvasSize=UDim2.new(0,0,0,0),
            AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,
            ScrollBarImageColor3=T.Accent,BorderSizePixel=0},wrapper)
        UI.padding(page,12,12,12,12)
        mk("UIListLayout",{Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},page)

        local btn = mk("TextButton",{Size=UDim2.new(1,0,0,40),
            BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,
            Text="",AutoButtonColor=false,LayoutOrder=sideOrder},sidebar)
        UI.corner(btn,6)

        local iconBg = mk("Frame",{Size=UDim2.new(0,3,1,-14),
            Position=UDim2.new(0,0,0,7),BackgroundColor3=T.Accent,
            BackgroundTransparency=1,BorderSizePixel=0},btn)
        UI.corner(iconBg,2)
        local glow=UI.stroke(iconBg,T.Accent,1,2)

        local icon=UI.Icons.create(btn,iconName,T.TextSub,16)
        icon.Position=UDim2.new(0,16,0.5,-8)

        local nameLbl = mk("TextLabel",{BackgroundTransparency=1,
            Position=UDim2.new(0,40,0,0),Size=UDim2.new(1,-46,1,0),
            Font=F.Med,Text=name,TextColor3=T.TextSub,TextSize=13,
            TextXAlignment=Enum.TextXAlignment.Left},btn)

        local entry = {name=name,page=page,wrapper=wrapper,btn=btn,nameLbl=nameLbl,
            iconBg=iconBg,glow=glow,icon=icon,group=currentGroup}
        table.insert(sideItems,entry)
        btn.MouseButton1Click:Connect(function() setSideActive(name) end)
        btn.MouseEnter:Connect(function()
            if activeItem~=name then
                UI.animate(btn,{BackgroundTransparency=0.45,BackgroundColor3=T.CardHov},0.12)
            end
        end)
        btn.MouseLeave:Connect(function()
            if activeItem~=name then UI.animate(btn,{BackgroundTransparency=1},0.12) end
            tooltip.Visible=false
        end)
        btn.MouseEnter:Connect(function()
            if collapsed then
                tooltip.Text=name
                tooltip.Position=UDim2.fromOffset(btn.AbsolutePosition.X+btn.AbsoluteSize.X+6,
                    btn.AbsolutePosition.Y)
                tooltip.Visible=true
            end
        end)
        return page
    end

    makeSideGroup("Navigation")
    local travelPage  = makeSideItem("travel", "Travel")
    makeSideGroup("Farm")
    local farmPage    = makeSideItem("farm", "Auto Farm")
    local targetsPage = makeSideItem("targets", "Targets")
    makeSideGroup("Automation")
    local starsPage   = makeSideItem("stars", "Auto Stars")
    local trialPage   = makeSideItem("trial", "Auto Trial")
    local passivePage = makeSideItem("passive", "Auto Passive")
    makeSideGroup("Events")
    local raidPage    = makeSideItem("raid", "Auto Raid")
    local riftPage    = makeSideItem("rift", "Auto Rift")
    local castlePage  = makeSideItem("castle", "Auto Castle")
    local questPage   = makeSideItem("quest", "Auto Quest")
    local extrasPage  = makeSideItem("bolt", "Extras")
    makeSideGroup("System")
    local miscPage    = makeSideItem("settings","Settings")
    local searchEmpty=mk("TextLabel",{Visible=false,BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,26),LayoutOrder=sideOrder+1,Font=F.Reg,
        Text="Nenhum resultado",TextColor3=T.TextSub,TextSize=11},sidebar)

    local function setCollapsed(value)
        collapsed=value
        local width=value and NARROW_W or SIDE_W
        getCFG().UISidebarCollapsed=value
        ctx.saveUI()
        tooltip.Visible=false
        if value then
            searchOpen=false
            searchFrame.Visible=false
            searchBox.Text=""
        end
        UI.animate(sidebarBackground,{Size=UDim2.new(0,width,1,-8)},0.2)
        UI.animate(sidebar,{Size=UDim2.new(0,width-24,1,searchOpen and -134 or -96),
            Position=UDim2.fromOffset(12,searchOpen and 50 or 12)},0.2)
        UI.animate(profile,{Size=UDim2.new(0,width,0,72)},0.2)
        UI.animate(avatar,{Position=UDim2.new(0,value and 18 or 10,0.5,-18)},0.2)
        UI.animate(content,{Position=UDim2.new(0,width+12,0,0),
            Size=UDim2.new(1,-(width+24),1,-8)},0.2)
        profileName.Visible=not value
        profileUser.Visible=not value
        for _,group in ipairs(sideGroups) do group.Visible=not value end
        for _,item in ipairs(sideItems) do
            item.nameLbl.Visible=not value
            item.iconBg.Position=UDim2.new(0,value and 4 or 0,0,7)
        end
        UI.Icons.setColor(collapseIcon,T.TextSub,UI.animate)
        collapseIcon.Rotation=value and 180 or 0
    end
    collapseBtn.MouseButton1Click:Connect(function() setCollapsed(not collapsed) end)
    searchBtn.MouseButton1Click:Connect(function()
        if collapsed then setCollapsed(false) end
        searchOpen=not searchOpen
        searchFrame.Visible=searchOpen
        UI.animate(sidebar,{Position=UDim2.fromOffset(12,searchOpen and 50 or 12),
            Size=UDim2.new(0,SIDE_W-24,1,searchOpen and -134 or -96)},0.18)
        if searchOpen then searchBox:CaptureFocus()
        else searchBox.Text="" end
    end)
    if getCFG().UISidebarCollapsed then setCollapsed(true) end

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
            ctx.saveUI()
            return true
        end
        return false
    end
    state.setUIAccent = function(name)
        if UI.setAccent(name,gui) then
            getCFG().UIAccent=name
            ctx.saveUI()
            return true
        end
        return false
    end
    local savedTheme = getCFG().UITheme
    if savedTheme and savedTheme ~= UI.getTheme() then state.setUITheme(savedTheme) end
    local savedAccent = getCFG().UIAccent
    if savedAccent and savedAccent ~= UI.getAccent() then state.setUIAccent(savedAccent) end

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

    loadPage("pages/travel_page.lua",  travelPage)
    loadPage("pages/farm_page.lua",    farmPage)
    loadPage("pages/targets_page.lua", targetsPage)
    loadPage("pages/stars_page.lua",   starsPage)
    loadPage("pages/trial_page.lua",   trialPage)
    loadPage("pages/passive_page.lua", passivePage)
    loadPage("pages/raid_page.lua",    raidPage)
    loadPage("pages/rift_page.lua",    riftPage)
    loadPage("pages/castle_page.lua",  castlePage)
    loadPage("pages/quest_page.lua",   questPage)
    loadPage("pages/extras_page.lua",  extrasPage)
    loadPage("pages/settings_page.lua",miscPage)

    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local query=searchBox.Text:lower():match("^%s*(.-)%s*$")
        local first, count=nil,0
        for _,item in ipairs(sideItems) do
            local matches=item.name:lower():find(query,1,true)~=nil
            if not matches and query~="" then
                for _,node in ipairs(item.page:GetDescendants()) do
                    if (node:IsA("TextLabel") or node:IsA("TextButton"))
                        and node.Text:lower():find(query,1,true) then
                        matches=true
                        break
                    end
                end
            end
            item.btn.Visible=matches
            if matches then
                count=count+1
                first=first or item.name
            end
        end
        for _,group in ipairs(sideGroups) do
            local any=false
            for _,item in ipairs(sideItems) do
                if item.group==group and item.btn.Visible then any=true; break end
            end
            group.Visible=any and not collapsed
        end
        searchEmpty.Visible=count==0
        if query~="" and first then setSideActive(first) end
    end)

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
        topbarFill.Visible=not v
        topbarDivider.Visible=not v
        UI.animate(main,{Size=v and UDim2.new(0,WIN_W,0,76) or fullSize},0.18)
        if v then
            task.delay(0.18,function()
                if minimized and body.Parent then body.Visible=false end
            end)
        end
        miniBtn.Text = v and "+" or "–"
    end
    closeBtn.MouseButton1Click:Connect(function()
        if ctx.passive then ctx.passive.cancel() end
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
                    ctx.saveUI()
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
        if not world or world % 1 ~= 0 or world < 1 or world > (ctx.maxWorld or 9) then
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
            state.travelBlockedAt = n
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
        local curWorld = tonumber(LP:GetAttribute("CurrentWorld"))
        local visWorld = tonumber(LP:GetAttribute("VisibleIslandWorld"))
        if curWorld == world or visWorld == world then
            state.postTrialReturnPending = false
            state.postEventReturnPending = false
            returnStartedAt = nil
            blockedWorld = nil
            state.travelBlockedWorld = nil
            state.travelBlockedAt = nil
            return false
        end
        local pendingReturn = state.postTrialReturnPending or state.postEventReturnPending
        if curWorld == nil and visWorld == nil and not pendingReturn then
            returnStartedAt = returnStartedAt or n
            if n - returnStartedAt > 5 then
                returnStartedAt = nil
                return false
            end
            return true
        end
        if blockedWorld == world and n - (state.travelBlockedAt or 0) < 30 then
            return true
        end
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
        if not returnFromEvent() and not (state.travelInProgress or state.passiveAtAltar) then
            farm.step()
        end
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
        if not (conflict or state.travelInProgress or state.passiveAtAltar
            or state.postTrialReturnPending or state.postEventReturnPending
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
    if ctx.passive then loopWhile(function() ctx.passive.step() end, 0.1) end
    if ctx.redeem then loopWhile(function() ctx.redeem.step()  end, 0.1) end
    if ctx.sense  then loopWhile(function() ctx.sense.step()   end, 0.1) end
    if ctx.craft  then loopWhile(function() ctx.craft.step()   end, 0.1) end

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
