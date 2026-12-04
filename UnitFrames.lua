-- ZyborcUI – Eigen- und Zielrahmen (+ kleiner "ToT"-Chip über dem Zielrahmen).
--
-- Aufbau eines Rahmens (Entwurf):
--   Kopfzeile:  [Symbol/Level] Name  [KAMPF]                Lv. 80 / BOSS
--   Leben:      [ 14.5K ███████████░░░░░░░░░░░░░░░   30% ]
--   unten:      Eigen: Ressource + Combo-Punkte, Ziel: Ressource bzw. Zauberleiste
-- Die Rahmen sind sichere Knöpfe: Linksklick = anwählen, Rechtsklick = Menü.

local _, ns = ...
local T = ns.Theme
local C = T.color
local S = T.size
local W = ns.W
local L = ns.L
local isSecret = ns.isSecret
local rgba = ns.rgba
local safe = ns.safe

local UF = ns:RegisterModule("UnitFrames", {}, "unitframes")
local frames = {}
UF.frames = frames

local MAX_COMBO = 5
local COMBO_TYPE = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4

---------------------------------------------------------------------------
-- Hilfen
---------------------------------------------------------------------------

-- Lesbarer Wert oder nil (geheim zählt als "unbekannt").
local function readable(fn, ...)
    local v = safe(fn, ...)
    if isSecret(v) then return nil end
    return v
end

local function classColor(unit)
    local _, classFile = safe(UnitClass, unit)
    if isSecret(classFile) or not classFile then return nil end
    local c = (C_ClassColor and safe(C_ClassColor.GetClassColor, classFile)) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
    if c then return c.r, c.g, c.b end
end

-- Farbe für Lebensbalken/Akzent: Spieler = Klasse, NPC = Gesinnung.
local function unitColor(unit)
    if readable(UnitIsDeadOrGhost, unit) then return rgba(C.dead) end
    if readable(UnitIsPlayer, unit) then
        local r, g, b = classColor(unit)
        if r then return r, g, b, 1 end
    end
    if readable(UnitIsTapDenied, unit) then return rgba(C.tapped) end
    local reaction = readable(UnitReaction, unit, "player")
    if reaction then
        if reaction <= 3 then return rgba(C.hostile) end
        if reaction == 4 then return rgba(C.neutral) end
        return rgba(C.friendly)
    end
    return rgba(C.hostile)
end

local POWER_TOKEN = {}
local function powerColor(unit)
    local _, token = safe(UnitPowerType, unit)
    if isSecret(token) or not token then return rgba(T.power.MANA) end
    POWER_TOKEN[unit] = token
    local c = T.power[token]
    if c then return rgba(c) end
    local pc = PowerBarColor and PowerBarColor[token]
    if pc then return pc.r, pc.g, pc.b, 1 end
    return rgba(T.power.MANA)
end

local CLASSIFICATION = {
    worldboss = { "BOSS", C.boss },
    rareelite = { "RARE ELITE", C.gold },
    elite = { "ELITE", C.gold },
    rare = { "RARE", C.textDim },
}

---------------------------------------------------------------------------
-- Porträt und Innenbereich (live umschaltbar, auch im Kampf: nur ungeschützte Teile)
---------------------------------------------------------------------------

local PORTRAIT_GAP = 8

-- Einstellungen des Rahmens (ns.db.frames.player / .target)
local function cfg(f)
    return ns.db.frames[f.cfgKey or "player"]
end
UF.cfg = cfg

local function portraitStyle(f)
    return cfg(f).portrait or "2d"
end

local function frameScale(f)
    return (ns.db.scale or 1) * (cfg(f).scale or 1)
end

-- Mindesthöhe, damit Kopfzeile, Balken und Combo/Zauberleiste hineinpassen
local function neededHeight(f)
    local c = cfg(f)
    local ph = (c.powerHeight or S.power) > 0 and (6 + c.powerHeight) or 0
    local h = S.pad + S.header + 5 + (c.healthHeight or S.health)
    if f.isPlayer then
        h = h + ph + 6 + S.combo
    else
        h = h + math.max(ph, c.castbar ~= false and (5 + (c.castHeight or S.cast)) or 0)
    end
    return h + S.pad
end

function UF.FrameHeight(f)
    return math.max(cfg(f).height or S.unitHeight, neededHeight(f))
end

-- Platz rechts neben dem Ressourcenbalken je nach Text-Format (Text außen)
local POWER_TEXT_W = { percent = 34, value = 44, deficit = 44, curmax = 86, both = 86, curmaxpct = 120 }

local function placeTexts(f)
    local c = cfg(f)
    local size = c.fontSize or S.fontNumber
    for _, fs in ipairs({ f.healthText, f.healthPct }) do
        pcall(fs.SetFont, fs, T.font.monoBold, size, "")
        fs:ClearAllPoints()
    end
    local pos = c.healthPos or "split"
    if pos == "split" then
        f.healthText:SetPoint("LEFT", 8, 0)
        f.healthText:SetJustifyH("LEFT")
        f.healthPct:SetPoint("RIGHT", -8, 0)
    else
        local point = pos == "center" and "CENTER" or pos == "right" and "RIGHT" or "LEFT"
        f.healthText:SetPoint(point, pos == "center" and 0 or (pos == "right" and -8 or 8), 0)
        f.healthText:SetJustifyH(point == "CENTER" and "CENTER" or point)
        f.healthPct:SetPoint("RIGHT", -8, 0)
    end
    -- Ressource: außen rechts neben dem Balken oder mittig im Balken
    local pb, hb = f.power, f.health
    local ph = c.powerHeight or S.power
    local fmt = c.powerText or "percent"
    pb:SetShown(ph > 0)
    pb:SetHeight(math.max(1, ph))
    if pb.shine then pb.shine:SetHeight(math.max(1, math.floor(ph * 0.45))) end
    pb:ClearAllPoints()
    pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -6)
    f.powerPct:ClearAllPoints()
    local inside = c.powerPos == "inside"
    pcall(f.powerPct.SetFont, f.powerPct, inside and T.font.monoBold or T.font.mono,
        math.max(8, inside and math.min(size - 1, ph + 4) or size - 2), inside and "OUTLINE" or "")
    if fmt == "none" or ph <= 0 then
        pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -6)
    elseif inside then
        pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -6)
        f.powerPct:SetParent(pb)
        f.powerPct:SetPoint("CENTER", pb, "CENTER", 0, 0)
        f.powerPct:SetJustifyH("CENTER")
        f.powerPct:SetTextColor(rgba(C.text))
    else
        local w = POWER_TEXT_W[fmt] or 34
        pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", -w, -6)
        f.powerPct:SetParent(f)
        f.powerPct:SetPoint("LEFT", pb, "RIGHT", 6, 0)
        f.powerPct:SetPoint("RIGHT", hb, "BOTTOMRIGHT", 0, -6 - ph / 2)
        f.powerPct:SetJustifyH("RIGHT")
        f.powerPct:SetTextColor(rgba(C.textDim))
    end
    f.powerPct:SetDrawLayer("OVERLAY", 7)
    if f.combo then
        f.combo:ClearAllPoints()
        if ph > 0 then
            f.combo:SetPoint("TOPLEFT", pb, "BOTTOMLEFT", 0, -6)
        else
            f.combo:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -6)
        end
        f.combo:SetPoint("RIGHT", hb, "RIGHT", 0, 0)
    end
