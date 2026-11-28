-- ZyborcUI – Buffs/Debuffs über Eigen- und Zielrahmen.
--
-- Auren sind im Kampf für Addons geheim (Abfragen werfen Fehler). Blizzards AuraContainer
-- ("CustomAuraContainerTemplate") zeigt sie trotzdem an: Das Spiel füllt Symbol, Restzeit und
-- Stapel selbst, Lua erfährt nichts. Wir legen nur Gruppen (Filter + Anzahl) an und gestalten
-- die Knöpfe in initializeFrame – danach sind die Knöpfe für Addons gesperrt.
-- Gleiches Prinzip wie die Echo-Anzeige von ForeverRotation (dort im Kampf bestätigt).

local _, ns = ...
local T = ns.Theme
local C = T.color
local S = T.size
local W = ns.W
local rgba = ns.rgba

local Auras = ns:RegisterModule("Auras", {}, "auras")
local containers = {}

-- Gruppen je Rahmen: Schlüssel, Filter, max. Anzahl (Einstellung), Rand (gold = eigene Debuffs).
-- Größe/Anzahl kommen aus ns.db.auras. Ändert sich Größe oder Rand, bauen wir die Container
-- neu (außerhalb des Kampfs) – Knöpfe lassen sich nach dem Anlegen nicht mehr umgestalten.
local GROUPS = {
    player = {
        sizeKey = "playerSize",
        { key = "debuffs", filter = "HARMFUL", maxKey = "playerDebuffMax", border = C.hostile },
        { key = "buffs", filter = "HELPFUL", maxKey = "playerBuffMax", border = C.border },
    },
    target = {
        sizeKey = "targetSize",
        { key = "mine", filter = "HARMFUL|PLAYER", maxKey = "targetMineMax", border = C.gold, own = true },
        { key = "other", filter = "HARMFUL|!PLAYER", maxKey = "targetOtherMax", border = C.border },
        { key = "buffs", filter = "HELPFUL", maxKey = "targetBuffMax", border = C.friendly },
    },
}

local function sortDebuff()
    local m = AuraContainerSortMethod
    return m and (m.UnitFrameDebuff or m.Default)
end

-- Knopf gestalten. Jeder Aufruf einzeln geschützt: fehlt eine Methode, bleibt der Rest.
local function initButton(button, size, border, status)
    local function try(what, fn, ...)
        if type(fn) ~= "function" then status[what] = "fehlt"; return end
        local ok, err = pcall(fn, ...)
        if not ok then status[what] = tostring(err):sub(1, 100) end
    end
    button:SetSize(size, size)

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(rgba(C.barBg))

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    try("SetIcon", button.SetIcon, button, icon)

    W.Panel(button, { 0, 0, 0, 0 }, border)

    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, button, "CooldownFrameTemplate")
    if okCd and cd then
        cd:SetAllPoints(icon)
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        cd:SetReverse(true)
        try("SetDurationCooldown", button.SetDurationCooldown, button, cd)
    end

    local dur = W.Text(button, "mono", 8, "OUTLINE", C.textDim)
    dur:SetPoint("TOP", button, "BOTTOM", 0, -1)
    try("SetDurationText", button.SetDurationText, button, dur)

    local count = W.Text(button, "monoBold", 9, "OUTLINE", C.text)
    count:SetPoint("BOTTOMRIGHT", 1, 0)
    try("SetApplicationCount", button.SetApplicationCount, button, count)
end

