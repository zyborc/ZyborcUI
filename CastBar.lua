-- ZyborcUI – Zauberleiste (im Zielrahmen: "Boss-Zauberleiste" aus dem Entwurf).
--
-- Zauberzeiten von Gegnern können im Kampf geheim sein. Drei Wege, von gut nach notdürftig:
--   "lua"   – Start/Ende lesbar: wir rechnen selbst (Balken + Restzeit).
--   "timer" – Midnight-Dauerobjekt (UnitCastingDuration) direkt an den Balken (SetTimerDuration).
--   "ms"    – geheime Start/Ende-Werte als Min/Max, jede Frame GetTime() als Wert.
-- "Nicht unterbrechbar" färbt über SetVertexColorFromBoolean, falls der Wert geheim ist.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local isSecret = ns.isSecret
local rgba = ns.rgba

local CastBar = {}
CastBar.__index = CastBar
ns.CastBar = CastBar

local EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
}

local colCast, colLocked

function CastBar.Create(parent, unit, height)
    local self = setmetatable({ unit = unit }, CastBar)
    colCast = colCast or CreateColor(rgba(C.cast))
    colLocked = colLocked or CreateColor(rgba(C.castLocked))

    local bar = W.Bar(parent, height, C.cast)
    bar:SetFrameLevel(parent:GetFrameLevel() + 5)
    bar:Hide()
    self.bar = bar

    self.icon = bar:CreateTexture(nil, "OVERLAY")
    self.icon:SetSize(height - 4, height - 4)
    self.icon:SetPoint("LEFT", 2, 0)
    self.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Schloss-Symbol für "nicht unterbrechbar" (Client-Textur)
    self.shield = bar:CreateTexture(nil, "OVERLAY", nil, 2)
    self.shield:SetSize(height + 2, height + 2)
    self.shield:SetPoint("CENTER", self.icon, "CENTER")
    self.shield:SetTexture("Interface\\CastingBar\\UI-CastingBar-Small-Shield")
    self.shield:SetAlpha(0)

    self.name = W.Text(bar, "monoBold", 10, nil, C.castText)
    self.name:SetShadowColor(0, 0, 0, 0)
    self.name:SetPoint("LEFT", self.icon, "RIGHT", 6, 0)
    self.name:SetJustifyH("LEFT")

    self.time = W.Text(bar, "monoBold", 10, nil, C.castText)
    self.time:SetShadowColor(0, 0, 0, 0)
    self.time:SetPoint("RIGHT", -6, 0)
    self.time:SetJustifyH("RIGHT")
    self.name:SetPoint("RIGHT", self.time, "LEFT", -6, 0)

    local ev = CreateFrame("Frame")
    for _, e in ipairs(EVENTS) do ev:RegisterUnitEvent(e, unit) end
    if unit == "target" then ev:RegisterEvent("PLAYER_TARGET_CHANGED") end
    if unit == "focus" then ev:RegisterEvent("PLAYER_FOCUS_CHANGED") end
    if unit:find("^boss") then pcall(ev.RegisterEvent, ev, "INSTANCE_ENCOUNTER_ENGAGE_UNIT") end
    ev:SetScript("OnEvent", function(_, event) self:OnEvent(event) end)
    self.events = ev

    bar:SetScript("OnUpdate", function(_, elapsed) self:OnUpdate(elapsed) end)
    return self
end

-- Einheit wechseln (Namensplaketten werden für wechselnde Gegner wiederverwendet)
function CastBar:SetUnit(unit)
    if unit == self.unit then return end
    self.unit = unit
    local ev = self.events
    ev:UnregisterAllEvents()
    if not unit then return end
    for _, e in ipairs(EVENTS) do ev:RegisterUnitEvent(e, unit) end
end

function CastBar:OnEvent(event)
    if self.preview then return end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
        self:Start(false)
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        self:Start(true)
    elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
        self:SetLocked(false)
    elseif event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        self:SetLocked(true)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        self:Interrupted()
    elseif event == "PLAYER_TARGET_CHANGED" then
        self:Refresh()
    else
        -- STOP/FAILED/CHANNEL_STOP: nur ausblenden, wenn nicht schon ein neuer Zauber läuft
        if not self:Start(false, true) and not self:Start(true, true) then self:Stop() end
    end
end

-- Läuft gerade etwas? (z. B. nach Zielwechsel)
function CastBar:Refresh()
    if self.preview then return end
    if not self:Start(false, true) and not self:Start(true, true) then self:Stop() end
end

local function has(v)
    return isSecret(v) or v ~= nil
end

