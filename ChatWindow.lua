-- ZyborcUI – modernes Chatfenster (wie eine Chat-App): links eine Leiste mit Kanälen (Alle, Umgebung, Gilde, Gruppe,
-- Kanäle, Flüstern, System) samt Zähler für Ungelesenes, rechts die Nachrichten gruppiert nach Absender
-- (Klassensymbol, Name in Klassenfarbe, Kanal-Kürzel, Uhrzeit), unten Blizzards Eingabezeile.
--
-- Blizzards Chat bleibt im Hintergrund (unsichtbar, Maus aus) – Systemmeldungen, Slash-Befehle und andere Addons
-- laufen weiter. Die Eingabezeile ist Blizzards eigene (Befehle, Kanäle, Verlauf), nur an unser Fenster gehängt.
-- Nachrichten kommen direkt aus den CHAT_MSG_*-Ereignissen; die Nachrichtenfilter anderer Addons (und unsere:
-- kurze Kanalnamen, Links) laufen wie im Blizzard-Chat mit. Geheime Nachrichten (Begegnungen) werden nur angezeigt.
-- Aus, sobald ein Chat-Ersatz (Chattynator, Prat …) läuft.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local Undo = ns.Undo
local K = ns.CK          -- Bausteine im modernen Stil (ConfigKit.lua)
local KP = K.P

local CW = ns:RegisterModule("ChatWindow", {}, "chatwin")
local function opt() return ns.db.chatwin end
local function active()
    return ns:ModuleEnabled(CW) and not (ns.Chat and ns.Chat.Replacement and ns.Chat:Replacement())
end
local function plain(v) return type(v) == "string" and not isSecret(v) end

local RAIL_W, AVATAR = 64, 26
local MAX_LOG, MAX_RENDER, GROUP_SECONDS = 400, 90, 120

---------------------------------------------------------------------------
-- Nachrichtenarten (Kategorien) und Reiter. Reiter sind frei einstellbar (Nutzerwunsch 26.11.): Name, Symbol,
-- welche Kategorien und welche Kanäle (nach Name). Gespeichert im Profil unter chatwin.tabs (nicht in DEFAULTS,
-- weil copyDefaults Listen wieder auffüllen würde). Ein Reiter der Art "combat" zeigt Blizzards Kampflog.
---------------------------------------------------------------------------

local ICON = "Interface\\Icons\\"
local CATS = {
    { key = "say", label = "Sagen", types = { SAY = 1 } },
    { key = "yell", label = "Schreien", types = { YELL = 1 } },
    { key = "emote", label = "Emotes", types = { EMOTE = 1, TEXT_EMOTE = 1 } },
    { key = "npc", label = "NPCs", types = { MONSTER_SAY = 1, MONSTER_YELL = 1, MONSTER_EMOTE = 1, MONSTER_WHISPER = 1,
        MONSTER_PARTY = 1 } },
    { key = "boss", label = "Boss-Meldungen", types = { RAID_BOSS_EMOTE = 1, RAID_BOSS_WHISPER = 1 } },
    { key = "guild", label = "Gilde", types = { GUILD = 1, GUILD_ACHIEVEMENT = 1 } },
    { key = "officer", label = "Offiziere", types = { OFFICER = 1 } },
    { key = "party", label = "Gruppe", types = { PARTY = 1, PARTY_LEADER = 1 } },
    { key = "raid", label = "Schlachtzug", types = { RAID = 1, RAID_LEADER = 1, RAID_WARNING = 1 } },
    { key = "instance", label = "Instanz", types = { INSTANCE_CHAT = 1, INSTANCE_CHAT_LEADER = 1 } },
    { key = "whisper", label = "Flüstern", types = { WHISPER = 1, WHISPER_INFORM = 1, AFK = 1, DND = 1 } },
    { key = "bnet", label = "Battle.net", types = { BN_WHISPER = 1, BN_WHISPER_INFORM = 1 } },
    { key = "channel", label = "Alle Kanäle", types = { CHANNEL = 1, COMMUNITIES_CHANNEL = 1 } },
    { key = "system", label = "Systemmeldungen", types = { SYSTEM = 1, IGNORED = 1, BN_INLINE_TOAST_ALERT = 1 } },
    { key = "achievement", label = "Erfolge", types = { ACHIEVEMENT = 1 } },
    { key = "loot", label = "Beute & Geld", types = { LOOT = 1, MONEY = 1, CURRENCY = 1, OPENING = 1 } },
    { key = "progress", label = "Erfahrung, Ruf, Ehre", types = { COMBAT_XP_GAIN = 1, COMBAT_FACTION_CHANGE = 1,
        COMBAT_HONOR_GAIN = 1, COMBAT_MISC_INFO = 1, SKILL = 1, TRADESKILLS = 1 } },
    -- Eigene Arten ohne eigenes CHAT_MSG-Ereignis (virtual):
    -- "X creates Y" anderer Spieler kommt als CHAT_MSG_TRADESKILLS wie das eigene Herstellen; getrennt, standardmäßig aus
    -- (Nutzer 28.11.: System-Reiter voll mit fremden Herstell-Meldungen).
    { key = "craft", label = "Herstellen anderer Spieler", types = { TRADESKILLS_OTHER = 1 }, virtual = true,
        color = "TRADESKILLS" },
    -- Ausgaben von Addons (print / ChatFrame1:AddMessage) und Blizzard-Hinweise ohne CHAT_MSG-Ereignis, z. B.
    -- "Sold junk for 1g" (Mastercraft). Fehlt der Schalter in einem gespeicherten Reiter, folgt er "Systemmeldungen".
    { key = "addon", label = "Addons & sonstige Meldungen", types = { ADDON_PRINT = 1 }, virtual = true,
        defaultFrom = "system" },
}
local CAT_OF, CAT_BY_KEY = {}, {}
for _, c in ipairs(CATS) do
    CAT_BY_KEY[c.key] = c
    for typ in pairs(c.types) do CAT_OF[typ] = c.key end
end

-- Ist eine Kategorie in einem Reiter an? (defaultFrom: nicht gesetzt = wie die genannte Kategorie)
local function catOn(t, key)
    local v = t.cats and t.cats[key]
    if v == nil then
        local c = CAT_BY_KEY[key]
        if c and c.defaultFrom then return catOn(t, c.defaultFrom) end
    end
    return v and true or false
end

local DEFAULT_TABS = {
    { id = "all", label = "Alle", icon = ICON .. "INV_Letter_15", cats = { say = true, yell = true, emote = true, boss = true,
        guild = true, officer = true, party = true, raid = true, instance = true, whisper = true, bnet = true,
        system = true, achievement = true } },
    { id = "near", label = "Umgebung", icon = ICON .. "Ability_Warrior_BattleShout", cats = { say = true, yell = true,
        emote = true, npc = true, boss = true } },
    { id = "guild", label = "Gilde", icon = ICON .. "INV_Shirt_GuildTabard_01", cats = { guild = true, officer = true } },
    { id = "group", label = "Gruppe", icon = ICON .. "INV_Misc_GroupNeedMore", cats = { party = true, raid = true,
        instance = true, boss = true } },
    { id = "channel", label = "Kanäle", icon = ICON .. "INV_Misc_Bag_10_Blue", cats = { channel = true } },
    { id = "whisper", label = "Flüstern", icon = ICON .. "INV_Letter_02", cats = { whisper = true, bnet = true } },
    { id = "system", label = "System", icon = ICON .. "INV_Misc_Gear_01", cats = { system = true, loot = true,
        progress = true, achievement = true } },
    { id = "combat", label = "Kampf", icon = ICON .. "Ability_DualWield", kind = "combat" },
}
local MAX_TABS = 12

-- Symbole zur Auswahl (Spielgrafiken des Clients)
local ICONS = {
    "INV_Letter_15", "INV_Letter_02", "Ability_Warrior_BattleShout", "INV_Shirt_GuildTabard_01", "INV_Misc_GroupNeedMore",
    "INV_Misc_Bag_10_Blue", "INV_Misc_Gear_01", "Ability_DualWield", "INV_Misc_Coin_01", "INV_Misc_Book_09",
    "INV_Misc_Note_01", "INV_Misc_Map_01", "INV_Misc_Spyglass_03", "INV_Misc_Head_Dragon_01", "INV_Sword_04",
    "Spell_Holy_HolyBolt", "Spell_Nature_Lightning", "Spell_Fire_Fire", "Spell_Frost_FrostBolt02", "Spell_Shadow_Charm",
}

local function copy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = copy(v) end
    return o
end

function CW:Tabs()
    local o = opt()
    if type(o.tabs) ~= "table" or #o.tabs == 0 then o.tabs = copy(DEFAULT_TABS) end
    return o.tabs
end

function CW:TabById(id)
    for i, t in ipairs(self:Tabs()) do
        if t.id == id then return t, i end
    end
end

-- Arten ohne Absender-Kopf (Meldungen)
local SYSTEMISH = { SYSTEM = 1, ADDON_PRINT = 1, TRADESKILLS_OTHER = 1, LOOT = 1, MONEY = 1, CURRENCY = 1, SKILL = 1, COMBAT_XP_GAIN = 1, COMBAT_FACTION_CHANGE = 1,
    AFK = 1, DND = 1, IGNORED = 1, BN_INLINE_TOAST_ALERT = 1, COMBAT_HONOR_GAIN = 1, TRADESKILLS = 1, OPENING = 1,
    TEXT_EMOTE = 1, EMOTE = 1, MONSTER_EMOTE = 1, RAID_BOSS_EMOTE = 1, COMBAT_MISC_INFO = 1, ACHIEVEMENT = 1,
    GUILD_ACHIEVEMENT = 1 }

-- Kanal-Kürzel am Namen
local TAGS = { GUILD = "G", OFFICER = "O", PARTY = "P", PARTY_LEADER = "P", RAID = "R", RAID_LEADER = "R", RAID_WARNING = "RW",
    INSTANCE_CHAT = "I", INSTANCE_CHAT_LEADER = "I", WHISPER = "W", WHISPER_INFORM = "@", BN_WHISPER = "W",
    BN_WHISPER_INFORM = "@", YELL = "!", MONSTER_YELL = "!" }

local EVENTS = {}
for _, c in ipairs(CATS) do
    if not c.virtual then
        for typ in pairs(c.types) do EVENTS["CHAT_MSG_" .. typ] = typ end
    end
end

-- "2. Trade - City" / "Trade - City" → "Trade"
local function chanName(v)
    if not plain(v) then return nil end
    local n = v:gsub("^%d+%.%s*", ""):gsub("%s+%-%s+.*$", "")
    if n == "" then return nil end
    return n
