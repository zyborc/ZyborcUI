-- ZyborcUI – Kampfleiste: Kampfzeit, Boss-Begegnung (Name, Zeit, Versuch, Bestzeit), Pull-Countdown
-- (eigener Knopf + Blizzards Countdown-Ereignis), Boss-Leben in Prozent und Boss-Zauberleiste.
--
-- Datenquellen ohne Kampflog (COMBAT_LOG_EVENT_UNFILTERED ist tabu): PLAYER_REGEN_*, ENCOUNTER_START/END,
-- START_PLAYER_COUNTDOWN bzw. START_TIMER, boss1 (Leben nur als geheimer Text an Widgets, Zauber über
-- ns.CastBar). Begegnungs-Statistik je Charakter in ns.global.encounters.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local safe = ns.safe

local CB = ns:RegisterModule("CombatBar", {}, "combat")

local function opt() return ns.db.combat end

local function fmtTime(sec)
    sec = math.max(0, sec or 0)
    if sec >= 3600 then
        return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, math.floor(sec % 60))
    end
    return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60))
end

local function encounterStore()
    ns.global.encounters = ns.global.encounters or {}
    return ns.global.encounters
end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------

function CB:Build()
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", "ZyborcUI_CombatBar", UIParent)
    f:SetFrameStrata("LOW")
    f:SetSize(260, 64)
    f.panel = W.Panel(f, C.bg, C.border)
    f.accent = W.Accent(f, "LEFT")
    f.accent:SetColor(rgba(C.textDim))

    -- Zeile 1: Zustand · Zeit · Begegnung
    f.state = W.Chip(f, "monoBold", 9, C.textDim, C.border)
    f.state:SetPoint("TOPLEFT", 10, -8)
    f.state:SetLabel(L["BEREIT"])
    f.timer = W.Text(f, "monoBold", 18, nil, C.text)
    f.timer:SetPoint("LEFT", f.state, "RIGHT", 8, 0)
    f.timer:SetText("0:00")
    -- Vergleich mit der Bestzeit (nur während einer Begegnung mit gespeicherter Bestzeit)
    f.pace = W.Text(f, "monoBold", 10, nil, C.textDim)
    f.pace:SetPoint("LEFT", f.timer, "RIGHT", 6, -1)
    f.boss = W.Text(f, "bold", 11, nil, C.gold)
    f.boss:SetPoint("TOPRIGHT", -10, -9)
    f.boss:SetJustifyH("RIGHT")
    f.bossHp = W.Text(f, "monoBold", 11, nil, C.text)
    f.bossHp:SetPoint("TOPRIGHT", f.boss, "BOTTOMRIGHT", 0, -2)
    f.bossHp:SetJustifyH("RIGHT")

    -- Zeile 2: Pull-Countdown (Balken) – teilt sich den Platz mit der Boss-Zauberleiste
    f.pull = W.Bar(f, 12, C.gold)
    f.pull:SetPoint("TOPLEFT", 10, -34)
    f.pull:SetPoint("TOPRIGHT", -10, -34)
    f.pull.text = W.Text(f.pull, "monoBold", 9, nil, C.castText)
    f.pull.text:SetShadowColor(0, 0, 0, 0)
    f.pull.text:SetPoint("CENTER")
    f.pull:Hide()

    if ns.CastBar then
        local cb = ns.CastBar.Create(f, "boss1", 14)
        cb.cfg = function()
            local o = opt()
            return { castbar = o.bossCast, castHeight = 14, castIcon = true, castTime = true }
        end
        cb.bar:ClearAllPoints()
        cb.bar:SetPoint("TOPLEFT", 10, -33)
        cb.bar:SetPoint("TOPRIGHT", -10, -33)
        pcall(cb.events.RegisterEvent, cb.events, "INSTANCE_ENCOUNTER_ENGAGE_UNIT")
        f.cast = cb
    end

    -- Zeile 3: Versuch · Bestzeit · letzter Kampf
    f.info = W.Text(f, "mono", 9, nil, C.textDim)
    f.info:SetPoint("BOTTOMLEFT", 10, 6)
    f.info:SetPoint("BOTTOMRIGHT", -54, 6)
    f.info:SetJustifyH("LEFT")

    -- Pull-Knopf (Blizzards Countdown für die Gruppe; Linksklick starten, Rechtsklick abbrechen)
    local pb = CreateFrame("Button", nil, f)
    pb:SetSize(40, 16)
    pb:SetPoint("BOTTOMRIGHT", -8, 4)
    pb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pb.panel = W.Panel(pb, C.bgLight, C.goldDim)
    pb.text = W.Text(pb, "monoBold", 9, nil, C.gold)
    pb.text:SetPoint("CENTER")
    pb:SetScript("OnClick", function(_, button) CB:Pull(button == "RightButton" and 0 or nil) end)
    pb:SetScript("OnEnter", function(self)
        self.panel:SetBorderColor(rgba(C.gold))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Pull-Countdown"], 1, 1, 1)
        GameTooltip:AddLine(string.format(L["Linksklick: %d Sekunden für die Gruppe. Rechtsklick: abbrechen. Auch /zyui pull 10"], opt().pullSeconds or 10), 0.8, 0.82, 0.88, true)
        GameTooltip:Show()
    end)
    pb:SetScript("OnLeave", function(self)
        self.panel:SetBorderColor(rgba(C.goldDim))
        GameTooltip:Hide()
    end)
    f.pullButton = pb

    f:SetScript("OnUpdate", function(_, elapsed) CB:OnUpdate(elapsed) end)
    self.frame = f
    ns:RegisterMover(f, "combat", { "TOPLEFT", "TOPLEFT", 24, -24 }, L["Kampfleiste"])
    return f
