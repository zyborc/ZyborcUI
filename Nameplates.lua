-- ZyborcUI – Namensplaketten im ZyborcUI-Stil (Vorgehen wie Plater/Kui): Blizzards Plakette bleibt
-- (Klickfläche, Abstand, Einblenden), ihr Inhalt (UnitFrame) wird unsichtbar, darüber liegt unser Rahmen:
-- flacher Lebensbalken, Name/Stufe, Lebens-Text, "Execute"-Bereich, Zauberleiste (gold/grau), eigene Debuffs
-- (AuraContainer), Ziel-Hervorhebung, Zielmarkierung, Bedrohung (falls lesbar).
--
-- Geheime Werte (Leben, Zauber, Auren im Kampf) gehen nur an Widgets. Geschützte Plaketten (freundliche
-- in Instanzen) liefert C_NamePlate.GetNamePlateForUnit gar nicht oder als "forbidden" – die bleiben Blizzard.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local safe = ns.safe

local NP = ns:RegisterModule("Nameplates", {}, "nameplates")
local plates = {}          -- [Blizzard-Plakette] = unser Rahmen
local byUnit = {}          -- [nameplateN] = unser Rahmen
NP.plates = plates

local function opt() return ns.db.nameplates end
local function lib() return ns.UnitFrames and ns.UnitFrames.lib end

local function readable(fn, ...)
    local v = safe(fn, ...)
    if isSecret(v) then return nil end
    return v
end

local function usable(o)
    if type(o) ~= "table" or not o.GetObjectType then return false end
    if o.IsForbidden then
        local ok, f = pcall(o.IsForbidden, o)
        if not ok or f then return false end
    end
    return true
end

---------------------------------------------------------------------------
-- Farbkurve für den Execute-Bereich: unter X % halbtransparent rot, darüber unsichtbar
---------------------------------------------------------------------------

local executeCurve, executeFor
local function getExecuteCurve(pct)
    if executeCurve and executeFor == pct then return executeCurve end
    executeCurve, executeFor = nil, pct
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor) then return nil end
    local ok, c = pcall(C_CurveUtil.CreateColorCurve)
    if not ok or not c then return nil end
    local x = math.max(0.01, math.min(0.99, pct / 100))
    pcall(c.AddPoint, c, 0, CreateColor(1, 0.25, 0.25, 0.55))
    pcall(c.AddPoint, c, x, CreateColor(1, 0.25, 0.25, 0.55))
    pcall(c.AddPoint, c, math.min(1, x + 0.0005), CreateColor(1, 0.25, 0.25, 0))
    pcall(c.AddPoint, c, 1, CreateColor(1, 0.25, 0.25, 0))
    executeCurve = c
    return c
end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------

local function auraContainer(f)
    local o = opt()
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, f, "CustomAuraContainerTemplate")
    if not ok or not c then return nil end
    local size = o.debuffSize
    c:SetSize(math.max(o.debuffMax, 1) * (size + 2), size)
    c:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", -5, (o.nameSize or 10) + 10)
    c:SetFrameLevel(f:GetFrameLevel() + 6)
    local function init(button)
        button:SetSize(size, size)
        local bg = button:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.85)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pcall(button.SetIcon, button, icon)
        W.Panel(button, { 0, 0, 0, 0 }, C.goldDim)
        local okCd, cd = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
        if okCd and cd then
            cd:SetAllPoints(icon)
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            cd:SetReverse(true)
            pcall(button.SetDurationCooldown, button, cd)
        end
        local dur = W.Text(button, "monoBold", 9, "OUTLINE", C.text)
        dur:SetPoint("BOTTOM", 0, -1)
        pcall(button.SetDurationText, button, dur)
        local count = W.Text(button, "monoBold", 9, "OUTLINE", C.gold)
        count:SetPoint("TOPRIGHT", 1, 1)
        pcall(button.SetApplicationCount, button, count)
    end
    local okA = pcall(c.AddAuraGroup, c, "mine", "HARMFUL|PLAYER", {
        maxFrameCount = o.debuffMax,
        layout = { elementWidth = size, elementHeight = size, elementSpacing = 2, groupSpacing = 4, layoutIndex = 1 },
        initializeFrame = function(button) pcall(init, button) end,
    })
    if okA then pcall(c.SetAuraGroupEnabled, c, "mine", true) end
    pcall(c.SetEnabled, c, true)
    c.built = { size = size, max = o.debuffMax, nameSize = o.nameSize }
    return c