end

local function inTab(m, t)
    if not t or t.kind == "combat" then return false end
    local cat = CAT_OF[m.typ]
    if cat and catOn(t, cat) then return true end
    if m.chan and (m.typ == "CHANNEL" or m.typ == "COMMUNITIES_CHANNEL") and t.channels and t.channels[m.chan] then
        return true
    end
    return false
end

local function typeColor(typ, channelIndex)
    local info = ChatTypeInfo and ChatTypeInfo[typ == "CHANNEL" and channelIndex and ("CHANNEL" .. channelIndex) or typ]
    if info and info.r then return info.r, info.g, info.b end
    return 0.92, 0.94, 0.96
end

local function classColor(class)
    local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if cc then return cc.r, cc.g, cc.b end
end

local function setAvatar(tex, class, kind)
    local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if coords then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(coords))
    elseif kind == "bnet" then
        tex:SetTexCoord(0, 1, 0, 1)
        if not pcall(tex.SetAtlas, tex, "Battlenet-ClientIcon-App") then tex:SetTexture("Interface\\FriendsFrame\\Battlenet-Portrait") end
    elseif kind == "npc" then
        tex:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01")
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
end

---------------------------------------------------------------------------
-- Nachrichten sammeln
---------------------------------------------------------------------------

CW.log = {}
CW.unread = {}

local selfFiltering   -- runFilters ruft die Filter selbst auf → unser Markier-Filter darf dann nichts markieren
local function runFilters(event, ...)
    selfFiltering = true
    local args, n = CW.RunFiltersRaw(event, ...)
    selfFiltering = false
    return args, n
end

-- Forever (Midnight-API): Filter liegen in ChatFrameUtil, abfragbar nur noch als Ganzes über
-- ProcessMessageEventFilters(chatFrame, event, ...) → discard, Argumente … (Quelltext 1.60.1, ChatFrameFilters.lua).
-- Die alte Liste ChatFrame_GetMessageEventFilters gibt es dort nicht mehr – ohne diesen Weg liefen im Chatfenster
-- keine Filter (Links nicht anklickbar, Filter anderer Addons wirkungslos; gesehen 29.11.).
local function pack(...) return { n = select("#", ...), ... } end
local function processUtil(event, ...)
    local res = pack(pcall(ChatFrameUtil.ProcessMessageEventFilters, ChatFrame1, event, ...))
    if not res[1] then return { ... }, select("#", ...) end   -- Fehler in Blizzards Filterkette: unverändert zeigen
    if res[2] then return nil end                              -- ein Filter verwirft die Nachricht
    local args, n = {}, res.n - 2
    for i = 1, n do args[i] = res[i + 2] end
    return args, n
end

function CW.RunFiltersRaw(event, ...)
    if ChatFrameUtil and ChatFrameUtil.ProcessMessageEventFilters then return processUtil(event, ...) end
    local args = { ... }
    local n = select("#", ...)
    local filters = ChatFrame_GetMessageEventFilters and ChatFrame_GetMessageEventFilters(event)
    if filters then
        for _, fn in ipairs(filters) do
            local ok, discard, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16, a17 =
                pcall(fn, ChatFrame1, event, unpack(args, 1, n))
            if ok then
                if discard then return nil end
                if a1 ~= nil then args = { a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15, a16, a17 }; n = 17 end
            end
        end
    end
    return args, n
end

