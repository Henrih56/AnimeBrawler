--[[
    Lunar Farm - Anime Brawlers Simulator
    Carregador principal — execute este arquivo no executor.
    Atualiza automaticamente via GitHub (raw).
]]

local BASE = "https://raw.githubusercontent.com/Henrih56/AnimeBrawler/main/src/"

local function load(path)
    local ok, result = pcall(function()
        local source = game:HttpGet(BASE .. path, true)
        local chunk, compileError = loadstring(source, "Lunar Farm/" .. path)
        if not chunk then error(compileError, 0) end
        return chunk()
    end)
    if not ok then
        warn("[Lunar Farm] Failed to load " .. path .. ": " .. tostring(result))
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
local Icons   = load("core/icons.lua")    -- ícones vetoriais compartilhados

if not (Config and Utils and Remotes and Game and UI and Icons) then
    warn("[Lunar Farm] Failed to load core. Aborting.")
    return
end
UI.Icons = Icons

-- Estado compartilhado entre modulos
local state = {
    RUNNING       = true,
    trialState    = "IDLE",
    trialWaveClear= false,
    trialBtnSent  = false,
    lastTrialAtk  = 0,
    lastTrialClear= 0,
    currentTarget = nil,
    needsFeed     = false,
    redeemStatus  = "-",
    senseStatus   = "-",
    craftStatus   = "-",
    invCount      = 0,
    invMax        = 0,
    cachedSnapshot= nil,
    starOpenCount = 0,
    lastOpenedStar= "-",
    postTrialReturnPending = false,
    postEventReturnPending = false,
}

-- Contexto passado para cada modulo
local ctx = {
    getCFG  = Config.getCFG,
    saveUI  = Config.saveUI,
    maxWorld = Config.MAX_WORLD,
    feedRarities = Config.FEED_RARITIES,
    getFeedSet   = Config.getFeedSet,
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
local passiveInit  = load("modules/passive.lua")
local redeemInit   = load("modules/redeem.lua")
local senseInit    = load("modules/senselife.lua")
local craftInit    = load("modules/demoncraft.lua")

if type(farmInit) ~= "function" or type(starsInit) ~= "function"
    or type(clickInit) ~= "function" or type(trialInit) ~= "function" then
    warn("[Lunar Farm] Failed to load required modules. Aborting.")
    return
end

local farm     = farmInit(ctx)
local clicker  = clickInit(ctx)
ctx.farm       = farm  -- trial precisa do farm para atacar

local stars    = starsInit(ctx)
local trial    = trialInit(ctx)
local snapshot = type(snapshotInit) == "function" and snapshotInit(ctx)

-- Modulos opcionais (eventos)
ctx.raid   = type(raidInit) == "function" and raidInit(ctx)
ctx.rift   = type(riftInit) == "function" and riftInit(ctx)
ctx.castle = type(castleInit) == "function" and castleInit(ctx)
ctx.quest  = type(questInit) == "function" and questInit(ctx)
ctx.passive = type(passiveInit) == "function" and passiveInit(ctx)
ctx.redeem  = type(redeemInit) == "function" and redeemInit(ctx)
ctx.sense   = type(senseInit) == "function" and senseInit(ctx)
ctx.craft   = type(craftInit) == "function" and craftInit(ctx)

-- Setup snapshot listener
if snapshot then
    snapshot.setup()
    ctx.snapshot = snapshot  -- expoe para pages usarem getFighters, refresh, etc
end

-- ── 3. UI ────────────────────────────────────────────────────────────
ctx.BASE = BASE  -- passa BASE para main_window carregar pages
local mainWindowInit = load("pages/main_window.lua")
if type(mainWindowInit) ~= "function" then
    warn("[Lunar Farm] Main window unavailable. Aborting.")
    return
end
mainWindowInit(ctx, farm, stars, clicker, trial, UI, state)
