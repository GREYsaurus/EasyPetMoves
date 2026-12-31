-- Easy Pet Moves: strings. the English text is its own key, so a missing translation shows English
-- to translate, add Locales\deDE.lua after this one in the .toc. names need ns.AbilityNames / ns.FamilyNames
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, k) return k end })
ns.AbilityNames = {}   -- localized ability name -> Data.lua name
ns.FamilyNames = {}    -- localized family name  -> Data.lua name
