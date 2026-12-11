-- pages/raid_page.lua
local function init(page, ctx, farm, stars, clicker, trial, UI, state)
    local getCFG = ctx.getCFG
    local T, F   = UI.T, UI.F

    local _, mainBody = UI.makeSection(page,"Auto Raid","rbxassetid://6031068416")
    UI.makeToggle(mainBody,"Enabled",        "AutoRaidEnabled",    "",getCFG)
    UI.makeSlider(mainBody,"Attack Range",   "AutoRaidRange",       50,400,10,0,"",getCFG)
    UI.makeSlider(mainBody,"Attack Delay",   "AutoRaidAttackDelay", 0.05,1,0.01,2,"",getCFG)

    local _, statusBody = UI.makeSection(page,"Status","rbxassetid://6031225808")
    local statusLbl = UI.makeLabel(statusBody,"Status: OFF",T.Muted)
    statusLbl.Font=F.Bold

    task.spawn(function()
        while state.RUNNING and page.Parent do
            local s = state.raidStatus or "OFF"
            statusLbl.Text = "Status: "..s
            statusLbl.TextColor3 = s=="ATTACKING" and T.Good or (s=="OFF" and T.Muted or T.Warn)
            task.wait(0.3)
        end
    end)
end

return init
