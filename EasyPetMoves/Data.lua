-- Easy Pet Moves: all pet ability data. This is the only file you need to edit to fix data.
--
-- Source: Petopia Forever, https://www.wow-petopia.com/forever/abilities.php (read 2026-12-02).
-- Petopia notes that much of this was gathered during the limited beta and is still being
-- corrected, so treat it as "best known", not final. NPC ids are the Wowhead Forever ids that
-- Petopia links to (https://www.wowhead.com/forever/npc=<id>).
--
-- IMPORTANT, what "level" means: Petopia lists the PET level a rank needs. A pet can't be a
-- higher level than you and you can't tame a beast above your level, so the addon treats a rank
-- as available to you when your level >= the rank's level AND some beast that teaches it is
-- tameable at your level.
--
-- Format
--   D.abilities["Name"] = {
--     source   = "tame" (learn by taming a beast that knows it) or "trainer" (pet trainer NPC),
--     families = "all" or a list of family names exactly as the game shows them on enUS,
--     ranks    = { R(petLevel, trainingPoints, "effect", { beasts }), ... }   -- index = rank
--   }
--   beast = { npcId, "Name", "Family", minLevel, maxLevel, "Zone", flag }
--     flag "D" = inside a dungeon, "R" = inside a raid, "?" = Petopia's entry looks wrong
--            (see TODO.md), nil = open world.
--
-- COORDINATES: Petopia has none, so none are shipped. D.coords below takes hand-checked spots.
-- Until a beast has one, the addon uses (in this order): a spot you saw the beast at yourself
-- (saved automatically when you target it), then Questie/QuestieDB spawn data if installed,
-- then no arrow at all, only the zone name. Nothing is ever guessed.

local _, ns = ...
local D = {}
ns.Data = D

D.SOURCE = "Petopia Forever (wow-petopia.com/forever), read 2026-12-02"

local function R(level, tp, effect, beasts)
    return { level = level, tp = tp, effect = effect, beasts = beasts or {} }
end

-- Hand-verified coordinates. [npcId] = { map = uiMapID or nil (nil = resolve from the zone name),
-- x = 0-100, y = 0-100, verified = true }. Paste lines from /epm export here once you've
-- checked them in game. Empty on purpose: see TODO.md.
D.coords = {
    -- [1765] = { x = 46.2, y = 71.5, verified = true },  -- example only, not real data
}

-- Stable masters and pet trainers. Same rule: nothing shipped unverified. The addon remembers
-- every stable master and pet trainer you open, per account, and points you back to them.
-- { map = uiMapID, x =, y =, name = "", verified = true }
D.stableMasters = {}
D.petTrainers = {}

D.abilities = {

---------------------------------------------------------------------------------------------
-- Learned from the pet trainer (all families)
---------------------------------------------------------------------------------------------
["Growl"] = { source = "trainer", families = "all", ranks = {
    R(1, 0, "Taunt"), R(10, 0, "Taunt"), R(20, 0, "Taunt"), R(30, 0, "Taunt"),
    R(40, 0, "Taunt"), R(50, 0, "Taunt"), R(60, 0, "Taunt"),
} },
["Great Stamina"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(1, 5, "+3 Stamina"), R(12, 10, "+5 Stamina"), R(18, 15, "+7 Stamina"), R(24, 25, "+10 Stamina"),
    R(30, 50, "+13 Stamina"), R(36, 75, "+17 Stamina"), R(42, 100, "+21 Stamina"),
    R(48, 125, "+26 Stamina"), R(54, 150, "+32 Stamina"), R(60, 185, "+40 Stamina"),
} },
["Natural Armor"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(1, 1, "+50 Armor"), R(12, 5, "+100 Armor"), R(18, 10, "+160 Armor"), R(24, 15, "+240 Armor"),
    R(30, 25, "+330 Armor"), R(36, 50, "+430 Armor"), R(42, 75, "+550 Armor"),
    R(48, 100, "+675 Armor"), R(54, 125, "+810 Armor"), R(60, 150, "+1000 Armor"),
} },
["Arcane Resistance"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(20, 5, "+30 Arcane Resistance"), R(30, 15, "+60"), R(40, 45, "+90"), R(50, 90, "+120"),
} },
["Fire Resistance"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(20, 5, "+30 Fire Resistance"), R(30, 15, "+60"), R(40, 45, "+90"), R(50, 90, "+120"),
} },
["Frost Resistance"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(20, 5, "+30 Frost Resistance"), R(30, 15, "+60"), R(40, 45, "+90"), R(50, 90, "+120"),
} },
["Nature Resistance"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(20, 5, "+30 Nature Resistance"), R(30, 15, "+60"), R(40, 45, "+90"), R(50, 90, "+120"),
} },
-- Petopia lists rank 4 at pet level 40 (the other resistances say 50). Probably a typo there.
["Shadow Resistance"] = { source = "trainer", families = "all", passive = true, ranks = {
    R(20, 5, "+30 Shadow Resistance"), R(30, 15, "+60"), R(40, 45, "+90"), R(40, 90, "+120"),
} },