end

---------------------------------------------------------------------------
-- Zustand
---------------------------------------------------------------------------

CB.inCombat = false
CB.combatStart = nil
CB.lastDuration = nil
CB.lastEnded = nil
CB.encounter = nil     -- { id, name, start, difficulty }
CB.result = nil        -- { text, color, until }

function CB:SetState(label, color)
    local f = self.frame
    f.state:SetLabel(label)
    f.state.text:SetTextColor(rgba(color))
    f.state.panel:SetBorderColor(rgba(color, 0.6))
    f.accent:SetColor(color[1], color[2], color[3])
end

function CB:UpdateInfo()
    local f = self.frame
    local parts = {}
    local e = self.encounter or self.lastEncounter
    if e then
        local st = encounterStore()[e.id]
        if st then
            parts[#parts + 1] = string.format(L["Versuch %d"], (st.wipes or 0) + (st.kills or 0) + (self.encounter and 1 or 0))
            if st.best then parts[#parts + 1] = L["Bestzeit"] .. " " .. fmtTime(st.best) end
        end
    end
    if not self.inCombat and self.lastDuration then
        parts[#parts + 1] = L["Letzter Kampf"] .. " " .. fmtTime(self.lastDuration)
    end
    f.info:SetText(table.concat(parts, "  ·  "))
end

function CB:UpdateBossHealth()
    local f = self.frame
    if not (opt().bossHealth and self.encounter) then f.bossHp:SetText("") return end
    local l = ns.UnitFrames and ns.UnitFrames.lib
    if not l or not safe(UnitExists, "boss1") then f.bossHp:SetText("") return end
    local hp, max = safe(UnitHealth, "boss1"), safe(UnitHealthMax, "boss1")
    local str = l.partString("percent", hp, max, UnitHealthPercent, { n = 2, "boss1", true })
    l.setText(f.bossHp, str)
end

function CB:Visible()
    local o = opt()
    if not ns:ModuleEnabled(CB) then return false end
    if not ns:Locked() then return true end
    if o.show == "always" then return true end
    if self.inCombat or self.encounter or self.pullEnd then return true end
    if self.lastEnded and GetTime() - self.lastEnded < (o.linger or 8) then return true end
    if o.show == "instance" then
        local inInstance = IsInInstance and select(1, IsInInstance())
        if inInstance then return true end
    end
    return false
end

function CB:Refresh()
    local f = self.frame
    if not f then return end
    local show = self:Visible()
    f:SetShown(show)
    if not show then return end
    local o = opt()
    f.pullButton:SetShown(o.pullButton)
    f.pullButton.text:SetText(L["Pull"] .. " " .. (o.pullSeconds or 10))
    if self.inCombat then
        self:SetState(L["KAMPF"], C.combat)
    elseif self.result and GetTime() < self.result.untilT then
        self:SetState(self.result.text, self.result.color)
    else
        self:SetState(L["BEREIT"], C.textDim)
        if not self.lastDuration then f.timer:SetText("0:00") end
    end
    local bossText = self.encounter and self.encounter.name
        or (self.lastEncounter and ("|cff8f9bb3" .. self.lastEncounter.name .. "|r"))
        or (not ns:Locked() and ("|cff8f9bb3" .. L["Beispiel-Boss"] .. "|r")) or ""
    f.boss:SetText(bossText)
    self:UpdateBossHealth()
    self:UpdateInfo()
end

local acc = 0
function CB:OnUpdate(elapsed)
    acc = acc + elapsed
    if acc < 0.1 then return end
    acc = 0
    local f = self.frame
    local now = GetTime()
    if self.inCombat and self.combatStart then
        local since = self.encounter and self.encounter.start or self.combatStart
        f.timer:SetText(fmtTime(now - since))
    end
    -- −0:12 = noch so viel Zeit bis zur Bestzeit (grün), +0:07 = schon langsamer (rot)
    local st = self.encounter and opt().pace ~= false and encounterStore()[self.encounter.id]
    if st and st.best then
        local d = (now - self.encounter.start) - st.best
        local col = d < 0 and C.friendly or C.hostile
        f.pace:SetText((d < 0 and "−" or "+") .. fmtTime(math.abs(d)))
        f.pace:SetTextColor(col[1], col[2], col[3])
        f.pace:Show()
    else
        f.pace:Hide()
    end
    -- Pull-Countdown
    if self.pullEnd then
        local rest = self.pullEnd - now
        if rest <= 0 then
            self.pullEnd = nil
            f.pull:Hide()
            if f.cast then f.cast.bar:SetAlpha(1) end
        else
            f.pull:Show()
            f.pull:SetMinMaxValues(0, self.pullTotal or 10)
            f.pull:SetValue(rest)
            f.pull.text:SetFormattedText("%s  %.1f", L["PULL"], rest)
        end
    end
    -- Boss-Leben ~ 4× pro Sekunde
    self.hpAcc = (self.hpAcc or 0) + 0.1
    if self.hpAcc >= 0.25 then
        self.hpAcc = 0
        if self.encounter then self:UpdateBossHealth() end
        -- nach Ablauf der Nachlaufzeit ausblenden
        if not self.inCombat and self.lastEnded and f:IsShown() and not self:Visible() then f:Hide() end
    end
end

---------------------------------------------------------------------------
-- Pull
---------------------------------------------------------------------------

function CB:Pull(seconds)
    seconds = seconds or opt().pullSeconds or 10
    if C_PartyInfo and C_PartyInfo.DoCountdown then
        local ok = pcall(C_PartyInfo.DoCountdown, seconds)
        if ok then return end
    end
    -- ohne Gruppen-Countdown: nur bei uns anzeigen
    self:StartPull(seconds, seconds)
end

function CB:StartPull(rest, total)
    if not rest or rest <= 0 then
        self.pullEnd = nil
        if self.frame then self.frame.pull:Hide() end
        self:Refresh()
        return
    end
    self.pullEnd = GetTime() + rest
    self.pullTotal = total or rest
    self:Refresh()
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------

function CB:OnEvent(event, ...)
    if event == "PLAYER_REGEN_DISABLED" then
        self.inCombat = true
        self.combatStart = GetTime()
        self.result = nil
    elseif event == "PLAYER_REGEN_ENABLED" then
        if self.inCombat and self.combatStart then
            self.lastDuration = GetTime() - self.combatStart
            self.frame.timer:SetText(fmtTime(self.lastDuration))
        end
        self.inCombat = false
        self.lastEnded = GetTime()
    elseif event == "ENCOUNTER_START" then
        local id, name, difficulty = ...
        if isSecret(id) or isSecret(name) then id, name = 0, L["Boss"] end
        self.encounter = { id = id or 0, name = name or L["Boss"], start = GetTime(), difficulty = difficulty }
        self.result = nil
        if self.frame.cast then self.frame.cast:Refresh() end
    elseif event == "ENCOUNTER_END" then
        local id, name, _, _, success = ...
        local e = self.encounter
        if e then
            local dur = GetTime() - e.start
            local store = encounterStore()
            local st = store[e.id] or { name = e.name, kills = 0, wipes = 0 }
            store[e.id] = st
            st.name = e.name
            local won = success == 1 or success == true
            if isSecret(success) then won = false end
            if won then
                st.kills = (st.kills or 0) + 1
                if not st.best or dur < st.best then st.best = dur end
                self.result = { text = L["SIEG"], color = C.friendly, untilT = GetTime() + (opt().linger or 8) }
            else
                st.wipes = (st.wipes or 0) + 1
                self.result = { text = L["WIPE"], color = C.hostile, untilT = GetTime() + (opt().linger or 8) }
            end
            self.frame.timer:SetText(fmtTime(dur))
            self.lastEncounter = e
        end
        self.encounter = nil
        self.lastEnded = GetTime()
    elseif event == "START_PLAYER_COUNTDOWN" then
        local _, rest, total = ...
        if not isSecret(rest) then self:StartPull(rest, total) end
    elseif event == "START_TIMER" then
        local kind, rest, total = ...
        -- Typ 3 = Spieler-Countdown (Pull)
        if kind == 3 and not isSecret(rest) then self:StartPull(rest, total) end
    elseif event == "CANCEL_PLAYER_COUNTDOWN" or event == "STOP_TIMER_OF_TYPE" then
        self:StartPull(0)
    end
    self:Refresh()
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function CB:Init()
    self:Build()
    if not self.ev then
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ENCOUNTER_START", "ENCOUNTER_END",
                "START_PLAYER_COUNTDOWN", "CANCEL_PLAYER_COUNTDOWN", "START_TIMER", "STOP_TIMER_OF_TYPE",
                "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event, ...)
            if not ns:ModuleEnabled(CB) then return end
            local ok, err = pcall(CB.OnEvent, CB, event, ...)
            if not ok then geterrorhandler()(err) end
        end)
        self.ev = ev
        self.inCombat = InCombatLockdown() and true or false
        if self.inCombat then self.combatStart = GetTime() end
    end
    self:ApplySettings()
end

function CB:Enable() self:Init() end
function CB:Disable() if self.frame then self.frame:Hide() end end

function CB:ApplySettings()
    local f = self.frame
    if not f then return end
    local o = opt()
    f:SetWidth(o.width or 260)
    f:SetScale((ns.db.scale or 1) * (o.scale or 1))
    if f.cast then f.cast:ApplySettings() end
    self:Refresh()
end

function CB:OnScaleChanged() self:ApplySettings() end

-- Entsperrt: Leiste zeigen (zum Verschieben), mit Beispielwerten falls leer
function CB:OnLockChanged()
    if self.frame then self:Refresh() end
end

---------------------------------------------------------------------------
-- Flugleiste: Ziel und Restzeit beim Fliegen (Nutzerwunsch 26.11.). Blizzard verrät die Flugdauer nicht →
-- jede Strecke wird beim ersten Flug gemessen (ns.global.flights["Start → Ziel"]), ab dann Restzeit + Balken.
---------------------------------------------------------------------------

local FB = ns:RegisterModule("FlightBar", {}, "flight")

local function fopt() return ns.db.flight end

local function currentNode()
    if not (NumTaxiNodes and TaxiNodeGetType and TaxiNodeName) then return nil end
    for i = 1, NumTaxiNodes() do
        local ok, t = pcall(TaxiNodeGetType, i)
        if ok and t == "CURRENT" then return TaxiNodeName(i) end
    end
end

-- Flugpunkt-Nummern (Taxi-Node-IDs) über die moderne Karten-API: Start = Zustand "Current", Ziel = Platz des Klicks
local function taxiNodes()
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes) then return nil end
    local mapID = GetTaxiMapID and GetTaxiMapID()
    if not mapID then return nil end
    local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
    if ok and type(nodes) == "table" then return nodes end
end

local function nodeIDs(slot)
    local nodes = taxiNodes()
    if not nodes then return nil, nil end
    local cur = Enum and Enum.FlightPathState and Enum.FlightPathState.Current
    local from, to
    for _, n in ipairs(nodes) do
        if n.slotIndex == slot then to = n.nodeID end
        if (cur and n.state == cur) or n.state == 0 and not cur then from = n.nodeID end
    end
    return from, to
end

-- Flugzeit aus InFlights Tabelle (FlightData.lua, MIT) – Fraktion, dann Start → Ziel
local function knownFromData(fromID, toID)
    local db = ns.FlightData
    if not (db and fromID and toID) then return nil end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    for _, f in ipairs({ faction, faction == "Horde" and "Alliance" or "Horde" }) do
        local t = f and db[f] and db[f][fromID] and db[f][fromID][toID]
        if t then return t end
    end
end

local function shortName(n)
    if type(n) ~= "string" then return "?" end
    return (n:gsub(",.*$", ""))
end

function FB:Build()
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", "ZyborcUI_FlightBar", UIParent)
    f:SetFrameStrata("LOW")
    f:SetSize(300, 34)
    f.panel = W.Panel(f, C.bg, C.border)
    local line = f:CreateTexture(nil, "BORDER", nil, 3)
    ns.AccentPaint(line, "SetColorTexture")
    line:SetPoint("TOPLEFT", 1, -1)
    line:SetPoint("TOPRIGHT", -1, -1)
    line:SetHeight(2)
    f.dest = W.Text(f, "bold", 12, nil, C.text)
    f.dest:SetPoint("TOPLEFT", 10, -7)
    f.dest:SetPoint("RIGHT", -60, 0)
    f.dest:SetJustifyH("LEFT")
    f.time = W.Text(f, "monoBold", 12, nil, C.gold)
    f.time:SetPoint("TOPRIGHT", -10, -7)
    f.bar = W.Bar(f, 5, C.gold)
    f.bar:SetPoint("BOTTOMLEFT", 8, 6)
    f.bar:SetPoint("BOTTOMRIGHT", -8, 6)
    ns.AccentPaint(f.bar:GetStatusBarTexture(), "SetVertexColor")
    f:Hide()
    f:SetScript("OnUpdate", function(_, elapsed) FB:OnUpdate(elapsed) end)
    ns:RegisterMover(f, "flight", { "TOP", "TOP", 0, -60 }, L["Flug"])
    self.frame = f
    return f
end

-- "→ Ziel" plus Ankunftszeit (Uhrzeit), sobald die Flugdauer bekannt ist
function FB:DestText()
    local f = self.frame
    local txt = "→ " .. shortName(self.to)
    if self.known and fopt().eta ~= false then
        local fmt = (ns.db.infobar and ns.db.infobar.clock24 == false) and "%I:%M %p" or "%H:%M"
        txt = txt .. "  |cff8f9bb3" .. string.format(L["an %s"], date(fmt, time() + math.max(0, self.known - (GetTime() - self.start)))) .. "|r"
    end
    f.dest:SetText(txt)
end

function FB:Start(from, to, fromID, toID)
    if not ns:ModuleEnabled(FB) or not fopt().enabled then return end
    local f = self:Build()
    self.from, self.to = from, to
    self.start = GetTime()
    self.aborted = false
    self.key = (from and to) and (shortName(from) .. " → " .. shortName(to)) or nil
    -- eigene Messung zuerst (Forever kann abweichen), sonst InFlights Tabelle
    self.known = (self.key and ns.global.flights and ns.global.flights[self.key]) or knownFromData(fromID, toID)
    self:DestText()
    f:SetScale((ns.db.scale or 1) * (fopt().scale or 1))
    f:Show()
end

function FB:Stop(completed)
    local f = self.frame
    if f then f:Hide() end
    if completed and self.key and self.start and not self.aborted then
        local dur = GetTime() - self.start
        if dur > 5 then
            ns.global.flights = ns.global.flights or {}
            ns.global.flights[self.key] = math.floor(dur + 0.5)
        end
    end
    self.start, self.key, self.known, self.pending = nil, nil, nil, nil
end

local acc = 0
function FB:OnUpdate(elapsed)
    acc = acc + elapsed
    if acc < 0.2 then return end
    acc = 0
    local f = self.frame
    if not self.start then f:Hide() return end
    local okT, onTaxi = pcall(UnitOnTaxi, "player")
    if okT and onTaxi == false and GetTime() - self.start > 2 then
        self:Stop(true)
        return
    end
    local t = GetTime() - self.start
    if self.known then
        local rest = math.max(0, self.known - t)
        f.bar:SetMinMaxValues(0, self.known)
        f.bar:SetValue(math.min(t, self.known))
        f.time:SetFormattedText("%d:%02d", math.floor(rest / 60), math.floor(rest % 60))
    else
        f.bar:SetMinMaxValues(0, 1)
        f.bar:SetValue((t % 4) / 4)
        f.time:SetFormattedText("%d:%02d", math.floor(t / 60), math.floor(t % 60))
    end
end

function FB:Init()
    if self.hooked then return end
    self.hooked = true
    if type(TakeTaxiNode) == "function" then
        hooksecurefunc("TakeTaxiNode", function(index)
            local okN, to = pcall(TaxiNodeName, index)
            local from = currentNode()
            local fromID, toID = nodeIDs(index)
            FB.pending = { from = from, to = okN and to or nil, fromID = fromID, toID = toID, at = GetTime() }
        end)
    end
    if type(TaxiRequestEarlyLanding) == "function" then
        hooksecurefunc("TaxiRequestEarlyLanding", function() FB.aborted = true end)
    end
    -- Abflug erkennen: nach dem Klick wartet der Client ein paar Momente, bis UnitOnTaxi wahr wird
    local watch = CreateFrame("Frame")
    local wacc = 0
    watch:SetScript("OnUpdate", function(_, elapsed)
        wacc = wacc + elapsed
        if wacc < 0.25 then return end
        wacc = 0
        local p = FB.pending
        if p and not FB.start then
            local ok, onTaxi = pcall(UnitOnTaxi, "player")
            if ok and onTaxi == true then
                FB.pending = nil
                FB:Start(p.from, p.to, p.fromID, p.toID)
            elseif GetTime() - p.at > 8 then
                FB.pending = nil
            end
        end
    end)
end

function FB:Disable() self:Stop(false) end
function FB:ApplySettings()
    if self.frame and self.start then self.frame:SetScale((ns.db.scale or 1) * (fopt().scale or 1)) end
end

-- Entsperrt: Leiste zum Verschieben zeigen
function FB:OnLockChanged(locked)
    local f = self:Build()
    if not locked then
        f.dest:SetText("→ " .. L["Beispiel-Ziel"])
        f.time:SetText("1:23")
        f.bar:SetMinMaxValues(0, 1)
        f.bar:SetValue(0.4)
        f:Show()
    elseif not self.start then
        f:Hide()
    end
end
