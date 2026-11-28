-- ZyborcUI – Minikarte im ZyborcUI-Stil.
--
-- Form "eckig" (Standard): quadratische Karte mit 1px-Rahmen, darüber ein Kopfstreifen
-- (Zone + Uhrzeit, Akzent-Linie), darunter ein Fußstreifen (Koordinaten, FPS, Latenz) –
-- ein geschlossener Block wie die Leisten. Form "rund": Blizzards runde Karte mit dünnem Ring,
-- Kopf- und Fußstreifen schweben darüber/darunter.
--
-- Nur Optik: Die Minikarte bleibt Blizzards eigene (Position/Größe über den Bearbeitungsmodus,
-- Verfolgung, Post, Kalender, Addon-Knöpfe funktionieren weiter). Alles live umschaltbar:
-- Änderungen an Blizzard-Objekten laufen über ns.Undo.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local rgba = ns.rgba
local Undo = ns.Undo

local MM = ns:RegisterModule("Minimap", {}, "minimap")

local HEADER, FOOTER, GAP = 18, 16, 4
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local SQUARE_MASK = "Interface\\Buttons\\WHITE8X8"
-- Runde Maske: Forever nutzt (wie Retail) den Atlas ui-hud-minimap-frame-generic-mask (Blizzard_Minimap/Camelot/
-- Minimap.lua, 1.60.1). Die alte Classic-Datei Textures\\MinimapMask gibt es nicht mehr – damit wurde die Karte
-- unsichtbar und nur der Akzent-Kreis darunter blieb (gemessen 28.11.). Ersatz: Blizzards skalierbare Kreismaske.
local ROUND_MASKS = { "ui-hud-minimap-frame-generic-mask", "Interface\\Masks\\CircleMaskScalable" }
local function roundMask(o)
    for _, m in ipairs(ROUND_MASKS) do
        if pcall(o.SetMaskTexture, o, m) then return end
    end
end

local function opt() return ns.db.minimap end
local function square() return opt().shape == "square" end

-- Runde Fläche (Kreis-Maske auf einer Farbfläche) – für Ring und Schatten im runden Stil
local function circle(parent, anchor, layer, sub, inset, r, g, b, a)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetPoint("TOPLEFT", anchor, "TOPLEFT", -inset, inset)
    t:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", inset, -inset)
    t:SetColorTexture(r, g, b, a)
    local m = parent:CreateMaskTexture()
    m:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return t
end

local ZONE_COLORS = {
    sanctuary = { 0.41, 0.80, 0.94 },
    arena = { 1.0, 0.10, 0.10 },
    friendly = { 0.10, 1.0, 0.10 },
    hostile = { 1.0, 0.10, 0.10 },
    contested = { 1.0, 0.70, 0.0 },
}

