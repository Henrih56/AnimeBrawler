-- core/ui.lua
-- Tema, fontes, helpers de criacao de widgets reutilizaveis

local TweenService = game:GetService("TweenService")
local UIS          = game:GetService("UserInputService")

local UI = {}

-- ── Tema ────────────────────────────────────────────────────────────
UI.T = {
    Bg      = Color3.fromRGB(10,  10,  13),
    Sidebar = Color3.fromRGB(14,  14,  18),
    Panel   = Color3.fromRGB(18,  18,  22),
    Card    = Color3.fromRGB(24,  24,  30),
    CardHov = Color3.fromRGB(32,  32,  40),
    Stroke  = Color3.fromRGB(55,  55,  70),
    StrokeL = Color3.fromRGB(38,  38,  50),
    Accent  = Color3.fromRGB(130, 100, 255),
    AccentB = Color3.fromRGB(80,  140, 255),
    AccentD = Color3.fromRGB(90,  70,  180),
    Text    = Color3.fromRGB(235, 235, 245),
    TextSub = Color3.fromRGB(145, 145, 165),
    Muted   = Color3.fromRGB(85,  85,  105),
    Good    = Color3.fromRGB(80,  220, 140),
    Warn    = Color3.fromRGB(255, 190, 70),
    Bad     = Color3.fromRGB(255, 75,  100),
    Blue    = Color3.fromRGB(80,  155, 255),
    Gold    = Color3.fromRGB(255, 210, 60),
    White   = Color3.fromRGB(255, 255, 255),
    TogOn   = Color3.fromRGB(130, 100, 255),
    TogOff  = Color3.fromRGB(38,  38,  50),
}

-- ── Fontes ──────────────────────────────────────────────────────────
UI.F = {
    Title = Enum.Font.GothamBlack,
    Bold  = Enum.Font.GothamBold,
    Semi  = Enum.Font.GothamSemibold,
    Med   = Enum.Font.GothamMedium,
    Reg   = Enum.Font.Gotham,
    Mono  = Enum.Font.RobotoMono,
}

-- ── Icones (identificadores internos, sem dependencia de imagens externas) ──
UI.ICO = {
    farm="AF", targets="TG", stars="ST", trial="TR", raid="RD",
    rift="RF", castle="CS", quest="QS", settings="SET",
}

-- ── Primitivos ──────────────────────────────────────────────────────
function UI.mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do pcall(function() o[k] = v end) end
    if parent then o.Parent = parent end
    return o
end

function UI.corner(parent, r)
    return UI.mk("UICorner", {CornerRadius = UDim.new(0, r or 6)}, parent)
end

function UI.stroke(parent, color, trans, thick)
    return UI.mk("UIStroke", {Color=color, Transparency=trans or 0.4, Thickness=thick or 1}, parent)
end

function UI.padding(parent, a, b, c, d)
    return UI.mk("UIPadding", {
        PaddingTop    = UDim.new(0, a or 0),
        PaddingBottom = UDim.new(0, b or a or 0),
        PaddingLeft   = UDim.new(0, c or a or 0),
        PaddingRight  = UDim.new(0, d or c or a or 0),
    }, parent)
end

-- ── Widgets ─────────────────────────────────────────────────────────
local T, F = UI.T, UI.F

function UI.makeIcon(parent, imageId, fallback, size, color)
    return UI.mk("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,1,0),
        Font=F.Bold, Text=type(imageId)=="string" and not imageId:find("rbxassetid://",1,true)
            and imageId or fallback, TextColor3=color or T.TextSub,
        TextSize=math.min(size, 11), TextXAlignment=Enum.TextXAlignment.Center,
        TextYAlignment=Enum.TextYAlignment.Center,
    }, parent)
end

function UI.makeCard(parent)
    local c = UI.mk("Frame", {
        BackgroundColor3 = T.Card, BorderSizePixel = 0,
        Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
    }, parent)
    UI.corner(c, 8)
    return c
end