end

-- Innenbereich neben das Porträt rücken, Balken/Texte nach den Einstellungen, Combo-Segmente verteilen.
function UF.Layout(f)
    local style = portraitStyle(f)
    local c = cfg(f)
    local P = f:GetHeight() - 2 * S.pad
    f.portrait:SetSize(P, P)
    f.portrait.shade:SetHeight(P * 0.35)
    local hh = c.healthHeight or S.health
    f.health:SetHeight(hh)
    local w = f.health:GetWidth()
    if w and w > 0 then f.healIn:SetWidth(w); f.absorb:SetWidth(w) end
    f.healIn:SetShown(c.healPred ~= false)
    f.absorb:SetShown(c.absorbs ~= false)
    if f.health.shine then f.health.shine:SetHeight(math.max(1, math.floor(hh * 0.45))) end
    placeTexts(f)
    local space = style ~= "off" and (P + PORTRAIT_GAP) or 0
    local left = f.inL + (f.isPlayer and space or 0)
    local right = f.inR + (f.isPlayer and 0 or space)
    f.content:ClearAllPoints()
    f.content:SetPoint("TOPLEFT", left, -S.pad)
    f.content:SetPoint("BOTTOMRIGHT", -right, S.pad)
    f.portrait:SetShown(style ~= "off")
    f.portrait.model:SetShown(style == "3d")
    f.portrait.tex:SetShown(style ~= "3d")
    if f.combo then
        local gap = 4
        local width = f:GetWidth() - left - right
        local segW = (width - gap * (MAX_COMBO - 1)) / MAX_COMBO
        for i, seg in ipairs(f.combo.segments) do
            seg:ClearAllPoints()
            seg:SetPoint("TOPLEFT", (i - 1) * (segW + gap), 0)
            seg:SetWidth(segW)
        end
    end
end

-- Porträt füllen. unitOverride = für die Vorschau (Spieler statt fehlendem Ziel).
function UF.UpdatePortrait(f, unitOverride)
    local p = f.portrait
    if not p or not p:IsShown() then return end
    local unit = unitOverride or f.unit
    local style = portraitStyle(f)
    if style == "3d" then
        local m = p.model
        local visible = readable(UnitIsVisible, unit)
        local connected = readable(UnitIsConnected, unit) ~= false
        pcall(m.ClearModel, m)
        if visible and connected then
            pcall(m.SetUnit, m, unit)
            pcall(m.SetPortraitZoom, m, 1)
            pcall(m.SetCamDistanceScale, m, 1)
            pcall(m.SetPosition, m, 0, 0, 0)
        else
            -- außer Sicht: Fragezeichen wie bei Blizzard
            pcall(m.SetCamDistanceScale, m, 0.25)
            pcall(m.SetPortraitZoom, m, 0)
            pcall(m.SetPosition, m, 0, 0, 0.25)
            pcall(m.SetModel, m, "Interface\\Buttons\\talktomequestionmark.m2")
        end
        return
    end
    local tex = p.tex
    if style == "class" and readable(UnitIsPlayer, unit) then
        local _, classFile = safe(UnitClass, unit)
        local coords = (not isSecret(classFile)) and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
        if coords then
            tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            -- Kreis-Rand wegschneiden
            local l, r, t, b = unpack(coords)
            local dx, dy = (r - l) * 0.08, (b - t) * 0.08
            tex:SetTexCoord(l + dx, r - dx, t + dy, b - dy)
            return
        end
    end
    -- 2D-Porträt (rund vom Client) – Innenquadrat ausschneiden
    if not pcall(SetPortraitTexture, tex, unit) then tex:SetTexture(nil) end
    tex:SetTexCoord(0.15, 0.85, 0.15, 0.85)
end

---------------------------------------------------------------------------
-- Rahmen bauen
---------------------------------------------------------------------------

