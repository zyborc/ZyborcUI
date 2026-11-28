-- ZyborcUI – Bausteinkasten für Einstellungsfenster und Einrichtung (modernes, ruhiges Design).
--
-- Eigene Palette (neutral dunkel, unabhängig vom Rahmen-Thema), Akzent = Theme-Gold (folgt der Akzentfarbe live).
-- Abgerundete Flächen entstehen aus Kreis-Vierteln (Media/circle*.tga) + drei Bändern, Schatten als 9-teiliges
-- Raster mit weichem Schein (glow64) und Farbverläufen. Alles weiß getönt per SetVertexColor.
-- Dynamisch gefärbte Teile melden sich mit :Paint() an (K.Register) und werden bei Akzentwechsel neu gemalt.

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L

local K = {}
ns.CK = K

local MEDIA = "Interface\\AddOns\\ZyborcUI\\Media\\"
local FLAT = T.flat
K.MEDIA = MEDIA

-- Palette: Theme.ui (Theme.lua)
local P = T.ui
K.P = P

function K.Accent(alpha)
    local c = C.gold
    return c[1], c[2], c[3], alpha or 1
end

-- Großbuchstaben inkl. deutscher Umlaute (string.upper kennt nur ASCII)
function K.Upper(s)
    local u = (s or ""):upper():gsub("ä", "Ä"):gsub("ö", "Ö"):gsub("ü", "Ü")
    return u
end

local function unpack4(c, alpha) return c[1], c[2], c[3], alpha or c[4] or 1 end
K.rgba = unpack4

---------------------------------------------------------------------------
-- Akzent-Neumalen
---------------------------------------------------------------------------

K.painters = setmetatable({}, { __mode = "k" })
function K.Register(obj)
    K.painters[obj] = true
    return obj
end
function K.Repaint()
    for obj in pairs(K.painters) do
        if obj.Paint then pcall(obj.Paint, obj) end
    end
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

function K.Text(parent, kind, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(T.font[kind or "text"], size or 12, "")
    fs:SetTextColor(unpack4(color or P.text))
    fs:SetShadowOffset(0, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

-- umbrechender Absatz (Höhe folgt der Breite)
function K.Para(parent, text, color, size)
    local row = CreateFrame("Frame", nil, parent)
    local t = K.Text(row, "text", size or 12, color or P.dim)
    t:SetPoint("TOPLEFT")
    t:SetWordWrap(true)
    t:SetJustifyV("TOP")
    row.text = t
    row.source = text
    function row:SetSource(s) self.source = s; self:OnWidth(self:GetWidth()) end
    function row:OnWidth(w)
        if not w or w <= 0 then return end
        local s = self.source
        t:SetWidth(w)
        t:SetText(type(s) == "function" and s() or s or "")
        self:SetHeight(math.ceil(t:GetStringHeight()) + 2)
    end
    function row:Refresh() self:OnWidth(self:GetWidth()) end
    row:SetSize(200, 14)
    return row
end

---------------------------------------------------------------------------
-- Formen
---------------------------------------------------------------------------

local function circleFile(r)
    if r <= 8 then return MEDIA .. "circle16" end
    if r <= 16 then return MEDIA .. "circle32" end
    return MEDIA .. "circle64"
end
K.circleFile = circleFile

local function noSnap(t)
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
end

-- Viertel: Texturkoordinaten + Vorzeichen für den Einzug (x, y)
local QUAD = {
    TOPLEFT = { 0, 0.5, 0, 0.5, 1, -1 },
    TOPRIGHT = { 0.5, 1, 0, 0.5, -1, -1 },
    BOTTOMLEFT = { 0, 0.5, 0.5, 1, 1, 1 },
    BOTTOMRIGHT = { 0.5, 1, 0.5, 1, -1, 1 },
}
local QUAD_ORDER = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }

local roundMethods = {}
function roundMethods:SetColor(r, g, b, a)
    for _, t in ipairs(self.t) do t:SetVertexColor(r, g, b, a or 1) end
end
function roundMethods:SetShown(v) for _, t in ipairs(self.t) do t:SetShown(v) end end
function roundMethods:Show() self:SetShown(true) end
function roundMethods:Hide() self:SetShown(false) end
function roundMethods:SetAlpha(a) for _, t in ipairs(self.t) do t:SetAlpha(a) end end

-- Abgerundetes Rechteck auf "frame" (Radius r, Einzug inset). Frame muss mindestens 2r hoch/breit sein.
-- inset: Zahl oder { x, y } (negativ = über den Rahmen hinaus)
function K.Round(frame, r, color, layer, sub, inset)
    local ix, iy = inset or 0, inset or 0
    if type(inset) == "table" then ix, iy = inset[1], inset[2] end
    layer, sub = layer or "BACKGROUND", sub or 0
    local o = setmetatable({ t = {} }, { __index = roundMethods })
    local file = circleFile(r)
    for _, pt in ipairs(QUAD_ORDER) do
        local q = QUAD[pt]
        local tx = frame:CreateTexture(nil, layer, nil, sub)
        tx:SetTexture(file)
        tx:SetTexCoord(q[1], q[2], q[3], q[4])
        tx:SetSize(r, r)
        tx:SetPoint(pt, frame, pt, q[5] * ix, q[6] * iy)
        noSnap(tx)
        o.t[#o.t + 1] = tx
    end
    local function band()
        local tx = frame:CreateTexture(nil, layer, nil, sub)
        tx:SetTexture(FLAT)
        noSnap(tx)
        o.t[#o.t + 1] = tx
        return tx
    end
    local c = band()
    c:SetPoint("TOPLEFT", frame, "TOPLEFT", ix + r, -iy)
    c:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -ix - r, iy)
    local l = band()
    l:SetPoint("TOPLEFT", frame, "TOPLEFT", ix, -iy - r)
    l:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", ix + r, iy + r)
    local rr = band()
    rr:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -ix, -iy - r)
    rr:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -ix - r, iy + r)
    if color then o:SetColor(unpack4(color)) end
    return o
