-- Lua / src/core/ui.lua / executor Roblox / controles Lunar adaptados ao estado do AnimeBrawler.
local TweenService = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = {}
UI.T = {
    Bg=Color3.fromRGB(18,18,20), Sidebar=Color3.fromRGB(24,24,27),
    Panel=Color3.fromRGB(24,24,27), Card=Color3.fromRGB(30,30,34),
    CardHov=Color3.fromRGB(44,44,52), Stroke=Color3.fromRGB(50,50,56),
    StrokeL=Color3.fromRGB(40,40,46), Accent=Color3.fromRGB(88,101,242),
    AccentB=Color3.fromRGB(88,101,242), AccentD=Color3.fromRGB(66,76,170),
    Text=Color3.fromRGB(235,235,238), TextSub=Color3.fromRGB(140,140,148),
    Muted=Color3.fromRGB(140,140,148), Good=Color3.fromRGB(72,182,120),
    Warn=Color3.fromRGB(255,190,70), Bad=Color3.fromRGB(220,90,90),
    Blue=Color3.fromRGB(88,101,242), Gold=Color3.fromRGB(255,210,60),
    White=Color3.new(1,1,1), TogOn=Color3.fromRGB(88,101,242),
    TogOff=Color3.fromRGB(36,36,42),
}
UI.F = {Title=Enum.Font.GothamBold, Bold=Enum.Font.GothamBold,
    Semi=Enum.Font.GothamMedium, Med=Enum.Font.GothamMedium,
    Reg=Enum.Font.Gotham, Mono=Enum.Font.Code}
local T, F = UI.T, UI.F

local themes = {
    Dark = {{18,18,20},{24,24,27},{30,30,34},{48,48,54},{40,40,45},{235,235,238},{140,140,148},{88,101,242},{66,76,170},{72,182,120},{220,90,90}},
    Midnight = {{8,8,14},{14,14,22},{20,20,32},{38,38,58},{30,30,46},{220,220,255},{120,120,170},{140,80,255},{90,50,180},{72,182,120},{220,90,90}},
    Mint = {{14,20,18},{20,28,25},{26,36,32},{40,60,52},{32,48,42},{220,245,235},{120,170,148},{50,220,140},{30,140,90},{50,220,140},{220,90,90}},
    Rose = {{20,14,16},{28,20,22},{36,26,28},{60,38,44},{48,30,36},{245,220,228},{180,130,145},{240,80,120},{160,50,80},{72,182,120},{240,80,80}},
    Ocean = {{10,16,24},{14,22,34},{18,28,44},{30,50,72},{24,40,58},{210,230,255},{110,150,200},{40,160,255},{20,100,180},{72,182,120},{220,90,90}},
    Light = {{242,242,246},{255,255,255},{232,232,238},{200,200,210},{215,215,224},{20,20,28},{100,100,120},{88,101,242},{180,185,255},{40,160,90},{210,60,60}},
}
local themeNames = {"Dark","Midnight","Mint","Rose","Ocean","Light"}
local paletteKeys = {"Bg","Sidebar","Card","Stroke","StrokeL","Text","TextSub","Accent","AccentD","Good","Bad"}
local aliases = {"Panel","CardHov","Muted","AccentB","Blue","TogOn","TogOff","White"}
local currentTheme = "Dark"
local currentAccent = "Default"
local accentNames = {"Default","Red","Green","Violet","Cyan","Orange"}
local accentColors = {
    Red=Color3.fromRGB(239,68,68), Green=Color3.fromRGB(34,197,94),
    Violet=Color3.fromRGB(168,85,247), Cyan=Color3.fromRGB(6,182,212),
    Orange=Color3.fromRGB(245,158,11),
}
local objectRoles = setmetatable({}, {__mode="k"})
local activeTweens = setmetatable({}, {__mode="k"})

function UI.animate(object, props, duration)
    if not object or not object.Parent then return end
    local previous = activeTweens[object]
    if previous then previous:Cancel() end
    local reduced = false
    pcall(function() reduced = GuiService.ReducedMotionEnabled end)
    if reduced or not duration or duration <= 0 then
        for key, value in pairs(props) do object[key] = value end
        activeTweens[object] = nil
        return
    end
    local animation = TweenService:Create(object,
        TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),props)
    activeTweens[object] = animation
    animation.Completed:Once(function()
        if activeTweens[object] == animation then activeTweens[object] = nil end
    end)
    animation:Play()
end

function UI.getThemes()
    return themeNames
end

function UI.getTheme()
    return currentTheme
end

function UI.getAccents()
    return accentNames
end

function UI.getAccent()
    return currentAccent
end