local function CreateUnitFrame(key, unit, isPlayer)
    local f = CreateFrame("Button", "ZyborcUI_" .. key, UIParent, "SecureUnitButtonTemplate")
    f.unit = unit
    f.key = key
    f.cfgKey = isPlayer and "player" or "target"
    f.isPlayer = isPlayer
    f:SetSize(cfg(f).width or S.unitWidth, UF.FrameHeight(f))
    f:SetScale(frameScale(f))
    f:SetFrameStrata("LOW")
    f:SetAttribute("unit", unit)
    f:RegisterForClicks("AnyUp")
    f:SetAttribute("*type1", "target")
    f:SetAttribute("*type2", "togglemenu")
    if ClickCastFrames then ClickCastFrames[f] = true end
    f:HookScript("OnEnter", function(self)
        if not GameTooltip_SetDefaultAnchor then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        if pcall(GameTooltip.SetUnit, GameTooltip, self.unit) then GameTooltip:Show() end
    end)
    f:HookScript("OnLeave", function() GameTooltip:Hide() end)

    f.panel = W.Panel(f)
    f.accent = W.Accent(f, isPlayer and "LEFT" or "RIGHT")
    local pad = S.pad
    f.isPlayer = isPlayer
    f.inL, f.inR = pad + (isPlayer and S.accent or 0), pad + (isPlayer and 0 or S.accent)

    -- Innenbereich (rückt je nach Porträt zur Seite, siehe Layout)
    f.content = CreateFrame("Frame", nil, f)

    -- Porträt: 3D-Kopf (PlayerModel), 2D-Bild oder Klassensymbol (Größe setzt UF.Layout)
    local P = f:GetHeight() - 2 * pad
    local p = CreateFrame("Frame", nil, f)
    p:SetSize(P, P)
    if isPlayer then p:SetPoint("TOPLEFT", f.inL, -pad) else p:SetPoint("TOPRIGHT", -f.inR, -pad) end
    p.panel = W.Panel(p, C.barBg, C.border)
    p.model = CreateFrame("PlayerModel", nil, p)
    p.model:SetPoint("TOPLEFT", 1, -1)
    p.model:SetPoint("BOTTOMRIGHT", -1, 1)
    p.tex = p:CreateTexture(nil, "ARTWORK")
    p.tex:SetPoint("TOPLEFT", 1, -1)
    p.tex:SetPoint("BOTTOMRIGHT", -1, 1)
    -- Schatten unten, damit der Kopf in den Rahmen übergeht
    p.shade = p:CreateTexture(nil, "OVERLAY")
    p.shade:SetTexture(T.flat)
    p.shade:SetPoint("BOTTOMLEFT", 1, 1)
    p.shade:SetPoint("BOTTOMRIGHT", -1, 1)
    p.shade:SetHeight(P * 0.35)
    if p.shade.SetGradient then
        pcall(p.shade.SetGradient, p.shade, "VERTICAL", CreateColor(rgba(C.bg)), CreateColor(C.bg[1], C.bg[2], C.bg[3], 0))
    end
    f.portrait = p

    -- Kopfzeile
    f.badge = W.Chip(f, "monoBold", S.fontSmall, C.text)
    f.badge:SetHeight(18)
    f.badge:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, 0)
    f.badgeIcon = f.badge:CreateTexture(nil, "ARTWORK")
    f.badgeIcon:SetSize(14, 14)
    f.badgeIcon:SetPoint("CENTER")
    f.badgeIcon:Hide()

    f.name = W.Text(f, "bold", S.fontName, nil, C.text)
    f.name:SetPoint("LEFT", f.badge, "RIGHT", 7, 0)
    f.name:SetJustifyH("LEFT")

    f.right = W.Text(f, "monoBold", S.fontNumber, nil, C.text)
    f.right:SetPoint("TOPRIGHT", f.content, "TOPRIGHT", 0, -3)
    f.right:SetJustifyH("RIGHT")
    -- Einstufung (Elite/Rare/Boss): Symbol links neben dem Text, Rahmen + Porträt in Einstufungsfarbe
    f.tierIcon = f:CreateTexture(nil, "OVERLAY")
    f.tierIcon:SetSize(18, 18)
    f.tierIcon:SetPoint("RIGHT", f.right, "LEFT", -3, 0)
    f.tierIcon:Hide()

    -- Zielmarkierung (Totenkopf, Stern …): mittig auf der Oberkante, eigene Ebene über Balken und Porträt
    f.raidHolder = CreateFrame("Frame", nil, f)
    f.raidHolder:SetSize(22, 22)
    f.raidHolder:SetPoint("CENTER", f, "TOP", 0, 0)
    f.raidHolder:SetFrameLevel(f:GetFrameLevel() + 20)
    f.raidIcon = f.raidHolder:CreateTexture(nil, "OVERLAY")
    f.raidIcon:SetAllPoints()
    f.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.raidIcon:Hide()

    if isPlayer then
        f.combat = W.Chip(f, "monoBold", 8, C.combat, { C.combat[1], C.combat[2], C.combat[3], 0.6 })
        f.combat:SetPoint("LEFT", f.name, "RIGHT", 8, 0)
        f.combat:SetLabel("× " .. L["KAMPF"])
        f.combat:Hide()
    end
    if not isPlayer then f.name:SetPoint("RIGHT", f.right, "LEFT", -8, 0) end

    -- Lebensbalken
    local hb = W.Bar(f, S.health)
    hb.smooth = true
    hb:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, -(S.header + 5))
    hb:SetPoint("TOPRIGHT", f.content, "TOPRIGHT", 0, -(S.header + 5))
    f.health = hb
    -- Eingehende Heilung und Schilde: eigene Balken direkt rechts an der Lebensfüllung. Breite = ganzer
    -- Lebensbalken, Max = Max-Leben → Füllung entspricht der Menge. Werte sind im Kampf geheim, der
    -- Balken zeigt sie trotzdem (SetValue). Was über den Lebensbalken hinausragt, wird abgeschnitten.
    hb:SetClipsChildren(true)
    local function predBar(color, anchor)
        local b = CreateFrame("StatusBar", nil, hb)
        b:SetStatusBarTexture(T.flat)
        b:GetStatusBarTexture():SetVertexColor(rgba(color))
        b:SetFrameLevel(hb:GetFrameLevel() + 1)
        b:SetPoint("TOPLEFT", anchor, "TOPRIGHT")
        b:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT")
        b:SetMinMaxValues(0, 1)
        b:SetValue(0)
        return b
    end
    f.healIn = predBar(C.healIn, hb:GetStatusBarTexture())
    f.absorb = predBar(C.absorb, f.healIn:GetStatusBarTexture())
    hb:HookScript("OnSizeChanged", function(bar, w)
        f.healIn:SetWidth(w)
        f.absorb:SetWidth(w)
    end)
    -- Texte über den Zusatzbalken
    local textLayer = CreateFrame("Frame", nil, hb)
    textLayer:SetAllPoints()
    textLayer:SetFrameLevel(hb:GetFrameLevel() + 3)
    f.healthText = W.Text(textLayer, "monoBold", S.fontNumber, nil, C.text)
    f.healthText:SetPoint("LEFT", 8, 0)
    f.healthPct = W.Text(textLayer, "monoBold", S.fontNumber, nil, C.text)
    f.healthPct:SetPoint("RIGHT", -8, 0)

    -- Ressource
    local pb = W.Bar(f, S.power)
    pb.smooth = true
    pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -6)
    pb:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", -34, -6)
    f.power = pb
    f.powerPct = W.Text(f, "mono", S.fontSmall, nil, C.textDim)
    f.powerPct:SetPoint("LEFT", pb, "RIGHT", 6, 0)
    f.powerPct:SetPoint("RIGHT", hb, "BOTTOMRIGHT", 0, -6 - S.power / 2)
    f.powerPct:SetJustifyH("RIGHT")

    if isPlayer then
        -- Combo-Punkte: je Segment ein Balken mit Min/Max (i-1, i). SetValue(Punkte) füllt
        -- genau die erreichten Segmente – funktioniert auch, wenn die Zahl geheim ist.
        f.combo = CreateFrame("Frame", nil, f)
        f.combo:SetHeight(S.combo)
        f.combo.segments = {}
        for i = 1, MAX_COMBO do
            local seg = W.Bar(f.combo, S.combo, C.combo)
            seg:SetMinMaxValues(i - 1, i)
            f.combo.segments[i] = seg
        end
        f.combo:Hide()
    else
        f.castbar = ns.CastBar.Create(f, unit, S.cast)
        f.castbar.bar:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -5)
        f.castbar.bar:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -5)
    end

    frames[key] = f
    UF.Layout(f)
    return f