end

local savedNpCVars   -- Blizzards CVar-Werte vor unseren Änderungen (beim Ausschalten zurück)

local function create(plate)
    local f = CreateFrame("Frame", nil, plate)
    f:SetFrameLevel(plate:GetFrameLevel() + 2)
    f.plate = plate

    -- Fläche hinter Name + Balken (Stil "frame"/"dark"): nachtblau, dünner Rahmen, Kante in Gesinnungsfarbe
    local back = CreateFrame("Frame", nil, f)
    back:SetFrameLevel(f:GetFrameLevel())
    back.panel = W.Panel(back, { C.bg[1], C.bg[2], C.bg[3], 0.9 }, C.border)
    back.edge = back:CreateTexture(nil, "BORDER", nil, 2)
    back.edge:SetTexture(T.flat)
    back.edge:SetPoint("TOPLEFT")
    back.edge:SetPoint("BOTTOMLEFT")
    back.edge:SetWidth(3)
    f.back = back

    local hb = W.Bar(f, 12)
    hb.smooth = true
    hb:SetFrameLevel(back:GetFrameLevel() + 2)
    f.health = hb
    -- Stil "dark": dünne farbige Linie unter dem Balken, so lang wie die Füllung
    f.line = hb:CreateTexture(nil, "OVERLAY")
    f.line:SetTexture(T.flat)
    f.line:SetHeight(2)
    f.line:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -1)
    f.line:SetPoint("TOPRIGHT", hb:GetStatusBarTexture(), "BOTTOMRIGHT", 0, -1)
    -- Execute-Tönung über der Füllung (Farbe kommt aus der Kurve, auch bei geheimem Leben)
    f.execute = hb:CreateTexture(nil, "ARTWORK", nil, 3)
    f.execute:SetTexture(T.flat)
    f.execute:SetAllPoints(hb:GetStatusBarTexture())
    f.execute:SetVertexColor(1, 0.25, 0.25, 0)

    local top = CreateFrame("Frame", nil, f)
    top:SetAllPoints(hb)
    top:SetFrameLevel(hb:GetFrameLevel() + 4)
    f.hpText = W.Text(top, "monoBold", 9, nil, C.text)
    f.hpText:SetPoint("RIGHT", hb, "RIGHT", -3, 0)
    f.hpText:SetJustifyH("RIGHT")

    f.name = W.Text(top, "bold", 10, "OUTLINE", C.text)   -- auf der oberen Ebene (über der Fläche)
    f.name:SetShadowOffset(0, 0)
    f.name:SetPoint("BOTTOMLEFT", hb, "TOPLEFT", 0, 3)
    f.name:SetJustifyH("LEFT")
    f.level = W.Text(top, "monoBold", 9, "OUTLINE", C.textDim)
    f.level:SetShadowOffset(0, 0)
    f.level:SetPoint("BOTTOMRIGHT", hb, "TOPRIGHT", 0, 3)
    f.level:SetJustifyH("RIGHT")
    f.name:SetPoint("RIGHT", f.level, "LEFT", -4, 0)

    -- Einstufung: Elite-Drache (gold) / Rare (silber) / Boss (Totenkopf) vor der Stufe
    f.tierIcon = top:CreateTexture(nil, "OVERLAY")
    f.tierIcon:SetSize(16, 16)
    f.tierIcon:SetPoint("RIGHT", f.level, "LEFT", -1, 0)
    f.tierIcon:Hide()

    -- Quest: Symbol links neben dem Namen + Fortschritt ("3/10"), wenn der Gegner zu einer aktiven Quest gehört
    f.questIcon = top:CreateTexture(nil, "OVERLAY")
    f.questIcon:SetSize(14, 14)
    f.questIcon:Hide()
    f.questText = W.Text(top, "monoBold", 9, "OUTLINE", C.gold)
    f.questText:SetShadowOffset(0, 0)
    f.questText:SetPoint("LEFT", f.questIcon, "RIGHT", 1, 0)
    f.questText:Hide()

    f.raidIcon = top:CreateTexture(nil, "OVERLAY")
    f.raidIcon:SetSize(18, 18)
    f.raidIcon:SetPoint("LEFT", hb, "RIGHT", 8, 0)   -- rechts: links sitzt das Quest-Symbol
    f.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.raidIcon:Hide()

    -- Ziel: Rand in Akzentfarbe; Bedrohung: Rand rot/gelb
    f.glow = CreateFrame("Frame", nil, f)
    f.glow:SetPoint("TOPLEFT", hb, "TOPLEFT", -2, 2)
    f.glow:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", 2, -2)
    f.glow:SetFrameLevel(top:GetFrameLevel() + 1)
    f.glow.panel = W.Panel(f.glow, { 0, 0, 0, 0 }, C.gold)
    f.glow:Hide()

    if ns.CastBar then
        local cb = ns.CastBar.Create(f, "player", 10)
        cb.cfg = opt
        cb:SetUnit(nil)
        cb.bar:ClearAllPoints()
        cb.bar:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -3)
        cb.bar:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, -3)
        f.castbar = cb
    end

    f.events = CreateFrame("Frame")
    f.events:SetScript("OnEvent", function(_, event)
        if not f.unit or not ns:ModuleEnabled(NP) then return end
        if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
            NP:UpdateHealth(f)
        elseif event == "UNIT_THREAT_SITUATION_UPDATE" or event == "UNIT_THREAT_LIST_UPDATE" then
            NP:UpdateHighlight(f)
        else
            NP:UpdateAll(f)
        end
    end)
    plates[plate] = f
    return f
