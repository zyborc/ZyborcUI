-- ZyborcUI – Fokus-, Boss- und Begleiter-Rahmen (focus, boss1–5, pet): kompakte Rahmen aus den Gruppen-Bausteinen
-- mit eigener Zauberleiste (Gold = unterbrechbar, grau = nicht) und den eigenen Debuffs am Gegner.
-- Boss-Knöpfe nehmen keine Heil-Belegungen (Klick = anwählen, Rechtsklick = Menü).
-- Begleiter: hängt am Eigenrahmen, solange in ns.db.pos.pet kein eigener Platz steht (Wegziehen per /zyui unlock löst
-- ihn, „Wieder anhängen“ löscht den Platz). Jäger: Zufriedenheit als farbiges Kästchen (GetPetHappiness, falls lesbar).

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L
local rgba = ns.rgba

local B = ns:RegisterModule("Boss", {}, "boss")
B.focusButtons, B.bossButtons, B.petButtons = {}, {}, {}

local function fopt() return ns.db.focus end
local function bopt() return ns.db.boss end
local function popt() return ns.db.pet end
local function lib() return ns.Group and ns.Group.lib end

local BLIZZARD = { "FocusFrame", "FocusFrameToT", "BossTargetFrameContainer", "Boss1TargetFrame", "Boss2TargetFrame",
    "Boss3TargetFrame", "Boss4TargetFrame", "Boss5TargetFrame" }

local function addCastbar(b, cfg)
    if not ns.CastBar then return end
    local cb = ns.CastBar.Create(b.body, b.unit, cfg().castHeight or 14)
    cb.cfg = cfg
    cb.bar:ClearAllPoints()
    cb.bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -3)
    cb.bar:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -3)
    b.castbar = cb
end

---------------------------------------------------------------------------
-- Begleiter
---------------------------------------------------------------------------

-- Platz ohne Eigenrahmen (Modul „Eigen-/Zielrahmen“ aus): links unter dem Standardplatz des Eigenrahmens
local PET_DEFAULT = { "BOTTOM", "BOTTOM", -280, 170 }
-- Andocken: eigener Punkt, Punkt am Eigenrahmen, Richtung x/y für den Abstand
local ATTACH = {
    below = { "TOPLEFT", "BOTTOMLEFT", 0, -1 },
    above = { "BOTTOMLEFT", "TOPLEFT", 0, 1 },
    left = { "TOPRIGHT", "TOPLEFT", -1, 0 },
}
local HAPPY = { [1] = C.hostile, [2] = C.neutral, [3] = C.friendly }

local function playerFrame()
    local UF = ns.UnitFrames
    return UF and UF.frames and UF.frames.Player
end

-- Hängt der Begleiter gerade am Eigenrahmen? (kein eigener Platz gespeichert und Eigenrahmen vorhanden)
function B:PetAttached()
    return ns.db.pos.pet == nil and playerFrame() ~= nil
end

-- Blendet ZyborcUI Blizzards PetFrame aus? (UnitFrames.lua lässt ihn dann in Ruhe)
function B:PetHidesBlizzard()
    local o = popt()
    return ns:ModuleEnabled(B) and o.enabled and o.hideBlizzard and true or false
end

function B:AnchorPet()
    local h = self.petHeader
    if not h or InCombatLockdown() then return end
    if self:PetAttached() then
        local a = ATTACH[popt().attach] or ATTACH.below
        local gap = popt().attachGap or 6
        h:ClearAllPoints()
        h:SetPoint(a[1], playerFrame(), a[2], a[3] * gap, a[4] * gap)
    elseif self.petMover then
        self.petMover:BaseApply()
    end
end

-- Vom Eigenrahmen lösen: aktuellen Platz (absolut) als eigenen Platz speichern
function B:DetachPet()
    local h = self.petHeader
    local okL, l = pcall(h.GetLeft, h)
    local okT, t = pcall(h.GetTop, h)
    local plain = ns.CK and ns.CK.plainNumber or function(v) return type(v) == "number" and v or 0 end
    l, t = okL and plain(l) or 0, okT and plain(t) or 0
    if l > 0 and t > 0 then
        ns.db.pos.pet = { "TOPLEFT", "BOTTOMLEFT", math.floor(l + 0.5), math.floor(t + 0.5) }
    else
        ns.db.pos.pet = { PET_DEFAULT[1], PET_DEFAULT[2], PET_DEFAULT[3], PET_DEFAULT[4] }
    end
end

function B:ReattachPet()
    if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]) return end
    ns.db.pos.pet = nil
    self:AnchorPet()
    if self.petMover then self.petMover:ShowCoords() end
end

