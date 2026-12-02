-- Easy Pet Moves: strings. English text is its own key, so a missing translation shows English.
-- To translate: add a file like Locales\deDE.lua after this one in the .toc that does
--   if GetLocale() ~= "deDE" then return end
--   local _, ns = ...; local L = ns.L
--   L["Start guide"] = "Anleitung starten"
--
-- Ability, family and zone names in Data.lua are English. On other locales the addon still
-- works from NPC ids and map ids where it can, but "learned" messages and pet families are
-- matched by name, so add them to ns.AbilityNames / ns.FamilyNames below for your language:
--   ns.AbilityNames["Biss"] = "Bite"     ns.FamilyNames["Wolf"] = "Wolf"
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, k) return k end })
ns.AbilityNames = {}   -- localized ability name -> Data.lua name
ns.FamilyNames = {}    -- localized family name  -> Data.lua name