local function strip(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.panel = W.Panel(f, { C.bg[1], C.bg[2], C.bg[3], 0.94 }, C.borderHi)
    return f
end

function MM:Build()
    local mm = Minimap
    local root = CreateFrame("Frame", "ZyborcUIMinimapPanel", mm)
    root:SetAllPoints(mm)
    root:SetFrameLevel(math.max(0, mm:GetFrameLevel() - 1))

    -- eckig: Rahmen direkt um die Karte (Fläche darunter, falls die Karte Lücken hat)
    root.frame = CreateFrame("Frame", nil, root)
    root.frame:SetPoint("TOPLEFT", mm, "TOPLEFT", -1, 1)
    root.frame:SetPoint("BOTTOMRIGHT", mm, "BOTTOMRIGHT", 1, -1)
    root.frame.panel = W.Panel(root.frame, C.barBg, C.borderHi)

    -- rund: Ring in Akzentfarbe + Schatten, beide unter der Karte
    root.shadow = circle(root, mm, "ARTWORK", 1, 4, 0, 0, 0, 0.6)
    root.ring = circle(root, mm, "ARTWORK", 2, 2, C.gold[1], C.gold[2], C.gold[3], 0.9)
    ns.AccentPaint(root.ring, "SetColorTexture", 0.9)

    -- Kopfstreifen: Zone links, Uhr rechts, Akzent-Linie oben
    local head = strip(root)
    head:SetHeight(HEADER)
    head.line = head:CreateTexture(nil, "BORDER", nil, 3)
    head.line:SetPoint("TOPLEFT", 1, -1)
    head.line:SetPoint("TOPRIGHT", -1, -1)
    head.line:SetHeight(2)
    ns.AccentPaint(head.line, "SetColorTexture")
    head.zone = W.Text(head, "bold", 11, nil, C.text)
    head.zone:SetPoint("LEFT", 7, 0)
    head.zone:SetJustifyH("LEFT")
    head.clock = W.Text(head, "mono", 10, nil, C.textDim)
    head.clock:SetPoint("RIGHT", -7, 0)
    head.zone:SetPoint("RIGHT", head.clock, "LEFT", -6, 0)
    root.head = head

    -- Fußstreifen: Koordinaten links, FPS/Latenz rechts
    local foot = strip(root)
    foot:SetHeight(FOOTER)
    foot.coords = W.Text(foot, "mono", 10, nil, C.text)
    foot.coords:SetPoint("LEFT", 7, 0)
    foot.perf = W.Text(foot, "mono", 10, nil, C.textDim)
    foot.perf:SetPoint("RIGHT", -7, 0)
    root.foot = foot

    self.panel = root
end

function MM:Layout()
    local p, o = self.panel, opt()
    if not p then return end
    local sq = square()
    local gap = sq and 0 or GAP
    p.frame:SetShown(sq)
    p.ring:SetShown(not sq and o.ring)
    p.shadow:SetShown(not sq and o.ring)

    p.head:ClearAllPoints()
    p.head:SetPoint("BOTTOMLEFT", Minimap, "TOPLEFT", -1, sq and 0 or gap)
    p.head:SetPoint("BOTTOMRIGHT", Minimap, "TOPRIGHT", 1, sq and 0 or gap)
    p.head:SetShown(o.header)
    p.head.clock:SetShown(o.clock)

    p.foot:ClearAllPoints()
    p.foot:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", -1, sq and 0 or -gap)
    p.foot:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 1, sq and 0 or -gap)
    p.foot:SetShown(o.footer and (o.coords or o.perf))
    p.foot.coords:SetShown(o.coords)
    p.foot.perf:SetShown(o.perf)
    if InCombatLockdown() then self.pendingLayout = true else self:LayoutCollector() end
end

function MM:UpdateZone()
    local p = self.panel
    if not (p and opt().header) then return end
    local zone = GetMinimapZoneText and GetMinimapZoneText() or ""
    p.head.zone:SetText(zone)
    local pvp = GetZonePVPInfo and GetZonePVPInfo()
    local c = ZONE_COLORS[pvp or ""] or C.text
    p.head.zone:SetTextColor(c[1], c[2], c[3])
end

function MM:UpdateInfo()
    local p, o = self.panel, opt()
    if not p then return end
    if o.header and o.clock then
        local h, m = GetGameTime()
        if GetCVarBool and GetCVarBool("timeMgrUseLocalTime") then p.head.clock:SetText(date("%H:%M"))
        else p.head.clock:SetText(string.format("%02d:%02d", h or 0, m or 0)) end
    end
    if o.footer and o.coords then
        local text = "—"
        local ok, x, y = pcall(function()
            local mapID = C_Map.GetBestMapForUnit("player")
            local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
            if pos then return pos:GetXY() end
        end)
        if ok and type(x) == "number" and not ns.isSecret(x) and (x > 0 or y > 0) then
            text = string.format("%.1f, %.1f", x * 100, y * 100)
        end
        p.foot.coords:SetText(text)
    end
    if o.footer and o.perf then
        local fps = GetFramerate and GetFramerate() or 0
        local _, _, home, world = GetNetStats()
        p.foot.perf:SetFormattedText("%d FPS · %dms", fps, math.max(home or 0, world or 0))
    end
end

---------------------------------------------------------------------------
-- Blizzard-Teile (rückgängig machbar, je Einstellung eine Gruppe)
---------------------------------------------------------------------------

