-- ZyborcUI – Gruppenrahmen (du selbst + party1–4) mit Klick-Heilen.
--
-- Aufbau: ein sicherer Behälter (Sichtbarkeit per Zustandstreiber: in Gruppe ja, im Schlachtzug
-- nein) mit fünf festen SecureUnitButtons. Die Client-Einheiten party1–4 sind immer lückenlos
-- belegt, daher reicht eine feste Reihenfolge; jeder Knopf erscheint per RegisterUnitWatch.
-- Optik je Mitglied: Lebensbalken (Klassenfarbe/nach Leben/dunkel) mit eingehender Heilung und
-- Schilden, Name, Lebens-Text, Rolle, dünner Ressourcenbalken, Debuffs (AuraContainer), Ziel-
-- Hervorhebung und Reichweite (Abblenden). Geheime Werte gehen nur an Widgets.
-- Klicks: ns.ClickCast (Zauber/Anwählen/Menü/Makro je Maustaste + Modifikator).

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local safe = ns.safe

local G = ns:RegisterModule("Group", {}, "group")
local buttons = {}
local allButtons = {}   -- alle Knöpfe aus createButton (Gruppe, Schlachtzug, Fokus, Boss, Begleiter)
G.buttons = buttons

local UNITS = { "player", "party1", "party2", "party3", "party4" }
local PREVIEW = {
    { L["Du"], nil, 1.00, "DAMAGER" },
    { L["Tank"], "WARRIOR", 0.62, "TANK" },
    { L["Heiler"], "PRIEST", 0.88, "HEALER" },
    { L["Schurke"], "ROGUE", 0.34, "DAMAGER" },
    { L["Magier"], "MAGE", 0.00, "DAMAGER" },
}

local function opt() return ns.db.group end
-- Einstellungen eines Knopfs (Gruppe, Schlachtzug, Fokus/Boss teilen sich die Bausteine)
local function cfgOf(b) return b and b.cfg and b.cfg() or ns.db.group end
local function lib() return ns.UnitFrames and ns.UnitFrames.lib end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------

local ROLE_ATLAS = { TANK = "roleicon-tiny-tank", HEALER = "roleicon-tiny-healer", DAMAGER = "roleicon-tiny-dps" }

local function setRole(tex, role, o)
    local atlas = ROLE_ATLAS[role or ""]
    if not atlas or not (o or opt()).role then tex:Hide() return end
    if not pcall(tex.SetAtlas, tex, atlas) then
        tex:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
        if GetTexCoordsForRoleSmallCircle then tex:SetTexCoord(GetTexCoordsForRoleSmallCircle(role)) end
    end
    tex:Show()
end

-- Debuffs/Buffs als AuraContainer (Blizzard füllt die Symbole, auch im Kampf)
local function auraContainer(b)
    local o = cfgOf(b)
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, b.body, "CustomAuraContainerTemplate")
    if not ok or not c then return nil end
    local size = o.debuffSize
    c:SetSize(math.max(o.debuffMax, 1) * (size + 2), size)
    c:SetPoint("BOTTOMRIGHT", b.health, "BOTTOMRIGHT", -2, 2)
    c:SetFrameLevel(b.body:GetFrameLevel() + 6)
    pcall(c.SetUnit, c, b.unit)
    local function init(button)
        button:SetSize(size, size)
        local bg = button:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.8)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pcall(button.SetIcon, button, icon)
        W.Panel(button, { 0, 0, 0, 0 }, C.hostile)
        local okCd, cd = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
        if okCd and cd then
            cd:SetAllPoints(icon)
            if cd.SetDrawEdge then cd:SetDrawEdge(false) end
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            cd:SetReverse(true)
            pcall(button.SetDurationCooldown, button, cd)
        end
        local count = W.Text(button, "monoBold", 8, "OUTLINE", C.text)
        count:SetPoint("BOTTOMRIGHT", 1, 0)
        pcall(button.SetApplicationCount, button, count)
    end
    local filter = o.auraFilter or (o.dispelOnly and "HARMFUL|RAID" or "HARMFUL")
    local okA = pcall(c.AddAuraGroup, c, "debuffs", filter, {
        maxFrameCount = o.debuffMax,
        layout = { elementWidth = size, elementHeight = size, elementSpacing = 2, groupSpacing = 4, layoutIndex = 1 },
        initializeFrame = function(button) pcall(init, button) end,
    })
    if okA then pcall(c.SetAuraGroupEnabled, c, "debuffs", true) end
    pcall(c.SetEnabled, c, true)
    c.built = { size = size, max = o.debuffMax, filter = filter }
    return c