-- "No player named '%s' is currently playing." als Muster (Flut durch Addons, die Offline-Spieler anfragen; 26.11.)
local notFoundPattern
local function isNotFound(text)
    if not plain(text) then return false end
    if notFoundPattern == nil then
        local fmt = type(ERR_CHAT_PLAYER_NOT_FOUND_S) == "string" and ERR_CHAT_PLAYER_NOT_FOUND_S or false
        notFoundPattern = fmt and ("^" .. fmt:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", ".+") .. "$") or false
    end
    return notFoundPattern and text:find(notFoundPattern) and true or false
end

-- Herstellen: "You create X." (eigenes) vs. "Name creates X." (andere). Muster aus Blizzards Globalen
-- TRADESKILL_LOG_FIRSTPERSON / _THIRDPERSON; fehlen sie, bleibt alles beim eigenen Herstellen (alte Anzeige).
local craftPatterns
local function toPattern(fmt)
    if type(fmt) ~= "string" or fmt == "" then return false end
    local p = fmt:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%%d?%$?s", "(.+)")
    return "^" .. p .. "$"
end
local function isOtherCraft(text)
    if not plain(text) then return false end
    if craftPatterns == nil then
        craftPatterns = { self = toPattern(_G.TRADESKILL_LOG_FIRSTPERSON), other = toPattern(_G.TRADESKILL_LOG_THIRDPERSON) }
    end
    if craftPatterns.self and text:find(craftPatterns.self) then return false end
    if craftPatterns.other then
        local who = text:match(craftPatterns.other)
        if who then return who ~= UnitName("player") end
    end
    return false
end
CW.IsOtherCraft = isOtherCraft

function CW:OnChat(event, ...)
    local typ = EVENTS[event]
    if not typ then return end
    if typ == "SYSTEM" and opt().hideNotFound and isNotFound((...)) then return end
    local args = runFilters(event, ...)
    if not args then return end
    local text, sender = args[1], args[2]
    local channelString, channelIndex = args[4], args[8]
    local guid, bnetID = args[12], args[13]
    -- Battle.net-Hinweise kommen als Schlüssel ("FRIEND_OFFLINE") + Name → Blizzards Text daraus bauen
    if typ == "BN_INLINE_TOAST_ALERT" and plain(text) then
        local fmt = _G["BN_INLINE_TOAST_" .. text]
        if type(fmt) == "string" then
            local ok, out = pcall(string.format, fmt, sender or "")
            text = ok and out or fmt
        end
        sender = nil
    end
    local colorTyp = typ
    if typ == "TRADESKILLS" and isOtherCraft(text) then typ = "TRADESKILLS_OTHER" end
    local m = { typ = typ, text = text, t = time() }
    if plain(sender) and sender ~= "" then m.sender = sender end
    m.me = (typ == "WHISPER_INFORM" or typ == "BN_WHISPER_INFORM")
    if not m.me and plain(sender) and Ambiguate and UnitName then
        local short = Ambiguate(sender, "short")
        if short == UnitName("player") then m.me = true end
    end
    if plain(guid) and GetPlayerInfoByGUID then
        local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
        if ok and plain(class) then m.class = class end
    end
    if m.me and not m.class then
        local _, cls = UnitClass("player")
        m.class = cls
    end
    if typ:find("^BN_") then m.kind = "bnet"; m.bnet = bnetID end
    if typ:find("^MONSTER") or typ:find("^RAID_BOSS") then m.kind = "npc" end
    if typ == "CHANNEL" and type(channelIndex) == "number" and not isSecret(channelIndex) then
        m.channelIndex = channelIndex
        local short = plain(channelString) and channelString:match("^(%d+)%.") or tostring(channelIndex)
        m.tag = short
    else
        m.tag = TAGS[typ]
    end
    if typ == "CHANNEL" or typ == "COMMUNITIES_CHANNEL" then m.chan = chanName(args[9]) or chanName(channelString) end
    m.r, m.g, m.b = typeColor(colorTyp, m.channelIndex)
    m.sys = SYSTEMISH[typ] or not m.sender
    self:Store(m)
end

-- Nachricht ablegen: Verlauf, Ungelesen je Reiter, Neuzeichnen
function CW:Store(m)
    local log = self.log
    log[#log + 1] = m
    if #log > MAX_LOG then table.remove(log, 1) end
    -- Ungelesenes je Reiter
    for _, tab in ipairs(self:Tabs()) do
        if (tab.id ~= self.tab or self.collapsed) and inTab(m, tab) then
            self.unread[tab.id] = (self.unread[tab.id] or 0) + 1
        end
    end
    if self.collapsed then self:UpdateRail() end
    self:RenderSoon()
end

-- Verlauf über /reload (nur lesbare Nachrichten)
local function saveLog()
    local key = ns.CharKey and ns.CharKey() or "?"
    ns.global.chatwin = ns.global.chatwin or {}
    local out = {}
    local start = math.max(1, #CW.log - 150)
    for i = start, #CW.log do
        local m = CW.log[i]
        if plain(m.text) then
            out[#out + 1] = { typ = m.typ, text = m.text, sender = m.sender, class = m.class, tag = m.tag, kind = m.kind,
                me = m.me, sys = m.sys, r = m.r, g = m.g, b = m.b, t = m.t, channelIndex = m.channelIndex, chan = m.chan }
        end
    end
    ns.global.chatwin[key] = out
end

local function loadLog()
    local key = ns.CharKey and ns.CharKey() or "?"
    local saved = ns.global.chatwin and ns.global.chatwin[key]
    if type(saved) ~= "table" then return end
    for _, m in ipairs(saved) do
        m.old = true
        if m.typ == "TRADESKILLS" and isOtherCraft(m.text) then m.typ = "TRADESKILLS_OTHER" end
        CW.log[#CW.log + 1] = m
    end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------

-- Reiter-Knopf (bewusst KEIN sicherer Knopf: ein geschütztes Kind würde das ganze Fenster im Kampf sperren –
-- kein Einklappen, kein Verschieben)
local function railButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(RAIL_W - 8, 40)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.hl = K.Round(b, 8, nil, "BACKGROUND", 1)
    b.hl:Hide()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(20, 20)
    b.icon:SetPoint("TOP", 0, -5)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon:SetDesaturated(true)
    b.label = K.Text(b, "bold", 9, KP.dim)
    b.label:SetPoint("BOTTOM", 0, 4)
    b.label:SetWidth(RAIL_W - 12)
    b.label:SetJustifyH("CENTER")
    b.badge = K.Badge(b)
    b.badge:SetHeight(14)
    b.badge:SetPoint("TOPRIGHT", 3, 3)
    b.badge:Hide()
    function b:Paint()
        if self.key and CW.tab == self.key then
            self.hl:SetColor(K.Accent(0.15))
            self.hl:Show()
        elseif self:IsMouseOver() then
            self.hl:SetColor(1, 1, 1, 0.06)
            self.hl:Show()
        else
            self.hl:Hide()
        end
    end
    b:SetScript("OnEnter", function(self)
        self:Paint()
        local def = self.key and CW:TabById(self.key)
        if def then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L[def.label], 1, 1, 1)
            GameTooltip:AddLine(L["Rechtsklick: Reiter einstellen"], 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:Paint()
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function(self, button)
        if not self.key then return end
        if button == "RightButton" then CW:OpenEditor(self.key) else CW:SetTab(self.key) end
    end)
    K.Register(b)
    return b
end

-- kleiner Text-Knopf im Stil
local function textButton(parent, label, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w or 80, h or 20)
    b.panel = W.Panel(b, C.bgLight, C.border)
    b.text = W.Text(b, "bold", 10, nil, C.textDim)
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b:SetScript("OnEnter", function(self)
        self.panel:SetBorderColor(rgba(C.gold))
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tip, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self) self.panel:SetBorderColor(rgba(C.border)); GameTooltip:Hide() end)
    return b
end
CW.textButton = textButton

-- Zeichen-Knopf ohne Rahmen (–, +, ×)
local function glyphButton(parent, glyph, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 18, size or 18)
    b.text = W.Text(b, "bold", 15, nil, C.textDim)
    b.text:SetPoint("CENTER")
    b.text:SetText(glyph)
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(rgba(C.gold))
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tip, 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(rgba(C.textDim)); GameTooltip:Hide() end)
    return b
end
CW.glyphButton = glyphButton

local function tooltipKind(link)
    local kind = type(link) == "string" and link:match("^(%a+):")
    return kind == "item" or kind == "spell" or kind == "achievement" or kind == "quest" or kind == "currency"
        or kind == "battlepet"
end

-- Link-Klicks: über ZyborcUIHyperlinkHandler (HyperlinkHandler.xml, Blizzards ChatFrameTemplate) – dessen
-- OnHyperlinkClick ist Blizzards eigener Code. SetItemRef aus unserem Skript läuft "tainted" (Berufs-Links, Menüs).
-- Fehlt der Handler (Vorlage in Forever anders), alter Weg über SetItemRef.
local function linkHandler() return _G.ZyborcUIHyperlinkHandler end

local function setupLinkHandler()
    local hh = linkHandler()
    if not (hh and hh.SetHyperlinkPropagateToParent) then return nil end
    if hh.fuiSetup then return hh end
    hh.fuiSetup = true
    hh:SetScript("OnHyperlinkEnter", function(_, link)
        if tooltipKind(link) then
            GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
            if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() end
        end
    end)
    hh:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
    return hh
end

local function wireLinks(fr)
    if setupLinkHandler() then
        fr:SetHyperlinkPropagateToParent(true)
        return
    end
    fr:SetScript("OnHyperlinkClick", function(_, link, text, button)
        if SetItemRef then ns:Try("chatwin.link", SetItemRef, link, text, button, ChatFrame1) end
    end)
    fr:SetScript("OnHyperlinkEnter", function(self, link)
        if tooltipKind(link) then
            GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
            if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() end
        end
    end)
    fr:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
end

-- für das Flüsterfenster (Chat.lua): gleicher Link-Weg wie hier
CW.WireLinks = wireLinks
CW.LinkHandler = setupLinkHandler

-- Zeile mit anklickbaren Links (Gegenstände, Spieler, Quests …)
local function linkFrame(parent)
    local fr = CreateFrame("Frame", nil, parent)
    fr:SetHyperlinksEnabled(true)
    fr.text = W.Text(fr, "text", 13, nil, C.text)
    fr.text:SetPoint("TOPLEFT")
    fr.text:SetJustifyH("LEFT")
    fr.text:SetWordWrap(true)
    fr.text:SetSpacing(2)
    -- Uhrzeit der Meldungen in eigener Spalte links (hängender Einzug: umgebrochene Zeilen bleiben bündig)
    fr.time = K.Text(fr, "mono", 9, KP.faint)
    fr.time:Hide()
    wireLinks(fr)
    return fr
end

-- Höhe einer Textzeile. GetStringHeight liefert direkt nach SetText manchmal nur EINE Zeile (Rahmen noch nicht
-- angeordnet) oder einen geheimen Wert → zusätzlich aus der ungebrochenen Breite schätzen, das Größere zählt.
-- sichtbare Zeichen eines Chat-Texts (Farb-/Link-Codes raus, Symbole ≈ 2 Zeichen, UTF-8 zählt je Zeichen einmal)
local function visibleLength(s)
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
        :gsub("|T.-|t", "WW"):gsub("|A.-|a", "WW"):gsub("|n", "\n")
    local _, n = s:gsub("[^\128-\191]", "")
    return n
end

-- Im Kampf (Instanz) sind ALLE Textmaße geheim (gemessen 30.11.) → Zeilen aus der Zeichenzahl schätzen,
-- bewusst etwas großzügig (lieber Luft unten als abgeschnitten). Liefert Höhe und ob sie echt gemessen ist.
local function estimateHeight(text, size, avail)
    if not plain(text) or not avail or avail <= 20 then return size + 2, false end
    local lines = 0
    for part in (text:gsub("|n", "\n") .. "\n"):gmatch("(.-)\n") do
        lines = lines + math.max(1, math.ceil(visibleLength(part) * size * 0.56 / avail))
    end
    return math.max(1, lines) * (size + 2) - 2, false
end

local function bodyHeight(b, size, avail, text)
    local okH, th = pcall(b.text.GetStringHeight, b.text)
    local ok, uw = pcall(b.text.GetUnboundedStringWidth, b.text)
    th = okH and K.plainNumber(th) or 0
    uw = ok and K.plainNumber(uw) or 0
    if th <= 0 or uw <= 0 then return estimateHeight(text, size, avail) end
    if avail and avail > 20 then
        local lines = math.max(1, math.ceil(uw / avail))
        th = math.max(th, lines * (size + 2) - 2)
    end
    return th, true
end

local function headerFrame(parent)
    local h = CreateFrame("Frame", nil, parent)
    h:SetHeight(18)
    h:SetHyperlinksEnabled(true)
    h.avatar = h:CreateTexture(nil, "ARTWORK")
    h.avatar:SetSize(AVATAR, AVATAR)
    h.avatar:SetPoint("TOPLEFT", 0, 0)
    h.name = W.Text(h, "bold", 13, nil, C.text)
    h.name:SetPoint("TOPLEFT", AVATAR + 8, 0)
    h.tag = CreateFrame("Frame", nil, h)
    h.tag:SetHeight(14)
    h.tag.bg = K.Round(h.tag, 6, { 1, 1, 1, 0.07 }, "BACKGROUND", 1)
    h.tag.text = K.Text(h.tag, "monoBold", 8, KP.dim)
    h.tag.text:SetPoint("CENTER", 0, 0)
    function h.tag:SetLabel(t)
        self.text:SetText(t)
        -- Textbreite ist im Kampf (Instanz) GEHEIM, gemessen 30.11. → dann aus der Zeichenzahl schätzen (Mono 8 ≈ 5 px)
        local ok, sw = pcall(self.text.GetStringWidth, self.text)
        sw = ok and K.plainNumber(sw) or 0
        if sw <= 0 then sw = #(t or "") * 5 end
        self:SetWidth(math.max(14, math.ceil(sw) + 10))
    end
    h.tag:SetPoint("LEFT", h.name, "RIGHT", 7, 0)
    h.time = K.Text(h, "mono", 9, KP.faint)
    wireLinks(h)
    return h
end

function CW:Build()
    if self.frame then return self.frame end
    local o = opt()
    local hh = setupLinkHandler()
    local f = CreateFrame("Frame", "ZyborcUI_ChatWindow", hh or UIParent)
    f:SetFrameStrata("LOW")
    f:SetSize(o.width or 520, o.height or 320)
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(340, 160, 1200, 900) end
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    -- runde Fläche (Deckkraft einstellbar), Rand nur als Linie – scheint bei Halbtransparenz nicht durch
    f.bg = K.Round(f, 12, nil, "BACKGROUND", -6)
    f.bg:SetColor(KP.bg[1], KP.bg[2], KP.bg[3], o.alpha or 0.85)
    f.stroke = K.Stroke(f, 12, KP.strokeHi, "BORDER", 0)

    -- Leiste links (eingesetzte Fläche)
    local rail = CreateFrame("Frame", nil, f)
    rail:SetPoint("TOPLEFT", 5, -5)
    rail:SetPoint("BOTTOMLEFT", 5, 5)
    rail:SetWidth(RAIL_W)
    rail.bg = K.Round(rail, 9, { 1, 1, 1, 0.035 }, "BACKGROUND", 1)
    f.rail, f.railButtons = rail, {}
    -- Reiter passen sich der Fensterhöhe an (sonst ragten sie unten heraus, gemessen 26.11.)
    rail:SetScript("OnSizeChanged", function() CW:LayoutRail() end)
    -- unten: neuer Reiter + Flüsterfenster
    local add = K.IconButton(rail, "plus", 22, 12, L["Neuer Reiter"])
    add:SetPoint("BOTTOMLEFT", 3, 5)
    add:SetScript("OnClick", function() CW:AddTab() end)
    f.addButton = add
    local msg = K.Button(rail, L["Chats"], RAIL_W - 30, "ghost", 22)
    msg.label:SetFont(T.font.bold, 9, "")
    msg:SetPoint("BOTTOMRIGHT", -3, 5)
    K.Tip(msg, L["Flüsterfenster öffnen"])
    msg:SetScript("OnClick", function() if ns.Messenger then ns.Messenger:Toggle() end end)

    -- Nachrichten
    local scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", rail, "TOPRIGHT", 12, -6)
    scroll:SetPoint("BOTTOMRIGHT", -28, 10)   -- rechts Platz für „–“ (lag sonst über dem Text)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(10, 10)
    -- Link-Klicks der Zeilen bis zum Handler durchreichen (jede Ebene, sicherheitshalber)
    if hh then
        for _, fr in ipairs({ f, scroll, content }) do fr:SetHyperlinkPropagateToParent(true) end
    end
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        if IsControlKeyDown() then CW:SetFontSize((opt().fontSize or 13) + delta) return end   -- Strg+Mausrad = Schrift
        -- blättert nachrichtenweise (die Anordnung hängt unten fest, siehe LayoutRows)
        CW:ScrollBy(delta * (IsShiftKeyDown() and 100000 or 3))
    end)
    scroll:SetScript("OnSizeChanged", function() CW:RenderSoon() end)
    f.scroll, f.content = scroll, content
    f.headers, f.bodies = {}, {}
    f.empty = K.Text(f, "text", 12, KP.dim)
    f.empty:SetJustifyH("CENTER")
    f.empty:SetPoint("CENTER", scroll, "CENTER")
    f.empty:SetWidth(260)
    f.empty:SetWordWrap(true)
    f.empty:Hide()

    -- "Neue Nachrichten" beim Hochscrollen
    local chip = CreateFrame("Button", nil, f)
    chip:SetSize(140, 22)
    chip:SetPoint("BOTTOM", scroll, "BOTTOM", 0, 6)
    chip:SetFrameLevel(scroll:GetFrameLevel() + 10)
    chip.bg = K.Round(chip, 11, nil, "BACKGROUND", 1)
    local ct = K.Text(chip, "bold", 11, KP.onAccent)
    ct:SetPoint("CENTER")
    ct:SetText(L["Neue Nachrichten"])
    function chip:Paint() self.bg:SetColor(K.Accent()) end
    K.Register(chip)
    chip:Paint()
    chip:SetScript("OnClick", function() CW:ScrollToBottom() end)
    chip:Hide()
    f.newChip = chip

    -- Einklappen (oben rechts) und eingeklappte Leiste
    local col = K.IconButton(f, "minus", 22, 12, L["Einklappen"])
    col:SetPoint("TOPRIGHT", -5, -5)
    col:SetFrameLevel(scroll:GetFrameLevel() + 12)
    col:SetScript("OnClick", function() CW:SetCollapsed(true) end)
    f.collapseButton = col
    local mini = CreateFrame("Button", nil, f)
    mini:SetAllPoints()
    mini:SetFrameLevel(scroll:GetFrameLevel() + 14)
    mini.icon = mini:CreateTexture(nil, "ARTWORK")
    mini.icon:SetSize(16, 16)
    mini.icon:SetPoint("LEFT", 10, 0)
    mini.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    mini.label = K.Text(mini, "bold", 11, KP.text)
    mini.label:SetPoint("LEFT", mini.icon, "RIGHT", 7, 0)
    mini.badge = K.Badge(mini)
    mini.badge:SetPoint("LEFT", mini.label, "RIGHT", 8, 0)
    mini.badge:Hide()
    mini.plus = K.Icon(mini, "plus", 12, KP.dim)
    mini.plus:SetPoint("RIGHT", -11, 0)
    mini:SetScript("OnEnter", function(self) self.plus:SetVertexColor(K.rgba(KP.text)) end)
    mini:SetScript("OnLeave", function(self) self.plus:SetVertexColor(K.rgba(KP.dim)) end)
    mini:SetScript("OnClick", function() CW:SetCollapsed(false) end)
    mini:Hide()
    f.mini = mini

    -- Größe ändern (Ecke unten rechts)
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    grip:SetFrameLevel(scroll:GetFrameLevel() + 12)
    local gt = grip:CreateTexture(nil, "OVERLAY")
    gt:SetAllPoints()
    gt:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    gt:SetVertexColor(K.rgba(KP.faint))
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        local oo = opt()
        oo.width, oo.height = math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5)
        CW:Render()
    end)
    f.grip = grip

    ns:RegisterMover(f, "chatwin", { "BOTTOMLEFT", "BOTTOMLEFT", 20, 150 }, L["Chat"])
    ns:DragToMove(f, { f, f.rail or rail }, "chatwin")   -- am Rand oder an der Reiterleiste ziehen
    self.frame = f
    return f