end

---------------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------------

function NP:ApplyBounds(f)
    local plate = f.plate
    if not (plate and plate.SetStackingBoundsFrame) then return end
    local target = (opt().stacking and f.bounds) or plate.UnitFrame
    -- geschützte Plakette im Kampf: nach dem Kampf nachholen (PLAYER_REGEN_ENABLED)
    if InCombatLockdown() and plate.IsProtected and plate:IsProtected() then return end
    if target and plate.fuiBounds ~= target then
        local ok, err = pcall(plate.SetStackingBoundsFrame, plate, target)
        if ok then plate.fuiBounds = target else ns:LogError("nameplates.bounds", err) end
    end
end

function NP:Style(f)
    local o = opt()
    f:ClearAllPoints()
    f:SetPoint("CENTER", f.plate, "CENTER", 0, o.offsetY or 0)
    f:SetSize(o.width, o.height)
    f:SetScale(o.scale or 1)
    local hb = f.health
    hb:ClearAllPoints()
    hb:SetAllPoints(f)
    if hb.shine then hb.shine:SetHeight(math.max(1, math.floor(o.height * 0.45))) end
    local style = o.style or "frame"
    local nameH = (o.nameSize or 10) + 4
    local framed = style ~= "bar"
    f.back:SetShown(framed)
    f.back:ClearAllPoints()
    f.back:SetPoint("TOPLEFT", hb, "TOPLEFT", -5, nameH + 3)
    f.back:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", 5, style == "dark" and -6 or -4)
    f.back.edge:SetShown(style == "frame")
    f.line:SetShown(style == "dark")
    f.name:ClearAllPoints()
    f.name:SetPoint("BOTTOMLEFT", hb, "TOPLEFT", framed and 0 or 0, 3)
    f.name:SetPoint("RIGHT", f.level, "LEFT", -4, 0)
    if f.auras then
        f.auras:ClearAllPoints()
        f.auras:SetPoint("BOTTOMLEFT", hb, "TOPLEFT", -5, nameH + (framed and 6 or 3))
    end
    if f.castbar then
        f.castbar.bar:ClearAllPoints()
        local gap = framed and (style == "dark" and -9 or -7) or -3
        f.castbar.bar:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, gap)
        f.castbar.bar:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT", 0, gap)
    end
    -- Stapel-Grenzen (Midnight): Blizzard stapelt nach dem Rahmen, den plate:SetStackingBoundsFrame nennt – sonst nach
    -- seiner eigenen (unsichtbaren) Plakette, die kleiner ist als unsere → Überlappen (Nutzer 27.11.). Name + Balken +
    -- Platz für die Zauberleiste, dazu Abstand aus "Abstand beim Stapeln". Debuffs darüber zählen nicht (wie Blizzard).
    if not f.bounds then f.bounds = CreateFrame("Frame", nil, f) end
    local pad = math.max(0, (tonumber(o.overlapV) or 1.1) - 1) * ((o.height or 10) + nameH)
    local castH = o.castbar and ((o.castHeight or 10) + 6) or 0
    f.bounds:ClearAllPoints()
    f.bounds:SetPoint("TOPLEFT", hb, "TOPLEFT", -5, nameH + 3 + pad / 2)
    f.bounds:SetPoint("BOTTOMRIGHT", hb, "BOTTOMRIGHT", 5, -(castH + 4 + pad / 2))
    self:ApplyBounds(f)
    -- Schrift: auf der Fläche ohne Umriss (wie die Rahmen), frei schwebend mit Umriss
    local outline = framed and "" or "OUTLINE"
    pcall(f.name.SetFont, f.name, T.font.bold, o.nameSize or 10, outline)
    pcall(f.level.SetFont, f.level, T.font.monoBold, math.max(7, (o.nameSize or 10) - 1), outline)
    pcall(f.hpText.SetFont, f.hpText, T.font.monoBold, o.fontSize or 9, "")
    f.level:SetShown(o.showLevel)
    f.hpText:SetShown(o.healthText ~= "none")
    if f.castbar then f.castbar:ApplySettings() end
    -- Debuff-Container neu, wenn Größe/Anzahl geändert
    local c = f.auras
    if c and (not o.debuffs or c.built.size ~= o.debuffSize or c.built.max ~= o.debuffMax or c.built.nameSize ~= o.nameSize) then
        pcall(c.SetEnabled, c, false)
        c:Hide()
        f.auras = nil
    end