---------------------------------------------------------------------------------------------
-- Learned by taming a beast that knows it
---------------------------------------------------------------------------------------------
["Bite"] = { source = "tame",
    families = { "Bat", "Bear", "Boar", "Carrion Bird", "Cat", "Crocolisk", "Fox", "Gorilla", "Hyena",
                 "Raptor", "Spider", "Tallstrider", "Turtle", "Wind Serpent", "Wolf", "Core Hound" },
    ranks = {
    R(1, 1, "7-9 damage", {
        { 250873, "Juvenile Vuldren", "Fox", 1, 1, "Zephras Isle" },
        { 1509, "Ragged Scavenger", "Wolf", 2, 3, "Tirisfal Glades" },
        { 1505, "Night Web Spider", "Spider", 3, 4, "Tirisfal Glades" },
        { 1688, "Night Web Matriarch", "Spider", 5, 5, "Tirisfal Glades" },
        { 1994, "Githyiss the Vile", "Spider", 5, 5, "Teldrassil" },
        { 30, "Forest Spider", "Spider", 5, 6, "Elwynn Forest" },
        { 2958, "Prairie Wolf", "Wolf", 5, 6, "Mulgore" },
        { 1138, "Snow Tracker Wolf", "Wolf", 6, 7, "Dun Morogh" },
        { 250868, "Vuldren", "Fox", 6, 6, "Zephras Isle" },
        { 2959, "Prairie Stalker", "Wolf", 7, 8, "Mulgore" },
        { 471, "Mother Fang", "Spider", 7, 7, "Elwynn Forest" },
        { 1922, "Gray Forest Wolf", "Wolf", 7, 8, "Elwynn Forest" },
        { 1999, "Webwood Venomfang", "Spider", 7, 8, "Teldrassil" },
        { 1131, "Winter Wolf", "Wolf", 7, 8, "Dun Morogh" },
        { 266851, "Ukorsbane", "Spider", 8, 8, "Durotar" },
        { 3110, "Dreadmaw Crocolisk", "Crocolisk", 9, 11, "Durotar" },
    }),
    R(8, 4, "16-18 damage", {
        { 1133, "Starving Winter Wolf", "Wolf", 8, 9, "Dun Morogh" },
        { 254589, "Vulgara the Insatiable", "Fox", 8, 8, "Zephras Isle" },
        { 1555, "Vicious Night Web Spider", "Spider", 9, 10, "Tirisfal Glades" },
        { 268530, "Bloodtalon Matriarch", "Raptor", 9, 9, "Durotar" },
        { 2960, "Prairie Wolf Alpha", "Wolf", 9, 10, "Mulgore" },
        { 118, "Prowler", "Wolf", 9, 10, "Elwynn Forest" },
        { 250874, "Vuldren Alpha", "Fox", 10, 10, "Zephras Isle" },
        { 1195, "Forest Lurker", "Spider", 10, 11, "Loch Modan" },
        { 1765, "Worg", "Wolf", 10, 11, "Silverpine Forest" },
        { 2001, "Giant Webwood Spider", "Spider", 10, 11, "Teldrassil" },
        { 1132, "Timber", "Wolf", 10, 10, "Dun Morogh" },
        { 834, "Coyote", "Wolf", 10, 11, "Westfall" },
        { 833, "Coyote Packleader", "Wolf", 11, 12, "Westfall" },
        { 7319, "Lady Sathrah", "Spider", 12, 12, "Teldrassil" },
        { 10359, "Sri'Skulk", "Spider", 13, 13, "Tirisfal Glades" },
        { 1693, "Loch Crocolisk", "Crocolisk", 14, 15, "Loch Modan" },
        { 3461, "Oasis Snapjaw", "Turtle", 15, 16, "The Barrens" },
        { 270693, "Daggerfang", "Crocolisk", 15, 15, "Loch Modan" },
        { 442, "Tarantula", "Spider", 15, 16, "Redridge Mountains" },
    }),
    R(16, 7, "24-28 damage", {
        { 1923, "Bloodsnout Worg", "Wolf", 16, 17, "Silverpine Forest" },
        { 4005, "Deepmoss Creeper", "Spider", 16, 17, "Stonetalon Mountains" },
        { 1185, "Wood Lurker", "Spider", 17, 18, "Loch Modan" },
        { 505, "Greater Tarantula", "Spider", 19, 20, "Redridge Mountains" },
        { 3823, "Ghostpaw Runner", "Wolf", 19, 20, "Ashenvale" },
        { 4006, "Deepmoss Webspinner", "Spider", 19, 20, "Stonetalon Mountains" },
        { 14266, "Shanda the Spinner", "Spider", 19, 19, "Loch Modan" },
        { 2172, "Strider Clutchmother", "Tallstrider", 20, 20, "Darkshore" },
        { 2350, "Forest Moss Creeper", "Spider", 20, 21, "Hillsbrad Foothills" },
        { 3653, "Kresh", "Turtle", 20, 20, "Wailing Caverns", "D" },
        { 569, "Green Recluse", "Spider", 21, 22, "Duskwood" },
        { 11921, "Besseleth", "Spider", 21, 21, "Stonetalon Mountains" },
        { 2476, "Large Loch Crocolisk", "Crocolisk", 22, 22, "Loch Modan" },
        { 4824, "Aku'mai Fisher", "Turtle", 23, 24, "Blackfathom Deeps", "D" },
        { 521, "Lupos", "Wolf", 23, 23, "Duskwood" },
        { 616, "Chatter", "Spider", 23, 23, "Redridge Mountains" },
        { 14279, "Creepthess", "Spider", 24, 24, "Hillsbrad Foothills" },
    }),
    R(24, 10, "31-37 damage", {
        { 1112, "Leech Widow", "Spider", 24, 24, "Wetlands" },
        { 2349, "Giant Moss Creeper", "Spider", 24, 25, "Hillsbrad Foothills" },
        { 628, "Black Ravager", "Wolf", 24, 25, "Duskwood" },
        { 1258, "Black Ravager Mastiff", "Wolf", 25, 26, "Duskwood" },
        { 2089, "Giant Wetlands Crocolisk", "Crocolisk", 25, 26, "Wetlands" },
        { 4887, "Ghamoo-ra", "Turtle", 25, 25, "Blackfathom Deeps", "D" },
        { 4825, "Aku'mai Snapjaw", "Turtle", 26, 27, "Blackfathom Deeps", "D" },
        { 260809, "Highland Tortoise", "Turtle", 26, 26, "Wetlands" },
        { 2348, "Elder Moss Creeper", "Spider", 26, 27, "Hillsbrad Foothills" },
        { 574, "Naraxis", "Spider", 27, 27, "Duskwood" },
        { 260803, "Highland Spider", "Spider", 27, 28, "Wetlands" },
        { 3825, "Ghostpaw Alpha", "Wolf", 27, 28, "Ashenvale" },
        { 3821, "Wildthorn Lurker", "Spider", 28, 29, "Ashenvale" },
        { 2408, "Snapjaw", "Turtle", 30, 31, "Hillsbrad Foothills" },
        { 14223, "Cranky Benj", "Turtle", 32, 32, "Alterac Mountains" },
    }),
    R(32, 13, "40-48 damage", {
        { 2563, "Plains Creeper", "Spider", 32, 33, "Arathi Highlands" },
        { 266862, "Juvenile Paletusk", "Boar", 33, 34, "Riverglades" },
        { 4143, "Sparkleshell Snapper", "Turtle", 34, 35, "Thousand Needles" },
        { 4341, "Drywallow Crocolisk", "Crocolisk", 35, 36, "Dustwallow Marsh" },
        { 4413, "Darkfang Spider", "Spider", 35, 36, "Dustwallow Marsh" },
        { 2565, "Giant Plains Creeper", "Spider", 35, 36, "Arathi Highlands" },
        { 2727, "Crag Coyote", "Wolf", 35, 36, "Badlands" },
        { 4411, "Darkfang Lurker", "Spider", 36, 37, "Dustwallow Marsh" },
        { 259267, "Plains Coyote", "Wolf", 36, 37, "Riverglades" },
        { 4396, "Mudrock Tortoise", "Turtle", 36, 37, "Dustwallow Marsh" },
        { 4343, "Drywallow Snapper", "Crocolisk", 37, 38, "Dustwallow Marsh" },
        { 258522, "Sootfur", "Wolf", 38, 38, "Riverglades" },
        { 4344, "Mottled Drywallow Crocolisk", "Crocolisk", 38, 39, "Dustwallow Marsh" },
        { 2753, "Barnabus", "Wolf", 38, 38, "Badlands" },
        { 4412, "Darkfang Creeper", "Spider", 38, 39, "Dustwallow Marsh" },
        { 268831, "Plains Prowler", "Wolf", 39, 40, "Riverglades" },
    }),
    R(40, 17, "49-59 damage", {
        { 14233, "Ripscale", "Crocolisk", 39, 39, "Dustwallow Marsh", "?" },
        { 4345, "Drywallow Daggermaw", "Crocolisk", 40, 41, "Dustwallow Marsh" },
        { 5286, "Longtooth Runner", "Wolf", 40, 41, "Feralas" },
        { 769, "Deathstrike Tarantula", "Spider", 40, 41, "Swamp of Sorrows" },
        { 1087, "Sawtooth Snapper", "Crocolisk", 41, 42, "Swamp of Sorrows" },
        { 4400, "Mudrock Snapjaw", "Turtle", 41, 42, "Dustwallow Marsh" },
        { 5356, "Snarler", "Wolf", 42, 42, "Feralas" },
        { 8211, "Old Cliff Jumper", "Wolf", 42, 42, "The Hinterlands" },
        { 263615, "Krek the Noxious", "Turtle", 42, 42, "Riverglades" },
        { 263380, "Ghostmaw", "Crocolisk", 42, 42, "Riverglades" },
        { 4841, "Deadmire", "Crocolisk", 45, 45, "Dustwallow Marsh" },
        { 8762, "Timberweb Recluse", "Spider", 47, 48, "Azshara" },
        { 8959, "Felpaw Wolf", "Wolf", 47, 48, "Felwood" },
        { 14339, "Death Howl", "Wolf", 49, 49, "Felwood" },
    }),
    R(48, 21, "66-80 damage", {
        { 8277, "Rekk'tilac", "Spider", 48, 48, "Searing Gorge" },
        { 2505, "Saltwater Snapjaw", "Turtle", 49, 50, "The Hinterlands" },
        { 8933, "Cave Creeper", "Spider", 50, 52, "Blackrock Depths", "D" },
        { 2681, "Vilebranch Raiding Wolf", "Wolf", 50, 51, "The Hinterlands" },
        { 3581, "Sewer Beast", "Crocolisk", 50, 50, "Stormwind City" },
        { 8961, "Felpaw Ravager", "Wolf", 51, 52, "Felwood" },
        { 8213, "Ironback", "Turtle", 51, 51, "The Hinterlands" },
        { 6585, "Uhk'loc", "Gorilla", 52, 52, "Un'Goro Crater" },
        { 1817, "Diseased Wolf", "Wolf", 53, 54, "Western Plaguelands" },
        { 1824, "Plague Lurker", "Spider", 54, 55, "Western Plaguelands" },
    }),
    R(56, 25, "81-99 damage", {
        { 9696, "Bloodaxe Worg", "Wolf", 56, 57, "Blackrock Spire", "D" },
        { 249225, "Ghostfang Alpha", "Wolf", 56, 57, "Mount Hyjal" },
        { 263935, "Old Rusthowl", "Wolf", 57, 58, "Mount Hyjal" },
        { 272392, "Giant Moonstrider", "Tallstrider", 60, 60, "Moonglade" },
    }),
} },