end

local function createButton(i, unit, parent, name, list, cfg, area)
    local b = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
    b.unit = unit
    b.index = i
    b.cfg = cfg
    b:SetAttribute("unit", unit)
    b:SetAttribute("*type1", "target")
    b:SetAttribute("*type2", "togglemenu")
    b:RegisterForClicks("AnyUp")
    b:HookScript("OnEnter", function(self)
        if not GameTooltip_SetDefaultAnchor then return end
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        if pcall(GameTooltip.SetUnit, GameTooltip, self.unit) then GameTooltip:Show() end
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- Alles Sichtbare in einem ungeschützten Kind: Abblenden (Reichweite) geht so auch im Kampf
    local body = CreateFrame("Frame", nil, b)
    body:SetAllPoints()
    b.body = body
    b.panel = W.Panel(body, C.bg, C.border)

    local hb = W.Bar(body, 20)
    hb.smooth = true
    hb:SetClipsChildren(true)
    b.health = hb
    local function predBar(color, anchor)
        local p = CreateFrame("StatusBar", nil, hb)
        p:SetStatusBarTexture(T.flat)
        p:GetStatusBarTexture():SetVertexColor(rgba(color))
        p:SetFrameLevel(hb:GetFrameLevel() + 1)
        p:SetPoint("TOPLEFT", anchor, "TOPRIGHT")
        p:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT")
        p:SetMinMaxValues(0, 1)
        p:SetValue(0)
        return p
    end
    b.healIn = predBar(C.healIn, hb:GetStatusBarTexture())
    b.absorb = predBar(C.absorb, b.healIn:GetStatusBarTexture())
    hb:HookScript("OnSizeChanged", function(_, w)
        b.healIn:SetWidth(w)
        b.absorb:SetWidth(w)
    end)

    local top = CreateFrame("Frame", nil, body)
    top:SetAllPoints()
    top:SetFrameLevel(hb:GetFrameLevel() + 4)
    b.name = W.Text(top, "bold", 11, nil, C.text)
    b.name:SetJustifyH("LEFT")
    b.hpText = W.Text(top, "monoBold", 10, nil, C.text)
    b.hpText:SetJustifyH("LEFT")
    b.status = W.Text(top, "bold", 11, nil, C.textDim)
    b.status:SetPoint("CENTER", hb, "CENTER", 0, 0)
    b.role = top:CreateTexture(nil, "OVERLAY")
    b.role:SetSize(12, 12)
    b.role:Hide()

    b.power = W.Bar(body, 4)
    b.power.smooth = true

    -- Ziel-Hervorhebung: Rand in Akzentfarbe
    b.targetGlow = CreateFrame("Frame", nil, body)
    b.targetGlow:SetPoint("TOPLEFT", -1, 1)
    b.targetGlow:SetPoint("BOTTOMRIGHT", 1, -1)
    b.targetGlow:SetFrameLevel(top:GetFrameLevel() + 1)
    W.Panel(b.targetGlow, { 0, 0, 0, 0 }, C.gold)
    b.targetGlow:Hide()

    -- Zielmarkierung mittig auf der Oberkante, Bereitschaftscheck mittig im Balken
    b.raidIcon = top:CreateTexture(nil, "OVERLAY", nil, 2)
    b.raidIcon:SetSize(14, 14)
    b.raidIcon:SetPoint("CENTER", b, "TOP", 0, 0)
    b.raidIcon:Hide()
    b.ready = top:CreateTexture(nil, "OVERLAY", nil, 3)
    b.ready:SetSize(18, 18)
    b.ready:SetPoint("CENTER", hb, "CENTER", 0, 0)
    b.ready:Hide()

    list[i] = b
    allButtons[#allButtons + 1] = b
    if ns.ClickCast then ns.ClickCast:Register(b, area or "group") end
    return b
end

-- Maße und Anordnung (nur außerhalb des Kampfs: geschützte Knöpfe)
function G:Layout()
    local o = opt()
    local h = self.header
    local vertical = o.layout ~= "horizontal"
    local first = o.showPlayer and 1 or 2
    local count = 0
    for i = 1, #UNITS do
        local b = buttons[i]
        b:SetSize(o.width, o.height)
        b:ClearAllPoints()
        if i >= first then
            local k = count
            count = count + 1
            if vertical then
                b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -k * (o.height + o.spacing))
            else
                b:SetPoint("TOPLEFT", h, "TOPLEFT", k * (o.width + o.spacing), 0)
            end
        else
            b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
        end
    end
    if vertical then
        h:SetSize(o.width, count * o.height + (count - 1) * o.spacing)
    else
        h:SetSize(count * o.width + (count - 1) * o.spacing, o.height)
    end
    h:SetScale((ns.db.scale or 1) * (o.scale or 1))
end

-- Innenaufbau (ungeschützt, auch im Kampf)
function G:Style(b)
    local o = cfgOf(b)
    local ph = o.powerHeight or 0
    b.health:ClearAllPoints()
    b.health:SetPoint("TOPLEFT", 1, -1)
    b.health:SetPoint("BOTTOMRIGHT", -1, 1 + (ph > 0 and (ph + 1) or 0))
    b.power:ClearAllPoints()
    b.power:SetPoint("BOTTOMLEFT", 1, 1)
    b.power:SetPoint("BOTTOMRIGHT", -1, 1)
    b.power:SetHeight(math.max(1, ph))
    b.power:SetShown(ph > 0)
    local w = b.health:GetWidth()
    if w and w > 0 then b.healIn:SetWidth(w); b.absorb:SetWidth(w) end
    b.healIn:SetShown(o.healPred)
    b.absorb:SetShown(o.absorbs)

    local size = o.fontSize or 11
    pcall(b.name.SetFont, b.name, T.font.bold, size, "")
    pcall(b.hpText.SetFont, b.hpText, T.font.monoBold, math.max(8, size - 1), "")
    b.role:ClearAllPoints()
    b.role:SetPoint("TOPLEFT", b.health, "TOPLEFT", 4, -4)
    b.name:ClearAllPoints()
    if o.role then
        b.name:SetPoint("TOPLEFT", b.role, "TOPRIGHT", 3, 1)
    else
        b.name:SetPoint("TOPLEFT", b.health, "TOPLEFT", 5, -3)
    end
    b.name:SetPoint("RIGHT", b.health, "RIGHT", -4, 0)
    b.hpText:ClearAllPoints()
    b.hpText:SetPoint("BOTTOMLEFT", b.health, "BOTTOMLEFT", 5, 3)
end

---------------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------------

local function readable(fn, ...)
    local v = safe(fn, ...)
    if isSecret(v) then return nil end
    return v
end

local function UpdateColor(b)
    local l = lib()
    local r, g, bl = l.unitColor(b.unit)
    local mode = cfgOf(b).healthColor
    if mode == "dark" then
        b.health:SetColor(rgba(l.DARK))
        b.name:SetTextColor(r, g, bl)
    else
        b.name:SetTextColor(rgba(C.text))
        if mode ~= "gradient" then b.health:SetColor(r, g, bl, 1) end
    end
end

local function UpdateHealth(b)
    local l = lib()
    local unit = b.unit
    local hp, max = safe(UnitHealth, unit), safe(UnitHealthMax, unit)
    if not W.SetBar(b.health, hp, max) then
        pcall(function()
            b.health:SetMinMaxValues(0, 1)
            b.health:SetValue(UnitHealthPercent(unit))
        end)
    end
    local o = cfgOf(b)
    if o.healthColor == "gradient" then
        local curve = l.healthColorCurve()
        local ok = curve and UnitHealthPercent and pcall(function()
            local col = UnitHealthPercent(unit, true, curve)
            b.health:GetStatusBarTexture():SetVertexColor(col:GetRGBA())
        end)
        if not ok then b.health:SetColor(l.unitColor(unit)) end
    end
    -- Status statt Zahl
    local status = (readable(UnitIsConnected, unit) == false and L["Offline"])
        or (readable(UnitIsGhost, unit) and L["Geist"])
        or (readable(UnitIsDeadOrGhost, unit) and L["Tot"])
    b.status:SetText(status or "")
    if status then
        b.hpText:SetText("")
    else
        local kinds = l.FORMATS[o.healthText or "percent"] or l.FORMATS.percent
        local parts = {}
        for i, k in ipairs(kinds) do
            parts[i] = l.partString(k, hp, max, UnitHealthPercent, { n = 2, unit, true }, UnitHealthMissing, { n = 2, unit, true })
        end
        l.setJoined(b.hpText, parts)
    end
    if not isSecret(max) and type(max) ~= "number" then max = 1 end
    l.setPred(b.healIn, UnitGetIncomingHeals, unit, max)
    l.setPred(b.absorb, UnitGetTotalAbsorbs, unit, max)
end

local function UpdatePower(b)
    if not b.power:IsShown() then return end
    local unit = b.unit
    b.power:SetColor(lib().powerColor(unit))
    W.SetBar(b.power, safe(UnitPower, unit), safe(UnitPowerMax, unit))
end

local function UpdateName(b)
    lib()
    local name = safe(UnitName, b.unit)
    if not pcall(b.name.SetText, b.name, name) then b.name:SetText("") end
    setRole(b.role, readable(UnitGroupRolesAssigned, b.unit), cfgOf(b))
end

local function UpdateTarget(b)
    b.targetGlow:SetShown(readable(UnitIsUnit, b.unit, "target") and true or false)
end

-- Reichweite: lesbar → Alpha direkt, geheim → Blizzard blendet über SetAlphaFromBoolean ab
-- SetAlphaFromBoolean: welche Skala nimmt Forever (0–1 oder 0–255)? Einmal außerhalb des Kampfs mit einem
-- lesbaren Wert messen (128 auf 0–1 würde zu 1 abgeschnitten, auf 0–255 ergibt es ~0,5).
local alphaScale
local function getAlphaScale()
    if alphaScale then return alphaScale end
    local t = CreateFrame("Frame")
    t:Hide()
    local ok = t.SetAlphaFromBoolean and pcall(t.SetAlphaFromBoolean, t, false, 255, 128)
    local a = ok and t:GetAlpha()
    if type(a) == "number" and a > 0.3 and a < 0.7 then alphaScale = 255 else alphaScale = 1 end
    return alphaScale
end

-- Ersatz, wenn UnitInRange nichts taugt: freundlicher Zauber der Klasse (Reichweite ~30–40 m)
local RANGE_SPELLS = { PALADIN = 19750, PRIEST = 2050, DRUID = 5185, SHAMAN = 331, MAGE = 1459, WARLOCK = 5697 }
local function spellRange(unit)
    local _, class = UnitClass("player")
    local id = RANGE_SPELLS[class or ""]
    if not (id and C_Spell and C_Spell.IsSpellInRange) then return nil end
    local ok, r = pcall(C_Spell.IsSpellInRange, id, unit)
    if ok then return r end
end

local rangeLog = {}
local function logRange(unit, how, v, checked)
    if rangeLog[unit] == how then return end
    rangeLog[unit] = how
    ns.global.status = ns.global.status or {}
    ns.global.status.range = ns.global.status.range or {}
    ns.global.status.range[unit] = string.format("%s %s inRange=%s checked=%s scale=%s", date("%H:%M:%S"), how,
        isSecret(v) and "GEHEIM" or tostring(v), isSecret(checked) and "GEHEIM" or tostring(checked), tostring(alphaScale))
end

-- Reichweite: lesbar → Alpha direkt, geheim → Blizzard blendet über SetAlphaFromBoolean ab
local function applyRangeBool(b, v, o)
    if isSecret(v) then
        local hi = getAlphaScale()
        if not pcall(b.body.SetAlphaFromBoolean, b.body, v, hi, o.rangeAlpha * hi) then b.body:SetAlpha(1) end
        return true
    end
    if type(v) == "boolean" then
        b.body:SetAlpha(v and 1 or o.rangeAlpha)
        return true
    end
    return false
end

local function UpdateRange(b)
    local o = cfgOf(b)
    if not o.range or b.unit == "player" or b.preview then b.body:SetAlpha(1) return end
    -- 1) Blizzards Gruppen-Reichweite (40 m)
    local ok, inRange, checked = pcall(UnitInRange, b.unit)
    if ok and (isSecret(inRange) or checked == true or isSecret(checked)) then
        logRange(b.unit, "UnitInRange", inRange, checked)
        if applyRangeBool(b, inRange, o) then return end
    end
    -- 2) Zauber-Reichweite der Klasse
    local r = spellRange(b.unit)
    if r ~= nil then
        logRange(b.unit, "Zauber", r, checked)
        if applyRangeBool(b, r, o) then return end
    end
    -- 3) außerhalb des Kampfs: Interaktions-Abstand (28 m)
    if not InCombatLockdown() and CheckInteractDistance then
        local okC, near = pcall(CheckInteractDistance, b.unit, 4)
        if okC and type(near) == "boolean" then
            logRange(b.unit, "Abstand", near, checked)
            b.body:SetAlpha(near and 1 or o.rangeAlpha)
            return
        end
    end
    logRange(b.unit, "unbekannt", inRange, checked)
    b.body:SetAlpha(1)
