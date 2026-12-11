--[[
    test_local.lua
    Script para testar localmente sem subir pro GitHub
    
    USO:
    1. Copie todo o conteúdo de src/ para seu executor
    2. Execute este arquivo
    3. Ele carrega os módulos de um caminho local simulado
]]

-- Simula HttpGet local (lê arquivos da pasta src/)
local localBase = "C:/Users/Administrator/Desktop/AnimeBrawler/src/"

local function mockHttpGet(url)
    -- Extrai o path relativo do URL
    local path = url:match("/src/(.+)$")
    if not path then error("URL inválido: "..url) end
    
    local fullPath = localBase .. path:gsub("/", "\\")
    local file = io.open(fullPath, "r")
    if not file then error("Arquivo não encontrado: "..fullPath) end
    
    local content = file:read("*all")
    file:close()
    return content
end

-- Substitui game:HttpGet temporariamente
local originalHttpGet = game.HttpGet
game.HttpGet = function(self, url, ...)
    if url:find("/src/") then
        return mockHttpGet(url)
    end
    return originalHttpGet(self, url, ...)
end

-- Carrega main.lua
local mainPath = localBase .. "main.lua"
local mainFile = io.open(mainPath, "r")
if not mainFile then error("main.lua não encontrado em: "..mainPath) end

local mainCode = mainFile:read("*all")
mainFile:close()

-- Modifica BASE para o path local
mainCode = mainCode:gsub('local BASE = "https://.-/src/"', 
    'local BASE = "file://'..localBase..'"')

-- Executa
loadstring(mainCode)()

-- Restaura HttpGet original
game.HttpGet = originalHttpGet

print("[Lunar Farm] Carregado localmente de:", localBase)