["Charge"] = { source = "tame", families = { "Boar" }, ranks = {
    R(1, 5, "Charge, 1 sec root, +66 attack power on the next attack", {
        { 3098, "Mottled Boar", "Boar", 1, 2, "Durotar" },
        { 1984, "Young Thistle Boar", "Boar", 1, 2, "Teldrassil" },
        { 1985, "Thistle Boar", "Boar", 2, 3, "Teldrassil" },
        { 2966, "Battleboar", "Boar", 3, 4, "Mulgore" },
        { 708, "Small Crag Boar", "Boar", 3, 3, "Dun Morogh" },
        { 2954, "Bristleback Battleboar", "Boar", 4, 5, "Mulgore" },
        { 113, "Stonetusk Boar", "Boar", 5, 6, "Elwynn Forest" },
        { 1125, "Crag Boar", "Boar", 5, 6, "Dun Morogh" },
        { 3099, "Dire Mottled Boar", "Boar", 6, 7, "Durotar" },
        { 1126, "Large Crag Boar", "Boar", 6, 7, "Dun Morogh" },
        { 524, "Rockhide Boar", "Boar", 7, 8, "Elwynn Forest" },
        { 390, "Porcine Entourage", "Boar", 7, 7, "Elwynn Forest" },
        { 1127, "Elder Crag Boar", "Boar", 7, 8, "Dun Morogh" },
        { 330, "Princess", "Boar", 9, 9, "Elwynn Forest" },
        { 1689, "Scarred Crag Boar", "Boar", 9, 10, "Dun Morogh" },
        { 3100, "Elder Mottled Boar", "Boar", 9, 10, "Durotar" },
        { 3225, "Corrupted Mottled Boar", "Boar", 10, 11, "Durotar" },
        { 1190, "Mountain Boar", "Boar", 10, 11, "Loch Modan" },
        { 119, "Longsnout", "Boar", 10, 11, "Elwynn Forest" },
    }),
    R(12, 9, "+130 attack power", {
        { 454, "Young Goretusk", "Boar", 12, 13, "Westfall" },
        { 1191, "Mangy Mountain Boar", "Boar", 14, 15, "Loch Modan" },
        { 157, "Goretusk", "Boar", 14, 15, "Westfall" },
        { 547, "Great Goretusk", "Boar", 16, 17, "Westfall" },   -- also in Redridge Mountains
        { 1192, "Elder Mountain Boar", "Boar", 16, 17, "Loch Modan" },
    }),
    R(24, 13, "+204 attack power", {
        { 4511, "Agam'ar", "Boar", 24, 25, "Razorfen Kraul", "D" },
        { 345, "Bellygrub", "Boar", 24, 24, "Redridge Mountains" },
        { 4514, "Raging Agam'ar", "Boar", 25, 26, "Razorfen Kraul", "D" },
        { 4512, "Rotting Agam'ar", "Boar", 27, 28, "Razorfen Kraul", "D" },
    }),
    R(36, 17, "+294 attack power", {
        { 258331, "Young Paletusk", "Boar", 36, 37, "Riverglades" },
        { 255851, "Mature Paletusk", "Boar", 38, 39, "Riverglades" },
    }),
    R(48, 21, "+430 attack power", {
        { 5992, "Ashmane Boar", "Boar", 48, 49, "Blasted Lands" },
        { 8303, "Grunter", "Boar", 50, 50, "Blasted Lands" },
    }),
    R(60, 25, "+520 attack power", {
        { 16117, "Plagued Swine", "Boar", 60, 60, "Eastern Plaguelands" },
    }),
} },

["Claw"] = { source = "tame",
    families = { "Bear", "Bird of Prey", "Carrion Bird", "Cat", "Crab", "Raptor", "Scorpid" },
    ranks = {
    R(1, 1, "4-6 damage", {
        { 3124, "Scorpid Worker", "Scorpid", 3, 3, "Durotar" },
        { 250926, "Scrawny Ursera", "Bear", 3, 4, "Zephras Isle" },
        { 3281, "Sarkoth", "Scorpid", 4, 4, "Durotar" },
        { 250937, "Ursera Scavenger", "Bear", 4, 4, "Zephras Isle" },
        { 1995, "Strigid Owl", "Bird of Prey", 5, 6, "Teldrassil" },
        { 251115, "Urs'anah", "Bear", 5, 5, "Zephras Isle" },
        { 3106, "Pygmy Surf Crawler", "Crab", 5, 6, "Durotar" },
        { 1196, "Ice Claw Bear", "Bear", 7, 8, "Dun Morogh" },
        { 250928, "Highlands Ursera", "Bear", 7, 8, "Zephras Isle" },
        { 1129, "Black Bear", "Bear", 7, 7, "Dun Morogh" },
        { 2970, "Swoop", "Carrion Bird", 7, 9, "Mulgore" },
    }),
    R(8, 4, "8-12 damage", {
        { 1997, "Strigid Hunter", "Bird of Prey", 8, 9, "Teldrassil" },
        { 822, "Young Forest Bear", "Bear", 8, 9, "Elwynn Forest" },
        { 254588, "Windsong Crawler", "Crab", 8, 9, "Zephras Isle" },
        { 3108, "Encrusted Surf Crawler", "Crab", 9, 10, "Durotar" },
        { 3127, "Venomtail Scorpid", "Scorpid", 9, 10, "Durotar" },
        { 276189, "Matriarch Bristlefur", "Bear", 10, 10, "Elwynn Forest" },
        { 250927, "Shadowgale Ursera", "Bear", 10, 11, "Zephras Isle" },
        { 276111, "Ghostfang", "Cat", 10, 10, "Dun Morogh" },
        { 5823, "Death Flayer", "Scorpid", 11, 11, "Durotar" },
        { 1778, "Ferocious Grizzled Bear", "Bear", 11, 12, "Silverpine Forest" },
        { 1961, "Mangeclaw", "Bear", 11, 11, "Dun Morogh" },
        { 2163, "Thistle Bear", "Bear", 11, 12, "Darkshore" },
        { 248299, "Elmpaw", "Bear", 12, 12, "Elwynn Forest" },
        { 2232, "Tide Crawler", "Crab", 12, 14, "Darkshore" },
        { 1130, "Bjarn", "Bear", 12, 12, "Dun Morogh" },
    }),
    R(16, 7, "12-16 damage", {
        { 1189, "Black Bear Patriarch", "Bear", 16, 17, "Loch Modan" },
        { 1216, "Shorecrawler", "Crab", 17, 18, "Westfall" },
        { 3619, "Ghost Saber", "Cat", 19, 20, "Darkshore" },
        { 3812, "Clattering Crawler", "Crab", 19, 20, "Ashenvale" },
        { 6788, "Den Mother", "Bear", 19, 19, "Darkshore" },
        { 1225, "Ol' Sooty", "Bear", 20, 20, "Loch Modan" },
        { 2351, "Gray Bear", "Bear", 21, 22, "Hillsbrad Foothills" },
        { 3809, "Ashenvale Bear", "Bear", 21, 22, "Ashenvale" },
        { 4821, "Skittering Crustacean", "Crab", 22, 23, "Blackfathom Deeps", "D" },
        { 4822, "Snapping Crustacean", "Crab", 22, 23, "Blackfathom Deeps", "D" },
    }),
    R(24, 10, "16-22 damage", {
        { 4823, "Barbed Crustacean", "Crab", 25, 26, "Blackfathom Deeps", "D" },
        { 3810, "Elder Ashenvale Bear", "Bear", 25, 26, "Ashenvale" },
        { 4696, "Scorpashi Snapper", "Scorpid", 30, 31, "Desolace" },
        { 4140, "Scorpid Reaver", "Scorpid", 31, 32, "Thousand Needles" },
    }),
    R(32, 13, "21-29 damage", {
        { 4697, "Scorpashi Lasher", "Scorpid", 34, 35, "Desolace" },
        { 5937, "Vile Sting", "Scorpid", 35, 35, "Thousand Needles" },
        { 258818, "Chasm Crawler", "Crab", 36, 37, "The Drowned City", "D" },
        { 263343, "Low Plains Buzzard", "Carrion Bird", 37, 38, "Riverglades" },
        { 259269, "High Plains Buzzard", "Carrion Bird", 38, 39, "Riverglades" },
        { 7022, "Venomlash Scorpid", "Scorpid", 39, 40, "Uldaman", "D" },
    }),
    R(40, 17, "26-36 damage", {
        { 5422, "Scorpid Hunter", "Scorpid", 40, 41, "Tanaris" },
        { 922, "Silt Crawler", "Crab", 40, 41, "Swamp of Sorrows" },
        { 5268, "Ironfur Bear", "Bear", 41, 42, "Feralas" },
        { 1088, "Monstrous Crawler", "Crab", 43, 44, "Swamp of Sorrows" },
        { 731, "King Bangalash", "Cat", 43, 43, "Stranglethorn Vale" },
        { 5352, "Old Grizzlegut", "Bear", 43, 43, "Feralas" },
    }),
    R(48, 21, "35-49 damage", {
        { 5274, "Ironfur Patriarch", "Bear", 48, 49, "Feralas" },
        { 8958, "Angerclaw Mauler", "Bear", 49, 50, "Felwood" },
        { 14344, "Mongress", "Bear", 50, 50, "Felwood" },
        { 7099, "Ironbeak Hunter", "Bird of Prey", 50, 51, "Felwood" },
        { 8301, "Clack the Reaver", "Scorpid", 53, 53, "Blasted Lands" },
        { 7444, "Shardtooth Bear", "Bear", 53, 54, "Winterspring" },
        { 7455, "Winterspring Owl", "Bird of Prey", 54, 56, "Winterspring" },
        { 9695, "Deathlash Scorpid", "Scorpid", 54, 55, "Burning Steppes" },
        { 1816, "Diseased Grizzly", "Bear", 55, 56, "Western Plaguelands" },
    }),
    R(56, 25, "43-59 damage", {
        { 10806, "Ursius", "Bear", 56, 56, "Winterspring" },
        { 7445, "Elder Shardtooth", "Bear", 57, 58, "Winterspring" },
        { 7456, "Winterspring Screecher", "Bird of Prey", 57, 59, "Winterspring" },
    }),
} },

