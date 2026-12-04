-- Easy Pet Moves: the options panel (Options > AddOns > Easy Pet Moves, or /epm options).
-- Built from plain widgets so it doesn't depend on any one client's settings templates.
local _, ns = ...
local L = ns.L

local O = { widgets = {} }
ns.Options = O

local function Header(parent, text, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 16, y)
    fs:SetText(text)
    return y - 22
end

local function Note(parent, text, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", 20, y)
    fs:SetWidth(560)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return y - (fs:GetStringHeight() or 12) - 8
end

local function Checkbox(parent, label, y, key, after)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 20, y)
    local text = cb.Text or cb.text
    if type(text) ~= "table" then text = nil end
    if not text then
        text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    end
    text:SetText(label)
    cb:SetScript("OnClick", function(self)
        ns.db[key] = self:GetChecked() and true or false
        if after then after() end
    end)
    cb.Refresh = function() cb:SetChecked(ns.db[key] and true or false) end
    O.widgets[#O.widgets + 1] = cb
    return y - 26
end

local function Slider(parent, label, y, key, min, max, step, fmt, after)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", 26, y - 2)
    local s = CreateFrame("Slider", nil, parent)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(200, 16)
    s:SetPoint("TOPLEFT", 240, y)
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetColorTexture(1, 1, 1, 0.15)
    track:SetPoint("LEFT"); track:SetPoint("RIGHT")
    track:SetHeight(4)
    local thumb = s:CreateTexture(nil, "ARTWORK")
    thumb:SetColorTexture(1, 0.82, 0, 1)
    thumb:SetSize(10, 16)
    s:SetThumbTexture(thumb)
    local function show(v) fs:SetText(label .. ": |cffffffff" .. string.format(fmt, v) .. "|r") end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        ns.db[key] = v
        show(v)
        if after then after() end
    end)
    s.Refresh = function()
        s:SetValue(ns.db[key] or min)
        show(ns.db[key] or min)
    end
    O.widgets[#O.widgets + 1] = s
    return y - 28
end

local function PushButton(parent, label, x, y, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetPoint("TOPLEFT", x, y)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
end

local function Build(panel)
    local navApply = function() if ns.Nav then ns.Nav.ApplySettings() end end
    local y = -16
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, y)
    title:SetText("Easy Pet Moves  |cff888888v" .. ns.Version() .. "|r")
    y = y - 24
    y = Note(panel, L["Tells hunters when a new pet skill is available and walks you through learning it. Data: Petopia Forever."], y)

    y = Header(panel, L["Announcements"], y)
    y = Checkbox(panel, L["Enable Easy Pet Moves"], y, "enabled")
    y = Checkbox(panel, L["Show the pop-up when a new skill is available"], y, "popup")
    y = Checkbox(panel, L["Play sounds"], y, "sound")
    y = Checkbox(panel, L["Only announce skills my current pet's family can learn"], y, "onlyMyFamily")
    y = Checkbox(panel, L["Include pet-trainer skills (Growl, Great Stamina, Natural Armor, resistances)"], y, "includeTrainer")
    y = Checkbox(panel, L["Count beasts inside dungeons and raids as a way to learn a skill"], y, "includeDungeon")

    y = Header(panel, L["Arrow and waypoint"], y - 6)
    y = Slider(panel, L["Arrow scale"], y, "arrowScale", 0.5, 2, 0.05, "%.2f", navApply)
    y = Slider(panel, L["Arrive within (yards)"], y, "arriveYards", 10, 60, 5, "%d")
    y = Checkbox(panel, L["Lock the arrow in place"], y, "arrowLocked")
    y = Checkbox(panel, L["Show the waypoint on the world map"], y, "mapPin", navApply)
    y = Checkbox(panel, L["Show the waypoint on the minimap"], y, "minimapPin", navApply)
    y = Checkbox(panel, L["Also set the game's own map pin (replaces a pin you placed)"], y, "nativePin")
    y = Checkbox(panel, L["Show the Easy Pet Moves button on the minimap"], y, "minimapButton", function()
        if ns.UI then ns.UI.UpdateMinimapButton() end
    end)
    y = Checkbox(panel, L["Use Questie's spawn points for beasts without coordinates (if Questie is installed)"], y, "useQuestie")

    y = y - 8
    PushButton(panel, L["Show arrow to move it"], 20, y, 170, function() if ns.Nav then ns.Nav.Preview() end end)
    PushButton(panel, L["Clear waypoint"], 196, y, 120, function() if ns.Nav then ns.Nav.Clear() end end)
    PushButton(panel, L["Reset positions"], 322, y, 120, function()
        ns.db.pos = {}
        if ns.UI then ns.UI.ResetPositions() end
        if ns.Nav then ns.Nav.ResetPosition() end
    end)
    y = y - 30
    PushButton(panel, L["Show guide"], 20, y, 110, function()
        if ns.Guide.Active() then ns.UI.ShowGuide(true) else ns.Print(L["No guide is running. Try /epm list."]) end
    end)
    PushButton(panel, L["Skill list"], 136, y, 110, function() ns.UI.ShowList() end)
    PushButton(panel, L["What can I learn?"], 252, y, 140, function() ns.Check("manual") end)
    PushButton(panel, L["Discord"], 398, y, 90, function()
        ns.UI.ShowCopy(L["Join our Discord"], ns.DISCORD, L["Bug reports, ideas, help and release notes. Press Ctrl+C to copy the link."])
    end)
    y = y - 34
    y = Checkbox(panel, L["Debug messages in chat"], y, "debug")
end

local function Refresh()
    for _, w in ipairs(O.widgets) do w.Refresh() end
end

local function Create()
    local panel = CreateFrame("Frame", "EasyPetMovesOptions", UIParent)
    panel.name = "Easy Pet Moves"
    panel:Hide()
    panel:SetScript("OnShow", function(self)
        if not self.built then
            self.built = true
            Build(self)
        end
        Refresh()
    end)
    O.panel = panel
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        O.category = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function O.Open()
    if not O.panel then return end
    if O.category and Settings and Settings.OpenToCategory then
        local id = O.category.GetID and O.category:GetID() or O.category.ID
        pcall(Settings.OpenToCategory, id)
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(O.panel)
    end
end

ns.On("PLAYER_LOGIN", function()
    if not ns.isHunter then return end   -- no options entry on other classes
    local ok, err = pcall(Create)
    if not ok then ns.Debug("options panel failed:", err) end
end)
