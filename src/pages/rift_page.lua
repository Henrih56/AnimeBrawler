-- pages/rift_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page,"Auto Rift","rbxassetid://6031068430")
    UI.makeToggle(mainBody,"Enabled",        "AutoRiftEnabled",    "",getCFG)
    UI.makeSlider(mainBody,"Attack Range",   "AutoRiftRange",       50,400,10,0,"",getCFG)
    UI.makeSlider(mainBody,"Attack Delay",   "AutoRiftAttackDelay", 0.05,1,0.01,2,"",getCFG)

    local _, statusBody = UI.makeSection(page,"Status","rbxassetid://6031225808")
    local statusLbl = UI.makeLabel(statusBody,"Status: OFF",T.Muted)
    statusLbl.Font=F.Bold

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local s = state.riftStatus or "OFF"
            statusLbl.Text = "Status: "..s
            statusLbl.TextColor3 = s=="ATTACKING" and T.Good or (s=="OFF" and T.Muted or T.Warn)
            task.wait(0.3)
        end
    end)
end

return init
