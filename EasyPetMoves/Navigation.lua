-- Easy Pet Moves: its own waypoint. A rotating arrow with distance, a world map pin and a
-- minimap pin. No TomTom, no libraries.
--
-- How it works on this client (WoW Forever, modern engine):
--   position   C_Map.GetBestMapForUnit + C_Map.GetPlayerMapPosition (nil inside instances)
--   yards      C_Map.GetWorldPosFromMapPos turns map points into world yards
--   direction  GetPlayerFacing (radians, 0 = north, counter-clockwise; nil where restricted)
--   minimap    C_Minimap.GetViewRadius gives the minimap's radius in yards
-- Where the client gives no position or facing (instances, restricted areas, some combat
-- situations) the arrow says so and waits; it never errors and never guesses.
local _, ns = ...
local L = ns.L

local N = {}
ns.Nav = N

local ARROW_TEX = "Interface\\Minimap\\MiniMap-QuestArrow"   -- points up
local PIN_TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"   -- the star raid marker
local FONT = "Fonts\\ARIALN.TTF"
local HEAD = "Fonts\\FRIZQT__.TTF"

N.target = nil   -- { map, x, y (0-100), title, source, onArrive, nativeSet }

local arrow, mapPin, mmPin
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

---------------------------------------------------------------------------------------------
-- Geometry
---------------------------------------------------------------------------------------------