function UI.getAccentColor(name)
    if name ~= "Default" then return accentColors[name] end
    local rgb = themes[currentTheme][8]
    return Color3.fromRGB(rgb[1],rgb[2],rgb[3])
end

function UI.setAccent(name, gui)
    if name ~= "Default" and not accentColors[name] then return false end
    currentAccent = name
    return UI.setTheme(currentTheme,gui)
end

function UI.setTheme(name, gui)
    local values = themes[name]
    if not values then return false end
    local previous = {}
    for key, color in pairs(T) do previous[key] = color end
    for index, key in ipairs(paletteKeys) do
        local rgb = values[index]
        T[key] = Color3.fromRGB(rgb[1],rgb[2],rgb[3])
    end
    if currentAccent ~= "Default" then
        T.Accent = accentColors[currentAccent]
        T.AccentD = T.Accent:Lerp(T.Bg,0.3)
    end
    T.Panel = T.Sidebar
    T.CardHov = name == "Light" and Color3.fromRGB(220,220,230)
        or T.Card:Lerp(T.Text,0.08)
    T.Muted = T.TextSub
    T.AccentB = T.Accent
    T.Blue = T.Accent
    T.TogOn = T.Accent
    T.TogOff = name == "Light" and T.StrokeL or T.Card:Lerp(T.StrokeL,0.5)
    T.White = Color3.new(1,1,1)
    currentTheme = name
    if not gui then return true end
    local roles = {}
    for _,key in ipairs(paletteKeys) do roles[#roles+1] = key end
    for _,alias in ipairs(aliases) do roles[#roles+1] = alias end
    -- Mantém o papel original de cada cor mesmo quando dois temas usam o mesmo RGB.
    local function recolor(object)
        local properties = {"BackgroundColor3","TextColor3"}
        if object:IsA("UIStroke") then properties = {"Color"} end
        local savedRoles = objectRoles[object] or {}
        local changes = {}
        for _, property in ipairs(properties) do
            local ok, color = pcall(function() return object[property] end)
            if ok and typeof(color) == "Color3" then
                local role = savedRoles[property]
                local old = role and previous[role]
                if not (old and math.abs(color.R-old.R)<0.001
                    and math.abs(color.G-old.G)<0.001 and math.abs(color.B-old.B)<0.001) then
                    role = nil
                    for _, key in ipairs(roles) do
                        local candidate = previous[key]
                        if candidate and math.abs(color.R-candidate.R)<0.001
                            and math.abs(color.G-candidate.G)<0.001
                            and math.abs(color.B-candidate.B)<0.001 then
                            role = key
                            break
                        end
                    end
                end
                if role then
                    changes[property] = T[role]
                    savedRoles[property] = role
                end
            end
        end
        if next(changes) then UI.animate(object,changes,0.18) end
        objectRoles[object] = savedRoles
    end
    recolor(gui)
    for _, object in ipairs(gui:GetDescendants()) do recolor(object) end
    return true
end

function UI.mk(class, props, parent)
    local obj = Instance.new(class)
    for key, value in pairs(props or {}) do obj[key] = value end
    if parent then obj.Parent = parent end
    return obj
end

function UI.corner(parent, radius)
    return UI.mk("UICorner", {CornerRadius=UDim.new(0,radius or 8)}, parent)
end

function UI.stroke(parent, color, transparency, thickness)
    return UI.mk("UIStroke", {Color=color or T.Stroke,
        Transparency=transparency or 0,Thickness=thickness or 1}, parent)
end

function UI.padding(parent, top, bottom, left, right)
    return UI.mk("UIPadding", {PaddingTop=UDim.new(0,top or 0),
        PaddingBottom=UDim.new(0,bottom or top or 0),
        PaddingLeft=UDim.new(0,left or top or 0),
        PaddingRight=UDim.new(0,right or left or top or 0)},parent)
end

local function tween(object, props)
    UI.animate(object,props,0.14)
end

function UI.setDisabled(button, disabled)
    if button:GetAttribute("LunarDisabled") == (disabled and true or false) then return end
    button:SetAttribute("LunarDisabled",disabled and true or false)
    button.Active = not disabled
    button.Selectable = not disabled
    tween(button,{BackgroundTransparency=disabled and 0.55 or 0,
        TextTransparency=disabled and 0.5 or 0})
    local border = button:FindFirstChildOfClass("UIStroke")
    if border then tween(border,{Transparency=disabled and 0.8 or 0}) end
    for _,child in ipairs(button:GetChildren()) do
        if child:IsA("TextLabel") then
            tween(child,{TextTransparency=disabled and 0.5 or 0})
        elseif child:IsA("Frame") and child.Name:sub(1,5)=="Icon_" then
            for _,part in ipairs(child:GetChildren()) do
                tween(part,{BackgroundTransparency=disabled and 0.5 or 0})
            end
        end
    end
end

function UI.makeCard(parent)
    local card=UI.mk("Frame",{BackgroundColor3=T.Card,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y},parent)
    UI.corner(card,8)
    UI.stroke(card,T.StrokeL)
    return card
end

-- As páginas recebem o corpo da seção, para preservar seus campos dinâmicos.
function UI.makeSection(parent, title)
    local section=UI.makeCard(parent)
    UI.mk("UIListLayout",{Padding=UDim.new(0,0),SortOrder=Enum.SortOrder.LayoutOrder},section)
    local header=UI.mk("TextButton",{Name="Header",BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,34),LayoutOrder=0,AutoButtonColor=false,
        Text="",Selectable=true},section)
    local titleLower=title:lower()
    local iconName = titleLower:find("interface") and "settings"
        or titleLower:find("action") and "bolt"
        or titleLower:find("travel") and "travel"
        or titleLower:find("passive") and "passive"
        or titleLower:find("star") and "stars"
        or titleLower:find("trial") and "trial"
        or titleLower:find("raid") and "raid"
        or titleLower:find("rift") and "rift"
        or titleLower:find("castle") and "castle"
        or titleLower:find("quest") and "quest"
        or titleLower:find("target") and "targets" or "farm"
    if UI.Icons then
        local icon=UI.Icons.create(header,iconName,T.Accent,16)
        icon.Position=UDim2.fromOffset(12,9)
    end
    UI.mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(36,0),
        Size=UDim2.new(1,-72,1,0),Font=F.Bold,Text=title,TextSize=12,
        TextColor3=T.Text,TextXAlignment=Enum.TextXAlignment.Left},header)
    local arrow=UI.Icons and UI.Icons.create(header,"collapse",T.TextSub,14)
    if arrow then
        arrow.AnchorPoint=Vector2.new(0.5,0.5)
        arrow.Position=UDim2.new(1,-18,0.5,0)
        arrow.Rotation=-90
    end
    UI.mk("Frame",{BackgroundColor3=T.StrokeL,BorderSizePixel=0,
        Size=UDim2.new(1,0,0,1),LayoutOrder=1},section)
    local body=UI.mk("CanvasGroup",{Name="Body",BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,LayoutOrder=2},section)
    UI.padding(body,10,10,10,10)
    UI.mk("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},body)
    local expanded=true
    local revision=0
    local function setExpanded(value)
        expanded=value
        revision=revision+1
        local currentRevision=revision
        if value then
            body.Visible=true
            body.GroupTransparency=1
            UI.animate(body,{GroupTransparency=0},0.14)
        else
            UI.animate(body,{GroupTransparency=1},0.12)
            task.delay(0.13,function()
                if revision==currentRevision and body.Parent then body.Visible=false end
            end)
        end
        if arrow then UI.animate(arrow,{Rotation=value and -90 or 0},0.14) end
    end
    header.Activated:Connect(function() setExpanded(not expanded) end)
    header.MouseEnter:Connect(function()
        UI.animate(header,{BackgroundTransparency=0.72,BackgroundColor3=T.CardHov},0.12)
    end)
    header.MouseLeave:Connect(function()
        UI.animate(header,{BackgroundTransparency=1},0.12)
    end)
    return section,body
end

function UI.makeToggle(parent, label, key, description, getCFG)
    local height=description and description~="" and 44 or 32
    local row=UI.mk("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,height)},parent)
    UI.mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,-48,0,32),
        Font=F.Reg,Text=label,TextColor3=T.Text,TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left},row)
    if height>32 then
        UI.mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(0,29),
            Size=UDim2.new(1,0,0,14),Font=F.Reg,Text=description,
            TextColor3=T.TextSub,TextSize=10,
            TextTruncate=Enum.TextTruncate.AtEnd,
            TextXAlignment=Enum.TextXAlignment.Left},row)
    end
    local box=UI.mk("TextButton",{AnchorPoint=Vector2.new(1,0),
        Position=UDim2.new(1,0,0,6),Size=UDim2.fromOffset(38,20),
        BackgroundColor3=T.TogOff,BorderSizePixel=0,AutoButtonColor=false,Text=""},row)
    UI.corner(box,10)
    local knob=UI.mk("Frame",{Size=UDim2.fromOffset(16,16),
        BackgroundColor3=T.White,BorderSizePixel=0},box)
    UI.corner(knob,8)
    local glow=UI.stroke(box,T.Accent,1,2)
    local shown
    local function refresh()
        local enabled=getCFG()[key] and true or false
        if shown == enabled then return end
        shown = enabled
        tween(box,{BackgroundColor3=enabled and T.TogOn or T.TogOff})
        tween(knob,{Position=enabled and UDim2.new(1,-18,0,2) or UDim2.fromOffset(2,2)})
        tween(glow,{Color=T.Accent,Transparency=enabled and 0.6 or 1})
    end
    box.MouseButton1Click:Connect(function()
        getCFG()[key]=not getCFG()[key]
        refresh()
    end)
    refresh()
    return row,refresh
