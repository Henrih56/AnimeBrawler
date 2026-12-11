-- pages/settings_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local G      = ctx.game
    local T, F   = UI.T, UI.F

    -- Remotes
    local _, remBody = UI.makeSection(page,"Remotes","rbxassetid://6031225808")
    local remotesLbl = UI.makeLabel(remBody,"Carregando...",T.TextSub)
    remotesLbl.TextWrapped=true; remotesLbl.Size=UDim2.new(1,0,0,0); remotesLbl.AutomaticSize=Enum.AutomaticSize.Y
    UI.makeButton(remBody,"Refresh Remotes",T.Card,function()
        R.resolve()
        local lines = {
            "Action: "      ..(R.Action      and R.Action:GetFullName()      or "NAO ENCONTRADO"),
            "TrialAction: " ..(R.TrialAction and R.TrialAction:GetFullName() or "nao encontrado"),
            "GetSnapshot: " ..(R.GetSnapshot and R.GetSnapshot:GetFullName() or "nao encontrado"),
            "StarRequest: " ..(R.StarRequest  and R.StarRequest:GetFullName()  or "nao encontrado"),
            "RaidAction: "  ..(R.RaidAction   and R.RaidAction:GetFullName()   or "nao encontrado"),
            "RiftAction: "  ..(R.RiftAction   and R.RiftAction:GetFullName()   or "nao encontrado"),
            "CastleAction: "..(R.CastleAction  and R.CastleAction:GetFullName()  or "nao encontrado"),
            "CheckFreeAC: " ..(R.CheckFreeAutoClickerGroup and R.CheckFreeAutoClickerGroup:GetFullName() or "nao encontrado"),
        }
        remotesLbl.Text = table.concat(lines, "\n")
    end)

    -- Pastas
    local _, pastaBody = UI.makeSection(page,"Pastas","rbxassetid://6031225808")
    local folderLbl  = UI.makeLabel(pastaBody,"LiveNPCs: -",       T.TextSub)
    local fighterLbl = UI.makeLabel(pastaBody,"PlayerFighters: -", T.TextSub)
    folderLbl.TextWrapped=true;  folderLbl.Size=UDim2.new(1,0,0,0);  folderLbl.AutomaticSize=Enum.AutomaticSize.Y
    fighterLbl.TextWrapped=true; fighterLbl.Size=UDim2.new(1,0,0,0); fighterLbl.AutomaticSize=Enum.AutomaticSize.Y

    -- Acoes Rapidas
    local _, actBody = UI.makeSection(page,"Acoes Rapidas","rbxassetid://6031225819")
    UI.makeButton(actBody,"Equip Best Fighter",T.Card,function()
        farm.equipBest()
    end)
    UI.makeButton(actBody,"Ativar AutoClicker no Servidor",T.Blue,function()
        clicker.forceEnable()
    end)
    UI.makeButton(actBody,"Stop All",Color3.fromRGB(120,30,40),function()
        local cfg = getCFG()
        cfg.Enabled=false; cfg.AutoStarsEnabled=false; cfg.AutoTrialEnabled=false
        cfg.AutoRaidEnabled=false; cfg.AutoRiftEnabled=false
        cfg.AutoCastleEnabled=false; cfg.AutoQuestEnabled=false
        cfg.FighterModeEnabled=false; cfg.AutoFeedEnabled=false
        cfg.AutoClickerEnabled=false; cfg.RapidFireEnabled=false
        state.RUNNING = false
        clicker.disableServer()
    end)
    UI.makeButton(actBody,"Destroy GUI",Color3.fromRGB(180,50,60),function()
        if state.gui and state.gui.Parent then
            state.RUNNING = false
            clicker.disableServer()
            task.wait(0.1)
            state.gui:Destroy()
        end
    end)

    -- Notas
    local _, notasBody = UI.makeSection(page,"Notas","rbxassetid://6031225808")
    local function note(t)
        local l = UI.makeLabel(notasBody,t,T.Muted)
        l.TextWrapped=true; l.Size=UDim2.new(1,0,0,0); l.AutomaticSize=Enum.AutomaticSize.Y
    end
    note("- Script executor client-side. Nao colocar em StarterPlayerScripts.")
    note("- Fighter Mode: fighters atacam mobs no range sem teleportar o player.")
    note("- Insert = minimizar/restaurar UI.")
    note("- Se DPC crashar, desative e use apenas Attack.")

    -- Atualiza pastas e remotes periodicamente
    task.spawn(function()
        while state.RUNNING and page.Parent do
            pcall(function()
                local live = G.getLiveFolder()
                local pf   = G.getMyFighterFolder()
                folderLbl.Text  = "LiveNPCs: "..(live and live:GetFullName() or "NAO ENCONTRADO")
                fighterLbl.Text = "PlayerFighters: "..(pf and pf:GetFullName() or "nao encontrado")
            end)
            task.wait(2)
        end
    end)
end

return init