end

local function UpdateRaidIcon(b)
    if b.preview then return end
    if cfgOf(b).raidIcon ~= false and readable(UnitExists, b.unit) then W.SetRaidIcon(b.raidIcon, b.unit) else b.raidIcon:Hide() end
end

-- Bereitschaftscheck: Blizzards Symbole; nach dem Ende noch ein paar Sekunden stehen lassen
local READY_TEX = {
    ready = _G.READY_CHECK_READY_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-Ready",
    notready = _G.READY_CHECK_NOT_READY_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-NotReady",
    waiting = _G.READY_CHECK_WAITING_TEXTURE or "Interface\\RaidFrame\\ReadyCheck-Waiting",
}
local readyShown = false
local readyStatus = {}

local function UpdateReady(b)
    if b.preview or not readyShown or cfgOf(b).readyCheck == false then b.ready:Hide() return end
    local st = readable(GetReadyCheckStatus, b.unit)
    if st then readyStatus[b.unit] = st else st = readyStatus[b.unit] end
    local tex = st and READY_TEX[st]
    if tex then
        b.ready:SetTexture(tex)
        b.ready:Show()
    else
        b.ready:Hide()
    end
end

do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "RAID_TARGET_UPDATE", "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
            "GROUP_ROSTER_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local token = 0
    ev:SetScript("OnEvent", function(_, event)
        if event == "READY_CHECK" then
            readyShown = true
            wipe(readyStatus)
            token = token + 1
        elseif event == "READY_CHECK_FINISHED" then
            -- Unbeantwortete als "nicht bereit" stehen lassen, nach 8 Sekunden ausblenden
            for _, b in ipairs(allButtons) do
                if readyStatus[b.unit] == "waiting" then readyStatus[b.unit] = "notready" end
            end
            local mine = token
            C_Timer.After(8, function()
                if mine ~= token then return end
                readyShown = false
                for _, b in ipairs(allButtons) do UpdateReady(b) end
            end)
        end
        for _, b in ipairs(allButtons) do
            if event == "RAID_TARGET_UPDATE" or event == "GROUP_ROSTER_UPDATE" then UpdateRaidIcon(b) end
            if event ~= "RAID_TARGET_UPDATE" then UpdateReady(b) end
        end
    end)
