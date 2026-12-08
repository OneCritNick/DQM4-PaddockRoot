--[[
Paddock Root: a root in the Paddock, so synthesis (and the depository and resting) work there like at any root.
The root is the game's own camp root, spawned while the Paddock map is loaded; it is never saved.
Needs Mod Hub (options in the Mod Hub menu, default key F4).

  pr/root.lua   spawning, the spot per Paddock map, hiding glow / light
]]

for _, dir in ipairs({ "ue4ss/Mods/PaddockRoot/Scripts/", "Mods/PaddockRoot/Scripts/",
    "ue4ss/Mods/ModHub/Scripts/", "Mods/ModHub/Scripts/" }) do -- relative: Lua can't open the full-width "４" path
    package.path = dir .. "?.lua;" .. package.path
end

local VERSION = "1.0.0"
local function log(f, ...) print(string.format("[PaddockRoot] " .. f .. "\n", ...)) end

local okHub, hub = pcall(require, "modhub.client")
if not okHub then
    log("v%s: Mod Hub is not installed. Paddock Root needs it (its options are in the Mod Hub menu): no root.", VERSION)
    return
end

local root = require("pr.root")

local LOOK = { "ring", "effects", "light" }

hub.register{
    protocol = 1, id = "PaddockRoot", name = "Paddock Root", version = VERSION,
    description = "A root in the Paddock: synthesis, depository and rest there.",
    tabs = { "Root" },
    options = {
        { id = "ring", tab = "Root", label = "Grass glow ring", kind = "bool", default = true,
          help = "The glowing grass ring around the root. Off if it clips into the Paddock's grass." },
        { id = "effects", tab = "Root", label = "Glow effects", kind = "bool", default = true,
          help = "The root's glow and halo particle effects." },
        { id = "light", tab = "Root", label = "Root light", kind = "bool", default = true,
          help = "The small light the root casts on the ground around it." },
    },
    presets = { { name = "Default", values = {} }, { name = "Plain", values = { ring = false, effects = false } } },
}
log("v%s loaded: a root in the Paddock (options in the Mod Hub menu)", VERSION)

-- checks run every 30 frames (~0.5 s): spawn no earlier than MIN_CHECKS after the world changed, and only once the
-- field was playable for READY_CHECKS checks in a row (see root.fieldReady)
local MIN_CHECKS, READY_CHECKS = 4, 4

local st = {
    actor = nil,    -- the spawned root (only while valid)
    world = nil,    -- the world name at the last check
    settled = 0,    -- checks since the world changed
    ready = 0,      -- checks in a row with a playable field
    waitWhy = nil,  -- the last logged reason for waiting
    tries = 0,      -- failed spawns in this world (stops after 3)
    respawn = false,
    lastStatus = nil,
}

local function look()
    local l = {}
    for _, id in ipairs(LOOK) do l[id] = hub.get(id) ~= false end
    return l
end

local function status(text, level)
    if text ~= st.lastStatus then
        st.lastStatus = text
        hub.status(text, level)
    end
end

hub.onApply(function(_, active, changed, first)
    if first then
        local l = look()
        log("settings from Mod Hub: ring %s, effects %s, light %s, mod %s", tostring(l.ring), tostring(l.effects),
            tostring(l.light), active and "active" or "OFF")
    end
    -- a hidden part can only come back with a new root (the game itself shows / hides some parts)
    for _, id in ipairs(changed or {}) do
        if hub.get(id) == true then st.respawn = true end
    end
end)

local function check()
    local pc = hub.playerController()
    local world = root.worldName(pc)
    if world ~= st.world then
        if st.world ~= nil or world ~= nil then log("world %s", tostring(world)) end
        st.world, st.settled, st.tries, st.ready, st.waitWhy = world, 0, 0, 0, nil
        st.actor = nil -- gone with the old world: never touch it again
    end
    st.settled = st.settled + 1
    local spot = world and root.SPOTS[world]

    if not hub.isActive() then
        if root.valid(st.actor) then
            root.destroy(st.actor)
            log("mod switched off: root removed")
        end
        st.actor = nil
        status("Off", "info")
        return
    end
    if not spot then
        st.actor = nil
        status("Waiting for the Paddock", "info")
        return
    end
    -- a root is only placed in a playable field that stayed playable for READY_CHECKS checks in a row
    local ready, notWhy = root.fieldReady(pc)
    st.ready = ready and st.ready + 1 or 0
    local canPlace = ready and st.settled >= MIN_CHECKS and st.ready >= READY_CHECKS
    if root.valid(st.actor) then
        -- a part switched back on needs a new root; the old one stays until the new one can be placed (0.1.1
        -- removed it first: with the field HUD hidden at that moment the Paddock was left without a root)
        if not (st.respawn and canPlace) then
            root.applyLook(st.actor, look())
            return
        end
        root.destroy(st.actor)
        st.actor = nil
        log("replacing the root (a hidden part was switched back on)")
    end
    st.respawn = false
    if st.tries >= 3 then return end
    if not ready then
        if notWhy ~= st.waitWhy then
            st.waitWhy = notWhy
            log("waiting before placing the root: %s", tostring(notWhy))
        end
        status("Waiting for the Paddock to finish loading", "info")
        return
    end
    st.waitWhy = nil
    if not canPlace then return end
    local a, why = root.spawn(pc, spot)
    if a then
        st.actor = a
        root.applyLook(a, look())
        log("root placed in %s at %.1f, %.1f, %.1f (yaw %.1f): %s", world, spot.x, spot.y, spot.z, spot.yaw,
            root.fullName(a))
        status("Root placed in the Paddock", "ok")
    else
        st.tries = st.tries + 1
        log("could not place the root (try %d of 3): %s", st.tries, tostring(why))
        status("Could not place the root: " .. tostring(why), "warn")
    end
end

local frame, lastErr = 0, nil

LoopInGameThreadAfterFrames(1, function()
    hub.tick()
    frame = frame + 1
    if frame % 30 ~= 0 then return false end
    local ok, err = pcall(check)
    if not ok and tostring(err) ~= lastErr then -- once per new error, not every half second
        lastErr = tostring(err)
        log("check failed: %s", lastErr)
    end
    return false
end)