end

-- Kleiner Knopf "ToT: ● Name  64%" über dem Zielrahmen (Ziel des Ziels, anklickbar),
-- darunter optional ein schmaler Lebensbalken.
local TOT_ROW, TOT_BAR = 18, 4
local function totHeight(f)
    return cfg(f).totHealth ~= false and (TOT_ROW + TOT_BAR + 3) or TOT_ROW
end

local function CreateToT(target)
    local f = CreateFrame("Button", "ZyborcUI_TargetTarget", UIParent, "SecureUnitButtonTemplate")
    f.unit = "targettarget"
    f.cfgKey = "target"
    f:SetSize(cfg(f).totWidth or 120, totHeight(f))
    f:SetScale(frameScale(f))
    f:SetFrameStrata("LOW")
    f:SetAttribute("unit", "targettarget")
    f:RegisterForClicks("AnyUp")
    f:SetAttribute("*type1", "target")
    f:SetPoint("BOTTOMRIGHT", target, "TOPRIGHT", 0, 4)
    f.panel = W.Panel(f, C.bgLight, C.border)
    -- Kopfzeile (feste Höhe oben), damit der Balken darunter Platz hat
    f.row = CreateFrame("Frame", nil, f)
    f.row:SetPoint("TOPLEFT")
    f.row:SetPoint("TOPRIGHT")
    f.row:SetHeight(TOT_ROW)
    f.label = W.Text(f.row, "mono", S.fontSmall, nil, C.textDim)
    f.label:SetPoint("LEFT", 7, 0)
    f.label:SetText("ToT:")
    f.dot = f.row:CreateTexture(nil, "ARTWORK")
    f.dot:SetSize(6, 6)
    f.dot:SetPoint("LEFT", f.label, "RIGHT", 5, 0)
    f.dot:SetTexture(T.flat)
    f.pct = W.Text(f.row, "mono", S.fontSmall, nil, C.text)
    f.pct:SetPoint("RIGHT", -6, 0)
    f.pct:SetJustifyH("RIGHT")
    f.name = W.Text(f.row, "bold", 10, nil, C.text)
    f.name:SetPoint("LEFT", f.dot, "RIGHT", 5, 0)
    f.name:SetPoint("RIGHT", f.pct, "LEFT", -4, 0)
    f.name:SetJustifyH("LEFT")
    f.name:SetWordWrap(false)
    -- Lebensbalken (Werte im Kampf geheim → nur über W.SetBar / Prozent-Fallback)
    f.health = W.Bar(f, TOT_BAR, C.friendly)
    f.health:SetPoint("TOPLEFT", f.row, "BOTTOMLEFT", 4, 0)
    f.health:SetPoint("TOPRIGHT", f.row, "BOTTOMRIGHT", -4, 0)
    if f.health.shine then f.health.shine:Hide() end
    frames.tot = f
    return f
end

---------------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------------

local function UpdateHeader(f)
    local unit = f.unit
    W.SetAnyText(f.name, safe(UnitName, unit))

    local level = readable(UnitLevel, unit)
    if f.unit == "player" then
        f.right:SetText(level and ("Lv. " .. level) or "")
        f.right:SetTextColor(rgba(C.text))
        -- Klassensymbol im Abzeichen
        local _, classFile = safe(UnitClass, unit)
        local coords = (not isSecret(classFile)) and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
        if coords then
            f.badgeIcon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            f.badgeIcon:SetTexCoord(unpack(coords))
            f.badgeIcon:Show()
            f.badge.text:SetText("")
            f.badge:SetWidth(20)
        else
            f.badgeIcon:Hide()
            f.badge:SetLabel(level and tostring(level) or "")
        end
        return
    end

    -- Ziel: Level im Abzeichen, Einstufung rechts
    local class = readable(UnitClassification, unit)
    local isBoss = class == "worldboss" or readable(UnitIsUnit, unit, "boss1")
    if isBoss or level == -1 then
        f.badgeIcon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        f.badgeIcon:SetTexCoord(0, 1, 0, 1)
        f.badgeIcon:ClearAllPoints()
        f.badgeIcon:SetPoint("LEFT", 3, 0)
        f.badgeIcon:SetSize(12, 12)
        f.badgeIcon:Show()
        f.badge.text:ClearAllPoints()
        f.badge.text:SetPoint("LEFT", f.badgeIcon, "RIGHT", 3, 0)
        f.badge.text:SetText(level == -1 and "??" or (level and tostring(level) or "??"))
        f.badge:SetWidth(f.badge.text:GetStringWidth() + 24)
    else
        f.badgeIcon:Hide()
        f.badge.text:ClearAllPoints()
        f.badge.text:SetPoint("CENTER")
        f.badge:SetLabel(level and tostring(level) or "")
    end
    local tier = W.Tier(class, isBoss)
    if tier then
        f.right:SetText(tier.label)
        f.right:SetTextColor(rgba(tier.color))
    else
        f.right:SetText("")
    end
    W.SetTierIcon(f.tierIcon, tier)
    -- ganzer Rahmen und Porträt in Einstufungsfarbe (Elite gold, Rare silber, Boss rot)
    local c = tier and tier.color
    if c then
        f.panel:SetBorderColor(c[1], c[2], c[3], 0.85)
        if f.portrait and f.portrait.panel then f.portrait.panel:SetBorderColor(c[1], c[2], c[3], 0.9) end
    else
        f.panel:SetBorderColor(rgba(C.border))
        if f.portrait and f.portrait.panel then f.portrait.panel:SetBorderColor(rgba(C.border)) end
    end