end

local function UpdateAll(b)
    if b.preview then return end
    if not readable(UnitExists, b.unit) then return end
    UpdateName(b)
    UpdateColor(b)
    UpdateHealth(b)
    UpdatePower(b)
    UpdateTarget(b)
    UpdateRange(b)
    UpdateRaidIcon(b)
    UpdateReady(b)
end
G.UpdateAll = UpdateAll

local UNIT_EVENTS = {
    UNIT_HEALTH = UpdateHealth, UNIT_MAXHEALTH = UpdateHealth,
    UNIT_HEAL_PREDICTION = UpdateHealth, UNIT_ABSORB_AMOUNT_CHANGED = UpdateHealth,
    UNIT_POWER_FREQUENT = UpdatePower, UNIT_MAXPOWER = UpdatePower, UNIT_DISPLAYPOWER = UpdatePower,
    UNIT_NAME_UPDATE = UpdateName, UNIT_CONNECTION = UpdateAll, UNIT_FLAGS = UpdateHealth,
    UNIT_FACTION = UpdateColor,
}

local function hookEvents(b)
    local ev = CreateFrame("Frame")
    for name in pairs(UNIT_EVENTS) do pcall(ev.RegisterUnitEvent, ev, name, b.unit) end
    ev:SetScript("OnEvent", function(_, event)
        if b.preview or not ns:ModuleEnabled(G) then return end
        UNIT_EVENTS[event](b)
    end)