end

-- Reiter-Knöpfe anlegen/belegen
function CW:RebuildRail()
    local f = self.frame
    if not f then return end
    local tabs = self:Tabs()
    for i, def in ipairs(tabs) do
        local b = f.railButtons[i] or railButton(f.rail)
        f.railButtons[i] = b
        b.key = def.id
        b:Show()
    end
    for i = #tabs + 1, #f.railButtons do
        f.railButtons[i]:Hide()
        f.railButtons[i].key = nil
    end
    self:RefreshRail()
end

function CW:RefreshRail()
    local f = self.frame
    if not f then return end
    local tabs = self:Tabs()
    for i, def in ipairs(tabs) do
        local b = f.railButtons[i]
        if b and b.key == def.id then
            b.icon:SetTexture(def.icon or (ICON .. "INV_Misc_QuestionMark"))
            b.label:SetText(L[def.label or "?"])
        end
    end
    f.addButton:SetShown(#tabs < MAX_TABS)
    if not self:TabById(self.tab) then self.tab = tabs[1] and tabs[1].id end
    self:LayoutRail()
    self:UpdateRail()
end

function CW:LayoutRail()
    local f = self.frame
    if not f then return end
    local n = 0
    for _, b in ipairs(f.railButtons) do if b:IsShown() and b.key then n = n + 1 end end
    if n == 0 then return end
    local avail = (f.rail:GetHeight() or 200) - 8 - 32   -- unten Platz für "+" und "Chats"
    local h = math.max(20, math.min(42, math.floor(avail / n)))
    local small = h < 34
    local i = 0
    for _, b in ipairs(f.railButtons) do
        if b:IsShown() and b.key then
            i = i + 1
            b:ClearAllPoints()
            b:SetPoint("TOP", 0, -4 - (i - 1) * h)
            b:SetHeight(h - 2)
            b.label:SetShown(not small)
            b.icon:ClearAllPoints()
            if small then b.icon:SetPoint("CENTER") else b.icon:SetPoint("TOP", 0, -4) end
        end
    end
end

function CW:SetTab(key)
    if not self:TabById(key) then return end
    self.tab = key
    self.unread[key] = 0
    self.atBottom = true   -- neuer Reiter zeigt immer die neuesten Nachrichten (auch nach dem Nachmessen)
    self:UpdateRail()
    self:Render()
    self:ScrollToBottom()
    if self.editor and self.editor:IsShown() then self:OpenEditor(key) end
end

function CW:UpdateRail()
    local f = self.frame
    if not f then return end
    for _, b in ipairs(f.railButtons) do
        if b.key then
            local active = b.key == self.tab
            b:Paint()
            b.icon:SetDesaturated(not active)
            b.label:SetTextColor(K.rgba(active and KP.text or KP.dim))
            local n = self.unread[b.key] or 0
            if n > 0 and not active then
                b.badge:SetLabel(n > 99 and "99+" or n)
                b.badge:Show()
            else
                b.badge:Hide()
            end
        end
    end
    -- eingeklappt: aktueller Reiter + neue Nachrichten darin
    local def = self:TabById(self.tab)
    if def then
        f.mini.icon:SetTexture(def.icon)
        f.mini.label:SetText(L[def.label])
    end
    local n = self.unread[self.tab] or 0
    if self.collapsed and n > 0 then
        f.mini.badge:SetLabel(string.format(L["%s neu"], n > 99 and "99+" or n))
        f.mini.badge:Show()
    else
        f.mini.badge:Hide()
    end
end

-- Einklappen wie ein Akkordeon: nur noch eine schmale Leiste (Reiter + Zähler), Klick klappt wieder auf.
-- auto = bei Kampfbeginn eingeklappt (klappt nach dem Kampf von selbst wieder auf).
function CW:SetCollapsed(on, auto)
    local f = self.frame
    if not f then return end
    on = on and true or false
    if on == (self.collapsed or false) then
        if not on then self.autoCollapsed = false end
        return
    end
    self.collapsed = on
    self.autoCollapsed = on and auto and true or false
    if not auto then opt().collapsed = on end
    local o = opt()
    -- unten festhalten (Eingabezeile hängt darunter): Anker auf BOTTOMLEFT umrechnen, gleiche Stelle
    local l, b = f:GetLeft(), f:GetBottom()
    if l and b then
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    end
    if on then
        if f.SetResizeBounds then f:SetResizeBounds(200, 24, 1200, 900) end
        f:SetHeight(28)
        self.unread[self.tab] = 0
    else
        if f.SetResizeBounds then f:SetResizeBounds(340, 160, 1200, 900) end
        f:SetHeight(o.height or 320)
        self.unread[self.tab] = 0
    end
    f.rail:SetShown(not on)
    f.scroll:SetShown(not on)
    f.grip:SetShown(not on)
    f.collapseButton:SetShown(not on)
    f.mini:SetShown(on)
    if on then f.newChip:Hide(); f.empty:Hide() end
    if not on then
        self:Render()
        self:ScrollToBottom()
    end
    self:UpdateRail()
end

-- Schriftgröße direkt am Fenster (Strg+Mausrad, Knöpfe im Reiter-Fenster); gilt auch für die Eingabezeile
function CW:SetFontSize(n)
    n = math.max(10, math.min(20, math.floor((tonumber(n) or 13) + 0.5)))
    opt().fontSize = n
    self:ApplyEditFont()
    self:Render()
    self:RefreshEditor()
end

function CW:ApplyEditFont()
    if not active() then return end
    Undo.Run("chatwin.blizzard", function()
        for i = 1, (NUM_CHAT_WINDOWS or 10) do
            local cf = _G["ChatFrame" .. i]
            local eb = cf and (cf.editBox or _G["ChatFrame" .. i .. "EditBox"])
            if eb and eb.SetFont then
                Undo.Change(eb, "font", function(o) o:SetFont(T.font.text, opt().fontSize or 13, "") end)
            end
        end
    end)
end

local railPending
function CW:UpdateRailSoon()
    if railPending then return end
    railPending = true
    C_Timer.After(0.25, function()
        railPending = false
        CW:UpdateRail()
    end)
end

function CW:ScrollToBottom()
    local f = self.frame
    if not f then return end
    self.atBottom, self.pinMsg, self.pendingNew = true, nil, false
    f.newChip:Hide()
    self:LayoutRows()
end

local pending
function CW:RenderSoon()
    if pending or not (self.frame and self.frame:IsShown()) then return end
    pending = true
    C_Timer.After(0.12, function()
        pending = false
        CW:Render()
    end)
end

local function displayName(m)
    local n = m.sender or "?"
    if not m.bnet and Ambiguate and plain(n) then n = Ambiguate(n, "short") end
    local r, g, b = classColor(m.class)
    if r and plain(n) then
        n = string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, n)
    end
    -- Spieler-Link: Klick = Flüstern/Menü wie im Blizzard-Chat
    if plain(m.sender) and not m.bnet and m.kind ~= "npc" then
        return "|Hplayer:" .. m.sender .. "|h" .. n .. "|h"
    end
    return n
end

-- Abstand ÜBER Zeile i (zur Zeile i-1): Text→Text 4, Text→Kopf 4+6, Kopf→Text 0
local function gapAbove(f, i)
    if i <= 1 then return 0 end
    local prev, r = f.rows[i - 1], f.rows[i]
    return (prev.fixed and 0 or 4) + (r.gap > 0 and r.gap or 0)