end

-- Farbkurve rot → gelb → grün für "Farbe nach Leben" (UnitHealthPercent liefert die Farbe, auch geheim)
local healthCurve
local function healthColorCurve()
    if healthCurve ~= nil then return healthCurve or nil end
    healthCurve = false
    if C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor then
        local ok, c = pcall(C_CurveUtil.CreateColorCurve)
        if ok and c then
            pcall(c.AddPoint, c, 0, CreateColor(0.86, 0.14, 0.20, 1))
            pcall(c.AddPoint, c, 0.5, CreateColor(0.95, 0.78, 0.20, 1))
            pcall(c.AddPoint, c, 1, CreateColor(0.25, 0.78, 0.45, 1))
            healthCurve = c
        end
    end
    return healthCurve or nil
end

local DARK = { 0.24, 0.27, 0.34, 1 }

local function UpdateColor(f)
    local r, g, b = unitColor(f.unit)
    f.accent:SetColor(r, g, b)
    local mode = cfg(f).healthColor
    if mode == "dark" then
        f.health:SetColor(rgba(DARK))
    elseif mode ~= "gradient" then
        f.health:SetColor(r, g, b, 1)
    end
end

local function UpdateGradient(f)
    if cfg(f).healthColor ~= "gradient" then return end
    local curve = healthColorCurve()
    local ok = curve and UnitHealthPercent and pcall(function()
        local col = UnitHealthPercent(f.unit, true, curve)
        f.health:GetStatusBarTexture():SetVertexColor(col:GetRGBA())
    end)
    if not ok then f.health:SetColor(unitColor(f.unit)) end
end

-- Text-Formate: welche Teile (Wert, Prozent, Wert/Max, Fehlbetrag) in welcher Reihenfolge
local FORMATS = {
    both = { "value", "percent" }, curmax = { "curmax" }, curmaxpct = { "curmax", "percent" },
    value = { "value" }, percent = { "percent" }, deficit = { "deficit" }, none = {},
}

local function readableNum(v) return not isSecret(v) and type(v) == "number" end

-- Ein Teil als (evtl. geheimer) String. pctArgs/missArgs: Argumente für UnitHealthPercent /
-- UnitHealthMissing bzw. die Power-Varianten (die Kurve hängen wir selbst an).
local function partString(kind, cur, max, pctFn, pctArgs, missFn, missArgs)
    if kind == "value" then return W.Abbrev(cur) end
    if kind == "curmax" then
        local ok, str = pcall(function() return W.Abbrev(cur) .. " / " .. W.Abbrev(max) end)
        return ok and str or W.Abbrev(cur)
    end
    if kind == "percent" then
        if readableNum(cur) and readableNum(max) then
            return string.format("%d%%", max > 0 and math.floor(cur / max * 100 + 0.5) or 0)
        end
        local curve = W.PercentCurve()
        if pctFn and curve then
            local n = pctArgs.n
            local args = { unpack(pctArgs, 1, n) }
            args[n + 1] = curve
            local ok, str = pcall(function() return string.format("%.0f%%", pctFn(unpack(args, 1, n + 1))) end)
            if ok then return str end
        end
        return ""
    end
    if kind == "deficit" then
        if readableNum(cur) and readableNum(max) then
            return max - cur > 0 and ("-" .. W.Abbrev(max - cur)) or ""
        end
        if missFn and C_StringUtil and C_StringUtil.TruncateWhenZero then
            local ok, str = pcall(function() return C_StringUtil.TruncateWhenZero(missFn(unpack(missArgs, 1, missArgs.n))) end)
            if ok then return str end
        end
        return ""
    end
    return ""
end

local function setText(fs, str)
    if not pcall(fs.SetText, fs, str) then fs:SetText("") end
end

-- Teile in eine Zeile ("14.5K · 30%")
local function setJoined(fs, parts)
    if #parts == 0 then fs:SetText("") return end
    if #parts == 1 then setText(fs, parts[1]) return end
    if not pcall(fs.SetFormattedText, fs, "%s  ·  %s", parts[1], parts[2]) then setText(fs, parts[1]) end
end

-- Eingehende Heilung / Schilde (geheime Zahlen nur an die Balken)
local function setPred(bar, fn, unit, max)
    if not bar:IsShown() then return end
    local v = safe(fn, unit)
    if not isSecret(v) and type(v) ~= "number" then v = 0 end
    if not pcall(bar.SetMinMaxValues, bar, 0, max) then
        bar:SetMinMaxValues(0, 1)
        v = 0
    end
    if not pcall(bar.SetValue, bar, v) then bar:SetValue(0) end
end

local function UpdatePrediction(f)
    if f.preview then return end
    local max = safe(UnitHealthMax, f.unit)
    if not isSecret(max) and type(max) ~= "number" then max = 1 end
    setPred(f.healIn, UnitGetIncomingHeals, f.unit, max)
    setPred(f.absorb, UnitGetTotalAbsorbs, f.unit, max)
end