-- Section colapsavel. Retorna (grp, body)
function UI.makeSection(parent, titleText, iconId)
    local collapsed = false
    local grp = UI.mk("Frame", {
        BackgroundTransparency=1, BorderSizePixel=0,
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
    }, parent)
    UI.mk("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, grp)

    local hdr = UI.mk("TextButton", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,20),
        Text="", AutoButtonColor=false, LayoutOrder=0,
    }, grp)

    local xOff = 0
    if iconId then
        local iconHolder = UI.mk("Frame", {BackgroundTransparency=1,
            Size=UDim2.new(0,12,0,12), Position=UDim2.new(0,0,0.5,-6)}, hdr)
        UI.makeIcon(iconHolder, titleText:sub(1,1):upper(), "", 12, T.Accent)
        xOff = 16
    end
    UI.mk("TextLabel", {
        BackgroundTransparency=1,
        Position=UDim2.new(0,xOff,0,0), Size=UDim2.new(1,-xOff-20,1,0),
        Font=F.Bold, Text=titleText:upper(),
        TextColor3=T.TextSub, TextSize=9,
        TextXAlignment=Enum.TextXAlignment.Left,
    }, hdr)
    local arrow = UI.mk("TextLabel", {
        BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,0,0.5,0),
        Size=UDim2.new(0,16,0,16),
        Font=F.Bold, Text="v", TextColor3=T.Muted, TextSize=9,
        TextXAlignment=Enum.TextXAlignment.Center,
    }, hdr)

    local line = UI.mk("Frame", {BackgroundColor3=T.Accent, BorderSizePixel=0,
        Size=UDim2.new(1,0,0,1), LayoutOrder=1}, grp)
    local lg = Instance.new("UIGradient")
    lg.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   T.Accent),
        ColorSequenceKeypoint.new(0.4, T.AccentB),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(18,18,22)),
    })
    lg.Parent = line

    local body = UI.mk("Frame", {
        BackgroundTransparency=1, BorderSizePixel=0,
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
        LayoutOrder=2,
    }, grp)
    UI.mk("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, body)

    local function setCollapsed(v)
        collapsed = v
        body.Visible = not v
        line.Visible = not v
        arrow.Text   = v and ">" or "v"
        TweenService:Create(arrow, TweenInfo.new(0.12), {
            TextColor3 = v and T.Accent or T.Muted,
        }):Play()
    end
    hdr.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            setCollapsed(not collapsed)
        end
    end)
    hdr.MouseEnter:Connect(function() arrow.TextColor3 = T.Text end)
    hdr.MouseLeave:Connect(function() arrow.TextColor3 = collapsed and T.Accent or T.Muted end)

    return grp, body
end

-- Toggle — card inteiro clicavel
function UI.makeToggle(parent, labelText, cfgKey, descText, getCFG)
    local card = UI.mk("Frame", {
        BackgroundColor3=T.Card, BorderSizePixel=0,
        Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y,
    }, parent)
    UI.corner(card, 8)
    UI.padding(card, 11, 11, 14, 14)
    UI.mk("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, Padding=UDim.new(0,3)}, card)

    local row = UI.mk("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,22)}, card)
    UI.mk("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(1,-52,1,0),
        Font=F.Semi, Text=labelText, TextColor3=T.Text, TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left}, row)

    local pill = UI.mk("Frame", {
        AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,0,0.5,0),
        Size=UDim2.new(0,42,0,22),
        BackgroundColor3=getCFG()[cfgKey] and T.TogOn or T.TogOff,
        BorderSizePixel=0,
    }, row)
    UI.corner(pill, 11)
    local knob = UI.mk("Frame", {
        Size=UDim2.new(0,16,0,16), AnchorPoint=Vector2.new(0,0.5),
        Position=getCFG()[cfgKey] and UDim2.new(1,-19,0.5,0) or UDim2.new(0,3,0.5,0),
        BackgroundColor3=getCFG()[cfgKey] and T.White or T.TextSub,
        BorderSizePixel=0,
    }, pill)
    UI.corner(knob, 8)

    local function refresh()
        local on = getCFG()[cfgKey] and true or false
        TweenService:Create(pill, TweenInfo.new(0.13), {BackgroundColor3=on and T.TogOn or T.TogOff}):Play()
        TweenService:Create(knob, TweenInfo.new(0.13), {
            Position=on and UDim2.new(1,-19,0.5,0) or UDim2.new(0,3,0.5,0),
            BackgroundColor3=on and T.White or T.TextSub,
        }):Play()
        card.BackgroundColor3 = T.Card
    end
    card.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            local cfg = getCFG(); cfg[cfgKey] = not cfg[cfgKey]; refresh()
        end
    end)
    card.MouseEnter:Connect(function() card.BackgroundColor3 = T.CardHov end)
    card.MouseLeave:Connect(function() card.BackgroundColor3 = T.Card   end)
    refresh()

    if descText and descText ~= "" then
        UI.mk("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,14),
            Font=F.Reg, Text=descText, TextColor3=T.Muted, TextSize=11,
            TextXAlignment=Enum.TextXAlignment.Left}, card)
    end
    return card