end

local function regionOf(r) return r.fixed and r.obj or r.obj.text end

-- Anordnung wie Blizzards Chat: EINE Zeile (die neueste bzw. beim Hochblättern die gemerkte Nachricht) hängt am
-- unteren Rand, alles andere hängt per Anker daran – ältere darüber, neuere darunter (abgeschnitten). WoW löst die
-- Umbrüche beim Zeichnen selbst auf; Lua muss weder Zeilen- noch Gesamthöhe kennen. In Instanzen sind Textmaße
-- und Positionen GEHEIM (gemessen 30.11.) – jede Rechnung damit schnitt unten ab oder ließ Luft.
function CW:LayoutRows()
    local f = self.frame
    if not (f and f.rows) then return end
    local n = f.rowCount or 0
    if n == 0 then return end
    -- welche Zeile unten hängt
    local p
    if self.atBottom ~= false or not self.pinMsg then
        p = n
    else
        for i = n, 1, -1 do
            if not f.rows[i].fixed and f.rows[i].msg == self.pinMsg then p = i break end
        end
        if not p then p, self.atBottom, self.pinMsg = n, true, nil end
    end
    for i = 1, n do
        local r = f.rows[i]
        r.obj:ClearAllPoints()
        if not r.fixed then r.obj.text:ClearAllPoints() end
    end
    local pr = f.rows[p]
    regionOf(pr):SetPoint("BOTTOMLEFT", f.content, "BOTTOMLEFT", pr.x, 4)
    for i = p - 1, 1, -1 do   -- ältere nach oben
        local r, below = f.rows[i], f.rows[i + 1]
        regionOf(r):SetPoint("BOTTOMLEFT", regionOf(below), "TOPLEFT", r.x - below.x, gapAbove(f, i + 1))
    end
    for i = p + 1, n do       -- neuere nach unten (beim Hochblättern unsichtbar)
        local r, above = f.rows[i], f.rows[i - 1]
        regionOf(r):SetPoint("TOPLEFT", regionOf(above), "BOTTOMLEFT", r.x - above.x, -gapAbove(f, i))
    end
    for i = 1, n do
        local r = f.rows[i]
        if r.fixed then
            r.obj:SetPoint("RIGHT", f.content, "RIGHT", 0, 0)
            r.obj:SetHeight(r.fixed)
        else
            -- Rahmen (Klickfläche für Links) folgt dem Text, nicht umgekehrt
            r.obj:SetPoint("TOPLEFT", r.obj.text, "TOPLEFT", 0, 0)
            r.obj:SetPoint("BOTTOMRIGHT", r.obj.text, "BOTTOMRIGHT", 0, -2)
        end
    end
end