end

-- Fläche mit 1-px-Rand: Rand-Form darunter, Füllung 1 px eingerückt
function K.Surface(frame, r, fill, stroke, layer, sub)
    sub = sub or -6
    local s = {}
    s.stroke = K.Round(frame, r, stroke or P.stroke, layer, sub)
    s.fill = K.Round(frame, math.max(1, r - 1), fill or P.card, layer, sub + 1, 1)
    function s:SetFill(...) self.fill:SetColor(...) end
    function s:SetStroke(...) self.stroke:SetColor(...) end
    function s:SetShown(v) self.fill:SetShown(v); self.stroke:SetShown(v) end
    return s
end

-- Nur der Rand (ohne Füllung) – für halbtransparente Fenster, bei denen eine Rand-Fläche darunter durchscheinen würde.
-- r = 8, 10, 12 oder 14 (Media/ring<r>.tga)
function K.Stroke(frame, r, color, layer, sub)
    layer, sub = layer or "BORDER", sub or 0
    local o = setmetatable({ t = {} }, { __index = roundMethods })
    local file = MEDIA .. "ring" .. r
    for _, pt in ipairs(QUAD_ORDER) do
        local q = QUAD[pt]
        local tx = frame:CreateTexture(nil, layer, nil, sub)
        tx:SetTexture(file)
        tx:SetTexCoord(q[1], q[2], q[3], q[4])
        tx:SetSize(r, r)
        tx:SetPoint(pt, frame, pt, 0, 0)
        noSnap(tx)
        o.t[#o.t + 1] = tx
    end
    local function edge(a1, x1, y1, a2, x2, y2)
        local tx = frame:CreateTexture(nil, layer, nil, sub)
        tx:SetTexture(FLAT)
        tx:SetPoint(a1, frame, a1, x1, y1)
        tx:SetPoint(a2, frame, a2, x2, y2)
        noSnap(tx)
        o.t[#o.t + 1] = tx
        return tx
    end
    edge("TOPLEFT", r, 0, "TOPRIGHT", -r, 0):SetHeight(1)
    edge("BOTTOMLEFT", r, 0, "BOTTOMRIGHT", -r, 0):SetHeight(1)
    edge("TOPLEFT", 0, -r, "BOTTOMLEFT", 0, r):SetWidth(1)
    edge("TOPRIGHT", 0, -r, "BOTTOMRIGHT", 0, r):SetWidth(1)
    if color then o:SetColor(unpack4(color)) end
    return o
end

-- Zahl, mit der man rechnen darf: geheime Werte (Midnight-Einschränkungen, z. B. Größe mancher Blizzard-Rahmen im
-- Kampf) und nil werden zu 0 – Rechnen oder Vergleichen mit Geheimem wirft sonst einen Fehler (gemessen 28.11.)
local function plainNumber(v)
    if type(v) ~= "number" then return 0 end
    if ns.isSecret and ns.isSecret(v) then return 0 end
    return v
end
K.plainNumber = plainNumber

-- Größe eines (auch fremden) Rahmens ohne Fehler bei geheimen Werten
function K.SafeSize(frame)
    if not frame then return 0, 0 end
    local okW, w = pcall(frame.GetWidth, frame)
    local okH, h = pcall(frame.GetHeight, frame)
    return plainNumber(okW and w), plainNumber(okH and h)
end

-- passender Eckenradius für eine Fläche dieser Größe (Fenster 12, Kästen 8, Knöpfe 6, Kleinteile 4).
-- Unbekannte/geheime Größe → 4 (passt auf alles ab 8 px)
function K.RadiusFor(w, h)
    local m = math.min(plainNumber(w), plainNumber(h))
    if m >= 160 then return 12 end
    if m >= 60 then return 8 end
    if m >= 24 then return 6 end
    return 4
end

-- Ersatz für W.Panel im runden Stil: Füllung + Rand als Linie (auch halbtransparent sauber).
-- Gleiche Schnittstelle: p.bg:SetColorTexture(...), p:SetBorderColor(...). r: 4, 6, 8, 10, 12 oder 14.
function K.Panel(frame, bg, border, r)
    r = r or K.RadiusFor(K.SafeSize(frame))
    local p = {}
    p.fill = K.Round(frame, r, bg or P.bg, "BACKGROUND", -8)
    p.stroke = K.Stroke(frame, r, border or P.strokeHi, "BORDER", 1)
    p.radius = r
    p.bg = {
        SetColorTexture = function(_, ...) p.fill:SetColor(...) end,
        SetVertexColor = function(_, ...) p.fill:SetColor(...) end,
        SetAlpha = function(_, a) p.fill:SetAlpha(a) end,
        SetShown = function(_, v) p.fill:SetShown(v) end,
        Show = function() p.fill:Show() end,
        Hide = function() p.fill:Hide() end,
    }
    function p:SetBorderColor(...) self.stroke:SetColor(...) end
    return p
end

-- Zähler (Ungelesenes …): Akzent-Fläche, dunkle Zahl
function K.Badge(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(16)
    f.bg = K.Round(f, 8, nil, "ARTWORK", 0)
    f.text = K.Text(f, "monoBold", 10, P.onAccent)
    f.text:SetPoint("CENTER", 0, 0)
    function f:Paint() self.bg:SetColor(K.Accent()) end
    function f:SetLabel(t)
        self.text:SetText(t)
        self:SetWidth(math.max(16, math.ceil(self.text:GetStringWidth()) + 10))
    end
    K.Register(f)
    f:Paint()
    return f
end

-- Weicher Schatten um ein abgerundetes Rechteck (Radius r), "spread" px nach außen, oy = Versatz nach unten.
-- noCenter: Fläche unter dem Rahmen weglassen (für halbtransparente Fenster)
function K.Shadow(frame, r, spread, alpha, oy, noCenter)
    local a = alpha or 0.5
    oy = oy or 0
    local R = r + spread
    local list = {}
    local function tex()
        local t = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        noSnap(t)
        list[#list + 1] = t
        return t
    end
    for _, pt in ipairs(QUAD_ORDER) do
        local q = QUAD[pt]
        local t = tex()
        t:SetTexture(MEDIA .. "glow64")
        t:SetTexCoord(q[1], q[2], q[3], q[4])
        t:SetSize(R, R)
        t:SetPoint(pt, frame, pt, -q[5] * spread, -q[6] * spread + oy)
        t:SetVertexColor(0, 0, 0, a)
    end
    local function grad(t, orient, minA, maxA)
        t:SetTexture(FLAT)
        local ok = t.SetGradient and pcall(t.SetGradient, t, orient, CreateColor(0, 0, 0, minA), CreateColor(0, 0, 0, maxA))
        if not ok then t:SetVertexColor(0, 0, 0, (minA + maxA) / 2) end
    end
    local top = tex()
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", r, spread + oy)
    top:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -r, -r + oy)
    grad(top, "VERTICAL", a, 0)
    local bottom = tex()
    bottom:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", r, r + oy)
    bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -r, -spread + oy)
    grad(bottom, "VERTICAL", 0, a)
    local left = tex()
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", -spread, -r + oy)
    left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", r, r + oy)
    grad(left, "HORIZONTAL", 0, a)
    local right = tex()
    right:SetPoint("TOPLEFT", frame, "TOPRIGHT", -r, -r + oy)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", spread, r + oy)
    grad(right, "HORIZONTAL", a, 0)
    if not noCenter then
        local center = tex()
        center:SetTexture(FLAT)
        center:SetVertexColor(0, 0, 0, a)
        center:SetPoint("TOPLEFT", frame, "TOPLEFT", r, -r + oy)
        center:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -r, r + oy)
    end
    return list
end

function K.Icon(parent, name, size, color, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(MEDIA .. name)
    t:SetSize(size or 16, size or 16)
    t:SetVertexColor(unpack4(color or P.dim))
    noSnap(t)
    return t
end

function K.Line(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:SetColorTexture(unpack4(color or P.stroke))
    return t
end

-- Karte (Abschnitt)
function K.Card(parent, r)
    local f = CreateFrame("Frame", nil, parent)
    f.surface = K.Surface(f, r or 12, P.card, P.stroke)
    return f
end

-- kleines Etikett ("Aktiv", "Reload" …); color = Textfarbe, Fläche = dieselbe Farbe schwach
function K.Pill(parent, text, color, accent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(18)
    f.bg = K.Round(f, 9, nil, "BACKGROUND", 2)
    f.text = K.Text(f, "bold", 10)
    f.text:SetPoint("CENTER", 0, 0)
    function f:Paint()
        local r, g, b
        if self.accent then r, g, b = K.Accent() else r, g, b = unpack4(self.color or P.dim) end
        self.bg:SetColor(r, g, b, 0.16)
        self.text:SetTextColor(r, g, b, 1)
    end
    function f:SetLabel(t)
        self.text:SetText(t)
        self:SetWidth(math.max(18, math.ceil(self.text:GetStringWidth()) + 16))
    end
    function f:SetColor(c, isAccent) self.color, self.accent = c, isAccent; self:Paint() end
    f.color, f.accent = color, accent
    K.Register(f)
    f:SetLabel(text or "")
    f:Paint()
    return f
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------

function K.Tip(frame, title, text)
    frame:HookScript("OnEnter", function(self)
        local tt, tx = title, text
        if type(tt) == "function" then tt = tt(self) end
        if type(tx) == "function" then tx = tx(self) end
        if not tt and not tx then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tt or "", 1, 1, 1, 1, true)
        if tx then GameTooltip:AddLine(tx, 0.8, 0.82, 0.88, true) end
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

---------------------------------------------------------------------------
-- Knöpfe
---------------------------------------------------------------------------

-- kind: "primary" (Akzent), "secondary", "ghost", "danger" (rot gefüllt), "dangerGhost" (roter Text)
function K.Button(parent, text, width, kind, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 140, height or 30)
    b.kind = kind or "secondary"
    b.bg = K.Round(b, 8, nil, "BACKGROUND", 1)
    b.label = K.Text(b, "bold", 12)
    b.label:SetPoint("CENTER", 0, 0)
    b.label:SetText(text or "")
    b.text = b.label
    b:RegisterForClicks("LeftButtonUp")
    function b:Paint()
        local k = self.armed and "danger" or self.kind
        local h = self.hover and self:IsEnabled()
        if k == "primary" then
            local r, g, bl = K.Accent()
            if h then r, g, bl = math.min(1, r * 1.08 + 0.04), math.min(1, g * 1.08 + 0.04), math.min(1, bl * 1.08 + 0.04) end
            self.bg:SetColor(r, g, bl, 1)
            self.label:SetTextColor(unpack4(P.onAccent))
        elseif k == "danger" then
            self.bg:SetColor(P.danger[1], P.danger[2], P.danger[3], h and 1 or 0.88)
            self.label:SetTextColor(1, 1, 1, 1)
        elseif k == "dangerGhost" then
            self.bg:SetColor(P.danger[1], P.danger[2], P.danger[3], h and 0.14 or 0)
            self.label:SetTextColor(unpack4(P.danger))
        elseif k == "ghost" then
            self.bg:SetColor(unpack4(P.hover, h and 1 or 0))
            self.label:SetTextColor(unpack4(h and P.text or P.dim))
        else
            self.bg:SetColor(unpack4(h and P.pill or P.hover))
            self.label:SetTextColor(unpack4(P.text))
        end
    end
    b:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    b:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1); self:Paint() end)
    b:SetScript("OnDisable", function(self) self:SetAlpha(0.4); self:Paint() end)
    function b:SetLabel(t) self.label:SetText(t) end
    function b:SetKind(k) self.kind = k; self:Paint() end
    function b:Fit(min)
        self:SetWidth(math.max(min or 0, math.ceil(self.label:GetStringWidth()) + 28))
        return self
    end
    K.Register(b)
    b:Paint()
    return b
end

-- Knopf, der beim ersten Klick nachfragt ("Sicher?") – für Zurücksetzen/Löschen
function K.ConfirmButton(parent, text, width, fn, kind)
    local b = K.Button(parent, text, width, kind or "secondary")
    b:SetScript("OnClick", function(self)
        if self.armed then
            self.armed = nil
            self:SetLabel(text)
            self:Paint()
            fn(self)
        else
            self.armed = true
            self:SetLabel(L["Sicher? Nochmal klicken"])
            if self:GetWidth() < self.label:GetStringWidth() + 20 then self.label:SetText(L["Sicher?"]) end
            self:Paint()
            C_Timer.After(3, function()
                if self.armed then self.armed = nil; self:SetLabel(text); self:Paint() end
            end)
        end
    end)
    return b
end

-- Symbol-Knopf (×, +, Pfeile): runde Hover-Fläche
function K.IconButton(parent, icon, size, iconSize, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 28, size or 28)
    b.bg = K.Round(b, math.floor((size or 28) / 2 - 2), P.hover, "BACKGROUND", 1)
    b.bg:SetAlpha(0)
    b.icon = K.Icon(b, icon, iconSize or 16, P.dim)
    b.icon:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self)
        self.bg:SetAlpha(1)
        self.icon:SetVertexColor(unpack4(self.hoverColor or P.text))
    end)
    b:SetScript("OnLeave", function(self)
        self.bg:SetAlpha(0)
        self.icon:SetVertexColor(unpack4(self.color or P.dim))
    end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    b:SetScript("OnDisable", function(self) self:SetAlpha(0.3) end)
    if tip then K.Tip(b, tip) end
    return b
end

---------------------------------------------------------------------------
-- Schalter (Toggle) – nur Optik; die Zeile darum nimmt den Klick
---------------------------------------------------------------------------

function K.Toggle(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(40, 22)
    f.track = K.Round(f, 11, P.track, "ARTWORK", 0)
    f.knob = f:CreateTexture(nil, "ARTWORK", nil, 2)
    f.knob:SetTexture(MEDIA .. "circle32")
    f.knob:SetSize(18, 18)
    f.knob:SetVertexColor(unpack4(P.knob))
    noSnap(f.knob)
    f.pos = 0
    local function place(p)
        f.knob:ClearAllPoints()
        f.knob:SetPoint("LEFT", f, "LEFT", 2 + p * 18, 0)
    end
    function f:Paint()
        local p = self.pos
        local ar, ag, ab = K.Accent()
        local tr, tg, tb = P.track[1], P.track[2], P.track[3]
        self.track:SetColor(tr + (ar - tr) * p, tg + (ag - tg) * p, tb + (ab - tb) * p, 1)
    end
    function f:SetOn(on, instant)
        self.on = on and true or false
        local target = self.on and 1 or 0
        if instant or not self:IsVisible() then
            self.pos = target
            place(target)
            self:Paint()
            self:SetScript("OnUpdate", nil)
            return
        end
        self:SetScript("OnUpdate", function(s, el)
            local d = target - s.pos
            local step = el / 0.12
            if math.abs(d) <= step then
                s.pos = target
                s:SetScript("OnUpdate", nil)
            else
                s.pos = s.pos + (d > 0 and step or -step)
            end
            place(s.pos)
            s:Paint()
        end)
    end
    place(0)
    K.Register(f)
    f:Paint()
    return f
end

-- Kästchen mit Haken (für Listen); get/set wie bei Optionen
function K.Checkbox(parent, labelText, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(24)
    local box = CreateFrame("Frame", nil, row)
    box:SetSize(18, 18)
    box:SetPoint("LEFT", 0, 0)
    box.surface = K.Surface(box, 5, P.deep, P.strokeHi, "ARTWORK", 0)
    box.fill = K.Round(box, 5, nil, "ARTWORK", 3)
    box.check = K.Icon(box, "check", 16, P.onAccent, "OVERLAY")
    box.check:SetPoint("CENTER")
    row.box = box
    row.label = K.Text(row, "text", 12, P.text)
    row.label:SetPoint("LEFT", box, "RIGHT", 10, 0)
    row.label:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.label:SetText(labelText or "")
    function row:Paint()
        local on = get and get()
        box.fill:SetShown(on and true or false)
        box.check:SetShown(on and true or false)
        if on then box.fill:SetColor(K.Accent()) end
        box.surface:SetStroke(unpack4(self.hover and P.dim or P.strokeHi))
    end
    row.Refresh = row.Paint
    row:SetScript("OnClick", function(self)
        if set then set(not (get and get())) end
        self:Paint()
    end)
    row:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    row:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    K.Register(row)
    row:Paint()
    return row
end

---------------------------------------------------------------------------
-- Eingabefeld
---------------------------------------------------------------------------

function K.Input(parent, width, height, multi, placeholder)
    local h = CreateFrame("Frame", nil, parent)
    h:SetSize(width or 200, height or 30)
    h.surface = K.Surface(h, 8, P.deep, P.strokeHi, "BACKGROUND", 1)
    local e
    if multi then
        local sf = CreateFrame("ScrollFrame", nil, h)
        sf:SetPoint("TOPLEFT", 10, -8)
        sf:SetPoint("BOTTOMRIGHT", -10, 8)
        e = CreateFrame("EditBox", nil, sf)
        e:SetMultiLine(true)
        e:SetMaxLetters(0)
        e:SetWidth((width or 200) - 20)
        e:SetHeight(20)
        sf:SetScrollChild(e)
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(s, d)
            local max = math.max(0, e:GetHeight() - s:GetHeight())
            s:SetVerticalScroll(math.max(0, math.min(max, s:GetVerticalScroll() - d * 30)))
        end)
        e:SetScript("OnCursorChanged", function(_, _, y, _, ch)
            local top = -y
            local cur = sf:GetVerticalScroll()
            if top < cur then sf:SetVerticalScroll(top)
            elseif top + ch > cur + sf:GetHeight() then sf:SetVerticalScroll(top + ch - sf:GetHeight()) end
        end)
        h.scroll = sf
        h:SetScript("OnSizeChanged", function(_, w) e:SetWidth(math.max(20, w - 20)) end)
    else
        e = CreateFrame("EditBox", nil, h)
        e:SetPoint("TOPLEFT", 10, 0)
        e:SetPoint("BOTTOMRIGHT", -10, 0)
    end
    e:SetFont(T.font[multi and "mono" or "text"], multi and 11 or 12, "")
    e:SetTextColor(unpack4(P.text))
    e:SetShadowOffset(0, 0)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    h.edit = e
    function h:Paint()
        if e:HasFocus() then h.surface:SetStroke(K.Accent(0.9))
        else h.surface:SetStroke(unpack4(self.hover and P.dim or P.strokeHi)) end
    end
    e:HookScript("OnEditFocusGained", function() h:Paint() end)
    e:HookScript("OnEditFocusLost", function() h:Paint() end)
    h:EnableMouse(true)
    h:SetScript("OnMouseDown", function() e:SetFocus() end)
    h:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    h:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    if placeholder then
        local ph = K.Text(h, "text", 12, P.faint)
        ph:SetPoint("LEFT", e, "LEFT", 0, 0)
        if multi then ph:ClearAllPoints(); ph:SetPoint("TOPLEFT", 10, -9) end
        ph:SetText(placeholder)
        h.placeholder = ph
        local function upd() ph:SetShown((e:GetText() or "") == "" and not e:HasFocus()) end
        e:HookScript("OnTextChanged", upd)
        e:HookScript("OnEditFocusGained", upd)
        e:HookScript("OnEditFocusLost", upd)
        h.UpdatePlaceholder = upd
    end
    K.Register(h)
    h:Paint()
    return h
end

---------------------------------------------------------------------------
-- Schieberegler mit Zahlenfeld. o = { min, max, step, fmt, get, set, default, wheel(delta) }
---------------------------------------------------------------------------

function K.Slider(parent, o)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(244, 28)
    local fmt = o.fmt or "%.2f"
    local track = CreateFrame("Frame", nil, f)
    track:SetHeight(4)
    track:SetPoint("LEFT", f, "LEFT", 8, 0)
    track:SetWidth(156)
    track.r = K.Round(track, 2, P.track, "ARTWORK", 0)
    local s = CreateFrame("Slider", nil, f)
    s:SetPoint("LEFT", f, "LEFT", 0, 0)
    s:SetSize(172, 24)
    s:SetOrientation("HORIZONTAL")
    s:EnableMouse(true)
    s:SetMinMaxValues(o.min, o.max)
    s:SetValueStep(o.step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:SetHitRectInsets(0, 0, -4, -4)
    s:SetThumbTexture(MEDIA .. "circle32")
    local thumb = s:GetThumbTexture()
    thumb:SetSize(16, 16)
    thumb:SetVertexColor(unpack4(P.knob))
    thumb:SetDrawLayer("OVERLAY", 2)
    local halo = s:CreateTexture(nil, "OVERLAY", nil, 1)
    halo:SetTexture(MEDIA .. "circle32")
    halo:SetSize(26, 26)
    halo:SetPoint("CENTER", thumb, "CENTER")
    halo:Hide()
    local fill = CreateFrame("Frame", nil, f)
    fill:SetPoint("TOPLEFT", track, "TOPLEFT")
    fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT")
    fill:SetPoint("RIGHT", thumb, "CENTER")
    fill.r = K.Round(fill, 2, nil, "ARTWORK", 1)
    track:SetFrameLevel(f:GetFrameLevel() + 1)
    fill:SetFrameLevel(f:GetFrameLevel() + 2)
    s:SetFrameLevel(f:GetFrameLevel() + 4)
    f.slider = s

    local val = CreateFrame("EditBox", nil, f)
    val:SetSize(62, 28)
    val:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    val:SetAutoFocus(false)
    val:SetFont(T.font.monoBold, 12, "")
    val:SetJustifyH("CENTER")
    val:SetTextColor(unpack4(P.text))
    val:SetShadowOffset(0, 0)
    val:SetMaxLetters(8)
    val.surface = K.Surface(val, 8, P.deep, P.strokeHi, "BACKGROUND", 1)
    f.value = val

    function f:Paint()
        fill.r:SetColor(K.Accent())
        halo:SetVertexColor(K.Accent(0.22))
        if val:HasFocus() then val.surface:SetStroke(K.Accent(0.9))
        else val.surface:SetStroke(unpack4(val.hover and P.dim or P.strokeHi)) end
    end

    local busy
    local function showValue()
        if not val:HasFocus() then val:SetText(string.format(fmt, o.get() or o.min)) end
    end
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / o.step + 0.5) * o.step
        if not busy and v ~= o.get() then o.set(v) end
        showValue()
    end)
    local function commit(v)
        v = math.max(o.min, math.min(o.max, v))
        if fmt:find("d", 1, true) then v = math.floor(v + 0.5) else v = math.floor(v * 100 + 0.5) / 100 end
        busy = true
        s:SetValue(v)
        busy = false
        if v ~= o.get() then o.set(v) end
    end
    val:SetScript("OnEnterPressed", function(e)
        local txt = (e:GetText() or ""):gsub(",", "."):gsub("[^%d%.%-]", "")
        local v = tonumber(txt)
        e:ClearFocus()
        if v then commit(v) end
        showValue()
    end)
    val:SetScript("OnEscapePressed", function(e) e:ClearFocus(); showValue() end)
    val:SetScript("OnEditFocusGained", function(e) f:Paint(); e:HighlightText() end)
    val:SetScript("OnEditFocusLost", function(e) e:HighlightText(0, 0); f:Paint(); showValue() end)
    val:SetScript("OnEnter", function(self)
        self.hover = true
        f:Paint()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(o.label or "", 1, 1, 1)
        GameTooltip:AddLine(string.format(L["Klicken und Zahl eintippen (%s bis %s), Enter übernimmt."],
            string.format(fmt, o.min), string.format(fmt, o.max)), 0.8, 0.82, 0.88, true)
        if o.default then GameTooltip:AddLine(L["Rechtsklick: Standardwert"], 0.8, 0.82, 0.88, true) end
        GameTooltip:Show()
    end)
    val:SetScript("OnLeave", function(self) self.hover = false; f:Paint(); GameTooltip:Hide() end)
    val:SetScript("OnMouseUp", function(e, button)
        if button == "RightButton" and o.default then
            e:ClearFocus()
            local d = o.default()
            if type(d) == "number" then commit(d) end
            showValue()
        end
    end)
    s:SetScript("OnEnter", function() thumb:SetSize(18, 18); halo:Show() end)
    s:SetScript("OnLeave", function() thumb:SetSize(16, 16); halo:Hide() end)
    -- Mausrad nur mit Umschalt; sonst blättert die Seite
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, delta)
        if IsShiftKeyDown() then
            self:SetValue(self:GetValue() + delta * o.step)
        elseif o.wheel then
            o.wheel(delta)
        end
    end)
    function f:Refresh()
        local lvl = self:GetFrameLevel()
        track:SetFrameLevel(lvl + 1)
        fill:SetFrameLevel(lvl + 2)
        s:SetFrameLevel(lvl + 4)
        val:SetFrameLevel(lvl + 4)
        busy = true
        s:SetValue(o.get() or o.min)
        busy = false
        showValue()
        self:Paint()
    end
    K.Register(f)
    f:Refresh()
    return f