-- continentID, worldX (north +), worldY (west +) of a map point (x, y in 0-1), or nil.
local function World(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if not ok or type(pos) ~= "table" or ns.IsSecret(cont) then return nil end
    local wx, wy = pos.x, pos.y
    if ns.IsSecret(wx) or ns.IsSecret(wy) or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
    return cont, wx, wy
end

-- Width and height of a map in yards, from its corners. Cached.
local mapSize = {}
local function MapSize(map)
    local s = mapSize[map]
    if s == nil then
        local c1, x1, y1 = World(map, 0, 0)
        local c2, x2, y2 = World(map, 1, 1)
        if c1 and c2 then
            s = { w = math.abs(y1 - y2), h = math.abs(x1 - x2) }
            if s.w <= 0 or s.h <= 0 then s = false end
        else
            s = false
        end
        mapSize[map] = s
    end
    return s or nil
end

-- north, west (yards, or map fractions when yards aren't available), isYards; or nil + reason.
local function Offset()
    local t = N.target
    if not t then return nil, "none" end
    local pmap, px, py = ns.PlayerPos()
    if not pmap then return nil, "nopos" end
    local tx, ty = t.x / 100, t.y / 100
    if pmap == t.map then
        -- same map: the map's own axes are certain (x east, y south); world data only for scale
        local size = MapSize(pmap)
        if size then
            return (py - ty) * size.h, (px - tx) * size.w, true
        end
        return (py - ty), (px - tx) * 1.5, false
    end
    local pc, pwx, pwy = World(pmap, px, py)
    local tc, twx, twy = World(t.map, tx, ty)
    if pc and tc and pc == tc then
        return twx - pwx, twy - pwy, true
    end
    return nil, "far"
end

---------------------------------------------------------------------------------------------
-- The arrow
---------------------------------------------------------------------------------------------

local function SavePos(f, key)
    local point, _, rel, x, y = f:GetPoint(1)
    ns.db.pos[key] = { point, rel, x, y }
end

local function RestorePos(f, key, dPoint, dx, dy)
    f:ClearAllPoints()
    local p = ns.db.pos[key]
    if type(p) == "table" and p[1] then
        f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
    else
        f:SetPoint(dPoint, UIParent, dPoint, dx, dy)
    end
end

local function FormatDistance(yards)
    if yards >= 1000 then return string.format(L["%.1fk yd"], yards / 1000) end
    return string.format(L["%d yd"], math.floor(yards + 0.5))
end

local function CreateArrow()
    local f = CreateFrame("Frame", "EasyPetMovesArrow", UIParent)
    f:SetSize(170, 92)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not ns.db.arrowLocked then self:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePos(self, "arrow")
    end)
    f:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then N.Clear() end
    end)
    f:SetScript("OnEnter", function(self)
        if not N.target then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(N.target.title or L["Waypoint"], 1, 0.82, 0)
        GameTooltip:AddLine(string.format("%s  %.1f, %.1f", ns.MapName(N.target.map) or "?", N.target.x, N.target.y), 1, 1, 1)
        if N.target.source and N.target.source ~= "verified" then
            GameTooltip:AddLine(N.target.source == "seen" and L["Where you last targeted one."]
                or N.target.source == "questie" and L["From Questie's spawn data."] or L["Unverified spot."], 0.7, 0.7, 0.7, true)
        end
        GameTooltip:AddLine(ns.db.arrowLocked and L["Right-click: clear the waypoint."]
            or L["Drag to move. Right-click: clear the waypoint."], 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetSize(52, 52)
    tex:SetPoint("TOP", 0, 0)
    tex:SetTexture(ARROW_TEX)
    f.tex = tex

    -- name in the game's title face, distance smaller and quieter; a soft shadow plus a thin
    -- outline keeps both readable over snow, sand and night alike
    local title = f:CreateFontString(nil, "OVERLAY")
    title:SetFont(HEAD, 12, "OUTLINE")
    title:SetPoint("TOP", tex, "BOTTOM", 0, -2)
    title:SetWidth(170)
    title:SetWordWrap(false)
    title:SetTextColor(1, 0.84, 0.36)
    title:SetShadowColor(0, 0, 0, 0.8)
    title:SetShadowOffset(1, -1)
    f.title = title

    local dist = f:CreateFontString(nil, "OVERLAY")
    dist:SetFont(FONT, 11, "OUTLINE")
    dist:SetPoint("TOP", title, "BOTTOM", 0, -2)
    dist:SetWidth(170)
    dist:SetTextColor(0.86, 0.88, 0.90)
    dist:SetShadowColor(0, 0, 0, 0.8)
    dist:SetShadowOffset(1, -1)
    f.dist = dist

    f:Hide()
    RestorePos(f, "arrow", "CENTER", 0, 180)
    f:SetScale(ns.db.arrowScale or 1)
    return f
end

---------------------------------------------------------------------------------------------
-- Pins
---------------------------------------------------------------------------------------------

local function PinTooltip(self)
    if not N.target then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(N.target.title or L["Waypoint"], 1, 0.82, 0)
    GameTooltip:AddLine("Easy Pet Moves", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

-- Where the target falls on the map the world map is showing (0-1), or nil if it isn't on it.
local function TargetOnMap(viewMap)
    local t = N.target
    if not t or not viewMap then return nil end
    if viewMap == t.map then return t.x / 100, t.y / 100 end
    if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
    local cont, wx, wy = World(t.map, t.x / 100, t.y / 100)
    if not cont then return nil end
    local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, CreateVector2D(wx, wy), viewMap)
    if not ok or type(pos) ~= "table" then return nil end
    local x, y = pos.x, pos.y
    if type(x) ~= "number" or type(y) ~= "number" or ns.IsSecret(x) then return nil end
    if x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    return x, y
end

local function UpdateMapPin()
    if not mapPin then return end
    local t = N.target
    if not t or not ns.db.mapPin or not WorldMapFrame:IsShown() then
        mapPin:Hide()
        return
    end
    local viewMap = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() or nil
    local x, y = TargetOnMap(viewMap)
    if not x then
        mapPin:Hide()
        return
    end
    local canvas = mapPin:GetParent()
    -- keep the pin the same size on screen whatever the map's zoom
    local scale = 1 / math.max(canvas:GetScale() or 1, 0.01)
    mapPin:SetScale(scale)
    mapPin:ClearAllPoints()
    mapPin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * x / scale, -canvas:GetHeight() * y / scale)
    mapPin:Show()
end

local function EnsureMapPin()
    if mapPin or not WorldMapFrame or not WorldMapFrame.GetCanvas then return end
    local ok, canvas = pcall(WorldMapFrame.GetCanvas, WorldMapFrame)
    if not ok or not canvas then return end
    mapPin = CreateFrame("Frame", nil, canvas)
    mapPin:SetSize(26, 26)
    mapPin:SetFrameStrata("HIGH")
    mapPin:EnableMouse(true)
    mapPin:SetScript("OnEnter", PinTooltip)
    mapPin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local tex = mapPin:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetTexture(PIN_TEX)
    mapPin:Hide()
    -- hooksecurefunc and HookScript run after Blizzard's code and don't taint the map
    if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", UpdateMapPin) end
    WorldMapFrame:HookScript("OnShow", UpdateMapPin)
    -- zooming changes the canvas scale without a map change
    local acc = 0
    mapPin:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc > 0.2 then acc = 0; UpdateMapPin() end
    end)
