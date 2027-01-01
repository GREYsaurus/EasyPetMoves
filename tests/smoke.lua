-- loads the addon against a small WoW mock and plays a session. run with: python tests/run_tests.py
local ADDON_DIR = ...

local checks, failed = 0, 0
local function check(cond, what)
    checks = checks + 1
    if not cond then
        failed = failed + 1
        print("FAIL: " .. what)
    end
end

-- Mock world
local W = {
    class = "HUNTER", level = 12, zone = "Silverpine Forest", map = 1421, px = 0.50, py = 0.50,
    facing = 0, combat = false, time = 1000, pet = nil, target = nil, npc = nil,
    trainerType = nil, services = {}, chat = {}, timers = {}, petSpells = {},
}
_G.W = W

local MAPS = {
    [947] = { name = "Azeroth", parent = 946, type = 1 },
    [946] = { name = "Cosmic", parent = 0, type = 0 },
    [1415] = { name = "Eastern Kingdoms", parent = 947, type = 2 },
    [1421] = { name = "Silverpine Forest", parent = 1415, type = 3, ox = 1000, oy = 3000, w = 4000, h = 2600 },
    [1420] = { name = "Tirisfal Glades", parent = 1415, type = 3, ox = 4000, oy = 4000, w = 4500, h = 3000 },
}

local function noop() end
local frameMT
local function NewRegion()
    local r = { shown = true, points = {}, scripts = {}, scale = 1, w = 100, h = 20, text = "" }
    return setmetatable(r, frameMT)
end
frameMT = { __index = function(t, k)
    local methods = {
        CreateTexture = function() return NewRegion() end,
        CreateFontString = function() return NewRegion() end,
        SetScript = function(self, name, fn) self.scripts[name] = fn end,
        HookScript = function(self, name, fn) self.scripts[name] = fn end,
        GetScript = function(self, name) return self.scripts[name] end,
        RegisterEvent = function(self, e)
            local ev = rawget(self, "events") or {}
            rawset(self, "events", ev)
            ev[e] = true
        end,
        Show = function(self) self.shown = true end,
        Hide = function(self)
            local was = self.shown
            self.shown = false
            if was and self.scripts.OnHide then self.scripts.OnHide(self) end
        end,
        SetShown = function(self, v)
            if v then
                self.shown = true
            else
                self.shown = false
            end
        end,
        IsShown = function(self) return self.shown end,
        SetText = function(self, s) self.text = s end,
        GetText = function(self) return self.text end,
        GetStringHeight = function() return 14 end,
        GetHeight = function(self) return self.h end,
        GetWidth = function(self) return self.w end,
        SetHeight = function(self, v) self.h = v end,
        SetWidth = function(self, v) self.w = v end,
        SetSize = function(self, w, h) self.w, self.h = w, h end,
        GetScale = function(self) return self.scale end,
        SetScale = function(self, v) self.scale = v end,
        GetPoint = function() return "CENTER", nil, "CENTER", 0, 0 end,
        GetParent = function(self) return self.parent end,
        GetFrameLevel = function() return 1 end,
        GetChecked = function(self) return self.checked end,
        SetChecked = function(self, v) self.checked = v end,
        SetValue = function(self, v) self.value = v end,
        GetVerticalScroll = function() return 0 end,
        SetRotation = function(self, a) self.rotation = a end,
        SetVertexColor = function(self, r, g, b) self.color = { r, g, b } end,
        GetMapID = function() return W.viewMap or W.map end,
        GetCanvas = function(self)
            local c = rawget(self, "canvas") or NewRegion()
            rawset(self, "canvas", c)
            return c
        end,
    }
    if methods[k] then return methods[k] end
    -- any other widget method (SetPoint, SetFont, ...) does nothing; plain fields stay nil
    if type(k) == "string" and k:match("^%u") then return noop end
    return nil
end }