end

---------------------------------------------------------------------------
-- Segment-Auswahl (wenige kurze Optionen). options = { { Wert, Text }, … }
---------------------------------------------------------------------------

function K.Segmented(parent, options, get, set)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(30)
    f.bg = K.Round(f, 8, P.deep, "BACKGROUND", 1)
    f.pill = CreateFrame("Frame", nil, f)
    f.pill.r = K.Round(f.pill, 6, P.pill, "BACKGROUND", 3)
    f.buttons = {}
    local x = 3
    for i, o in ipairs(options) do
        local b = CreateFrame("Button", nil, f)
        b.text = K.Text(b, "bold", 12, P.dim)
        b.text:SetPoint("CENTER")
        b.text:SetText(o[2])
        local w = math.ceil(b.text:GetStringWidth()) + 26
        b:SetSize(w, 24)
        b:SetPoint("LEFT", f, "LEFT", x, 0)
        x = x + w
        b.value = o[1]
        b:SetScript("OnClick", function()
            set(o[1])
            f:Refresh()
        end)
        b:SetScript("OnEnter", function(self) if not self.on then self.text:SetTextColor(unpack4(P.text)) end end)
        b:SetScript("OnLeave", function(self) if not self.on then self.text:SetTextColor(unpack4(P.dim)) end end)
        f.buttons[i] = b
    end
    f.natural = x + 3
    f:SetWidth(f.natural)
    function f:Refresh()
        local lvl = self:GetFrameLevel()
        self.pill:SetFrameLevel(lvl + 1)
        for _, b in ipairs(self.buttons) do b:SetFrameLevel(lvl + 2) end
        local cur = get()
        local any
        for _, b in ipairs(self.buttons) do
            b.on = b.value == cur
            b.text:SetTextColor(unpack4(b.on and P.text or P.dim))
            if b.on then
                any = true
                self.pill:ClearAllPoints()
                self.pill:SetAllPoints(b)
            end
        end
        self.pill:SetShown(any and true or false)
    end
    f:Refresh()
    return f
