-- pages/castle_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page,"Auto Castle","rbxassetid://6031068418")
    UI.makeToggle(mainBody,"Ativado",          "AutoCastleEnabled",    "",getCFG)
    UI.makeToggle(mainBody,"Auto-escolher carta","AutoCastleAutoChoose","Escolhe a primeira carta disponivel",getCFG)
    UI.makeSlider(mainBody,"Range de ataque",  "AutoCastleRange",       50,400,10,0,"",getCFG)
    UI.makeSlider(mainBody,"Delay de ataque",  "AutoCastleAttackDelay", 0.05,1,0.01,2,"",getCFG)

    local _, statusBody = UI.makeSection(page,"Status","rbxassetid://6031068418")
    local statusLbl = UI.makeLabel(statusBody,"Status: DESATIVADO",T.Muted)
    local waveLbl   = UI.makeLabel(statusBody,"Wave: -",           T.TextSub)
    local phaseLbl  = UI.makeLabel(statusBody,"Fase: -",           T.TextSub)
    statusLbl.Font=F.Bold

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local s = state.castleStatus or "DESATIVADO"
            statusLbl.Text = "Status: "..s
            statusLbl.TextColor3 = s=="ATACANDO" and T.Good or (s=="DESATIVADO" and T.Muted or T.Warn)
            waveLbl.Text  = "Wave: "  .. tostring(state.castleWave  or "-")
            phaseLbl.Text = "Fase: "  .. tostring(state.castlePhase or "-")
            task.wait(0.3)
        end
    end)
end

return init