end

---------------------------------------------------------------------------
-- Sichtbarkeit, Vorschau, Blizzard-Rahmen
---------------------------------------------------------------------------

local function visibilityDriver()
    local o = opt()
    local raid = o.hideInRaid and "[group:raid] hide; " or ""
    return raid .. (o.showSolo and "show" or "[group] show; hide")
end

function G:ApplyVisibility()
    ns:AfterCombat("groupVis", function()
        local h = G.header
        if not h then return end
        UnregisterAttributeDriver(h, "state-visibility")
        if not ns:ModuleEnabled(G) then
            h:Hide()
        elseif G.previewOn then
            h:Show()
        else
            RegisterAttributeDriver(h, "state-visibility", visibilityDriver())
        end
        for i, b in ipairs(buttons) do
            local wanted = i > 1 or opt().showPlayer
            if G.previewOn and wanted then
                UnregisterUnitWatch(b)
                b:Show()
            elseif wanted and ns:ModuleEnabled(G) then
                RegisterUnitWatch(b)
            else
                UnregisterUnitWatch(b)
                b:Hide()
            end
        end
    end)
end

function G:SetPreview(on)
    on = on and true or false
    if InCombatLockdown() then return end
    self.previewOn = on
    for i, b in ipairs(buttons) do
        b.preview = on or nil
        if on then
            local d = PREVIEW[i]
            local name, class = d[1], d[2]
            if i == 1 then
                name = UnitName("player") or name
                local _, cf = UnitClass("player")
                class = cf
            end
            b.name:SetText(name)
            local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            local r, g, bl = cc and cc.r or 0.6, cc and cc.g or 0.6, cc and cc.b or 0.6
            if opt().healthColor == "dark" then
                b.health:SetColor(rgba(lib().DARK)); b.name:SetTextColor(r, g, bl)
            else
                b.health:SetColor(r, g, bl, 1); b.name:SetTextColor(rgba(C.text))
            end
            b.health:SetMinMaxValues(0, 1)
            b.health:SetValue(d[3])
            b.healIn:SetMinMaxValues(0, 1); b.healIn:SetValue(i == 4 and 0.18 or 0)
            b.absorb:SetMinMaxValues(0, 1); b.absorb:SetValue(i == 2 and 0.10 or 0)
            b.status:SetText(d[3] == 0 and L["Tot"] or "")
            local fmt = opt().healthText
            local pct = math.floor(d[3] * 100 + 0.5)
            local sample = { percent = pct .. "%", value = "12.4K", curmax = "12.4K / 18K", both = "12.4K  ·  " .. pct .. "%",
                curmaxpct = "12.4K / 18K  ·  " .. pct .. "%", deficit = d[3] < 1 and "-5.6K" or "", none = "" }
            b.hpText:SetText(d[3] == 0 and "" or (sample[fmt] or ""))
            b.power:SetMinMaxValues(0, 1); b.power:SetValue(0.7)
            b.power:SetColor(rgba(T.power.MANA))
            setRole(b.role, d[4], opt())
            b.targetGlow:SetShown(i == 3)
            b.body:SetAlpha(i == 5 and opt().rangeAlpha or 1)
        else
            UpdateAll(b)
        end
    end
    self:ApplyVisibility()