local function hideClickable(obj)
    if not obj then return end
    Undo.Hide(obj)
    if obj.EnableMouse then Undo.Change(obj, "mouse", function(o) o:EnableMouse(false) end) end
end

-- Addon-Knöpfe am Kartenrand (LibDBIcon) an die neue Form anpassen
local function refreshAddonButtons()
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (lib and lib.GetButtonList and lib.Refresh) then return end
    for _, name in ipairs(lib:GetButtonList()) do pcall(lib.Refresh, lib, name) end
end

local GROUPS = {
    -- immer: Kompass-Ring, Rahmen, Zonenleiste oben
    base = function()
        Undo.Hide(_G.MinimapCompassTexture)
        Undo.Hide(_G.MinimapBorder)
        Undo.Hide(_G.MinimapBorderTop)
        Undo.Hide(_G.MinimapBackdrop and _G.MinimapBackdrop.StaticOverlayTexture)
        if MinimapCluster then Undo.Hide(MinimapCluster.BorderTop) end
        Undo.Own(MM.panel)
    end,
    header = function()
        hideClickable(MinimapCluster and MinimapCluster.ZoneTextButton)
        hideClickable(_G.MinimapZoneTextButton)
    end,
    clock = function() hideClickable(_G.TimeManagerClockButton) end,
    zoom = function()
        for _, b in ipairs({ Minimap.ZoomIn, Minimap.ZoomOut, _G.MinimapZoomIn, _G.MinimapZoomOut }) do hideClickable(b) end
    end,
    shape = function()
        Undo.Change(Minimap, "mask", function(o) o:SetMaskTexture(SQUARE_MASK) end, "mask",
            roundMask)
        -- Quest-/Gebiets-Ringe sind für eine runde Karte gezeichnet
        for _, m in ipairs({ "SetArchBlobRingScalar", "SetQuestBlobRingScalar", "SetTaskBlobRingScalar" }) do
            if Minimap[m] then
                Undo.Change(Minimap, "blob", function(o) o[m](o, 0) end, m, function(o) o[m](o, 1) end)
            end
        end
    end,
}

local function wantGroup(key)
    if not ns:ModuleEnabled(MM) then return false end
    local o = opt()
    if key == "base" then return true end
    if key == "header" then return o.header end
    if key == "clock" then return o.header and o.clock end
    if key == "zoom" then return o.hideZoom end
    if key == "shape" then return o.shape == "square" end
end

function MM:SyncBlizzard()
    for key, fn in pairs(GROUPS) do
        local name = "minimap." .. key
        local g = Undo.groups[name]
        if wantGroup(key) then
            if g then
                if g.on == false then Undo.Reapply(name) end
            else
                Undo.Run(name, fn)
            end
        elseif g and g.on then
            Undo.Revert(name)
        end
    end
    refreshAddonButtons()
end

---------------------------------------------------------------------------
-- Knopf-Sammler: Addon-Knöpfe am Kartenrand (LibDBIcon + benannte Minimap-Kinder) wandern in eine
-- Schublade hinter einem Knopf "•••". Zurückholen beim Ausschalten (Eltern, Punkte, Ziehen).
---------------------------------------------------------------------------

local L = ns.L
local BTN, PAD, COLS = 30, 4, 6
local held = setmetatable({}, { __mode = "k" })   -- Knopf → gemerkter Originalzustand
local order = {}                                   -- gesammelte Knöpfe in fester Reihenfolge

-- Blizzards eigene Minikarten-Teile bleiben, wo sie sind
local BLIZZARD = {
    MinimapBackdrop = true, MinimapZoomIn = true, MinimapZoomOut = true, MiniMapTracking = true,
    MiniMapTrackingButton = true, MiniMapMailFrame = true, MinimapZoneTextButton = true, GameTimeFrame = true,
    TimeManagerClockButton = true, ExpansionLandingPageMinimapButton = true, GarrisonLandingPageMinimapButton = true,
    QueueStatusMinimapButton = true, MiniMapLFGFrame = true, MiniMapBattlefieldFrame = true,
    MiniMapInstanceDifficulty = true, GuildInstanceDifficulty = true, MiniMapChallengeMode = true,
    MinimapCompassTexture = true, MiniMapWorldMapButton = true, ZyborcUIMinimapPanel = true,
    ZyborcUIMinimapCollector = true, AddonCompartmentFrame = true,
}

