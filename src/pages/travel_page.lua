-- Lua / src/pages/travel_page.lua / executor Roblox / viagem só para mundos desbloqueados.
local FALLBACK_WORLDS = {
    "Super Island", "Plant Town", "Westwall", "Vacuum World",
    "Fun District", "Tracker Advice", "Ghoul Metropolis", "Noisy City",
}

local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local worlds = FALLBACK_WORLDS
    local configModule = game:GetService("ReplicatedStorage"):FindFirstChild("GameConfig")
    if configModule then
        local ok, config = pcall(require, configModule)
        if ok and type(config) == "table" and type(config.Worlds) == "table" then
            worlds = {}
            for i, world in ipairs(config.Worlds) do
                worlds[i] = tostring(world.Name or FALLBACK_WORLDS[i] or ("World " .. i))
            end
        end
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
            if not unlocked or id > unlocked then return end
            if tonumber(snapshot.CurrentWorld) == id then return end
            if requested and os.clock() - requestedAt < 2 then return end
            ctx.remotes.resolve()
            if not ctx.remotes.Action then
                status.Text = "Travel indisponível: Action não encontrado"
                return
            end
            local ok, err = pcall(function() ctx.remotes.Action:FireServer("Travel", id) end)
            if not ok then
                status.Text = "Falha ao solicitar viagem: " .. tostring(err)
                return
            end
            requested, requestedAt = id, os.clock()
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
                UI.setDisabled(button, not unlocked or id > unlocked or id == current)
            end
            if requested and current == requested then
                status.Text = "Chegou em " .. worlds[requested]
                requested = nil
            elseif requested and os.clock() - requestedAt > 10 then
                status.Text = "Viagem não confirmada; verifique se o mundo está desbloqueado"
                requested = nil
            end
            task.wait(0.5)
        end
    end)
end

return init