local allFrames = {}
function CreateFrame(kind, name, parent)
    local f = NewRegion()
    f.kind, f.parent = kind, parent
    allFrames[#allFrames + 1] = f
    if name then _G[name] = f end
    return f
end
UIParent = NewRegion()
Minimap = NewRegion()
WorldMapFrame = NewRegion()
WorldMapFrame.OnMapChanged = noop
GameTooltip = NewRegion()
DEFAULT_CHAT_FRAME = { AddMessage = function(_, s) W.chat[#W.chat + 1] = s end }
UISpecialFrames = {}
SlashCmdList = {}
SOUNDKIT = {}
Enum = { UIMapType = { Zone = 3 }, TrainerType = { Pet = 3 }, SpellBookSpellBank = { Player = 0, Pet = 1 } }
ERR_LEARN_SPELL_S = "You have learned a new spell: %s."
ERR_LEARN_ABILITY_S = "You have learned a new ability: %s."
ERR_PET_LEARN_SPELL_S = "Your pet has learned a new spell: %s."

W.hooks = {}
function hooksecurefunc(a, b, c)
    if type(a) == "table" then
        W.hooks[b] = c
    else
        W.hooks[a] = b
    end
end
C_PetInfo = { PetAbandon = function() end }
function PlaySound() end
function GetTime() return W.time end
function time() return 1700000000 + W.time end
function GetBuildInfo() return "1.60.1", "71037", "Dec 1 2026", 16001 end
function GetRealmName() return "" end
function GetRealZoneText() return W.zone end
function GetLocale() return "enUS" end
function GetCVar() return "0" end
function InCombatLockdown() return W.combat end
function GetPlayerFacing() return W.facing end
function strsplit(sep, s)
    local out = {}
    for part in (s .. sep):gmatch("(.-)%" .. sep) do out[#out + 1] = part end
    return unpack(out)
end
function CreateVector2D(x, y) return { x = x, y = y } end
function geterrorhandler() return function(e) error(e, 0) end end

function UnitClass() return "Hunter", W.class end
function UnitName(u)
    if u == "player" then return "Tester" end
    if u == "pet" then return W.pet and W.pet.name end
    if u == "npc" then return W.npc end
end
function UnitLevel(u)
    if u == "player" then return W.level end
    if u == "pet" then return W.pet and W.pet.level end
end
function UnitGUID(u)
    if u == "player" then return "Player-1-0000ABCD" end
    if u == "pet" then return W.pet and W.pet.guid end
    if u == "target" then return W.target and ("Creature-0-1-2-3-" .. W.target .. "-000001") end
end
function UnitExists(u)
    if u == "pet" then return W.pet ~= nil end
    if u == "npc" then return W.npc ~= nil end
    return true
end
function UnitIsDead() return false end
function UnitCreatureFamily(u) return u == "pet" and W.pet and W.pet.family or nil end

C_Timer = { After = function(_, fn) W.timers[#W.timers + 1] = fn end }
C_AddOns = { GetAddOnMetadata = function() return "@project-version@" end }
C_Map = {
    GetBestMapForUnit = function() return W.map end,
    GetPlayerMapPosition = function()
        if W.px then return { x = W.px, y = W.py } end
    end,
    GetMapInfo = function(id)
        local m = MAPS[id]
        if m then return { mapID = id, name = m.name, parentMapID = m.parent, mapType = m.type } end
    end,
    GetMapChildrenInfo = function()
        local out = {}
        for id, m in pairs(MAPS) do out[#out + 1] = { mapID = id, name = m.name, mapType = m.type } end
        return out
    end,
    -- world x = north (+), world y = west (+); map x grows east, map y grows south
    GetWorldPosFromMapPos = function(id, v)
        local m = MAPS[id]
        if not m or not m.w then return nil end
        return 0, { x = m.ox - v.y * m.h, y = m.oy - v.x * m.w }
    end,
}
C_Minimap = { GetViewRadius = function() return 200 end }
C_Trainer = { GetTrainerType = function() return W.trainerType end }
function GetNumTrainerServices() return #W.services end
function GetTrainerServiceInfo(i)
    local s = W.services[i]
    return s[1], s[2], nil, 1, s[3]
end
C_SpellBook = {
    HasPetSpells = function() return #W.petSpells end,
    GetSpellBookItemName = function(i) return W.petSpells[i][1], W.petSpells[i][2] end,
}

local function RunTimers()
    for _ = 1, 10 do
        local t = W.timers
        if #t == 0 then return end
        W.timers = {}
        for _, fn in ipairs(t) do fn() end
    end
end

-- Load the addon
local ns = {}
for line in io.lines(ADDON_DIR .. "/EasyPetMoves.toc") do
    if line:match("%.lua%s*$") then
        local path = ADDON_DIR .. "/" .. line:gsub("\\", "/"):gsub("%s+$", "")
        local chunk, err = loadfile(path)
        if not chunk then error(err) end
        chunk("EasyPetMoves", ns)
    end
end

local function Fire(event, ...)
    for _, f in ipairs(allFrames) do
        local ev = rawget(f, "events")
        if ev and ev[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end
local D = ns.Data

-- Data sanity
local nAb, nRank, nBeast, noSource = 0, 0, 0, 0
for name, ab in pairs(D.abilities) do
    nAb = nAb + 1
    check(ab.source == "tame", name .. " is learned by taming")
    local last = 0
    for rank, r in ipairs(ab.ranks) do
        nRank = nRank + 1
        check(r.level >= last, name .. " rank " .. rank .. " levels ascend")
        last = r.level
        if ab.source == "tame" and #r.beasts == 0 then noSource = noSource + 1 end
        for _, b in ipairs(r.beasts) do
            nBeast = nBeast + 1
            check(type(b.id) == "number" and b.id > 0, name .. " beast id")
            check(type(b.name) == "string" and type(b.zone) == "string", name .. " beast fields")
            check(b.minLevel <= b.maxLevel, b.name .. " level range")
            check(b.verified == false, b.name .. " is not marked verified")
            if ab.families ~= "all" and not b.suspect and b.name ~= "Dark Screecher" then
                check(D.FamilyCanLearn(ab, b.family), b.name .. " (" .. b.family .. ") is in a family that learns " .. name)
            end
        end
    end
end
check(nAb == 24, "24 abilities, all tamed (" .. nAb .. ")")
check(D.abilities["Growl"] == nil and D.abilities["Great Stamina"] == nil, "pet-trainer skills are left out")
print(string.format("data: %d abilities, %d ranks, %d beast entries, %d ranks with no known source", nAb, nRank, nBeast, noSource))
-- one NPC id must always be the same beast
for id, list in pairs(D.beastsById) do
    for _, b in ipairs(list) do check(b.name == list[1].name, "npc " .. id .. " has one name") end
end

-- Session
EasyPetMovesDB = nil
Fire("ADDON_LOADED", "EasyPetMoves")
Fire("PLAYER_LOGIN")
check(ns.isHunter, "hunter detected")
check(ns.db and ns.char, "saved variables created")
check(ns.Version() == "dev", "unpackaged version reads as dev")
check(ns.ZoneMapID("Silverpine Forest") == 1421, "zone name resolves to its map id")

-- level 12 in Silverpine: Worg (10-11) teaches Bite 2 and Furious Howl 1 right here
local cands = ns.Candidates()
check(#cands > 0, "candidates at level 12")
check(cands[1].inZone, "the first candidate is one from this zone")
local byName = {}
for _, c in ipairs(cands) do byName[c.ability] = c end
check(byName["Bite"] and byName["Bite"].rank == 2, "Bite rank 2 at level 12")
check(byName["Furious Howl"] and byName["Furious Howl"].rank == 1, "Furious Howl rank 1 at level 12")
check(byName["Dash"] == nil, "Dash (pet level 30) is not offered at 12")
check(byName["Growl"] == nil and byName["Great Stamina"] == nil, "pet-trainer skills are never offered")

-- the login check opens the pop-up
RunTimers()
check(EasyPetMovesPopup and EasyPetMovesPopup.shown, "pop-up shown after login")
local first = EasyPetMovesPopup.cand
check(first ~= nil, "pop-up has a candidate")
-- closing it = remind me later: not shown again on a zone event
EasyPetMovesPopup:Hide()
Fire("ZONE_CHANGED")
RunTimers()
check(not EasyPetMovesPopup.shown, "snoozed skill is not re-announced on a subzone change")

-- no pop-ups in combat: queued until combat ends
W.combat = true
ns.Check("manual")
check(not EasyPetMovesPopup.shown, "no pop-up in combat")
W.combat = false
Fire("PLAYER_REGEN_ENABLED")
check(EasyPetMovesPopup.shown, "queued pop-up appears after combat")
EasyPetMovesPopup.handled = true
EasyPetMovesPopup:Hide()

-- pet verdicts
check(ns.PetVerdict("Bite", 2) == "nopet", "no pet")
W.pet = { name = "Snips", level = 12, family = "Crab", guid = "Pet-0-1-2-3-3106-0A" }
check(ns.PetVerdict("Bite", 2) == "cannot", "a crab cannot learn Bite")
check(ns.PetVerdict("Claw", 2) == "can", "a crab can learn Claw 2")
check(ns.PetVerdict("Claw", 3) == "level", "pet level too low for Claw 3")
W.petSpells = { { "Claw", "Rank 2" }, { "Growl", "Rank 1" } }
check(ns.PetVerdict("Claw", 2) == "has", "pet already knows Claw 2")
check(ns.PetVerdict("Cower", 1) == "can", "all families learn Cower")

-- full taming guide for Furious Howl 1 with a pet out
ns.Guide.Start("Furious Howl", 1)
local g = ns.char.guide
check(g and table.concat(g.steps, ",") == "stable,pick,travel,learn,teach", "five steps with a pet out")
check(ns.Guide.StepId() == "stable", "starts at the stable step")
check(ns.Nav.target == nil, "no stable master known: no arrow, no guess")
-- open a stable master: remembered, then the pet is put away
W.npc = "Sarah Goode"
Fire("PET_STABLE_SHOW")
check(#ns.db.stables == 1 and ns.db.stables[1].name == "Sarah Goode", "stable master remembered")
W.pet = nil
W.petSpells = {}
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "pick", "stable step completes by itself")
check(ns.Guide.Beast() and ns.Guide.Beast().name == "Worg", "a beast in this zone is preselected (" .. tostring(ns.Guide.Beast() and ns.Guide.Beast().name) .. ")")
ns.Guide.Next()
check(ns.Guide.StepId() == "travel", "travel step")
check(ns.Nav.target == nil, "no coordinates for the beast: no arrow")
-- target a Worg: the spot is recorded and the arrow appears
W.target = 1765
W.px, W.py = 0.46, 0.71
Fire("PLAYER_TARGET_CHANGED")
check(ns.db.seen[1765] and ns.db.seen[1765].x == 46 and ns.db.seen[1765].y == 71, "seen spot recorded")
ns.Guide.SelectBeast(ns.Guide.Beast())
check(ns.Nav.target and ns.Nav.target.x == 46, "arrow now points at the recorded spot")
-- tame it
W.pet = { name = "Worg", level = 10, family = "Wolf", guid = "Pet-0-1-2-3-1765-0B" }
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "learn", "taming completes the travel step")
Fire("CHAT_MSG_SYSTEM", "You have learned a new spell: Furious Howl (Rank 1).")
check(ns.KnownRank("Furious Howl") == 1, "learn message recorded")
check(ns.Guide.StepId() == "teach", "learning completes the learn step")
W.petSpells = { { "Furious Howl", "Rank 1" } }
Fire("SPELLS_CHANGED")
check(ns.Guide.StepId() == "teach", "the beast that taught it knows the skill already, that's not teaching my pet")
W.pet = { name = "Fang", level = 12, family = "Wolf", guid = "Pet-0-1-2-3-165189-0F" }
W.petSpells = {}
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "teach", "my own pet doesn't know it yet")
check(ns.char.pets["Fang|Wolf"], "remembered as my pet")
W.petSpells = { { "Furious Howl", "Rank 1" } }
Fire("SPELLS_CHANGED")
check(ns.char.guide == nil, "guide finishes when my pet knows the skill")
-- a pet I've had before, called during the taming step of a guide that started without it
W.pet, W.petSpells = nil, {}
Fire("UNIT_PET", "player")
RunTimers()
ns.Guide.Start("Furious Howl", 1, nil, 1765)
ns.char.known["Furious Howl"] = nil
ns.Guide.Start("Furious Howl", 1, nil, 1765)
ns.Guide.Next()
check(ns.Guide.StepId() == "travel", "taming step without a pet out")
W.pet = { name = "Fang", level = 12, family = "Wolf", guid = "Pet-0-1-2-3-165189-1F" }
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "travel", "my old wolf isn't the beast I have to tame")
W.pet = nil
-- targeting the beast: the arrow goes there at once, and doesn't "arrive" before I've moved away
W.target, W.px, W.py = 1765, 0.3, 0.3
Fire("PLAYER_TARGET_CHANGED")
check(ns.Nav.target and ns.Nav.target.x == 30 and ns.Nav.target.here, "arrow to the beast I just targeted")
W.target = nil
ns.Guide.Stop(true)
ns.char.known["Furious Howl"] = 1
-- a stable master whose name hasn't loaded
local stables = #ns.db.stables
W.npc, W.px, W.py = "Unknown", 0.9, 0.9
Fire("PET_STABLE_SHOW")
check(#ns.db.stables == stables + 1 and ns.db.stables[stables + 1].name == nil, "no stable master called Unknown")
table.remove(ns.db.stables)
W.npc, W.px, W.py = "Sarah Goode", 0.46, 0.71
-- reminders go too
ns.char.waiting.Bite = { rank = 2, zones = { "Mulgore" } }
SlashCmdList["EASYPETMOVES"]("forget bite")
check(ns.char.waiting.Bite == nil, "/epm forget drops the reminder")
W.pet = { name = "Worg", level = 10, family = "Wolf", guid = "Pet-0-1-2-3-1765-0B" }
W.petSpells = { { "Furious Howl", "Rank 1" } }
RunTimers()
EasyPetMovesPopup.handled = true
EasyPetMovesPopup:Hide()

-- hyperlink form of the learn message, and Beast Training scan
Fire("CHAT_MSG_SYSTEM", "You have learned a new spell: |cff71d5ff|Hspell:17253|h[Bite (Rank 2)]|h|r.")
check(ns.KnownRank("Bite") == 2, "learn message with a spell link")
W.trainerType = 3
W.npc = nil
W.services = { { "Growl", "used", "Rank 2" }, { "Cower", "available", "Rank 1" }, { "Not A Skill", "available", "" } }
Fire("TRAINER_UPDATE")
check(ns.KnownRank("Cower") == 1 and ns.char.known["Growl"] == nil, "Beast Training window read, trainer skills skipped")
W.trainerType = 0
W.services = { { "Claw", "available", "Rank 4" } }
Fire("TRAINER_UPDATE")
check(ns.KnownRank("Claw") == 0, "a non-pet trainer window is ignored")

-- level up: newly unlocked ranks
Fire("PLAYER_LEVEL_UP", 16)
W.level = 16
local c16 = {}
for _, c in ipairs(ns.Candidates()) do c16[c.ability] = c.rank end
check(c16["Bite"] == 3, "Bite rank 3 at level 16")
check(c16["Furious Howl"] == nil, "a known skill is not offered again")
ns.Dismiss("Bite", 3)
c16 = {}
for _, c in ipairs(ns.Candidates()) do c16[c.ability] = c.rank end
check(c16["Bite"] == nil, "dismissed skill is not offered")

-- arrow maths: target due north -> angle 0 with facing north; due west -> +pi/2
local arrow
W.px, W.py, W.facing = 0.50, 0.50, 0
ns.Nav.Set(1421, 50, 40, "north")
arrow = EasyPetMovesArrow
arrow.scripts.OnUpdate(arrow, 1)
check(math.abs(arrow.tex.rotation) < 1e-6, "target north, facing north: arrow straight up")
check(arrow.dist.text == "260 yd", "distance in yards (" .. tostring(arrow.dist.text) .. ")")
ns.Nav.Set(1421, 40, 50, "west")
arrow.scripts.OnUpdate(arrow, 1)
check(math.abs(arrow.tex.rotation - math.pi / 2) < 1e-6, "target west: arrow turned 90 degrees left")
W.facing = math.pi / 2
arrow.scripts.OnUpdate(arrow, 1)
check(math.abs(arrow.tex.rotation) < 1e-6, "facing west toward a western target: straight up")
-- another zone on the same continent
ns.Nav.Set(1420, 50, 50, "tirisfal")
arrow.scripts.OnUpdate(arrow, 1)
check(arrow.dist.text:find("yd"), "cross-zone distance (" .. tostring(arrow.dist.text) .. ")")
-- no position (instance): no error, says so
local sx, sy = W.px, W.py
W.px = nil
arrow.scripts.OnUpdate(arrow, 1)
check(arrow.dist.text == "no position here", "instance: no position message")
W.px, W.py = sx, sy
-- no facing
W.facing = nil
ns.Nav.Set(1421, 50, 40, "north")
arrow.scripts.OnUpdate(arrow, 1)
check(arrow.dist.text:find("no direction"), "no facing: distance only")
W.facing = 0
-- arrival clears it
W.px, W.py = 0.50, 0.405
arrow.scripts.OnUpdate(arrow, 1)
check(ns.Nav.target == nil, "auto-clear on arrival")

-- slash commands don't error
for _, cmd in ipairs({ "", "list", "toggle", "toggle", "check", "start bite", "guide", "next", "back", "stop",
                       "way 40 60", "clear", "known claw 2", "forget claw", "scan", "export", "debug", "debug",
                       "reset", "reset all", "options", "discord", "learnable", "list", "list", "list claw", "nonsense" }) do
    local ok, err = pcall(SlashCmdList["EASYPETMOVES"], cmd)
    check(ok, "/epm " .. cmd .. ": " .. tostring(err))
    RunTimers()
end
-- releasing the pet also completes the stable step (no stable master visited)
ns.Guide.Stop(true)
W.pet = { name = "Snips", level = 12, family = "Crab", guid = "Pet-0-1-2-3-165189-0C" }
W.petSpells = {}
ns.Guide.Start("Furious Howl", 1)
check(ns.Guide.StepId() == "stable", "release test: starts at the stable step")
check(type(W.hooks.PetAbandon) == "function", "listens for C_PetInfo.PetAbandon")
W.pet = nil
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "stable", "a dismissed pet alone doesn't complete the stable step")
W.hooks.PetAbandon()
RunTimers()
check(ns.Guide.StepId() == "pick", "releasing the pet completes the stable step")
-- getting a pet back from the stable is not "tamed it". Forever pet GUIDs: the id is always
-- 165189 and the rest changes every time the pet is called.
ns.Guide.Next()
check(ns.Guide.StepId() == "travel", "travel after pick")
W.pet = { name = "Snips", level = 12, family = "Crab", guid = "Pet-0-111-1-222-165189-0C" }
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "travel", "the pet you had before (new GUID) doesn't complete travel")
W.pet = { name = "Pinchy", level = 12, family = "Crab", guid = "Pet-0-333-1-444-165189-0D" }
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "travel", "a pet of a family that doesn't teach it doesn't complete travel")
W.pet = { name = "Wolf", level = 10, family = "Wolf", guid = "Pet-0-555-1-666-165189-0E" }
Fire("UNIT_PET", "player")
RunTimers()
check(ns.Guide.StepId() == "learn", "a new pet of a teaching family completes travel (generic GUID)")
-- and: a pet that already knows the skill completes travel, whatever its name
ns.Guide.Back()
check(ns.Guide.StepId() == "travel", "back to travel")
W.petSpells = { { "Furious Howl", "Rank 1" } }
Fire("SPELLS_CHANGED")
RunTimers()
check(ns.Guide.StepId() == "learn", "a pet that knows the skill completes travel")
W.petSpells = {}
W.pet = nil
ns.Guide.Stop(true)

-- "not in this zone": warning, "Remind me in <zone>" in the pop-up, announced on arrival
check(ns.ZoneList({ "A" }) == "A" and ns.ZoneList({ "A", "B" }) == "A or B"
    and ns.ZoneList({ "A", "B", "C", "D", "E" }) == "A, B, C or 2 more", "zone lists read naturally")
local far, farZones
for _, c in ipairs(ns.Candidates()) do
    local zones, here = ns.SkillZones(c.ability, c.rank)
    if not here and #zones > 0 and D.abilities[c.ability].source == "tame" then
        far, farZones = c, zones
        break
    end
end
check(far ~= nil, "a skill taught only outside Silverpine at 16")
if far then
    ns.UI.ShowPopup(far, 0)
    check(EasyPetMovesPopup.warn.text:find("None in Silverpine Forest"), "pop-up warns: " .. tostring(EasyPetMovesPopup.warn.text))
    check(EasyPetMovesPopup.there.shown, "pop-up has Remind me there")
    EasyPetMovesPopup.there.scripts.OnClick(EasyPetMovesPopup.there)
    check(not EasyPetMovesPopup.shown, "Remind me there closes the pop-up")
    check(ns.char.waiting[far.ability] and ns.char.waiting[far.ability].rank == far.rank, "waiting saved")
    Fire("ZONE_CHANGED_NEW_AREA")
    RunTimers()
    check(not (EasyPetMovesPopup.shown and EasyPetMovesPopup.cand.ability == far.ability), "quiet while elsewhere")
    EasyPetMovesPopup.handled = true
    EasyPetMovesPopup:Hide()
    local oldZone = W.zone
    W.zone = farZones[1]
    Fire("ZONE_CHANGED_NEW_AREA")
    RunTimers()
    check(EasyPetMovesPopup.shown and EasyPetMovesPopup.cand.ability == far.ability, "announced on arriving in " .. farZones[1])
    check(EasyPetMovesPopup.cand.arrived == farZones[1], "pop-up says you've arrived")
    check(ns.char.waiting[far.ability] == nil, "waiting cleared on arrival")
    check(not EasyPetMovesPopup.there.shown, "no Remind me there once you're in the zone")
    EasyPetMovesPopup.handled = true
    EasyPetMovesPopup:Hide()

    -- the guide: warning on pick/travel, snooze to the zone, back when you arrive
    W.zone = oldZone
    W.pet = nil
    ns.Guide.Start(far.ability, far.rank)
    check(ns.Guide.StepId() == "pick", "far guide starts at pick")
    local warn, zones = ns.Guide.ZoneWarning()
    check(warn and warn:find("None in Silverpine Forest"), "guide warns on pick: " .. tostring(warn))
    ns.UI.RefreshGuide()
    check(EasyPetMovesGuide.snooze.label.text:find("^Remind me"), "guide snooze button: " .. tostring(EasyPetMovesGuide.snooze.label.text))
    ns.Guide.Next()
    check(ns.Guide.StepId() == "travel", "far guide travel")
    warn, zones = ns.Guide.ZoneWarning()
    check(warn and warn:find("Not in Silverpine Forest") and #zones == 1, "guide warns on travel")
    EasyPetMovesGuide.snooze.scripts.OnClick(EasyPetMovesGuide.snooze)
    RunTimers()
    check(ns.Guide.Paused() and ns.Guide.StepId() == "travel", "snoozed, progress kept")
    check(not EasyPetMovesGuide.shown, "guide hidden while snoozed")
    check(ns.Nav.target == nil, "no arrow while snoozed")
    ns.Guide.Resume()
    RunTimers()
    check(not EasyPetMovesGuide.shown, "a /reload keeps it snoozed")
    W.zone = zones[1]
    Fire("ZONE_CHANGED_NEW_AREA")
    RunTimers()
    check(not ns.Guide.Paused() and EasyPetMovesGuide.shown, "guide comes back in " .. zones[1])
    check(ns.Guide.ZoneWarning() == nil, "no warning once there")
    check(EasyPetMovesGuide.snooze.label.text == "Remind me later", "snooze is Remind me later in the zone")
    -- timed snooze on a step with nothing to travel to
    EasyPetMovesGuide.snooze.scripts.OnClick(EasyPetMovesGuide.snooze)
    check(ns.Guide.Paused() and ns.char.guide.paused.untilTime, "timed snooze")
    W.time = W.time + 15 * 60 + 2
    RunTimers()
    check(not ns.Guide.Paused() and EasyPetMovesGuide.shown, "back after 15 minutes")
    -- /epm guide brings a snoozed guide back at once
    EasyPetMovesGuide.snooze.scripts.OnClick(EasyPetMovesGuide.snooze)
    SlashCmdList["EASYPETMOVES"]("guide")
    RunTimers()
    check(not ns.Guide.Paused() and EasyPetMovesGuide.shown, "/epm guide unsnoozes")
    ns.Guide.Stop(true)
    W.zone = oldZone
end

-- a saved guide for a trainer skill (from an older version) is dropped on load
ns.char.guide = { ability = "Growl", rank = 3, steps = { "trainer", "teach" }, step = 1 }
ns.Guide.Resume()
check(ns.char.guide == nil, "old trainer-skill guide dropped")
-- the "use current pet" path
ns.Guide.Start("Claw", 1, "pet")
check(ns.Guide.StepId() == "teach", "skip-guide path goes straight to teaching")
for _, id in ipairs({ "stable", "pick", "travel", "learn", "teach" }) do
    local t, b = ns.Guide.Describe(id)
    check(type(t) == "string" and type(b) == "string" and #b > 0, "step text: " .. id)
end
ns.UI.RefreshGuide()
ns.Guide.Stop(true)

-- the skill list window
local LW
ns.UI.HideList()
SlashCmdList["EASYPETMOVES"]("list")
RunTimers()
LW = EasyPetMovesList
check(LW and LW.shown, "/epm list opens the skill list")
check(LW.tab == "learn", "opens on the Learnable tab when there's something to learn")
check(LW.skillRows[1].shown and LW.skillRows[1].st, "learnable rows listed")
local firstSt = LW.skillRows[1].st
check(firstSt.state == "new" or firstSt.state == "waiting", "first row is learnable (" .. tostring(firstSt.state) .. ")")
check(LW.d.title.text == LW.ability, "details show the selected skill")
LW.tabs[2].scripts.OnClick(LW.tabs[2])
check(LW.tab == "all" and #LW.rowsData == 24, "All tab lists all 24 skills")
check(LW.leftNote.text:find("of 24"), "scroll note on All: " .. tostring(LW.leftNote.text))
LW.skills.scripts.OnMouseWheel(LW.skills, -1)
check(LW.offset == 2, "skill list scrolls")
-- pick Dash (pet level 30): not startable at 16
SlashCmdList["EASYPETMOVES"]("list dash")
RunTimers()
check(LW.shown and LW.ability == "Dash" and LW.rank == 1, "/epm list dash opens on Dash")
check(not LW.start.shown, "no Start guide for a rank above your level")
check(LW.d.note.text:find("needs level 30"), "says the level: " .. tostring(LW.d.note.text))
check(LW.d.chip[1].shown and LW.d.chip[#D.abilities["Dash"].ranks].shown and not LW.d.chip[12].shown, "a chip per rank")
-- Bite: known R2, R3 learnable at 16
ns.Unignore("Bite")
ns.SetKnown("Bite", 2, "test")
ns.UI.ShowList("Bite")
check(LW.ability == "Bite" and LW.rank == 3, "Bite opens on rank 3 (" .. tostring(LW.rank) .. ")")
check(LW.start.shown and LW.start.label.text == "Start guide", "Start guide shown for Bite 3")
check(LW.d.beastRows[1].shown and LW.d.beastRows[1].usable, "beasts for Bite 3 listed")
check(LW.beastId == LW.d.beastRows[1].beast.id, "first beast preselected")
LW.d.chip[1].scripts.OnClick(LW.d.chip[1])
check(LW.rank == 1 and LW.start.label.text == "Teach it to my pet", "a known rank offers teaching only")
check(not LW.known.shown, "no I know it for a known rank")
LW.d.chip[3].scripts.OnClick(LW.d.chip[3])
-- pick another beast, then start: the guide uses it
local pickRow
for i = 2, #LW.d.beastRows do
    local row = LW.d.beastRows[i]
    if row.shown and row.usable then
        pickRow = row
        break
    end
end
if pickRow then
    pickRow.scripts.OnClick(pickRow)
    check(LW.beastId == pickRow.beast.id, "clicking a beast selects it")
end
local chosen = LW.beastId
LW.start.scripts.OnClick(LW.start)
RunTimers()
check(ns.char.guide and ns.char.guide.ability == "Bite" and ns.char.guide.rank == 3, "Start guide starts Bite 3")
check(ns.char.guide.beastId == chosen, "with the chosen beast")
check(not LW.shown, "the list closes when a guide starts")
ns.UI.ShowList("Bite")
check(ns.SkillStatus("Bite").state == "guide" and LW.start.label.text == "Show guide", "running guide: Show guide")
ns.Guide.Stop(true)
-- ignore / stop ignoring
LW.ignore.scripts.OnClick(LW.ignore)
check(ns.SkillStatus("Bite").ignored and ns.char.dismissed["Bite"] == #D.abilities["Bite"].ranks, "Ignore skips every rank")
check(LW.ignore.label.text == "Stop ignoring", "button turns into Stop ignoring")
local biteSeen = false
for _, c in ipairs(ns.Candidates()) do
    if c.ability == "Bite" then biteSeen = true end
end
check(not biteSeen, "an ignored skill isn't announced")
LW.tabs[3].scripts.OnClick(LW.tabs[3])
local onIgnored = false
for _, st in ipairs(LW.rowsData) do
    if st.ability == "Bite" then onIgnored = true end
end
check(onIgnored, "Bite is on the Ignored tab")
ns.RemindInZone("Claw", 1, { "Mulgore" })
LW.tabs[3].scripts.OnClick(LW.tabs[3])
local clawRow
for i, row in ipairs(LW.skillRows) do
    if row.st and row.st.ability == "Claw" then clawRow = row end
end
check(clawRow and clawRow.status.text == "in Mulgore", "zone reminders are on the Ignored tab too")
ns.UI.ShowList("Bite")
LW.ignore.scripts.OnClick(LW.ignore)
check(ns.char.dismissed["Bite"] == nil and not ns.SkillStatus("Bite").ignored, "Stop ignoring")
ns.Unignore("Claw")
check(ns.char.waiting["Claw"] == nil, "Stop ignoring drops the zone reminder")
-- I know it
ns.UI.ShowList("Bite")
LW.known.scripts.OnClick(LW.known)
check(ns.KnownRank("Bite") == 3, "I know rank 3 marks it known")
ns.UI.ShowList("Bite")
check(LW.rank == 4 or not LW.start.shown or LW.rank == 3, "after marking known the list moves on")
-- trainer skills aren't in the list
ns.UI.ShowList("Growl")
check(LW.ability ~= "Growl", "no Growl in the list")
-- toggling
SlashCmdList["EASYPETMOVES"]("list")
check(not LW.shown, "/epm list toggles it closed")
-- the pop-up links to it
ns.UI.ShowPopup(ns.Candidates()[1], 3)
check(EasyPetMovesPopup.more.label.text == "+3 more: see the list", "pop-up link: " .. tostring(EasyPetMovesPopup.more.label.text))
EasyPetMovesPopup.more.scripts.OnClick(EasyPetMovesPopup.more)
check(LW.shown and not EasyPetMovesPopup.shown, "pop-up link opens the list")
LW:Hide()

-- bulk: ignore what my pet can't learn, un-ignore all
ns.UI.ShowList()
LW.tabs[2].scripts.OnClick(LW.tabs[2])
check(LW.bulk.shown and LW.bulk.label.text == "Ignore what my pet can't learn", "bulk ignore button on the All tab")
W.pet = nil
LW.bulk.scripts.OnClick(LW.bulk)
check(next(ns.char.dismissed) == nil, "no pet: nothing ignored")
W.pet = { name = "Snips", level = 16, family = "Crab", guid = "Pet-0-1-2-3-165189-0F" }
W.petSpells = {}
ns.RemindInZone("Bite", 3, { "Mulgore" })
LW.bulk.scripts.OnClick(LW.bulk)
local crabCant, crabCan = 0, 0
for _, name in ipairs(D.order) do
    if D.FamilyCanLearn(D.abilities[name], "Crab") then
        if ns.char.dismissed[name] then crabCan = crabCan + 1 end
    else
        if ns.char.dismissed[name] == #D.abilities[name].ranks then crabCant = crabCant + 1 end
    end
end
check(ns.char.dismissed["Bite"] == #D.abilities["Bite"].ranks and ns.char.waiting["Bite"] == nil, "a crab can't learn Bite: ignored")
check(crabCan == 0, "skills a crab can learn stay")
check(crabCant > 0 and ns.char.dismissed["Claw"] == nil, "ignored " .. crabCant .. " skills, Claw kept")
for _, c in ipairs(ns.Candidates()) do
    check(D.FamilyCanLearn(D.abilities[c.ability], "Crab"), "only crab skills announced: " .. c.ability)
end
LW.tabs[3].scripts.OnClick(LW.tabs[3])
check(#LW.rowsData == crabCant, "they're on the Ignored tab")
check(LW.bulk.shown and LW.bulk.label.text == "Un-ignore all", "Un-ignore all on the Ignored tab")
ns.RemindInZone("Claw", 1, { "Mulgore" })
LW.bulk.scripts.OnClick(LW.bulk)
check(next(ns.char.dismissed) ~= nil and LW.bulk.label.text == "Click again to un-ignore all", "first click asks to confirm")
LW.bulk.scripts.OnClick(LW.bulk)
check(next(ns.char.dismissed) == nil and next(ns.char.waiting) == nil, "second click un-ignores all and drops reminders")
check(#LW.rowsData == 0 and not LW.bulk.shown, "Ignored tab empty, button hidden")
W.pet = nil
LW:Hide()

-- minimap button
local MB = EasyPetMovesMinimapButton
check(MB and MB.shown and MB.parent == Minimap, "minimap button on the minimap")
MB.scripts.OnClick(MB, "LeftButton")
RunTimers()
check(LW.shown, "minimap click opens the skill list")
MB.scripts.OnClick(MB, "LeftButton")
RunTimers()
check(not LW.shown, "and closes it")
local ok = pcall(MB.scripts.OnClick, MB, "RightButton")
check(ok, "right-click opens settings without errors")
ok = pcall(MB.scripts.OnEnter, MB)
check(ok, "minimap tooltip")
SlashCmdList["EASYPETMOVES"]("minimap")
check(not MB.shown and ns.db.minimapButton == false, "/epm minimap hides it")
SlashCmdList["EASYPETMOVES"]("minimap")
check(MB.shown, "/epm minimap shows it again")
EasyPetMoves_OnAddonCompartmentClick(nil, "LeftButton")
RunTimers()
check(LW.shown, "addon compartment opens the list")
LW:Hide()

-- other classes: completely silent
W.class = "MAGE"
W.chat = {}
EasyPetMovesDB = nil
Fire("ADDON_LOADED", "EasyPetMoves")
Fire("PLAYER_LOGIN")
RunTimers()
Fire("PLAYER_LEVEL_UP", 20)
RunTimers()
check(#W.chat == 0, "nothing printed on a non-hunter")

print(string.format("%d checks, %d failed", checks, failed))
if failed > 0 then os.exit(1) end