end

-- Slider
function UI.makeSlider(parent, labelText, cfgKey, minV, maxV, step, decimals, descText, getCFG)
    local card = UI.makeCard(parent)
    UI.padding(card, 11, 13, 14, 14)
    UI.mk("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, Padding=UDim.new(0,7)}, card)

    local topRow = UI.mk("Frame", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,18)}, card)
    UI.mk("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(0.65,0,1,0),
        Font=F.Semi, Text=labelText, TextColor3=T.Text, TextSize=13,
        TextXAlignment=Enum.TextXAlignment.Left}, topRow)
    local valLbl = UI.mk("TextLabel", {
        BackgroundTransparency=1,
        AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,0,0,0),
        Size=UDim2.new(0.35,0,1,0),
        Font=F.Mono, Text="", TextColor3=T.Accent, TextSize=11,
        TextXAlignment=Enum.TextXAlignment.Right}, topRow)

    local track = UI.mk("Frame", {BackgroundColor3=Color3.fromRGB(36,36,44),
        BorderSizePixel=0, Size=UDim2.new(1,0,0,4)}, card)
    UI.corner(track, 2)
    local fill  = UI.mk("Frame", {Size=UDim2.new(0,0,1,0), BackgroundColor3=T.Accent, BorderSizePixel=0}, track)
    UI.corner(fill, 2)
    local thumb = UI.mk("Frame", {Size=UDim2.new(0,12,0,12), AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(0,0,0.5,0), BackgroundColor3=T.Accent, BorderSizePixel=0, ZIndex=2}, track)
    UI.corner(thumb, 6)

    local function fmt(v)
        if decimals and decimals > 0 then return string.format("%."..decimals.."f", v) end
        return tostring(math.floor(v+0.5))
    end
    local function setVal(v)
        v = math.clamp(tonumber(v) or minV, minV, maxV)
        if step and step > 0 then v = math.clamp(math.floor((v/step)+0.5)*step, minV, maxV) end
        getCFG()[cfgKey] = v
        valLbl.Text = fmt(v)
        local a = (maxV==minV) and 0 or ((v-minV)/(maxV-minV))
        fill.Size = UDim2.new(a, 0, 1, 0)
        thumb.Position = UDim2.new(a, 0, 0.5, 0)
    end

    local dragging = false
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setVal(minV + (maxV-minV)*math.clamp((inp.Position.X-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1))
        end
    end)
    track.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1
        or inp.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    UIS.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement
        or inp.UserInputType == Enum.UserInputType.Touch) then
            setVal(minV + (maxV-minV)*math.clamp((inp.Position.X-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1))
        end
    end)

    if descText and descText ~= "" then
        UI.mk("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,13),
            Font=F.Reg, Text=descText, TextColor3=T.TextSub, TextSize=11,
            TextXAlignment=Enum.TextXAlignment.Left}, card)
    end
    setVal(getCFG()[cfgKey] ~= nil and getCFG()[cfgKey] or minV)
    return card, setVal
end

-- Botao simples
function UI.makeButton(parent, text, color, cb)
    local bg = color or Color3.fromRGB(28,28,36)
    local b = UI.mk("TextButton", {
        Size=UDim2.new(1,0,0,32), BackgroundColor3=bg,
        Text=text, TextColor3=T.Text, Font=F.Semi, TextSize=12,
        AutoButtonColor=false,
    }, parent)
    UI.corner(b, 7)
    UI.mk("UIStroke", {Color=T.StrokeL, Transparency=0, Thickness=1}, b)
    b.MouseEnter:Connect(function()
        b.BackgroundColor3 = Color3.new(math.min(1,bg.R+0.08),math.min(1,bg.G+0.08),math.min(1,bg.B+0.08))
    end)
    b.MouseLeave:Connect(function() b.BackgroundColor3 = bg end)
    b.MouseButton1Click:Connect(function() pcall(cb) end)
    return b
end

-- Label de status
function UI.makeLabel(parent, txt, color)
    return UI.mk("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,0,16),
        Font=F.Reg, Text=txt or "", TextColor3=color or T.TextSub,
        TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true,
    }, parent)
end

return UI