local function nameOf(o)
    local ok, n = pcall(o.GetName, o)
    return ok and type(n) == "string" and n or nil
end

-- Sieht aus wie ein Addon-Knopf am Kartenrand?
local function isAddonButton(b)
    if not (b and b.IsObjectType and not (b.IsForbidden and b:IsForbidden())) then return false end
    if b.IsProtected and b:IsProtected() then return false end
    local n = nameOf(b)
    if not n then return false end
    if n:find("^LibDBIcon10_") then return true end
    if BLIZZARD[n] or n:find("^Minimap") or n:find("^MiniMap") then return false end
    if n:find("Pin") or n:find("HereBeDragons") or n:find("Node") then return false end
    if not (b:IsObjectType("Button") or b:IsObjectType("CheckButton")) then return false end
    local w, h = b:GetSize()
    return type(w) == "number" and w >= 14 and w <= 48 and h >= 14 and h <= 48
end

function MM:CollectorOn()
    return ns:ModuleEnabled(MM) and opt().collect and true or false
end

-- LibDBIcon-Knopf? → Daten-Objekt (Name, Symbol, Klick, Tooltip) statt des Knopfs selbst zeigen
local function ldbName(b)
    local n = nameOf(b)
    return n and n:match("^LibDBIcon10_(.+)$")
end

local ROW_H = 22

-- Schublade als Liste wie Blizzards Addon-Fach: Symbol + Name je Zeile (LibDBIcon), Klick/Tooltip gehen an das
-- Addon. Andere Knöpfe (ohne LibDBIcon) kommen als echte Knöpfe in eine Reihe darunter.
local function rowFor(d, i)
    local r = d.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, d)
    r:SetHeight(ROW_H)
    r:RegisterForClicks("AnyUp")
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.14)
    ns.AccentPaint(r.hl, "SetColorTexture", 0.14)
    r.hl:Hide()
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("RIGHT", -6, 0)
    r.text = W.Text(r, "text", 12, nil, C.text)
    r.text:SetPoint("LEFT", 8, 0)
    r.text:SetPoint("RIGHT", r.icon, "LEFT", -8, 0)
    r.text:SetJustifyH("LEFT")
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        local obj, b = self.obj, self.button
        if obj and obj.OnTooltipShow then
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetPoint("TOPRIGHT", self, "TOPLEFT", -8, 0)
            pcall(obj.OnTooltipShow, GameTooltip)
            GameTooltip:Show()
        elseif obj and obj.OnEnter then
            pcall(obj.OnEnter, self)
        elseif b and b:GetScript("OnEnter") then
            pcall(b:GetScript("OnEnter"), b)
        end
    end)
    r:SetScript("OnLeave", function(self)
        self.hl:Hide()
        local obj = self.obj
        if obj and obj.OnLeave then pcall(obj.OnLeave, self) end
        GameTooltip:Hide()
    end)
    r:SetScript("OnClick", function(self, mouse)
        local obj, b = self.obj, self.button
        GameTooltip:Hide()
        if obj and obj.OnClick then pcall(obj.OnClick, self, mouse)
        elseif b then pcall(b.Click, b, mouse) end
        d:Hide()
    end)
    d.rows[i] = r
    return r
end