local function UpdateHealth(f)
    local unit = f.unit
    local hp, max = safe(UnitHealth, unit), safe(UnitHealthMax, unit)
    if not W.SetBar(f.health, hp, max) then
        -- Fallback: Prozent 0–1 (falls Max geheim und SetMinMaxValues ihn ablehnt)
        local ok = pcall(function()
            f.health:SetMinMaxValues(0, 1)
            f.health:SetValue(UnitHealthPercent(unit))
        end)
        if not ok then f.health:SetValue(0) end
    end
    -- Tot/Offline immer zeigen, egal welcher Lebens-Text eingestellt ist
    local status = (readable(UnitIsDeadOrGhost, unit) and L["Tot"]) or (readable(UnitIsConnected, unit) == false and L["Offline"])
    if status then
        f.healthText:SetText(status)
        f.healthText:Show()
        f.healthPct:SetText("")
        return
    end
    local c = cfg(f)
    local kinds = FORMATS[c.healthText or "both"] or FORMATS.both
    local parts = {}
    for i, k in ipairs(kinds) do
        parts[i] = partString(k, hp, max, UnitHealthPercent, { n = 2, unit, true }, UnitHealthMissing, { n = 2, unit, true })
    end
    f.healthText:Show()
    f.healthPct:Show()
    if (c.healthPos or "split") == "split" then
        -- Wert links, Prozent rechts; nur Prozent → rechts
        if #kinds == 2 then
            setText(f.healthText, parts[1]); setText(f.healthPct, parts[2])
        elseif kinds[1] == "percent" then
            f.healthText:SetText(""); setText(f.healthPct, parts[1])
        else
            setText(f.healthText, parts[1] or ""); f.healthPct:SetText("")
        end
    else
        setJoined(f.healthText, parts)
        f.healthPct:SetText("")
    end
    UpdateGradient(f)
    UpdatePrediction(f)
end