end

local BLIZZARD_PARTY = { "PartyFrame", "CompactPartyFrame", "PartyMemberFrame1", "PartyMemberFrame2", "PartyMemberFrame3",
    "PartyMemberFrame4" }

function G:ApplyBlizzard()
    ns:AfterCombat("groupBlizzard", function()
        local hideIt = opt().hideBlizzard and ns:ModuleEnabled(G)
        for _, n in ipairs(BLIZZARD_PARTY) do
            if hideIt then ns:HideBlizzardFrame(n) else ns:ShowBlizzardFrame(n) end
        end
    end)
end

-- Debuff-Container neu, wenn Größe/Anzahl/Filter sich geändert haben (außerhalb des Kampfs)
local function syncAuras(list, o, preview)
        local filter = o.auraFilter or (o.dispelOnly and "HARMFUL|RAID" or "HARMFUL")
        for _, b in ipairs(list) do
            local c = b.auras
            local stale = c and c.built and (c.built.size ~= o.debuffSize or c.built.max ~= o.debuffMax or c.built.filter ~= filter)
            if c and (stale or not o.debuffs) then
                pcall(c.SetEnabled, c, false)
                c:Hide()
                if stale then b.auras = nil end
            end
            if o.debuffs then
                if not b.auras then b.auras = auraContainer(b) end
                if b.auras then
                    b.auras:Show()
                    pcall(b.auras.SetEnabled, b.auras, true)
                    pcall(b.auras.SetEditModePreviewEnabled, b.auras, preview and true or false)
                end
            end
        end
