-- pages/targets_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local G      = ctx.game
    local T, F   = UI.T, UI.F
    local mk     = UI.mk
    local fmtNum = ctx.fmtNum or function(n) return tostring(n) end

    local _, statusBody = UI.makeSection(page, "Status", "rbxassetid://6031225808")
    local statusLbl = UI.makeLabel(statusBody, "Status: IDLE", T.Warn)
    statusLbl.Font=F.Bold; statusLbl.TextSize=14
    local targetLbl = UI.makeLabel(statusBody, "Target: -",    T.Text)
    local hpLbl     = UI.makeLabel(statusBody, "HP: -",        T.TextSub)
    local distLbl   = UI.makeLabel(statusBody, "Distance: -",  T.TextSub)
    local countLbl  = UI.makeLabel(statusBody, "Mobs alive: -",T.TextSub)
    state.statusLabel = statusLbl
    state.targetLabel = targetLbl
    state.hpLabel     = hpLbl
    state.distLabel   = distLbl
    state.countLabel  = countLbl

    local _, liveBody = UI.makeSection(page, "Live Mobs (LiveNPCs)", "rbxassetid://6031068420")
    local listHolder = mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y},liveBody)
    mk("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},listHolder)

    local mobBtns = {}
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
        table.insert(cfg.SelectedMobs,name)
    end

    local function rebuildList()
        for _,b in ipairs(mobBtns) do if b and b.Parent then b:Destroy() end end
        mobBtns={}

        local mobs   = G.getMobList()
        local groups, order = {}, {}
        local hrp = G.getHRP()
        for _, m in ipairs(mobs) do
            local g = groups[m.Name]
            if not g then
                g={name=m.Name,count=0,minDist=math.huge,hp=0,maxhp=0,model=m}
                groups[m.Name]=g; table.insert(order,g)
            end
            g.count = g.count + 1
            if hrp then
                local p = G.getModelPos(m)
                if p then
                    local d=(p-hrp.Position).Magnitude
                    if d<g.minDist then g.minDist=d; g.model=m end
                end
            end
            local hp,maxhp=G.hpInfo(m)
            if maxhp>g.maxhp then g.maxhp=maxhp; g.hp=hp end
        end
        table.sort(order,function(a,b) return (a.minDist or 1e9)<(b.minDist or 1e9) end)

        for i,g in ipairs(order) do
            local sel=isSel(g.name)
            local b=mk("TextButton",{Size=UDim2.new(1,0,0,30),LayoutOrder=i,
                BackgroundColor3=sel and T.Accent or T.Card,
                Text="",AutoButtonColor=false},listHolder)
            UI.corner(b,7)
            mk("TextLabel",{BackgroundTransparency=1,
                Position=UDim2.new(0,10,0,0),Size=UDim2.new(0.55,-10,1,0),
                Font=F.Semi,Text=g.name.."  x"..g.count,
                TextColor3=T.Text,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,
                TextTruncate=Enum.TextTruncate.AtEnd},b)
            local hp2 = g.maxhp>0 and (tostring(math.floor(g.hp)).."/"..tostring(math.floor(g.maxhp))) or "-"
            local d2  = g.minDist<math.huge and string.format("%.0fm",g.minDist) or "-"
            mk("TextLabel",{BackgroundTransparency=1,
                Position=UDim2.new(0.55,0,0,0),Size=UDim2.new(0.45,-10,1,0),
                Font=F.Reg,Text=hp2.."  |  "..d2,
                TextColor3=T.TextSub,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right,
                TextTruncate=Enum.TextTruncate.AtEnd},b)
            table.insert(mobBtns,b)
            b.InputBegan:Connect(function(inp)
                if inp.UserInputType~=Enum.UserInputType.MouseButton1 and
                   inp.UserInputType~=Enum.UserInputType.Touch then return end
                toggleSel(g.name)
                rebuildList()
                if state.rebuildMobSelectBtns then pcall(state.rebuildMobSelectBtns) end
            end)
        end
        if #order==0 then
            local e=mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,24),
                Font=F.Reg,Text="No enemies in Workspace.LiveNPCs",
                TextColor3=T.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,
                TextWrapped=true},listHolder)
            table.insert(mobBtns,e)
        end
        countLbl.Text="Mobs alive: "..#mobs
    end

    -- Atualiza status e lista a cada 0.5s
    task.spawn(function()
        while state.RUNNING and page.Parent do
            pcall(rebuildList)
            -- Atualiza labels de status com currentTarget
            local ct = state.currentTarget
            if ct and ct.Parent then
                local hp,maxhp,ratio = G.hpInfo(ct)
                local hrp = G.getHRP()
                local p   = G.getModelPos(ct)
                local dist= (hrp and p) and (p-hrp.Position).Magnitude or 0
                targetLbl.Text = "Target: "..ct.Name
                hpLbl.Text     = string.format("HP: %.0f / %.0f  (%.1f%%)", hp, maxhp, ratio*100)
                distLbl.Text   = string.format("Distance: %.1f studs", dist)
                statusLbl.Text = getCFG().Enabled and "Status: FARMING" or "Status: IDLE"
                statusLbl.TextColor3 = getCFG().Enabled and T.Good or T.Warn
            else
                targetLbl.Text="Target: -"; hpLbl.Text="HP: -"; distLbl.Text="Distance: -"
                statusLbl.Text = "Status: IDLE"
                statusLbl.TextColor3 = T.Warn
            end
            task.wait(0.5)
        end
    end)
end

return init