end

function NP:UpdateHealth(f)
    local unit = f.unit
    local l = lib()
    local hp, max = safe(UnitHealth, unit), safe(UnitHealthMax, unit)
    if not W.SetBar(f.health, hp, max) then
        pcall(function()
            f.health:SetMinMaxValues(0, 1)
            f.health:SetValue(UnitHealthPercent(unit))
        end)
    end
    local o = opt()
    -- Execute-Bereich
    local curve = o.execute and getExecuteCurve(o.executePct or 20)
    local okE = curve and UnitHealthPercent and pcall(function()
        local col = UnitHealthPercent(unit, true, curve)
        f.execute:SetVertexColor(col:GetRGBA())
    end)
    if not okE then f.execute:SetVertexColor(1, 0.25, 0.25, 0) end
    -- Text
    if l and o.healthText ~= "none" then
        local kinds = l.FORMATS[o.healthText or "percent"] or l.FORMATS.percent
        local parts = {}
        for i, k in ipairs(kinds) do
            parts[i] = l.partString(k, hp, max, UnitHealthPercent, { n = 2, unit, true }, UnitHealthMissing, { n = 2, unit, true })
        end
        l.setJoined(f.hpText, parts)
    end
end

local CLASSIF = { elite = "+", rareelite = "R+", rare = "R", worldboss = "??" }

function NP:UpdateName(f)
    local unit = f.unit
    local name = safe(UnitName, unit)
    if not pcall(f.name.SetText, f.name, name) then f.name:SetText("") end
    local lvl = readable(UnitLevel, unit)
    local cls = readable(UnitClassification, unit)
    local txt = ""
    if cls == "worldboss" or lvl == -1 then
        txt = "??"
    elseif type(lvl) == "number" then
        txt = lvl .. (CLASSIF[cls or ""] or "")
    end
    f.level:SetText(txt)
    -- Einstufung: Symbol + Farbe (Rand der Fläche siehe UpdateHighlight)
    local isBoss = cls == "worldboss" or lvl == -1
    f.tier = W.Tier(cls, isBoss)
    local hasIcon = opt().tierIcon ~= false and W.SetTierIcon(f.tierIcon, f.tier)
    if not hasIcon then f.tierIcon:Hide() end
    local sz = (opt().nameSize or 10) + 6
    f.tierIcon:SetSize(sz, sz)
    f.name:ClearAllPoints()
    f.name:SetPoint("BOTTOMLEFT", f.health, "TOPLEFT", 0, 3)
    f.name:SetPoint("RIGHT", hasIcon and f.tierIcon or f.level, "LEFT", -4, 0)
    if f.tier and f.tier.key ~= "boss" and f.tier.key ~= "worldboss" then
        f.level:SetTextColor(rgba(f.tier.color))
    elseif type(lvl) == "number" and lvl > 0 then
        local c = W.LevelColor(lvl)
        if c then f.level:SetTextColor(c.r, c.g, c.b) end
    else
        f.level:SetTextColor(rgba(C.boss))
    end
