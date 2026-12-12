-- Lua / src/modules/passive.lua / executor Roblox / reroll por UID com parada por passiva.
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")

local function init(ctx)
    local cfg = ctx.getCFG
    local remotes = ctx.remotes
    local state = ctx.state
    local passiveConfig, autoLock
    local configSource = RS:FindFirstChild("PassiveConfig")
    local lockSource = RS:FindFirstChild("PassiveAutoLock")
    if configSource then
        local ok, result = pcall(require,configSource)
        if ok then passiveConfig = result end
    end
    if lockSource then
        local ok, result = pcall(require,lockSource)
        if ok then autoLock = result end
    end
    local definitions = passiveConfig and passiveConfig.Definitions or {}
    local validIds = {}
    for _, definition in ipairs(definitions) do validIds[definition.Id] = true end
    local nextRollAt = 0
    local inFlight = false
    state.passiveStatus = "Selecione um brawler e as passivas desejadas"

    local function stop(reason)
        cfg().AutoPassiveEnabled = false
        state.passiveStatus = reason
    end

    local function step()
        local settings = cfg()
        if not settings.AutoPassiveEnabled or inFlight then return end
        if not passiveConfig or not autoLock then
            stop("Configuração de passivas indisponível")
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
            stop("Concluído: " .. (current and current.Name or fighter.PassiveId))
            return
        end
        if fighter.PassiveId and autoLock.Locked(snapshot.PassiveAutoLock, fighter) then
            stop("Parado: passiva atual protegida pelo jogo")
            return
        end
        if not remotes.PassiveReroll then remotes.resolve() end
        if not remotes.PassiveReroll then
            state.passiveStatus = "Aguardando remoto PassiveReroll..."
            return
        end
        if WS:GetServerTimeNow() < nextRollAt then return end

        if settings.AutoPassiveCurrency ~= "Shards"
            and settings.AutoPassiveCurrency ~= "Crystal" then
            stop("Selecione shards ou crystal")
            return
        end
        local shards = settings.AutoPassiveCurrency == "Shards"
        local item, amount = passiveConfig.Payment(fighter, shards)
        if not item or not amount then
            stop("Moeda indisponível para este brawler")
            return
        end
        if type(snapshot.Items) ~= "table" or (tonumber(snapshot.Items[item]) or 0) < amount then
            stop("Parado: saldo insuficiente de " .. item)
            return
        end

        inFlight = true
        state.passiveStatus = "Rodando passiva com " .. (shards and "shards" or "crystal") .. "..."
        local ok, result = pcall(function()
            return remotes.PassiveReroll:InvokeServer(fighter.UID,nil,shards)
        end)
        inFlight = false
        if not state.RUNNING then return end
        if not ok or type(result) ~= "table" then
            stop("Falha ao consultar o servidor: " .. tostring(result))
            return
        end
        if result.Code == "PassiveLocked" then
            stop("Parado: passiva protegida; nenhuma confirmação automática")
            return
        end
        if not result.Ok then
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
            + (tonumber(passiveConfig.RevealHoldSeconds) or 2) + 0.7
        local received = passiveConfig.Get(result.PassiveId)
        state.passiveStatus = "Recebeu: " .. received.Name
        if tostring(cfg().AutoPassiveUID or "") ~= uid or not cfg().AutoPassiveEnabled then
            state.passiveStatus = "Reroll anterior concluído: " .. received.Name
            return
        end
        if wanted[result.PassiveId] then
            stop("Concluído: " .. received.Name)
        elseif autoLock.Locked(snapshot.PassiveAutoLock, fighter) then
            stop("Parado: passiva protegida recebida (" .. received.Name .. ")")
        elseif ctx.snapshot and ctx.snapshot.refresh then
            if not ctx.snapshot.refresh() then
                stop("Snapshot não atualizado; reinicie após conferir o saldo")
            end
        end
    end

    return {step=step,definitions=definitions}
end

return init
