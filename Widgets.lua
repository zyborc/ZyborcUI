-- ZyborcUI – Bausteine: Fläche mit dünnem Rahmen, Texte, Balken, Chips und
-- "geheimnis-sichere" Setzer, die geheime Werte nur an Blizzard-Widgets weiterreichen.

local _, ns = ...
local T = ns.Theme
local C = T.color
local isSecret = ns.isSecret
local rgba = ns.rgba

local W = {}
ns.W = W

---------------------------------------------------------------------------
-- Optik
---------------------------------------------------------------------------

-- Hintergrund + 1px-Rahmen (vier Kanten-Texturen, skaliert sauber).
function W.Panel(frame, bg, border)
    local p = {}
    p.bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    p.bg:SetAllPoints()
    p.bg:SetColorTexture(rgba(bg or C.bg))
    local b = T.size.border
    local bc = border or C.border
    local function edge(a1, a2, w, h)
        local t = frame:CreateTexture(nil, "BORDER", nil, 1)
        t:SetColorTexture(rgba(bc))
        t:SetPoint(a1)
        t:SetPoint(a2)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
        return t
    end
    p.top = edge("TOPLEFT", "TOPRIGHT", nil, b)
    p.bottom = edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, b)
    p.left = edge("TOPLEFT", "BOTTOMLEFT", b, nil)
    p.right = edge("TOPRIGHT", "BOTTOMRIGHT", b, nil)
    -- Rand in Akzentfarbe: beim Farbwechsel live mitfärben
    if bc == C.gold or bc == C.goldDim then
        for _, t in ipairs({ p.top, p.bottom, p.left, p.right }) do ns.AccentPaint(t, "SetColorTexture", bc[4]) end
    end
    function p:SetBorderColor(r, g, bl, a)
        for _, t in ipairs({ self.top, self.bottom, self.left, self.right }) do t:SetColorTexture(r, g, bl, a) end
    end
    return p
end

-- Farbige Kante an einer Seite (Akzent wie im Entwurf) mit weichem Schein nach innen.
function W.Accent(frame, side)
    local a = frame:CreateTexture(nil, "BORDER", nil, 2)
    a:SetTexture(T.flat)
    a:SetPoint("TOP" .. side)
    a:SetPoint("BOTTOM" .. side)
    a:SetWidth(T.size.accent)
    local glow = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    glow:SetTexture(T.flat)
    glow:SetPoint("TOP" .. side)
    glow:SetPoint("BOTTOM" .. side)
    glow:SetWidth(40)
    local function setColor(_, r, g, b)
        a:SetVertexColor(r, g, b, 1)
        local from, to = CreateColor(r, g, b, 0.22), CreateColor(r, g, b, 0)
        if side == "RIGHT" then from, to = to, from end
        if glow.SetGradient then pcall(glow.SetGradient, glow, "HORIZONTAL", from, to) end
    end
    return { edge = a, glow = glow, SetColor = setColor }
end

-- Einstufung eines Gegners: { label, color, atlas } oder nil (normal). boss/elite/rare/rareelite
local TIERS = {
    worldboss = { "BOSS", "boss", nil },
    boss = { "BOSS", "boss", nil },
    rareelite = { "RARE ELITE", "rare", "nameplates-icon-elite-silver" },
    elite = { "ELITE", "elite", "nameplates-icon-elite-gold" },
    rare = { "RARE", "rare", "nameplates-icon-elite-silver" },
}
function W.Tier(classification, isBoss)
    local t = TIERS[isBoss and "boss" or (classification or "")]
    if not t then return nil end
    return { label = t[1], color = C[t[2]], atlas = t[3], key = isBoss and "boss" or classification }
end

-- Symbol der Einstufung setzen (Elite-Drache aus Blizzards Atlas, Boss = Totenkopf); false, wenn nichts passt
-- Zielmarkierung (1–8) an einer Textur zeigen. In Instanzen ist GetRaidTargetIndex GEHEIM – dann darf Lua
-- die Zahl weder prüfen noch rechnen, aber an Blizzards Textur-Methoden weiterreichen (SetSpriteSheetCell wie
-- Blizzards SetRaidTargetIconTexture, sonst Einzeldatei per geheimem Pfad). Welcher Weg griff → global.status.raidIcon.
local RAID_SHEET = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local RAID_FILE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local function noteRaid(how)
    local st = ns.global and ns.global.status
    if st and st.raidIcon ~= how then st.raidIcon = how end
