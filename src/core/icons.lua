-- Lua / src/core/icons.lua / executor Roblox / ícones vetoriais locais sem asset IDs.
local Icons = {}

local paths = {
    moon = {{3,2,2,7},{2,7,5,12},{5,12,11,13},{11,13,14,10},{14,10,10,10},{10,10,7,7},{7,7,7,3},{7,3,3,2}},
    farm = {{8,2,8,14},{2,8,14,8},{4,4,12,12},{12,4,4,12}},
    targets = {{2,5,2,2},{2,2,5,2},{11,2,14,2},{14,2,14,5},{2,11,2,14},{2,14,5,14},{11,14,14,14},{14,14,14,11},{6,8,10,8},{8,6,8,10}},
    stars = {{8,1,10,6},{10,6,15,6},{15,6,11,9},{11,9,12,14},{12,14,8,11},{8,11,4,14},{4,14,5,9},{5,9,1,6},{1,6,6,6},{6,6,8,1}},
    trial = {{3,13,12,4},{3,11,5,13},{10,3,12,5},{5,3,12,10},{3,5,5,3},{10,12,12,10}},
    raid = {{8,1,14,4},{14,4,13,10},{13,10,8,15},{8,15,3,10},{3,10,2,4},{2,4,8,1}},
    rift = {{8,2,12,4},{12,4,14,8},{14,8,12,12},{12,12,8,14},{8,14,4,12},{4,12,2,8},{2,8,4,4},{4,4,8,2},{8,5,10,6},{10,6,11,8},{11,8,9,10},{9,10,6,9}},
    castle = {{2,14,2,5},{2,5,4,5},{4,5,4,2},{4,2,6,2},{6,2,6,5},{6,5,10,5},{10,5,10,2},{10,2,12,2},{12,2,12,5},{12,5,14,5},{14,5,14,14},{2,14,14,14},{6,14,6,10},{6,10,10,10},{10,10,10,14}},
    quest = {{4,2,12,2},{12,2,12,13},{12,13,4,13},{4,13,4,2},{6,5,10,5},{6,8,10,8},{6,11,9,11}},
    settings = {{8,1,8,4},{8,12,8,15},{1,8,4,8},{12,8,15,8},{3,3,5,5},{11,11,13,13},{13,3,11,5},{5,11,3,13}},
    search = {{11,11,15,15},{2,7,3,4},{3,4,6,2},{6,2,9,2},{9,2,12,5},{12,5,12,9},{12,9,9,12},{9,12,5,12},{5,12,2,9},{2,9,2,7}},
    collapse = {{11,3,5,8},{5,8,11,13}},
    expand = {{5,3,11,8},{11,8,5,13}},
    palette = {{8,2,12,3},{12,3,14,6},{14,6,13,9},{13,9,10,10},{10,10,8,14},{8,14,4,12},{4,12,2,8},{2,8,4,4},{4,4,8,2}},
    bolt = {{8,1,3,9},{3,9,8,9},{8,9,7,15},{7,15,13,6},{13,6,8,6},{8,6,8,1}},
    power = {{8,2,8,9},{4,4,2,7},{2,7,3,11},{3,11,6,14},{6,14,10,14},{10,14,13,11},{13,11,14,7},{14,7,12,4}},
    travel = {{2,9,6,4},{6,4,10,7},{10,7,14,2},{14,2,13,11},{13,11,9,14},{9,14,5,12},{5,12,2,9}},
    passive = {{8,1,9,5},{9,5,14,7},{14,7,10,10},{10,10,8,15},{8,15,6,10},{6,10,2,7},{2,7,7,5},{7,5,8,1}},
}

local function segment(parent, line, color)
    local x1,y1,x2,y2 = table.unpack(line)
    local dx,dy = x2-x1,y2-y1
    local length = math.sqrt(dx*dx+dy*dy)
    local part = Instance.new("Frame")
    part.Name = "Stroke"
    part.AnchorPoint = Vector2.new(0.5,0.5)
    part.Position = UDim2.fromOffset((x1+x2)/2,(y1+y2)/2)
    part.Size = UDim2.fromOffset(length,1.5)
    part.Rotation = math.deg(math.atan2(dy,dx))
    part.BackgroundColor3 = color
    part.BorderSizePixel = 0
    part.Parent = parent
end

function Icons.create(parent, name, color, size)
    local holder = Instance.new("Frame")
    holder.Name = "Icon_"..name
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(size or 16,size or 16)
    holder.Parent = parent
    for _,line in ipairs(paths[name] or paths.targets) do
        segment(holder,line,color)
    end
    return holder
end

function Icons.setColor(holder, color, animate)
    for _,part in ipairs(holder:GetChildren()) do
        if animate then animate(part,{BackgroundColor3=color},0.15)
        else part.BackgroundColor3=color end
    end
end

return Icons