["Cower"] = { source = "tame", families = "all", ranks = {
    R(5, 8, "Cower: lowers threat, no damage", {
        { 251245, "Prideclaw", "Cat", 5, 5, "Zephras Isle" },
        { 2042, "Nightsaber", "Cat", 5, 6, "Teldrassil" },
        { 1199, "Juvenile Snow Leopard", "Cat", 5, 6, "Dun Morogh" },
        { 1553, "Greater Duskbat", "Bat", 6, 7, "Tirisfal Glades" },
        { 3035, "Flatland Cougar", "Cat", 7, 8, "Mulgore" },
        { 3121, "Durotar Tiger", "Cat", 7, 8, "Durotar" },
        { 2957, "Elder Plainstrider", "Tallstrider", 8, 9, "Mulgore" },
        { 253282, "Shriekling Fledgling", "Bird of Prey", 8, 9, "Zephras Isle" },
        { 3068, "Mazzranache", "Tallstrider", 9, 9, "Mulgore" },
        { 276198, "Shal'ma", "Cat", 9, 9, "Durotar" },
        { 2070, "Moonstalker Runt", "Cat", 10, 11, "Darkshore" },
        { 2321, "Foreststrider Fledgling", "Tallstrider", 11, 13, "Darkshore" },
        { 3246, "Fleeting Plainstrider", "Tallstrider", 12, 13, "The Barrens" },
    }),
    R(15, 10, "Cower", {
        { 3245, "Ornery Plainstrider", "Tallstrider", 16, 17, "The Barrens" },
        { 2323, "Giant Foreststrider", "Tallstrider", 17, 19, "Darkshore" },
        { 2237, "Moonstalker Sire", "Cat", 17, 19, "Darkshore" },
        { 4067, "Twilight Runner", "Cat", 23, 24, "Stonetalon Mountains" },
        { 2384, "Starving Mountain Lion", "Cat", 23, 24, "Hillsbrad Foothills" },
    }),
    R(25, 12, "Cower", {
        { 4126, "Crag Stalker", "Cat", 25, 26, "Thousand Needles" },
        { 2385, "Feral Mountain Lion", "Cat", 27, 28, "Hillsbrad Foothills" },
        { 4538, "Kraul Bat", "Bat", 30, 31, "Razorfen Kraul", "D" },
        { 683, "Young Panther", "Cat", 30, 31, "Stranglethorn Vale" },
        { 681, "Young Stranglethorn Tiger", "Cat", 30, 31, "Stranglethorn Vale" },
        { 736, "Panther", "Cat", 32, 33, "Stranglethorn Vale" },
        { 4539, "Greater Kraul Bat", "Bat", 32, 32, "Razorfen Kraul", "D" },
        { 4425, "Blind Hunter", "Bat", 32, 32, "Razorfen Kraul", "D" },
    }),
    R(35, 14, "Cower", {
        -- A level 14-16 beast teaching a pet-level-35 rank: almost certainly a Petopia error.
        { 3241, "Savannah Patriarch", "Cat", 14, 16, "The Barrens", "?" },
        { 2731, "Ridge Stalker", "Cat", 36, 37, "Badlands" },
        { 263348, "Roving Tallstrider", "Tallstrider", 37, 38, "Riverglades" },
        { 259054, "Wildplains Patriarch", "Cat", 38, 39, "Riverglades" },
        { 4861, "Shrike Bat", "Bat", 38, 39, "Uldaman", "D" },
        { 259055, "Wildplains Huntress", "Cat", 38, 39, "Riverglades" },
        { 2732, "Ridge Huntress", "Cat", 38, 39, "Badlands" },
        { 4725, "Crazed Sandstrider", "Tallstrider", 39, 40, "Desolace" },
    }),
    R(45, 16, "Cower", {
        { 2522, "Jaguero Stalker", "Cat", 50, 50, "Stranglethorn Vale" },
        { 8600, "Plaguebat", "Bat", 53, 55, "Eastern Plaguelands" },
        { 8601, "Noxious Plaguebat", "Bat", 54, 56, "Eastern Plaguelands" },
    }),
    R(55, 18, "Cower", {
        { 7430, "Frostsaber Cub", "Cat", 55, 56, "Winterspring" },
        { 8602, "Monstrous Plaguebat", "Bat", 56, 58, "Eastern Plaguelands" },
        { 268231, "Ta'shkal", "Cat", 57, 57, "Mount Hyjal" },
    }),
} },

["Dash"] = { source = "tame",
    families = { "Bear", "Boar", "Cat", "Crab", "Crocolisk", "Fox", "Gorilla", "Hyena", "Raptor",
                 "Scorpid", "Spider", "Tallstrider", "Turtle", "Wolf" },
    ranks = {
    R(30, 15, "+40% movement speed for 15 sec", {
        { 4724, "Sandstrider", "Tallstrider", 30, 31, "Desolace" },
        { 976, "Kurzen War Tiger", "Cat", 32, 33, "Stranglethorn Vale" },
        { 682, "Stranglethorn Tiger", "Cat", 32, 33, "Stranglethorn Vale" },
        { 4688, "Bonepaw Hyena", "Hyena", 33, 35, "Desolace" },
        { 4304, "Scarlet Tracking Hound", "Hyena", 33, 34, "Scarlet Monastery", "D" },
        { 4950, "Spot", "Wolf", 35, 35, "Dustwallow Marsh" },
        { 2727, "Crag Coyote", "Wolf", 35, 36, "Badlands" },
        { 767, "Swamp Jaguar", "Cat", 36, 37, "Swamp of Sorrows" },
        { 2850, "Broken Tooth", "Cat", 37, 37, "Badlands" },
        { 729, "Sin'Dall", "Cat", 37, 37, "Stranglethorn Vale" },
        { 2728, "Feral Crag Coyote", "Wolf", 37, 38, "Badlands" },
        { 4662, "Magram Bonepaw", "Hyena", 37, 38, "Desolace" },
        { 2729, "Elder Crag Coyote", "Wolf", 39, 40, "Badlands" },
        { 4725, "Crazed Sandstrider", "Tallstrider", 39, 40, "Desolace" },
    }),
    R(40, 20, "+60% movement speed for 15 sec", {
        { 5286, "Longtooth Runner", "Wolf", 40, 41, "Feralas" },
        { 2734, "Ridge Stalker Patriarch", "Cat", 40, 41, "Badlands" },
        { 728, "Bhag'thera", "Cat", 40, 40, "Stranglethorn Vale" },
        { 263315, "Ombassa", "Cat", 41, 41, "Riverglades" },
        { 5425, "Starving Blisterpaw", "Hyena", 41, 42, "Tanaris" },
        { 8211, "Old Cliff Jumper", "Wolf", 42, 42, "The Hinterlands" },
        { 1713, "Elder Shadowmaw Panther", "Cat", 42, 43, "Stranglethorn Vale" },
        { 2730, "Rabid Crag Coyote", "Wolf", 42, 43, "Badlands" },
        { 8208, "Murderous Blisterpaw", "Hyena", 43, 43, "Tanaris" },
        { 5426, "Blisterpaw Hyena", "Hyena", 44, 45, "Tanaris" },
        { 5427, "Rabid Blisterpaw", "Hyena", 47, 48, "Tanaris" },
        { 2926, "Silvermane Stalker", "Wolf", 47, 48, "The Hinterlands" },
        { 249493, "Nightsaber Guardian", "Cat", 57, 59, "Mount Hyjal" },
    }),
    R(50, 25, "+80% movement speed for 15 sec", {
        { 8303, "Grunter", "Boar", 50, 50, "Blasted Lands" },
        { 2681, "Vilebranch Raiding Wolf", "Wolf", 50, 51, "The Hinterlands" },
        { 8300, "Ravage", "Hyena", 51, 51, "Blasted Lands" },
        { 9416, "Scarshield Worg", "Wolf", 53, 54, "Blackrock Spire", "D" },
        { 7055, "Blackrock Worg", "Wolf", 54, 55, "Burning Steppes" },
        { 9696, "Bloodaxe Worg", "Wolf", 56, 57, "Blackrock Spire", "D" },
        { 10200, "Rak'Shiri", "Cat", 57, 57, "Winterspring" },
        { 7433, "Frostsaber Huntress", "Cat", 58, 59, "Winterspring" },
        { 7432, "Frostsaber Stalker", "Cat", 59, 60, "Winterspring" },
        { 11365, "Zulian Panther", "Cat", 60, 60, "Zul'Gurub", "R" },
    }),
} },