end

function NP:UpdateColor(f)
    local l = lib()
    local unit = f.unit
    if not l then return end
    local r, g, b = l.unitColor(unit)
    if opt().classColors == false and readable(UnitIsPlayer, unit) then
        local reaction = readable(UnitReaction, unit, "player")
        local col = reaction and reaction <= 3 and C.hostile or C.friendly
        r, g, b = col[1], col[2], col[3]
    end
    local style = opt().style or "frame"
    if style == "dark" then
        f.health:SetColor(rgba(l.DARK))
        f.name:SetTextColor(r, g, b)
        f.line:SetVertexColor(r, g, b, 1)
    elseif style == "frame" then
        -- etwas gedämpft, damit die Fläche nicht "schreit"
        f.health:SetColor(r * 0.85, g * 0.85, b * 0.85, 1)
        f.name:SetTextColor(rgba(C.text))
        f.back.edge:SetVertexColor(r, g, b, 1)
    else
        f.health:SetColor(r, g, b, 1)
        f.name:SetTextColor(rgba(C.text))
    end
end

-- Bedrohung: nur wenn lesbar (im Kampf meist geheim → kein Rand; Messung in ns.global.status)
local function threatStatus(unit)
    if not UnitThreatSituation then return nil end
    local ok, s = pcall(UnitThreatSituation, "player", unit)
    if not ok then return nil end
    if isSecret(s) then
        ns.global.status = ns.global.status or {}
        ns.global.status.nameplateThreat = "geheim"
        return nil
    end
    if s ~= nil then
        ns.global.status = ns.global.status or {}
        ns.global.status.nameplateThreat = "lesbar"
    end
    return s
end

local function isTank()
    return readable(UnitGroupRolesAssigned, "player") == "TANK"
end

function NP:UpdateHighlight(f)
    local o = opt()
    local unit = f.unit
    local isTarget = readable(UnitIsUnit, unit, "target") and true or false
    local hasTarget = readable(UnitExists, "target") and true or false
    f:SetAlpha((hasTarget and not isTarget) and (o.nonTargetAlpha or 1) or 1)
    local color
    if isTarget and o.targetHighlight then color = C.gold end
    -- Bedrohung nur in Gruppen: allein hat man ohnehin immer die Aggro (Rahmen wäre ständig rot)
    if o.threat and IsInGroup and IsInGroup() then
        local s = threatStatus(unit)
        if type(s) == "number" then
            if isTank() then
                if s <= 1 and readable(UnitAffectingCombat, unit) then color = C.hostile end
            elseif s >= 2 then
                color = s == 3 and C.hostile or C.neutral
            end
        end
    end
    -- ohne Ziel/Bedrohung: Rand in Einstufungsfarbe (Elite gold, Rare silber, Boss rot) – gedämpft
    local tierCol = o.tierBorder ~= false and f.tier and f.tier.color
    if (o.style or "frame") ~= "bar" then
        f.glow:Hide()
        if color then
            f.back.panel:SetBorderColor(rgba(color))
        elseif tierCol then
            f.back.panel:SetBorderColor(tierCol[1], tierCol[2], tierCol[3], 0.6)
        else
            f.back.panel:SetBorderColor(rgba(C.border))
        end
    elseif color then
        f.glow.panel:SetBorderColor(rgba(color))
        f.glow:Show()
    else
        f.glow:Hide()
    end
end

function NP:UpdateRaidIcon(f)
    local idx = readable(GetRaidTargetIndex, f.unit)
    if opt().raidIcon and type(idx) == "number" and SetRaidTargetIconTexture then
        SetRaidTargetIconTexture(f.raidIcon, idx)
        f.raidIcon:Show()
    else
        f.raidIcon:Hide()
    end
end

---------------------------------------------------------------------------
-- Quest-Bezug: gehört der Gegner zu einer aktiven Quest (töten oder Gegenstand)? Blizzards Unit-Tooltip-Daten
-- enthalten dann Zeilen vom Typ QuestObjective/QuestTitle ("Pristine Tigress Fang 0/1"). Im Kampf können sie
-- geheim sein → dann bleibt der letzte bekannte Stand.
---------------------------------------------------------------------------

