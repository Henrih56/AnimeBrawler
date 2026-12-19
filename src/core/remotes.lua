-- core/remotes.lua
-- Resolve e expoe todos os RemoteEvent/RemoteFunction do jogo

local RS = game:GetService("ReplicatedStorage")

local R = {
    GameRemotes              = nil,
    Action                   = nil,
    ActionResult             = nil,
    TrialAction              = nil,
    GetSnapshot              = nil,
    CheckFreeAutoClickerGroup= nil,
    StarRequest              = nil,
    StarResult               = nil,
    StarRedeem               = nil,
    RaidAction               = nil,
    RaidResult               = nil,
    RiftAction               = nil,
    RiftResult               = nil,
    CastleAction                = nil,
    PassiveReroll              = nil,
    DemonCraft                 = nil,
    SenseLifeRemotes          = nil,
    SenseLifeDaily            = nil,
    SenseLifeAction           = nil,
}

local function find(parent, name, class)
    if not parent then return nil end
    local obj = parent:FindFirstChild(name)
    if obj and obj:IsA(class) then return obj end
    return nil
end

local function findInRS(name, class)
    for _, d in ipairs(RS:GetDescendants()) do
        if d:IsA(class) and d.Name == name then return d end
    end
    return nil
end

function R.resolve()
    -- Nao re-resolve se ja tiver tudo
    if R.Action and R.TrialAction and R.GetSnapshot and R.CheckFreeAutoClickerGroup
        and R.StarRequest and R.RaidAction and R.RiftAction and R.CastleAction
        and R.PassiveReroll then return end

    -- Localiza GameRemotes
    R.GameRemotes = RS:FindFirstChild("GameRemotes")
    if not R.GameRemotes then
        for _, d in ipairs(RS:GetDescendants()) do
            if d:IsA("Folder") and d.Name == "GameRemotes" then
                R.GameRemotes = d; break
            end
        end
    end

    local gr = R.GameRemotes
    R.Action                    = find(gr,"Action","RemoteEvent")                     or R.Action
    R.ActionResult              = find(gr,"ActionResult","RemoteEvent")               or R.ActionResult
    R.TrialAction               = find(gr,"TrialAction","RemoteEvent")                or R.TrialAction
    R.GetSnapshot               = find(gr,"GetSnapshot","RemoteFunction")             or R.GetSnapshot
    R.CheckFreeAutoClickerGroup = find(gr,"CheckFreeAutoClickerGroup","RemoteFunction") or R.CheckFreeAutoClickerGroup
    R.StarRequest               = find(gr,"StarRequest","RemoteFunction")             or R.StarRequest
    R.StarResult                = find(gr,"StarResult","RemoteEvent")                 or R.StarResult
    R.RaidAction                = find(gr,"RaidAction","RemoteEvent")                 or R.RaidAction
    R.RaidResult                = find(gr,"RaidResult","RemoteEvent")                 or R.RaidResult
    R.RiftAction                = find(gr,"RiftAction","RemoteEvent")                 or R.RiftAction
    R.RiftResult                = find(gr,"RiftResult","RemoteEvent")                 or R.RiftResult
    R.CastleAction              = find(gr,"CastleAction","RemoteEvent")               or R.CastleAction
    R.PassiveReroll             = find(gr,"PassiveReroll","RemoteFunction")            or R.PassiveReroll
    R.DemonCraft                = find(gr,"DemonCraft","RemoteFunction")              or R.DemonCraft

    local sl = RS:FindFirstChild("SenseLifeRemotes")
    if sl and sl:IsA("Folder") then
        R.SenseLifeRemotes = sl
        R.SenseLifeDaily   = find(sl,"DailyMissions","RemoteFunction") or R.SenseLifeDaily
        R.SenseLifeAction  = find(sl,"Action","RemoteEvent")            or R.SenseLifeAction
    end

    -- Fallback: busca em toda a RS
    if not R.Action        then R.Action        = findInRS("Action",    "RemoteEvent")   end
    if not R.ActionResult  then R.ActionResult  = findInRS("ActionResult","RemoteEvent") end
    if not R.TrialAction   then R.TrialAction   = findInRS("TrialAction","RemoteEvent")  end
    if not R.GetSnapshot   then R.GetSnapshot   = findInRS("GetSnapshot","RemoteFunction") end
    if not R.CheckFreeAutoClickerGroup then
        R.CheckFreeAutoClickerGroup = findInRS("CheckFreeAutoClickerGroup","RemoteFunction")
    end
    if not R.PassiveReroll then R.PassiveReroll = findInRS("PassiveReroll","RemoteFunction") end
    if not R.DemonCraft then R.DemonCraft = findInRS("DemonCraft","RemoteFunction") end
    if not R.SenseLifeRemotes then
        for _, d in ipairs(RS:GetDescendants()) do
            if d:IsA("Folder") and d.Name == "SenseLifeRemotes" then
                R.SenseLifeRemotes = d; break
            end
        end
    end
    if R.SenseLifeRemotes then
        if not R.SenseLifeDaily then R.SenseLifeDaily = find(R.SenseLifeRemotes,"DailyMissions","RemoteFunction") end
        if not R.SenseLifeAction then R.SenseLifeAction = find(R.SenseLifeRemotes,"Action","RemoteEvent") end
    end
end

function R.fire(remote, ...)
    if not remote then return false end
    local args = table.pack(...)
    local ok, err = pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end)
    return ok, err
end

function R.invoke(remote, ...)
    if not remote then return nil end
    local args = table.pack(...)
    local ok, res = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
    return ok and res or nil
end

R.resolve()

return R