end

function UI.makeSlider(parent,label,key,minV,maxV,step,decimals,description,getCFG,onChange)
    local hasDescription=description and description~=""
    local row=UI.mk("Frame",{BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,hasDescription and 60 or 44)},parent)
    UI.mk("TextLabel",{BackgroundTransparency=1,Size=UDim2.new(1,-88,0,20),
        Font=F.Reg,Text=label,TextColor3=T.Text,TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left},row)
    local valueLabel=UI.mk("TextLabel",{BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),
        Size=UDim2.fromOffset(84,20),Font=F.Mono,Text="",
        TextColor3=T.TextSub,TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Right},row)
    local track=UI.mk("Frame",{Position=UDim2.fromOffset(0,28),
        Size=UDim2.new(1,0,0,6),BackgroundColor3=T.TogOff,BorderSizePixel=0},row)
    UI.corner(track,3)
    local fill=UI.mk("Frame",{Size=UDim2.fromScale(0,1),
        BackgroundColor3=T.Accent,BorderSizePixel=0},track)
    UI.corner(fill,3)
    UI.stroke(fill,T.Accent,0.65,2)
    local hit=UI.mk("TextButton",{Position=UDim2.fromOffset(0,-6),
        Size=UDim2.new(1,0,1,12),BackgroundTransparency=1,Text=""},track)
    if hasDescription then
        UI.mk("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(0,42),
            Size=UDim2.new(1,0,0,14),Font=F.Reg,Text=description,
            TextColor3=T.TextSub,TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd,
            TextXAlignment=Enum.TextXAlignment.Left},row)
    end
    local function set(value)
        value=math.clamp(tonumber(value) or minV,minV,maxV)
        if step and step>0 then
            value=math.clamp(math.floor((value-minV)/step+0.5)*step+minV,minV,maxV)
        end
        getCFG()[key]=value
        if onChange then onChange(value) end
        valueLabel.Text=decimals and decimals>0
            and string.format("%."..decimals.."f",value) or tostring(math.floor(value+0.5))
        fill.Size=UDim2.new(maxV==minV and 0 or (value-minV)/(maxV-minV),0,1,0)
    end
    local dragging=false
    local function fromInput(input)
        set(minV+(maxV-minV)*math.clamp((input.Position.X-track.AbsolutePosition.X)/
            math.max(track.AbsoluteSize.X,1),0,1))
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or
            input.UserInputType==Enum.UserInputType.Touch then
            dragging=true
            fromInput(input)
            input.Changed:Connect(function()
                if input.UserInputState==Enum.UserInputState.End then dragging=false end
            end)
        end
    end)
    Input.InputChanged:Connect(function(input)
        if dragging and row.Parent and (input.UserInputType==Enum.UserInputType.MouseMovement
            or input.UserInputType==Enum.UserInputType.Touch) then fromInput(input) end
    end)
    set(getCFG()[key]~=nil and getCFG()[key] or minV)
    return row,set