local LINE = Enum and Enum.TooltipDataLineType or {}
local function questInfo(unit)
    if C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest then
        local ok, related = pcall(C_QuestLog.UnitIsRelatedToActiveQuest, unit)
        if ok and related == false and not isSecret(related) then return false end
    end
    if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetUnit, unit)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    local found, progress = false, nil
    for _, line in ipairs(data.lines) do
        local t = line.type
        if not isSecret(t) and (t == LINE.QuestObjective or t == LINE.QuestTitle or t == LINE.QuestPlayer) then
            local text = line.leftText
            if type(text) == "string" and not isSecret(text) then
                -- erledigte Ziele ("10/10") zählen nicht
                local have, need = text:match("(%d+)%s*/%s*(%d+)")
                if have and tonumber(have) < tonumber(need) then
                    found = true
                    progress = progress or (have .. "/" .. need)
                elseif t == LINE.QuestObjective and not have then
                    found = true
                elseif t ~= LINE.QuestObjective and not have then
                    found = found or false
                end
            end
        end
    end
    return found, progress
end

function NP:UpdateQuest(f)
    local o = opt()
    if not o.questIcon then
        f.questIcon:Hide(); f.questText:Hide()
        return
    end
    local found, progress = questInfo(f.unit)
    if found == nil then return end   -- unbekannt (z. B. geheim) → alten Stand behalten
    f.questIcon:SetShown(found)
    f.questText:SetShown(found and o.questProgress and progress ~= nil)
    f.questText:SetText(progress or "")
    if found then
        local okS = pcall(f.questIcon.SetAtlas, f.questIcon, "QuestNormal")
        local okG, atlas = pcall(f.questIcon.GetAtlas, f.questIcon)
        if not (okS and okG and atlas) then
            f.questIcon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        end
        -- außen links neben der ganzen Plakette (überdeckte sonst den Namen, Nutzer 26.11.)
        local sz = (o.nameSize or 10) + (o.height or 10) + 2
        f.questIcon:SetSize(sz * 0.75, sz)
        f.questIcon:ClearAllPoints()
        local anchor = (f.back and f.back:IsShown()) and f.back or f.health
        f.questIcon:SetPoint("RIGHT", anchor, "LEFT", -3, 0)
    end
end

function NP:UpdateAll(f)
    if not f.unit then return end
    self:UpdateName(f)
    self:UpdateColor(f)
    self:UpdateHealth(f)
    self:UpdateHighlight(f)
    self:UpdateRaidIcon(f)
    pcall(self.UpdateQuest, self, f)
end

---------------------------------------------------------------------------
-- Plakette kommt / geht
---------------------------------------------------------------------------

local UNIT_EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_FACTION", "UNIT_LEVEL",
    "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_CLASSIFICATION_CHANGED", "UNIT_FLAGS" }

local function wantsUnit(unit)
    if opt().friendly then return true end
    local friend = readable(UnitIsFriend, "player", unit)
    return not friend
end

-- Blizzards Teile der Plakette (UnitFrame und weitere Kinder) unsichtbar halten. Blizzard setzt die
-- Sichtbarkeit im Kampf zurück (gemessen 23.11.: zweiter Name, Stufen-Kreis, zweiter Balken) → Hook auf
-- SetAlpha/Show hält sie bei 0, solange die Plakette uns gehört.
local hiddenParts = setmetatable({}, { __mode = "k" })   -- [Blizzard-Teil] = true, solange versteckt
local hookedParts = setmetatable({}, { __mode = "k" })

local function keepHidden(part)
    if hiddenParts[part] then pcall(part.SetAlpha, part, 0) end
end

local function hidePart(part)
    if not usable(part) then return end
    hiddenParts[part] = true
    pcall(part.SetAlpha, part, 0)
    if not hookedParts[part] then
        hookedParts[part] = true
        pcall(hooksecurefunc, part, "SetAlpha", function(self, a)
            if hiddenParts[self] and type(a) == "number" and not isSecret(a) and a > 0 then keepHidden(self) end
        end)
        pcall(hooksecurefunc, part, "Show", keepHidden)
        if part.HookScript then pcall(part.HookScript, part, "OnShow", keepHidden) end
    end
end