end

function G:SyncAuras()
    ns:AfterCombat("groupAuras", function() syncAuras(buttons, opt(), G.previewOn) end)
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function G:Init()
    if InCombatLockdown() then
        ns:AfterCombat("groupInit", function() G:Init() end)
        return
    end
    if not self.header then
        local h = CreateFrame("Frame", "ZyborcUI_PartyHeader", UIParent, "SecureHandlerStateTemplate")
        h:SetFrameStrata("LOW")
        self.header = h
        for i = 1, #UNITS do
            local b = createButton(i, UNITS[i], h, "ZyborcUI_Party" .. i, buttons, opt, "group")
            hookEvents(b)
        end
        self:Layout()
        ns:RegisterMover(h, "party", { "TOPLEFT", "TOPLEFT", 24, -260 }, L["Gruppe"])

        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_ROLES_ASSIGNED",
                "PARTY_LEADER_CHANGED" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event)
            if not ns:ModuleEnabled(G) then return end
            if event == "PLAYER_TARGET_CHANGED" then
                for _, b in ipairs(buttons) do if not b.preview then UpdateTarget(b) end end
            else
                for _, b in ipairs(buttons) do UpdateAll(b) end
                if event == "GROUP_ROSTER_UPDATE" then G:ApplyBlizzard() end
            end
        end)
        -- Reichweite: fünfmal pro Sekunde
        local acc = 0
        h:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.2 then return end
            acc = 0
            for _, b in ipairs(buttons) do
                if b:IsVisible() then UpdateRange(b) end
            end
        end)
    end
    self:ApplySettings()
end

function G:Enable() self:Init() end

function G:Disable()
    self.previewOn = false
    for _, b in ipairs(buttons) do b.preview = nil end
    self:ApplyVisibility()
    self:ApplyBlizzard()
end

function G:ApplySettings()
    if not self.header then return end
    ns:AfterCombat("groupLayout", function() G:Layout() end)
    for _, b in ipairs(buttons) do
        self:Style(b)
        if b.preview then
            -- Vorschau mit neuen Einstellungen neu zeichnen
        else
            UpdateAll(b)
        end
    end
    if self.previewOn then self:SetPreview(true) end
    self:ApplyVisibility()
    self:ApplyBlizzard()
    self:SyncAuras()
end

function G:OnScaleChanged()
    ns:AfterCombat("groupLayout", function() G:Layout() end)
end

-- Entsperrt / Bearbeitungsmodus: Vorschau mit Beispiel-Mitgliedern
function G:OnLockChanged(locked)
    if self.manualPreview then return end
    self:SetPreview(not locked)
    self:SyncAuras()
end

-- Vorschau-Knopf im Einstellungsfenster
function G:TogglePreview()
    if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]) return end
    self.manualPreview = not self.previewOn
    self:SetPreview(not self.previewOn)
    self:SyncAuras()
end

-- Bausteine für Schlachtzug, Fokus und Boss (RaidFrames.lua, BossFrames.lua)
G.lib = {
    createButton = createButton, style = function(b) G:Style(b) end, updateAll = UpdateAll, updateTarget = UpdateTarget,
    updateRange = UpdateRange, updateHealth = UpdateHealth, updateName = UpdateName, updateColor = UpdateColor,
    updatePower = UpdatePower,
    hookEvents = hookEvents, syncAuras = syncAuras, setRole = setRole, PREVIEW = PREVIEW,
}
