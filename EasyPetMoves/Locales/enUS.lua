-- Easy Pet Moves: strings. the English text is its own key, so a missing translation just shows English
-- to translate, add a file like Locales\deDE.lua after this one in the .toc:
--   if GetLocale() ~= "deDE" then return end
--   local _, ns = ...; local L = ns.L
--   L["Start guide"] = "Anleitung starten"
-- names in Data.lua are English. other locales mostly work by NPC and map ids, but "learned" messages and pet families
-- match by name, so those need:
--   ns.AbilityNames["Biss"] = "Bite"     ns.FamilyNames["Wolf"] = "Wolf"
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, k) return k end })
ns.AbilityNames = {}   -- localized ability name -> Data.lua name
ns.FamilyNames = {}    -- localized family name  -> Data.lua name