-- Mover des Begleiters: angedockt folgt er dem Eigenrahmen; Ziehen oder Pfeiltasten lösen ihn
local function wrapPetMover(m)
    m.BaseApply, m.BaseSave, m.BaseNudge, m.BaseCoords = m.Apply, m.Save, m.Nudge, m.ShowCoords
    function m:Apply()
        if B:PetAttached() then B:AnchorPet() else self:BaseApply() end
    end
    function m:Save()
        if ns.db.pos.pet == nil then
            B:DetachPet()
            self:BaseApply()
            self:ShowCoords()
        else
            self:BaseSave()
        end
    end
    function m:Nudge(dx, dy)
        if ns.db.pos.pet == nil then B:DetachPet() end
        self:BaseNudge(dx, dy)
    end
    function m:ShowCoords()
        if B:PetAttached() and self.coords then self.coords:SetText(L["am Eigenrahmen"]) else self:BaseCoords() end
    end
    m:Apply()
    m:ShowCoords()
end

local function updateHappiness(b)
    local dot = b.happy
    if not dot then return end
    local h
    if popt().happiness then
        if b.preview then
            h = 3
        elseif GetPetHappiness then
            local ok, v = pcall(GetPetHappiness)
            if ok and not ns.isSecret(v) and type(v) == "number" then h = v end
        end
    end
    -- Warnung, wenn der Begleiter unglücklich wird (einmal je Wechsel, nicht in der Vorschau)
    if not b.preview then
        if h == 1 and B.lastHappy and B.lastHappy > 1 and popt().unhappyWarn ~= false then
            ns:Print(L["Dein Begleiter ist unglücklich – füttern!"])
            if SOUNDKIT and SOUNDKIT.RAID_WARNING then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
            if UIErrorsFrame and UIErrorsFrame.AddMessage then
                pcall(UIErrorsFrame.AddMessage, UIErrorsFrame, L["Dein Begleiter ist unglücklich – füttern!"], 1, 0.35, 0.35)
            end
        end
        B.lastHappy = h
    end
    local col = h and HAPPY[h]
    if col then
        dot.fill:SetColorTexture(rgba(col))
        dot:Show()
    else
        dot:Hide()
    end
    -- Name endet vor dem Kästchen
    b.name:SetPoint("RIGHT", b.health, "RIGHT", col and -16 or -4, 0)
end

local function createPetDot(b)
    local dot = CreateFrame("Frame", nil, b.body)
    dot:SetSize(8, 8)
    dot:SetFrameLevel(b.body:GetFrameLevel() + 8)
    local edge = dot:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(0, 0, 0, 0.9)
    local fill = dot:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    dot.fill = fill
    dot:Hide()
    b.happy = dot
end

local function stylePet(b)
    b.happy:ClearAllPoints()
    b.happy:SetPoint("TOPRIGHT", b.health, "TOPRIGHT", -4, -4)
    updateHappiness(b)
end

local PET_EVENTS = {
    UNIT_HEALTH = "updateHealth", UNIT_MAXHEALTH = "updateHealth", UNIT_HEAL_PREDICTION = "updateHealth",
    UNIT_ABSORB_AMOUNT_CHANGED = "updateHealth", UNIT_FLAGS = "updateHealth",
    UNIT_POWER_FREQUENT = "updatePower", UNIT_MAXPOWER = "updatePower", UNIT_DISPLAYPOWER = "updatePower",
    UNIT_NAME_UPDATE = "updateName", UNIT_FACTION = "updateColor",
}

local function hookPetEvents(b)
    local l = lib()
    local ev = CreateFrame("Frame")
    for name in pairs(PET_EVENTS) do pcall(ev.RegisterUnitEvent, ev, name, b.unit) end
    -- Zufriedenheit (Classic): eigenes Ereignis bzw. Ressourcen-Typ HAPPINESS
    pcall(ev.RegisterUnitEvent, ev, "UNIT_HAPPINESS", b.unit)
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_UPDATE", b.unit)
    ev:SetScript("OnEvent", function(_, event)
        if b.preview or not ns:ModuleEnabled(B) then return end
        local fn = PET_EVENTS[event] and l[PET_EVENTS[event]]
        if fn then fn(b) else updateHappiness(b) end
    end)
end