end

function UI.makeButton(parent,text,color,callback)
    local base=color or T.Card
    local button=UI.mk("TextButton",{Size=UDim2.new(1,0,0,34),
        BackgroundColor3=base,BorderSizePixel=0,AutoButtonColor=false,
        Font=F.Med,Text=text,TextColor3=T.Text,TextSize=13},parent)
    UI.corner(button,6)
    UI.stroke(button,T.StrokeL)
    local baseRole
    for _,role in ipairs({"Accent","AccentD","Card","CardHov","Bad","Blue"}) do
        if base == T[role] then baseRole = role; break end
    end
    button.MouseEnter:Connect(function()
        if not button:GetAttribute("LunarDisabled") then
            tween(button,{BackgroundColor3=T.CardHov})
        end
    end)
    button.MouseLeave:Connect(function()
        tween(button,{BackgroundColor3=baseRole and T[baseRole] or base})
    end)
    button.MouseButton1Click:Connect(function()
        if button:GetAttribute("LunarDisabled") then return end
        local ok,err=pcall(callback)
        if not ok then warn("[Lunar Farm] Button error: "..tostring(err)) end
    end)
    return button
end

function UI.makeLabel(parent,text,color)
    return UI.mk("TextLabel",{BackgroundTransparency=1,
        Size=UDim2.new(1,0,0,20),Font=F.Reg,Text=text or "",
        TextColor3=color or T.TextSub,TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true},parent)
end

return UI
