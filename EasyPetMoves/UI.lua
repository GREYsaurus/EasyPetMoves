-- Easy Pet Moves: the announcement pop-up, the guide panel and a copy box.
-- All plain (non-secure) frames, so nothing here can taint or hit combat lockdown; Core still
-- opens them through ns.RunOOC so they never appear mid-fight.
local _, ns = ...
local L = ns.L
local D = ns.Data

local UI = {}
ns.UI = UI

local FONT = "Fonts\\ARIALN.TTF"
local GOLD = { 1, 0.82, 0 }

---------------------------------------------------------------------------------------------
-- Building blocks. Deliberately minimal: a dark translucent panel, plain text, text-only buttons.
---------------------------------------------------------------------------------------------

local function FS(parent, size, r, g, b, justify)
    local s = parent:CreateFontString(nil, "OVERLAY")
    s:SetFont(FONT, size, "")
    s:SetTextColor(r or 1, g or 1, b or 1)
    s:SetJustifyH(justify or "LEFT")
    s:SetJustifyV("TOP")
    return s
end

local function Fill(f, r, g, b, a, layer)
    local t = f:CreateTexture(nil, layer or "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

-- A text-only button: no box, the label brightens on hover. primary = gold.
local function Button(parent, text, width, onClick, primary)
    local b = CreateFrame("Button", nil, parent)
    local base = primary and GOLD or { 0.62, 0.64, 0.66 }
    local label = FS(b, 12, base[1], base[2], base[3], "CENTER")
    label:SetPoint("CENTER", 0, 0)
    label:SetText(text)
    b.label = label
    local w = label:GetStringWidth()
    b:SetSize((type(w) == "number" and w > 0) and (w + 8) or (width or 80), 18)
    b:SetScript("OnEnter", function(self)
        label:SetTextColor(1, 1, 1)
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(self.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function()
        label:SetTextColor(base[1], base[2], base[3])
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function(self) onClick(self) end)
    return b
end

local windows = {}   -- key -> { frame, default point }

local function Window(name, key, width, height, title, dPoint, dx, dy)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(width, height)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint(1)
        ns.db.pos[key] = { point, rel, x, y }
    end)
    Fill(f, 0, 0, 0, 0.72)

    -- no title bar: one small grey caption line and a faint x
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 0, -4)
    bar:SetPoint("TOPRIGHT", 0, -4)
    bar:SetHeight(14)
    local t = FS(bar, 10, 0.5, 0.52, 0.54)
    t:SetPoint("LEFT", 9, 0)
    t:SetPoint("RIGHT", -20, 0)
    t:SetWordWrap(false)
    t:SetText(title or "")
    f.titleText = t
    f.bar = bar

    local close = CreateFrame("Button", nil, bar)
    close:SetSize(16, 14)
    close:SetPoint("RIGHT", -3, 0)
    local x = FS(close, 12, 0.5, 0.52, 0.54, "CENTER")
    x:SetPoint("CENTER", 0, 0)
    x:SetText("x")
    close:SetScript("OnEnter", function() x:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() x:SetTextColor(0.5, 0.52, 0.54) end)
    close:SetScript("OnClick", function() f:Hide() end)
    f.close = close

    windows[key] = { frame = f, point = dPoint, x = dx, y = dy }
    local p = ns.db.pos[key]
    if type(p) == "table" and p[1] then
        f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        f:SetPoint(dPoint, UIParent, dPoint, dx, dy)
    end
    f:Hide()
    return f
end

function UI.ResetPositions()
    for _, w in pairs(windows) do
        w.frame:ClearAllPoints()
        w.frame:SetPoint(w.point, UIParent, w.point, w.x, w.y)
    end
end

---------------------------------------------------------------------------------------------
-- The announcement pop-up
---------------------------------------------------------------------------------------------

local popup

local VERDICT_COLOR = {
    can = { 0.35, 1, 0.35 }, has = { 0.6, 0.85, 1 }, cannot = { 1, 0.4, 0.35 },
    level = { 1, 0.75, 0.3 }, nopet = { 0.8, 0.8, 0.8 }, unknown = { 0.8, 0.8, 0.8 },
}