local function UpdatePower(f)
    local unit = f.unit
    f.power:SetColor(powerColor(unit))
    local cur, max = safe(UnitPower, unit), safe(UnitPowerMax, unit)
    local maxReadable = not isSecret(max) and type(max) == "number"
    if maxReadable and max <= 0 then
        f.power:SetValue(0)
        f.powerPct:SetText("")
        return
    end
    W.SetBar(f.power, cur, max)
    local c = cfg(f)
    local kinds = FORMATS[c.powerText or "percent"] or FORMATS.percent
    f.powerPct:SetShown(#kinds > 0 and (c.powerHeight or S.power) > 0)
    if #kinds == 0 then return end
    local pType = safe(UnitPowerType, unit)
    local parts = {}
    for i, k in ipairs(kinds) do
        parts[i] = partString(k, cur, max, UnitPowerPercent, { n = 3, unit, pType, false }, UnitPowerMissing, { n = 2, unit, pType })
    end
    setJoined(f.powerPct, parts)
end

local function UpdateCombo(f)
    if not f.combo then return end
    local max = safe(UnitPowerMax, "player", COMBO_TYPE)
    local has = cfg(f).combo ~= false and (isSecret(max) or (type(max) == "number" and max > 0))
    f.combo:SetShown(has)
    if not has then return end
    local cur = safe(UnitPower, "player", COMBO_TYPE)
    for _, seg in ipairs(f.combo.segments) do pcall(seg.SetValue, seg, cur) end
end

local function UpdateCombat(f)
    if not f.combat then return end
    local inCombat = readable(UnitAffectingCombat, "player")
    f.combat:SetShown(inCombat and true or false)
end

local function UpdateToT()
    local f = frames.tot
    if not f or f.preview then return end
    local unit = "targettarget"
    local name = safe(UnitName, unit)
    W.SetAnyText(f.name, name)
    local r, g, b = unitColor(unit)
    f.dot:SetVertexColor(r, g, b, 1)

    local show = cfg(f).totHealth ~= false
    f.health:SetShown(show)
    f.pct:SetShown(show)
    if not show then return end
    -- Balken: Wert/Max (im Kampf geheim) oder Prozent 0–1
    local hp, max = safe(UnitHealth, unit), safe(UnitHealthMax, unit)
    if not W.SetBar(f.health, hp, max) then
        local ok = pcall(function()
            f.health:SetMinMaxValues(0, 1)
            f.health:SetValue(UnitHealthPercent(unit))
        end)
        if not ok then f.health:SetValue(0) end
    end
    -- Farbe wie der Zielrahmen: Verlauf nach Leben, dunkel oder Klasse/Gesinnung
    local mode = cfg(f).healthColor
    local curve = mode == "gradient" and healthColorCurve()
    local colored = curve and UnitHealthPercent and pcall(function()
        local col = UnitHealthPercent(unit, true, curve)
        f.health:GetStatusBarTexture():SetVertexColor(col:GetRGBA())
    end)
    if not colored then
        if mode == "dark" then f.health:SetColor(rgba(DARK)) else f.health:SetColor(r, g, b, 1) end
    end
    -- Prozent rechts; Tot/Offline statt Zahl
    local status = (readable(UnitIsDeadOrGhost, unit) and L["Tot"]) or (readable(UnitIsConnected, unit) == false and L["Offline"])
    if status then
        f.pct:SetText(status)
    else
        setText(f.pct, partString("percent", hp, max, UnitHealthPercent, { n = 2, unit, true }))
    end
end

local function UpdateRaidIcon(f)
    if not f.raidIcon or f.preview then return end
    if cfg(f).raidIcon ~= false then W.SetRaidIcon(f.raidIcon, f.unit) else f.raidIcon:Hide() end
end

local function UpdateAll(f)
    if f.preview then return end
    if not readable(UnitExists, f.unit) and f.unit ~= "player" then return end
    UpdateHeader(f)
    UF.UpdatePortrait(f)
    UpdateColor(f)
    UpdateHealth(f)
    UpdatePower(f)
    UpdateCombo(f)
    UpdateCombat(f)
    UpdateRaidIcon(f)
    if f.castbar then f.castbar:Refresh() end
end
UF.UpdateAll = UpdateAll

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local UNIT_EVENTS = {
    UNIT_HEALTH = UpdateHealth,
    UNIT_MAXHEALTH = UpdateHealth,
    UNIT_HEAL_PREDICTION = function(f) UpdatePrediction(f) end,
    UNIT_ABSORB_AMOUNT_CHANGED = function(f) UpdatePrediction(f) end,
    UNIT_POWER_FREQUENT = function(f) UpdatePower(f); UpdateCombo(f) end,
    UNIT_MAXPOWER = function(f) UpdatePower(f); UpdateCombo(f) end,
    UNIT_DISPLAYPOWER = UpdatePower,
    UNIT_NAME_UPDATE = UpdateHeader,
    UNIT_LEVEL = UpdateHeader,
    UNIT_CLASSIFICATION_CHANGED = UpdateHeader,
    UNIT_FACTION = UpdateColor,
    UNIT_CONNECTION = UpdateAll,
    UNIT_FLAGS = function(f) UpdateColor(f); UpdateCombat(f) end,
    UNIT_PORTRAIT_UPDATE = function(f) UF.UpdatePortrait(f) end,
    UNIT_MODEL_CHANGED = function(f) UF.UpdatePortrait(f) end,
}

local function HookEvents(f)
    local ev = CreateFrame("Frame")
    for name in pairs(UNIT_EVENTS) do pcall(ev.RegisterUnitEvent, ev, name, f.unit) end
    if f.unit == "target" then
        ev:RegisterEvent("PLAYER_TARGET_CHANGED")
        ev:RegisterUnitEvent("UNIT_TARGET", "target")
    else
        ev:RegisterEvent("PLAYER_REGEN_DISABLED")
        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
        ev:RegisterEvent("PLAYER_LEVEL_UP")
        ev:RegisterEvent("PLAYER_TARGET_CHANGED") -- Combo-Punkte hängen am Ziel
    end
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("RAID_TARGET_UPDATE")
    ev:SetScript("OnEvent", function(_, event)
        if f.preview then return end
        local handler = UNIT_EVENTS[event]
        if handler then
            handler(f)
        elseif event == "RAID_TARGET_UPDATE" then
            UpdateRaidIcon(f)
        elseif event == "PLAYER_REGEN_DISABLED" then
            if f.combat then f.combat:Show() end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if f.combat then f.combat:Hide() end
        elseif event == "UNIT_TARGET" then
            UpdateToT()
        elseif event == "PLAYER_TARGET_CHANGED" and f.unit == "player" then
            UpdateCombo(f)
        else
            UpdateAll(f)
            if f.unit == "target" then UpdateToT() end
        end
    end)
    f.events = ev
end

---------------------------------------------------------------------------
-- Vorschau im entsperrten Zustand (Ziel/ToT sichtbar, auch ohne Ziel)
---------------------------------------------------------------------------

local function SetPreview(on)
    local t, tot = frames.target, frames.tot
    if not t then return end
    if on then
        if readable(UnitExists, "target") then return end -- echtes Ziel reicht zum Verschieben
        UnregisterUnitWatch(t)
        UnregisterUnitWatch(tot)
        t.preview, tot.preview = true, true
        t:Show()
        tot:Show()
        t.name:SetText(L["Zielattrappe"])
        t.badgeIcon:Hide()
        t.badge.text:ClearAllPoints()
        t.badge.text:SetPoint("CENTER")
        t.badge:SetLabel("62")
        t.right:SetText("ELITE")
        t.right:SetTextColor(rgba(C.gold))
        if cfg(t).raidIcon ~= false then
            t.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
            t.raidIcon:SetTexCoord(0.75, 1, 0.25, 0.5) -- Totenkopf (Feld 8)
            t.raidIcon:Show()
        else
            t.raidIcon:Hide()
        end
        t.health:SetMinMaxValues(0, 1)
        t.health:SetValue(0.64)
        -- Vorschau: etwas eingehende Heilung und ein Schild
        t.healIn:SetMinMaxValues(0, 1); t.healIn:SetValue(0.14)
        t.absorb:SetMinMaxValues(0, 1); t.absorb:SetValue(0.08)
        t.health:SetColor(rgba(C.hostile))
        t.accent:SetColor(C.hostile[1], C.hostile[2], C.hostile[3])
        local pos = cfg(t).healthPos or "split"
        local sample = { both = { "8.6K", "64%" }, curmax = { "8.6K / 13.4K" }, curmaxpct = { "8.6K / 13.4K", "64%" },
            value = { "8.6K" }, percent = { "64%" }, deficit = { "-4.8K" }, none = {} }
        local parts = sample[cfg(t).healthText or "both"] or sample.both
        if pos == "split" and #parts == 2 then
            t.healthText:SetText(parts[1]); t.healthPct:SetText(parts[2])
        elseif pos == "split" and cfg(t).healthText == "percent" then
            t.healthText:SetText(""); t.healthPct:SetText(parts[1])
        else
            setJoined(t.healthText, parts); t.healthPct:SetText("")
        end
        t.power:SetValue(0)
        t.powerPct:SetText("")
        t.castbar:SetPreview(true)
        UF.UpdatePortrait(t, "player")
        if not cfg(t).tot then tot:Hide() end
        tot.name:SetText(UnitName("player"))
        tot.dot:SetVertexColor(1, 1, 1, 1)
        local totHp = cfg(t).totHealth ~= false
        tot.health:SetShown(totHp)
        tot.pct:SetShown(totHp)
        tot.health:SetMinMaxValues(0, 1)
        tot.health:SetValue(0.82)
        tot.health:SetColor(rgba(C.friendly))
        tot.pct:SetText("82%")
    elseif t.preview then
        t.preview, tot.preview = nil, nil
        t.castbar:SetPreview(false)
        RegisterUnitWatch(t)
        if cfg(t).tot then RegisterUnitWatch(tot) else tot:Hide() end
        UpdateAll(t)
        UpdateToT()
    end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function UF:Init()
    local player = CreateUnitFrame("Player", "player", true)
    local target = CreateUnitFrame("Target", "target", false)
    local tot = CreateToT(target)

    ns:RegisterMover(player, "player", { "BOTTOM", "BOTTOM", -(S.unitWidth / 2 + 24), 210 }, L["Eigenrahmen"])
    ns:RegisterMover(target, "target", { "BOTTOM", "BOTTOM", S.unitWidth / 2 + 24, 210 }, L["Zielrahmen"])
    if target.castbar then target.castbar:ApplySettings() end

    HookEvents(player)
    HookEvents(target)
    RegisterUnitWatch(target)
    if cfg(target).tot then RegisterUnitWatch(tot) else tot:Hide() end

    -- Ziel des Ziels hat keine eigenen Events: kurz takten, solange sichtbar
    local acc = 0
    tot:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc >= 0.25 then
            acc = 0
            UpdateToT()
        end
    end)

    UpdateAll(player)
    UpdateAll(target)
    UpdateToT()

    UF.enabled = true
    UF:ApplyBlizzard()
    UF:RegisterClicks()
    -- Auren hängen an diesen Rahmen (falls das Modul später eingeschaltet wurde)
    if ns.Auras and ns.Auras.initialized and ns:ModuleEnabled(ns.Auras) then ns.Auras:ApplySettings() end