end
function W.SetRaidIcon(tex, unit)
    local ok, idx = pcall(GetRaidTargetIndex, unit)
    if not ok then tex:Hide() return false end
    local secret = isSecret(idx)  -- erst prüfen: auch "== nil" wäre ein verbotener Vergleich
    if not secret and (type(idx) ~= "number" or idx < 1 or idx > 16) then tex:Hide() return false end
    tex:SetTexture(RAID_SHEET)
    if tex.SetSpriteSheetCell and pcall(tex.SetSpriteSheetCell, tex, idx, 4, 4) then
        noteRaid(secret and "sheet (geheim)" or "sheet")
        tex:Show()
        return true
    end
    if not secret then
        local i = idx - 1
        local x, y = (i % 4) * 0.25, math.floor(i / 4) * 0.25
        tex:SetTexCoord(x, x + 0.25, y, y + 0.25)
        noteRaid("texcoord")
        tex:Show()
        return true
    end
    tex:SetTexCoord(0, 1, 0, 1)
    if pcall(tex.SetTexture, tex, RAID_FILE .. idx) then
        noteRaid("datei (geheim)")
        tex:Show()
        return true
    end
    noteRaid("fehlgeschlagen (geheim)")
    tex:Hide()
    return false
end

function W.SetTierIcon(tex, tier)
    if not tier then tex:Hide() return false end
    if tier.key == "boss" or tier.key == "worldboss" then
        tex:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        tex:SetTexCoord(0, 1, 0, 1)
        tex:Show()
        return true
    end
    local ok, set = false, false
    if tier.atlas then ok, set = pcall(tex.SetAtlas, tex, tier.atlas) end
    local okA, atlas = pcall(tex.GetAtlas, tex)
    if ok and set ~= false and okA and atlas then
        tex:Show()
        return true
    end
    tex:Hide()
    return false
end

-- Farbe einer Gegner-/Queststufe nach den Classic-Regeln. Blizzards GetCreatureDifficultyColor färbte in Forever
-- Mobs schon grau, die noch Erfahrung geben (Nutzer 28.11.) – vermutlich Retail-Grenze. Grau = Stufe <= "graue Stufe"
-- (keine Erfahrung mehr): bis 5 → 0, 6–39 → Stufe − ⌊Stufe/10⌋ − 5, 40–60 → Stufe − ⌊Stufe/5⌋ − 1, darüber Stufe − 9.
function W.GrayLevel(playerLevel)
    local p = playerLevel or UnitLevel("player") or 1
    if p <= 5 then return 0 end
    if p <= 39 then return p - math.floor(p / 10) - 5 end
    if p <= 60 then return p - math.floor(p / 5) - 1 end
    return p - 9
end

local DIFF_FALLBACK = {
    impossible = { r = 1.00, g = 0.10, b = 0.10 }, verydifficult = { r = 1.00, g = 0.50, b = 0.25 },
    difficult = { r = 1.00, g = 0.82, b = 0.00 }, standard = { r = 0.25, g = 0.75, b = 0.25 },
    trivial = { r = 0.50, g = 0.50, b = 0.50 },
}
local function diffColor(key)
    local t = type(QuestDifficultyColors) == "table" and QuestDifficultyColors[key]
    if type(t) == "table" and t.r then return t end
    return DIFF_FALLBACK[key]
end

-- level: Stufe des Gegners bzw. der Quest → Tabelle mit r, g, b (nil bei ungültiger Stufe)
function W.LevelColor(level)
    if type(level) ~= "number" or level <= 0 then return nil end
    local p = UnitLevel("player") or 1
    local diff = level - p
    if diff >= 5 then return diffColor("impossible") end
    if diff >= 3 then return diffColor("verydifficult") end
    if diff >= -2 then return diffColor("difficult") end
    if level > W.GrayLevel(p) then return diffColor("standard") end
    return diffColor("trivial")
end