function B:LayoutBoss()
    local o = bopt()
    local h = self.bossHeader
    local step = o.height + o.spacing
    for i, b in ipairs(self.bossButtons) do
        b:SetSize(o.width, o.height)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -(i - 1) * step)
    end
    h:SetSize(o.width, 5 * o.height + 4 * o.spacing)
    h:SetScale((ns.db.scale or 1) * (o.scale or 1))
    local f = fopt()
    local fb = self.focusButtons[1]
    fb:SetSize(f.width, f.height)
    fb:ClearAllPoints()
    fb:SetPoint("TOPLEFT", self.focusHeader, "TOPLEFT", 0, 0)
    self.focusHeader:SetSize(f.width, f.height)
    self.focusHeader:SetScale((ns.db.scale or 1) * (f.scale or 1))
    local p = popt()
    local pb = self.petButtons[1]
    pb:SetSize(p.width, p.height)
    pb:ClearAllPoints()
    pb:SetPoint("TOPLEFT", self.petHeader, "TOPLEFT", 0, 0)
    self.petHeader:SetSize(p.width, p.height)
    self.petHeader:SetScale((ns.db.scale or 1) * (p.scale or 1))
    self:AnchorPet()
end

function B:ApplyVisibility()
    ns:AfterCombat("bossVis", function()
        local on = ns:ModuleEnabled(B)
        local fon = on and fopt().enabled
        local bon = on and bopt().enabled
        local pon = on and popt().enabled
        for _, b in ipairs(B.focusButtons) do
            if fon and B.previewOn then UnregisterUnitWatch(b); b:Show()
            elseif fon then RegisterUnitWatch(b)
            else UnregisterUnitWatch(b); b:Hide() end
        end
        for i, b in ipairs(B.bossButtons) do
            if bon and B.previewOn and i <= 3 then UnregisterUnitWatch(b); b:Show()
            elseif bon and not B.previewOn then RegisterUnitWatch(b)
            else UnregisterUnitWatch(b); b:Hide() end
        end
        for _, b in ipairs(B.petButtons) do
            if pon and B.previewOn then UnregisterUnitWatch(b); b:Show()
            elseif pon then RegisterUnitWatch(b)
            else UnregisterUnitWatch(b); b:Hide() end
        end
    end)
end

local function previewButton(b, cfg, name, class, hp)
    local l = lib()
    local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    b.preview = true
    b.name:SetText(name)
    if cc then b.health:SetColor(cc.r, cc.g, cc.b, 1) else b.health:SetColor(rgba(C.hostile)) end
    b.name:SetTextColor(rgba(C.text))
    b.health:SetMinMaxValues(0, 1)
    b.health:SetValue(hp)
    b.healIn:SetValue(0)
    b.absorb:SetValue(0)
    b.status:SetText("")
    b.hpText:SetText(math.floor(hp * 100) .. "%")
    b.power:SetMinMaxValues(0, 1); b.power:SetValue(0.8); b.power:SetColor(rgba(T.power.MANA))
    l.setRole(b.role, nil, cfg())
    b.targetGlow:Hide()
    b.body:SetAlpha(1)
    if b.castbar and cfg().castbar then b.castbar:SetPreview(true) end
end

function B:SetPreview(on)
    if InCombatLockdown() then return end
    on = on and true or false
    self.previewOn = on
    local l = lib()
    if on then
        previewButton(self.focusButtons[1], fopt, L["Fokus"], "MAGE", 0.72)
        for i = 1, 3 do previewButton(self.bossButtons[i], bopt, L["Boss"] .. " " .. i, nil, 1 - i * 0.18) end
        local pb = self.petButtons[1]
        previewButton(pb, popt, L["Begleiter"], nil, 0.85)
        pb.health:SetColor(rgba(C.friendly))
        updateHappiness(pb)
    else
        for _, b in ipairs(self.focusButtons) do
            b.preview = nil
            if b.castbar then b.castbar:SetPreview(false) end
            l.updateAll(b)
        end
        for _, b in ipairs(self.bossButtons) do
            b.preview = nil
            if b.castbar then b.castbar:SetPreview(false) end
            l.updateAll(b)
        end
        for _, b in ipairs(self.petButtons) do
            b.preview = nil
            if b.castbar then b.castbar:SetPreview(false) end
            l.updateAll(b)
            updateHappiness(b)
        end
    end
    self:ApplyVisibility()
    self:SyncAuras()
end

function B:TogglePreview()
    if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]) return end
    self.manualPreview = not self.previewOn
    self:SetPreview(not self.previewOn)
end

function B:OnLockChanged(locked)
    if self.manualPreview then return end
    self:SetPreview(not locked)
end

function B:ApplyBlizzard()
    ns:AfterCombat("bossBlizzard", function()
        local on = ns:ModuleEnabled(B)
        for _, n in ipairs(BLIZZARD) do
            local isFocus = n:find("^Focus")
            local cfg = isFocus and fopt() or bopt()
            if on and cfg.enabled and cfg.hideBlizzard then ns:HideBlizzardFrame(n) else ns:ShowBlizzardFrame(n) end
        end
        if B:PetHidesBlizzard() then
            ns:HideBlizzardFrame("PetFrame")
        else
            ns:ShowBlizzardFrame("PetFrame")
            -- PetFrame hängt sonst evtl. am ausgeblendeten Blizzard-Eigenrahmen
            if ns.UnitFrames and ns.UnitFrames.ApplyBlizzard then ns.UnitFrames:ApplyBlizzard() end
        end
    end)