["Demoralizing Screech"] = { source = "tame", families = { "Carrion Bird" }, ranks = {
    R(8, 10, "7-9 damage, -63 melee attack power to nearby enemies for 30 sec", {
        { 2971, "Taloned Swoop", "Carrion Bird", 8, 10, "Mulgore" },
        { 199, "Young Fleshripper", "Carrion Bird", 10, 11, "Westfall" },
        { 154, "Greater Fleshripper", "Carrion Bird", 16, 17, "Westfall" },
    }),
    R(24, 15, "9-13 damage, -111 attack power", {
        { 4158, "Salt Flats Vulture", "Carrion Bird", 32, 34, "Thousand Needles" },
        { 4694, "Dread Ripper", "Carrion Bird", 39, 40, "Desolace" },
        { 213795, "Gharrik", "Carrion Bird", 40, 40, "Badlands" },
        { 222243, "Zopilote", "Carrion Bird", 43, 43, "Tanaris" },
    }),
    R(48, 20, "21-27 damage, -164 attack power", {
        { 1809, "Carrion Vulture", "Carrion Bird", 50, 52, "Western Plaguelands" },
        -- Petopia lists this bat here although only Carrion Birds can learn the ability.
        { 8927, "Dark Screecher", "Bat", 50, 52, "Blackrock Depths", "D" },
    }),
    R(56, 25, "24-42 damage, -204 attack power", {
        { 2931, "Zaricotl", "Carrion Bird", 55, 55, "Badlands", "?" },
    }),
} },

["Dismember"] = { source = "tame", families = { "Crocolisk" }, ranks = {
    R(12, 0, "11-13 damage, -50% healing received for 10 sec", {
        { 1693, "Loch Crocolisk", "Crocolisk", 14, 15, "Loch Modan" },
        { 270693, "Daggerfang", "Crocolisk", 15, 15, "Loch Modan" },
        { 1417, "Young Wetlands Crocolisk", "Crocolisk", 21, 22, "Wetlands" },
        { 1400, "Wetlands Crocolisk", "Crocolisk", 23, 24, "Wetlands" },
    }),
    R(24, 0, "18-20 damage", {
        { 260796, "Marsh Crocolisk", "Crocolisk", 26, 26, "Excavation Site: Wetlands", "D" },
        { 260797, "Elder Crocolisk", "Crocolisk", 27, 27, "Excavation Site: Wetlands", "D" },
        { 1150, "River Crocolisk", "Crocolisk", 30, 31, "Stranglethorn Vale" },
        { 1084, "Young Sawtooth Crocolisk", "Crocolisk", 35, 36, "Swamp of Sorrows" },
        { 1151, "Saltwater Crocolisk", "Crocolisk", 35, 36, "Stranglethorn Vale" },
    }),
    R(36, 0, "26-30 damage", {
        { 4342, "Drywallow Vicejaw", "Crocolisk", 36, 37, "Dustwallow Marsh" },
        { 258922, "Hungry Crocolisk", "Crocolisk", 37, 38, "Riverglades" },
        { 259046, "Freshwater Crocolisk", "Crocolisk", 38, 39, "Riverglades" },
        { 263380, "Ghostmaw", "Crocolisk", 42, 42, "Riverglades" },
    }),
    R(48, 0, "39-45 damage", {
        { 272384, "Elder Daggermaw", "Crocolisk", 48, 49, "Dustwallow Marsh" },
    }),
    R(60, 0, "50-58 damage", {}),   -- Petopia: "No known training source."
} },

["Dive"] = { source = "tame", families = { "Bat", "Bird of Prey", "Carrion Bird", "Wind Serpent" }, ranks = {
    R(30, 15, "+40% movement speed for 15 sec", {
        { 4538, "Kraul Bat", "Bat", 30, 31, "Razorfen Kraul", "D" },
        { 2578, "Young Mesa Buzzard", "Carrion Bird", 31, 32, "Arathi Highlands" },
        { 4539, "Greater Kraul Bat", "Bat", 32, 32, "Razorfen Kraul", "D" },
        { 4425, "Blind Hunter", "Bat", 32, 32, "Razorfen Kraul", "D" },
        { 2579, "Mesa Buzzard", "Carrion Bird", 34, 35, "Arathi Highlands" },
        { 6013, "Wayward Buzzard", "Carrion Bird", 35, 37, "Badlands" },
        { 4693, "Dread Flyer", "Carrion Bird", 36, 37, "Desolace" },
        { 4861, "Shrike Bat", "Bat", 38, 39, "Uldaman", "D" },
    }),
    R(40, 20, "+60% movement speed for 15 sec", {
        { 5307, "Vale Screecher", "Wind Serpent", 41, 43, "Feralas" },
        { 5428, "Roc", "Carrion Bird", 42, 43, "Tanaris" },
        { 5429, "Fire Roc", "Carrion Bird", 43, 45, "Tanaris" },
        { 222243, "Zopilote", "Carrion Bird", 43, 43, "Tanaris" },
        { 5308, "Rogue Vale Screecher", "Wind Serpent", 44, 46, "Feralas" },
        { 8207, "Greater Firebird", "Carrion Bird", 46, 46, "Tanaris" },
        { 5430, "Searing Roc", "Carrion Bird", 47, 49, "Tanaris" },
        { 7097, "Ironbeak Owl", "Bird of Prey", 48, 49, "Felwood" },
        { 5349, "Arash-ethis", "Wind Serpent", 49, 49, "Feralas" },
    }),
    R(50, 25, "+80% movement speed for 15 sec", {
        { 7099, "Ironbeak Hunter", "Bird of Prey", 50, 51, "Felwood" },
        { 1809, "Carrion Vulture", "Carrion Bird", 50, 52, "Western Plaguelands" },
        { 8927, "Dark Screecher", "Bat", 50, 52, "Blackrock Depths", "D" },
        { 5708, "Spawn of Hakkar", "Wind Serpent", 51, 51, "The Temple of Atal'Hakkar", "D" },
        { 8299, "Spiteflayer", "Carrion Bird", 52, 52, "Blasted Lands" },
        { 7098, "Ironbeak Screecher", "Bird of Prey", 52, 53, "Felwood" },
        { 8600, "Plaguebat", "Bat", 53, 55, "Eastern Plaguelands" },
        { 7455, "Winterspring Owl", "Bird of Prey", 54, 56, "Winterspring" },
        { 2931, "Zaricotl", "Carrion Bird", 55, 55, "Badlands" },
        { 1811, "Plaguewing Vulture", "Carrion Bird", 56, 58, "Western Plaguelands" },
        { 272401, "Vale Screamer", "Wind Serpent", 60, 60, "Feralas" },
    }),
} },

["Dust Cloud"] = { source = "tame", families = { "Tallstrider" }, ranks = {
    R(12, 0, "-65 Armor on the target for 30 sec", {
        { 3246, "Fleeting Plainstrider", "Tallstrider", 12, 13, "The Barrens" },
        { 2322, "Foreststrider", "Tallstrider", 14, 16, "Darkshore" },
        { 2172, "Strider Clutchmother", "Tallstrider", 20, 20, "Darkshore" },
    }),
    R(24, 0, "-175 Armor", {
        { 4724, "Sandstrider", "Tallstrider", 30, 31, "Desolace" },
    }),
    R(36, 0, "-285 Armor", {
        { 263348, "Roving Tallstrider", "Tallstrider", 37, 38, "Riverglades" },
        { 4725, "Crazed Sandstrider", "Tallstrider", 39, 40, "Desolace" },
    }),
    R(48, 0, "-395 Armor", {
        { 272391, "Moonstrider", "Tallstrider", 56, 57, "Moonglade" },
    }),
    R(60, 0, "-505 Armor", {
        { 272392, "Giant Moonstrider", "Tallstrider", 60, 60, "Moonglade" },
    }),
} },