-- Liest den laufenden Zauber und richtet die Leiste ein. quiet = nicht ausblenden, wenn nichts läuft.
function CastBar:Start(isChannel, quiet)
    local cfg = self.cfg and self.cfg() or (ns.db and ns.db.frames and ns.db.frames.target)
    if cfg and cfg.castbar == false then
        self.bar:Hide()
        return false
    end
    local fn = isChannel and UnitChannelInfo or UnitCastingInfo
    if type(fn) ~= "function" then return false end
    local ok, name, _, texture, startMS, endMS, _, a7, a8 = pcall(fn, self.unit)
    if not ok or not has(name) then
        if not quiet then self:Stop() end
        return false
    end
    -- kein "a and b or c": das prüft b (kann geheim sein) als Wahrheitswert
    local notInterruptible
    if isChannel then notInterruptible = a7 else notInterruptible = a8 end
    local bar = self.bar
    self.isChannel = isChannel
    self.mode = nil
    self.timeFailed = false
    self.fadeOut = nil

    W.SetAnyText(self.name, name)
    if not pcall(self.icon.SetTexture, self.icon, texture) then self.icon:SetTexture(nil) end

    -- 1) Dauerobjekt an den Balken (Client animiert, auch mit geheimen Zeiten)
    local durFn = isChannel and UnitChannelDuration or UnitCastingDuration
    local okD, obj = false, nil
    if type(durFn) == "function" then okD, obj = pcall(durFn, self.unit) end
    if okD and has(obj) and not isSecret(obj) and self:SetTimer(obj, isChannel) then
        self.mode = "timer"
        self.duration = obj
    elseif not isSecret(startMS) and not isSecret(endMS) and type(startMS) == "number" and type(endMS) == "number" then
        -- 2) Zeiten lesbar: selbst rechnen
        self:SetStatic(0)
        self.startT, self.endT = startMS / 1000, endMS / 1000
        bar:SetMinMaxValues(0, math.max(0.001, self.endT - self.startT))
        self.mode = "lua"
    elseif pcall(bar.SetMinMaxValues, bar, startMS, endMS) then
        -- 3) geheime Zeiten als Min/Max, Wert = jetzt
        self:SetStatic(0)
        pcall(bar.SetMinMaxValues, bar, startMS, endMS)
        self.mode = "ms"
    end
    if not self.mode then
        if not quiet then self:Stop() end
        return false
    end
    self:SetLocked(notInterruptible)
    self.time:SetText("")
    bar:SetAlpha(1)
    bar:Show()
    self:OnUpdate(0)
    return true
end

-- Einstellungen (Zielrahmen): Symbol und Restzeit ein/aus, ganze Leiste aus
function CastBar:ApplySettings()
    local c = self.cfg and self.cfg() or (ns.db and ns.db.frames and ns.db.frames.target)
    if not c then return end
    local showIcon = c.castIcon ~= false
    local showTime = c.castTime ~= false
    self.icon:SetShown(showIcon)
    if not showIcon then self.shield:SetAlpha(0) end
    self.time:SetShown(showTime)
    self.name:ClearAllPoints()
    if showIcon then
        self.name:SetPoint("LEFT", self.icon, "RIGHT", 6, 0)
    else
        self.name:SetPoint("LEFT", self.bar, "LEFT", 6, 0)
    end
    if showTime then
        self.name:SetPoint("RIGHT", self.time, "LEFT", -6, 0)
    else
        self.name:SetPoint("RIGHT", self.bar, "RIGHT", -6, 0)
    end
    -- Höhe (live): Symbol und Schild wachsen mit
    local h = c.castHeight or 18
    self.bar:SetHeight(h)
    if self.bar.shine then self.bar.shine:SetHeight(math.max(1, math.floor(h * 0.45))) end
    self.icon:SetSize(h - 4, h - 4)
    self.shield:SetSize(h + 2, h + 2)
    local fs = math.max(8, math.min(14, math.floor(h * 0.55)))
    pcall(self.name.SetFont, self.name, T.font.monoBold, fs, "")
    pcall(self.time.SetFont, self.time, T.font.monoBold, fs, "")
    if c.castbar == false and not self.preview then self.bar:Hide() end
end

-- Farbe/Schild je nach "nicht unterbrechbar" (darf geheim sein).
function CastBar:SetLocked(locked)
    local tex = self.bar:GetStatusBarTexture()
    if isSecret(locked) then
        if not (tex.SetVertexColorFromBoolean and pcall(tex.SetVertexColorFromBoolean, tex, locked, colLocked, colCast)) then
            tex:SetVertexColor(rgba(C.cast))
        end
        if not (self.shield.SetAlphaFromBoolean and pcall(self.shield.SetAlphaFromBoolean, self.shield, locked)) then
            self.shield:SetAlpha(0)
        end
    else
        tex:SetVertexColor(rgba(locked and C.castLocked or C.cast))
        self.shield:SetAlpha(locked and 1 or 0)
    end
    if not self.icon:IsShown() then self.shield:SetAlpha(0) end
end