end
N.UpdateMapPin = UpdateMapPin

local function EnsureMinimapPin()
    if mmPin or not Minimap then return end
    mmPin = CreateFrame("Frame", nil, Minimap)
    mmPin:SetSize(16, 16)
    mmPin:SetFrameStrata("MEDIUM")
    mmPin:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
    mmPin:EnableMouse(true)
    mmPin:SetScript("OnEnter", PinTooltip)
    mmPin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local tex = mmPin:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetTexture(PIN_TEX)
    mmPin:Hide()
end

local function UpdateMinimapPin(north, west, isYards, facing)
    if not mmPin then return end
    if not N.target or not ns.db.minimapPin or not north or not isYards
        or not (C_Minimap and C_Minimap.GetViewRadius) then
        mmPin:Hide()
        return
    end
    local radiusYards = ns.Safe(C_Minimap.GetViewRadius)
    if type(radiusYards) ~= "number" or radiusYards <= 0 then mmPin:Hide(); return end
    local r = Minimap:GetWidth() / 2
    local x, y = -west / radiusYards * r, north / radiusYards * r
    if facing and GetCVar and GetCVar("rotateMinimap") == "1" then
        local c, s = math.cos(facing), math.sin(facing)
        x, y = x * c + y * s, -x * s + y * c
    end
    local d = math.sqrt(x * x + y * y)
    local edge = r - 7
    if d > edge and d > 0 then
        x, y = x / d * edge, y / d * edge
        mmPin:SetAlpha(0.75)
    else
        mmPin:SetAlpha(1)
    end
    mmPin:ClearAllPoints()
    mmPin:SetPoint("CENTER", Minimap, "CENTER", x, y)
    mmPin:Show()
end

---------------------------------------------------------------------------------------------
-- Update loop (runs only while a waypoint is set)
---------------------------------------------------------------------------------------------

local function Arrived()
    local t = N.target
    if not t then return end
    if ns.db.sound and PlaySound and SOUNDKIT and SOUNDKIT.MAP_PING then pcall(PlaySound, SOUNDKIT.MAP_PING) end
    ns.Print(string.format(L["You've arrived: %s."], t.title or L["waypoint"]))
    local cb = t.onArrive
    N.Clear(true)
    if cb then pcall(cb) end
    if ns.UI and ns.UI.RefreshGuide then ns.UI.RefreshGuide() end
end