-- Mausrad: steps > 0 = ältere Nachrichten. Nach oben nur so weit, bis die älteste Nachricht oben ankommt
-- (dafür reicht eine Schätzung – liegt sie daneben, bleibt höchstens etwas Luft oder die älteste Zeile knapp verdeckt).
function CW:ScrollBy(steps)
    local f = self.frame
    if not (f and f.rows) or (f.rowCount or 0) == 0 then return end
    local bodies = {}
    for i = 1, f.rowCount do
        if not f.rows[i].fixed then bodies[#bodies + 1] = i end
    end
    local cur = #bodies
    if self.atBottom == false and self.pinMsg then
        for k = #bodies, 1, -1 do
            if f.rows[bodies[k]].msg == self.pinMsg then cur = k break end
        end
    end
    -- unterste erlaubte Nachricht beim Hochblättern: ab hier ist das Fenster über ihr (geschätzt) voll
    local okV, viewH = pcall(f.scroll.GetHeight, f.scroll)
    viewH = okV and K.plainNumber(viewH) or 0
    local minK, cum = #bodies, 4
    for i = 1, f.rowCount do
        local r = f.rows[i]
        cum = cum + gapAbove(f, i) + (r.fixed or (bodyHeight(r.obj, r.size, r.avail, r.text)))
        if not r.fixed and cum >= viewH - 8 then
            for k = 1, #bodies do
                if bodies[k] == i then minK = k break end
            end
            break
        end
    end
    local new = math.max(math.min(minK, #bodies), math.min(#bodies, cur - steps))
    if new >= #bodies then
        self:ScrollToBottom()
        return
    end
    self.atBottom, self.pinMsg = false, f.rows[bodies[new]].msg
    f.newChip:SetShown(self.pendingNew and true or false)
    self:LayoutRows()
end

function CW:Render()
    local f = self.frame
    if not (f and f:IsShown()) or self.collapsed then return end
    local o = opt()
    local def = self:TabById(self.tab)
    local combat = def and def.kind == "combat"
    local width = f.scroll:GetWidth()
    if not width or width < 50 then return end
    -- Inhalt = sichtbare Fläche; die Zeilen hängen unten daran (kein Bildlauf über die Höhe mehr)
    local okV, viewH = pcall(f.scroll.GetHeight, f.scroll)
    viewH = okV and K.plainNumber(viewH) or 0
    f.content:SetSize(width, math.max(10, viewH))
    f.scroll:SetVerticalScroll(0)
    local fs = o.fontSize or 13
    local wasBottom = self.atBottom ~= false
    -- Nachrichten des Reiters (neueste zuletzt)
    local list = {}
    local src = combat and self.combatLines or self.log
    for i = #src, 1, -1 do
        local m = src[i]
        if combat or inTab(m, def) then
            table.insert(list, 1, m)
            if #list >= MAX_RENDER then break end
        end
    end
    local hi, bi, ri = 0, 0, 0
    f.rows = f.rows or {}
    local function addRow(obj, x, gap, fixed, size, avail, msg, text)
        ri = ri + 1
        local r = f.rows[ri] or {}
        f.rows[ri] = r
        r.obj, r.x, r.gap, r.fixed, r.size, r.avail, r.msg, r.text = obj, x, gap, fixed, size, avail, msg, text
    end
    -- Spalte, in der der Nachrichtentext beginnt: mit Symbolen hinter dem Symbol, sonst hinter der Uhrzeit
    local sysSize = math.max(9, fs - 1)
    local timeCol = 0
    if o.timestamps then
        f.timeProbe = f.timeProbe or K.Text(f.content, "mono", 9, KP.faint)
        f.timeProbe:SetText("00:00")
        f.timeProbe:Hide()
        local tw = f.timeProbe:GetStringWidth()
        timeCol = (type(tw) == "number" and not isSecret(tw) and tw > 0 and math.ceil(tw) or 28) + 8
    end
    local textCol = o.avatars and math.max(AVATAR + 8, timeCol) or 0
    local prev
    for _, m in ipairs(list) do
        local grouped = prev and not m.sys and not prev.sys and prev.sender == m.sender and prev.typ == m.typ
            and (m.t or 0) - (prev.t or 0) <= GROUP_SECONDS
        local x = m.sys and (o.avatars and textCol or timeCol) or textCol
        if not m.sys and not grouped then
            hi = hi + 1
            local h = f.headers[hi] or headerFrame(f.content)
            f.headers[hi] = h
            addRow(h, 0, 6, fs + 4)
            h.avatar:SetShown(o.avatars)
            if o.avatars then setAvatar(h.avatar, m.class, m.kind) end
            h.name:ClearAllPoints()
            h.name:SetPoint("TOPLEFT", o.avatars and textCol or 0, 0)
            pcall(h.name.SetFont, h.name, T.font.bold, fs, "")
            pcall(h.name.SetText, h.name, displayName(m))
            if not m.class then h.name:SetTextColor(m.r or 1, m.g or 1, m.b or 1) else h.name:SetTextColor(rgba(C.text)) end
            if m.tag then
                h.tag:SetLabel(m.tag)
                h.tag.text:SetTextColor(m.r or 1, m.g or 1, m.b or 1)
                h.tag:Show()
            else
                h.tag:Hide()
            end
            h.time:ClearAllPoints()
            h.time:SetPoint("LEFT", m.tag and h.tag or h.name, "RIGHT", 6, 0)
            h.time:SetText(o.timestamps and date("%H:%M", m.t or time()) or "")
            h:SetAlpha(m.old and 0.6 or 1)
            h:Show()
        end
        bi = bi + 1
        local b = f.bodies[bi] or linkFrame(f.content)
        f.bodies[bi] = b
        local size = m.sys and sysSize or fs
        pcall(b.text.SetFont, b.text, T.font.text, size, "")
        b.text:SetWidth(width - x)
        local text = m.text
        if m.sys and m.sender and plain(m.sender) and plain(text) then
            local who = Ambiguate and Ambiguate(m.sender, "short") or m.sender
            if text:find("%s", 1, true) then
                -- NPC-/Boss-Emotes: Platzhalter für den Namen ("%s attempts to run away in fear!")
                text = text:gsub("%%s", (who:gsub("%%", "%%%%")), 1)
            elseif m.typ == "EMOTE" or m.typ == "MONSTER_EMOTE" then
                text = who .. " " .. text
            end
        end
        if ns.Messenger and ns.Messenger.DisplayText then text = ns.Messenger.DisplayText(text) end   -- {Stern} → Symbol
        if not pcall(b.text.SetText, b.text, text) then b.text:SetText("") end
        b.text:SetTextColor(m.r or 1, m.g or 1, m.b or 1)
        -- Meldungen: Uhrzeit gedämpft in der Spalte links, auf Höhe der ersten Textzeile
        b.time:ClearAllPoints()
        if m.sys and o.timestamps then
            b.time:SetPoint("TOPLEFT", b, "TOPLEFT", -x, -math.max(0, math.floor((size - 9) / 2)))
            b.time:SetText(date("%H:%M", m.t or time()))
            b.time:Show()
        else
            b.time:Hide()
        end
        b:SetAlpha(m.old and 0.6 or 1)
        b:Show()
        addRow(b, x, 0, nil, size, width - x, m, text)
        prev = m
    end
    for i = hi + 1, #f.headers do f.headers[i]:Hide() end
    for i = bi + 1, #f.bodies do f.bodies[i]:Hide() end
    f.rowCount = ri
    self:LayoutRows()
    f.empty:SetText(combat and (not self.combatHooked and L["Blizzards Kampflog wurde nicht gefunden."]
            or self.combatFeedOk == false and L["Forever lässt die Kampfzeilen nicht einschalten – hier erscheinen nur Erfahrung/Ruf."]
            or L["Noch keine Kampflog-Zeilen."])
        or L["Noch keine Nachrichten in diesem Reiter. Rechtsklick auf den Reiter: einstellen, was er zeigt."])
    f.empty:SetShown(#list == 0)
    if wasBottom then
        self:ScrollToBottom()
    else
        self.pendingNew = true
        f.newChip:Show()
    end
end

---------------------------------------------------------------------------
-- Reiter einstellen (Rechtsklick auf einen Reiter, "+" für neu): Name, Symbol, Nachrichtenarten, Kanäle
-- (auch beitreten/verlassen), Reihenfolge, Löschen.
---------------------------------------------------------------------------

-- Bausteine im modernen Stil (ConfigKit.lua): Kästchen, Abschnittstitel

local function checkBox(parent, onClick)
    local st = {}
    local b
    b = K.Checkbox(parent, "", function() return st.on end, function(v)
        st.on = v and true or false
        onClick(b, st.on)
    end)
    b.text = b.label
    function b:SetChecked(v) st.on = v and true or false; self:Paint() end
    return b
end

local function sectionTitle(parent, text)
    local t = K.Text(parent, "bold", 13, KP.text)
    t:SetText(text)
    return t
end

-- beigetretene Kanäle: { {index, name}, … }
local function joinedChannels()
    local out = {}
    if not GetChannelList then return out end
    local list = { GetChannelList() }
    for i = 1, #list, 3 do
        local id, name = list[i], list[i + 1]
        if type(id) == "number" and plain(name) then out[#out + 1] = { id = id, name = name } end
    end
    return out
end

local EDIT_W = 360

-- Symbol-Kachel (Reiter-Auswahl, Symbol-Raster): dunkle runde Fläche, Rand in Akzentfarbe = gewählt
local function iconTile(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.surface = K.Surface(b, size >= 32 and 8 or 6, KP.deep, KP.stroke, "BACKGROUND", 1)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    local inset = size >= 32 and 5 or 3
    b.tex:SetPoint("TOPLEFT", inset, -inset)
    b.tex:SetPoint("BOTTOMRIGHT", -inset, inset)
    b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    function b:Paint()
        if self.selected then self.surface:SetStroke(K.Accent())
        else self.surface:SetStroke(K.rgba(self.hover and KP.dim or KP.stroke)) end
        self.tex:SetDesaturated(not self.selected and not self.hover and self.dimUnselected or false)
    end
    b:HookScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    b:HookScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    K.Register(b)
    return b
end

-- Editor-Instanz: als eigenes Fenster neben dem Chat (Rechtsklick) oder eingebettet in die Addon-Einstellungen
-- (Seite "Chat-Reiter", dann als Karte mit Reiter-Auswahl oben). e.editing = Reiter-ID in Bearbeitung.
-- Aufbau einmal hier, Anordnung (Breite, Höhe je nach Kanälen) in CW:RefreshEditorFrame.
CW.editors = {}

local function buildEditor(parent, embedded)
    local e = CreateFrame("Frame", (not embedded) and "ZyborcUI_ChatTabEditor" or nil, parent)
    e.embedded = embedded
    e:SetWidth(EDIT_W)
    e:SetHeight(200)
    if not embedded then
        e:SetFrameStrata("MEDIUM")
        e:SetClampedToScreen(true)
        e:EnableMouse(true)
        K.Shadow(e, 12, 22, 0.5, -5)
        K.Surface(e, 12, KP.bg, KP.strokeHi, "BACKGROUND", -6)
        tinsert(UISpecialFrames, "ZyborcUI_ChatTabEditor")
        e.title = K.Text(e, "bold", 14, KP.text)
        e.title:SetText(L["Reiter einstellen"])
        local close = K.IconButton(e, "close", 26, 14)
        close:SetPoint("TOPRIGHT", -10, -10)
        close:SetScript("OnClick", function() e:Hide() end)
    else
        K.Surface(e, 12, KP.card, KP.stroke, "BACKGROUND", -6)
        -- Reiter-Auswahl (wie die Leiste: Symbol, Klick = bearbeiten) + neuer Reiter
        e.pick = {}
        for i = 1, MAX_TABS do
            local b = iconTile(e, 36)
            b:SetScript("OnClick", function(self) e.editing = self.id; CW:RefreshEditor() end)
            b:SetScript("OnEnter", function(self)
                local def = CW:TabById(self.id)
                if def then
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:SetText(L[def.label], 1, 1, 1)
                    GameTooltip:Show()
                end
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            e.pick[i] = b
        end
        e.pickAdd = K.IconButton(e, "plus", 36, 16, L["Neuer Reiter"])
        e.pickAdd:SetScript("OnClick", function() CW:AddTab(e) end)
        e.pickLine = K.Line(e, KP.stroke)
        e.pickLine:SetHeight(1)
        -- in den Einstellungen: Breite kommt von der Seite
        function e:OnWidth() CW:RefreshEditorFrame(self) end
    end

    -- Name
    e.nameLabel = K.Text(e, "text", 12, KP.dim)
    e.nameLabel:SetText(L["Name"])
    e.nameBox = K.Input(e, 220, 30)
    e.name = e.nameBox.edit
    e.name:SetMaxLetters(40)
    e.name:HookScript("OnTextChanged", function(self, user)
        if not user then return end
        local def = CW:TabById(e.editing)
        local t = self:GetText()
        if def and t ~= "" then
            def.label = t
            CW:RefreshRail()
            for _, ed in ipairs(CW.editors) do
                if ed ~= e and ed:IsShown() and ed.pick then CW:RefreshEditorFrame(ed) end
            end
        end
    end)
    e.name:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    -- Symbole
    e.iconLabel = K.Text(e, "text", 12, KP.dim)
    e.iconLabel:SetText(L["Symbol"])
    e.icons = {}
    for i, name in ipairs(ICONS) do
        local b = iconTile(e, 28)
        b.dimUnselected = true
        b.tex:SetTexture(ICON .. name)
        b.path = ICON .. name
        b:SetScript("OnClick", function(self)
            local def = CW:TabById(e.editing)
            if def then
                def.icon = self.path
                CW:RefreshRail()
                CW:RefreshEditor()
            end
        end)
        e.icons[i] = b
    end
    e.sep1 = K.Line(e, KP.stroke)
    e.sep1:SetHeight(1)

    -- Nachrichtenarten
    e.catTitle = sectionTitle(e, L["Nachrichten"])
    e.cats = {}
    for i, c in ipairs(CATS) do
        local b = checkBox(e, function(_, on)
            local def = CW:TabById(e.editing)
            if not def then return end
            def.cats = def.cats or {}
            -- Kategorien mit defaultFrom brauchen ein ausdrückliches false, sonst folgen sie wieder der anderen
            if c.defaultFrom then def.cats[c.key] = on and true or false else def.cats[c.key] = on or nil end
            CW:Render()
        end)
        b.text:SetText(L[c.label])
        e.cats[i] = b
    end
    e.combatNote = K.Text(e, "text", 12, KP.dim)
    e.combatNote:SetWordWrap(true)
    e.combatNote:SetJustifyV("TOP")
    e.combatNote:SetText(L["Dieser Reiter zeigt die Zeilen aus Blizzards Kampflog (dessen Filter gelten weiter, ZyborcUI liest das Kampflog nicht selbst)."])

    -- Kanäle (dynamisch)
    e.chanTitle = sectionTitle(e, L["Kanäle"])
    e.chans = {}
    e.joinBox = K.Input(e, 200, 30, false, L["Kanalname …"])
    e.join = e.joinBox.edit
    e.join:SetScript("OnEnterPressed", function(self) CW:JoinChannel(self:GetText(), e); self:SetText(""); self:ClearFocus() end)
    e.joinButton = K.Button(e, L["Beitreten"], nil, "secondary"):Fit(96)
    e.joinButton:SetScript("OnClick", function() CW:JoinChannel(e.join:GetText(), e); e.join:SetText(""); e.join:ClearFocus() end)
    e.sep2 = K.Line(e, KP.stroke)
    e.sep2:SetHeight(1)

    -- Schriftgröße (gilt für das ganze Fenster)
    e.fontLabel = K.Text(e, "text", 12, KP.dim)
    e.fontLabel:SetText(L["Schriftgröße"])
    e.fontMinus = K.IconButton(e, "minus", 28, 14, L["Kleiner"])
    e.fontMinus:SetScript("OnClick", function() CW:SetFontSize((opt().fontSize or 13) - 1) end)
    e.fontValue = K.Text(e, "monoBold", 12, KP.text)
    e.fontValue:SetJustifyH("CENTER")
    e.fontValue:SetWidth(28)
    e.fontPlus = K.IconButton(e, "plus", 28, 14, L["Größer"])
    e.fontPlus:SetScript("OnClick", function() CW:SetFontSize((opt().fontSize or 13) + 1) end)
    e.fontHint = K.Text(e, "text", 11, KP.faint)
    e.fontHint:SetText(L["auch Strg+Mausrad"])

    -- unten: Reihenfolge, Löschen, alle Reiter zurücksetzen
    e.up = K.IconButton(e, "chevron", 30, 16, L["Reiter nach vorne"])
    e.up.icon:SetTexCoord(0, 1, 1, 0)
    e.up:SetScript("OnClick", function() CW:MoveTab(e.editing, -1) end)
    e.down = K.IconButton(e, "chevron", 30, 16, L["Reiter nach hinten"])
    e.down:SetScript("OnClick", function() CW:MoveTab(e.editing, 1) end)
    e.del = K.ConfirmButton(e, L["Löschen"], nil, function() CW:DeleteTab(e.editing, e) end, "dangerGhost")
    e.del:Fit(84)
    e.reset = K.ConfirmButton(e, L["Standard"], nil, function() CW:ResetTabs() end, "ghost")
    e.reset:Fit(84)
    K.Tip(e.reset, L["Alle Reiter auf den Standard zurücksetzen"])

    e:HookScript("OnShow", function()
        if not CW:TabById(e.editing) then e.editing = CW:Tabs()[1].id end
        CW:RefreshEditorFrame(e)
    end)
    CW.editors[#CW.editors + 1] = e
    return e
end

function CW:BuildEditor()
    if self.editor then return self.editor end
    local e = buildEditor(UIParent, false)
    e:Hide()
    self.editor = e
    return e
end

-- für die Addon-Einstellungen (Seite "Chat-Reiter"); onResize(höhe) meldet Höhenänderungen
function CW:CreateEmbeddedEditor(parent, onResize)
    local e = buildEditor(parent, true)
    e.onResize = onResize
    e.editing = self:Tabs()[1].id
    return e
end

function CW:OpenEditor(id)
    if not (self:TabById(id) and self.frame) then return end
    local e = self:BuildEditor()
    e.editing = id
    e:ClearAllPoints()
    e:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMRIGHT", 8, 0)
    e:SetScale(self.frame:GetEffectiveScale() / UIParent:GetEffectiveScale())
    e:Show()
    self:RefreshEditorFrame(e)
end

function CW:RefreshEditor()
    for _, e in ipairs(self.editors) do
        if e:IsShown() then self:RefreshEditorFrame(e) end
    end
end

local function place(obj, parent, x, y)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

function CW:RefreshEditorFrame(e)
    local tabs = self:Tabs()
    if not self:TabById(e.editing) then
        if not e.embedded then e:Hide() return end
        e.editing = tabs[1].id
    end
    local def = self:TabById(e.editing)
    local W0 = e:GetWidth()
    if not W0 or W0 < 200 then W0 = EDIT_W end
    local PAD = e.embedded and 20 or 18
    local w = W0 - 2 * PAD
    local LBL = 96                       -- Breite der Beschriftungsspalte
    local y = PAD

    if e.title then
        place(e.title, e, PAD, 18)
        y = 52
    end
    -- Reiter-Auswahl (eingebettet)
    if e.pick then
        local x = PAD
        for i, b in ipairs(e.pick) do
            local t = tabs[i]
            b.id = t and t.id
            b:SetShown(t ~= nil)
            if t then
                b.tex:SetTexture(t.icon or (ICON .. "INV_Misc_QuestionMark"))
                b.selected = t.id == e.editing
                b:Paint()
                place(b, e, x, y)
                x = x + 42
            end
        end
        place(e.pickAdd, e, x, y)
        e.pickAdd:SetShown(#tabs < MAX_TABS)
        y = y + 36 + 18
        e.pickLine:ClearAllPoints()
        e.pickLine:SetPoint("TOPLEFT", e, "TOPLEFT", PAD, -y)
        e.pickLine:SetPoint("RIGHT", e, "RIGHT", -PAD, 0)
        y = y + 18
    end

    -- Name
    place(e.nameLabel, e, PAD, y + 8)
    place(e.nameBox, e, PAD + LBL, y)
    e.nameBox:SetWidth(math.min(w - LBL, 280))
    if not e.name:HasFocus() then e.name:SetText(L[def.label or ""]) end
    y = y + 30 + 14

    -- Symbole
    place(e.iconLabel, e, PAD, y + 7)
    local per = math.max(1, math.floor((w - LBL + 4) / 32))
    for i, b in ipairs(e.icons) do
        place(b, e, PAD + LBL + ((i - 1) % per) * 32, y + math.floor((i - 1) / per) * 32)
        b.selected = b.path == def.icon
        b:Paint()
    end
    y = y + math.ceil(#e.icons / per) * 32 + 12
    e.sep1:ClearAllPoints()
    e.sep1:SetPoint("TOPLEFT", e, "TOPLEFT", PAD, -y)
    e.sep1:SetPoint("RIGHT", e, "RIGHT", -PAD, 0)
    y = y + 18

    -- Nachrichten
    local combat = def.kind == "combat"
    place(e.catTitle, e, PAD, y)
    y = y + 26
    e.combatNote:SetShown(combat)
    local cols = w >= 480 and 3 or 2
    local cw = math.floor(w / cols)
    for i, c in ipairs(CATS) do
        local b = e.cats[i]
        b:SetShown(not combat)
        b:SetWidth(cw - 8)
        b:SetChecked(catOn(def, c.key))
        place(b, e, PAD + ((i - 1) % cols) * cw, y + math.floor((i - 1) / cols) * 26)
    end
    if combat then
        e.combatNote:SetWidth(w)
        place(e.combatNote, e, PAD, y)
        y = y + math.ceil(e.combatNote:GetStringHeight()) + 14
    else
        y = y + math.ceil(#CATS / cols) * 26 + 10
    end

    -- Kanäle
    for _, r in ipairs(e.chans) do r:Hide() end
    e.chanTitle:SetShown(not combat)
    e.joinBox:SetShown(not combat)
    e.joinButton:SetShown(not combat)
    if not combat then
        y = y + 8
        place(e.chanTitle, e, PAD, y)
        y = y + 26
        local list = joinedChannels()
        for i, ch in ipairs(list) do
            local r = e.chans[i]
            if not r then
                r = checkBox(e, function(self, on)
                    local d = CW:TabById(e.editing)
                    if not d then return end
                    d.channels = d.channels or {}
                    d.channels[self.chan] = on or nil
                    CW:Render()
                end)
                r.leave = K.Button(e, L["Verlassen"], nil, "ghost", 26):Fit(84)
                r.leave:SetPoint("RIGHT", r, "RIGHT", 0, 0)
                r.leave:SetScript("OnClick", function(self) CW:LeaveChannel(self.chan) end)
                r.label:SetPoint("RIGHT", r.leave, "LEFT", -8, 0)
                e.chans[i] = r
            end
            r.chan = ch.name
            r.leave.chan = ch.name
            r.text:SetText(ch.id .. ". " .. ch.name)
            r:SetChecked((def.channels and def.channels[ch.name]) or (def.cats and def.cats.channel))
            r:SetWidth(w)
            r:SetHeight(28)
            place(r, e, PAD, y)
            r:Show()
            y = y + 30
        end
        if #list == 0 then y = y + 2 end
        y = y + 4
        e.joinBox:SetWidth(w - e.joinButton:GetWidth() - 8)
        place(e.joinBox, e, PAD, y)
        e.joinButton:ClearAllPoints()
        e.joinButton:SetPoint("LEFT", e.joinBox, "RIGHT", 8, 0)
        y = y + 30 + 14
    end
    e.sep2:ClearAllPoints()
    e.sep2:SetPoint("TOPLEFT", e, "TOPLEFT", PAD, -y)
    e.sep2:SetPoint("RIGHT", e, "RIGHT", -PAD, 0)
    y = y + 14

    -- Schrift
    place(e.fontLabel, e, PAD, y + 8)
    place(e.fontMinus, e, PAD + LBL, y)
    e.fontValue:ClearAllPoints()
    e.fontValue:SetPoint("LEFT", e.fontMinus, "RIGHT", 2, 0)
    e.fontValue:SetText(opt().fontSize or 13)
    e.fontPlus:ClearAllPoints()
    e.fontPlus:SetPoint("LEFT", e.fontValue, "RIGHT", 2, 0)
    e.fontHint:ClearAllPoints()
    e.fontHint:SetPoint("LEFT", e.fontPlus, "RIGHT", 10, 0)
    y = y + 28 + 18

    -- Knöpfe
    local _, idx = self:TabById(e.editing)
    place(e.up, e, PAD - 4, y)
    e.down:ClearAllPoints()
    e.down:SetPoint("LEFT", e.up, "RIGHT", 2, 0)
    e.up:SetEnabled(idx > 1)
    e.down:SetEnabled(idx < #tabs)
    e.del:ClearAllPoints()
    e.del:SetPoint("LEFT", e.down, "RIGHT", 10, 0)
    e.del:SetEnabled(#tabs > 1)
    e.reset:ClearAllPoints()
    e.reset:SetPoint("TOPRIGHT", e, "TOPRIGHT", -PAD, -y)
    y = y + 30 + PAD

    e:SetHeight(y)
    if e.onResize then e.onResize(y) end
end

-- e = Editor, aus dem heraus angelegt/gelöscht wird (bleibt dann auf dem neuen Reiter)
function CW:AddTab(e)
    local tabs = self:Tabs()
    if #tabs >= MAX_TABS then return end
    local id = "t" .. time() .. math.random(100, 999)
    tabs[#tabs + 1] = { id = id, label = L["Neuer Reiter"], icon = ICON .. ICONS[11], cats = {}, channels = {} }
    self:RebuildRail()
    if self.frame then self:SetTab(id) end
    if e and e.embedded then
        e.editing = id
        self:RefreshEditor()
    else
        self:OpenEditor(id)
    end
end

function CW:DeleteTab(id, e)
    local tabs = self:Tabs()
    local _, idx = self:TabById(id)
    if not idx or #tabs <= 1 then return end
    table.remove(tabs, idx)
    self.unread[id] = nil
    self:RebuildRail()
    local nextDef = tabs[math.min(idx, #tabs)]
    if self.frame and not self:TabById(self.tab) then self:SetTab(nextDef.id) end
    for _, ed in ipairs(self.editors) do
        if ed.editing == id then ed.editing = nextDef.id end
    end
    if e and e.embedded then e.editing = nextDef.id end
    self:RefreshEditor()
end

function CW:MoveTab(id, dir)
    local tabs = self:Tabs()
    local _, idx = self:TabById(id)
    local j = idx and idx + dir
    if not j or j < 1 or j > #tabs then return end
    tabs[idx], tabs[j] = tabs[j], tabs[idx]
    self:RebuildRail()
    self:RefreshEditor()
end

function CW:ResetTabs()
    opt().tabs = copy(DEFAULT_TABS)
    self.unread = {}
    self:RebuildRail()
    if self.frame then self:SetTab(self:Tabs()[1].id) end
    for _, ed in ipairs(self.editors) do ed.editing = self:Tabs()[1].id end
    if self.editor then self.editor:Hide() end
    self:RefreshEditor()
end

-- Kanal beitreten/verlassen (Nutzer klickt → Hardware-Ereignis). Der Reiter in Bearbeitung zeigt ihn gleich.
function CW:JoinChannel(name, e)
    name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if name == "" then return end
    local join = JoinPermanentChannel or JoinChannelByName
    if join then pcall(join, name) end
    local def = e and self:TabById(e.editing)
    if def and def.kind ~= "combat" then
        def.channels = def.channels or {}
        def.channels[name] = true
    end
    C_Timer.After(0.6, function() CW:RefreshEditor() end)
end

function CW:LeaveChannel(name)
    if plain(name) and LeaveChannelByName then pcall(LeaveChannelByName, name) end
    C_Timer.After(0.6, function() CW:RefreshEditor() end)
end

---------------------------------------------------------------------------
-- Blizzard-Chat in den Hintergrund, Eingabezeile an unser Fenster
---------------------------------------------------------------------------

local function blizzChatFrames()
    local list = {}
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf then list[#list + 1] = cf end
    end
    return list
end

local kept = setmetatable({}, { __mode = "k" })
local function keepZero(obj)
    if not obj or kept[obj] or not obj.SetAlpha then return end
    kept[obj] = true
    hooksecurefunc(obj, "SetAlpha", function(self, a)
        local g = Undo.groups["chatwin.blizzard"]
        if g and g.on and type(a) == "number" and not isSecret(a) and a > 0 then self:SetAlpha(0) end
    end)
end

-- Blizzards Kampflog-Fenster (meist ChatFrame2): seine Zeilen spiegeln wir per AddMessage-Hook in den
-- Kampf-Reiter. ZyborcUI meldet dafür KEIN Kampflog-Ereignis an; Blizzards Kampflog bereitet die Zeilen selbst auf.
local function findCombatLog()
    if type(COMBATLOG) == "table" and COMBATLOG.GetName then return COMBATLOG end
    if type(IsCombatLog) == "function" then
        for _, cf in ipairs(blizzChatFrames()) do
            local ok, yes = pcall(IsCombatLog, cf)
            if ok and yes then return cf end
        end
    end
end

CW.combatLines = {}

-- Blizzards Kampflog schaltet seine Kampfzeilen ab, sobald ChatFrame2 versteckt ist (OnHide →
-- C_CombatLog.SetFilteredEventsEnabled(false), Quelle: Blizzard_CombatLog/Mainline, gelesen 26.11.). Unser Fenster
-- hält ChatFrame2 versteckt → ohne das kämen nur Erfahrung/Ruf an (normale Chatnachrichten). Ergebnis in
-- global.status.combatLogFeed.
local function enableCombatFeed(on)
    if not (C_CombatLog and C_CombatLog.SetFilteredEventsEnabled) then return false end
    local ok, err = pcall(C_CombatLog.SetFilteredEventsEnabled, on and true or false)
    ns.global.status = ns.global.status or {}
    ns.global.status.combatLogFeed = ok and "ok" or tostring(err)
    return ok
end
CW.EnableCombatFeed = enableCombatFeed

function CW:HookCombatLog()
    if self.combatHooked then
        if active() then enableCombatFeed(true) end
        return
    end
    local cl = findCombatLog()
    if not (cl and cl.AddMessage) then return end
    self.combatHooked = true
    self.combatFrameRef = cl
    -- nach Blizzards OnHide (schaltet ab) wieder einschalten
    cl:HookScript("OnHide", function() if active() then enableCombatFeed(true) end end)
    self.combatFeedOk = enableCombatFeed(true)
    hooksecurefunc(cl, "AddMessage", function(_, text, r, g, b)
        if not active() then return end
        local lines = CW.combatLines
        lines[#lines + 1] = { typ = "COMBAT_LOG", text = text, sys = true, t = time(),
            r = type(r) == "number" and not isSecret(r) and r or 0.85,
            g = type(g) == "number" and not isSecret(g) and g or 0.85,
            b = type(b) == "number" and not isSecret(b) and b or 0.85 }
        if #lines > MAX_LOG then table.remove(lines, 1) end
        local def = CW:TabById(CW.tab)
        if def and def.kind == "combat" and not CW.collapsed then
            CW:RenderSoon()
        end
        -- Kampfzeilen zählen bewusst nicht als ungelesen (Nutzerwunsch: kein Zähler am Reiter)
    end)
end

-- Ausgaben, die nicht aus einem CHAT_MSG-Ereignis stammen (print anderer Addons, ns:Print, Blizzard-Hinweise wie
-- Gilden-MOTD), landen nur per AddMessage in ChatFrame1 – unser Fenster sah sie nie (Nutzer 28.11.: "Sold junk for …"
-- von Mastercraft fehlte). Erkennung: Ein Nachrichtenfilter auf allen Ereignissen, die wir selbst zeigen, markiert
-- "ChatFrame1 bearbeitet gerade ein Chat-Ereignis"; der OnEvent-Nachlauf von ChatFrame1 hebt die Markierung auf.
-- Was dazwischen per AddMessage kommt, haben wir schon über das Ereignis → nicht doppelt.
local inChatEvent = false
local function markFilter(frame)
    if not selfFiltering and frame == ChatFrame1 then inChatEvent = true end
    return false
end

function CW:HookPrints()
    if self.printHooked then return end
    local cf = ChatFrame1
    local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or _G.ChatFrame_AddMessageEventFilter
    if not (cf and cf.AddMessage and cf.HookScript and addFilter) then return end
    self.printHooked = true
    for e in pairs(EVENTS) do pcall(addFilter, e, markFilter) end
    cf:HookScript("OnEvent", function() inChatEvent = false end)
    hooksecurefunc(cf, "AddMessage", function(_, text, r, g, b)
        if inChatEvent or not active() then return end
        if ns.chatRestoring then return end   -- Chat.lua spielt seinen eigenen Verlauf ein (haben wir schon)
        if not plain(text) or text == "" then return end
        local m = { typ = "ADDON_PRINT", text = text, t = time(), sys = true }
        local ok = type(r) == "number" and not isSecret(r) and type(g) == "number" and not isSecret(g)
            and type(b) == "number" and not isSecret(b)
        if ok then
            m.r, m.g, m.b = r, g, b
        else
            m.r, m.g, m.b = typeColor("SYSTEM")
        end
        CW:Store(m)
    end)
end

function CW:HideBlizzard()
    Undo.Run("chatwin.blizzard", function()
        for _, cf in ipairs(blizzChatFrames()) do
            Undo.Hide(cf)
            keepZero(cf)
            Undo.Change(cf, "mouse", function(o) o:EnableMouse(false) end)
            Undo.Change(cf, "wheel", function(o) o:EnableMouseWheel(false) end, "wheel", function(o) o:EnableMouseWheel(true) end)
            local tab = _G[cf:GetName() .. "Tab"]
            if tab then
                Undo.Hide(tab)
                keepZero(tab)
                Undo.Change(tab, "mouse", function(o) o:EnableMouse(false) end)
            end
            local bf = _G[cf:GetName() .. "ButtonFrame"]
            if bf then
                Undo.Hide(bf)
                keepZero(bf)
            end
            -- Eingabezeilen sichtbar halten und unter unser Fenster hängen (jedes Fenster hat eine eigene)
            local eb = cf.editBox or _G[cf:GetName() .. "EditBox"]
            if eb then
                Undo.Change(eb, "ignoreAlpha", function(o) o:SetIgnoreParentAlpha(true) end, "ignoreAlpha",
                    function(o) o:SetIgnoreParentAlpha(false) end)
                Undo.Change(eb, "points", function(o)
                    o:ClearAllPoints()
                    o:SetPoint("TOPLEFT", CW.frame, "BOTTOMLEFT", RAIL_W + 10, -4)
                    o:SetPoint("TOPRIGHT", CW.frame, "BOTTOMRIGHT", 0, -4)
                end)
            end
        end
        for _, n in ipairs({ "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton",
                "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "TextToSpeechButton" }) do
            local fr = _G[n]
            if fr then
                Undo.Hide(fr)
                keepZero(fr)
                if fr.EnableMouse then Undo.Change(fr, "mouse", function(o) o:EnableMouse(false) end) end
            end
        end
    end)
end

function CW:ShowBlizzard()
    local g = Undo.groups["chatwin.blizzard"]
    if g and g.on then Undo.Revert("chatwin.blizzard") end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function CW:Init()
    if not active() then return end
    if InCombatLockdown() then
        ns:AfterCombat("chatwinInit", function() CW:Init() end)
        return
    end
    local first = not self.frame
    self:Build()
    if first then
        loadLog()
        self.tab = self:Tabs()[1].id
        local ev = CreateFrame("Frame")
        for e in pairs(EVENTS) do pcall(ev.RegisterEvent, ev, e) end
        ev:RegisterEvent("PLAYER_LOGOUT")
        ev:RegisterEvent("PLAYER_REGEN_DISABLED")
        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
        ev:RegisterEvent("ADDON_LOADED")
        ev:RegisterEvent("CHANNEL_UI_UPDATE")
        ev:SetScript("OnEvent", function(_, event, ...)
            if event == "PLAYER_LOGOUT" then saveLog() return end
            if not active() then return end
            if event == "PLAYER_REGEN_DISABLED" then
                -- Kampfbeginn: kurz einklappen (Schalter), danach wieder auf
                if opt().combatCollapse and not CW.collapsed then CW:SetCollapsed(true, true) end
                return
            elseif event == "PLAYER_REGEN_ENABLED" then
                if CW.autoCollapsed then CW:SetCollapsed(false) end
                return
            elseif event == "ADDON_LOADED" then
                if ... == "Blizzard_CombatLog" then CW:HookCombatLog() end
                return
            elseif event == "CHANNEL_UI_UPDATE" then
                CW:RefreshEditor()
                return
            end
            local ok, err = pcall(CW.OnChat, CW, event, ...)
            if not ok and ns.global.dev then geterrorhandler()(err) end
        end)
        self.ev = ev
        -- Blizzard legt Eingabezeile/Reiter bei manchen Aktionen neu an → nach dem Andocken erneut ausblenden
        if type(FCF_DockUpdate) == "function" then
            hooksecurefunc("FCF_DockUpdate", function() if active() then CW:HideBlizzard() end end)
        end
    end
    self.frame:Show()
    self:HideBlizzard()
    self:ApplyEditFont()
    self:HookCombatLog()
    self:HookPrints()
    self:RebuildRail()
    self:ApplySettings()
    if opt().collapsed then self:SetCollapsed(true) end
    self:SetTab(self.tab)
end

local function syncBlizzardChat()
    if ns.Chat and ns.Chat.SyncFeatures then pcall(ns.Chat.SyncFeatures, ns.Chat) end
end

function CW:Enable() self:Init(); syncBlizzardChat() end

function CW:Disable()
    syncBlizzardChat()
    if self.frame then self.frame:Hide() end
    if self.editor then self.editor:Hide() end
    -- Kampfzeilen wieder Blizzard überlassen (versteckt = aus, wie ohne ZyborcUI)
    local cl = self.combatFrameRef
    if cl and not cl:IsShown() then enableCombatFeed(false) end
    ns:AfterCombat("chatwinShow", function() CW:ShowBlizzard() end)
end

function CW:ApplySettings()
    syncBlizzardChat()
    local f = self.frame
    if not f then return end
    local o = opt()
    f:SetWidth(o.width or 520)
    f:SetHeight(self.collapsed and 28 or (o.height or 320))
    f:SetScale((ns.db.scale or 1) * (o.scale or 1))
    f.bg:SetColor(KP.bg[1], KP.bg[2], KP.bg[3], o.alpha or 0.85)
    self:ApplyEditFont()
    self:RebuildRail()
    self:Render()
end

function CW:OnScaleChanged() self:ApplySettings() end