-- Petopia's attack power numbers for ranks 2 and 4 are lower than rank 1 (beta data).
["Furious Howl"] = { source = "tame", families = { "Wolf" }, ranks = {
    R(10, 10, "+139 melee attack power to the party within 15 yards for 1 min", {
        { 1765, "Worg", "Wolf", 10, 11, "Silverpine Forest" },
        { 833, "Coyote Packleader", "Wolf", 11, 12, "Westfall" },
        { 274300, "Coldrasp", "Wolf", 12, 12, "Tirisfal Glades" },
        { 10644, "Mist Howler", "Wolf", 22, 22, "Ashenvale" },
    }),
    R(24, 15, "+51 to 62 attack power (as listed)", {
        { 1258, "Black Ravager Mastiff", "Wolf", 25, 26, "Duskwood" },
        { 3825, "Ghostpaw Alpha", "Wolf", 27, 28, "Ashenvale" },
        { 2729, "Elder Crag Coyote", "Wolf", 39, 40, "Badlands" },
        { 5287, "Longtooth Howler", "Wolf", 43, 44, "Feralas" },
        { 2925, "Silvermane Howler", "Wolf", 45, 46, "The Hinterlands" },
    }),
    R(40, 20, "+115 attack power", {
        { 5286, "Longtooth Runner", "Wolf", 40, 41, "Feralas" },
        { 5356, "Snarler", "Wolf", 42, 42, "Feralas" },
        { 2924, "Silvermane Wolf", "Wolf", 43, 44, "The Hinterlands" },
        { 8959, "Felpaw Wolf", "Wolf", 47, 48, "Felwood" },
        { 14339, "Death Howl", "Wolf", 49, 49, "Felwood" },
    }),
    R(56, 25, "+45 to 57 attack power (as listed)", {
        { 9696, "Bloodaxe Worg", "Wolf", 56, 57, "Blackrock Spire", "D" },
        { 249225, "Ghostfang Alpha", "Wolf", 56, 57, "Mount Hyjal" },
        { 263935, "Old Rusthowl", "Wolf", 57, 58, "Mount Hyjal" },
    }),
} },

-- Core Hounds are in the game data but none has been found tameable yet. No training source.
["Lava Breath"] = { source = "tame", families = { "Core Hound" }, ranks = {
    R(48, 0, "97-109 Fire damage to 2 enemies, -25% cast speed for 10 sec", {}),
    R(48, 0, "123-137 Fire damage", {}),
} },

["Lightning Breath"] = { source = "tame", families = { "Wind Serpent" }, ranks = {
    R(1, 1, "8-10 Nature damage", {}),   -- Petopia: "No known training source."
    R(12, 5, "20-22 Nature damage", {
        { 3630, "Deviate Coiler", "Wind Serpent", 15, 16, "The Barrens" },
        { 3631, "Deviate Stinglash", "Wind Serpent", 16, 17, "The Barrens" },
        { 3247, "Thunderhawk Hatchling", "Wind Serpent", 18, 20, "The Barrens" },
        { 3424, "Thunderhawk Cloudscraper", "Wind Serpent", 20, 22, "The Barrens" },
        { 5056, "Deviate Dreadfang", "Wind Serpent", 20, 21, "Wailing Caverns", "D" },
        { 5756, "Deviate Venomwing", "Wind Serpent", 20, 21, "Wailing Caverns", "D" },
        { 3249, "Greater Thunderhawk", "Wind Serpent", 23, 24, "The Barrens" },
    }),
    R(24, 10, "32-36 Nature damage", {
        { 3472, "Washte Pawne", "Wind Serpent", 25, 25, "The Barrens" },
        { 4117, "Cloud Serpent", "Wind Serpent", 25, 26, "Thousand Needles" },
        { 4118, "Venomous Cloud Serpent", "Wind Serpent", 26, 28, "Thousand Needles" },
        { 4119, "Elder Cloud Serpent", "Wind Serpent", 27, 29, "Thousand Needles" },
    }),
    R(36, 15, "46-54 Nature damage", {
        { 5307, "Vale Screecher", "Wind Serpent", 41, 43, "Feralas" },
        { 5308, "Rogue Vale Screecher", "Wind Serpent", 44, 46, "Feralas" },
    }),
    R(48, 20, "71-81 Nature damage", {
        { 269057, "Mirrorscale", "Wind Serpent", 48, 48, "Feralas" },
        { 5291, "Hakkari Frostwing", "Wind Serpent", 49, 50, "The Temple of Atal'Hakkar", "D" },
        { 5349, "Arash-ethis", "Wind Serpent", 49, 49, "Feralas" },
        { 8336, "Hakkari Sapper", "Wind Serpent", 49, 50, "The Temple of Atal'Hakkar", "D" },
        { 5708, "Spawn of Hakkar", "Wind Serpent", 51, 51, "The Temple of Atal'Hakkar", "D" },
    }),
    R(60, 25, "86-98 Nature damage", {
        { 11357, "Son of Hakkar", "Wind Serpent", 60, 60, "Zul'Gurub", "R" },
        { 272401, "Vale Screamer", "Wind Serpent", 60, 60, "Feralas" },
    }),
} },

["Mine!"] = { source = "tame", families = { "Bird of Prey" }, ranks = {
    R(10, 0, "10-12 damage, disarm for 4 sec", {
        { 276101, "Nightscreech", "Bird of Prey", 10, 10, "Teldrassil" },
        { 270298, "Child of Jai'vhanel", "Bird of Prey", 11, 12, "Darkshore" },
        { 270196, "Jai'vhanel", "Bird of Prey", 12, 12, "Darkshore" },
    }),
    R(20, 0, "14-16 damage", {}),   -- Petopia: "No known training source."
    R(30, 0, "20-24 damage", {
        -- A level 60 owl in a level 30-40 zone, teaching the level 30 rank. Check in game.
        { 272389, "Marsh Owl", "Bird of Prey", 60, 60, "Alterac Mountains", "?" },
    }),
    R(40, 0, "33-37 damage", {
        { 7097, "Ironbeak Owl", "Bird of Prey", 48, 49, "Felwood" },
    }),
    R(50, 0, "41-47 damage", {
        { 249053, "Hyjal Owl", "Bird of Prey", 56, 57, "Mount Hyjal" },
        { 7456, "Winterspring Screecher", "Bird of Prey", 57, 59, "Winterspring" },
    }),
} },

["Pinch"] = { source = "tame", families = { "Crab" }, ranks = {
    R(12, 0, "19-21 damage, -50% movement speed for 9 sec", {
        { 2232, "Tide Crawler", "Crab", 12, 14, "Darkshore" },
        { 830, "Sand Crawler", "Crab", 13, 14, "Westfall" },
        { 2235, "Reef Crawler", "Crab", 15, 17, "Darkshore" },
        { 1216, "Shorecrawler", "Crab", 17, 18, "Westfall" },
        { 2236, "Raging Reef Crawler", "Crab", 20, 21, "Darkshore" },   -- also in Ashenvale
    }),
    R(24, 0, "32-36 damage", {
        { 4823, "Barbed Crustacean", "Crab", 25, 26, "Blackfathom Deeps", "D" },
        { 12347, "Enraged Reef Crawler", "Crab", 30, 32, "Desolace" },
    }),
    R(36, 0, "41-47 damage", {
        { 255901, "Sand Crawler", "Crab", 36, 37, "Riverglades" },
        { 258818, "Chasm Crawler", "Crab", 36, 37, "The Drowned City", "D" },
        { 922, "Silt Crawler", "Crab", 40, 41, "Swamp of Sorrows" },
    }),
    R(48, 0, "68-78 damage", {
        -- A level 39-40 crab teaching the pet-level-48 rank: check in game.
        { 256807, "Shore Crawler", "Crab", 39, 40, "Riverglades", "?" },
    }),
    R(60, 0, "88-102 damage", {
        { 272377, "Methuselah Crab", "Crab", 60, 60, "Swamp of Sorrows" },
    }),
} },

["Prowl"] = { source = "tame", families = { "Cat" }, ranks = {
    R(30, 15, "Stealth at 50% speed, +20% damage on the first attack", {
        { 2406, "Mountain Lion", "Cat", 32, 33, "Alterac Mountains" },
        { 2731, "Ridge Stalker", "Cat", 36, 37, "Badlands" },
        { 684, "Shadowmaw Panther", "Cat", 37, 38, "Stranglethorn Vale" },
        { 768, "Shadow Panther", "Cat", 39, 40, "Swamp of Sorrows" },
    }),
    R(40, 20, "Stealth at 55% speed, +35% damage", {
        { 2734, "Ridge Stalker Patriarch", "Cat", 40, 41, "Badlands" },
        { 1713, "Elder Shadowmaw Panther", "Cat", 42, 43, "Stranglethorn Vale" },
        { 731, "King Bangalash", "Cat", 43, 43, "Stranglethorn Vale" },
        { 249493, "Nightsaber Guardian", "Cat", 57, 59, "Mount Hyjal" },
    }),
    R(50, 25, "Stealth at 60% speed, +50% damage", {
        { 2522, "Jaguero Stalker", "Cat", 50, 50, "Stranglethorn Vale" },
        { 268231, "Ta'shkal", "Cat", 57, 57, "Mount Hyjal" },
        { 7432, "Frostsaber Stalker", "Cat", 59, 60, "Winterspring" },
    }),
} },

