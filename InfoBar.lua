-- ZyborcUI – Infoleiste ("Datentexte"): Gold, Haltbarkeit, freie Taschenplätze, Erfahrung pro Stunde, Freunde und
-- Gilde online, FPS/Latenz, Uhr. Jede Kachel schaltbar, Tooltip mit Details, Klick öffnet das passende Fenster.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret

local IB = ns:RegisterModule("InfoBar", {}, "infobar")
IB.tiles = {}

local function opt() return ns.db.infobar end

local ORDER = { "gold", "durability", "bags", "xp", "friends", "guild", "perf", "clock" }

local function gray(s) return "|cff8f9bb3" .. s .. "|r" end

local function money(copper, short)
    copper = math.floor(copper or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local gs = BreakUpLargeNumbers and BreakUpLargeNumbers(g) or tostring(g)
    if short then return gs .. "|cffe3b85cg|r" end
    return string.format("%s|cffe3b85cg|r %d|cffc0c0c0s|r %d|cffb87333c|r", gs, s, c)
end

local function tooltipFor(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    local _, y = owner:GetCenter()
    if y and y > (UIParent:GetHeight() / 2) then
        GameTooltip:SetPoint("TOP", owner, "BOTTOM", 0, -4)
    else
        GameTooltip:SetPoint("BOTTOM", owner, "TOP", 0, 4)
    end
end

---------------------------------------------------------------------------
-- Kacheln: text() liefert den Text, tip(tooltip) füllt Details, click() öffnet etwas
---------------------------------------------------------------------------

local sessionStart

local TILES = {}

TILES.gold = {
    events = { "PLAYER_MONEY", "PLAYER_ENTERING_WORLD" },
    text = function()
        local m = GetMoney()
        sessionStart = sessionStart or m
        ns.global.gold = ns.global.gold or {}
        ns.global.gold[ns.CharKey()] = m
        return money(m, true)
    end,
    tip = function(tt)
        tt:AddLine(L["Gold"], rgba(C.gold))
        local m = GetMoney()
        local diff = m - (sessionStart or m)
        tt:AddDoubleLine(L["Diese Sitzung"], (diff < 0 and "|cffe06060-" or "|cff60d080+") .. money(math.abs(diff)) .. "|r", 0.8, 0.82, 0.88)
        tt:AddLine(" ")
        local total = 0
        local list = {}
        for char, v in pairs(ns.global.gold or {}) do
            list[#list + 1] = { char, v }
            total = total + v
        end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        for _, e in ipairs(list) do tt:AddDoubleLine(e[1], money(e[2]), 0.92, 0.94, 0.96, 1, 1, 1) end
        tt:AddLine(" ")
        tt:AddDoubleLine(L["Gesamt"], money(total), 0.89, 0.72, 0.36, 1, 1, 1)
        tt:AddLine(gray(L["Klick: Taschen"]))
    end,
    -- sicherer Klick auf Blizzards Rucksack-Knopf: ToggleAllBags aus unserem Code legte die Taschenplätze
    -- "tainted" an (Tränke im Kampf). Ohne Knopf bewusst kein Ersatz.
    secure = { "MainMenuBarBackpackButton" },
}

local SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local function durability()
    local lowest, list = 100, {}
    for _, slot in ipairs(SLOTS) do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then
            local pct = math.floor(cur / max * 100 + 0.5)
            lowest = math.min(lowest, pct)
            local link = GetInventoryItemLink("player", slot)
            list[#list + 1] = { link or tostring(slot), pct }
        end
    end
    return lowest, list
end

TILES.durability = {
    events = { "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" },
    text = function()
        local pct = durability()
        local col = pct < 25 and "|cffe06060" or pct < 50 and "|cffe0c060" or "|cffebeef4"
        return gray(L["Rüstung"] .. " ") .. col .. pct .. "%|r"
    end,
    tip = function(tt)
        tt:AddLine(L["Haltbarkeit"], rgba(C.gold))
        local _, list = durability()
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for _, e in ipairs(list) do tt:AddDoubleLine(e[1], e[2] .. "%", 1, 1, 1, 1, 1, 1) end
        if GetRepairAllCost then
            local ok, cost = pcall(GetRepairAllCost)
            if ok and type(cost) == "number" and cost > 0 then
                tt:AddLine(" ")
                tt:AddDoubleLine(L["Reparatur"], money(cost), 0.8, 0.82, 0.88, 1, 1, 1)
            end
        end
        tt:AddLine(gray(L["Klick: Charakterfenster"]))
    end,
    secure = { "CharacterMicroButton" },
    click = function() if ToggleCharacter then ToggleCharacter("PaperDollFrame") end end,
}

local function bagSpace()
    local free, total = 0, 0
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local okF, f = pcall(C_Container.GetContainerNumFreeSlots, bag)
        local okT, t = pcall(C_Container.GetContainerNumSlots, bag)
        if okF and type(f) == "number" then free = free + f end
        if okT and type(t) == "number" then total = total + t end
    end
    return free, total
end

TILES.bags = {
    events = { "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" },
    text = function()
        local free, total = bagSpace()
        local col = free <= 3 and "|cffe06060" or free <= 10 and "|cffe0c060" or "|cffebeef4"
        return gray(L["Taschen"] .. " ") .. col .. free .. "|r" .. gray("/" .. total)
    end,
    tip = function(tt)
        local free, total = bagSpace()
        tt:AddLine(L["Taschen"], rgba(C.gold))
        tt:AddDoubleLine(L["Frei"], free .. " / " .. total, 0.8, 0.82, 0.88, 1, 1, 1)
        tt:AddLine(gray(L["Klick: Taschen"]))
    end,
    -- sicherer Klick auf Blizzards Rucksack-Knopf: ToggleAllBags aus unserem Code legte die Taschenplätze
    -- "tainted" an (Tränke im Kampf). Ohne Knopf bewusst kein Ersatz.
    secure = { "MainMenuBarBackpackButton" },
}

---------------------------------------------------------------------------
-- Erfahrung: Sitzung ab Login, Stufenaufstiege mitgezählt (Rest der alten Stufe + neue EP)
---------------------------------------------------------------------------

local XP = { gained = 0, start = GetTime and GetTime() or 0 }
IB.XP = XP

local function plain(v) return (not isSecret(v) and type(v) == "number") and v or nil end

local function atMaxLevel()
    if IsXPUserDisabled and IsXPUserDisabled() then return true end
    local lvl = plain(UnitLevel("player"))
    local max = (GetMaxLevelForPlayerExpansion and plain(GetMaxLevelForPlayerExpansion()))
        or (GetMaxPlayerLevel and plain(GetMaxPlayerLevel())) or _G.MAX_PLAYER_LEVEL
    return (lvl and max and lvl >= max) and true or false
end
IB.atMaxLevel = atMaxLevel

function XP:Read()
    return plain(UnitXP("player")), plain(UnitXPMax("player")), plain(GetXPExhaustion and GetXPExhaustion() or 0) or 0,
        plain(UnitLevel("player"))
end

function XP:Update()
    local cur, max, _, lvl = self:Read()
    if not (cur and max) then return end
    if self.cur and self.lvl then
        if lvl and lvl > self.lvl then
            self.gained = self.gained + math.max(0, (self.max or 0) - self.cur) + cur
        elseif cur > self.cur then
            self.gained = self.gained + (cur - self.cur)
        end
    end
    self.cur, self.max, self.lvl = cur, max, lvl
end

function XP:Reset()
    self.gained, self.start = 0, GetTime()
    self.cur, self.max, self.lvl = nil, nil, nil
    self:Update()
end

-- EP pro Stunde (erst ab 1 Minute Sitzung sinnvoll) und Sekunden bis zur nächsten Stufe
function XP:Rate()
    local secs = GetTime() - self.start
    if secs < 60 or self.gained <= 0 then return nil end
    local perHour = self.gained / secs * 3600
    local cur, max = self:Read()
    local left = (cur and max) and (max - cur) or nil
    return perHour, (left and perHour > 0) and (left / perHour * 3600) or nil
end

local function shortNum(n)
    if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
    if n >= 1e4 then return string.format("%.0fk", n / 1e3) end
    if n >= 1e3 then return string.format("%.1fk", n / 1e3) end
    return tostring(math.floor(n + 0.5))
end

local function duration(sec)
    sec = math.floor(sec + 0.5)
    local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
    if h > 0 then return string.format("%d:%02d h", h, m) end
    return string.format("%d min", math.max(1, m))
end

local function big(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end

TILES.xp = {
    events = { "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_ENTERING_WORLD" },
    interval = 30,
    available = function() return not atMaxLevel() end,
    text = function()
        XP:Update()
        local rate = XP:Rate()
        if rate then return gray(L["EP"] .. " ") .. shortNum(rate) .. gray("/h") end
        local cur, max = XP:Read()
        if cur and max and max > 0 then return gray(L["EP"] .. " ") .. math.floor(cur / max * 100) .. gray("%") end
        return gray(L["EP"])
    end,
    tip = function(tt)
        tt:AddLine(L["Erfahrung"], rgba(C.gold))
        local cur, max, rested, lvl = XP:Read()
        if cur and max and max > 0 then
            tt:AddDoubleLine(string.format(L["Stufe %d"], lvl or 0), string.format("%s / %s (%d%%)", big(cur), big(max),
                math.floor(cur / max * 100)), 0.8, 0.82, 0.88, 1, 1, 1)
            tt:AddDoubleLine(L["Bis zur nächsten Stufe"], big(max - cur), 0.8, 0.82, 0.88, 1, 1, 1)
            if rested and rested > 0 then
                tt:AddDoubleLine(L["Ausgeruht"], string.format("%s (%d%%)", big(rested), math.floor(rested / max * 100)),
                    0.8, 0.82, 0.88, 0.45, 0.7, 1)
            end
        end
        tt:AddLine(" ")
        local rate, ttl = XP:Rate()
        tt:AddDoubleLine(L["In dieser Sitzung"], shortNum(XP.gained) .. "  " .. gray(duration(GetTime() - XP.start)),
            0.8, 0.82, 0.88, 1, 1, 1)
        if rate then
            tt:AddDoubleLine(L["EP pro Stunde"], shortNum(rate), 0.8, 0.82, 0.88, 1, 1, 1)
            if ttl then tt:AddDoubleLine(L["Stufenaufstieg in"], duration(ttl), 0.8, 0.82, 0.88, 1, 1, 1) end
        else
            tt:AddLine(gray(L["EP pro Stunde nach der ersten Minute mit Erfahrung."]))
        end
        tt:AddLine(gray(L["Klick: Sitzung neu beginnen"]))
    end,
    click = function()
        XP:Reset()
        ns:Print(L["Erfahrungs-Sitzung neu begonnen."])
        local t = IB.tiles.xp
        if t then t:Update() end
    end,
}

local function onlineFriends()
    local list = {}
    if C_FriendList and C_FriendList.GetNumFriends then
        for i = 1, C_FriendList.GetNumFriends() or 0 do
            local ok, info = pcall(C_FriendList.GetFriendInfoByIndex, i)
            if ok and info and info.connected then
                list[#list + 1] = { info.name, info.level, info.className, info.area }
            end
        end
    end
    if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
        local n = BNGetNumFriends() or 0
        for i = 1, n do
            local ok, acc = pcall(C_BattleNet.GetFriendAccountInfo, i)
            local g = ok and acc and acc.gameAccountInfo
            if g and g.isOnline then
                local label = acc.accountName or "?"
                if g.characterName then label = label .. " (" .. g.characterName .. ")" end
                list[#list + 1] = { label, g.characterLevel, g.className, g.areaName or g.richPresence or g.clientProgram }
            end
        end
    end
    return list
end

local function classColored(name, class)
    if type(class) ~= "string" then return name end
    for file, n in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do
        if n == class then
            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
            if cc then return string.format("|cff%02x%02x%02x%s|r", cc.r * 255, cc.g * 255, cc.b * 255, name) end
        end
    end
    return name
end

TILES.friends = {
    events = { "FRIENDLIST_UPDATE", "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "BN_FRIEND_INFO_CHANGED",
        "PLAYER_ENTERING_WORLD" },
    text = function()
        return gray(L["Freunde"] .. " ") .. #onlineFriends()
    end,
    tip = function(tt)
        tt:AddLine(L["Freunde online"], rgba(C.gold))
        local list = onlineFriends()
        if #list == 0 then tt:AddLine(gray(L["Niemand online"])) end
        for i, e in ipairs(list) do
            if i > 30 then tt:AddLine(gray("…")) break end
            local left = (e[2] and e[2] > 0 and gray(e[2] .. " ") or "") .. classColored(e[1] or "?", e[3])
            tt:AddDoubleLine(left, e[4] or "", 1, 1, 1, 0.6, 0.64, 0.72)
        end
        tt:AddLine(gray(L["Klick: Freundesliste"]))
    end,
    secure = { "SocialsMicroButton", "FriendsMicroButton", "QuickJoinToastButton" },
    click = function() if ToggleFriendsFrame then ToggleFriendsFrame(1) end end,
}

local function guildOnline()
    if not (IsInGuild and IsInGuild()) then return nil end
    local total, online = GetNumGuildMembers()
    return online or 0, total or 0
end

TILES.guild = {
    events = { "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "PLAYER_ENTERING_WORLD" },
    text = function()
        local online = guildOnline()
        if not online then return gray(L["Keine Gilde"]) end
        return gray(L["Gilde"] .. " ") .. online
    end,
    tip = function(tt)
        local name = GetGuildInfo and GetGuildInfo("player")
        tt:AddLine(name or L["Gilde"], rgba(C.gold))
        if not name then tt:AddLine(gray(L["Keine Gilde"])) return end
        if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
        local total = GetNumGuildMembers() or 0
        local shown = 0
        for i = 1, total do
            local n, rank, _, level, class, zone, _, _, online, _, classFile = GetGuildRosterInfo(i)
            if online and n then
                shown = shown + 1
                if shown > 30 then tt:AddLine(gray("…")) break end
                local cc = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
                local short = Ambiguate and Ambiguate(n, "guild") or n
                local left = gray((level or "") .. " ") .. (cc and string.format("|cff%02x%02x%02x%s|r", cc.r * 255, cc.g * 255, cc.b * 255, short) or short)
                tt:AddDoubleLine(left, (zone or "") .. gray("  " .. (rank or "")), 1, 1, 1, 0.6, 0.64, 0.72)
            end
        end
        tt:AddLine(gray(L["Klick: Gilde"]))
    end,
    secure = { "GuildMicroButton" },
    click = function()
        if ToggleGuildFrame then ToggleGuildFrame() elseif ToggleCommunitiesFrame then ToggleCommunitiesFrame() end
    end,
}

TILES.perf = {
    interval = 1,
    text = function()
        local fps = math.floor((GetFramerate() or 0) + 0.5)
        local _, _, home, world = GetNetStats()
        local ms = math.max(home or 0, world or 0)
        local col = ms > 250 and "|cffe06060" or ms > 120 and "|cffe0c060" or "|cffebeef4"
        return fps .. gray(" fps  ") .. col .. ms .. "|r" .. gray(" ms")
    end,
    tip = function(tt)
        tt:AddLine(L["Leistung"], rgba(C.gold))
        local _, _, home, world = GetNetStats()
        tt:AddDoubleLine(L["Latenz (Zuhause)"], (home or 0) .. " ms", 0.8, 0.82, 0.88, 1, 1, 1)
        tt:AddDoubleLine(L["Latenz (Welt)"], (world or 0) .. " ms", 0.8, 0.82, 0.88, 1, 1, 1)
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage and C_AddOns then
            UpdateAddOnMemoryUsage()
            local list = {}
            for i = 1, C_AddOns.GetNumAddOns() do
                local mem = GetAddOnMemoryUsage(i)
                if mem and mem > 0 then list[#list + 1] = { C_AddOns.GetAddOnInfo(i), mem } end
            end
            table.sort(list, function(a, b) return a[2] > b[2] end)
            tt:AddLine(" ")
            tt:AddLine(L["Speicher der Addons"], 0.8, 0.82, 0.88)
            for i = 1, math.min(10, #list) do
                local kb = list[i][2]
                tt:AddDoubleLine(list[i][1], kb > 1024 and string.format("%.1f MB", kb / 1024) or string.format("%.0f KB", kb), 1, 1, 1, 1, 1, 1)
            end
        end
    end,
}

TILES.clock = {
    interval = 5,
    text = function()
        return date(opt().clock24 == false and "%I:%M %p" or "%H:%M")
    end,
    tip = function(tt)
        tt:AddLine(L["Uhr"], rgba(C.gold))
        tt:AddDoubleLine(L["Ortszeit"], date("%H:%M"), 0.8, 0.82, 0.88, 1, 1, 1)
        if GetGameTime then
            local h, m = GetGameTime()
            tt:AddDoubleLine(L["Serverzeit"], string.format("%02d:%02d", h, m), 0.8, 0.82, 0.88, 1, 1, 1)
        end
        tt:AddLine(gray(L["Klick: Kalender"]))
    end,
    secure = { "GameTimeFrame" },   -- Blizzards Kalender-Knopf an der Minikarte (auch ausgeblendet klickbar)
    click = function()
        if ToggleCalendar then ToggleCalendar() elseif TimeManager_Toggle then TimeManager_Toggle() end
    end,
}

---------------------------------------------------------------------------
-- Leiste
---------------------------------------------------------------------------

-- Blizzard-Fenster NICHT direkt aus unserem Code öffnen: dann läuft Blizzards Fenstercode "verunreinigt" und
-- darf geheime Werte nicht vergleichen (gemessen 23.11.: ToggleCharacter → TextStatusBar-Fehler). Stattdessen
-- klickt die Kachel sicher auf Blizzards eigenen Mikromenü-Knopf (SecureActionButton, type = "click").
local function secureTarget(def)
    for _, name in ipairs(def.secure or {}) do
        local btn = _G[name]
        if btn and btn.Click then return btn end
    end
end

local function createTile(key)
    local def = TILES[key]
    local target = secureTarget(def)
    local b = CreateFrame("Button", nil, IB.bar, target and "SecureActionButtonTemplate" or nil)
    if target then
        b:SetAttribute("type", "click")
        b:SetAttribute("clickbutton", target)
        b:SetAttribute("useOnKeyDown", false)   -- beim Loslassen auslösen (falls die Vorlage das kennt)
    end
    b.secureTarget = target
    b.key = key
    b.def = def
    b.text = W.Text(b, "mono", 11, nil, C.text)
    b.text:SetPoint("CENTER")
    b.hl = b:CreateTexture(nil, "BACKGROUND")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(1, 1, 1, 0.05)
    b.hl:Hide()
    -- sichere Knöpfe lösen je nach "ActionButtonUseKeyDown" beim Drücken ODER Loslassen aus → beides anmelden
    -- (das Template führt die Aktion nur bei der passenden Hälfte aus, kein Doppelklick)
    if target then b:RegisterForClicks("AnyUp", "AnyDown") else b:RegisterForClicks("AnyUp") end
    b:SetScript("OnEnter", function(self)
        self.hl:Show()
        if def.tip then
            tooltipFor(self)
            local ok = ns:Try("infobar.tip:" .. key, def.tip, GameTooltip)
            if ok then GameTooltip:Show() else GameTooltip:Hide() end
        end
    end)
    b:SetScript("OnLeave", function(self) self.hl:Hide(); GameTooltip:Hide() end)
    if not target then
        b:SetScript("OnClick", function() if def.click then ns:Try("infobar.click:" .. key, def.click) end end)
    end
    function b:Update()
        local ok, txt = ns:Try("infobar.text:" .. key, def.text)
        if ok and type(txt) == "string" and not isSecret(txt) then self.text:SetText(txt) end
    end
    IB.tiles[key] = b
    return b
end

function IB:Layout()
    -- Kacheln können sichere Knöpfe sein → Größe/Lage nur außerhalb des Kampfs
    if InCombatLockdown() then
        ns:AfterCombat("infobarLayout", function() IB:Layout() end)
        return
    end
    local o = opt()
    local bar = self.bar
    bar:SetSize(o.width, o.height)
    bar:SetScale(ns.db.scale or 1)
    bar.panel.bg:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], o.background and 0.88 or 0)
    bar.panel:SetBorderColor(rgba(o.background and C.border or { 0, 0, 0, 0 }))
    local shown = {}
    for _, key in ipairs(ORDER) do
        local t = self.tiles[key]
        local on = o.tiles[key] ~= false
        if on and TILES[key].available and not TILES[key].available() then on = false end
        t:SetShown(on)
        if on then shown[#shown + 1] = t end
    end
    local n = #shown
    local w = n > 0 and (o.width / n) or o.width
    for i, t in ipairs(shown) do
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * w, 0)
        t:SetSize(w, o.height)
        pcall(t.text.SetFont, t.text, T.font.mono, o.fontSize or 11, "")
        if i > 1 then
            t.sep = t.sep or t:CreateTexture(nil, "ARTWORK")
            t.sep:SetColorTexture(rgba(C.border))
            t.sep:SetWidth(1)
            t.sep:SetPoint("TOPLEFT", 0, -4)
            t.sep:SetPoint("BOTTOMLEFT", 0, 4)
            t.sep:Show()
        elseif t.sep then
            t.sep:Hide()
        end
        t:Update()
    end
end

function IB:Init()
    -- sichere Kacheln nur außerhalb des Kampfs anlegen/zeigen
    if InCombatLockdown() then
        ns:AfterCombat("infobarInit", function() IB:Init() end)
        return
    end
    if not self.bar then
        local bar = CreateFrame("Frame", "ZyborcUI_InfoBar", UIParent)
        bar:SetFrameStrata("LOW")
        bar.panel = W.Panel(bar, C.bg, C.border)
        local line = bar:CreateTexture(nil, "BORDER", nil, 3)
        ns.AccentPaint(line, "SetColorTexture", 0.6)
        line:SetHeight(1)
        line:SetPoint("BOTTOMLEFT", 1, 1)
        line:SetPoint("BOTTOMRIGHT", -1, 1)
        bar.line = line
        self.bar = bar
        for _, key in ipairs(ORDER) do createTile(key) end
        ns:RegisterMover(bar, "infobar", { "TOP", "TOP", 0, -4 }, L["Infoleiste"])

        local ev = CreateFrame("Frame")
        local byEvent = {}
        for _, key in ipairs(ORDER) do
            for _, e in ipairs(TILES[key].events or {}) do
                byEvent[e] = byEvent[e] or {}
                table.insert(byEvent[e], key)
                pcall(ev.RegisterEvent, ev, e)
            end
        end
        ev:SetScript("OnEvent", function(_, event)
            if not ns:ModuleEnabled(IB) then return end
            for _, key in ipairs(byEvent[event] or {}) do
                local t = IB.tiles[key]
                if t:IsShown() then t:Update() end
            end
        end)
        local acc = {}
        bar:SetScript("OnUpdate", function(_, elapsed)
            for _, key in ipairs(ORDER) do
                local def = TILES[key]
                if def.interval then
                    acc[key] = (acc[key] or 0) + elapsed
                    if acc[key] >= def.interval then
                        acc[key] = 0
                        local t = IB.tiles[key]
                        if t:IsShown() then t:Update() end
                    end
                end
            end
        end)
        if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
        XP:Update()
        -- Höchststufe erreicht → EP-Kachel verschwindet (Aufteilung neu, nach dem Kampf)
        local lv = CreateFrame("Frame")
        lv:RegisterEvent("PLAYER_LEVEL_UP")
        lv:SetScript("OnEvent", function() C_Timer.After(1, function() IB:Layout() end) end)
    end
    self.bar:Show()
    self:Layout()
end

function IB:Enable() self:Init() end
function IB:Disable()
    ns:AfterCombat("infobarHide", function() if IB.bar then IB.bar:Hide() end end)
end
function IB:ApplySettings() if self.bar and ns:ModuleEnabled(IB) then self:Layout() end end
function IB:OnScaleChanged() self:ApplySettings() end
