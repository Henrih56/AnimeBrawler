-- core/utils.lua
-- Utilitarios puros sem dependencia de estado do jogo

local Utils = {}

function Utils.now()
    return os.clock()
end

function Utils.fmtNum(n)
    n = tonumber(n) or 0
    local a = math.abs(n)
    local sign = n < 0 and "-" or ""
    local function f(v, suf)
        local s = string.format("%.1f", v)
        s = s:gsub("%.0$", "")
        return sign .. s .. suf
    end
    if a >= 1e15 then return f(a/1e15, "Qa") end
    if a >= 1e12 then return f(a/1e12, "T")  end
    if a >= 1e9  then return f(a/1e9,  "B")  end
    if a >= 1e6  then return f(a/1e6,  "M")  end
    if a >= 1e3  then return f(a/1e3,  "K")  end
    return sign .. tostring(math.floor(a))
end

function Utils.safeWait(parent, name, t)
    if not parent then return nil end
    local obj = parent:FindFirstChild(name)
    if obj then return obj end
    local ok, res = pcall(function() return parent:WaitForChild(name, t or 5) end)
    if ok then return res end
    return parent:FindFirstChild(name)
end

return Utils