end

function B:SyncAuras()
    ns:AfterCombat("bossAuras", function()
        local l = lib()
        if not l then return end
        l.syncAuras(B.focusButtons, fopt(), B.previewOn)
        l.syncAuras(B.bossButtons, bopt(), B.previewOn)
        l.syncAuras(B.petButtons, popt(), B.previewOn)
    end)
end

local function refreshCast(b)
    if b.castbar then
        b.castbar:ApplySettings()
        if not b.preview then b.castbar:Refresh() end
    end
end

function B:Init()
    if InCombatLockdown() then
        ns:AfterCombat("bossInit", function() B:Init() end)
        return
    end
    local l = lib()
    if not l then return end
    if not self.bossHeader then
        local fh = CreateFrame("Frame", "ZyborcUI_FocusHeader", UIParent)
        fh:SetFrameStrata("LOW")
        self.focusHeader = fh
        local fb = l.createButton(1, "focus", fh, "ZyborcUI_Focus", self.focusButtons, fopt, "unitframes")
        l.hookEvents(fb)
        addCastbar(fb, fopt)
        ns:RegisterMover(fh, "focus", { "BOTTOM", "BOTTOM", -420, 330 }, L["Fokus"])

        local bh = CreateFrame("Frame", "ZyborcUI_BossHeader", UIParent)
        bh:SetFrameStrata("LOW")
        self.bossHeader = bh
        for i = 1, 5 do
            local b = l.createButton(i, "boss" .. i, bh, "ZyborcUI_Boss" .. i, self.bossButtons, bopt, "enemy")
            l.hookEvents(b)
            addCastbar(b, bopt)
        end
        ns:RegisterMover(bh, "boss", { "RIGHT", "RIGHT", -260, 120 }, L["Boss"])

        local ph = CreateFrame("Frame", "ZyborcUI_PetHeader", UIParent)
        ph:SetFrameStrata("LOW")
        self.petHeader = ph
        local pb = l.createButton(1, "pet", ph, "ZyborcUI_Pet", self.petButtons, popt, "unitframes")
        createPetDot(pb)
        hookPetEvents(pb)
        addCastbar(pb, popt)
        self.petMover = ns:RegisterMover(ph, "pet", PET_DEFAULT, L["Begleiter"])
        wrapPetMover(self.petMover)

        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_FOCUS_CHANGED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_TARGET_CHANGED",
                "PLAYER_ENTERING_WORLD", "UNIT_TARGETABLE_CHANGED", "UNIT_PET" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event, unit)
            if not ns:ModuleEnabled(B) or B.previewOn then return end
            if event == "PLAYER_TARGET_CHANGED" then
                for _, b in ipairs(B.focusButtons) do l.updateTarget(b) end
                for _, b in ipairs(B.bossButtons) do l.updateTarget(b) end
                for _, b in ipairs(B.petButtons) do l.updateTarget(b) end
                return
            end
            if event == "UNIT_PET" and unit ~= "player" then return end
            for _, b in ipairs(B.petButtons) do l.updateAll(b); refreshCast(b); updateHappiness(b) end
            if event == "UNIT_PET" then return end
            for _, b in ipairs(B.focusButtons) do l.updateAll(b); refreshCast(b) end
            for _, b in ipairs(B.bossButtons) do l.updateAll(b); refreshCast(b) end
        end)
    end
    self:ApplySettings()
end

function B:Enable() self:Init() end

function B:Disable()
    self.previewOn = false
    self:ApplyVisibility()
    self:ApplyBlizzard()
end

function B:ApplySettings()
    if not self.bossHeader then return end
    local l = lib()
    ns:AfterCombat("bossLayout", function() B:LayoutBoss() end)
    for _, b in ipairs(self.focusButtons) do
        l.style(b)
        refreshCast(b)
        if not b.preview then l.updateAll(b) end
    end
    for _, b in ipairs(self.bossButtons) do
        l.style(b)
        refreshCast(b)
        if not b.preview then l.updateAll(b) end
    end
    for _, b in ipairs(self.petButtons) do
        l.style(b)
        stylePet(b)
        refreshCast(b)
        if not b.preview then l.updateAll(b) end
    end
    if self.previewOn then self:SetPreview(true) end
    self:ApplyVisibility()
    self:ApplyBlizzard()
    self:SyncAuras()
end

function B:OnScaleChanged()
    ns:AfterCombat("bossLayout", function() B:LayoutBoss() end)
end
