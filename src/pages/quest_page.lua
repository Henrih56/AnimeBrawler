-- pages/quest_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page,"Auto Quest","rbxassetid://6031225808")
    UI.makeToggle(mainBody,"Ativado",          "AutoQuestEnabled",   "",getCFG)
    UI.makeToggle(mainBody,"Auto-aceitar quests","AutoQuestAutoAccept","Vai ao NPC para pegar nova quest",getCFG)
    UI.makeSlider(mainBody,"Range para NPC",   "AutoQuestRange",      10,300,5,0,"",getCFG)

    local _, statusBody = UI.makeSection(page,"Status","rbxassetid://6031225808")
    local statusLbl = UI.makeLabel(statusBody,"Status: DESATIVADO",T.Muted)
    local targetLbl = UI.makeLabel(statusBody,"Alvo: -",           T.TextSub)
    statusLbl.Font=F.Bold

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local s = state.questStatus or "DESATIVADO"
            statusLbl.Text = "Status: "..s
            statusLbl.TextColor3 = s:find("ATACANDO") and T.Good or (s=="DESATIVADO" and T.Muted or T.Warn)
            targetLbl.Text = "Alvo: "..(state.questTarget or "-")
            task.wait(0.3)
        end
    end)
end

return init