["Savage Rend"] = { source = "tame", families = { "Raptor" }, ranks = {
    R(12, 0, "30 bleed damage over 18 sec", {
        { 3255, "Sunscale Screecher", "Raptor", 13, 15, "The Barrens" },
    }),
    R(24, 0, "54 bleed damage", {
        { 1015, "Highland Raptor", "Raptor", 23, 24, "Wetlands" },
        { 1021, "Mottled Screecher", "Raptor", 24, 25, "Wetlands" },
        { 1016, "Highland Lashtail", "Raptor", 24, 25, "Wetlands" },
        { 1022, "Mottled Scytheclaw", "Raptor", 25, 26, "Wetlands" },
        { 1017, "Highland Scytheclaw", "Raptor", 25, 26, "Wetlands" },
        { 1023, "Mottled Razormaw", "Raptor", 26, 27, "Wetlands" },
        { 260800, "Thicket Lurker", "Raptor", 27, 27, "Excavation Site: Wetlands", "D" },
        { 1018, "Highland Razormaw", "Raptor", 27, 28, "Wetlands" },
        { 1019, "Elder Razormaw", "Raptor", 29, 29, "Wetlands" },
        { 855, "Young Stranglethorn Raptor", "Raptor", 30, 31, "Stranglethorn Vale" },
        { 685, "Stranglethorn Raptor", "Raptor", 33, 34, "Stranglethorn Vale" },
        { 856, "Young Lashtail Raptor", "Raptor", 33, 34, "Stranglethorn Vale" },
        { 854, "Young Jungle Stalker", "Raptor", 36, 37, "Stranglethorn Vale" },
        { 687, "Jungle Stalker", "Raptor", 40, 41, "Stranglethorn Vale" },
    }),
    R(36, 0, "72 bleed damage", {
        { 4352, "Bloodfen Screecher", "Raptor", 36, 37, "Dustwallow Marsh" },
        { 2561, "Highland Fleshstalker", "Raptor", 36, 37, "Arathi Highlands" },
        { 4355, "Bloodfen Scytheclaw", "Raptor", 37, 38, "Dustwallow Marsh" },
        { 4356, "Bloodfen Razormaw", "Raptor", 39, 40, "Dustwallow Marsh" },
        { 4357, "Bloodfen Lashtail", "Raptor", 40, 41, "Dustwallow Marsh" },
    }),
    R(48, 0, "120 bleed damage", {}),   -- Petopia: "No known training source."
    R(60, 0, "156 bleed damage", {
        -- A level 50-51 raptor teaching the pet-level-60 rank: check in game.
        { 6508, "Venomhide Ravasaur", "Raptor", 50, 51, "Un'Goro Crater", "?" },
    }),
} },

["Scorpid Poison"] = { source = "tame", families = { "Scorpid" }, ranks = {
    R(8, 10, "5 Nature damage over 10 sec, stacks 5 times", {
        { 3127, "Venomtail Scorpid", "Scorpid", 9, 10, "Durotar" },
        { 3226, "Corrupted Scorpid", "Scorpid", 10, 11, "Durotar" },
        { 5823, "Death Flayer", "Scorpid", 11, 11, "Durotar" },
        { 3250, "Silithid Creeper", "Scorpid", 20, 21, "The Barrens" },
        { 3252, "Sillithid Swarmer", "Scorpid", 21, 22, "The Barrens" },
    }),
    R(24, 15, "10 Nature damage", {
        { 4696, "Scorpashi Snapper", "Scorpid", 30, 31, "Desolace" },
        { 4140, "Scorpid Reaver", "Scorpid", 31, 32, "Thousand Needles" },
        { 4139, "Scorpid Terror", "Scorpid", 33, 34, "Thousand Needles" },
        { 4697, "Scorpashi Lasher", "Scorpid", 34, 35, "Desolace" },
        { 7078, "Cleft Scorpid", "Scorpid", 35, 36, "Uldaman", "D" },
        { 5937, "Vile Sting", "Scorpid", 35, 35, "Thousand Needles" },
        { 4699, "Scorpashi Venomlash", "Scorpid", 38, 39, "Desolace" },
    }),
    R(40, 20, "20 Nature damage", {
        { 5422, "Scorpid Hunter", "Scorpid", 40, 41, "Tanaris" },
        { 7405, "Deadly Cleft Scorpid", "Scorpid", 42, 43, "Uldaman", "D" },
        { 5423, "Scorpid Tail Lasher", "Scorpid", 43, 44, "Tanaris" },
        { 5424, "Scorpid Dunestalker", "Scorpid", 46, 47, "Tanaris" },
        { 7803, "Scorpid Duneburrower", "Scorpid", 46, 47, "Tanaris" },
        { 8926, "Deep Stinger", "Scorpid", 50, 52, "Blackrock Depths", "D" },
        { 5988, "Scorpok Stinger", "Scorpid", 50, 51, "Blasted Lands" },
        { 9691, "Venomtip Scorpid", "Scorpid", 52, 53, "Burning Steppes" },
        { 11735, "Stonelash Scorpid", "Scorpid", 54, 55, "Silithus" },
        { 9695, "Deathlash Scorpid", "Scorpid", 54, 55, "Burning Steppes" },
    }),
    R(56, 25, "25 Nature damage", {
        { 11736, "Stonelash Pincer", "Scorpid", 56, 57, "Silithus" },
        { 14476, "Krellack", "Scorpid", 56, 56, "Silithus" },
        { 9698, "Firetail Scorpid", "Scorpid", 56, 57, "Burning Steppes" },
        { 11737, "Stonelash Flayer", "Scorpid", 58, 59, "Silithus" },
    }),
} },

["Shell Shield"] = { source = "tame", families = { "Turtle" }, ranks = {
    R(20, 15, "Halves damage taken for 12 sec; attacks are 60% slower but hit harder", {
        { 3653, "Kresh", "Turtle", 20, 20, "Wailing Caverns", "D" },
        { 4824, "Aku'mai Fisher", "Turtle", 23, 24, "Blackfathom Deeps", "D" },
        { 4887, "Ghamoo-ra", "Turtle", 25, 25, "Blackfathom Deeps", "D" },
        { 4825, "Aku'mai Snapjaw", "Turtle", 26, 27, "Blackfathom Deeps", "D" },
        { 2408, "Snapjaw", "Turtle", 30, 31, "Hillsbrad Foothills" },
        { 14223, "Cranky Benj", "Turtle", 32, 32, "Alterac Mountains" },
        { 263615, "Krek the Noxious", "Turtle", 42, 42, "Riverglades" },
        { 249224, "Child of Tortolla", "Turtle", 57, 58, "Mount Hyjal" },
    }),
} },

["Sonic Blast"] = { source = "tame", families = { "Bat" }, ranks = {
    R(12, 0, "15-17 Nature damage, +30% cast time on the target for 20 sec", {
        { 277882, "Foothills Duskbat", "Bat", 12, 13, "Silverpine Forest" },
        { 10357, "Ressan the Needler", "Bat", 12, 12, "Tirisfal Glades" },
        { 3868, "Blood Seeker", "Bat", 23, 24, "Shadowfang Keep", "D" },
    }),
    R(24, 0, "33-39 Nature damage", {
        { 277881, "Bloodwing Bat", "Bat", 25, 26, "Hillsbrad Foothills" },
    }),
    R(36, 0, "44-52 Nature damage", {
        { 262037, "Roosting Duskbat", "Bat", 37, 38, "Riverglades" },
        { 4861, "Shrike Bat", "Bat", 38, 39, "Uldaman", "D" },
    }),
    R(48, 0, "62-74 Nature damage", {
        { 8600, "Plaguebat", "Bat", 53, 55, "Eastern Plaguelands" },
    }),
    R(60, 0, "77-91 Nature damage", {
        { 272342, "Gargantuan Plaguebat", "Bat", 60, 60, "Eastern Plaguelands" },
    }),
} },