local function showPart(part)
    if not hiddenParts[part] then return end
    hiddenParts[part] = nil
    pcall(part.SetAlpha, part, 1)
end

local function setBlizzardHidden(plate, hidden)
    local ours = plates[plate]
    local parts = {}
    if plate.UnitFrame then parts[#parts + 1] = plate.UnitFrame end
    for _, child in ipairs({ plate:GetChildren() }) do
        if child ~= ours and child ~= plate.UnitFrame then parts[#parts + 1] = child end
    end
    for _, part in ipairs(parts) do
        if hidden then hidePart(part) else showPart(part) end
    end
end

function NP:Attach(unit)
    if not ns:ModuleEnabled(NP) then return end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or not usable(plate) then return end
    local f = plates[plate]
    if not wantsUnit(unit) then
        if f then self:Detach(unit, plate) end
        setBlizzardHidden(plate, false)
        return
    end
    f = f or create(plate)
    f.unit = unit
    byUnit[unit] = f
    self:Style(f)
    if opt().debuffs and not f.auras then
        f.auras = auraContainer(f)
        self:Style(f)
    end
    if f.auras then
        f.auras:Show()
        pcall(f.auras.SetUnit, f.auras, unit)
        pcall(f.auras.SetEnabled, f.auras, true)
    end
    f.events:UnregisterAllEvents()
    for _, e in ipairs(UNIT_EVENTS) do pcall(f.events.RegisterUnitEvent, f.events, e, unit) end
    if f.castbar then
        f.castbar:SetUnit(unit)
        f.castbar:ApplySettings()
        f.castbar:Refresh()
    end
    self:UpdateAll(f)
    f:Show()
    setBlizzardHidden(plate, true)
    -- Blizzard richtet seine Plakette evtl. erst nach uns ein → einen Frame später noch einmal ausblenden
    C_Timer.After(0, function() if f.unit == unit then setBlizzardHidden(plate, true) end end)
end

function NP:Detach(unit, plate)
    local f = byUnit[unit] or (plate and plates[plate])
    byUnit[unit] = nil
    if not f then return end
    f.unit = nil
    f.events:UnregisterAllEvents()
    if f.castbar then f.castbar:SetUnit(nil); f.castbar.bar:Hide() end
    if f.auras then pcall(f.auras.SetEnabled, f.auras, false) end
    f:Hide()
end

function NP:ForEachUnit(fn)
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    local ok, list = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(list) ~= "table" then return end
    for _, plate in ipairs(list) do
        local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if type(unit) == "string" and not isSecret(unit) then fn(unit, plate) end
    end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function NP:Init()
    if not self.ev then
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
                "RAID_TARGET_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "QUEST_LOG_UPDATE",
                "UNIT_QUEST_LOG_CHANGED", "QUEST_WATCH_UPDATE" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event, unit)
            if not ns:ModuleEnabled(NP) then return end
            if event == "NAME_PLATE_UNIT_ADDED" then
                NP:Attach(unit)
            elseif event == "NAME_PLATE_UNIT_REMOVED" then
                NP:Detach(unit)
            elseif event == "RAID_TARGET_UPDATE" then
                for _, f in pairs(byUnit) do NP:UpdateRaidIcon(f) end
            elseif event == "QUEST_LOG_UPDATE" or event == "UNIT_QUEST_LOG_CHANGED" or event == "QUEST_WATCH_UPDATE" then
                if not NP.questPending then
                    NP.questPending = true
                    C_Timer.After(0.5, function()
                        NP.questPending = false
                        for _, f in pairs(byUnit) do pcall(NP.UpdateQuest, NP, f) end
                    end)
                end
            else
                for _, f in pairs(byUnit) do
                    NP:UpdateHighlight(f)
                    setBlizzardHidden(f.plate, true)
                end
                if event == "PLAYER_REGEN_ENABLED" then
                    NP:ApplyStacking(); NP:ApplyDistance()
                    for _, pf in pairs(byUnit) do NP:ApplyBounds(pf) end
                end
            end
        end)
        self.ev = ev
    end
    self:ApplySettings()
end

function NP:Enable() self:Init() end

function NP:Disable()
    if savedNpCVars and not InCombatLockdown() then
        for name, v in pairs(savedNpCVars) do pcall(C_CVar.SetCVar, name, v) end
        savedNpCVars = nil
    end
    for unit, f in pairs(byUnit) do
        setBlizzardHidden(f.plate, false)
        self:Detach(unit)
    end
