-- ZyborcUI – Fokus- und Boss-Rahmen (focus, boss1–5): kompakte Rahmen aus den Gruppen-Bausteinen
-- mit eigener Zauberleiste (Gold = unterbrechbar, grau = nicht) und den eigenen Debuffs am Gegner.
-- Boss-Knöpfe nehmen keine Heil-Belegungen (Klick = anwählen, Rechtsklick = Menü).

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L
local rgba = ns.rgba

local B = ns:RegisterModule("Boss", {}, "boss")
B.focusButtons, B.bossButtons = {}, {}

local function fopt() return ns.db.focus end
local function bopt() return ns.db.boss end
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
end

function B:ApplyVisibility()
    ns:AfterCombat("bossVis", function()
        local on = ns:ModuleEnabled(B)
        local fon = on and fopt().enabled
        local bon = on and bopt().enabled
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
    end)
end

function B:SyncAuras()
    ns:AfterCombat("bossAuras", function()
        local l = lib()
        if not l then return end
        l.syncAuras(B.focusButtons, fopt(), B.previewOn)
        l.syncAuras(B.bossButtons, bopt(), B.previewOn)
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

        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_FOCUS_CHANGED", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_TARGET_CHANGED",
                "PLAYER_ENTERING_WORLD", "UNIT_TARGETABLE_CHANGED" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event)
            if not ns:ModuleEnabled(B) or B.previewOn then return end
            if event == "PLAYER_TARGET_CHANGED" then
                for _, b in ipairs(B.focusButtons) do l.updateTarget(b) end
                for _, b in ipairs(B.bossButtons) do l.updateTarget(b) end
                return
            end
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
    if self.previewOn then self:SetPreview(true) end
    self:ApplyVisibility()
    self:ApplyBlizzard()
    self:SyncAuras()
end

function B:OnScaleChanged()
    ns:AfterCombat("bossLayout", function() B:LayoutBoss() end)
end
