-- Lua / src/modules/passive.lua / executor Roblox / reroll por UID com parada por passiva.
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")

local function init(ctx)
    local cfg = ctx.getCFG
    local remotes = ctx.remotes
    local state = ctx.state
    local passiveConfig, autoLock
    local configSource = RS:FindFirstChild("PassiveConfig")
    local lockSource = RS:FindFirstChild("PassiveAutoLock")
    if configSource then
        local ok, result = pcall(require, configSource)
        if ok and type(result) == "table" then passiveConfig = result end
    end
    if lockSource then
        local ok, result = pcall(require, lockSource)
        if ok and type(result) == "table" then autoLock = result end
    end
    local definitions = passiveConfig and passiveConfig.Definitions or {}
    local validIds = {}
    for _, definition in ipairs(definitions) do validIds[definition.Id] = true end
    local nextRollAt = 0
    local inFlight = false
    local originalPosition = nil
    local approachAttempted = false
    state.passiveStatus = "Selecione um brawler e as passivas desejadas"

    -- Valida que passiveConfig tem as funções necessárias
    local function configValid()
        if not passiveConfig then return false, "PassiveConfig indisponível" end
        if type(passiveConfig.Get) ~= "function" then
            return false, "PassiveConfig.Get ausente; aguardando atualização do jogo"
        end
        if type(passiveConfig.Payment) ~= "function" then
            return false, "PassiveConfig.Payment ausente; aguardando atualização do jogo"
        end
        if not autoLock then return false, "PassiveAutoLock indisponível" end
        if type(autoLock.Locked) ~= "function" then
            return false, "PassiveAutoLock.Locked ausente; aguardando atualização do jogo"
        end
        return true
    end

    local function restorePosition()
        state.passiveAtAltar = false
        if originalPosition then
            local root = ctx.game.getHRP()
            if root then pcall(function() root.CFrame = originalPosition end) end
            originalPosition = nil
        end
        approachAttempted = false
    end

    local function stop(reason)
        cfg().AutoPassiveEnabled = false
        state.passiveStatus = reason
        restorePosition()
    end

    local function approachAltar()
        local root = ctx.game.getHRP()
        if not root then return false, "Personagem não está pronto" end
        local altarTag = passiveConfig and passiveConfig.AltarPromptTag
        if not altarTag then return false, "AltarPromptTag não definido no PassiveConfig" end
        local nearest, distance
        for _, tagged in ipairs(CollectionService:GetTagged(altarTag)) do
            local part = tagged
            while part and part ~= WS and not part:IsA("BasePart") do part = part.Parent end
            if part and part:IsA("BasePart") and part:IsDescendantOf(WS) then
                local d = (root.Position - part.Position).Magnitude
                if not distance or d < distance then nearest, distance = part, d end
            end
        end
        if not nearest then return false, "Altar de passivas não localizado neste mundo" end
        state.passiveAtAltar = true
        if distance > (tonumber(passiveConfig.Range) or 16) - 2 then
            originalPosition = originalPosition or root.CFrame
            local position = nearest.Position + Vector3.new(0, 3, 0)
            local moved = pcall(function()
                root.CFrame = CFrame.lookAt(position,
                    Vector3.new(position.X + 1, position.Y, position.Z))
            end)
            if not moved then return false, "Falha ao se aproximar do altar" end
            task.wait(0.25)
            root = ctx.game.getHRP()
            if not (root and nearest.Parent and
                (root.Position - nearest.Position).Magnitude <= (tonumber(passiveConfig.Range) or 16)) then
                return false, "Distância do altar não confirmada"
            end
        end
        return true
    end

    local function step()
        local settings = cfg()
        if not settings.AutoPassiveEnabled then
            if originalPosition or state.passiveAtAltar then restorePosition() end
            return
        end
        if inFlight then return end

        -- Recarrega config se ainda não disponível
        if not passiveConfig or not autoLock then
            local cs = RS:FindFirstChild("PassiveConfig")
            local ls = RS:FindFirstChild("PassiveAutoLock")
            if cs and not passiveConfig then
                local ok, result = pcall(require, cs)
                if ok and type(result) == "table" then
                    passiveConfig = result
                    definitions = passiveConfig.Definitions or {}
                    for _, definition in ipairs(definitions) do
                        validIds[definition.Id] = true
                    end
                end
            end
            if ls and not autoLock then
                local ok, result = pcall(require, ls)
                if ok and type(result) == "table" then autoLock = result end
            end
        end

        local ok, reason = configValid()
        if not ok then
            stop(reason)
            return
        end

        local uid = tostring(settings.AutoPassiveUID or "")
        local wanted = settings.AutoPassiveTargets
        if uid == "" or type(wanted) ~= "table" then
            stop("Selecione um brawler e uma passiva-alvo")
            return
        end
        local hasTarget = false
        for id, selected in pairs(wanted) do
            if selected and validIds[id] then hasTarget = true; break end
        end
        if not hasTarget then
            stop("Selecione ao menos uma passiva-alvo")
            return
        end
        local snapshot = state.cachedSnapshot
        if not snapshot or type(snapshot.Inventory) ~= "table" then
            state.passiveStatus = "Aguardando inventário..."
            return
        end
        local fighter
        for _, item in ipairs(snapshot.Inventory) do
            if tostring(item.UID) == uid then fighter = item; break end
        end
        if not fighter then
            stop("Brawler selecionado não está mais no inventário")
            return
        end
        if fighter.PassiveId and wanted[fighter.PassiveId] == true then
            local current = passiveConfig.Get(fighter.PassiveId)
            stop("Concluído: " .. (current and current.Name or tostring(fighter.PassiveId)))
            return
        end
        if fighter.PassiveId and autoLock.Locked(snapshot.PassiveAutoLock, fighter)
            and not settings.AutoPassiveReplaceProtected then
            stop("Parado: passiva atual protegida pelo jogo")
            return
        end
        if not remotes.PassiveReroll then remotes.resolve() end
        if not remotes.PassiveReroll then
            state.passiveStatus = "Aguardando remoto PassiveReroll..."
            return
        end
        local remaining = nextRollAt - WS:GetServerTimeNow()
        if remaining > 0 then
            state.passiveStatus = string.format("Cooldown do servidor: %.1fs", remaining)
            return
        end

        if settings.AutoPassiveCurrency ~= "Shards"
            and settings.AutoPassiveCurrency ~= "Crystal" then
            stop("Selecione shards ou crystal")
            return
        end
        local selectedCurrency = settings.AutoPassiveCurrency
        local shards = selectedCurrency == "Shards"
        local item, amount = passiveConfig.Payment(fighter, shards)
        if not item or not amount then
            stop("Moeda indisponível para este brawler")
            return
        end
        if type(snapshot.Items) ~= "table" or (tonumber(snapshot.Items[item]) or 0) < amount then
            stop("Parado: saldo insuficiente de " .. tostring(item))
            return
        end

        inFlight = true
        state.passiveStatus = "Rodando passiva com " .. (shards and "shards" or "crystal") .. "..."
        local ok2, result = pcall(function()
            return remotes.PassiveReroll:InvokeServer(fighter.UID, nil, shards)
        end)
        if not state.RUNNING then inFlight = false; return end
        if ok2 and type(result) == "table" and result.Code == "PassiveLocked" then
            if not settings.AutoPassiveReplaceProtected then
                inFlight = false
                stop("Parado: passiva protegida pelo jogo")
                return
            end
            local token = result.ConfirmToken
            if not ((type(token) == "string" and token ~= "") or type(token) == "number") then
                inFlight = false
                stop("Confirmação de passiva protegida indisponível")
                return
            end
            if not cfg().AutoPassiveEnabled or tostring(cfg().AutoPassiveUID or "") ~= uid
                or cfg().AutoPassiveCurrency ~= selectedCurrency then
                inFlight = false
                state.passiveStatus = "Troca cancelada antes da confirmação"
                return
            end
            local currentSnapshot = state.cachedSnapshot
            for _, current in ipairs(currentSnapshot and currentSnapshot.Inventory or {}) do
                if tostring(current.UID) == uid and current.PassiveId
                    and wanted[current.PassiveId] then
                    inFlight = false
                    stop("Concluído: passiva desejada já recebida")
                    return
                end
            end
            state.passiveStatus = "Confirmando troca de passiva protegida..."
            ok2, result = pcall(function()
                return remotes.PassiveReroll:InvokeServer(fighter.UID, token, shards)
            end)
        end
        inFlight = false
        if not state.RUNNING then return end
        if not ok2 or type(result) ~= "table" then
            stop("Falha ao consultar o servidor: " .. tostring(result))
            return
        end
        if result.Code == "PassiveLocked" then
            stop("Servidor não confirmou a troca protegida")
            return
        end
        if not result.Ok then
            local reason2 = (tostring(result.Code or "") .. " " ..
                tostring(result.Message or "")):lower()
            local outOfRange = reason2:find("altar", 1, true) or reason2:find("range", 1, true)
                or reason2:find("distance", 1, true) or reason2:find("far", 1, true)
                or reason2:find("perto", 1, true)
            if outOfRange and not approachAttempted and cfg().AutoPassiveEnabled then
                approachAttempted = true
                state.passiveStatus = "Aproximando do altar de passivas..."
                local reached, msg = approachAltar()
                if reached then
                    nextRollAt = WS:GetServerTimeNow() + 0.3
                    state.passiveStatus = "Altar alcançado; tentando novamente..."
                    return
                end
                stop(msg)
                return
            end
            stop("Parado: " .. tostring(result.Message or result.Code or "reroll recusado"))
            return
        end
        if not validIds[result.PassiveId] then
            stop("Resposta de passiva desconhecida; confira o inventário")
            return
        end
        fighter.PassiveId = result.PassiveId
        state.passiveRollCount = (state.passiveRollCount or 0) + 1
        local nextAt = tonumber(result.NextRerollAt)
        nextRollAt = nextAt or WS:GetServerTimeNow()
            + (tonumber(passiveConfig.RollSeconds) or 4.2)
        local received = passiveConfig.Get(result.PassiveId)
        local receivedName = (received and received.Name) or tostring(result.PassiveId)
        state.passiveStatus = "Recebeu: " .. receivedName
        if tostring(cfg().AutoPassiveUID or "") ~= uid or not cfg().AutoPassiveEnabled then
            state.passiveStatus = "Reroll anterior concluído: " .. receivedName
            return
        end
        if wanted[result.PassiveId] then
            stop("Concluído: " .. receivedName)
        elseif autoLock.Locked(snapshot.PassiveAutoLock, fighter)
            and not cfg().AutoPassiveReplaceProtected then
            stop("Parado: passiva protegida recebida (" .. receivedName .. ")")
        elseif ctx.snapshot and type(ctx.snapshot.refresh) == "function" then
            if not ctx.snapshot.refresh() then
                stop("Snapshot não atualizado; reinicie após conferir o saldo")
            end
        end
    end

    return {
        step        = step,
        definitions = definitions,
        cancel      = function() stop("Parado pelo jogador") end,
    }
end

return init