end

local function npCVar(name, value)
    if not (C_CVar and C_CVar.GetCVar) then return end
    local cur = C_CVar.GetCVar(name)
    if cur == nil then return end
    savedNpCVars = savedNpCVars or {}
    if savedNpCVars[name] == nil then savedNpCVars[name] = cur end
    if cur ~= tostring(value) then pcall(C_CVar.SetCVar, name, value) end
end

-- Plaketten stapeln statt überlappen (nameplateMotion 1) und Blizzards Plakettengröße an unsere anpassen, damit
-- das Stapeln mit unserer Höhe rechnet. Nur außerhalb des Kampfs (CVars/Größe sind dort gesperrt).
function NP:ApplyStacking()
    if InCombatLockdown() then return end
    local o = opt()
    if o.stacking and ns:ModuleEnabled(NP) then
        -- Midnight: Stapeln über die Bitmaske nameplateStackingTypes (Bit Enum.NamePlateStackType.Enemy), Abstand über
        -- unsere Stapel-Grenzen (ApplyBounds). Ältere Clients: nameplateMotion/nameplateOverlapV.
        local stackCVar = "nameplateStackingTypes"
        if C_CVar.GetCVar(stackCVar) ~= nil then
            local enemy = Enum and Enum.NamePlateStackType and Enum.NamePlateStackType.Enemy or 1
            local on = C_CVar.GetCVarBitfield and C_CVar.GetCVarBitfield(stackCVar, enemy)
            if not on and C_CVar.SetCVarBitfield then
                savedNpCVars = savedNpCVars or {}
                if savedNpCVars[stackCVar] == nil then savedNpCVars[stackCVar] = C_CVar.GetCVar(stackCVar) end
                local ok, err = pcall(C_CVar.SetCVarBitfield, stackCVar, enemy, true)
                if not ok then ns:LogError("nameplates.stacking", err) end
            end
            ns.global.status = ns.global.status or {}
            ns.global.status.nameplateStacking = C_CVar.GetCVar(stackCVar)
        else
            npCVar("nameplateMotion", "1")
            npCVar("nameplateOverlapV", tostring(o.overlapV or 1.1))
        end
    elseif savedNpCVars then
        for name, v in pairs(savedNpCVars) do pcall(C_CVar.SetCVar, name, v) end
        savedNpCVars = nil
    end
end

-- Sichtweite (CVar nameplateMaxDistance): 0 = Blizzard-Wert lassen. Das Spiel kürzt zu große Werte auf sein
-- Maximum → zurücklesen und als gemessenes Maximum merken (Einstellungsseite zeigt es an).
function NP:ApplyDistance()
    if InCombatLockdown() or not (C_CVar and C_CVar.GetCVar) then return end
    local want = tonumber(opt().maxDistance) or 0
    if want > 0 and ns:ModuleEnabled(NP) then
        npCVar("nameplateMaxDistance", tostring(want))
        local got = tonumber(C_CVar.GetCVar("nameplateMaxDistance"))
        ns.global.status = ns.global.status or {}
        if got and got < want then ns.global.status.nameplateMaxDistance = got end
        if got and got >= want and (ns.global.status.nameplateMaxDistance or 0) < got then
            ns.global.status.nameplateMaxDistance = nil   -- (noch) kein Limit getroffen
        end
    elseif savedNpCVars and savedNpCVars.nameplateMaxDistance then
        pcall(C_CVar.SetCVar, "nameplateMaxDistance", savedNpCVars.nameplateMaxDistance)
        savedNpCVars.nameplateMaxDistance = nil
    end
end

function NP:ApplySettings()
    if not self.ev then return end
    self:ApplyStacking()
    self:ApplyDistance()
    -- alle sichtbaren Plaketten neu anhängen (Größe, Debuffs, freundliche ein/aus)
    self:ForEachUnit(function(unit, plate)
        if plates[plate] and not wantsUnit(unit) then
            self:Detach(unit, plate)
            setBlizzardHidden(plate, false)
        else
            self:Attach(unit)
        end
    end)
end

function NP:OnAccentChanged()
    for _, f in pairs(byUnit) do self:UpdateHighlight(f) end
end
