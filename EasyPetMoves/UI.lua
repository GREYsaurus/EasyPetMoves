-- Easy Pet Moves: the announcement pop-up, the guide panel and a copy box.
-- All plain (non-secure) frames, so nothing here can taint or hit combat lockdown; Core still
-- opens them through ns.RunOOC so they never appear mid-fight.
local _, ns = ...
local L = ns.L
local D = ns.Data

local UI = {}
ns.UI = UI

local FONT = "Fonts\\ARIALN.TTF"                                  -- body text
local HEAD = "Fonts\\FRIZQT__.TTF"                               -- titles: the game's own face
local GOLD = { 1, 0.82, 0.30 }
local C = {
    caption = { 0.80, 0.68, 0.38 }, title = { 1, 0.96, 0.88 }, body = { 0.76, 0.78, 0.80 },
    muted = { 0.50, 0.53, 0.56 }, here = { 0.35, 0.90, 0.45 }, line = { 1, 1, 1, 0.07 },
}
local WARN = { 1, 0.62, 0.28 }   -- "not in this zone"
local ICON = "Interface\\Icons\\Ability_Hunter_BeastTraining"

---------------------------------------------------------------------------------------------
-- Building blocks. Minimal, but finished: a soft dark gradient panel with a hairline border
-- and a gold accent line, the game's title font, shadowed text, text-only buttons.
---------------------------------------------------------------------------------------------

local function FS(parent, size, col, justify, face)
    local s = parent:CreateFontString(nil, "OVERLAY")
    s:SetFont(face or FONT, size, "")
    col = col or C.title
    s:SetTextColor(col[1], col[2], col[3])
    s:SetShadowColor(0, 0, 0, 0.9)
    s:SetShadowOffset(1, -1)
    s:SetJustifyH(justify or "LEFT")
    s:SetJustifyV("TOP")
    return s
end