end

-- Blizzard-Eigen-/Zielrahmen aus- oder wieder einblenden (live, außerhalb des Kampfs)
local BLIZZARD_FRAMES = { "PlayerFrame", "TargetFrame", "TargetFrameToT", "ComboFrame" }
function UF:ApplyBlizzard()
    ns:AfterCombat("hideBlizzard", function()
        local hideIt = ns.db.hideBlizzard and UF.enabled and ns:ModuleEnabled(UF)
        for _, name in ipairs(BLIZZARD_FRAMES) do
            if hideIt then ns:HideBlizzardFrame(name) else ns:ShowBlizzardFrame(name) end
        end
        if hideIt then
            -- Begleiter- und Totemleiste hängen am Blizzard-Eigenrahmen: sichtbar lassen
            -- (PetFrame nicht, wenn der ZyborcUI-Begleiterrahmen ihn ausblendet – BossFrames.lua)
            local petOwn = ns.Boss and ns.Boss.PetHidesBlizzard and ns.Boss:PetHidesBlizzard()
            for _, name in ipairs({ "PetFrame", "TotemFrame" }) do
                local child = _G[name]
                if child and not (petOwn and name == "PetFrame") and child.GetParent and (child:GetParent() == ns.hiddenParent or child:GetParent() == PlayerFrame) then
                    pcall(child.SetParent, child, UIParent)
                end
            end
        end
    end)
end

-- Modul live aus: eigene Rahmen weg, Blizzard-Rahmen zurück
function UF:Disable()
    UF.enabled = false
    ns:AfterCombat("ufModule", function()
        for _, f in pairs(frames) do
            UnregisterUnitWatch(f)
            f:Hide()
        end
        UF:ApplyBlizzard()
    end)
end

function UF:Enable()
    UF.enabled = true
    ns:AfterCombat("ufModule", function()
        local p, t, tot = frames.Player, frames.Target, frames.tot
        if p then p:Show(); UpdateAll(p) end
        if t then RegisterUnitWatch(t); UpdateAll(t) end
        if tot and cfg(t).tot then RegisterUnitWatch(tot) end
        UF:ApplyBlizzard()
        if ns.Auras and ns:ModuleEnabled(ns.Auras) and ns.Auras.Enable then ns.Auras:Enable() end
    end)
end

function UF:OnLockChanged(locked)
    SetPreview(not locked)
end

function UF:OnScaleChanged()
    for _, f in pairs(frames) do f:SetScale(frameScale(f)) end
end

-- Nach einer Änderung im Einstellungsfenster: Porträt/Layout sofort, ToT nach dem Kampf.
function UF:ApplySettings()
    -- Größe/Breite geschützter Rahmen nur außerhalb des Kampfs
    ns:AfterCombat("ufSize", function()
        for _, f in pairs(frames) do
            f:SetScale(frameScale(f))
            if f == frames.tot then
                f:SetSize(cfg(f).totWidth or 120, totHeight(f))
            else
                f:SetSize(cfg(f).width or S.unitWidth, UF.FrameHeight(f))
            end
        end
        for _, key in ipairs({ "Player", "Target" }) do
            if frames[key] then UF.Layout(frames[key]) end
        end
    end)
    for _, key in ipairs({ "Player", "Target" }) do
        local f = frames[key]
        if f then
            UF.Layout(f)
            if f.castbar then f.castbar:ApplySettings() end
            if f.preview then
                UF.UpdatePortrait(f, "player")
                f.raidIcon:SetShown(cfg(f).raidIcon ~= false)
            else
                UpdateAll(f)
            end
        end
    end
    local tot = frames.tot
    if tot then
        if tot.preview then
            local totHp = cfg(tot).totHealth ~= false
            tot.health:SetShown(totHp)
            tot.pct:SetShown(totHp)
        else
            UpdateToT()
        end
        ns:AfterCombat("tot", function()
            local wantTot = ns.db.frames.target.tot
            if frames.Target and frames.Target.preview then
                tot:SetShown(wantTot and true or false)
            elseif wantTot then
                RegisterUnitWatch(tot)
            else
                UnregisterUnitWatch(tot)
                tot:Hide()
            end
        end)
    end
    if frames.Target and frames.Target.castbar and not frames.Target.preview then frames.Target.castbar:Refresh() end
    UF:ApplyBlizzard()
end

---------------------------------------------------------------------------
-- Bausteine für andere Rahmen (Gruppe, später Schlachtzug)
---------------------------------------------------------------------------

UF.lib = {
    readable = readable,
    unitColor = unitColor,
    powerColor = powerColor,
    healthColorCurve = healthColorCurve,
    FORMATS = FORMATS,
    partString = partString,
    setText = setText,
    setJoined = setJoined,
    setPred = setPred,
    DARK = DARK,
}

-- Klick-Zauber auch auf Eigen-/Ziel-/ToT-Rahmen (ClickCast prüft die Einstellung selbst)
function UF:RegisterClicks()
    if not ns.ClickCast then return end
    for _, f in pairs(frames) do ns.ClickCast:Register(f, "unitframes") end
end
