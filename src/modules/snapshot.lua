-- modules/snapshot.lua
-- Rastreia o inventario via SnapshotChanged (sem polling)
-- Estrutura do fighter confirmada no GameClient do jogo:
--   f.UID      (string ou number) -- identificador unico
--   f.Name     (string)           -- nome base do fighter
--   f.Nickname (string|nil)       -- apelido dado pelo jogador
--   f.Rarity   (string)           -- "Common","Rare","Epic","Legendary","Mythical","Secret"
--   f.Level    (number)           -- nivel atual
--   f.Damage   (number)           -- dano
--   f.Equipped (boolean)          -- esta equipado
--   f.Starter  (boolean)          -- fighter inicial (nao pode ser fusionado)
--   f.Locked   (boolean)          -- travado pelo jogador

local RARITY_RANK = {Common=1,Rare=2,Epic=3,Legendary=4,Mythical=5,Secret=6}

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local state  = ctx.state

    local conn = nil

    local function accept(snap)
        if type(snap) ~= "table" then return end
        -- O jogo pode mandar o snapshot inteiro ou apenas um delta
        -- Se tiver Inventory, e uma atualizacao completa
        if type(snap.Inventory) == "table" then
            state.cachedSnapshot = snap
            local inv = snap.Inventory
            local cap = tonumber(snap.Capacity or state.invMax or 0) or 0
            state.invCount = #inv
            if cap > 0 then state.invMax = cap end
            state.invReady = true

            -- Verifica threshold de feed automaticamente
            local cfg = getCFG()
            if cfg.AutoFeedEnabled and state.invMax and state.invMax > 0 then
                local pct = (state.invCount / state.invMax) * 100
                if pct >= (tonumber(cfg.AutoFeedThreshold) or 90) then
                    state.needsFeed = true
                end
            end
        else
            -- Atualiza parcialmente campos conhecidos
            if state.cachedSnapshot == nil then state.cachedSnapshot = {} end
            for k, v in pairs(snap) do
                state.cachedSnapshot[k] = v
            end
        end
    end

    local function setup()
        -- Desconecta anterior
        if conn then pcall(function() conn:Disconnect() end); conn = nil end

        -- Encontra o remote de snapshot
        local gr = game:GetService("ReplicatedStorage"):FindFirstChild("GameRemotes")
        local sc = gr and gr:FindFirstChild("SnapshotChanged")
        if not sc then
            warn("[Snapshot] SnapshotChanged nao encontrado em GameRemotes")
            return false
        end

        conn = sc.OnClientEvent:Connect(accept)

        -- Carrega snapshot inicial
        if R.GetSnapshot then
            task.spawn(function()
                task.wait(1) -- aguarda o jogo inicializar
                local ok, snap = pcall(function() return R.GetSnapshot:InvokeServer() end)
                if ok and snap then accept(snap)
                elseif R.invoke then
                    local snap2 = R.invoke(R.GetSnapshot)
                    if snap2 then accept(snap2) end
                end
            end)
        end
        return true
    end

    -- Forca re-fetch do snapshot (util para o picker ao abrir)
    local function refresh()
        if not R.GetSnapshot then return false end
        local ok, snap = pcall(function() return R.GetSnapshot:InvokeServer() end)
        if ok and snap then accept(snap); return true end
        return false
    end

    -- Nome de exibicao de um fighter (preferencia: Nickname > Name > UID)
    local function displayName(f)
        if type(f) ~= "table" then return "?" end
        local n = (type(f.Nickname)=="string" and f.Nickname~="") and f.Nickname
               or (type(f.Name)=="string" and f.Name~="") and f.Name
               or tostring(f.UID or "?")
        return n
    end

    -- Retorna lista de fighters da mochila formatada para o picker
    -- Exclui Equipped, Starter e Locked por padrao (sao candidatos a feed)
    -- includeAll=true retorna todos (para escolher o alvo do Fuse)
    local function getFighters(includeAll)
        local snap = state.cachedSnapshot
        if type(snap) ~= "table" or type(snap.Inventory) ~= "table" then return {} end
        local out = {}
        for _, f in ipairs(snap.Inventory) do
            local uid = tostring(f.UID or "")
            if uid == "" then continue end
            if not includeAll then
                -- Para o picker de alvo: inclui tudo (mesmo equipados)
                -- Para listar candidatos de feed: exclui starter/equipped/locked
            end
            local lvl = tonumber(f.Level or 1) or 1
            table.insert(out, {
                uid      = uid,
                name     = displayName(f),
                rarity   = tostring(f.Rarity or "Common"),
                level    = lvl,
                equipped = f.Equipped == true,
                starter  = f.Starter  == true,
                locked   = f.Locked   == true,
                display  = string.format("[%s] %s  Lv%d", f.Rarity or "?", displayName(f), lvl),
            })
        end
        -- Ordena: raridade desc, depois nivel desc, depois nome
        table.sort(out, function(a, b)
            local ra = RARITY_RANK[a.rarity] or 0
            local rb = RARITY_RANK[b.rarity] or 0
            if ra ~= rb then return ra > rb end
            if a.level ~= b.level then return a.level > b.level end
            return a.name < b.name
        end)
        return out
    end

    -- Conta quantos fighters sao candidatos ao feed (nao equipados, nao starter, nao locked, abaixo da raridade minima)
    local function getFeedCandidates(targetUID, keepRarityStr)
        local snap = state.cachedSnapshot
        if type(snap) ~= "table" or type(snap.Inventory) ~= "table" then return {} end
        local keepRank = RARITY_RANK[keepRarityStr or "Legendary"] or 4
        local out = {}
        for _, f in ipairs(snap.Inventory) do
            local uid = tostring(f.UID or "")
            if uid == "" or uid == tostring(targetUID or "") then continue end
            if f.Starter or f.Equipped or f.Locked then continue end
            local rank = RARITY_RANK[tostring(f.Rarity or "Common")] or 1
            if rank < keepRank then
                table.insert(out, uid)
            end
        end
        return out
    end

    return {
        setup            = setup,
        refresh          = refresh,
        accept           = accept,
        getFighters      = getFighters,
        getFeedCandidates= getFeedCandidates,
        displayName      = displayName,
    }
end

return init