function W.Text(parent, kind, size, flags, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(T.font[kind or "text"], size or T.size.fontName, flags or "")
    fs:SetTextColor(rgba(color or C.text))
    if color == C.gold or color == C.goldDim then ns.AccentPaint(fs, "SetTextColor") end
    fs:SetShadowColor(0, 0, 0, 0.8)
    fs:SetShadowOffset(1, -1)
    fs:SetWordWrap(false)
    return fs
end

-- Kleiner Rahmen mit Text (Level, "KAMPF", "ToT").
function W.Chip(parent, kind, size, color, borderColor)
    local f = CreateFrame("Frame", nil, parent)
    f.panel = W.Panel(f, C.bgLight, borderColor or C.border)
    f.text = W.Text(f, kind or "monoBold", size or T.size.fontSmall, nil, color)
    f.text:SetPoint("CENTER", 0, 0)
    function f:SetLabel(txt)
        self.text:SetText(txt)
        self:SetWidth(math.max(18, self.text:GetStringWidth() + 10))
    end
    f:SetHeight(16)
    return f
end

function W.Bar(parent, height, color)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetHeight(height)
    bar:SetStatusBarTexture(T.flat)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    if color then bar:GetStatusBarTexture():SetVertexColor(rgba(color)) end
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints()
    bar.bg:SetColorTexture(rgba(C.barBg))
    bar.panel = W.Panel(bar, { 0, 0, 0, 0 }, C.border)
    -- leichter Glanz oben (Verlauf von hell nach durchsichtig)
    bar.shine = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    bar.shine:SetTexture(T.flat)
    -- (am Balken verankert, nicht an der Fülltextur: deren Breite kann geheim sein)
    bar.shine:SetPoint("TOPLEFT")
    bar.shine:SetPoint("TOPRIGHT")
    bar.shine:SetHeight(math.max(1, math.floor(height * 0.45)))
    if bar.shine.SetGradient then
        pcall(bar.shine.SetGradient, bar.shine, "VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.12))
    end
    function bar:SetColor(r, g, b, a)
        self:GetStatusBarTexture():SetVertexColor(r, g, b, a or 1)
    end
    return bar
end

---------------------------------------------------------------------------
-- Werte setzen, ohne geheime Werte anzufassen
---------------------------------------------------------------------------

local SMOOTH = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut

-- Balken: erst (0, max) + Wert; geht das nicht, false (Aufrufer nimmt Prozent).
function W.SetBar(bar, value, max)
    if not pcall(bar.SetMinMaxValues, bar, 0, max) then return false end
    if SMOOTH and bar.smooth and pcall(bar.SetValue, bar, value, SMOOTH) then return true end
    return pcall(bar.SetValue, bar, value)
end

-- Zahl als Text (14.5K) über Blizzards AbbreviateNumbers; nur falls das scheitert und der
-- Wert lesbar ist, formatieren wir selbst.
local function ownAbbrev(v)
    if v >= 1e9 then return string.format("%.1fB", v / 1e9) end
    if v >= 1e6 then return string.format("%.1fM", v / 1e6) end
    if v >= 1e4 then return string.format("%.1fK", v / 1e3) end
    return tostring(math.floor(v + 0.5))
end

local function setAbbrev(fs, v)
    fs:SetText(AbbreviateNumbers(v))
end

function W.SetNumber(fs, v)
    -- Blizzard-Kürzung zuerst (gleiches Aussehen in und außerhalb des Kampfs)
    if AbbreviateNumbers and pcall(setAbbrev, fs, v) then return true end
    if not isSecret(v) then
        fs:SetText(type(v) == "number" and ownAbbrev(v) or "")
        return true
    end
    if pcall(fs.SetText, fs, v) then return true end
    fs:SetText("")
    return false
end

-- Gekürzte Zahl als (evtl. geheimer) String – zum Zusammensetzen von Texten
function W.Abbrev(v)
    if AbbreviateNumbers then
        local ok, str = pcall(AbbreviateNumbers, v)
        if ok then return str end
    end
    if not isSecret(v) and type(v) == "number" then return ownAbbrev(v) end
    return ""
end

-- Kurve, die 0–1 auf 0–100 abbildet (für UnitHealthPercent/UnitPowerPercent).
local pctCurve
local function percentCurve()
    if pctCurve ~= nil then return pctCurve or nil end
    pctCurve = CurveConstants and CurveConstants.ScaleTo100
    if not pctCurve and C_CurveUtil and C_CurveUtil.CreateCurve then
        local ok, c = pcall(C_CurveUtil.CreateCurve)
        if ok and c then
            if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear then pcall(c.SetType, c, Enum.LuaCurveType.Linear) end
            pcall(c.AddPoint, c, 0, 0)
            pcall(c.AddPoint, c, 1, 100)
            pctCurve = c
        end
    end
    pctCurve = pctCurve or false
    return pctCurve or nil
end
W.PercentCurve = percentCurve

-- Prozenttext: lesbar -> selbst rechnen, geheim -> Blizzard-Prozentfunktion mit Kurve 0–100.
-- pctFn bekommt (...) und als letztes Argument die Kurve, z. B.
--   UnitHealthPercent(unit, usePredicted, curve) / UnitPowerPercent(unit, powerType, unmodified, curve)
function W.SetPercent(fs, cur, max, pctFn, ...)
    if not isSecret(cur) and not isSecret(max) and type(cur) == "number" and type(max) == "number" then
        fs:SetFormattedText("%d%%", max > 0 and math.floor(cur / max * 100 + 0.5) or 0)
        return true
    end
    local curve = percentCurve()
    if pctFn and curve then
        local args = { ... }
        local n = select("#", ...)
        args[n + 1] = curve
        local ok = pcall(function()
            fs:SetFormattedText("%.0f%%", pctFn(unpack(args, 1, n + 1)))
        end)
        if ok then return true end
    end
    fs:SetText("")
    return false
end

-- Text, der geheim sein darf (Namen, Zaubernamen).
function W.SetAnyText(fs, txt)
    if not isSecret(txt) and txt == nil then fs:SetText(""); return end
    if not pcall(fs.SetText, fs, txt) then fs:SetText("") end
end
