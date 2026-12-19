-- modules/demoncraft.lua
-- Demon Craft: craft automatico usando os recipes do proprio jogo

local RS = game:GetService("ReplicatedStorage")

local FALLBACK = {
    MantisTape   = { Fighters = {"Tape Demon","Mantis Demon"}, Material = "PinkTapes", Result = "Mantis & Tape" },
    HeavenPriest = { Fighters = {"Gravity Priest","Josini"}, Material = "GreenKid", Result = "Heaven Priest", ShowIngredients = true },
}

local function init(ctx)
    local getCFG = ctx.getCFG
    local R      = ctx.remotes
    local now    = ctx.now
    local state  = ctx.state

    local recipes = FALLBACK
    local module  = RS:FindFirstChild("DemonCraftRecipes")
    if module and module:IsA("ModuleScript") then
        local ok, result = pcall(require, module)
        if ok and type(result) == "table" then recipes = result end
    end

    local lastAt = 0
    local busy   = false

    local function findPair(inv, recipe)
        local byName = {}
        for _, f in ipairs(inv) do
            if type(f) == "table" and not f.Locked and not f.Starter and not f.Equipped then
                local name = tostring(f.Name or "")
                local key  = name .. (f.Shiny == true and "|shiny" or "|normal")
                byName[key] = byName[key] or {}
                table.insert(byName[key], f)
            end
        end

        local function pairAt(names, suffix)
            for i = 1, #names do
                for j = i + 1, #names do
                    local a = byName[tostring(names[i]) .. suffix]
                    local b = byName[tostring(names[j]) .. suffix]
                    if a and b then return a[1], b[1] end
                end
            end
            return nil, nil
        end

        for _, shiny in ipairs({false, true}) do
            local suffix = shiny and "|shiny" or "|normal"
            if recipe.ShowIngredients then
                local a = byName[tostring(recipe.Fighters[1]) .. suffix]
                local b = byName[tostring(recipe.Fighters[2]) .. suffix]
                if a and b then return a[1], b[1] end
            else
                local a, b = pairAt(recipe.Fighters or {}, suffix)
                if a and b then return a, b end
            end
        end
        return nil, nil
    end

    local function step()
        local cfg = getCFG()
        if not (cfg.AutoDemonCraftEnabled and R.DemonCraft) then return end
        if busy then return end

        local delay = math.max(5, tonumber(cfg.AutoDemonCraftDelay) or 60)
        if (now() - lastAt) < delay then return end
        lastAt = now()

        local key    = tostring(cfg.AutoDemonCraftRecipe or "MantisTape")
        local recipe = recipes[key]
        if type(recipe) ~= "table" or type(recipe.Fighters) ~= "table" then
            state.craftStatus = "UNKNOWN RECIPE: " .. key
            return
        end

        local snap = state.cachedSnapshot
        if type(snap) ~= "table" or type(snap.Inventory) ~= "table" or type(snap.Items) ~= "table" then
            if ctx.snapshot and ctx.snapshot.refresh then
                pcall(function() ctx.snapshot.refresh() end)
            end
            state.craftStatus = "WAITING SNAPSHOT"
            return
        end

        local items = type(snap.Items) == "table" and snap.Items or {}
        if (tonumber(items[recipe.Material]) or 0) <= 0 then
            state.craftStatus = "NO MATERIAL: " .. tostring(recipe.Material)
            return
        end

        local a, b = findPair(snap.Inventory, recipe)
        if not a or not b then
            state.craftStatus = "MISSING: " .. table.concat(recipe.Fighters, " + ")
            return
        end

        busy = true
        state.craftStatus = "CRAFTING..."
        task.spawn(function()
            local ok, result = pcall(function()
                return R.DemonCraft:InvokeServer(tostring(a.UID), tostring(b.UID), key)
            end)
            if ok and type(result) == "table" and result.Ok and result.Fighter then
                state.craftStatus = "CRAFTED: " .. tostring(recipe.Result or key)
                if ctx.snapshot and ctx.snapshot.refresh then
                    pcall(function() ctx.snapshot.refresh() end)
                end
            else
                state.craftStatus = "CRAFT FAILED"
            end
            busy = false
        end)
    end

    return { step = step, recipes = recipes }
end

return init