local function CreatePopup()
    local f = Window("EasyPetMovesPopup", "popup", 320, 150, L["New pet skill"], "TOP", 0, -150)

    f.head = FS(f, 14, 1, 1, 1)
    f.head:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 9, -4)
    f.head:SetPoint("RIGHT", -12, 0)

    f.effect = FS(f, 11, 0.6, 0.63, 0.66)
    f.effect:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 0, -2)
    f.effect:SetPoint("RIGHT", -12, 0)
    f.effect:SetWordWrap(true)

    f.how = FS(f, 12, 0.85, 0.86, 0.88)
    f.how:SetPoint("TOPLEFT", f.effect, "BOTTOMLEFT", 0, -6)
    f.how:SetPoint("RIGHT", -12, 0)
    f.how:SetWordWrap(true)
    f.how:SetSpacing(2)

    f.pet = FS(f, 12, 1, 1, 1)
    f.pet:SetPoint("TOPLEFT", f.how, "BOTTOMLEFT", 0, -6)
    f.pet:SetPoint("RIGHT", -12, 0)
    f.pet:SetWordWrap(true)
    f.pet:SetSpacing(2)

    f.more = FS(f, 10, 0.5, 0.52, 0.54)
    f.more:SetPoint("TOPLEFT", f.pet, "BOTTOMLEFT", 0, -4)
    f.more:SetPoint("RIGHT", -12, 0)

    f.start = Button(f, L["Start guide"], 120, function()
        local c = f.cand
        f.handled = true
        f:Hide()
        ns.Guide.Start(c.ability, c.rank)
    end, true)
    f.skip = Button(f, L["Skip guide, use current pet"], 250, function()
        local c = f.cand
        f.handled = true
        f:Hide()
        ns.Guide.Start(c.ability, c.rank, "pet")
    end)
    f.skip.tip = L["Don't tame anything new: go straight to teaching your current pet with Beast Training (or the pet trainer for trainer skills)."]
    f.later = Button(f, L["Remind me later"], 120, function()
        f:Hide()   -- OnHide snoozes
    end)
    f.later.tip = L["Asks again in 15 minutes, or when you level up or change zone."]
    f.dismiss = Button(f, L["Dismiss this skill"], 126, function()
        local c = f.cand
        f.handled = true
        ns.Dismiss(c.ability, c.rank)
        ns.Print(string.format(L["%s won't be announced again until a higher rank is available. /epm forget %s undoes this."], c.ability, c.ability:lower()))
        f:Hide()
    end)

    -- closing with the x or Escape counts as "Remind me later"
    f:SetScript("OnHide", function(self)
        if not self.handled and self.cand then ns.Snooze(self.cand.ability, self.cand.rank) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "EasyPetMovesPopup") end
    return f
end

function UI.HidePopup()
    if popup then popup:Hide() end
end