local function createContainer(unitFrame, unit, def)
    local status = {}
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, unitFrame, "CustomAuraContainerTemplate")
    if not ok or not c then
        ns.auraStatus = { failed = "AuraContainer: " .. tostring(c) }
        return nil
    end
    local a = ns.db.auras
    local size = a[def.sizeKey] or 22
    local width = math.max(60, unitFrame:GetWidth() - (unit == "target" and 130 or 0))
    c:SetSize(width, size + 12)
    c:SetPoint("BOTTOMLEFT", unitFrame, "TOPLEFT", 0, 6)
    pcall(c.SetUnit, c, unit)
    for i, g in ipairs(def) do
        local function add(filter, candidateFilters)
            return pcall(c.AddAuraGroup, c, g.key, filter, {
                maxFrameCount = a[g.maxKey] or 6,
                candidateFilters = candidateFilters,
                sortMethod = g.filter:find("HARMFUL") and sortDebuff() or nil,
                layout = { elementWidth = size, elementHeight = size + 10, elementSpacing = 4, groupSpacing = 10, layoutIndex = i },
                initializeFrame = function(button)
                    local border = (g.own and not a.highlightOwn) and C.border or g.border
                    local okI, errI = pcall(initButton, button, size, border, status)
                    if not okI then status["init " .. g.key] = tostring(errI):sub(1, 100) end
                end,
            })
        end
        local okA, err = add(g.filter)
        if not okA and g.filter:find("!PLAYER", 1, true) then
            -- Ersatz, falls "!" im Filter nicht erlaubt ist: fremde Debuffs über candidateFilters
            status["Filter " .. g.filter] = tostring(err):sub(1, 100)
            okA, err = add("HARMFUL", { isFromPlayerOrPlayerPet = false })
        end
        if okA then
            pcall(c.SetAuraGroupEnabled, c, g.key, true)
        else
            status["AddAuraGroup " .. g.key] = tostring(err):sub(1, 100)
        end
    end
    pcall(c.SetEnabled, c, true)
    c.status = status
    c.builtSize = size
    c.builtOwn = a.highlightOwn and true or false
    c.builtWidth = unitFrame:GetWidth()
    return c
end

-- Container (neu) anlegen. Alte bleiben unsichtbar und abgeschaltet liegen (lassen sich nicht löschen).
function Auras:Rebuild()
    local frames = ns.UnitFrames and ns.UnitFrames.frames
    if not frames then return end
    for unit, def in pairs(GROUPS) do
        local f = frames[unit == "player" and "Player" or "Target"]
        local old = containers[unit]
        if old then
            pcall(old.SetEnabled, old, false)
            old:Hide()
        end
        if f then containers[unit] = createContainer(f, unit, def) end
    end
end

-- Muss neu gebaut werden? (Größe, Akzent-Rand oder Rahmenbreite geändert)
local function needsRebuild()
    local a = ns.db.auras
    for unit, c in pairs(containers) do
        local f = c:GetParent()
        if c.builtSize ~= (a[GROUPS[unit].sizeKey] or 22) or c.builtOwn ~= (a.highlightOwn and true or false)
            or (f and math.abs((c.builtWidth or 0) - f:GetWidth()) > 0.5) then
            return true
        end
    end
    return false
end

function Auras:Disable()
    for _, c in pairs(containers) do
        pcall(c.SetEnabled, c, false)
        c:Hide()
    end
end

function Auras:Enable()
    if not next(containers) then self:Rebuild() end
    self:ApplySettings()
end

function Auras:Init()
    local frames = ns.UnitFrames and ns.UnitFrames.frames
    if not frames then return end
    if not next(containers) then self:Rebuild() end
    if self.hooked then self:ApplySettings(); return end
    self.hooked = true
    -- Zielwechsel: Container neu befüllen (falls er das nicht selbst tut)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("PLAYER_LOGOUT")
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGOUT" then
            pcall(self.Snapshot, self, "Logout/Reload")
            return
        end
        local c = containers.target
        if c and c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
    end)
    self:ApplySettings()
    C_Timer.After(5, function() pcall(self.Snapshot, self, "Start") end)
end

