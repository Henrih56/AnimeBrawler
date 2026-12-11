--[[
    Lunar Farm - Anime Brawlers Simulator
    Carregador principal — execute este arquivo no executor.
    Atualiza automaticamente via GitHub (raw).
]]

local BASE = "https://raw.githubusercontent.com/Henrih56/AnimeBrawler/main/src/"

local function load(path)
    local ok, result = pcall(function()
        return loadstring(game:HttpGet(BASE .. path, true))()
    end)
    if not ok then
        warn("[Lunar Farm] Falha ao carregar " .. path .. ": " .. tostring(result))
        return nil
    end
    return result
end

-- ── 1. Core ──────────────────────────────────────────────────────────
local Config  = load("core/config.lua")   -- getCFG, defs, RUNNING
local Utils   = load("core/utils.lua")    -- fmtNum, now, safeWait
local Remotes = load("core/remotes.lua")  -- R.Action, R.resolve(), etc
local Game    = load("core/game.lua")     -- getMobList, getNearestMob, etc
local UI      = load("core/ui.lua")       -- T, F, makeToggle, makeSlider, etc

if not (Config and Utils and Remotes and Game and UI) then
    warn("[Lunar Farm] Falha ao carregar core. Abortando.")
    return
end

-- Estado compartilhado entre modulos
local state = {
    trialState    = "IDLE",
    trialWaveClear= false,
    trialBtnSent  = false,
    lastTrialAtk  = 0,
    lastTrialClear= 0,
    currentTarget = nil,
    needsFeed     = false,
    invCount      = 0,
    invMax        = 0,
    cachedSnapshot= nil,
    starOpenCount = 0,
    lastOpenedStar= "-",
}

-- Contexto passado para cada modulo
local ctx = {
    getCFG  = Config.getCFG,
    now     = Utils.now,
    game    = Game,
    remotes = Remotes,
    LP      = game:GetService("Players").LocalPlayer,
    state   = state,
}

-- ── 2. Modulos ───────────────────────────────────────────────────────
local farmInit     = load("modules/farm.lua")
local starsInit    = load("modules/stars.lua")
local clickInit    = load("modules/clicker.lua")
local trialInit    = load("modules/trial.lua")
local raidInit     = load("modules/raid.lua")
local riftInit     = load("modules/rift.lua")
local castleInit   = load("modules/castle.lua")
local questInit    = load("modules/quest.lua")
local snapshotInit = load("modules/snapshot.lua")

if not (farmInit and starsInit and clickInit and trialInit) then
    warn("[Lunar Farm] Falha ao carregar modulos principais. Abortando.")
    return
end

local farm     = farmInit(ctx)
local clicker  = clickInit(ctx)
ctx.farm       = farm  -- trial precisa do farm para atacar

local stars    = starsInit(ctx)
local trial    = trialInit(ctx)
local snapshot = snapshotInit and snapshotInit(ctx)

-- Modulos opcionais (eventos)
ctx.raid   = raidInit   and raidInit(ctx)
ctx.rift   = riftInit   and riftInit(ctx)
ctx.castle = castleInit and castleInit(ctx)
ctx.quest  = questInit  and questInit(ctx)

-- Setup snapshot listener
if snapshot then
    snapshot.setup()
    ctx.snapshot = snapshot  -- expoe para pages usarem getFighters, refresh, etc
end

-- ── 3. UI ────────────────────────────────────────────────────────────
ctx.BASE = BASE  -- passa BASE para main_window carregar pages
load("pages/main_window.lua")(ctx, farm, stars, clicker, trial, UI, state)
