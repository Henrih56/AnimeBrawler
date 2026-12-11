-- pages/quest_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page,"Auto Quest","rbxassetid://6031225808")
    UI.makeToggle(mainBody,"Enabled",          "AutoQuestEnabled",   "",getCFG)
    UI.makeToggle(mainBody,"Auto Accept Quests","AutoQuestAutoAccept","Visits the NPC to pick up a new quest",getCFG)
    UI.makeSlider(mainBody,"NPC Range",        "AutoQuestRange",      10,300,5,0,"",getCFG)

    local _, statusBody = UI.makeSection(page,"Status","rbxassetid://6031225808")
    local statusLbl = UI.makeLabel(statusBody,"Status: OFF",T.Muted)
    local targetLbl = UI.makeLabel(statusBody,"Target: -",T.TextSub)
    statusLbl.Font=F.Bold

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local s = state.questStatus or "OFF"
            statusLbl.Text = "Status: "..s
            statusLbl.TextColor3 = s:find("ATTACKING") and T.Good or (s=="OFF" and T.Muted or T.Warn)
            targetLbl.Text = "Target: "..(state.questTarget or "-")
            task.wait(0.3)
        end
    end)
end

return init
