--[[
The Paddock's root: a real camp root (BP_CampRoot, the game's own Blueprint) spawned into the Paddock map.
Tested in game: synthesis, depository and rest work at a spawned root; leaving synthesis puts the player back in
front of it.

  * spawned with GameplayStatics BeginDeferredActorSpawnFromClass -> set ID + unlock flag -> FinishSpawningActor, so
    the root's BeginPlay already sees them: own ID "PADDOCK" and `_is_unlock_default` = already watered (a root with
    a real root's ID came up unwatered, and watering it may write a release entry into the save; this one never does)
  * exists only in memory: gone on map change, never saved
  * look: the grass glow ring (`_mesh_03`, SM_GrassGlow_00a), the glow effects (`_area_glow_effect`, `_halo_effect`)
    and the point light (`_point_light`) can be hidden
]]
local M = {}

M.CLASS = "/Game/3D/Map/Common/BP/Plant/BP_CampRoot.BP_CampRoot_C"
M.ID = "PADDOCK"
-- per Paddock world: where the root stands (picked in game by the player: PL_wm000_Farm_After 2026-12-07,
-- PL_wm000_Farm (the early Paddock, before the story change) 2026-12-08)
M.SPOTS = {
    PL_wm000_Farm_After = { x = 3109.36, y = 1143.79, z = 0.149, yaw = 198.67 },
    PL_wm000_Farm = { x = 3070.19, y = 1113.95, z = 0.149, yaw = 155.81 },
}

local function valid(o)
    if o == nil then return false end
    local ok, r = pcall(function() return o:IsValid() end)
    return ok and r == true
end
M.valid = valid

local function fullName(o)
    if not valid(o) then return "None" end
    local ok, n = pcall(function() return o:GetFullName() end)
    return ok and n or "?"
end
M.fullName = fullName

-- the world's name, e.g. "PL_wm000_Farm_After" (never call GetFName on an object that is not valid: native crash)
function M.worldName(pc)
    if not valid(pc) then return nil end
    local okW, w = pcall(function() return pc:GetWorld() end)
    if not (okW and valid(w)) then return nil end
    local ok, n = pcall(function() return w:GetFName():ToString() end)
    return ok and n or nil
end

local function shownWidget(className)
    local ok, all = pcall(FindAllOf, className)
    if not ok or type(all) ~= "table" then return false end
    for _, w in ipairs(all) do
        local okN, name = false, nil
        if valid(w) then okN, name = pcall(function() return w:GetFName():ToString() end) end
        if okN and type(name) == "string" and not name:find("^Default__") then -- class defaults are never shown
            local okV, inVp = pcall(function() return w:IsInViewport() end)
            local okS, vis = pcall(function() return w:IsVisible() end)
            if okV and inVp == true and okS and vis == true then return true end
        end
    end
    return false
end

M.LOADING = { "W_Loading_C", "W_Loading_01_C", "W_Loading_02_C" }

-- Is the field playable? A root spawned while a save is still loading crashed the game natively (0.1.0, 2026-12-07:
-- null read in the root's BeginPlay 1 s after the world appeared). Ready = player pawn + field HUD shown + no
-- loading screen. Returns ready, and a short reason while not.
function M.fieldReady(pc)
    if not valid(pc) then return false, "no player controller" end
    local okP, pawn = pcall(function() return pc.Pawn end)
    if not (okP and valid(pawn)) then return false, "no player pawn" end
    for _, cls in ipairs(M.LOADING) do
        if shownWidget(cls) then return false, "loading screen (" .. cls .. ")" end
    end
    if not shownWidget("W_Field_C") then return false, "field HUD not shown" end
    return true, nil
end

local function rootClass()
    local okF, c = pcall(StaticFindObject, M.CLASS)
    if okF and valid(c) then return c end
    local okL, l = pcall(LoadAsset, M.CLASS) -- not loaded in the Paddock until a root is needed (~ms)
    if okL and valid(l) then return l end
    okF, c = pcall(StaticFindObject, M.CLASS)
    if okF and valid(c) then return c end
    return nil
end

local function quatFromYaw(yawDeg)
    local h = math.rad(yawDeg) / 2
    return { X = 0, Y = 0, Z = math.sin(h), W = math.cos(h) }
end

-- spawns the root at `spot`; `context` is any valid object of the world (the player controller). Returns the actor
-- or nil plus a reason.
function M.spawn(context, spot)
    local cls = rootClass()
    if not cls then return nil, "the root Blueprint could not be loaded (" .. M.CLASS .. ")" end
    local okG, GS = pcall(StaticFindObject, "/Script/Engine.Default__GameplayStatics")
    if not (okG and valid(GS)) then return nil, "GameplayStatics not found" end
    local tr = { Rotation = quatFromYaw(spot.yaw), Translation = { X = spot.x, Y = spot.y, Z = spot.z },
        Scale3D = { X = 1, Y = 1, Z = 1 } }
    -- 1 = AlwaysSpawn (ignore collisions), 1 = scale MultiplyWithRoot
    local okB, a = pcall(function() return GS:BeginDeferredActorSpawnFromClass(context, cls, tr, 1, nil, 1) end)
    if not (okB and valid(a)) then return nil, "deferred spawn failed: " .. tostring(okB and "no actor" or a) end
    local okI, errI = pcall(function() a._arrangement_id = M.ID end)
    local okU, errU = pcall(function() a._is_unlock_default = true end)
    local okF, errF = pcall(function() GS:FinishSpawningActor(a, tr, 1) end)
    if not okF then return nil, "FinishSpawningActor failed: " .. tostring(errF) end
    if not (okI and okU) then
        -- spawned, but without the flags it would be an unwatered root: remove it again
        pcall(function() a:K2_DestroyActor() end)
        return nil, "could not set the root's ID / unlock flag: " .. tostring(errI or errU)
    end
    return a
end

function M.destroy(a)
    if valid(a) then pcall(function() a:K2_DestroyActor() end) end
end

local function hide(comp)
    if not valid(comp) then return false end
    local ok = pcall(function() comp:SetVisibility(false, true) end)
    if not ok then ok = pcall(function() comp:SetHiddenInGame(true, true) end) end
    return ok
end

-- hides the parts the options switched off (showing them again = a new root, see main.lua)
function M.applyLook(a, look)
    if not valid(a) then return end
    if not look.ring then pcall(function() hide(a._mesh_03) end) end
    if not look.effects then
        pcall(function() hide(a._area_glow_effect) end)
        pcall(function() hide(a._halo_effect) end)
    end
    if not look.light then pcall(function() hide(a._point_light) end) end
end

return M