local function Tex(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

local function Fill(f, r, g, b, a, layer)
    local t = Tex(f, layer, r, g, b, a)
    t:SetAllPoints()
    return t
end

-- from = bottom (VERTICAL) or left (HORIZONTAL). Falls back to a flat colour if gradients aren't there.
local function Gradient(t, orient, r1, g1, b1, a1, r2, g2, b2, a2)
    t:SetColorTexture(1, 1, 1, 1)
    if CreateColor and t.SetGradient
        and pcall(t.SetGradient, t, orient, CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2)) then
        return
    end
    t:SetColorTexture((r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2, (a1 + a2) / 2)
end

-- a 1px hairline, horizontal unless vertical = true
local function Hairline(parent, layer, col, vertical)
    local t = Tex(parent, layer or "BORDER", col[1], col[2], col[3], col[4] or 1)
    if vertical then t:SetWidth(1) else t:SetHeight(1) end
    return t
end

-- A text-only button: no box, the label brightens on hover. primary = gold.
local function Button(parent, text, width, onClick, primary)
    local b = CreateFrame("Button", nil, parent)
    local base = primary and GOLD or C.muted
    local label = FS(b, 12, base, "CENTER", primary and HEAD or FONT)
    label:SetPoint("CENTER", 0, 0)
    label:SetText(text)
    b.label = label
    local function Size()
        local w = label:GetStringWidth()
        b:SetSize((type(w) == "number" and w > 0) and (w + 10) or (width or 80), 20)
    end
    Size()
    b.SetLabel = function(self, s) label:SetText(s); Size() end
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
local HEADER_H = 24  -- caption row; content starts below it
local PAD = 11       -- left/right text margin

-- Positions are kept by the top-left corner, so a window that changes height grows downward
-- instead of shifting. Several windows can share one key: the pop-up uses the guide's spot.
local function SavePos(f, key)
    local l, t = f:GetLeft(), f:GetTop()
    if type(l) ~= "number" or type(t) ~= "number" then return end
    ns.db.pos[key] = { "TOPLEFT", "BOTTOMLEFT", l, t }
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
end

local function ApplyPos(f, key, dPoint, dx, dy)
    f:ClearAllPoints()
    local p = ns.db.pos[key]
    if type(p) == "table" and p[1] then
        f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        f:SetPoint(dPoint, UIParent, dPoint, dx, dy)
    end
end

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
        SavePos(self, key)
    end)
    -- every time it opens, go to the latest saved spot (another window may have moved it),
    -- and turn an older centre/side anchor into a top-left one
    f:HookScript("OnShow", function(self)
        ApplyPos(self, key, dPoint, dx, dy)
        local p = ns.db.pos[key]
        if type(p) == "table" and p[1] ~= "TOPLEFT" then SavePos(self, key) end
    end)

    -- panel: a soft top-to-bottom gradient, hairline border, gold accent fading out to the right
    local bg = Tex(f, "BACKGROUND", 0, 0, 0, 1)
    bg:SetAllPoints()
    Gradient(bg, "VERTICAL", 0.03, 0.035, 0.04, 0.92, 0.10, 0.11, 0.12, 0.90)
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
        local l = Hairline(f, "BORDER", C.line); l:SetPoint(e[1]); l:SetPoint(e[2])
    end
    for _, e in ipairs({ { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local l = Hairline(f, "BORDER", C.line, true); l:SetPoint(e[1]); l:SetPoint(e[2])
    end
    local accent = Tex(f, "ARTWORK", 1, 1, 1, 1)
    accent:SetPoint("TOPLEFT"); accent:SetPoint("TOPRIGHT"); accent:SetHeight(1)
    Gradient(accent, "HORIZONTAL", GOLD[1], GOLD[2], GOLD[3], 0.85, GOLD[1], GOLD[2], GOLD[3], 0)

    -- header: small icon, a quiet gold caption, a faint x
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", 0, -5)
    bar:SetPoint("TOPRIGHT", 0, -5)
    bar:SetHeight(14)
    local icon = bar:CreateTexture(nil, "ARTWORK")
    icon:SetSize(13, 13)
    icon:SetPoint("LEFT", PAD, 0)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    icon:SetAlpha(0.9)
    local t = FS(bar, 10, C.caption)
    t:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    t:SetPoint("RIGHT", -60, 0)
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    f.titleText = t
    f.SetCaption = function(self, s) t:SetText((s or ""):upper()) end
    f:SetCaption(title)
    f.bar = bar

    local close = CreateFrame("Button", nil, bar)
    close:SetSize(18, 14)
    close:SetPoint("RIGHT", -5, 0)
    local x = FS(close, 12, C.muted, "CENTER")
    x:SetPoint("CENTER", 0, 0)
    x:SetText("x")
    close:SetScript("OnEnter", function() x:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() x:SetTextColor(C.muted[1], C.muted[2], C.muted[3]) end)
    close:SetScript("OnClick", function() f:Hide() end)
    f.close = close

    -- hairline above the footer buttons (placed by the window that uses it)
    f.footLine = Hairline(f, "BORDER", C.line)
    f.footLine:SetPoint("BOTTOMLEFT", PAD, 30)
    f.footLine:SetPoint("BOTTOMRIGHT", -PAD, 30)

    windows[name] = { frame = f, key = key, point = dPoint, x = dx, y = dy }
    ApplyPos(f, key, dPoint, dx, dy)
    f:Hide()
    return f
end

function UI.ResetPositions()
    for _, w in pairs(windows) do
        ns.db.pos[w.key] = nil
        ApplyPos(w.frame, w.key, w.point, w.x, w.y)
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
    -- shares the guide's spot (and its default), so it opens where you keep the guide
    local f = Window("EasyPetMovesPopup", "guide", 330, 150, L["New pet skill"], "RIGHT", -60, 60)

    f.head = FS(f, 15, C.title, "LEFT", HEAD)
    f.head:SetPoint("TOPLEFT", PAD, -HEADER_H - 2)
    f.head:SetPoint("RIGHT", -PAD, 0)

    f.effect = FS(f, 11, C.muted)
    f.effect:SetPoint("TOPLEFT", f.head, "BOTTOMLEFT", 0, -3)
    f.effect:SetPoint("RIGHT", -PAD, 0)
    f.effect:SetWordWrap(true)

    f.how = FS(f, 12, C.body)
    f.how:SetPoint("TOPLEFT", f.effect, "BOTTOMLEFT", 0, -8)
    f.how:SetPoint("RIGHT", -PAD, 0)
    f.how:SetWordWrap(true)
    f.how:SetSpacing(2)

    -- "None in Durotar. They're in Mulgore." (only when nothing teaches it here)
    f.warn = FS(f, 12, WARN)
    f.warn:SetPoint("TOPLEFT", f.how, "BOTTOMLEFT", 0, -4)
    f.warn:SetPoint("RIGHT", -PAD, 0)
    f.warn:SetWordWrap(true)

    -- the verdict, with a thin bar in its colour on the left
    f.pet = FS(f, 12, C.title)
    f.pet:SetPoint("TOPLEFT", f.warn, "BOTTOMLEFT", 8, -8)
    f.pet:SetPoint("RIGHT", -PAD, 0)
    f.pet:SetWordWrap(true)
    f.pet:SetSpacing(2)
    f.petBar = Tex(f, "ARTWORK", 1, 1, 1, 1)
    f.petBar:SetWidth(2)
    f.petBar:SetPoint("TOPLEFT", f.pet, "TOPLEFT", -8, 1)
    f.petBar:SetPoint("BOTTOMLEFT", f.pet, "BOTTOMLEFT", -8, -1)

    -- "+3 more skills": opens the skill list
    f.more = Button(f, "", 120, function()
        f:Hide()   -- counts as "Remind me later" for this one
        UI.ShowList()
    end)
    f.more.label:SetFont(FONT, 11, "")
    f.more:SetPoint("TOPLEFT", f.pet, "BOTTOMLEFT", -13, -3)
    f.more.tip = L["Every pet skill: what you can learn, where, and the ones you've ignored."]

    f.start = Button(f, L["Start guide"], 120, function()
        local c = f.cand
        f.handled = true
        f:Hide()
        ns.Guide.Start(c.ability, c.rank, nil, c.beastId)
    end, true)
    f.skip = Button(f, L["Skip guide, use current pet"], 250, function()
        local c = f.cand
        f.handled = true
        f:Hide()
        ns.Guide.Start(c.ability, c.rank, "pet")
    end)
    f.skip.tip = L["Don't tame anything new: go straight to teaching your current pet with Beast Training."]
    f.later = Button(f, L["Remind me later"], 120, function()
        f:Hide()   -- OnHide snoozes
    end)
    f.later.tip = L["Asks again in 15 minutes, or when you level up or change zone."]
    f.there = Button(f, L["Remind me there"], 120, function()
        local c = f.cand
        if ns.RemindInZone(c.ability, c.rank, f.zones) then
            f.handled = true
            f:Hide()
        end
    end)
    f.there.tip = L["Stay quiet about this skill until you're in a zone where a beast teaches it."]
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

    f.zones = nil
    f.warn:SetText("")
    if cand.arrived then
        f.warn:SetText(string.format(L["You're in %s now, as you asked."], cand.arrived))
        f.warn:SetTextColor(C.here[1], C.here[2], C.here[3])
    end
    do
        local zones, here = ns.SkillZones(cand.ability, cand.rank)
        if not here and #zones > 0 then
            f.zones = zones
            f.warn:SetText(string.format(L["None in %s. They're in %s."], ns.PlayerZoneName() or L["this zone"], ns.ZoneList(zones)))
            f.warn:SetTextColor(WARN[1], WARN[2], WARN[3])
            f.there:SetLabel(#zones == 1 and string.format(L["Remind me in %s"], zones[1]) or L["Remind me there"])
        end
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
    f.petBar:SetColorTexture(col[1], col[2], col[3], 0.8)

    f.more:SetLabel(others and others > 0 and string.format(L["+%d more: see the list"], others) or L["See all pet skills"])

    -- layout: buttons in the footer, the optional "skip" link just above the hairline
    local showSkip, showThere = status == "can", f.zones ~= nil
    f.skip:SetShown(showSkip)
    f.there:SetShown(showThere)
    local hasWarn = (f.warn:GetText() or "") ~= ""
    local warnH = hasWarn and (4 + f.warn:GetStringHeight()) or 0
    f.warn:SetShown(hasWarn)
    f.pet:ClearAllPoints()
    f.pet:SetPoint("TOPLEFT", hasWarn and f.warn or f.how, "BOTTOMLEFT", 8, -8)
    f.pet:SetPoint("RIGHT", -PAD, 0)
    local textH = f.head:GetStringHeight() + 3 + f.effect:GetStringHeight() + 8 + f.how:GetStringHeight()
        + warnH + 8 + f.pet:GetStringHeight() + 3 + 20
    local skipH = (showSkip or showThere) and 22 or 0
    f:SetHeight(HEADER_H + 2 + textH + 10 + skipH + 32)
    f.start:ClearAllPoints(); f.later:ClearAllPoints(); f.dismiss:ClearAllPoints()
    f.skip:ClearAllPoints(); f.there:ClearAllPoints()
    f.start:SetPoint("BOTTOMLEFT", PAD - 5, 6)
    f.later:SetPoint("LEFT", f.start, "RIGHT", 6, 0)
    f.dismiss:SetPoint("LEFT", f.later, "RIGHT", 6, 0)
    -- the row above the hairline: "Remind me in <zone>", then "Skip guide"
    f.there:SetPoint("BOTTOMLEFT", PAD - 5, 34)
    if showThere then
        f.skip:SetPoint("LEFT", f.there, "RIGHT", 8, 0)
    else
        f.skip:SetPoint("BOTTOMLEFT", PAD - 5, 34)
    end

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
local ROW_H = 17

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
    local f = Window("EasyPetMovesGuide", "guide", 268, 120, "", "RIGHT", -60, 60)
    f:SetFrameStrata("MEDIUM")
    f.close:SetScript("OnClick", function()
        f:Hide()
        ns.Print(L["Guide hidden. /epm guide shows it again, /epm stop ends it."])
    end)
    f.pips = {}

    f.step = FS(f, 13, C.title, "LEFT", HEAD)
    f.step:SetPoint("TOPLEFT", PAD, -HEADER_H - 2)
    f.step:SetPoint("RIGHT", -PAD, 0)
    f.step:SetWordWrap(true)

    f.body = FS(f, 12, C.body)
    f.body:SetPoint("TOPLEFT", f.step, "BOTTOMLEFT", 0, -5)
    f.body:SetPoint("RIGHT", -PAD, 0)
    f.body:SetWordWrap(true)
    f.body:SetSpacing(2)

    f.warn = FS(f, 12, WARN)
    f.warn:SetPoint("TOPLEFT", f.body, "BOTTOMLEFT", 0, -5)
    f.warn:SetPoint("RIGHT", -PAD, 0)
    f.warn:SetWordWrap(true)

    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", f.warn, "BOTTOMLEFT", -5, -10)
    f.list:SetPoint("RIGHT", -6, 0)
    f.list:SetHeight(ROWS * ROW_H)
    f.list:EnableMouseWheel(true)
    f.list:SetScript("OnMouseWheel", function(_, delta)
        f.offset = math.max(0, math.min((f.offset or 0) - delta, math.max(0, #(f.beasts or {}) - ROWS)))
        UI.RefreshGuide()
    end)
    f.listLine = Hairline(f.list, "BORDER", C.line)
    f.listLine:SetPoint("BOTTOMLEFT", f.list, "TOPLEFT", 5, 4)
    f.listLine:SetPoint("BOTTOMRIGHT", f.list, "TOPRIGHT", -5, 4)
    f.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, f.list)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT")
        row.bg = Fill(row, 1, 1, 1, 0)
        row.sel = Tex(row, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 0.9)
        row.sel:SetWidth(2)
        row.sel:SetPoint("TOPLEFT", 0, -2)
        row.sel:SetPoint("BOTTOMLEFT", 0, 2)
        row.dot = Tex(row, "ARTWORK", C.here[1], C.here[2], C.here[3], 1)
        row.dot:SetSize(4, 4)
        row.dot:SetPoint("LEFT", 6, 0)
        row.zone = FS(row, 11, C.muted, "RIGHT")
        row.zone:SetPoint("RIGHT", -5, 0)
        row.zone:SetWidth(86)
        row.zone:SetJustifyV("MIDDLE")
        row.zone:SetWordWrap(false)
        row.lvl = FS(row, 11, C.muted, "RIGHT")
        row.lvl:SetPoint("RIGHT", row.zone, "LEFT", -6, 0)
        row.lvl:SetWidth(32)
        row.lvl:SetJustifyV("MIDDLE")
        row.name = FS(row, 12, C.title)
        row.name:SetPoint("LEFT", 14, 0)
        row.name:SetPoint("RIGHT", row.lvl, "LEFT", -4, 0)
        row.name:SetJustifyV("MIDDLE")
        row.name:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if not self.selected then self.bg:SetColorTexture(1, 1, 1, 0.05) end
            RowTooltip(self)
        end)
        row:SetScript("OnLeave", function(self)
            if not self.selected then self.bg:SetColorTexture(1, 1, 1, 0) end
            GameTooltip:Hide()
        end)
        row:SetScript("OnClick", function(self)
            if self.beast then ns.Guide.SelectBeast(self.beast) end
        end)
        f.rows[i] = row
    end
    f.listNote = FS(f, 10, C.muted)
    f.listNote:SetPoint("TOPLEFT", f.list, "BOTTOMLEFT", 5, -4)
    f.listNote:SetPoint("RIGHT", -PAD, 0)

    f.back = Button(f, L["Back"], 60, function() ns.Guide.Back() end)
    f.back:SetPoint("BOTTOMLEFT", PAD - 5, 6)
    f.stop = Button(f, L["Stop"], 60, function() ns.Guide.Stop() end)
    f.stop:SetPoint("LEFT", f.back, "RIGHT", 4, 0)
    f.stop.tip = L["End this guide. Nothing you learned is lost."]
    f.next = Button(f, L["Next"], 90, function() ns.Guide.Next() end, true)
    f.next:SetPoint("BOTTOMRIGHT", -(PAD - 5), 6)
    f.next.tip = L["Steps complete by themselves when I can tell. Next is the manual way."]
    -- snooze, on every step: "Remind me in <zone>" when the beast is elsewhere, else "Remind me later"
    f.snooze = Button(f, L["Remind me later"], 110, function() ns.Guide.Snooze() end)
    f.snooze:SetPoint("BOTTOMLEFT", PAD - 5, 34)
    return f
end

-- step progress: one short bar per step, left of the x. Done and current in gold, the rest faint.
local function SetPips(f, n, cur)
    for i = 1, math.max(n, #f.pips) do
        local p = f.pips[i]
        if not p and i <= n then
            p = Tex(f.bar, "ARTWORK", 1, 1, 1, 1)
            p:SetSize(9, 2)
            f.pips[i] = p
        end
        if p then
            if i <= n then
                p:ClearAllPoints()
                p:SetPoint("RIGHT", f.close, "LEFT", -6 - (n - i) * 12, 0)
                if i < cur then p:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.45)
                elseif i == cur then p:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
                else p:SetColorTexture(1, 1, 1, 0.14) end
                p:Show()
            else
                p:Hide()
            end
        end
    end
    -- the caption stops short of the bars (a long skill name is cut with "..." instead)
    local t = f.titleText
    t:ClearAllPoints()
    t:SetPoint("LEFT", f.bar, "LEFT", PAD + 19, 0)
    if n > 0 and f.pips[1] then
        t:SetPoint("RIGHT", f.pips[1], "LEFT", -8, 0)
    else
        t:SetPoint("RIGHT", f.close, "LEFT", -8, 0)
    end
end

function UI.ShowGuide(force)
    guide = guide or CreateGuide()
    if not ns.Guide.Active() or ns.Guide.Paused() then
        guide:Hide()
        return
    end
    if force or not guide:IsShown() then guide:Show() else guide:Hide() end
    UI.RefreshGuide()
end

function UI.HideGuide()
    if guide then guide:Hide() end
end

function UI.RefreshGuide()
    if not guide then
        if not ns.Guide.Active() or ns.Guide.Paused() then return end
        guide = CreateGuide()
        guide:Show()
    end
    local f = guide
    local g = ns.char and ns.char.guide
    if not g or g.paused then
        f:Hide()
        return
    end
    local id = g.steps[g.step]
    local title, body = ns.Guide.Describe(id)
    f:SetCaption(string.format("%s  ·  %s", g.ability, string.format(L["Rank %d"], g.rank)))
    SetPips(f, #g.steps, g.step)
    f.step:SetText(title)
    f.body:SetText(body)

    local warning, zones = ns.Guide.ZoneWarning()
    f.warn:SetText(warning or "")
    local warnH = warning and (5 + f.warn:GetStringHeight()) or 0
    f.warn:SetShown(warning ~= nil)
    f.list:ClearAllPoints()
    f.list:SetPoint("TOPLEFT", warning and f.warn or f.body, "BOTTOMLEFT", -5, -10)
    f.list:SetPoint("RIGHT", -6, 0)
    if zones then
        f.snooze:SetLabel(#zones == 1 and string.format(L["Remind me in %s"], zones[1]) or L["Remind me there"])
        f.snooze.tip = string.format(L["Put the guide away, keeping your progress. It comes back when you're in %s."], ns.ZoneList(zones))
    else
        f.snooze:SetLabel(L["Remind me later"])
        f.snooze.tip = L["Put the guide away for 15 minutes, keeping your progress. /epm guide brings it back sooner."]
    end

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
                row.dot:SetShown(inZone[b] == 1)
                row.name:SetText(b.name .. (ns.BeastSpot(b) and "" or " |cffff9944?|r"))
                row.lvl:SetText(b.minLevel == b.maxLevel and tostring(b.minLevel) or (b.minLevel .. "-" .. b.maxLevel))
                row.zone:SetText(b.instance or b.zone)
                row.selected = b.id == g.beastId
                row.sel:SetShown(row.selected)
                row.bg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], row.selected and 0.08 or 0)
                row:Show()
            else
                row:Hide()
            end
        end
        listH = 10 + visible * ROW_H
        f.list:SetHeight(math.max(1, visible * ROW_H))
        f.list:Show()
        local note = {}
        if #beasts > ROWS then note[#note + 1] = string.format(L["%d-%d of %d, scroll"], f.offset + 1, f.offset + visible, #beasts) end
        if tooHigh > 0 then note[#note + 1] = string.format(L["%d above your level"], tooHigh) end
        if #beasts == 0 then note[#note + 1] = L["No tameable beast at your level outside dungeons. See the options to include dungeons."] end
        f.listNote:SetText(table.concat(note, "  ·  "))
        f.listNote:SetShown(#note > 0)
        if #note > 0 then listH = listH + 4 + f.listNote:GetStringHeight() end
    else
        f.list:Hide()
        f.listNote:Hide()
    end

    f.back:SetShown(g.step > 1)
    f.stop:ClearAllPoints()
    if g.step > 1 then f.stop:SetPoint("LEFT", f.back, "RIGHT", 4, 0) else f.stop:SetPoint("BOTTOMLEFT", PAD - 5, 6) end
    f.next:SetLabel(g.step >= #g.steps and L["Done"] or L["Next"])
    f:SetHeight(HEADER_H + 2 + f.step:GetStringHeight() + 5 + f.body:GetStringHeight() + warnH + listH + 12 + 22 + 32)
end

---------------------------------------------------------------------------------------------
-- The skill list: every pet skill on the left, the chosen one on the right with its ranks,
-- the beasts that teach the chosen rank, and buttons to start a guide or ignore it.
---------------------------------------------------------------------------------------------

local list
local LIST_W, LIST_H = 580, 480
local LEFT_W = 200          -- skill column
local RX = LEFT_W + 12      -- right column's left edge
local SKILL_ROWS = 19
local BEAST_POOL = 16
local TABS = { { "learn", L["Learnable"] }, { "all", L["All"] }, { "ignored", L["Ignored"] } }

local STATE_ORDER = { guide = 1, new = 2, waiting = 3, ignored = 4, known = 5, later = 6, max = 7 }

-- the short status on the right of a skill row, and its colour
local function RowStatus(st, tab)
    if tab == "ignored" then
        if st.waiting then return string.format(L["in %s"], st.waiting.zones and st.waiting.zones[1] or "?"), WARN end
        if st.ignored then return L["ignored"], C.muted end
        return string.format(L["skipped R%d"], st.dismissed or 0), C.muted
    end
    local s = st.state
    if s == "guide" then return L["guide"], GOLD end
    if s == "new" then return string.format(L["R%d now"], st.best), st.inZone and C.here or GOLD end
    if s == "waiting" then return string.format(L["R%d, reminder"], st.best), WARN end
    if s == "ignored" then return L["ignored"], C.muted end
    if s == "max" then return string.format(L["R%d, all"], st.known), C.muted end
    if s == "known" then
        return st.nextLevel and string.format(L["R%d · next at %d"], st.known, st.nextLevel) or string.format(L["R%d"], st.known), C.muted
    end
    return st.nextLevel and string.format(L["level %d"], st.nextLevel) or "", C.muted
end

local function InTab(st, tab)
    if tab == "learn" then return st.state == "guide" or st.state == "new" or st.state == "waiting" end
    if tab == "ignored" then return st.dismissed ~= nil or st.waiting ~= nil end
    return true
end

local function SkillRows(tab)
    local out = {}
    for _, name in ipairs(D.order) do
        local st = ns.SkillStatus(name)
        if st and InTab(st, tab) then out[#out + 1] = st end
    end
    if tab == "learn" then
        table.sort(out, function(a, b)
            local oa, ob = STATE_ORDER[a.state] or 9, STATE_ORDER[b.state] or 9
            if oa ~= ob then return oa < ob end
            if (a.inZone and 1 or 0) ~= (b.inZone and 1 or 0) then return a.inZone == true end
            return a.ability < b.ability
        end)
    end
    return out
end

-- the rank to show when a skill is picked: the one to learn now, else the next one, else the top
local function DefaultRank(st)
    local ab = D.abilities[st.ability]
    if st.best and st.best > st.known then return st.best end
    return st.next or #ab.ranks
end

local function NewRow(parent, h)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(h)
    row.bg = Fill(row, 1, 1, 1, 0)
    row.sel = Tex(row, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 0.9)
    row.sel:SetWidth(2)
    row.sel:SetPoint("TOPLEFT", 0, -2)
    row.sel:SetPoint("BOTTOMLEFT", 0, 2)
    row.sel:Hide()
    row.dot = Tex(row, "ARTWORK", C.here[1], C.here[2], C.here[3], 1)
    row.dot:SetSize(4, 4)
    row.dot:SetPoint("LEFT", 6, 0)
    row:SetScript("OnLeave", function(self)
        self.bg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], self.selected and 0.08 or 0)
        GameTooltip:Hide()
    end)
    return row
end

local function SetSelected(row, on)
    row.selected = on
    row.sel:SetShown(on)
    row.bg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], on and 0.08 or 0)
end

local function CreateList()
    local f = Window("EasyPetMovesList", "list", LIST_W, LIST_H, L["Pet skills"], "CENTER", 0, 40)
    f.tab = "learn"
    f.offset, f.beastOffset = 0, 0

    -- left: tabs, then the skills
    f.tabs = {}
    local prev
    for i, t in ipairs(TABS) do
        local b = Button(f, t[2], 60, function()
            f.tab = t[1]
            f.offset = 0
            f.confirmAll = nil
            UI.RefreshList()
        end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", PAD - 5, -HEADER_H) end
        b.key = t[1]
        b.under = Tex(b, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 0.9)
        b.under:SetHeight(1)
        b.under:SetPoint("BOTTOMLEFT", 5, 1)
        b.under:SetPoint("BOTTOMRIGHT", -5, 1)
        f.tabs[i] = b
        prev = b
    end
    local tabLine = Hairline(f, "BORDER", C.line)
    tabLine:SetPoint("TOPLEFT", PAD, -HEADER_H - 22)
    tabLine:SetPoint("RIGHT", f, "LEFT", LEFT_W, 0)

    f.skills = CreateFrame("Frame", nil, f)
    f.skills:SetPoint("TOPLEFT", 6, -HEADER_H - 26)
    f.skills:SetSize(LEFT_W - 6, SKILL_ROWS * ROW_H)
    f.skills:EnableMouseWheel(true)
    f.skills:SetScript("OnMouseWheel", function(_, delta)
        f.offset = math.max(0, math.min((f.offset or 0) - delta * 2, math.max(0, #(f.rowsData or {}) - SKILL_ROWS)))
        UI.RefreshList()
    end)
    f.skillRows = {}
    for i = 1, SKILL_ROWS do
        local row = NewRow(f.skills, ROW_H)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT")
        row.status = FS(row, 10, C.muted, "RIGHT")
        row.status:SetPoint("RIGHT", -4, 0)
        row.status:SetJustifyV("MIDDLE")
        row.status:SetWordWrap(false)
        row.name = FS(row, 12, C.title)
        row.name:SetPoint("LEFT", 14, 0)
        row.name:SetPoint("RIGHT", row.status, "LEFT", -4, 0)
        row.name:SetJustifyV("MIDDLE")
        row.name:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if not self.selected then self.bg:SetColorTexture(1, 1, 1, 0.05) end
        end)
        row:SetScript("OnClick", function(self)
            if not self.st then return end
            f.ability = self.st.ability
            f.rank = DefaultRank(self.st)
            f.beastId, f.beastOffset = nil, 0
            UI.RefreshList()
        end)
        f.skillRows[i] = row
    end
    f.leftNote = FS(f, 10, C.muted)
    f.leftNote:SetPoint("TOPLEFT", f.skills, "BOTTOMLEFT", 5, -4)
    f.leftNote:SetPoint("RIGHT", f, "LEFT", LEFT_W, 0)
    f.leftNote:SetWordWrap(true)

    -- one bulk action under the skills: on the Ignored tab "Un-ignore all", elsewhere
    -- "Ignore what my pet can't learn". Un-ignore all asks for a second click.
    f.bulk = Button(f, L["Ignore what my pet can't learn"], 180, function(self)
        if f.tab == "ignored" then
            if not f.confirmAll then
                f.confirmAll = true
                self:SetLabel(L["Click again to un-ignore all"])
                ns.After(4, function()
                    if f.confirmAll then f.confirmAll = nil; UI.RefreshList() end
                end)
                return
            end
            f.confirmAll = nil
            local n = ns.UnignoreAll()
            ns.Print(n > 0 and string.format(L["Un-ignored %d skills: they can all be announced again."], n)
                or L["Nothing was ignored."])
        else
            local n, why = ns.IgnoreUnlearnable()
            if not n then return ns.Print(why) end
            ns.Print(n > 0 and string.format(L["Ignored %d skills a %s can't learn. Undo on the Ignored tab: Un-ignore all."], n, why)
                or string.format(L["Nothing new to ignore: every skill a %s can't learn is already ignored."], why))
        end
        UI.RefreshList()
    end)
    f.bulk:SetPoint("BOTTOMLEFT", PAD - 5, 34)

    local divider = Hairline(f, "BORDER", C.line, true)
    divider:SetPoint("TOPLEFT", LEFT_W + 2, -HEADER_H)
    divider:SetPoint("BOTTOMLEFT", LEFT_W + 2, 34)

    -- right: the chosen skill
    local d = {}
    f.d = d
    d.title = FS(f, 15, C.title, "LEFT", HEAD)
    d.title:SetPoint("TOPLEFT", RX, -HEADER_H - 2)
    d.title:SetPoint("RIGHT", -PAD, 0)
    d.sub = FS(f, 11, C.muted)
    d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -3)
    d.sub:SetPoint("RIGHT", -PAD, 0)
    d.sub:SetWordWrap(true)
    d.status = FS(f, 12, C.body)
    d.status:SetPoint("TOPLEFT", d.sub, "BOTTOMLEFT", 0, -6)
    d.status:SetPoint("RIGHT", -PAD, 0)
    d.status:SetWordWrap(true)
    d.status:SetSpacing(2)

    -- rank chips: 1 2 3 ..., gold = can learn now, green = known, faint = later
    d.chips = CreateFrame("Frame", nil, f)
    d.chips:SetPoint("TOPLEFT", d.status, "BOTTOMLEFT", -4, -8)
    d.chips:SetSize(LIST_W - RX - PAD, 18)
    d.chipCaption = FS(d.chips, 10, C.caption)
    d.chipCaption:SetPoint("LEFT", 4, 0)
    d.chipCaption:SetJustifyV("MIDDLE")
    d.chipCaption:SetText(L["RANK"])
    d.chip = {}
    for i = 1, 12 do
        local c = CreateFrame("Button", nil, d.chips)
        c:SetSize(24, 18)
        c:SetPoint("LEFT", 40 + (i - 1) * 25, 0)
        c.bg = Fill(c, 1, 1, 1, 0.04)
        c.label = FS(c, 11, C.muted, "CENTER")
        c.label:SetPoint("CENTER", 0, 0)
        c.label:SetJustifyV("MIDDLE")
        c.label:SetText(tostring(i))
        c.under = Tex(c, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 1)
        c.under:SetHeight(2)
        c.under:SetPoint("BOTTOMLEFT")
        c.under:SetPoint("BOTTOMRIGHT")
        c:SetScript("OnEnter", function(self) self.bg:SetColorTexture(1, 1, 1, 0.12) end)
        c:SetScript("OnLeave", function(self) self.bg:SetColorTexture(1, 1, 1, 0.04) end)
        c:SetScript("OnClick", function(self)
            f.rank = self.rank
            f.beastId, f.beastOffset = nil, 0
            UI.RefreshList()
        end)
        d.chip[i] = c
    end

    d.rankInfo = FS(f, 12, C.title)
    d.rankInfo:SetPoint("TOPLEFT", d.chips, "BOTTOMLEFT", 4, -8)
    d.rankInfo:SetPoint("RIGHT", -PAD, 0)
    d.rankInfo:SetWordWrap(true)
    d.verdict = FS(f, 12, C.body)
    d.verdict:SetPoint("TOPLEFT", d.rankInfo, "BOTTOMLEFT", 0, -4)
    d.verdict:SetPoint("RIGHT", -PAD, 0)
    d.verdict:SetWordWrap(true)
    d.verdict:SetSpacing(2)

    d.beastCaption = FS(f, 10, C.caption)
    d.beastCaption:SetPoint("TOPLEFT", d.verdict, "BOTTOMLEFT", 0, -10)
    d.beastCaption:SetPoint("RIGHT", -PAD, 0)
    d.beasts = CreateFrame("Frame", nil, f)
    d.beasts:SetPoint("TOPLEFT", d.beastCaption, "BOTTOMLEFT", -5, -3)
    d.beasts:SetPoint("RIGHT", -6, 0)
    d.beasts:SetHeight(ROW_H)
    d.beasts:EnableMouseWheel(true)
    d.beasts:SetScript("OnMouseWheel", function(_, delta)
        f.beastOffset = math.max(0, math.min((f.beastOffset or 0) - delta, math.max(0, #(f.beastData or {}) - (f.beastRowsShown or 1))))
        UI.RefreshList()
    end)
    d.beastRows = {}
    for i = 1, BEAST_POOL do
        local row = NewRow(d.beasts, ROW_H)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row:SetPoint("RIGHT")
        row.zone = FS(row, 11, C.muted, "RIGHT")
        row.zone:SetPoint("RIGHT", -5, 0)
        row.zone:SetWidth(130)
        row.zone:SetJustifyV("MIDDLE")
        row.zone:SetWordWrap(false)
        row.lvl = FS(row, 11, C.muted, "RIGHT")
        row.lvl:SetPoint("RIGHT", row.zone, "LEFT", -6, 0)
        row.lvl:SetWidth(36)
        row.lvl:SetJustifyV("MIDDLE")
        row.name = FS(row, 12, C.title)
        row.name:SetPoint("LEFT", 14, 0)
        row.name:SetPoint("RIGHT", row.lvl, "LEFT", -4, 0)
        row.name:SetJustifyV("MIDDLE")
        row.name:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if not self.selected then self.bg:SetColorTexture(1, 1, 1, 0.05) end
            RowTooltip(self)
        end)
        row:SetScript("OnClick", function(self)
            if self.beast and self.usable then
                f.beastId = self.beast.id
                UI.RefreshList()
            end
        end)
        d.beastRows[i] = row
    end
    d.note = FS(f, 10, C.muted)
    d.note:SetPoint("TOPLEFT", d.beasts, "BOTTOMLEFT", 5, -4)
    d.note:SetPoint("RIGHT", -PAD, 0)
    d.note:SetWordWrap(true)

    -- footer
    f.options = Button(f, L["Settings"], 70, function()
        f:Hide()   -- it sits above the settings window otherwise
        if ns.Options then ns.RunOOC(ns.Options.Open) end
    end)
    f.options:SetPoint("BOTTOMLEFT", PAD - 5, 6)
    f.start = Button(f, L["Start guide"], 90, function()
        local ab, rank = f.ability, f.rank
        local g = ns.char.guide
        if g and g.ability == ab and g.rank == rank then
            if ns.Guide.Paused() then ns.Guide.Unpause() else UI.ShowGuide(true) end
            return
        end
        f:Hide()
        ns.Guide.Start(ab, rank, nil, f.beastId)
    end, true)
    f.start:SetPoint("BOTTOMLEFT", RX - 5, 6)
    f.ignore = Button(f, L["Ignore"], 70, function()
        local st = ns.SkillStatus(f.ability)
        if st.dismissed or st.waiting then
            ns.Unignore(f.ability)
            ns.Print(string.format(L["%s can be announced again."], f.ability))
        else
            ns.Ignore(f.ability)
            ns.Print(string.format(L["%s won't be announced. It's on the Ignored tab of the skill list."], f.ability))
        end
    end)
    f.known = Button(f, L["I know it"], 90, function()
        ns.SetKnown(f.ability, f.rank, "list")
        ns.Print(string.format(L["Marked %s rank %d as known."], f.ability, ns.KnownRank(f.ability)))
    end)
    f.known.tip = L["For a rank you learned before you installed the addon. Opening Beast Training also reads them."]

    if UISpecialFrames then table.insert(UISpecialFrames, "EasyPetMovesList") end
    return f
end

-- ability (optional): open on that skill. Without it the window toggles.
function UI.ShowList(ability)
    list = list or CreateList()
    if list:IsShown() and not ability then
        list:Hide()
        return
    end
    if ability then
        local st = ns.SkillStatus(ability)
        if st then
            list.ability, list.rank, list.beastId, list.beastOffset = ability, DefaultRank(st), nil, 0
            if not InTab(st, list.tab) then list.tab = "all" end
        end
    elseif not list.ability then
        list.tab = #SkillRows("learn") > 0 and "learn" or "all"
    end
    list:Show()
    list:Raise()
    UI.RefreshList()
end

function UI.HideList()
    if list then list:Hide() end
end

function UI.RefreshList()
    local f = list
    if not f or not f:IsShown() or not ns.char then return end

    for _, b in ipairs(f.tabs) do
        local col = b.key == f.tab and GOLD or C.muted
        b.under:SetShown(b.key == f.tab)
        b.label:SetTextColor(col[1], col[2], col[3])
    end

    -- left column
    local rows = SkillRows(f.tab)
    f.rowsData = rows
    if not f.ability or not D.abilities[f.ability] then
        local first = rows[1] or ns.SkillStatus(D.order[1])
        f.ability, f.rank = first.ability, DefaultRank(first)
    end
    f.offset = math.max(0, math.min(f.offset or 0, math.max(0, #rows - SKILL_ROWS)))
    for i = 1, SKILL_ROWS do
        local row = f.skillRows[i]
        local st = rows[i + f.offset]
        row.st = st
        if st then
            row.name:SetText(st.ability)
            local text, col = RowStatus(st, f.tab)
            row.status:SetText(text)
            row.status:SetTextColor(col[1], col[2], col[3])
            row.dot:SetShown(st.state == "new" and st.inZone == true)
            SetSelected(row, st.ability == f.ability)
            row:Show()
        else
            row:Hide()
        end
    end
    local leftNote
    if #rows == 0 then
        leftNote = f.tab == "ignored" and L["Nothing ignored. Ignore a skill on the right, or Dismiss it on the pop-up."]
            or L["Nothing new to learn at your level right now. See the All tab."]
    elseif #rows > SKILL_ROWS then
        leftNote = string.format(L["%d-%d of %d, scroll"], f.offset + 1, math.min(#rows, f.offset + SKILL_ROWS), #rows)
    else
        leftNote = string.format(L["%d skills"], #rows)
    end
    f.leftNote:SetText(leftNote)

    if f.tab == "ignored" then
        f.bulk:SetLabel(f.confirmAll and L["Click again to un-ignore all"] or L["Un-ignore all"])
        f.bulk.tip = L["Every ignored or skipped skill can be announced again, and zone reminders are dropped."]
        f.bulk:SetShown(#rows > 0)
    else
        local pet = ns.PetInfo()
        f.bulk:SetLabel(L["Ignore what my pet can't learn"])
        f.bulk.tip = pet and pet.family
            and string.format(L["Ignores every skill a %s can't learn, so only ones your pet can use are announced. Undo it on the Ignored tab."], pet.family)
            or L["Call your pet first: this ignores every skill its family can't learn."]
        f.bulk:Show()
    end

    -- right column
    local d = f.d
    local ab = D.abilities[f.ability]
    local st = ns.SkillStatus(f.ability)
    local nRanks = #ab.ranks
    f.rank = math.max(1, math.min(f.rank or 1, nRanks))
    local r = ab.ranks[f.rank]
    local level = ns.PlayerLevel()

    d.title:SetText(f.ability)
    local fam = ab.families == "all" and L["every family"] or table.concat(ab.families, ", ")
    d.sub:SetText(L["Tamed from beasts"] .. "  ·  " .. fam
        .. (ab.passive and ("  ·  " .. L["passive"]) or ""))

    local lines = {}
    lines[1] = st.known > 0 and string.format(L["You know rank %d of %d."], st.known, nRanks)
        or string.format(L["You don't know it yet (%d ranks)."], nRanks)
    if st.state == "guide" then
        lines[#lines + 1] = "|cffffd100" .. L["Your guide is on this skill."] .. "|r"
    elseif st.best and st.best > st.known then
        lines[#lines + 1] = string.format(L["Rank %d is ready to learn."], st.best)
            .. (st.inZone and (" |cff59e673" .. L["A beast that teaches it is in this zone."] .. "|r") or "")
    elseif st.nextLevel then
        lines[#lines + 1] = string.format(L["Rank %d opens at level %d."], st.next, st.nextLevel)
    end
    if st.waiting then
        lines[#lines + 1] = "|cffff9e47" .. string.format(L["Reminder set: when you're in %s."], ns.ZoneList(st.waiting.zones or {})) .. "|r"
    elseif st.ignored then
        lines[#lines + 1] = "|cffff9e47" .. L["Ignored: never announced."] .. "|r"
    elseif st.dismissed then
        lines[#lines + 1] = "|cffff9e47" .. string.format(L["Skipped up to rank %d: higher ranks are still announced."], st.dismissed) .. "|r"
    end
    d.status:SetText(table.concat(lines, "\n"))

    for i, c in ipairs(d.chip) do
        if i <= nRanks then
            c.rank = i
            local rr = ab.ranks[i]
            local col
            if i <= st.known then col = C.here
            elseif rr.level <= level and st.best and i <= st.best then col = GOLD
            else col = C.muted end
            c.label:SetTextColor(col[1], col[2], col[3])
            c.under:SetShown(i == f.rank)
            c:Show()
        else
            c:Hide()
        end
    end

    local tp = r.tp > 0 and string.format(L["  ·  %d training points"], r.tp) or ""
    d.rankInfo:SetText(string.format(L["Rank %d"], f.rank) .. "  ·  "
        .. string.format(L["%s  ·  pet level %d"], r.effect or "", r.level) .. tp)
    local status, verdict = ns.PetVerdict(f.ability, f.rank)
    local vcol = VERDICT_COLOR[status] or VERDICT_COLOR.unknown
    d.verdict:SetText(verdict)
    d.verdict:SetTextColor(vcol[1], vcol[2], vcol[3])

    -- beasts for the chosen rank: the ones you can tame now first (best first), then the rest
    local usable, tooHigh, inZone = {}, 0, {}
    local data = {}
    f.usable = {}
    if ab.source == "tame" then
        usable, tooHigh, inZone = ns.BeastsFor(f.ability, f.rank)
        for _, b in ipairs(usable) do
            f.usable[b] = true
            data[#data + 1] = b
        end
        local rest = {}
        for _, b in ipairs(r.beasts) do
            if not f.usable[b] then rest[#rest + 1] = b end
        end
        table.sort(rest, function(a, b)
            if a.minLevel ~= b.minLevel then return a.minLevel < b.minLevel end
            return a.name < b.name
        end)
        for _, b in ipairs(rest) do data[#data + 1] = b end
        local still = false
        for _, b in ipairs(usable) do if b.id == f.beastId then still = true end end
        if not still then f.beastId = usable[1] and usable[1].id or nil end
    else
        f.beastId = nil
    end
    f.beastData = data

    -- room for beast rows: what's left between the text above and the footer
    local used = HEADER_H + 2 + d.title:GetStringHeight() + 3 + d.sub:GetStringHeight() + 6 + d.status:GetStringHeight()
        + 8 + 18 + 8 + d.rankInfo:GetStringHeight() + 4 + d.verdict:GetStringHeight() + 10 + 12 + 3
    local room = LIST_H - used - 34 - 30
    local shown = math.max(1, math.min(BEAST_POOL, math.floor(room / ROW_H)))
    f.beastRowsShown = shown
    f.beastOffset = math.max(0, math.min(f.beastOffset or 0, math.max(0, #data - shown)))

    do
        d.beastCaption:SetText(L["TAUGHT BY"])
        d.beasts:Show()
        d.beasts:SetHeight(math.max(1, math.min(shown, #data)) * ROW_H)
        for i = 1, BEAST_POOL do
            local row = d.beastRows[i]
            local b = i <= shown and data[i + f.beastOffset] or nil
            row.beast = b
            if b then
                local ok = f.usable[b] == true
                row.usable = ok
                row.dot:SetShown(ok and inZone[b] == 1)
                row.name:SetText(b.name .. ((ok and not ns.BeastSpot(b)) and " |cffff9944?|r" or ""))
                local nc = ok and C.title or C.muted
                row.name:SetTextColor(nc[1], nc[2], nc[3])
                row.lvl:SetText(b.minLevel == b.maxLevel and tostring(b.minLevel) or (b.minLevel .. "-" .. b.maxLevel))
                local lc = (b.minLevel > level) and WARN or C.muted
                row.lvl:SetTextColor(lc[1], lc[2], lc[3])
                row.zone:SetText(b.instance and (b.zone .. " (" .. b.instance .. ")") or b.zone)
                SetSelected(row, ok and b.id == f.beastId)
                row:Show()
            else
                row:Hide()
            end
        end
        local note = {}
        if #data > shown then
            note[#note + 1] = string.format(L["%d-%d of %d, scroll"], f.beastOffset + 1, math.min(#data, f.beastOffset + shown), #data)
        end
        if tooHigh > 0 then note[#note + 1] = string.format(L["%d above your level"], tooHigh) end
        if #data == 0 then note[#note + 1] = L["Petopia lists no beast for this rank yet."] end
        if #data > 0 and #usable == 0 then note[#note + 1] = L["None you can tame now."] end
        d.note:SetText(table.concat(note, "  ·  "))
    end

    -- footer: what Start does depends on the rank
    local g = ns.char.guide
    local same = g and g.ability == f.ability and g.rank == f.rank
    local startable, startLabel, startTip = true, L["Start guide"], nil
    if same then
        startLabel = L["Show guide"]
    elseif st.known >= f.rank then
        startLabel = L["Teach it to my pet"]
        startTip = L["You know this rank: the guide only shows how to teach it with Beast Training."]
    elseif r.level > level or (ab.source == "tame" and #usable == 0) then
        startable = false
    else
        local b = f.beastId and D.beastsById[f.beastId] and D.beastsById[f.beastId][1]
        startTip = b and string.format(L["Guides you to %s in %s: stable your pet, tame it, learn the skill, teach it."], b.name, b.zone)
            or L["Stable your pet, tame the beast, learn the skill, teach it."]
    end
    if startable and g and not same then
        startTip = (startTip and (startTip .. " ") or "") .. string.format(L["Replaces your guide for %s."], g.ability)
    end
    f.start:SetShown(startable)
    f.start:SetLabel(startLabel)
    f.start.tip = startTip
    if r.level > level then
        local extra = d.note:GetText() or ""
        d.note:SetText(string.format(L["Rank %d needs level %d."], f.rank, r.level) .. (extra ~= "" and ("  ·  " .. extra) or ""))
    end

    local ignoring = st.dismissed ~= nil or st.waiting ~= nil
    f.ignore:SetLabel(ignoring and L["Stop ignoring"] or L["Ignore"])
    f.ignore.tip = ignoring and L["Announce this skill again, and drop any zone reminder."]
        or L["Never announce this skill. It moves to the Ignored tab, where you can undo it."]
    f.known:SetLabel(string.format(L["I know rank %d"], f.rank))
    f.known:SetShown(st.known < f.rank)

    f.ignore:ClearAllPoints()
    if startable then f.ignore:SetPoint("LEFT", f.start, "RIGHT", 6, 0) else f.ignore:SetPoint("BOTTOMLEFT", RX - 5, 6) end
    f.known:ClearAllPoints()
    f.known:SetPoint("LEFT", f.ignore, "RIGHT", 6, 0)
end

---------------------------------------------------------------------------------------------
-- Minimap button: click the skill list, right-click settings, shift-click the guide.
-- Drag it around the minimap's edge. Hidden with the option "Show the minimap button".
---------------------------------------------------------------------------------------------

local mini

local function PlaceMini()
    if not mini then return end
    local a = math.rad(ns.db.minimapAngle or 200)
    local w = Minimap.GetWidth and Minimap:GetWidth()
    local r = (type(w) == "number" and w > 0 and w or 140) / 2 + 10
    mini:ClearAllPoints()
    mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function MiniClick(button)
    if button == "RightButton" then
        if ns.Options then ns.RunOOC(ns.Options.Open) end
    elseif IsShiftKeyDown and IsShiftKeyDown() then
        if not ns.Guide.Active() then return ns.Print(L["No guide is running. Try /epm list."]) end
        if ns.Guide.Paused() then return ns.Guide.Unpause() end
        ns.RunOOC(function() UI.ShowGuide() end)
    else
        ns.RunOOC(function() UI.ShowList() end)
    end
end
UI.MiniClick = MiniClick

local function MiniTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:AddLine("Easy Pet Moves", GOLD[1], GOLD[2], GOLD[3])
    local n = #SkillRows("learn")
    GameTooltip:AddLine(n > 0 and string.format(L["%d pet skills to learn now"], n) or L["Nothing new to learn right now."], 1, 1, 1)
    local g = ns.char and ns.char.guide
    if g then
        GameTooltip:AddLine(string.format(L["Guide: %s rank %d"], g.ability, g.rank) .. (g.paused and (" " .. L["(snoozed)"]) or ""), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Click: skill list"], 0.8, 0.8, 0.8)
    if g then GameTooltip:AddLine(L["Shift-click: show the guide"], 0.8, 0.8, 0.8) end
    GameTooltip:AddLine(L["Right-click: settings"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Drag: move this button"], 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

local function CreateMini()
    local b = CreateFrame("Button", "EasyPetMovesMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", 7, -5)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("TOPLEFT", 7, -6)
    b.icon = icon
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, button) MiniClick(button) end)
    b:SetScript("OnEnter", function(self) MiniTooltip(self) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            if not (mx and cx and scale) then return end
            ns.db.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            PlaceMini()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    return b
end

-- Shows or hides the button to match the option.
function UI.UpdateMinimapButton()
    if not ns.isHunter or not ns.db then return end
    if ns.db.minimapButton then
        mini = mini or CreateMini()
        PlaceMini()
        mini:Show()
    elseif mini then
        mini:Hide()
    end
end

ns.On("PLAYER_LOGIN", function()
    if not ns.isHunter then return end
    local ok, err = pcall(UI.UpdateMinimapButton)
    if not ok then ns.Debug("minimap button failed:", err) end
end)

-- The game's addon menu button by the minimap, on clients that have one. Unused elsewhere.
function EasyPetMoves_OnAddonCompartmentClick(_, button)
    if not ns.isHunter then return ns.Print(L["This addon is for hunters. It stays hidden on this character."]) end
    MiniClick(button)
end

---------------------------------------------------------------------------------------------
-- Copy box (Discord link, exported coordinates). The game can't write to the clipboard, so the
-- text is shown selected: Ctrl+C copies it.
---------------------------------------------------------------------------------------------

local copy

local function CreateCopy()
    local f = Window("EasyPetMovesCopy", "copy", 520, 150, "", "CENTER", 0, 120)
    f.footLine:Hide()
    f.hint = FS(f, 11, C.body)
    f.hint:SetPoint("TOPLEFT", PAD, -HEADER_H - 2)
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
    copy:SetCaption(title)
    copy.hint:SetText(hint or L["Press Ctrl+C to copy, then Escape to close."])
    copy.text = text
    copy:SetHeight(math.min(420, HEADER_H + 2 + (copy.hint:GetStringHeight() or 14) + 8 + lines * 14 + 26))
    copy.edit:SetText(text)
    copy:Show()
    copy:Raise()
    copy.edit:SetFocus()
    copy.edit:HighlightText()
end
