-- Easy Pet Moves: events, saved variables, what you know, what you qualify for, the guide's
-- state machine and the slash commands. No frames are built here (see UI.lua, Navigation.lua).
--
-- Client: WoW Forever, interface 16001 (modern engine). Every game API used here is listed in
-- Blizzard's own Forever API documentation; each call is still guarded, and values that the
-- client may hand back as "secret" (in combat or instances) are checked before use.
local ADDON, ns = ...
local L = ns.L
local D = ns.Data

ns.ADDON = ADDON
ns.TITLE = "Easy Pet Moves"
ns.DISCORD = "https://discord.gg/2e2tkJx5k5"
ns.WEBSITE = "https://github.com/GREYsaurus/EasyPetMoves"

local PREFIX = "|cffffd100Easy Pet Moves|r: "

---------------------------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------------------------

function ns.Print(...)
    local n = select("#", ...)
    local parts = {}
    for i = 1, n do parts[i] = tostring((select(i, ...))) end
    local frame = DEFAULT_CHAT_FRAME
    if frame then frame:AddMessage(PREFIX .. table.concat(parts, " ")) end
end

function ns.Debug(...)
    if ns.db and ns.db.debug then ns.Print("|cff8899aa[debug]|r", ...) end
end

local _issecret = issecretvalue
function ns.IsSecret(v)
    if _issecret then return _issecret(v) == true end
    return false
end

-- fn(...) with errors and secret results turned into nil.
local function Safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok or ns.IsSecret(a) then return nil end
    if ns.IsSecret(b) then b = nil end
    if ns.IsSecret(c) then c = nil end
    return a, b, c
end
ns.Safe = Safe

function ns.Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local v = get and get(ADDON, "Version") or "?"
    if type(v) ~= "string" or v:find("@", 1, true) then v = "dev" end
    return v
end

