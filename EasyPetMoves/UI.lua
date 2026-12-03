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

    f.more = FS(f, 10, C.muted)
    f.more:SetPoint("TOPLEFT", f.pet, "BOTTOMLEFT", -8, -7)
    f.more:SetPoint("RIGHT", -PAD, 0)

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
    f.skip.tip = L["Don't tame anything new: go straight to teaching your current pet with Beast Training (or the pet trainer for trainer skills)."]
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
    if ab.source == "trainer" then
        f.how:SetText(L["Taught by pet trainers."])
    else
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

    f.more:SetText(others and others > 0 and string.format(L["+%d more: /epm list"], others) or "")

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
        + warnH + 8 + f.pet:GetStringHeight() + (others and others > 0 and (7 + f.more:GetStringHeight()) or 0)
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