local elapsedSince = 0
local function OnUpdate(_, elapsed)
    elapsedSince = elapsedSince + elapsed
    if elapsedSince < 0.04 then return end
    elapsedSince = 0
    local t = N.target
    if not t then return end

    local north, west, isYards = Offset()
    if not north then
        -- west holds the reason here
        arrow.tex:Hide()
        arrow.title:SetText(t.title or "")
        arrow.dist:SetText(west == "far" and string.format(L["in %s"], ns.MapName(t.map) or L["another zone"])
            or L["no position here"])
        UpdateMinimapPin(nil)
        return
    end

    local facing = GetPlayerFacing and ns.Safe(GetPlayerFacing) or nil
    if type(facing) ~= "number" then facing = nil end
    arrow.title:SetText(t.title or "")
    local dist = math.sqrt(north * north + west * west)
    if isYards then
        arrow.dist:SetText(FormatDistance(dist))
        if dist <= (ns.db.arriveYards or 25) then return Arrived() end
    else
        arrow.dist:SetText("")
    end

    if facing then
        local angle = atan2(west, north) - facing   -- counter-clockwise from "straight ahead"
        arrow.tex:SetRotation(angle)
        local off = math.abs((angle + math.pi) % (2 * math.pi) - math.pi)   -- 0 = dead ahead
        if off < 0.26 then
            arrow.tex:SetVertexColor(0.3, 1, 0.3)
        elseif off < 1.3 then
            arrow.tex:SetVertexColor(1, 0.85, 0.2)
        else
            arrow.tex:SetVertexColor(1, 0.35, 0.3)
        end
        arrow.tex:Show()
    else
        arrow.tex:Hide()
        if isYards then arrow.dist:SetText(FormatDistance(dist) .. "  " .. L["(no direction here)"]) end
    end
    UpdateMinimapPin(north, west, isYards, facing)
end

---------------------------------------------------------------------------------------------
-- Public
---------------------------------------------------------------------------------------------

local function SetNative(t)
    if not ns.db.nativePin then return end
    if not (C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then return end
    local can = C_Map.CanSetUserWaypointOnMap and ns.Safe(C_Map.CanSetUserWaypointOnMap, t.map)
    if can == false then return end
    local ok = pcall(function()
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(t.map, t.x / 100, t.y / 100))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        end
    end)
    t.nativeSet = ok
end

-- map: uiMapID; x, y: 0-100. opts: { source =, onArrive =, keep = true (no chat line) }
function N.Set(map, x, y, title, opts)
    if type(map) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return false end
    opts = opts or {}
    local old = N.target
    if old and old.map == map and old.x == x and old.y == y then
        old.title = title or old.title
        return true
    end
    if old and old.nativeSet and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    N.target = { map = map, x = x, y = y, title = title, source = opts.source, onArrive = opts.onArrive }
    arrow = arrow or CreateArrow()
    EnsureMapPin()
    EnsureMinimapPin()
    SetNative(N.target)
    arrow:SetScale(ns.db.arrowScale or 1)
    arrow:SetScript("OnUpdate", OnUpdate)
    arrow:Show()
    UpdateMapPin()
    if not opts.keep then
        ns.Print(string.format(L["Waypoint: %s (%.1f, %.1f in %s). /epm clear removes it."],
            title or "", x, y, ns.MapName(map) or "?"))
    end
    return true
end

function N.Clear(quiet)
    local t = N.target
    if not t then
        if not quiet then ns.Print(L["No waypoint set."]) end
        return
    end
    if t.nativeSet and C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    N.target = nil
    if arrow then
        arrow:SetScript("OnUpdate", nil)
        arrow:Hide()
    end
    if mapPin then mapPin:Hide() end
    if mmPin then mmPin:Hide() end
    if not quiet then ns.Print(L["Waypoint cleared."]) end
end

function N.ApplySettings()
    if arrow then arrow:SetScale(ns.db.arrowScale or 1) end
    UpdateMapPin()
    if mmPin and not ns.db.minimapPin then mmPin:Hide() end
end

function N.ResetPosition()
    if arrow then RestorePos(arrow, "arrow", "CENTER", 0, 180) end
end

-- Shows the arrow without a target for a few seconds so it can be dragged from the options.
function N.Preview()
    arrow = arrow or CreateArrow()
    if N.target then return end
    arrow.tex:Show()
    arrow.tex:SetRotation(0)
    arrow.tex:SetVertexColor(1, 0.85, 0.2)
    arrow.title:SetText(L["Arrow (drag me)"])
    arrow.dist:SetText("")
    arrow:Show()
    ns.After(8, function()
        if not N.target and arrow then arrow:Hide() end
    end)
end