local function placeAll()
    local d = MM.drawer
    if not d then return end
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    local listed, loose = {}, {}
    for _, b in ipairs(order) do
        local h = held[b]
        if h and h.visible then
            local name = ldbName(b)
            if name then listed[#listed + 1] = { b = b, name = name } else loose[#loose + 1] = b end
        end
    end
    -- Liste
    local width = 190
    for i, e in ipairs(listed) do
        local r = rowFor(d, i)
        local obj = e.b.dataObject or (ldb and ldb.GetDataObjectByName and ldb:GetDataObjectByName(e.name))
        r.obj, r.button = obj, e.b
        local label = obj and obj.label
        if type(label) ~= "string" or label == "" then label = e.name end
        r.text:SetText(label)
        local tex = obj and obj.icon
        if not tex and e.b.icon then tex = e.b.icon:GetTexture() end
        r.icon:SetTexture(tex or 134400)
        if obj and obj.iconCoords then r.icon:SetTexCoord(unpack(obj.iconCoords)) else r.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
        r.icon:SetVertexColor(obj and obj.iconR or 1, obj and obj.iconG or 1, obj and obj.iconB or 1)
        local tw = r.text.GetUnboundedStringWidth and r.text:GetUnboundedStringWidth() or r.text:GetStringWidth()
        width = math.max(width, math.ceil(tw) + 48)
        r:Show()
    end
    for i = #listed + 1, #d.rows do d.rows[i]:Hide() end
    for i, r in ipairs(d.rows) do
        if i <= #listed then
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", d, "TOPLEFT", 4, -4 - (i - 1) * ROW_H)
            r:SetPoint("RIGHT", d, "RIGHT", -4, 0)
        end
    end
    local y = 4 + #listed * ROW_H
    -- übrige Knöpfe als Reihe darunter
    if #loose > 0 then
        y = y + (#listed > 0 and 4 or 0)
        local cols = math.max(1, math.floor((width - PAD) / (BTN + PAD)))
        for i, b in ipairs(loose) do
            local h = held[b]
            h.lock = true
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", d, "TOPLEFT", PAD + ((i - 1) % cols) * (BTN + PAD), -y - math.floor((i - 1) / cols) * (BTN + PAD))
            h.lock = false
        end
        y = y + math.ceil(#loose / cols) * (BTN + PAD)
    end
    d:SetSize(width, y + 4)
    local n = #listed + #loose
    d.empty:SetShown(n == 0)
    if n == 0 then d:SetSize(190, 30) end
end

local function grab(b)
    if held[b] then return end
    local h = { parent = b:GetParent(), points = {}, scale = b:GetScale(), strata = b:GetFrameStrata(),
        drag = b:GetScript("OnDragStart"), dragStop = b:GetScript("OnDragStop"), visible = b:IsShown() }
    for i = 1, b:GetNumPoints() do h.points[i] = { b:GetPoint(i) } end
    held[b] = h
    order[#order + 1] = b
    -- Wer den Knopf versteckt/zeigt (z. B. LibDBIcon "hide"), entscheidet auch in der Schublade
    if not h.hooked then
        h.hooked = true
        hooksecurefunc(b, "SetPoint", function(self)
            local s = held[self]
            if s and s.active and not s.lock then placeAll() end
        end)
        hooksecurefunc(b, "Show", function(self)
            local s = held[self]
            if s and s.active and not s.visible then s.visible = true; placeAll() end
        end)
        hooksecurefunc(b, "Hide", function(self)
            local s = held[self]
            if s and s.active and s.visible and not s.lock then s.visible = false; placeAll() end
        end)
    end
    h.active = true
    h.lock = true
    b:SetParent(ldbName(b) and MM.stash or MM.drawer)
    b:SetScale(1)
    b:SetFrameStrata("DIALOG")
    b:SetScript("OnDragStart", nil)
    b:SetScript("OnDragStop", nil)
    h.lock = false
end

local function release(b)
    local h = held[b]
    if not h then return end
    h.active = false
    h.lock = true
    b:SetParent(h.parent or Minimap)
    b:SetScale(h.scale or 1)
    if h.strata then b:SetFrameStrata(h.strata) end
    b:SetScript("OnDragStart", h.drag)
    b:SetScript("OnDragStop", h.dragStop)
    b:ClearAllPoints()
    for _, pt in ipairs(h.points) do pcall(b.SetPoint, b, unpack(pt)) end
    if h.visible then b:Show() else b:Hide() end
    h.lock = false
    held[b] = nil
end

-- Alle Kandidaten einsammeln (bei Anmeldung verzögert und bei jedem Öffnen, falls Addons später Knöpfe anlegen)
function MM:ScanButtons()
    if not self:CollectorOn() or InCombatLockdown() then return end
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if lib and lib.GetButtonList and lib.GetMinimapButton then
        for _, name in ipairs(lib:GetButtonList()) do
            local b = lib:GetMinimapButton(name)
            if b and not held[b] then pcall(grab, b) end
        end
    end
    for _, parent in ipairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
        if parent then
            for _, b in ipairs({ parent:GetChildren() }) do
                if not held[b] and isAddonButton(b) then pcall(grab, b) end
            end
        end
    end
    placeAll()
end

function MM:ReleaseButtons()
    if InCombatLockdown() then return end
    for i = #order, 1, -1 do pcall(release, order[i]); order[i] = nil end
    refreshAddonButtons()
end

function MM:BuildCollector()
    local b = CreateFrame("Button", "ZyborcUIMinimapCollector", self.panel)
    b:SetSize(26, 26)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    b.panel = W.Panel(b, { C.bg[1], C.bg[2], C.bg[3], 0.95 }, C.goldDim)
    ns.AccentPaint(b.panel, "SetBorderColor", 0.6)
    b.text = W.Text(b, "bold", 12, nil, C.gold)
    b.text:SetPoint("CENTER", 0, 1)
    b.text:SetText("•••")
    -- am Kartenrand ziehen (wie LibDBIcon): Winkel in minimap.collectAngle
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        self.dragging = true
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local sc = Minimap:GetEffectiveScale()
            opt().collectAngle = math.deg(math.atan2(cy / sc - my, cx / sc - mx)) % 360
            MM:PlaceCollector()
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        self.dragging = nil
        self:SetScript("OnUpdate", nil)
    end)
    b.count = W.Text(b, "mono", 9, nil, C.gold)
    b.count:SetPoint("RIGHT", b, "LEFT", -2, 0)
    b:SetScript("OnEnter", function(self)
        self.panel:SetBorderColor(rgba(C.gold))
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(L["Addon-Knöpfe"], 1, 1, 1)
        GameTooltip:AddLine(L["Klick: Schublade mit den Knöpfen anderer Addons öffnen/schließen."], nil, nil, nil, true)
        GameTooltip:AddLine(L["Ziehen: am Kartenrand verschieben."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.panel:SetBorderColor(C.gold[1], C.gold[2], C.gold[3], 0.6)
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function() MM:ToggleDrawer() end)
    self.collector = b

    local d = CreateFrame("Frame", "ZyborcUIMinimapDrawer", UIParent)
    d:SetFrameStrata("DIALOG")
    d:SetClampedToScreen(true)
    d.panel = W.Panel(d, { C.bg[1], C.bg[2], C.bg[3], 0.96 }, C.borderHi)
    d.rows = {}
    self.stash = CreateFrame("Frame", nil, UIParent)
    self.stash:Hide()
    d.empty = W.Text(d, "text", 11, nil, C.textDim)
    d.empty:SetPoint("CENTER")
    d.empty:SetText(L["Keine Addon-Knöpfe gefunden."])
    d:Hide()
    -- schließt sich, wenn die Maus 1,5 s weder über Schublade noch Knopf ist
    local away = 0
    d:SetScript("OnUpdate", function(self, el)
        if self:IsMouseOver(4, -4, -4, 4) or b:IsMouseOver() then away = 0 else away = away + el end
        if away > 1.5 then away = 0; self:Hide() end
    end)
    self.drawer = d
end

function MM:ToggleDrawer()
    local d = self.drawer
    if not d then return end
    if d:IsShown() then d:Hide() return end
    self:ScanButtons()
    d:ClearAllPoints()
    -- neben die Karte, auf die Seite mit mehr Platz; Höhe am Knopf ausgerichtet
    local bx = self.collector:GetCenter()
    local left = bx and bx > UIParent:GetWidth() / 2
    local _, by = self.collector:GetCenter()
    local up = by and by < UIParent:GetHeight() / 2
    if left then
        d:SetPoint(up and "BOTTOMRIGHT" or "TOPRIGHT", self.collector, up and "BOTTOMLEFT" or "TOPLEFT", -6, 0)
    else
        d:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT", self.collector, up and "BOTTOMRIGHT" or "TOPRIGHT", 6, 0)
    end
    d:Show()
end

-- Knopf auf den Kartenrand setzen (eckig: Quadratkante, rund: Kreis), Mitte genau auf der Kante
function MM:PlaceCollector()
    local b = self.collector
    if not b then return end
    local a = math.rad(tonumber(opt().collectAngle) or 180)
    local dx, dy = math.cos(a), math.sin(a)
    if square() then
        local m = math.max(math.abs(dx), math.abs(dy))
        dx, dy = dx / m, dy / m
    end
    local r = Minimap:GetWidth() / 2
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", dx * r, dy * r)
end

function MM:LayoutCollector()
    local b, p = self.collector, self.panel
    if not b then return end
    local on = self:CollectorOn()
    b:SetShown(on)
    p.head.clock:ClearAllPoints()
    p.head.clock:SetPoint("RIGHT", -7, 0)
    b.count:SetShown(false)
    self:PlaceCollector()
    if on then self:ScanButtons() else
        if self.drawer then self.drawer:Hide() end
        self:ReleaseButtons()
    end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function MM:Init()
    if not Minimap then return end
    if not self.panel then
        if ns.Skins and ns.Skins.Dump then pcall(ns.Skins.Dump, ns.Skins, "MinimapCluster") end
        self:Build()
        self:BuildCollector()
        -- später angelegte Addon-Knöpfe: nach dem Laden und nach dem Kampf erneut einsammeln
        local scan = CreateFrame("Frame")
        scan:RegisterEvent("PLAYER_ENTERING_WORLD")
        scan:RegisterEvent("PLAYER_REGEN_ENABLED")
        scan:SetScript("OnEvent", function(_, e)
            if e == "PLAYER_ENTERING_WORLD" then
                C_Timer.After(2, function() MM:ScanButtons() end)
                C_Timer.After(8, function() MM:ScanButtons() end)
            elseif MM.pendingLayout then
                MM.pendingLayout = nil
                MM:LayoutCollector()
            else
                MM:ScanButtons()
            end
        end)
        local lib = LibStub and LibStub("LibDBIcon-1.0", true)
        if lib and lib.RegisterCallback then
            pcall(lib.RegisterCallback, MM, "LibDBIcon_IconCreated", function() C_Timer.After(0, function() MM:ScanButtons() end) end)
        end
        -- LibDBIcon & Co. fragen die Form ab (nur setzen, wenn kein anderes Addon es tut)
        if type(_G.GetMinimapShape) ~= "function" then
            _G.GetMinimapShape = function()
                return (ns.db and ns:ModuleEnabled(MM) and square()) and "SQUARE" or "ROUND"
            end
        end
        -- Mausrad zoomt
        Minimap:EnableMouseWheel(true)
        Minimap:HookScript("OnMouseWheel", function(map, delta)
            if not (ns:ModuleEnabled(MM) and opt().wheelZoom) then return end
            local z = map:GetZoom()
            if delta > 0 and z < map:GetZoomLevels() - 1 then map:SetZoom(z + 1)
            elseif delta < 0 and z > 0 then map:SetZoom(z - 1) end
        end)
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
            ev:RegisterEvent(e)
        end
        ev:SetScript("OnEvent", function() MM:UpdateZone() end)
        -- Uhr, Koordinaten, FPS: zweimal pro Sekunde, nur solange die Karte sichtbar ist
        local acc = 0
        self.panel:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc >= 0.5 then
                acc = 0
                MM:UpdateInfo()
            end
        end)
    end
    self.panel:Show()
    self:SyncBlizzard()
    self:Layout()
    self:UpdateZone()
    self:UpdateInfo()
end

function MM:Enable() self:Init() end

function MM:Disable()
    if self.panel then self.panel:Hide() end
    if self.drawer then self.drawer:Hide() end
    if InCombatLockdown() then self.pendingLayout = true else self:ReleaseButtons() end
    self:SyncBlizzard()
end

function MM:ApplySettings()
    if not self.panel then return end
    self.panel:Show()
    self:SyncBlizzard()
    self:Layout()
    self:UpdateZone()
    self:UpdateInfo()
end
