-- Lua / src/pages/travel_page.lua / executor Roblox / viagem só para mundos desbloqueados.
local FALLBACK_WORLDS = {
    "Super Island", "Plant Town", "Westwall", "Vacuum World",
    "Fun District", "Tracker Advice", "Ghoul Metropolis", "Noisy City",
    "Giant Kingdom",
}
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local worlds = FALLBACK_WORLDS
    local configModule = RS:FindFirstChild("GameConfig")
    if configModule then
        local ok, config = pcall(require, configModule)
        if ok and type(config) == "table" and type(config.Worlds) == "table" then
            worlds = {}
            for i, world in ipairs(config.Worlds) do
                worlds[i] = tostring(world.Name or FALLBACK_WORLDS[i] or ("World " .. i))
            end
        end
    end
    local portalConfig
    local portalsModule = RS:FindFirstChild("IslandPortals")
    if portalsModule then
        local ok, config = pcall(require, portalsModule)
        if ok and type(config) == "table" then portalConfig = config end
    end

    local _, body = UI.makeSection(page, "Travel")
    local info = UI.makeLabel(body, "Carregando mundos...", UI.T.TextSub)
    local status = UI.makeLabel(body, "", UI.T.TextSub)
    info.Size=UDim2.new(1,0,0,32)
    status.Size=UDim2.new(1,0,0,32)
    local buttons = {}
    local requested, requestedAt

    for worldId, name in ipairs(worlds) do
        local id = worldId
        buttons[id] = UI.makeButton(body, string.format("%d  ·  %s", id, name), UI.T.Card, function()
            local snapshot = state.cachedSnapshot
            local unlocked = snapshot and tonumber(snapshot.World)
            local currentWorld = snapshot and tonumber(snapshot.CurrentWorld)
            if not unlocked or id > unlocked then return end
            if currentWorld == id or requested then return end
            if state.postTrialReturnPending or state.postEventReturnPending
                or state.eventTravelSuspended or ctx.LP:GetAttribute("InTrialLobby") == true
                or ctx.LP:GetAttribute("ActiveTrialId") or ctx.LP:GetAttribute("ActiveRaidId")
                or ctx.LP:GetAttribute("ActiveRiftId") or ctx.LP:GetAttribute("ActiveCastleId") then
                status.Text = "Saia do evento antes de viajar"
                return
            end
            ctx.remotes.resolve()
            if not ctx.remotes.Action then
                status.Text = "Travel indisponível: Action não encontrado"
                return
            end
            local currentIsland = portalConfig and portalConfig.Get(currentWorld)
            local portal = currentIsland and portalConfig.Portal(currentIsland)
            if not (portal and portal:IsA("BasePart") and portal:IsDescendantOf(WS)) then
                status.Text = "Portal do mundo atual não está disponível"
                return
            end
            local root = ctx.game.getHRP()
            if not root then
                status.Text = "Personagem ainda não está pronto"
                return
            end
            state.travelInProgress = true
            requested, requestedAt = id, os.clock()
            status.Text = "Aproximando do portal..."
            local range = portalConfig.OpenDistance or 9
            if (root.Position - portal.Position).Magnitude > range - 1 then
                local target = portal.Position - portal.CFrame.LookVector * 3 + Vector3.new(0,3,0)
                local moved, err = pcall(function()
                    root.CFrame = CFrame.lookAt(target, Vector3.new(portal.Position.X,target.Y,portal.Position.Z))
                end)
                if not moved then
                    status.Text = "Falha ao alcançar portal: " .. tostring(err)
                    requested = nil
                    state.travelInProgress = false
                    return
                end
            end
            task.wait(0.3)
            root = ctx.game.getHRP()
            if not (state.RUNNING and root and portal.Parent
                and (root.Position - portal.Position).Magnitude < range) then
                status.Text = "Não foi possível ficar perto do portal"
                requested = nil
                state.travelInProgress = false
                return
            end
            local ok, err = pcall(function() ctx.remotes.Action:FireServer("Travel", id) end)
            if not ok then
                status.Text = "Falha ao solicitar viagem: " .. tostring(err)
                requested = nil
                state.travelInProgress = false
                return
            end
            requestedAt = os.clock()
            status.Text = "Viagem solicitada: " .. name
        end)
    end

    UI.makeButton(body, "Atualizar mundos", UI.T.Card, function()
        if ctx.snapshot and ctx.snapshot.refresh then
            local ok = ctx.snapshot.refresh()
            status.Text = ok and "Mundos atualizados" or "Snapshot indisponível"
        end
    end)

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local snap = state.cachedSnapshot
            local unlocked = snap and tonumber(snap.World)
            local current = snap and tonumber(snap.CurrentWorld)
            info.Text = unlocked and string.format("Mundo atual: %s  ·  Desbloqueados: %d",
                worlds[current] or tostring(current or "?"), unlocked)
                or "Aguardando dados de mundos..."
            for id, button in ipairs(buttons) do
                UI.setDisabled(button, state.travelInProgress or not unlocked
                    or id > unlocked or id == current)
            end
            if requested and current == requested then
                status.Text = "Chegou em " .. worlds[requested]
                requested = nil
                state.travelInProgress = false
            elseif requested and os.clock() - requestedAt > 10 then
                status.Text = "Viagem não confirmada; aproxime-se do portal e tente novamente"
                requested = nil
                state.travelInProgress = false
            end
            task.wait(0.5)
        end
    end)
end

return init