function CastBar:OnUpdate(elapsed)
    local bar = self.bar
    if self.fadeOut then
        self.fadeOut = self.fadeOut - elapsed
        if self.fadeOut <= 0 then
            self.fadeOut = nil
            bar:Hide()
        else
            bar:SetAlpha(math.min(1, self.fadeOut / 0.3))
        end
        return
    end
    local now = GetTime()
    if self.mode == "lua" then
        local remaining = self.endT - now
        if remaining <= 0 then
            if self.isChannel then self:Stop() return end
            remaining = 0
        end
        bar:SetValue(self.isChannel and remaining or (now - self.startT))
        self.time:SetFormattedText("%.1fs", remaining)
    elseif self.mode == "ms" then
        pcall(bar.SetValue, bar, now * 1000)
    elseif self.mode == "timer" and not self.timeFailed then
        -- Restzeit aus dem Dauerobjekt (kann geheim sein -> nur an SetFormattedText)
        self.throttle = (self.throttle or 0) - elapsed
        if self.throttle <= 0 then
            self.throttle = 0.1
            local d = self.duration
            local ok = d and d.GetRemainingDuration and pcall(function()
                local rem = d:GetRemainingDuration()
                if not isSecret(rem) and rem < 0 then rem = 0 end
                self.time:SetFormattedText("%.1fs", rem)
            end)
            if not ok then self.timeFailed = true; self.time:SetText("") end
        end
    end
end

local TIMER_DIR = Enum and Enum.StatusBarTimerDirection
local IMMEDIATE = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or 0

-- Dauerobjekt an den Balken geben (Kanalisieren läuft rückwärts).
function CastBar:SetTimer(obj, reverse)
    local bar = self.bar
    if not bar.SetTimerDuration then return false end
    local dir = TIMER_DIR and (reverse and TIMER_DIR.RemainingTime or TIMER_DIR.ElapsedTime) or (reverse and 1 or 0)
    if pcall(bar.SetTimerDuration, bar, obj, IMMEDIATE, dir) or pcall(bar.SetTimerDuration, bar, obj) then
        self.timerActive = true
        return true
    end
    return false
end

-- Balken fest stellen. Es gibt kein ClearTimerDuration: ein laufender Client-Timer wird
-- durch eine längst abgelaufene Dauer ersetzt, damit er nicht weiterläuft.
function CastBar:SetStatic(value)
    local bar = self.bar
    if self.timerActive then
        self.timerActive = false
        if C_DurationUtil and C_DurationUtil.CreateDuration then
            pcall(function()
                local d = C_DurationUtil.CreateDuration()
                d:SetTimeFromStart(GetTime() - 1000, 1000)
                bar:SetTimerDuration(d, IMMEDIATE, TIMER_DIR and TIMER_DIR.ElapsedTime or 0)
            end)
        end
    end
    pcall(bar.SetMinMaxValues, bar, 0, 1)
    pcall(bar.SetValue, bar, value)
end

function CastBar:Interrupted()
    self.mode = nil
    self.duration = nil
    local bar = self.bar
    self:SetStatic(1)
    bar:GetStatusBarTexture():SetVertexColor(rgba(C.hostile))
    self.shield:SetAlpha(0)
    self.name:SetText(L["Unterbrochen"])
    self.time:SetText("")
    self.fadeOut = 0.8
end

function CastBar:Stop()
    self.mode = nil
    self.duration = nil
    if self.bar:IsShown() and not self.fadeOut then self.fadeOut = 0.3 end
end

-- Vorschau im entsperrten Zustand: ein Beispielzauber, der alle 2,5 s neu beginnt
function CastBar:PreviewLoop(token)
    if not self.preview or token ~= self.previewToken then return end
    local okD, d = pcall(function()
        local dur = C_DurationUtil.CreateDuration()
        dur:SetTimeFromStart(GetTime(), 2.5)
        return dur
    end)
    if okD and d and self:SetTimer(d, false) then
        self.duration = d
        self.mode = "timer"
        self.timeFailed = false
    else
        self:SetStatic(0.62)
        self.time:SetText("1.4s")
    end
    C_Timer.After(3, function() self:PreviewLoop(token) end)
end

function CastBar:SetPreview(on)
    local bar = self.bar
    if on then
        if self.preview then return end
        self.preview = true
        self.fadeOut = nil
        self:SetLocked(false)
        self.icon:SetTexture("Interface\\Icons\\Spell_Arcane_Arcane04")
        self.name:SetText(L["Arkaner Kataklysmus"])
        bar:SetAlpha(1)
        bar:Show()
        self.previewToken = (self.previewToken or 0) + 1
        self:PreviewLoop(self.previewToken)
    else
        self.preview = nil
        self.mode = nil
        self.duration = nil
        bar:Hide()
        self:Refresh()
    end
end