-- cand: { ability, rank, inZone }; others: how many more skills are available.
function UI.ShowPopup(cand, others)
    popup = popup or CreatePopup()
    local f = popup
    local ab = D.abilities[cand.ability]
    local r = ab.ranks[cand.rank]
    f.cand = cand
    f.handled = nil

    f.head:SetText(string.format("%s  |cffffd100%s|r", cand.ability, string.format(L["Rank %d"], cand.rank)))
    local tp = r.tp > 0 and string.format(L["  ·  %d training points"], r.tp) or ""
    f.effect:SetText(string.format(L["%s  ·  pet level %d"], r.effect or "", r.level) .. tp)

    if ab.source == "trainer" then
        f.how:SetText(L["Taught by pet trainers."])
    else
        local beasts, tooHigh, inZone = ns.BeastsFor(cand.ability, cand.rank)
        local parts = {}
        for i = 1, math.min(1, #beasts) do
            local b = beasts[i]
            parts[#parts + 1] = string.format("%s (%d-%d, %s%s)", b.name, b.minLevel, b.maxLevel,
                b.zone, inZone[b] == 1 and L[", |cff40ff40this zone|r"] or "")
        end
        local extra = #beasts > 1 and string.format(L[" and %d more"], #beasts - 1) or ""
        f.how:SetText(L["Tame: "] .. table.concat(parts, "; ") .. extra)
    end

    local status, verdict = ns.PetVerdict(cand.ability, cand.rank)
    if status == "can" and ab.source == "tame" and ns.KnownRank(cand.ability) < cand.rank then
        verdict = verdict .. " " .. L["You still have to learn it yourself first, by taming a beast that knows it."]
    end
    local col = VERDICT_COLOR[status] or VERDICT_COLOR.unknown
    f.pet:SetText(verdict)
    f.pet:SetTextColor(col[1], col[2], col[3])

    f.more:SetText(others and others > 0 and string.format(L["+%d more: /epm list"], others) or "")

    -- layout: buttons at the bottom, height from the text
    f.skip:SetShown(status == "can")
    local textH = f.head:GetStringHeight() + f.effect:GetStringHeight() + f.how:GetStringHeight()
        + f.pet:GetStringHeight() + f.more:GetStringHeight() + 18
    local rows = (status == "can") and 2 or 1
    f:SetHeight(18 + 4 + textH + rows * 20 + 10)
    f.start:ClearAllPoints(); f.later:ClearAllPoints(); f.dismiss:ClearAllPoints(); f.skip:ClearAllPoints()
    f.start:SetPoint("BOTTOMLEFT", 5, 6)
    f.later:SetPoint("LEFT", f.start, "RIGHT", 8, 0)
    f.dismiss:SetPoint("LEFT", f.later, "RIGHT", 8, 0)
    f.skip:SetPoint("BOTTOMLEFT", f.start, "TOPLEFT", 0, 2)

    f:Show()
    f:Raise()
    if ns.db.sound and PlaySound and SOUNDKIT and SOUNDKIT.TUTORIAL_POPUP then
        pcall(PlaySound, SOUNDKIT.TUTORIAL_POPUP)
    end
end

---------------------------------------------------------------------------------------------
-- The guide panel
---------------------------------------------------------------------------------------------

local guide
local ROWS = 5
local ROW_H = 15

local function RowTooltip(self)
    local b = self.beast
    if not b then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(b.name, 1, 0.82, 0)
    GameTooltip:AddLine(string.format(L["%s, level %d-%d"], b.family, b.minLevel, b.maxLevel), 1, 1, 1)
    GameTooltip:AddLine(b.zone .. (b.instance and (" (" .. b.instance .. ")") or ""), 1, 1, 1)
    GameTooltip:AddLine(string.format(L["Knows %s rank %d, so taming it and fighting with it teaches you that rank."], b.ability, b.rank), 0.8, 0.8, 0.8, true)
    local spot = ns.BeastSpot(b)
    if spot then
        local src = spot.source == "verified" and L["verified"] or spot.source == "seen" and L["where you targeted one"]
            or spot.source == "questie" and L["Questie spawn data"] or L["unverified"]
        GameTooltip:AddLine(string.format(L["Arrow: %.1f, %.1f (%s)"], spot.x, spot.y, src), 0.4, 1, 0.4)
    else
        GameTooltip:AddLine(L["No coordinates yet: no arrow, zone only."], 1, 0.6, 0.3, true)
    end
    if b.suspect then GameTooltip:AddLine(L["Petopia's entry looks wrong. Double-check with Beast Lore."], 1, 0.4, 0.3, true) end
    GameTooltip:AddLine("NPC " .. b.id, 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function CreateGuide()
    local f = Window("EasyPetMovesGuide", "guide", 240, 120, "", "RIGHT", -60, 60)
    f:SetFrameStrata("MEDIUM")
    f.close:SetScript("OnClick", function()
        f:Hide()
        ns.Print(L["Guide hidden. /epm guide shows it again, /epm stop ends it."])
    end)

    f.step = FS(f, 13, 1, 1, 1)
    f.step:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 9, -4)
    f.step:SetPoint("RIGHT", -10, 0)
    f.step:SetWordWrap(true)

    f.body = FS(f, 11, 0.75, 0.77, 0.79)
    f.body:SetPoint("TOPLEFT", f.step, "BOTTOMLEFT", 0, -3)
    f.body:SetPoint("RIGHT", -10, 0)
    f.body:SetWordWrap(true)
    f.body:SetSpacing(2)

    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", f.body, "BOTTOMLEFT", -3, -6)
    f.list:SetPoint("RIGHT", -6, 0)
    f.list:SetHeight(ROWS * ROW_H)
    f.list:EnableMouseWheel(true)
    f.list:SetScript("OnMouseWheel", function(_, delta)
        f.offset = math.max(0, math.min((f.offset or 0) - delta, math.max(0, #(f.beasts or {}) - ROWS)))
        UI.RefreshGuide()
    end)
    f.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, f.list)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT")
        row.bg = Fill(row, 1, 1, 1, 0)
        row.text = FS(row, 11, 1, 1, 1)
        row.text:SetPoint("LEFT", 4, 0)
        row.text:SetPoint("RIGHT", -4, 0)
        row.text:SetJustifyV("MIDDLE")
        row.text:SetWordWrap(false)
        row:SetScript("OnEnter", RowTooltip)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:SetScript("OnClick", function(self)
            if self.beast then ns.Guide.SelectBeast(self.beast) end
        end)
        f.rows[i] = row
    end
    f.listNote = FS(f, 10, 0.5, 0.52, 0.54)
    f.listNote:SetPoint("TOPLEFT", f.list, "BOTTOMLEFT", 4, -2)
    f.listNote:SetPoint("RIGHT", -10, 0)

    f.back = Button(f, L["Back"], 60, function() ns.Guide.Back() end)
    f.back:SetPoint("BOTTOMLEFT", 5, 5)
    f.stop = Button(f, L["Stop"], 60, function() ns.Guide.Stop() end)
    f.stop:SetPoint("LEFT", f.back, "RIGHT", 5, 0)
    f.stop.tip = L["End this guide. Nothing you learned is lost."]
    f.next = Button(f, L["Next"], 90, function() ns.Guide.Next() end, true)
    f.next:SetPoint("BOTTOMRIGHT", -5, 5)
    f.next.tip = L["Steps complete by themselves when I can tell. Next is the manual way."]
    return f
end

function UI.ShowGuide(force)
    guide = guide or CreateGuide()
    if not ns.Guide.Active() then
        guide:Hide()
        return
    end
    if force or not guide:IsShown() then guide:Show() else guide:Hide() end
    UI.RefreshGuide()
end

function UI.RefreshGuide()
    if not guide then
        if not ns.Guide.Active() then return end
        guide = CreateGuide()
        guide:Show()
    end
    local f = guide
    local g = ns.char and ns.char.guide
    if not g then
        f:Hide()
        return
    end
    local id = g.steps[g.step]
    local title, body = ns.Guide.Describe(id)
    f.titleText:SetText(string.format("%s %s  ·  %d/%d", g.ability, string.format(L["R%d"], g.rank), g.step, #g.steps))
    f.step:SetText(title)
    f.body:SetText(body)

    local showList = id == "pick" or id == "travel"
    local listH = 0
    if showList then
        local beasts, tooHigh, inZone = ns.BeastsFor(g.ability, g.rank)
        f.beasts = beasts
        f.offset = math.max(0, math.min(f.offset or 0, math.max(0, #beasts - ROWS)))
        local visible = math.min(ROWS, #beasts)
        for i = 1, ROWS do
            local row = f.rows[i]
            local b = beasts[i + f.offset]
            row.beast = b
            if b then
                local here = inZone[b] == 1 and "|cff40ff40•|r " or "   "
                local mark = ns.BeastSpot(b) and "" or " |cffff9944?|r"
                row.text:SetText(string.format("%s%s  |cffaaaaaa%d-%d  %s|r%s%s", here, b.name, b.minLevel, b.maxLevel,
                    b.zone, b.instance and " |cffaaaaaa(" .. b.instance .. ")|r" or "", mark))
                if b.id == g.beastId then row.bg:SetColorTexture(1, 1, 1, 0.10) else row.bg:SetColorTexture(1, 1, 1, 0) end
                row:Show()
            else
                row:Hide()
            end
        end
        listH = visible * ROW_H + 8
        f.list:SetHeight(math.max(1, visible * ROW_H))
        f.list:Show()
        local note = {}
        if #beasts > ROWS then note[#note + 1] = string.format(L["%d-%d of %d, scroll"], f.offset + 1, f.offset + visible, #beasts) end
        if tooHigh > 0 then note[#note + 1] = string.format(L["%d above your level"], tooHigh) end
        if #beasts == 0 then note[#note + 1] = L["No tameable beast at your level outside dungeons. See the options to include dungeons."] end
        f.listNote:SetText(table.concat(note, "  ·  "))
        f.listNote:SetShown(#note > 0)
        if #note > 0 then listH = listH + f.listNote:GetStringHeight() + 4 end
    else
        f.list:Hide()
        f.listNote:Hide()
    end

    f.back:SetShown(g.step > 1)
    f.stop:ClearAllPoints()
    if g.step > 1 then f.stop:SetPoint("LEFT", f.back, "RIGHT", 5, 0) else f.stop:SetPoint("BOTTOMLEFT", 5, 5) end
    f.next.label:SetText(g.step >= #g.steps and L["Done"] or L["Next"])
    f:SetHeight(18 + 4 + f.step:GetStringHeight() + 3 + f.body:GetStringHeight() + listH + 30)
end

---------------------------------------------------------------------------------------------
-- Copy box (Discord link, exported coordinates). The game can't write to the clipboard, so the
-- text is shown selected: Ctrl+C copies it.
---------------------------------------------------------------------------------------------

local copy

local function CreateCopy()
    local f = Window("EasyPetMovesCopy", "copy", 520, 150, "", "CENTER", 0, 120)
    f.hint = FS(f, 11, 0.75, 0.77, 0.79)
    f.hint:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 9, -4)
    f.hint:SetPoint("RIGHT", -10, 0)
    f.hint:SetWordWrap(true)

    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", f.hint, "BOTTOMLEFT", -2, -8)
    box:SetPoint("BOTTOMRIGHT", -8, 8)
    Fill(box, 1, 1, 1, 0.05)
    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 6, -4)
    scroll:SetPoint("BOTTOMRIGHT", -6, 4)
    scroll:EnableMouseWheel(true)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFont(FONT, 12, "")
    edit:SetTextColor(1, 1, 1)
    edit:SetWidth(490)
    scroll:SetScrollChild(edit)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, edit:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 30)))
    end)
    edit:SetScript("OnEscapePressed", function() f:Hide() end)
    edit:SetScript("OnTextChanged", function(self, user)
        if user and f.text then self:SetText(f.text); self:HighlightText() end
    end)
    edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    f.edit = edit
    f:SetScript("OnHide", function() edit:ClearFocus() end)
    if UISpecialFrames then table.insert(UISpecialFrames, "EasyPetMovesCopy") end
    return f
end

function UI.ShowCopy(title, text, hint)
    copy = copy or CreateCopy()
    local lines = select(2, text:gsub("\n", "\n")) + 1
    copy.titleText:SetText(title)
    copy.hint:SetText(hint or L["Press Ctrl+C to copy, then Escape to close."])
    copy.text = text
    copy:SetHeight(math.min(420, 24 + 8 + (copy.hint:GetStringHeight() or 14) + 8 + lines * 14 + 26))
    copy.edit:SetText(text)
    copy:Show()
    copy:Raise()
    copy.edit:SetFocus()
    copy.edit:HighlightText()
end