end

---------------------------------------------------------------------------
-- Aufklappliste (gemeinsames Menü für alle Dropdowns)
---------------------------------------------------------------------------

local menu
local function getMenu()
    if menu then return menu end
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:SetFrameLevel(10)
    catcher:RegisterForClicks("AnyUp")
    catcher:Hide()
    menu = CreateFrame("Frame", "ZyborcUIConfigMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(40)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    K.Shadow(menu, 10, 16, 0.5, -3)
    K.Surface(menu, 10, P.raised, P.strokeHi)
    menu.rows = {}
    menu.catcher = catcher
    catcher:SetScript("OnClick", function() menu:Hide() end)
    menu:SetScript("OnHide", function() catcher:Hide(); menu.anchor = nil end)
    menu:Hide()
    return menu
end

function K.CloseMenu() if menu then menu:Hide() end end

function K.OpenMenu(anchor, options, current, onPick)
    local m = getMenu()
    if m:IsShown() and m.anchor == anchor then m:Hide() return end
    m.anchor = anchor
    local maxW = 0
    for i, o in ipairs(options) do
        local r = m.rows[i]
        if not r then
            r = CreateFrame("Button", nil, m)
            r:SetHeight(28)
            r.hl = K.Round(r, 6, P.hover, "BACKGROUND", 2)
            r.hl:Hide()
            r.text = K.Text(r, "text", 12, P.text)
            r.text:SetPoint("LEFT", 10, 0)
            r.check = K.Icon(r, "check", 16)
            r.check:SetPoint("RIGHT", -8, 0)
            r:SetScript("OnEnter", function(self) self.hl:Show() end)
            r:SetScript("OnLeave", function(self) self.hl:Hide() end)
            r:SetScript("OnClick", function(self)
                m:Hide()
                if self.pick then self.pick(self.value) end
            end)
            m.rows[i] = r
        end
        r.value, r.pick = o[1], onPick
        r.text:SetText(o[2])
        local sel = o[1] == current
        r.check:SetShown(sel)
        r.check:SetVertexColor(K.Accent())
        r.text:SetTextColor(unpack4(sel and P.text or P.dim))
        if sel then r.text:SetTextColor(K.Accent()) end
        maxW = math.max(maxW, r.text:GetStringWidth())
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", m, "TOPLEFT", 6, -6 - (i - 1) * 28)
        r:SetPoint("RIGHT", m, "RIGHT", -6, 0)
        r.hl:Hide()
        r:Show()
    end
    for i = #options + 1, #m.rows do m.rows[i]:Hide() end
    m:SetSize(math.max(anchor:GetWidth(), math.ceil(maxW) + 56), 12 + #options * 28)
    m:SetScale(anchor:GetEffectiveScale() / UIParent:GetEffectiveScale())
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    m.catcher:Show()
    m:Show()
    m:Raise()
end

-- options: Liste oder Funktion, die eine Liste liefert
function K.Dropdown(parent, width, options, get, set)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 200, 30)
    b.surface = K.Surface(b, 8, P.deep, P.strokeHi, "BACKGROUND", 1)
    b.text = K.Text(b, "text", 12, P.text)
    b.text:SetPoint("LEFT", 12, 0)
    b.text:SetPoint("RIGHT", -30, 0)
    b.chev = K.Icon(b, "chevron", 16, P.dim)
    b.chev:SetPoint("RIGHT", -8, 0)
    local function opts() return type(options) == "function" and options() or options end
    function b:Refresh()
        local cur = get()
        local label = ""
        for _, o in ipairs(opts()) do if o[1] == cur then label = o[2] end end
        self.text:SetText(label)
    end
    function b:Paint()
        self.surface:SetStroke(unpack4(self.hover and P.dim or P.strokeHi))
        self.chev:SetVertexColor(unpack4(self.hover and P.text or P.dim))
    end
    b:SetScript("OnClick", function(self)
        K.OpenMenu(self, opts(), get(), function(v)
            set(v)
            self:Refresh()
        end)
    end)
    b:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    b:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    b:Paint()
    b:Refresh()
    return b
end

---------------------------------------------------------------------------
-- Farbkreise (Akzentfarbe). options = { { Wert, Text, {r,g,b} oder Funktion }, … }
---------------------------------------------------------------------------

function K.Swatches(parent, options, get, set)
    local f = CreateFrame("Frame", nil, parent)
    f:SetHeight(32)
    f.items = {}
    for i, o in ipairs(options) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(32, 32)
        b:SetPoint("LEFT", f, "LEFT", (i - 1) * 38, 0)
        b.ring = b:CreateTexture(nil, "ARTWORK", nil, 0)
        b.ring:SetTexture(MEDIA .. "circle32")
        b.ring:SetSize(32, 32)
        b.ring:SetPoint("CENTER")
        b.gap = b:CreateTexture(nil, "ARTWORK", nil, 1)
        b.gap:SetTexture(MEDIA .. "circle32")
        b.gap:SetSize(28, 28)
        b.gap:SetPoint("CENTER")
        b.gap:SetVertexColor(unpack4(P.card))
        b.dot = b:CreateTexture(nil, "ARTWORK", nil, 2)
        b.dot:SetTexture(MEDIA .. "circle32")
        b.dot:SetSize(24, 24)
        b.dot:SetPoint("CENTER")
        b.value = o[1]
        local col = o[3]
        local c = type(col) == "function" and col() or col or { 0.5, 0.5, 0.5 }
        b.dot:SetVertexColor(c[1], c[2], c[3], 1)
        b:SetScript("OnClick", function() set(o[1]); f:Refresh() end)
        b:SetScript("OnEnter", function(self)
            if not self.on then self.ring:Show(); self.ring:SetVertexColor(unpack4(P.faint)) end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(o[2], 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            GameTooltip:Hide()
            f:Refresh()
        end)
        f.items[i] = b
    end
    f.natural = #options * 38 - 6
    f:SetWidth(f.natural)
    function f:SetGapColor(c) for _, b in ipairs(self.items) do b.gap:SetVertexColor(unpack4(c)) end end
    function f:Refresh()
        local cur = get()
        for _, b in ipairs(self.items) do
            b.on = b.value == cur
            b.ring:SetShown(b.on)
            b.gap:SetShown(true)
            b.ring:SetVertexColor(unpack4(P.text))
        end
    end
    f:Refresh()
    return f
end

---------------------------------------------------------------------------
-- Hinweis-Kasten mit Info-Symbol
---------------------------------------------------------------------------

function K.Callout(parent, text, accent)
    local f = CreateFrame("Frame", nil, parent)
    f.bg = K.Round(f, 8, nil, "BACKGROUND", 1)
    f.icon = K.Icon(f, "info", 18)
    f.icon:SetPoint("TOPLEFT", 10, -9)
    f.text = K.Text(f, "text", 12, P.dim)
    f.text:SetPoint("TOPLEFT", 36, -10)
    f.text:SetWordWrap(true)
    f.text:SetJustifyV("TOP")
    f.source = text
    f.accent = accent
    function f:Paint()
        if self.accent then
            self.bg:SetColor(K.Accent(0.10))
            self.icon:SetVertexColor(K.Accent())
            self.text:SetTextColor(unpack4(P.text))
        else
            self.bg:SetColor(P.hover[1], P.hover[2], P.hover[3], 0.55)
            self.icon:SetVertexColor(unpack4(P.dim))
            self.text:SetTextColor(unpack4(P.dim))
        end
    end
    function f:OnWidth(w)
        if not w or w <= 0 then return end
        local s = self.source
        self.text:SetWidth(w - 48)
        self.text:SetText(type(s) == "function" and s() or s or "")
        self:SetHeight(math.max(36, math.ceil(self.text:GetStringHeight()) + 20))
    end
    function f:SetSource(s) self.source = s; self:OnWidth(self:GetWidth()) end
    function f:Refresh() self:OnWidth(self:GetWidth()) end
    f:SetSize(200, 36)
    K.Register(f)
    f:Paint()
    return f
end

---------------------------------------------------------------------------
-- Bildlauf mit dünner Leiste
---------------------------------------------------------------------------

function K.Scroll(parent, step)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:EnableMouseWheel(true)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetWidth(8)
    bar:SetPoint("TOPLEFT", sf, "TOPRIGHT", 6, 0)
    bar:SetPoint("BOTTOMLEFT", sf, "BOTTOMRIGHT", 6, 0)
    local thumb = CreateFrame("Button", nil, bar)
    thumb:SetWidth(4)
    thumb:SetPoint("TOP", bar, "TOP", 0, 0)
    thumb:SetHeight(30)
    thumb.r = K.Round(thumb, 2, { 1, 1, 1, 0.14 }, "ARTWORK", 0)
    sf.bar, sf.thumb = bar, thumb
    function sf:MaxScroll()
        local child = self:GetScrollChild()
        if not child then return 0 end
        return math.max(0, child:GetHeight() - self:GetHeight())
    end
    function sf:UpdateBar()
        local child = self:GetScrollChild()
        local h = self:GetHeight()
        if not child or not h or h <= 0 then bar:Hide() return end
        local ch = child:GetHeight()
        if ch <= h + 1 then bar:Hide() return end
        bar:Show()
        local th = math.max(28, h * h / ch)
        thumb:SetHeight(th)
        local pos = self:GetVerticalScroll() / (ch - h)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", bar, "TOP", 0, -(h - th) * math.min(1, math.max(0, pos)))
    end
    function sf:ScrollTo(v)
        self:SetVerticalScroll(math.max(0, math.min(self:MaxScroll(), v or 0)))
        self:UpdateBar()
    end
    sf:SetScript("OnMouseWheel", function(self, d) self:ScrollTo(self:GetVerticalScroll() - d * (step or 48)) end)
    sf:SetScript("OnScrollRangeChanged", function(self) self:ScrollTo(self:GetVerticalScroll()) end)
    sf:SetScript("OnSizeChanged", function(self) self:ScrollTo(self:GetVerticalScroll()) end)
    thumb:SetScript("OnEnter", function(self) self.r:SetColor(1, 1, 1, 0.28) end)
    thumb:SetScript("OnLeave", function(self) if not self.drag then self.r:SetColor(1, 1, 1, 0.14) end end)
    thumb:SetScript("OnMouseDown", function(self)
        local _, y = GetCursorPosition()
        self.drag = { y = y / self:GetEffectiveScale(), start = sf:GetVerticalScroll() }
        self:SetScript("OnUpdate", function(s)
            if not IsMouseButtonDown("LeftButton") then
                s.drag = nil
                s:SetScript("OnUpdate", nil)
                s.r:SetColor(1, 1, 1, s:IsMouseOver() and 0.28 or 0.14)
                return
            end
            local _, cy = GetCursorPosition()
            cy = cy / s:GetEffectiveScale()
            local h = sf:GetHeight()
            local range = h - s:GetHeight()
            if range <= 0 then return end
            sf:ScrollTo(s.drag.start + (s.drag.y - cy) / range * sf:MaxScroll())
        end)
    end)
    bar:Hide()
    return sf
end

---------------------------------------------------------------------------
-- Fenster: runde Fläche, Schatten, ziehbar, Esc schließt
---------------------------------------------------------------------------

function K.Window(name, w, h)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f.shadow = K.Shadow(f, 14, 30, 0.6, -8)
    f.surface = K.Surface(f, 14, P.bg, P.strokeHi, "BACKGROUND", -6)
    function f:DragBy(region)
        region:EnableMouse(true)
        region:RegisterForDrag("LeftButton")
        region:SetScript("OnDragStart", function() f:StartMoving() end)
        region:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    end
    f.close = K.IconButton(f, "close", 30, 16)
    f.close:SetPoint("TOPRIGHT", -14, -14)
    f.close:SetFrameLevel(f:GetFrameLevel() + 20)
    f.close:SetScript("OnClick", function() f:Hide() end)
    f:HookScript("OnHide", function() K.CloseMenu() end)
    if name then tinsert(UISpecialFrames, name) end
    f:Hide()
    return f
end

-- Logo: Akzent-Kachel mit "Z"
function K.Logo(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size or 30, size or 30)
    f.bg = K.Round(f, math.floor((size or 30) / 4), nil, "ARTWORK", 0)
    f.t = K.Text(f, "bold", math.floor((size or 30) * 0.55), P.onAccent)
    f.t:SetPoint("CENTER", 1, 0)
    f.t:SetText("Z")
    function f:Paint() self.bg:SetColor(K.Accent()) end
    K.Register(f)
    f:Paint()
    return f
end

-- Klassensymbol (rund) des Spielers in eine Textur
function K.SetClassIcon(tex, classFile)
    classFile = classFile or select(2, UnitClass("player"))
    local co = classFile and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if co then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(co[1], co[2], co[3], co[4])
        return true
    end
    tex:SetTexture(134400)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return false
end