-- Einstellungen: alles live (Größe/Rand über Neubau außerhalb des Kampfs)
function Auras:ApplySettings()
    if not next(containers) then
        if ns.UnitFrames and ns.UnitFrames.frames and ns.UnitFrames.frames.Player then self:Rebuild() else return end
    end
    if needsRebuild() then
        ns:AfterCombat("auraRebuild", function()
            Auras:Rebuild()
            Auras:ApplySettings()
            Auras:OnLockChanged(ns:Locked())
        end)
    end
    local a = ns.db.auras
    local p, t = containers.player, containers.target
    if p then
        pcall(p.SetEnabled, p, a.player and true or false)
        p:SetShown(a.player and true or false)
        pcall(p.SetAuraGroupEnabled, p, "buffs", a.playerBuffs and true or false)
    end
    if t then
        pcall(t.SetEnabled, t, a.target and true or false)
        t:SetShown(a.target and true or false)
        pcall(t.SetAuraGroupEnabled, t, "buffs", a.targetBuffs and true or false)
    end
    -- Anzahl je Gruppe live (falls der Client das erlaubt, sonst ab /reload)
    for unit, c in pairs(containers) do
        for _, g in ipairs(GROUPS[unit]) do
            if c.SetAuraGroupMaxFrameCount then pcall(c.SetAuraGroupMaxFrameCount, c, g.key, a[g.maxKey] or 6) end
        end
    end
end

-- Entsperrt: Blizzards Vorschau (Beispiel-Auren) zeigen, damit man die Reihen sieht
function Auras:OnLockChanged(locked)
    for _, c in pairs(containers) do
        if c.SetEditModePreviewEnabled then pcall(c.SetEditModePreviewEnabled, c, not locked) end
    end
end

-- Zustand der Container (für die Auswertung): aktiv?, Knöpfe je Gruppe (angelegt/sichtbar)
local isSecret = ns.isSecret

local function show(v)
    if isSecret(v) then return "GEHEIM" end
    return tostring(v)
end

local function describeContainer(unit, c, out)
    local okE, enabled = pcall(c.IsEnabled, c)
    local okU, u = pcall(c.GetUnit, c)
    local okV, vis = pcall(c.IsVisible, c)
    local parts = { unit .. ": enabled=" .. (okE and show(enabled) or "FEHLER"), "unit=" .. (okU and show(u) or "FEHLER"),
        "shown=" .. (okV and show(vis) or "FEHLER") }
    for _, g in ipairs(GROUPS[unit]) do
        local okN, n = pcall(c.GetAuraGroupFrameCount, c, g.key)
        local shown, failed, secret = 0, 0, 0
        if okN and type(n) == "number" and not isSecret(n) then
            for i = 1, n do
                local okF, frame = pcall(c.GetAuraGroupFrame, c, g.key, i)
                local okS, fvis = false, nil
                if okF and frame then okS, fvis = pcall(frame.IsShown, frame) end
                if not okS then
                    failed = failed + 1
                elseif isSecret(fvis) then
                    secret = secret + 1
                elseif fvis then
                    shown = shown + 1
                end
            end
        end
        parts[#parts + 1] = g.key .. "=" .. (okN and show(n) or "FEHLER") .. "/" .. shown
            .. (failed > 0 and ("/gesperrt " .. failed) or "") .. (secret > 0 and ("/geheim " .. secret) or "")
    end
    out[#out + 1] = table.concat(parts, " ")
end

-- Speichert den Zustand in ZyborcUIDB.status (landet bei /reload bzw. Logout in der Datei).
function Auras:Snapshot(reason)
    local out = { date("%Y-%m-%d %H:%M:%S") .. " " .. reason .. (InCombatLockdown() and " (im Kampf)" or "") }
    for unit, c in pairs(containers) do
        local ok, err = pcall(describeContainer, unit, c, out)
        if not ok then out[#out + 1] = unit .. ": FEHLER " .. (isSecret(err) and "?" or tostring(err):sub(1, 120)) end
    end
    for _, line in ipairs(self:Status()) do out[#out + 1] = line end
    ns.global.status = ns.global.status or {}
    ns.global.status.auras = out
    return out
end

-- Für /zyui status: was beim Anlegen nicht geklappt hat
function Auras:Status()
    local out = {}
    if ns.auraStatus and ns.auraStatus.failed then out[#out + 1] = ns.auraStatus.failed end
    for unit, c in pairs(containers) do
        for what, msg in pairs(c.status or {}) do out[#out + 1] = unit .. " " .. what .. ": " .. msg end
    end
    return out
end
