-- core/game.lua
-- Funcoes de leitura do estado do jogo (mobs, HP, posicao, etc)

local Players    = game:GetService("Players")
local WS         = game:GetService("Workspace")
local LP         = Players.LocalPlayer

local G = {}

function G.getHRP()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildWhichIsA("BasePart")
end

function G.getHum()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end

function G.getLiveFolder()
    return WS:FindFirstChild("LiveNPCs")
end

function G.getMyFighterFolder()
    local pf = WS:FindFirstChild("PlayerFighters")
    if not pf then return nil end
    return pf:FindFirstChild(tostring(LP.UserId))
end

function G.getModelPos(m)
    if not m then return nil end
    local hrp = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")
    if hrp then return hrp.Position end
    local ok, p = pcall(function() return m:GetPivot().Position end)
    return ok and p or nil
end

function G.isAliveModel(m)
    if not (m and m:IsA("Model") and m.Parent) then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")) ~= nil
end

-- Valida se o mob pode ser alvo de ataque (espelha validPointerTarget do GameClient)
function G.isValidMob(m)
    if not (m and m:IsA("Model") and m.Parent) then return false end
    if not m:GetAttribute("IsGameNPC") then return false end
    if m:GetAttribute("Defeated") then return false end
    if m:GetAttribute("RaidInvulnerable") == true then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local myWorld  = tonumber(LP:GetAttribute("CurrentWorld"))
    local mobWorld = tonumber(m:GetAttribute("WorldIndex"))
    if myWorld and mobWorld and myWorld ~= mobWorld then return false end
    return (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")) ~= nil
end

-- Verifica se o modelo esta dentro de LiveNPCs (inclusive subpastas por mundo)
function G.isUnderLiveFolder(m)
    local folder = G.getLiveFolder()
    if not (folder and m) then return false end
    local p = m.Parent
    while p and p ~= folder do p = p.Parent end
    return p == folder
end

-- HP info: retorna hp, maxhp, ratio
local NPCBaseHP = {}
function G.hpInfo(model)
    if not model then return 0, 0, 0 end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return 0, 0, 0 end
    local hp    = math.max(0, hum.Health)
    local maxhp = math.max(0, hum.MaxHealth)
    local ratio = maxhp > 0 and (hp / maxhp) or 0
    return hp, maxhp, ratio
end

-- Lista todos os mobs validos em LiveNPCs (inclui subpastas por mundo)
function G.getMobList()
    local folder = G.getLiveFolder()
    local out = {}
    if not folder then return out end
    local function scan(container)
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Model") then
                if G.isValidMob(child) then table.insert(out, child) end
            elseif child:IsA("Folder") then
                scan(child)
            end
        end
    end
    scan(folder)
    return out
end

-- Lista nomes unicos dos mobs vivos
function G.getMobNames()
    local seen, names = {}, {}
    for _, m in ipairs(G.getMobList()) do
        if not seen[m.Name] then
            seen[m.Name] = true
            table.insert(names, m.Name)
        end
    end
    table.sort(names)
    return names
end

-- Verifica se o mob esta na lista de selecionados (getCFG passado por argumento)
function G.isMobSelected(name, selectedMobs)
    if type(selectedMobs) ~= "table" or #selectedMobs == 0 then return true end
    for _, n in ipairs(selectedMobs) do
        if n == name then return true end
    end
    return false
end

-- Retorna o mob mais proximo que esteja na lista selecionada
function G.getNearestMob(selectedMobs, maxDist)
    local hrp = G.getHRP()
    if not hrp then return nil end
    local best, bestD = nil, math.huge
    maxDist = maxDist or 1200
    for _, m in ipairs(G.getMobList()) do
        if G.isMobSelected(m.Name, selectedMobs) then
            local p = G.getModelPos(m)
            if p then
                local d = (p - hrp.Position).Magnitude
                if d < bestD and d <= maxDist then
                    bestD = d; best = m
                end
            end
        end
    end
    return best, bestD
end

-- Mobs dentro de um raio
function G.getMobsInRange(range, selectedMobs)
    local hrp = G.getHRP()
    if not hrp then return {} end
    local out = {}
    for _, m in ipairs(G.getMobList()) do
        if G.isMobSelected(m.Name, selectedMobs) then
            local p = G.getModelPos(m)
            if p then
                local d = (p - hrp.Position).Magnitude
                if d <= (range or 200) then
                    local hp = G.hpInfo(m)
                    table.insert(out, {model=m, dist=d, hp=hp, name=m.Name})
                end
            end
        end
    end
    table.sort(out, function(a,b) return a.dist < b.dist end)
    return out
end

return G