["Swipe"] = { source = "tame", families = { "Bear" }, ranks = {
    R(12, 0, "4 damage to 3 nearby enemies", {
        { 1797, "Giant Grizzled Bear", "Bear", 12, 13, "Silverpine Forest" },
        { 259388, "Mystmane", "Bear", 13, 13, "Zephras Isle" },
        { 1188, "Grizzled Black Bear", "Bear", 13, 14, "Loch Modan" },
    }),
    R(24, 0, "8-10 damage", {
        { 271334, "Maddened Rotclaw", "Bear", 25, 26, "Wetlands" },
        { 2356, "Elder Gray Bear", "Bear", 25, 26, "Hillsbrad Foothills" },
    }),
    R(36, 0, "11-13 damage", {
        { 5268, "Ironfur Bear", "Bear", 41, 42, "Feralas" },
        { 5272, "Grizzled Ironfur Bear", "Bear", 44, 45, "Feralas" },
    }),
    R(48, 0, "16-18 damage", {
        { 8958, "Angerclaw Mauler", "Bear", 49, 50, "Felwood" },
        { 244525, "Hyjal Bear", "Bear", 55, 56, "Mount Hyjal" },
        { 244530, "Tainted Hyjal Bear", "Bear", 56, 57, "Mount Hyjal" },
    }),
    R(60, 0, "20-22 damage", {
        { 10806, "Ursius", "Bear", 56, 56, "Winterspring", "?" },
        { 251199, "Head Scratcher", "Bear", 60, 60, "Mount Hyjal" },
    }),
} },

["Tendon Rip"] = { source = "tame", families = { "Hyena" }, ranks = {
    R(12, 0, "12 damage over 9 sec, -50% movement speed", {
        { 4316, "Kolkar Packhound", "Hyena", 13, 13, "The Barrens" },
        { 4127, "Hecklefang Hyena", "Hyena", 15, 16, "The Barrens" },
        { 4129, "Hecklefang Snarler", "Hyena", 18, 19, "The Barrens" },
        { 4128, "Hecklefang Stalker", "Hyena", 22, 23, "The Barrens" },
    }),
    R(24, 0, "21 damage", {
        { 4248, "Pesterhide Hyena", "Hyena", 26, 27, "Thousand Needles" },
        { 4249, "Pesterhide Snarler", "Hyena", 28, 29, "Thousand Needles" },
        { 4548, "Steelsnap", "Hyena", 30, 30, "Thousand Needles" },
        { 4304, "Scarlet Tracking Hound", "Hyena", 33, 34, "Scarlet Monastery", "D" },
    }),
    R(36, 0, "27 damage", {
        { 4690, "Rabid Bonepaw", "Hyena", 36, 38, "Desolace" },
        { 4660, "Maraudine Bonepaw", "Hyena", 37, 38, "Desolace" },
        { 255267, "Slavering Hound", "Hyena", 47, 47, "Alcaz Prison", "D" },
    }),
    R(48, 0, "45 damage", {}),   -- Petopia: "No known training source."
    R(60, 0, "60 damage", {
        { 272386, "Snickerfang Matriarch", "Hyena", 60, 60, "Blasted Lands" },
    }),
} },

["Thunderstomp"] = { source = "tame", families = { "Gorilla" }, ranks = {
    R(30, 15, "53-61 Nature damage to enemies within 8 yards", {
        { 1108, "Mistvale Gorilla", "Gorilla", 32, 33, "Stranglethorn Vale" },
        { 1114, "Jungle Thunderer", "Gorilla", 37, 38, "Stranglethorn Vale" },
    }),
    R(40, 20, "69-79 Nature damage", {
        { 1557, "Elder Mistvale Gorilla", "Gorilla", 40, 41, "Stranglethorn Vale" },
        { 5262, "Groddoc Thunderer", "Gorilla", 49, 50, "Feralas" },
    }),
    R(50, 25, "92-106 Nature damage", {
        { 6516, "Un'Goro Thunderer", "Gorilla", 52, 53, "Un'Goro Crater" },
        { 9622, "U'cha", "Gorilla", 55, 55, "Un'Goro Crater" },
    }),
    R(60, 0, "122-142 Nature damage", {}),   -- Petopia: "No known training source."
} },

["Trickster's Dance"] = { source = "tame", families = { "Fox" }, ranks = {
    R(20, 0, "+50% dodge and 30% faster attacks for 12 sec", {
        { 277645, "Gray Fox", "Fox", 22, 23, "Duskwood" },
        { 249474, "Rustleaf Fox", "Fox", 56, 57, "Mount Hyjal" },
    }),
} },

["Web"] = { source = "tame", families = { "Spider" }, ranks = {
    R(12, 0, "Root, 12 Nature damage over 4 sec", {
        { 1780, "Moss Stalker", "Spider", 12, 13, "Silverpine Forest" },
        { 1781, "Mist Creeper", "Spider", 13, 14, "Silverpine Forest" },
        { 1184, "Cliff Lurker", "Spider", 13, 14, "Loch Modan" },
        { 10359, "Sri'Skulk", "Spider", 13, 13, "Tirisfal Glades" },
        { 4263, "Deepmoss Hatchling", "Spider", 14, 14, "Stonetalon Mountains" },
        { 256040, "Deep Widow", "Spider", 15, 16, "Ruins of Lordaeron", "D" },
        { 250484, "Spider", "Spider", 15, 16, "Ruins of Lordaeron", "D" },
        { 250619, "Broodwidow", "Spider", 16, 16, "Ruins of Lordaeron", "D" },
        { 4007, "Deepmoss Venomspitter", "Spider", 17, 18, "Stonetalon Mountains" },
        { 539, "Pygmy Venom Web Spider", "Spider", 18, 19, "Duskwood" },
        { 217, "Venom Web Spider", "Spider", 19, 20, "Duskwood" },
        { 3819, "Wildthorn Stalker", "Spider", 20, 21, "Ashenvale" },
        { 4040, "Cave Stalker", "Spider", 21, 22, "Wetlands" },
        { 1111, "Leech Stalker", "Spider", 21, 22, "Wetlands" },
        { 4264, "Deepmoss Matriarch", "Spider", 22, 22, "Stonetalon Mountains" },
    }),
    R(24, 0, "20 Nature damage", {
        { 3820, "Wildthorn Venomspitter", "Spider", 24, 25, "Ashenvale" },
        { 930, "Black Widow Hatchling", "Spider", 24, 25, "Duskwood" },
        { 2349, "Giant Moss Creeper", "Spider", 24, 25, "Hillsbrad Foothills" },
        { 949, "Carrion Recluse", "Spider", 25, 26, "Duskwood" },
    }),
    R(36, 0, "28 Nature damage", {
        { 4378, "Darkmist Recluse", "Spider", 36, 37, "Dustwallow Marsh" },
        { 858, "Sorrow Spinner", "Spider", 36, 37, "Swamp of Sorrows" },
        { 270664, "Venomweb Spitter", "Spider", 37, 38, "Riverglades" },
        { 4414, "Darkfang Venomspitter", "Spider", 37, 38, "Dustwallow Marsh" },
        { 4377, "Darkmist Lurker", "Spider", 37, 38, "Dustwallow Marsh" },
        { 4379, "Darkmist Silkspinner", "Spider", 38, 39, "Dustwallow Marsh" },
        { 4415, "Giant Darkfang Spider", "Spider", 40, 41, "Dustwallow Marsh" },
    }),
    R(48, 0, "40 Nature damage", {
        { 5858, "Searing Lava Spider", "Spider", 47, 49, "Searing Gorge" },
        { 1822, "Venom Mist Lurker", "Spider", 50, 51, "Western Plaguelands" },
        { 1821, "Carrion Lurker", "Spider", 52, 53, "Western Plaguelands" },
        { 11738, "Sand Skitterer", "Spider", 55, 56, "Silithus" },
    }),
    R(60, 0, "52 Nature damage", {}),   -- Petopia: "No known training source."
} },

}

---------------------------------------------------------------------------------------------
-- Normalise: turn the compact beast rows into named fields and build the lookup tables.
-- Nothing below needs editing.
---------------------------------------------------------------------------------------------
D.order = {}          -- ability names, alphabetical
D.beastsById = {}     -- npcId -> { beast, ... } (one beast can teach several abilities)

for name, ab in pairs(D.abilities) do
    ab.name = name
    D.order[#D.order + 1] = name
    for rank, r in ipairs(ab.ranks) do
        r.rank = rank
        for i, row in ipairs(r.beasts) do
            local flag = row[7]
            local b = {
                id = row[1], name = row[2], family = row[3], minLevel = row[4], maxLevel = row[5],
                zone = row[6],
                instance = (flag == "D" and "dungeon") or (flag == "R" and "raid") or nil,
                suspect = flag == "?" or nil,
                ability = name, rank = rank,
                verified = false,   -- becomes true only through D.coords
            }
            local c = D.coords[b.id]
            if c and c.verified then b.verified = true end
            r.beasts[i] = b
            local list = D.beastsById[b.id]
            if not list then list = {}; D.beastsById[b.id] = list end
            list[#list + 1] = b
        end
    end
end
table.sort(D.order)

-- True when a pet of this family can learn the ability. family: the game's family name (enUS).
function D.FamilyCanLearn(ab, family)
    if ab.families == "all" then return true end
    if not family then return nil end
    for _, f in ipairs(ab.families) do
        if f == family then return true end
    end
    return false
end