function ns.After(seconds, fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(seconds, function()
            local ok, err = pcall(fn)
            if not ok and geterrorhandler then geterrorhandler()(err) end
        end)
    else
        fn()
    end
end

-- Events ------------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local handlers = {}

function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        -- an event this client doesn't know raises an error: ignore it, the handler just never runs
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
    table.insert(handlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end)

-- Combat: nothing here is a secure frame, but pop-ups and panels wait for combat to end so they
-- never cover the fight and never run into combat lockdown.
local oocQueue = {}

function ns.RunOOC(fn)
    if InCombatLockdown and InCombatLockdown() then
        oocQueue[#oocQueue + 1] = fn
    else
        fn()
    end
end

ns.On("PLAYER_REGEN_ENABLED", function()
    local q = oocQueue
    oocQueue = {}
    for i = 1, #q do
        local ok, err = pcall(q[i])
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end)

---------------------------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------------------------

local DEFAULTS = {
    enabled = true,          -- the whole addon
    popup = true,            -- announce new skills in a pop-up
    sound = true,
    onlyMyFamily = false,    -- only announce skills the active pet's family can learn
    includeTrainer = true,   -- announce pet-trainer skills too (Growl, Great Stamina, ...)
    includeDungeon = false,  -- count beasts inside dungeons and raids as a way to learn a rank
    useQuestie = true,       -- read spawn points from Questie/QuestieDB when installed
    arrowScale = 1,
    arrowLocked = false,
    mapPin = true,
    minimapPin = true,
    minimapButton = true,    -- the addon's own button on the minimap
    minimapAngle = 200,      -- where it sits around the minimap, in degrees
    nativePin = false,       -- also set the game's own map pin (replaces yours)
    arriveYards = 25,
    debug = false,
}
ns.DEFAULTS = DEFAULTS

local function InitDB()
    if type(EasyPetMovesDB) ~= "table" then EasyPetMovesDB = {} end
    local db = EasyPetMovesDB
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then db[k] = v end
    end
    db.chars = db.chars or {}          -- per-character progress
    db.seen = db.seen or {}            -- [npcId] = { map, x, y, t }: where you targeted a beast
    db.stables = db.stables or {}      -- stable masters you opened
    db.petTrainers = db.petTrainers or {}
    db.pos = db.pos or {}              -- frame positions
    ns.db = db

    local key = Safe(UnitGUID, "player") or ((UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or ""))
    local char = db.chars[key]
    if type(char) ~= "table" then
        char = {}
        db.chars[key] = char
    end
    char.name = UnitName("player")
    char.known = char.known or {}          -- [ability] = highest rank you (the hunter) know
    char.dismissed = char.dismissed or {}  -- [ability] = rank dismissed up to
    char.waiting = char.waiting or {}      -- [ability] = { rank, zones, beastId }: "Remind me in <zone>"
    ns.char = char
end

---------------------------------------------------------------------------------------------
-- Player, zone and position
---------------------------------------------------------------------------------------------

local levelSeen = 0   -- PLAYER_LEVEL_UP arrives before UnitLevel changes

function ns.PlayerLevel()
    local lvl = Safe(UnitLevel, "player") or 0
    if levelSeen > lvl then lvl = levelSeen end
    return lvl
end

-- uiMapID, x, y (0-1) of the player, or nil where the client gives no position (instances,
-- restricted areas, loading screens).
function ns.PlayerPos()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local map = Safe(C_Map.GetBestMapForUnit, "player")
    if type(map) ~= "number" then return nil end
    local pos = Safe(C_Map.GetPlayerMapPosition, map, "player")
    if type(pos) ~= "table" then return nil end
    local x, y = pos.x, pos.y
    if ns.IsSecret(x) or ns.IsSecret(y) or type(x) ~= "number" or type(y) ~= "number" then return nil end
    if x <= 0 and y <= 0 then return nil end
    return map, x, y
end

-- Zone names in Data.lua -> uiMapID, looked up in the client's own map tree so no ids are
-- hard-coded (Forever adds zones the Classic id lists don't have).
local zoneIndex, zoneIndexSize, zoneIndexAt = nil, 0, 0

local function BuildZoneIndex()
    zoneIndex, zoneIndexSize = {}, 0
    zoneIndexAt = GetTime and GetTime() or 0
    if not (C_Map and C_Map.GetMapInfo and C_Map.GetMapChildrenInfo and C_Map.GetBestMapForUnit) then return end
    local root = Safe(C_Map.GetBestMapForUnit, "player")
    local guard = 0
    while type(root) == "number" and guard < 12 do
        local info = Safe(C_Map.GetMapInfo, root)
        if type(info) ~= "table" or not info.parentMapID or info.parentMapID == 0 then break end
        root = info.parentMapID
        guard = guard + 1
    end
    if type(root) ~= "number" then return end
    local kids = Safe(C_Map.GetMapChildrenInfo, root, nil, true)
    if type(kids) ~= "table" then return end
    local ZONE = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    for _, m in ipairs(kids) do
        if type(m.name) == "string" and m.mapID then
            if not zoneIndex[m.name] or m.mapType == ZONE then
                if not zoneIndex[m.name] then zoneIndexSize = zoneIndexSize + 1 end
                zoneIndex[m.name] = m.mapID
            end
        end
    end
end

function ns.ZoneMapID(zoneName)
    if not zoneName then return nil end
    if not zoneIndex then BuildZoneIndex() end
    local id = zoneIndex[zoneName]
    if not id and (zoneIndexSize < 10) and GetTime and (GetTime() - zoneIndexAt > 20) then
        -- built too early (or from inside an instance): try again
        BuildZoneIndex()
        id = zoneIndex[zoneName]
    end
    return id
end

function ns.MapName(mapID)
    local info = mapID and C_Map and C_Map.GetMapInfo and Safe(C_Map.GetMapInfo, mapID)
    return type(info) == "table" and info.name or nil
end

-- The zone-level map the player is in (climbs out of sub-maps such as caves).
function ns.PlayerZoneMap()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return nil end
    local map = Safe(C_Map.GetBestMapForUnit, "player")
    local ZONE = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local guard = 0
    while type(map) == "number" and guard < 6 do
        local info = Safe(C_Map.GetMapInfo, map)
        if type(info) ~= "table" then return map end
        if info.mapType == ZONE or not info.parentMapID or info.parentMapID == 0 then return map end
        if info.mapType and info.mapType < ZONE then return map end
        map = info.parentMapID
        guard = guard + 1
    end
    return map
end

function ns.PlayerZoneName()
    local z = GetRealZoneText and GetRealZoneText() or nil
    if ns.IsSecret(z) or z == "" then z = nil end
    return z
end

function ns.InZone(zone)
    local z = ns.PlayerZoneName()
    if z and z == zone then return true end
    local zm = ns.PlayerZoneMap()
    return zm ~= nil and zm == ns.ZoneMapID(zone)
end

function ns.BeastInZone(beast)
    return ns.InZone(beast.zone)
end

-- "Mulgore", "Mulgore or The Barrens", "Mulgore, The Barrens or Ashenvale", "..., +2 more"
function ns.ZoneList(zones)
    local n = #zones
    if n == 0 then return "?" end
    if n == 1 then return zones[1] end
    if n <= 3 then
        return table.concat(zones, ", ", 1, n - 1) .. L[" or "] .. zones[n]
    end
    return table.concat(zones, ", ", 1, 3) .. string.format(L[" or %d more"], n - 3)
end

-- NPC id of a unit, from its GUID ("Creature-0-...-<npcId>-<spawn>").
function ns.NpcId(unit)
    local guid = Safe(UnitGUID, unit)
    if type(guid) ~= "string" then return nil end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" or kind == "Pet" then return tonumber(id) end
    return nil
end

---------------------------------------------------------------------------------------------
-- Where a beast is. Order: hand-verified (Data.lua) > seen by you > Questie > nothing.
-- Coordinates are 0-100. Nothing is ever estimated.
---------------------------------------------------------------------------------------------

local function QuestieSpot(id)
    if not ns.db.useQuestie then return nil end
    local lib = _G.LibQuestieDB
    if type(lib) ~= "table" or type(lib.Npc) ~= "table" or type(lib.Npc.Get) ~= "function" then return nil end
    local ok, res = pcall(function()
        local spawns = lib.Npc.Get(id, "spawns")
        if type(spawns) ~= "table" then return nil end
        local ZoneDB = QuestieLoader and QuestieLoader.ImportModule and QuestieLoader:ImportModule("ZoneDB")
        if type(ZoneDB) ~= "table" or type(ZoneDB.GetUiMapIdByAreaId) ~= "function" then return nil end
        local pmap, px, py = ns.PlayerPos()
        local best, bestD, count = nil, nil, 0
        for areaId, list in pairs(spawns) do
            local map = ZoneDB:GetUiMapIdByAreaId(areaId)
            if type(map) == "number" and map > 0 and type(list) == "table" then
                for _, s in ipairs(list) do
                    local x, y = s[1], s[2]
                    if type(x) == "number" and type(y) == "number" and x > 0 and y > 0 then
                        count = count + 1
                        local d = 1e9
                        if map == pmap and px then d = (x / 100 - px) ^ 2 + (y / 100 - py) ^ 2 end
                        if not best or d < bestD then
                            best, bestD = { map = map, x = x, y = y }, d
                        end
                    end
                end
            end
        end
        if best then best.count = count end
        return best
    end)
    if ok and type(res) == "table" then
        res.source = "questie"
        return res
    end
    return nil
end

-- { map, x, y, source = "verified"|"seen"|"questie" } or nil.
function ns.BeastSpot(beast)
    local c = D.coords[beast.id]
    if type(c) == "table" and c.x and c.y then
        local map = c.map or ns.ZoneMapID(beast.zone)
        if map then return { map = map, x = c.x, y = c.y, source = c.verified and "verified" or "unverified" } end
    end
    local s = ns.db.seen[beast.id]
    if type(s) == "table" and s.map and s.x and s.y then
        return { map = s.map, x = s.x, y = s.y, source = "seen" }
    end
    return QuestieSpot(beast.id)
end

local function Round1(v) return math.floor(v * 10 + 0.5) / 10 end

-- Remember where you were standing when you targeted a beast from the data. That's within
-- targeting range of the beast, which is good enough to walk back to and is real, not guessed.
ns.On("PLAYER_TARGET_CHANGED", function()
    if not ns.isHunter or not ns.db then return end
    local id = ns.NpcId("target")
    local list = id and D.beastsById[id]
    if not list then return end
    if Safe(UnitIsDead, "target") then return end
    local map, x, y = ns.PlayerPos()
    if not map then return end
    local first = ns.db.seen[id] == nil
    ns.db.seen[id] = { map = map, x = Round1(x * 100), y = Round1(y * 100), t = time() }
    if first then
        ns.Debug("Saved where you saw", list[1].name, "(" .. Round1(x * 100) .. ", " .. Round1(y * 100) .. ")")
    end
    if ns.Guide and ns.Guide.OnBeastSeen then ns.Guide.OnBeastSeen(id) end
end)

-- Stable masters and pet trainers you've used: { map, x, y, name }.
local function RememberSpot(list, name)
    local map, x, y = ns.PlayerPos()
    if not map then return end
    x, y = Round1(x * 100), Round1(y * 100)
    for _, s in ipairs(list) do
        if s.map == map and math.abs(s.x - x) < 2 and math.abs(s.y - y) < 2 then
            if name then s.name = name end
            return
        end
    end
    list[#list + 1] = { map = map, x = x, y = y, name = name }
    ns.Debug("Remembered", name or "this spot", "at", x, y)
end

-- The closest entry of `lists` on the player's current map, or nil.
function ns.NearestSpot(...)
    local pmap, px, py = ns.PlayerPos()
    local zmap = ns.PlayerZoneMap()
    local best, bestD
    for i = 1, select("#", ...) do
        local list = select(i, ...)
        for _, s in ipairs(list or {}) do
            if s.map and s.x and s.y and (s.map == pmap or s.map == zmap) then
                local d = 0
                if px and s.map == pmap then d = (s.x / 100 - px) ^ 2 + (s.y / 100 - py) ^ 2 end
                if not best or d < bestD then best, bestD = s, d end
            end
        end
    end
    return best
end

---------------------------------------------------------------------------------------------
-- What you know (the hunter), and what the active pet knows
---------------------------------------------------------------------------------------------

function ns.AbilityByName(name)
    if type(name) ~= "string" then return nil end
    if D.abilities[name] then return name end
    local mapped = ns.AbilityNames[name]
    if mapped and D.abilities[mapped] then return mapped end
    local lower = name:lower()
    for _, n in ipairs(D.order) do
        if n:lower() == lower then return n end
    end
    return nil
end

function ns.KnownRank(ability)
    return ns.char.known[ability] or 0
end

function ns.SetKnown(ability, rank, why)
    ability = ns.AbilityByName(ability)
    if not ability then return end
    rank = tonumber(rank) or 1
    if (ns.char.known[ability] or 0) < rank then
        ns.char.known[ability] = rank
        ns.Debug("You know", ability, "rank", rank, "(" .. tostring(why) .. ")")
        if ns.Guide then ns.Guide.OnKnown(ability, rank) end
        if ns.ListChanged then ns.ListChanged() end
    end
end

local function RankFromText(s)
    if type(s) ~= "string" or ns.IsSecret(s) then return nil end
    return tonumber(s:match("(%d+)"))
end

-- Beast Training and the pet trainer both use the trainer window with trainer type "Pet".
-- Beast Training (no NPC) lists every pet skill you know; at a trainer NPC the rows marked
-- "used" are the ones you already know.
local function ScanTrainer()
    if not ns.isHunter then return end
    if not (C_Trainer and C_Trainer.GetTrainerType and Enum and Enum.TrainerType) then return end
    if Safe(C_Trainer.GetTrainerType) ~= Enum.TrainerType.Pet then return end
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local hasNpc = Safe(UnitExists, "npc") and true or false
    local n = Safe(GetNumTrainerServices) or 0
    local found = 0
    for i = 1, n do
        local ok, name, kind, _, _, sub = pcall(GetTrainerServiceInfo, i)
        if ok and type(name) == "string" and not ns.IsSecret(name) and not ns.IsSecret(kind) then
            local rank = RankFromText(sub) or RankFromText(name:match("%((.-)%)$")) or 1
            local ability = ns.AbilityByName(name) or ns.AbilityByName((name:gsub("%s*%(.-%)$", "")))
            ns.Debug("trainer row", i, name, tostring(sub), tostring(kind), ability and "" or "(not in data)")
            if ability and kind ~= "header" and (kind == "used" or not hasNpc) then
                ns.SetKnown(ability, rank, hasNpc and "trainer" or "Beast Training")
                found = found + 1
            end
        end
    end
    if hasNpc then RememberSpot(ns.db.petTrainers, Safe(UnitName, "npc")) end
    ns.char.scanned = time()
    ns.Debug("Trainer window read:", found, "known pet skills,", hasNpc and "at an NPC" or "Beast Training")
    if ns.Guide then ns.Guide.Poll() end
end

ns.On("TRAINER_SHOW", function() ns.After(0.3, ScanTrainer) end)
ns.On("TRAINER_UPDATE", ScanTrainer)

-- "You have learned a new spell: Bite (Rank 2)." The global strings are the client's own, so
-- the match works in any language; only the ability name itself has to be known.
local learnPatterns

local function BuildLearnPatterns()
    learnPatterns = {}
    local names = { "ERR_LEARN_SPELL_S", "ERR_LEARN_ABILITY_S", "ERR_LEARN_PASSIVE_S",
                    "ERR_PET_LEARN_SPELL_S", "ERR_PET_LEARN_ABILITY_S" }
    for _, g in ipairs(names) do
        local s = _G[g]
        if type(s) == "string" then
            local p = s:gsub("[%(%)%.%%%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%%s", "(.+)")
            learnPatterns[#learnPatterns + 1] = { pat = "^" .. p .. "$", pet = g:find("PET", 1, true) and true or false }
        end
    end
end

ns.On("CHAT_MSG_SYSTEM", function(msg)
    if not ns.isHunter or type(msg) ~= "string" or ns.IsSecret(msg) then return end
    if not learnPatterns then BuildLearnPatterns() end
    for _, lp in ipairs(learnPatterns) do
        local what = msg:match(lp.pat)
        if what then
            local spellID = tonumber(what:match("|Hspell:(%d+)"))
            local text = what:match("%[(.-)%]") or what
            local rank = RankFromText(text:match("%((.-)%)"))
            local ability = ns.AbilityByName((text:gsub("%s*%(.-%)%s*$", "")))
            if ability then
                if not rank and spellID and C_Spell and C_Spell.GetSpellSubtext then
                    rank = RankFromText(Safe(C_Spell.GetSpellSubtext, spellID))
                end
                ns.Debug("learn message:", text, "rank", tostring(rank), lp.pet and "(pet)" or "(you)")
                if lp.pet then
                    if ns.Guide then ns.Guide.OnPetLearned(ability, rank) end
                else
                    local g = ns.char.guide
                    if not rank and g and g.ability == ability then rank = g.rank end
                    ns.SetKnown(ability, rank or math.max(1, ns.KnownRank(ability)), "chat")
                end
            end
            return
        end
    end
end)

-- The active pet: { name, level, family, skills = { [ability] = rank } } or nil.
function ns.PetInfo()
    if not Safe(UnitExists, "pet") then return nil end
    local family = Safe(UnitCreatureFamily, "pet")
    if family and ns.FamilyNames[family] then family = ns.FamilyNames[family] end
    local pet = {
        name = Safe(UnitName, "pet"),
        level = Safe(UnitLevel, "pet"),
        family = family,
        guid = Safe(UnitGUID, "pet"),
        npcId = ns.NpcId("pet"),   -- the beast it was tamed from ("Pet-0-...-<npcId>-...")
        skills = {},
    }
    local SB = C_SpellBook
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    if SB and SB.HasPetSpells and SB.GetSpellBookItemName and bank then
        local n = Safe(SB.HasPetSpells)
        if type(n) == "number" then
            for i = 1, n do
                local ok, name, sub = pcall(SB.GetSpellBookItemName, i, bank)
                if ok and type(name) == "string" and not ns.IsSecret(name) then
                    local ability = ns.AbilityByName(name)
                    if ability then
                        local rank = RankFromText(sub) or 1
                        if rank > (pet.skills[ability] or 0) then pet.skills[ability] = rank end
                    end
                end
            end
        end
    end
    return pet
end

-- status: "nopet" | "has" | "cannot" | "level" | "can" | "unknown", plus a sentence for the pop-up.
function ns.PetVerdict(ability, rank)
    local ab = D.abilities[ability]
    local r = ab and ab.ranks[rank]
    if not r then return "unknown", "" end
    local pet = ns.PetInfo()
    if not pet then return "nopet", L["You have no active pet out."] end
    local fam = pet.family or L["unknown family"]
    local label = ability .. " R" .. rank
    if (pet.skills[ability] or 0) >= rank then
        return "has", string.format(L["Your pet (%s) already knows %s."], fam, label)
    end
    local can = D.FamilyCanLearn(ab, pet.family)
    if can == nil then
        return "unknown", L["Your pet's family couldn't be read, so I can't tell if it can learn this."]
    end
    if not can then
        return "cannot", string.format(L["Your pet (%s) CANNOT learn %s: wrong family."], fam, label)
    end
    if type(pet.level) == "number" and pet.level < r.level then
        return "level", string.format(L["Your pet (%s, level %d) CANNOT learn %s yet: it needs pet level %d."],
            fam, pet.level, label, r.level)
    end
    local cost = r.tp > 0 and string.format(L[" It costs %d training points."], r.tp) or ""
    return "can", string.format(L["Your pet (%s) CAN learn %s."], fam, label) .. cost
end

---------------------------------------------------------------------------------------------
-- What you qualify for
---------------------------------------------------------------------------------------------

local function BeastUsable(b, level)
    if b.minLevel > level then return false end
    if b.instance and not ns.db.includeDungeon then return false end
    return true
end

-- The highest rank of an ability you could get right now, or nil.
function ns.BestRank(ab, level)
    for rank = #ab.ranks, 1, -1 do
        local r = ab.ranks[rank]
        if r.level <= level then
            if ab.source == "trainer" then return rank end
            for _, b in ipairs(r.beasts) do
                if BeastUsable(b, level) then return rank end
            end
        end
    end
    return nil
end

-- Beasts that teach a rank and that you can tame now, best first: in your zone, then ones with
-- a known spot, then lowest level. Also returns how many are above your level.
function ns.BeastsFor(ability, rank)
    local ab = D.abilities[ability]
    local r = ab and ab.ranks[rank]
    local out, tooHigh = {}, 0
    if not r then return out, tooHigh end
    local level = ns.PlayerLevel()
    for _, b in ipairs(r.beasts) do
        if b.minLevel > level then
            tooHigh = tooHigh + 1
        elseif BeastUsable(b, level) then
            out[#out + 1] = b
        end
    end
    local inZone, hasSpot = {}, {}
    for _, b in ipairs(out) do
        inZone[b] = ns.BeastInZone(b) and 1 or 0
        hasSpot[b] = ns.BeastSpot(b) and 1 or 0
    end
    table.sort(out, function(a, b)
        if inZone[a] ~= inZone[b] then return inZone[a] > inZone[b] end
        if (a.suspect and 1 or 0) ~= (b.suspect and 1 or 0) then return not a.suspect end
        if hasSpot[a] ~= hasSpot[b] then return hasSpot[a] > hasSpot[b] end
        if a.minLevel ~= b.minLevel then return a.minLevel < b.minLevel end
        return a.name < b.name
    end)
    return out, tooHigh, inZone
end

-- Zones with a beast for this rank you can tame now (in BeastsFor order), and whether one is
-- in your zone. Trainer skills and ranks with no usable beast give an empty list.
function ns.SkillZones(ability, rank)
    local beasts, _, inZone = ns.BeastsFor(ability, rank)
    local zones, seen, here = {}, {}, false
    for _, b in ipairs(beasts) do
        if inZone[b] == 1 then here = true end
        if b.zone and not seen[b.zone] then
            seen[b.zone] = true
            zones[#zones + 1] = b.zone
        end
    end
    return zones, here
end

-- "Remind me in <zone>": stay quiet about this skill until you're in a zone where it's taught.
-- beastId (optional) is the beast you had picked in the guide, picked again when you start.
function ns.RemindInZone(ability, rank, zones, beastId)
    zones = zones or ns.SkillZones(ability, rank)
    if #zones == 0 then return false end
    ns.char.waiting[ability] = { rank = rank, zones = zones, beastId = beastId }
    ns.ListChanged()
    ns.Print(string.format(L["I'll remind you about %s when you're in %s."],
        ability .. " " .. string.format(L["Rank %d"], rank), ns.ZoneList(zones)))
    return true
end

local function InAnyZone(zones)
    for _, z in ipairs(zones or {}) do
        if ns.InZone(z) then return true end
    end
    return false
end

-- Everything you could learn now and don't know yet, most relevant first.
function ns.Candidates()
    local level = ns.PlayerLevel()
    local out = {}
    local pet = ns.PetInfo()
    for _, name in ipairs(D.order) do
        local ab = D.abilities[name]
        if ab.source ~= "trainer" or ns.db.includeTrainer then
            local rank = ns.BestRank(ab, level)
            if rank and rank > ns.KnownRank(name) and rank > (ns.char.dismissed[name] or 0) then
                local petCan = pet and D.FamilyCanLearn(ab, pet.family) or nil
                if not (ns.db.onlyMyFamily and pet and petCan == false) then
                    local here = false
                    if ab.source == "tame" then
                        for _, b in ipairs(ab.ranks[rank].beasts) do
                            if BeastUsable(b, level) and ns.BeastInZone(b) then here = true; break end
                        end
                    end
                    local score = (here and 100 or 0) + (petCan and 50 or 0)
                        + (ab.ranks[rank].level == level and 25 or 0)
                        + (ab.source == "tame" and 5 or 0) + (ab.passive and 0 or 2)
                    out[#out + 1] = { ability = name, rank = rank, inZone = here, petCan = petCan, score = score }
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.ability < b.ability
    end)
    return out
end

local shown = {}        -- this session: pop-ups already shown
local snoozeUntil = {}  -- "Remind me later", per skill
local quietUntil = 0    -- ...and no other announcement either until then

function ns.Snooze(ability, rank)
    quietUntil = (GetTime and GetTime() or 0) + 15 * 60
    snoozeUntil[ability .. ":" .. rank] = quietUntil
end

function ns.Dismiss(ability, rank)
    ns.char.dismissed[ability] = rank
    ns.char.waiting[ability] = nil
    ns.ListChanged()
end

-- The skill list window shows what changed (it only redraws while it's open).
function ns.ListChanged()
    if ns.UI and ns.UI.RefreshList then ns.UI.RefreshList() end
end

-- "Ignore": never announce any rank of it. Stop ignoring also drops a "Remind me in <zone>".
function ns.Ignore(ability)
    local ab = D.abilities[ability]
    if not ab then return end
    ns.Dismiss(ability, #ab.ranks)
end

function ns.Unignore(ability)
    ns.char.dismissed[ability] = nil
    ns.char.waiting[ability] = nil
    ns.ListChanged()
end

-- Everything the skill list needs to know about one skill:
--   known   = rank you know (0 = none), best = best rank you can get now (nil = none yet)
--   next    = the first rank above what you know, and nextLevel = the level it needs
--   state   = "guide" | "new" | "ignored" | "waiting" | "known" | "later" | "max"
--   dismissed = rank it's skipped up to (or nil), ignored = true when every rank is skipped
--   waiting = the "Remind me in <zone>" entry, inZone = a beast for best is in your zone
function ns.SkillStatus(ability)
    local ab = D.abilities[ability]
    if not ab then return nil end
    local level = ns.PlayerLevel()
    local st = { ability = ability, known = ns.KnownRank(ability), best = ns.BestRank(ab, level) }
    st.dismissed = ns.char.dismissed[ability]
    st.ignored = st.dismissed ~= nil and st.dismissed >= #ab.ranks
    st.waiting = ns.char.waiting[ability]
    if st.known < #ab.ranks then
        st.next = st.known + 1
        st.nextLevel = ab.ranks[st.next].level
    end
    if st.best and ab.source == "tame" then
        local _, here = ns.SkillZones(ability, st.best)
        st.inZone = here
    end
    local g = ns.char.guide
    local new = st.best and st.best > st.known
    if g and g.ability == ability then st.state = "guide"
    elseif st.ignored or (new and st.dismissed and st.dismissed >= st.best) then st.state = "ignored"
    elseif new and st.waiting then st.state = "waiting"
    elseif new then st.state = "new"
    elseif st.known >= #ab.ranks then st.state = "max"
    elseif st.known > 0 then st.state = "known"
    else st.state = "later" end
    return st
end

-- reason: "login" | "level" | "zone" | "subzone" | "guide" | "manual"
function ns.Check(reason)
    if not ns.isHunter or not ns.db or not ns.db.enabled then return end
    if ns.PlayerLevel() < 10 and reason ~= "manual" then return end   -- no pet before level 10
    local list = ns.Candidates()
    ns.candidates = list
    ns.Debug("check (" .. tostring(reason) .. "):", #list, "skills available")
    if #list == 0 then
        if reason == "manual" then ns.Print(L["Nothing new to learn right now."]) end
        return
    end
    if ns.char.guide and reason ~= "manual" then return end   -- a guide is running: don't interrupt
    if not ns.db.popup and reason ~= "manual" then return end
    local zoneOnly = reason == "zone" or reason == "subzone"
    local zone = ns.PlayerZoneName() or "?"
    local now = GetTime and GetTime() or 0

    -- "Remind me in <zone>": you've arrived. This wins over "Remind me later".
    local waiting = ns.char.waiting
    for _, c in ipairs(list) do
        local w = waiting[c.ability]
        if w and (w.rank or 0) < c.rank then
            waiting[c.ability] = nil   -- a higher rank is out now: that's a new announcement
        elseif w and reason ~= "manual" and InAnyZone(w.zones) then
            waiting[c.ability] = nil
            c.beastId = w.beastId
            c.arrived = zone
            local key = c.ability .. ":" .. c.rank
            shown[key], shown[key .. "@" .. zone] = true, true
            ns.RunOOC(function()
                if ns.UI and ns.UI.ShowPopup then ns.UI.ShowPopup(c, #list - 1) end
            end)
            return
        end
    end

    if now < quietUntil and reason ~= "manual" then return end   -- "Remind me later" is still running
    for _, c in ipairs(list) do
        local key = c.ability .. ":" .. c.rank
        local skey = zoneOnly and (key .. "@" .. zone) or key
        local ok = reason == "manual"
            or (not waiting[c.ability] and (not zoneOnly or c.inZone) and not shown[skey] and (snoozeUntil[key] or 0) <= now)
        if ok then
            shown[skey] = true
            shown[key] = true
            local others = #list - 1
            ns.RunOOC(function()
                if ns.UI and ns.UI.ShowPopup then ns.UI.ShowPopup(c, others) end
            end)
            return
        end
    end
    if reason == "manual" then ns.Print(L["Nothing new to learn right now."]) end
end

---------------------------------------------------------------------------------------------
-- The guide
---------------------------------------------------------------------------------------------
-- State lives in ns.char.guide so it survives /reload and logging out:
--   { ability, rank, steps = { "stable", "pick", ... }, step = index, beastId, knownPets, stableSeen }
-- Steps: stable (put the current pet away), pick (choose a beast), travel (go and tame it),
--        learn (fight until you learn the skill), trainer (visit the pet trainer),
--        teach (teach it to the pet you want with Beast Training).

local G = {}
ns.Guide = G

local function State() return ns.char and ns.char.guide end

function G.Active() return State() ~= nil end

function G.StepId()
    local g = State()
    return g and g.steps[g.step] or nil
end

function G.Beast()
    local g = State()
    if not g or not g.beastId then return nil end
    for _, b in ipairs(D.beastsById[g.beastId] or {}) do
        if b.ability == g.ability and b.rank == g.rank then return b end
    end
    return nil
end

local function Refresh()
    if ns.UI and ns.UI.RefreshGuide then ns.RunOOC(ns.UI.RefreshGuide) end
    ns.ListChanged()
end

-- Point the arrow at whatever the current step needs, or clear it.
local function Aim()
    local g = State()
    if not g or not ns.Nav then return end
    local id = g.steps[g.step]
    if g.paused then
        ns.Nav.Clear(true)
    elseif id == "stable" then
        local s = ns.NearestSpot(D.stableMasters, ns.db.stables)
        if s then ns.Nav.Set(s.map, s.x, s.y, s.name or L["Stable master"], { keep = true }) else ns.Nav.Clear(true) end
    elseif id == "trainer" then
        local s = ns.NearestSpot(D.petTrainers, ns.db.petTrainers)
        if s then ns.Nav.Set(s.map, s.x, s.y, s.name or L["Pet trainer"], { keep = true }) else ns.Nav.Clear(true) end
    elseif id == "travel" then
        local b = G.Beast()
        local spot = b and ns.BeastSpot(b)
        if spot then
            ns.Nav.Set(spot.map, spot.x, spot.y, b.name, { keep = true, source = spot.source })
        else
            ns.Nav.Clear(true)
        end
    else
        ns.Nav.Clear(true)
    end
end

G.Aim = Aim

-- Pets you already had while the guide ran, so taking one out of the stable later isn't
-- mistaken for the beast you just tamed. Known by name and family: on Forever a pet's GUID
-- changes every time it's called and doesn't hold the tamed beast's NPC id (it's always 165189).
local function PetKey(pet)
    if not pet then return nil end
    return (pet.name or "?") .. "|" .. (pet.family or "?")
end

local function RememberPet(g)
    local key = PetKey(ns.PetInfo())
    if key then
        g.knownPets = g.knownPets or {}
        g.knownPets[key] = true
    end
end

local function OldPet(g, key)
    return g.knownPets ~= nil and g.knownPets[key] == true
end

-- Does a pet tamed from this NPC teach the guide's rank? nil when the NPC isn't known.
function G.Teaches(npcId)
    local g = State()
    local r = g and D.abilities[g.ability] and D.abilities[g.ability].ranks[g.rank]
    if not r or type(npcId) ~= "number" then return nil end
    for _, b in ipairs(r.beasts) do
        if b.id == npcId then return true end
    end
    return false
end

-- Is this pet family one of the beasts that teach the guide's rank?
local function TeachingFamily(g, family)
    local r = D.abilities[g.ability] and D.abilities[g.ability].ranks[g.rank]
    if not r or not family then return false end
    for _, b in ipairs(r.beasts) do
        if b.family == family then return true end
    end
    return false
end

local function Enter()
    local g = State()
    if not g then return end
    local id = g.steps[g.step]
    if g.paused then
        -- a step moved on (by you or by itself): you're playing it, so bring the guide back
        g.paused = nil
        if ns.UI and ns.UI.ShowGuide then ns.RunOOC(function() ns.UI.ShowGuide(true) end) end
    end
    if id == "stable" then
        g.stableSeen, g.released = nil, nil
    elseif id == "pick" then
        if not G.Beast() then
            local list = ns.BeastsFor(g.ability, g.rank)
            g.beastId = list[1] and list[1].id or nil
        end
    elseif id == "travel" then
        RememberPet(g)
    end
    Aim()
    Refresh()
    G.Poll()
end

function G.Stop(quiet)
    if not State() then return end
    ns.char.guide = nil
    if ns.Nav then ns.Nav.Clear(true) end
    if not quiet then ns.Print(L["Guide stopped."]) end
    Refresh()
end

local function Finish()
    local g = State()
    if not g then return end
    ns.Print(string.format(L["Done: %s rank %d. Nice work."], g.ability, g.rank))
    if ns.db.sound and PlaySound and SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE then
        pcall(PlaySound, SOUNDKIT.IG_QUEST_LIST_COMPLETE)
    end
    ns.char.guide = nil
    if ns.Nav then ns.Nav.Clear(true) end
    Refresh()
    ns.After(3, function() ns.Check("guide") end)
end

function G.Next()
    local g = State()
    if not g then return end
    if g.step >= #g.steps then return Finish() end
    g.step = g.step + 1
    Enter()
end

function G.Back()
    local g = State()
    if not g or g.step <= 1 then return end
    g.step = g.step - 1
    Enter()
end

-- Completes the current step only if it is the one named.
local function Complete(id)
    if G.StepId() == id then
        ns.Debug("step done:", id)
        G.Next()
    end
end

-- mode "pet": skip the taming steps and go straight to teaching the current pet.
function G.Start(ability, rank, mode, beastId)
    local ab = D.abilities[ability]
    if not ab or not ab.ranks[rank] then return end
    ns.char.waiting[ability] = nil
    local steps = {}
    local known = ns.KnownRank(ability) >= rank
    if known or mode == "pet" then
        if not known and ab.source == "trainer" then steps[#steps + 1] = "trainer" end
        steps[#steps + 1] = "teach"
    elseif ab.source == "trainer" then
        steps = { "trainer", "teach" }
    else
        if ns.PetInfo() then steps[#steps + 1] = "stable" end
        steps[#steps + 1] = "pick"
        steps[#steps + 1] = "travel"
        steps[#steps + 1] = "learn"
        steps[#steps + 1] = "teach"
    end
    ns.char.guide = { ability = ability, rank = rank, steps = steps, step = 1, mode = mode, beastId = beastId }
    Enter()
    if ns.UI and ns.UI.ShowGuide then ns.RunOOC(function() ns.UI.ShowGuide(true) end) end
end

-- On the pick and travel steps: a warning when the beast(s) aren't in your zone, and the zones
-- "Remind me there" would wait for. nil when there's nothing to warn about.
function G.ZoneWarning()
    local g = State()
    if not g then return nil end
    local id = g.steps[g.step]
    local here = ns.PlayerZoneName()
    local b = G.Beast()
    if id == "travel" or (id == "stable" and b) then
        if not b or ns.BeastInZone(b) then return nil end
        return string.format(L["Not in %s: this one is in %s."], here or L["this zone"], b.zone), { b.zone }
    elseif id == "pick" or id == "stable" then
        local zones, inZone = ns.SkillZones(g.ability, g.rank)
        if inZone or #zones == 0 then return nil end
        return string.format(L["None in %s. They're in %s."], here or L["this zone"], ns.ZoneList(zones)), zones
    end
    return nil
end

local SNOOZE = 15 * 60
local function Now() return time and time() or (GetTime and GetTime() or 0) end

-- The guide's snooze button: put the guide away without losing its progress. When the beast is
-- in another zone it comes back when you get there; otherwise after 15 minutes.
-- State: g.paused = { zones = {...} } or { untilTime = <time()> }.
function G.Snooze()
    local g = State()
    if not g then return end
    local _, zones = G.ZoneWarning()
    if zones then
        g.paused = { zones = zones }
        ns.Print(string.format(L["Guide put away. It comes back when you're in %s (or /epm guide)."], ns.ZoneList(zones)))
    else
        g.paused = { untilTime = Now() + SNOOZE }
        ns.Print(L["Guide put away for 15 minutes (or /epm guide)."])
        ns.After(SNOOZE + 1, function() G.CheckPause() end)
    end
    if ns.Nav then ns.Nav.Clear(true) end
    if ns.UI and ns.UI.HideGuide then ns.RunOOC(ns.UI.HideGuide) end
end

function G.Paused()
    local g = State()
    return g ~= nil and g.paused ~= nil
end

function G.Unpause(msg)
    local g = State()
    if not g or not g.paused then return end
    g.paused = nil
    if msg then ns.Print(msg) end
    if ns.UI and ns.UI.ShowGuide then ns.RunOOC(function() ns.UI.ShowGuide(true) end) end
    G.Aim()
end

-- Brings a snoozed guide back when you've reached the zone or the time is up.
function G.CheckPause()
    local g = State()
    local p = g and g.paused
    if not p then return end
    if p.zones and InAnyZone(p.zones) then
        G.Unpause(string.format(L["You're in %s: back to your %s guide."], ns.PlayerZoneName() or p.zones[1], g.ability))
    elseif p.untilTime and Now() >= p.untilTime then
        G.Unpause(string.format(L["Back to your %s guide."], g.ability))
    end
end

function G.SelectBeast(beast)
    local g = State()
    if not g or not beast then return end
    g.beastId = beast.id
    Aim()
    Refresh()
end

-- Checks that can complete the current step by themselves. Called from the events below.
function G.Poll()
    local g = State()
    if not g then return end
    local id = g.steps[g.step]
    if id == "stable" then
        RememberPet(g)
        if not Safe(UnitExists, "pet") and (g.stableSeen or g.released) then Complete("stable") end
    elseif id == "travel" then
        -- Done when your pet knows the skill (a freshly tamed beast keeps its skills), or when a
        -- pet you didn't have before shows up and it's a beast that teaches it. Getting an old
        -- pet back from the stable doesn't count.
        local pet = ns.PetInfo()
        local key = PetKey(pet)
        if pet and (pet.skills[g.ability] or 0) >= g.rank then
            Complete("travel")
        elseif key and not OldPet(g, key) then
            if G.Teaches(pet.npcId) or TeachingFamily(g, pet.family) then
                Complete("travel")
            else
                g.warned = g.warned or {}
                if not g.warned[key] then
                    g.warned[key] = true
                    ns.Print(string.format(L["%s doesn't teach %s rank %d. Tame one of the beasts in the guide's list."],
                        pet.name or L["That pet"], g.ability, g.rank))
                end
            end
        end
    elseif id == "pick" then
        RememberPet(g)
    elseif id == "learn" or id == "trainer" then
        if ns.KnownRank(g.ability) >= g.rank then Complete(id) end
    elseif id == "teach" then
        local pet = ns.PetInfo()
        if pet and (pet.skills[g.ability] or 0) >= g.rank then Complete("teach") end
    end
end

function G.OnKnown(ability, rank)
    local g = State()
    if g and g.ability == ability and rank >= g.rank then
        if g.steps[g.step] == "learn" or g.steps[g.step] == "trainer" then
            Complete(g.steps[g.step])
        elseif g.steps[g.step] ~= "teach" then
            -- learned early (for example from a different beast): jump to teaching
            for i, id in ipairs(g.steps) do
                if id == "teach" then g.step = i end
            end
            Enter()
        end
    end
end

function G.OnPetLearned(ability, rank)
    local g = State()
    if g and g.ability == ability and (not rank or rank >= g.rank) then Complete("teach") end
end

function G.OnBeastSeen(id)
    local g = State()
    if g and g.beastId == id and g.steps[g.step] == "travel" then Refresh() end
end

function G.Resume()
    local g = State()
    if not g then return end
    local ab = D.abilities[g.ability]
    if not ab or not ab.ranks[g.rank] or type(g.steps) ~= "table" or not g.steps[g.step] then
        ns.char.guide = nil
        return
    end
    g.oldPets, g.petGuid = nil, nil   -- GUID-based, from 0.1.0: those GUIDs change every summon
    if g.paused then
        -- snoozed: stays away until its zone or time; a timed snooze outlives a /reload too
        if g.paused.untilTime then
            ns.After(math.max(1, g.paused.untilTime - Now() + 1), function() G.CheckPause() end)
        end
        Aim()
        G.CheckPause()
        G.Poll()
        return
    end
    -- panel first: if anything about the arrow goes wrong, the guide is still on screen
    if ns.UI and ns.UI.ShowGuide then ns.RunOOC(function() ns.UI.ShowGuide(true) end) end
    Aim()
    G.Poll()
end

-- Title and text of a step, for the panel.
function G.Describe(id)
    local g = State()
    if not g then return "", "" end
    local ab = D.abilities[g.ability]
    local r = ab.ranks[g.rank]
    local label = g.ability .. " " .. string.format(L["Rank %d"], g.rank)
    if id == "stable" then
        local s = ns.NearestSpot(D.stableMasters, ns.db.stables)
        local where = s and string.format(L["The arrow points to %s."], s.name or L["a stable master you've used"])
            or L["I don't know a stable master in this zone yet: look for one beside an inn. I'll remember every stable master you open."]
        return L["Stable your current pet"],
            L["You need an empty pet slot to tame the beast. Talk to a stable master and put your pet away, or release it if you don't want to keep it."]
            .. " " .. where .. "\n" .. L["Forever allows 3 pets: 1 with you and 2 in the stable, so keep one stable slot free."]
    elseif id == "pick" then
        return L["Pick a beast to tame"],
            string.format(L["These beasts know %s and are tameable at your level. Click one, then Next."], label)
    elseif id == "travel" then
        local b = G.Beast()
        if not b then return L["Go and tame it"], L["No beast selected. Go back and pick one."] end
        local spot = ns.BeastSpot(b)
        local where
        if spot then
            local src = spot.source == "verified" and L["a verified spot"]
                or spot.source == "seen" and L["where you last targeted one"]
                or spot.source == "questie" and L["a Questie spawn point"] or L["an unverified spot"]
            where = string.format(L["Follow the arrow to %s (%.1f, %.1f in %s)."], src, spot.x, spot.y,
                ns.MapName(spot.map) or b.zone)
        else
            where = string.format(L["No coordinates for this beast yet, so there's no arrow: go to %s and look for it. When you target one I'll save the spot."], b.zone)
        end
        local inst = b.instance and (" " .. string.format(L["It's inside a %s."], b.instance)) or ""
        local odd = b.suspect and (" " .. L["Petopia's entry for this beast looks wrong; it may not teach this rank."]) or ""
        return string.format(L["Tame %s"], b.name),
            string.format(L["%s, %s, level %d-%d, %s."], b.name, b.family, b.minLevel, b.maxLevel, b.zone)
            .. inst .. odd .. "\n" .. where .. "\n" .. L["Then use Tame Beast on it."]
    elseif id == "learn" then
        return string.format(L["Learn %s from it"], label),
            L["Fight with your new pet until you see \"You have learned a new spell\". It can take several fights. Tips: let it attack on its own, turn off its other skills (Growl too), and keep it happy."]
            .. "\n" .. L["Prowl and Furious Howl can be learned out of combat by having the pet use them."]
    elseif id == "trainer" then
        local s = ns.NearestSpot(D.petTrainers, ns.db.petTrainers)
        local where = s and string.format(L["The arrow points to %s."], s.name or L["a pet trainer you've used"])
            or L["I don't know a pet trainer here yet. They stand near the hunter trainer in every capital; ask a guard. I'll remember each one you visit."]
        return L["Visit a pet trainer"],
            string.format(L["%s is taught by pet trainers (not the hunter trainer)."], label) .. " " .. where
    elseif id == "teach" then
        local status, verdict = ns.PetVerdict(g.ability, g.rank)
        local known = ns.KnownRank(g.ability) >= g.rank
        local first = known and "" or (L["You don't know this skill yourself yet, so Beast Training won't list it until you learn it."] .. "\n")
        return string.format(L["Teach %s to your pet"], label),
            first .. L["Call the pet you want to keep (get it from the stable if you put it away). Open Beast Training (spellbook, General tab), pick the skill and click Train."]
            .. "\n" .. verdict .. (status == "has" and "" or ("\n" .. L["Click Next when it's done; I also notice by myself."]))
    end
    return "", ""
end

-- Events that can move the guide forward
ns.On("UNIT_PET", function(unit)
    if unit == "player" then ns.After(0.5, G.Poll) end
end)
ns.On("PET_STABLE_SHOW", function()
    if not ns.isHunter or not ns.db then return end
    RememberSpot(ns.db.stables, Safe(UnitName, "npc"))
    local g = State()
    if g then g.stableSeen = true end
end)
-- Releasing the pet (the stable's Release button or the pet frame's menu) also frees the slot.
-- Both end in C_PetInfo.PetAbandon (older clients: PetAbandon). A post-hook only listens: it
-- runs after Blizzard's call and changes nothing, so it can't taint it.
local function OnRelease()
    local g = State()
    if g and g.steps[g.step] == "stable" then
        g.released = true
        ns.Debug("pet released")
        ns.After(0.5, G.Poll)
    end
end
if hooksecurefunc then
    if C_PetInfo and C_PetInfo.PetAbandon then hooksecurefunc(C_PetInfo, "PetAbandon", OnRelease) end
    if PetAbandon then hooksecurefunc("PetAbandon", OnRelease) end
end
ns.On("PET_STABLE_UPDATE", function() ns.After(0.3, G.Poll) end)
ns.On("PET_STABLE_CLOSED", function() ns.After(0.3, G.Poll) end)
ns.On("PET_BAR_UPDATE", function() G.Poll() end)
ns.On("SPELLS_CHANGED", function() G.Poll() end)

---------------------------------------------------------------------------------------------
-- Triggers
---------------------------------------------------------------------------------------------

ns.On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    InitDB()
end)

ns.On("PLAYER_LOGIN", function()
    if not ns.db then InitDB() end
    local class = select(2, UnitClass("player"))
    ns.isHunter = class == "HUNTER"
    if not ns.isHunter then return end   -- stays completely silent on other classes
    ns.After(4, function()
        G.Resume()
        ns.Check("login")
    end)
end)

ns.On("PLAYER_LEVEL_UP", function(level)
    if type(level) == "number" and not ns.IsSecret(level) then levelSeen = level end
    snoozeUntil, quietUntil = {}, 0
    ns.After(2, function() ns.Check("level"); ns.ListChanged() end)
end)

ns.On("ZONE_CHANGED_NEW_AREA", function()
    ns.After(2, function()
        Aim()
        G.CheckPause()
        ns.Check("zone")
        ns.ListChanged()
    end)
end)

local function Subzone() ns.After(1, function() G.CheckPause(); ns.Check("subzone") end) end
ns.On("ZONE_CHANGED", Subzone)
ns.On("ZONE_CHANGED_INDOORS", Subzone)

---------------------------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------------------------

local function ListAvailable()
    local list = ns.Candidates()
    if #list == 0 then return ns.Print(L["Nothing new to learn right now."]) end
    ns.Print(string.format(L["%d pet skills you can learn now:"], #list))
    for _, c in ipairs(list) do
        local ab = D.abilities[c.ability]
        local how
        if ab.source == "trainer" then
            how = L["pet trainer"]
        else
            local beasts = ns.BeastsFor(c.ability, c.rank)
            local b = beasts[1]
            how = b and string.format("%s (%d-%d, %s)%s", b.name, b.minLevel, b.maxLevel, b.zone,
                #beasts > 1 and string.format(L[" +%d more"], #beasts - 1) or "") or "?"
        end
        ns.Print(string.format("  |cffffffff%s R%d|r%s: %s", c.ability, c.rank, c.inZone and L[" |cff40ff40(this zone)|r"] or "", how))
    end
    ns.Print(L["Start one with /epm start <skill>."])
end

local function Export()
    local lines = {}
    local ids = {}
    for id in pairs(ns.db.seen) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local s = ns.db.seen[id]
        local b = D.beastsById[id] and D.beastsById[id][1]
        lines[#lines + 1] = string.format("    [%d] = { map = %d, x = %.1f, y = %.1f, verified = true },  -- %s, %s",
            id, s.map, s.x, s.y, b and b.name or "?", ns.MapName(s.map) or (b and b.zone) or "?")
    end
    for _, kind in ipairs({ "stables", "petTrainers" }) do
        for _, s in ipairs(ns.db[kind]) do
            lines[#lines + 1] = string.format("    -- %s: { map = %d, x = %.1f, y = %.1f, name = %q, verified = true },",
                kind == "stables" and "D.stableMasters" or "D.petTrainers", s.map, s.x, s.y, s.name or "")
        end
    end
    if #lines == 0 then return ns.Print(L["Nothing recorded yet. Target a beast from the data, or open a stable master."]) end
    if ns.UI and ns.UI.ShowCopy then
        ns.UI.ShowCopy(L["Recorded spots (paste into Data.lua, D.coords)"], table.concat(lines, "\n"))
    end
end

local HELP = {
    "/epm toggle - turn the addon on or off",
    "/epm list - the skill list: every pet skill, start a guide, your ignored skills",
    "/epm learnable - pet skills you can learn now, in chat",
    "/epm check - show the announcement for the best one",
    "/epm start <skill> [rank] - start a guide (for example /epm start bite)",
    "/epm guide - show or hide the guide panel (also brings back a snoozed guide)",
    "/epm next, /epm back, /epm stop - step through or stop the guide",
    "/epm clear - clear the waypoint and arrow",
    "/epm way <x> <y> - test waypoint on this map (0-100)",
    "/epm known <skill> [rank] - mark a skill as known; /epm forget <skill>",
    "/epm scan - how to read your known pet skills from the game",
    "/epm export - coordinates you've recorded, ready for Data.lua",
    "/epm reset - reset window positions and reminders; /epm reset all - also this character's progress",
    "/epm minimap - show or hide the minimap button",
    "/epm options - settings; /epm debug - debug messages; /epm discord - our Discord",
}

local function Slash(msg)
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S+)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if not ns.db then return end
    if not ns.isHunter and cmd ~= "discord" then
        return ns.Print(L["This addon is for hunters. It stays hidden on this character."])
    end

    if cmd == "" or cmd == "help" then
        ns.Print(string.format("v%s. %s", ns.Version(), L["Commands:"]))
        for _, line in ipairs(HELP) do ns.Print("  " .. line) end
    elseif cmd == "toggle" or cmd == "on" or cmd == "off" then
        if cmd == "toggle" then ns.db.enabled = not ns.db.enabled else ns.db.enabled = cmd == "on" end
        ns.Print(ns.db.enabled and L["Enabled."] or L["Disabled. No announcements until you turn it back on."])
        if not ns.db.enabled and ns.UI and ns.UI.HidePopup then ns.UI.HidePopup() end
    elseif cmd == "list" or cmd == "skills" then
        if ns.UI and ns.UI.ShowList then ns.RunOOC(function() ns.UI.ShowList(ns.AbilityByName(rest)) end) end
    elseif cmd == "learnable" then
        ListAvailable()
    elseif cmd == "check" or cmd == "popup" then
        ns.Check("manual")
    elseif cmd == "start" then
        local name, rank = rest:match("^(.-)%s*(%d*)$")
        local ability = ns.AbilityByName(name)
        if not ability then return ns.Print(L["Unknown skill. Try /epm list."]) end
        rank = tonumber(rank) or ns.BestRank(D.abilities[ability], ns.PlayerLevel())
        if not rank or not D.abilities[ability].ranks[rank] then
            return ns.Print(L["No rank of that skill is available at your level."])
        end
        G.Start(ability, rank)
    elseif cmd == "guide" or cmd == "show" then
        if not G.Active() then return ns.Print(L["No guide is running. Try /epm list."]) end
        if G.Paused() then return G.Unpause() end
        if ns.UI then ns.RunOOC(function() ns.UI.ShowGuide() end) end
    elseif cmd == "next" then
        G.Next()
    elseif cmd == "back" then
        G.Back()
    elseif cmd == "stop" then
        G.Stop()
    elseif cmd == "clear" then
        if ns.Nav then ns.Nav.Clear() end
    elseif cmd == "way" then
        local x, y = rest:match("^([%d%.]+)[,%s]+([%d%.]+)")
        x, y = tonumber(x), tonumber(y)
        local map = ns.PlayerPos()
        if not (x and y) then return ns.Print("/epm way 45.2 61.8") end
        if not map then return ns.Print(L["Your position isn't available here."]) end
        ns.Nav.Set(map, x, y, string.format("%.1f, %.1f", x, y))
    elseif cmd == "known" then
        local name, rank = rest:match("^(.-)%s*(%d*)$")
        local ability = ns.AbilityByName(name)
        if not ability then return ns.Print(L["Unknown skill. Try /epm list."]) end
        ns.SetKnown(ability, tonumber(rank) or #D.abilities[ability].ranks, "manual")
        ns.Print(string.format(L["Marked %s rank %d as known."], ability, ns.KnownRank(ability)))
    elseif cmd == "forget" then
        local ability = ns.AbilityByName(rest)
        if not ability then return ns.Print(L["Unknown skill. Try /epm list."]) end
        ns.char.known[ability] = nil
        ns.char.dismissed[ability] = nil
        ns.ListChanged()
        ns.Print(string.format(L["Forgot %s: it can be announced again."], ability))
    elseif cmd == "scan" then
        ns.Print(L["Open Beast Training (spellbook, General tab) with a pet out. I read your known pet skills from that window each time it opens."])
        local n = 0
        for _ in pairs(ns.char.known) do n = n + 1 end
        ns.Print(string.format(L["Known so far: %d skills."], n))
    elseif cmd == "export" then
        Export()
    elseif cmd == "reset" then
        ns.db.pos = {}
        shown, snoozeUntil, quietUntil = {}, {}, 0
        if rest:lower() == "all" then
            G.Stop(true)
            ns.char.known, ns.char.dismissed = {}, {}
            ns.Print(L["Reset window positions, reminders and this character's progress."])
        else
            ns.Print(L["Reset window positions and reminders."])
        end
        if ns.UI and ns.UI.ResetPositions then ns.UI.ResetPositions() end
        if ns.Nav and ns.Nav.ResetPosition then ns.Nav.ResetPosition() end
    elseif cmd == "minimap" then
        ns.db.minimapButton = not ns.db.minimapButton
        if ns.UI and ns.UI.UpdateMinimapButton then ns.UI.UpdateMinimapButton() end
        ns.Print(ns.db.minimapButton and L["Minimap button shown."] or L["Minimap button hidden. /epm minimap brings it back."])
    elseif cmd == "options" or cmd == "config" then
        if ns.Options then ns.RunOOC(ns.Options.Open) end
    elseif cmd == "debug" then
        ns.db.debug = not ns.db.debug
        ns.Print("Debug " .. (ns.db.debug and "on" or "off") .. ".")
        if ns.db.debug then
            local map, x, y = ns.PlayerPos()
            local pet = ns.PetInfo()
            ns.Print("interface", tostring((select(4, GetBuildInfo()))), "version", ns.Version(),
                "level", ns.PlayerLevel(), "zone", tostring(ns.PlayerZoneName()), "zoneMap", tostring(ns.PlayerZoneMap()))
            ns.Print("position", tostring(map), x and string.format("%.1f, %.1f", x * 100, y * 100) or "none",
                "facing", tostring(GetPlayerFacing and Safe(GetPlayerFacing)))
            ns.Print("pet", pet and (tostring(pet.name) .. ", " .. tostring(pet.family) .. ", level " .. tostring(pet.level)) or "none",
                "| Questie data:", type(_G.LibQuestieDB) == "table" and "yes" or "no")
        end
    elseif cmd == "discord" then
        if ns.UI and ns.UI.ShowCopy then
            ns.UI.ShowCopy(L["Join our Discord"], ns.DISCORD,
                L["Bug reports, ideas, help and release notes. Press Ctrl+C to copy the link."])
        end
        ns.Print("Discord: " .. ns.DISCORD)
    else
        ns.Print(L["Unknown command. /epm for the list."])
    end
end

SLASH_EASYPETMOVES1 = "/epm"
SLASH_EASYPETMOVES2 = "/easypetmoves"
SlashCmdList["EASYPETMOVES"] = Slash
