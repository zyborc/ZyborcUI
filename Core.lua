-- ZyborcUI – Kern: Einstellungen, Sperren/Verschieben, Bearbeitungsmodus, /zyui.
--
-- Grundregeln (WoW Forever, Midnight-API):
--   * Leben/Mana/Zauberzeiten von Gegnern sind im Kampf GEHEIM. Wir rechnen nie damit,
--     sondern reichen sie nur an Blizzard-Widgets weiter (StatusBar:SetValue, SetText …).
--     Jeder solche Aufruf ist mit pcall geschützt; was nicht geht, bleibt leer.
--   * Rahmen sind sichere Knöpfe (SecureUnitButtonTemplate). Position/Größe/Sichtbarkeit
--     ändern wir nur außerhalb des Kampfs (ns:AfterCombat).
--   * COMBAT_LOG_EVENT_UNFILTERED wird nie registriert.

local ADDON_NAME, ns = ...
local L = ns.L

ns.PREFIX = "|cffe3b85cZyborcUI|r: "
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")) or ""
ns.isSecret = issecretvalue or function() return false end

-- Fehlerprotokoll (0.19): viele Aufrufe laufen in pcall, weil geheime Werte im Kampf erwartbar scheitern. Wo ein
-- Fehler NICHT erwartet ist (Klicks, Ereignisse, Modul-Aufrufe), landet er hier statt stumm zu verschwinden:
-- je Stelle der erste Text, Anzahl, Zeitpunkt. Anzeige: /zyui status und Info-Seite. Höchstens 40 Stellen.
local MAX_ERROR_SITES = 40
function ns:LogError(site, err)
    local g = self.global
    if not g then return end
    g.errors = g.errors or {}
    local e = g.errors[site]
    local now = time()
    if e then
        e.n = (e.n or 1) + 1
        e.last = now
        return
    end
    local count = 0
    for _ in pairs(g.errors) do count = count + 1 end
    if count >= MAX_ERROR_SITES then return end
    local msg = self.isSecret(err) and "<geheimer Fehlertext>" or tostring(err)
    g.errors[site] = { msg = msg:sub(1, 400), n = 1, first = now, last = now, v = self.VERSION }
end

-- pcall mit Protokoll: ns:Try("infobar.click", fn, ...) → wie pcall
function ns:Try(site, fn, ...)
    local res = { pcall(fn, ...) }
    if not res[1] then self:LogError(site, res[2]) end
    return unpack(res, 1, table.maxn(res))
end

-- Einträge als Textzeilen (neueste zuerst)
function ns:ErrorLines()
    local list = {}
    for site, e in pairs((self.global and self.global.errors) or {}) do list[#list + 1] = { site = site, e = e } end
    table.sort(list, function(a, b) return (a.e.last or 0) > (b.e.last or 0) end)
    local out = {}
    for _, it in ipairs(list) do
        out[#out + 1] = string.format("%s  %s ×%d  [%s]  %s", date("%d.%m. %H:%M", it.e.last or 0), it.site,
            it.e.n or 1, tostring(it.e.v or "?"), it.e.msg or "")
    end
    return out
end

local DEFAULTS = {
    locked = true,
    conflictSeen = {},        -- "bereich:Addon" = true: Ersatz-Addon schon einmal erkannt (Bereich nur dann ausgeschaltet)
    scale = 1,
    hideBlizzard = true,
    accent = "gold",          -- Akzentfarbe: gold, blue, violet, green, red, class
    pos = {},
    setupDone = false,
    modules = { unitframes = true, auras = true, group = true, raid = true, boss = true, skins = true, minimap = true,
        chat = true, tooltip = true, menus = true, infobar = true, auto = true, nameplates = true, combat = true,
        dialogue = true, flight = true, messenger = true, chatwin = true },
    -- Gruppenrahmen (party1–4 + optional man selbst)
    group = { scale = 1, width = 180, height = 46, spacing = 4, layout = "vertical", showPlayer = true, showSolo = false,
        hideInRaid = true, hideBlizzard = true, powerHeight = 4, fontSize = 11, healthText = "percent",
        healthColor = "class", healPred = true, absorbs = true, role = true, range = true, rangeAlpha = 0.45,
        debuffs = true, debuffSize = 16, debuffMax = 3, dispelOnly = false, buffs = false, buffMax = 3, raidIcon = true,
        readyCheck = true },
    -- Schlachtzug (raid1–40): kompaktes Raster, je Untergruppe eine Spalte (growth "columns") oder Zeile ("rows")
    raid = { scale = 1, width = 92, height = 42, spacing = 3, groupSpacing = 8, perColumn = 5, growth = "columns",
        sortBy = "group", showInParty = false, hideBlizzard = true, hideManager = false, powerHeight = 0, fontSize = 10,
        healthText = "deficit", healthColor = "class", healPred = true, absorbs = true, role = true, range = true,
        rangeAlpha = 0.4, debuffs = true, debuffSize = 14, debuffMax = 2, dispelOnly = true, raidIcon = true, readyCheck = true },
    -- Fokus und Boss 1–5 (eigene Debuffs am Gegner, Zauberleiste darunter)
    focus = { enabled = true, scale = 1, width = 200, height = 36, powerHeight = 4, fontSize = 11, healthText = "percent",
        healthColor = "class", healPred = false, absorbs = true, role = false, range = false, rangeAlpha = 1,
        debuffs = true, debuffSize = 18, debuffMax = 4, auraFilter = "HARMFUL|PLAYER", hideBlizzard = true,
        castbar = true, castHeight = 14, castIcon = true, castTime = true, raidIcon = true },
    boss = { enabled = true, scale = 1, width = 200, height = 36, spacing = 24, powerHeight = 4, fontSize = 11,
        healthText = "percent", healthColor = "class", healPred = false, absorbs = true, role = false, range = false,
        rangeAlpha = 1, debuffs = true, debuffSize = 18, debuffMax = 4, auraFilter = "HARMFUL|PLAYER", hideBlizzard = true,
        castbar = true, castHeight = 14, castIcon = true, castTime = true, raidIcon = true },
    -- Begleiter (pet): hängt am Eigenrahmen (attach), solange kein Platz in pos.pet gespeichert ist
    pet = { enabled = true, hideBlizzard = true, attach = "below", attachGap = 6, scale = 1, width = 150, height = 28,
        powerHeight = 3, fontSize = 10, healthText = "percent", healthColor = "class", healPred = true, absorbs = true,
        role = false, range = false, rangeAlpha = 1, happiness = true, debuffs = true, debuffSize = 14, debuffMax = 3,
        auraFilter = "HARMFUL", castbar = false, castHeight = 10, castIcon = false, castTime = false, raidIcon = true,
        unhappyWarn = true },
    -- Namensplaketten (0.13): eigener Rahmen über Blizzards Plakette
    -- style: frame (ZyborcUI-Fläche, Standard), bar (nur Balken), dark (dunkler Balken, Name farbig)
    nameplates = { style = "frame", width = 140, height = 10, scale = 1, offsetY = 0, nameSize = 10, fontSize = 9, healthText = "percent",
        showLevel = true, classColors = true, execute = true, executePct = 20, castbar = true, castHeight = 10,
        castIcon = true, castTime = true, debuffs = true, debuffSize = 20, debuffMax = 5, targetHighlight = true,
        nonTargetAlpha = 0.75, raidIcon = true, threat = true, friendly = false, tierIcon = true, tierBorder = true,
        questIcon = true, questProgress = false, stacking = true, overlapV = 1.1, maxDistance = 0 },
    -- Kampfleiste: show = always, combat (im Kampf + Nachlauf), instance (in Instanzen immer, sonst im Kampf)
    combat = { show = "instance", width = 260, scale = 1, linger = 8, pullButton = true, pullSeconds = 10,
        bossCast = true, bossHealth = true, pace = true },
    -- Dialog-Modus (Gespräche/Quests als Geschichte)
    -- layout: side (hohe Seite rechts wie DialogueUI, Standard) oder bottom (Leiste unten)
    dialogue = { layout = "side", width = 760, sideWidth = 600, scale = 1, fontSize = 16, portrait = true, paged = true,
        typewriter = true, typeSpeed = 70, keys = true, autoSingle = false, questLevels = true, markValue = true,
        zoom = true, zoomDistance = 4, hideUI = true, shoulder = true, shoulderOffset = 1.2, minHeight = 560,
        focusNpc = true, focusStrength = 1 },
    flight = { enabled = true, scale = 1, eta = true },
    -- modernes Chatfenster (Leiste links, Nachrichten nach Absender)
    chatwin = { width = 520, height = 320, scale = 1, alpha = 0.85, fontSize = 13, avatars = true, timestamps = true,
        combatCollapse = false, collapsed = false, hideNotFound = true },
    -- Flüsterfenster: popup = bei neuer Nachricht öffnen, hideInChat = Flüstern nur dort
    messenger = { popup = true, hideInChat = false, scale = 1, fontSize = 12, alpha = 0.8, width = 560, height = 380,
        combatCollapse = true, quietStrangers = false, collapsed = false },
    -- Tooltips: anchor = default (Blizzard), mouse, fixed (eigener Platz, verschiebbar)
    tooltip = { anchor = "default", qualityBorder = true, classBorder = true, itemLevel = true, target = true, ids = false,
        hideUnitsInCombat = false, fontDelta = 0, altItems = true },
    -- Zusätze im Rechtsklick-Menü
    menus = { copyName = true, guildInvite = true, who = true, addFriend = true },
    infobar = { width = 620, height = 22, fontSize = 11, background = true, clock24 = true,
        tiles = { gold = true, durability = true, bags = true, xp = true, friends = true, guild = true, perf = true, clock = true } },
    auto = { sellJunk = false, repair = false, guildRepair = true, fastLoot = false, afk = false },
    grid = { show = true, size = 32, snap = false },
    comfort = { minimapButton = true, moveWindows = true, mouseoverGroupOnly = false, navPoint = true },
    winpos = {},     -- verschobene Blizzard-Fenster: [Name] = { Punkt, RelPunkt, x, y } (Comfort.lua)
    -- Klick-Zauber: Belegungen liegen in clicks.bindings (nicht in den Standardwerten: Liste)
    clicks = { unitframes = true },
    frames = {
        -- healthText/powerText: both, curmax, curmaxpct, value, percent, deficit, none
        -- healthPos: split (Wert links, % rechts), left, center, right; powerPos: outside, inside
        player = { scale = 1, width = 330, height = 88, healthHeight = 22, powerHeight = 7, fontSize = 11,
            portrait = "2d", healthText = "both", healthPos = "split", healthColor = "class",
            powerText = "percent", powerPos = "outside", combo = true, healPred = true, absorbs = true, raidIcon = true },
        target = { scale = 1, width = 330, height = 88, healthHeight = 22, powerHeight = 7, fontSize = 11,
            portrait = "2d", healthText = "both", healthPos = "split", healthColor = "class",
            powerText = "percent", powerPos = "outside", castbar = true, castHeight = 18, castTime = true,
            castIcon = true, tot = true, totWidth = 120, totHealth = true, healPred = true, absorbs = true, raidIcon = true },
    },
    auras = { player = true, playerBuffs = true, playerSize = 22, playerDebuffMax = 6, playerBuffMax = 10,
        target = true, targetBuffs = true, targetSize = 24, targetMineMax = 8, targetOtherMax = 6, targetBuffMax = 6,
        highlightOwn = true },
    skins = { bags = true, character = true, actionbars = true, loot = true, micro = true, xp = true, swing = true,
        cdm = true, castbar = false, quality = true, ilvl = true, actionStyle = "tile", barBackground = true,
        macroNames = false, microTiles = true,
        -- 0.12: Kleinteile und Fenster-Baukasten
        menus = true, buffs = true, popups = true, tracker = true, tooltips = true, social = true, professions = true,
        vendors = true, spellbook = true, worldmap = true, journals = true, friendColors = true, meter = true, xpSegments = true, outfitMark = true,
        questMark = true },
    -- Taschen gruppieren (Bags.lua); Reihenfolge bagsort.order bewusst nicht hier (Liste)
    bagsort = { enabled = true, bank = true, sort = "quality", headers = true, compactEmpty = true, reagent = true, columns = 10, scale = 1, grid = true, secSize = {}, off = { new = true } },
    minimap = { shape = "square", header = true, footer = true, clock = true, coords = true, perf = true, wheelZoom = true,
        hideZoom = true, ring = true, collect = true, collectAngle = 180 },
    chat = { font = true, tabs = true, editBox = true, background = true, shortChannels = true, urls = true, copy = true,
        timestamps = false, timeFormat = "%H:%M ", history = true, historyLines = 100, wheel = true, arrows = true,
        sticky = true, whisperSound = true, hideButtons = false, inputHistory = true, mention = true, mentionSound = false },
}
ns.DEFAULTS = DEFAULTS

local function copyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            copyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end
ns.copyDefaults = copyDefaults

local function deepCopy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = deepCopy(v) end
    return out
end
ns.deepCopy = deepCopy

-- Pfad "frames.player.scale" lesen/schreiben (für das Einstellungsfenster)
function ns.GetPath(tbl, path)
    for part in path:gmatch("[^%.]+") do
        if type(tbl) ~= "table" then return nil end
        tbl = tbl[part]
    end
    return tbl
end

function ns.SetPath(tbl, path, value)
    local parts = {}
    for part in path:gmatch("[^%.]+") do parts[#parts + 1] = part end
    for i = 1, #parts - 1 do
        if type(tbl[parts[i]]) ~= "table" then tbl[parts[i]] = {} end
        tbl = tbl[parts[i]]
    end
    tbl[parts[#parts]] = value
end

---------------------------------------------------------------------------
-- Profile: ZyborcUIDB = { profiles = { [Name] = {...} }, chars = { ["Name - Realm"] = Profil }, global = {...} }
---------------------------------------------------------------------------

local DEFAULT_PROFILE = "Standard"

local function charKey()
    return (UnitName("player") or "?") .. " - " .. (GetRealmName and GetRealmName() or "?")
end
ns.CharKey = charKey

-- Alte Einstellungen (0.1–0.7, alles flach in ZyborcUIDB) in das Profilformat überführen.
local function migrateFlat(root)
    local old = {}
    for k, v in pairs(root) do old[k] = v end
    wipe(root)
    root.global = { dumps = old.dumps, status = old.status }
    old.dumps, old.status = nil, nil
    -- frühere Einzelschalter → Einstellungen je Rahmen
    old.frames = old.frames or { player = {}, target = {} }
    if old.portrait ~= nil then
        old.frames.player.portrait = old.portrait
        old.frames.target.portrait = old.portrait
    end
    if old.combo ~= nil then old.frames.player.combo = old.combo end
    if old.castbar ~= nil then old.frames.target.castbar = old.castbar end
    if old.tot ~= nil then old.frames.target.tot = old.tot end
    old.portrait, old.combo, old.castbar, old.tot = nil, nil, nil, nil
    root.profiles = { [DEFAULT_PROFILE] = old }
    root.chars = {}
end

-- Gespeicherte Profile auf den aktuellen Stand bringen (vor copyDefaults).
local DB_VERSION = 7
local function upgradeProfile(db)
    local v = db.dbVersion or 1
    if v < 2 then
        -- 0.9: Blizzards eigene Zauberleiste (mit Animation) ist wieder Standard
        if type(db.skins) == "table" then db.skins.castbar = false end
        -- Ressourcen-Text war ein Schalter, jetzt ein Format
        for _, k in ipairs({ "player", "target" }) do
            local fr = type(db.frames) == "table" and db.frames[k]
            if type(fr) == "table" and type(fr.powerText) == "boolean" then
                fr.powerText = fr.powerText and "percent" or "none"
            end
        end
    end
    if v < 3 then
        -- 0.15.1: Dialog-Modus größer (Nutzer: "bissl klein") – nur alte Standardwerte anheben
        local d = type(db.dialogue) == "table" and db.dialogue
        if d then
            if d.width == 640 then d.width = 760 end
            if d.fontSize == 14 then d.fontSize = 16 end
        end
    end
    if v < 4 then
        -- 0.16.1: Quest-Fortschritt an der Plakette standardmäßig aus (Nutzer: Symbol reicht, Tooltip zeigt den Rest)
        if type(db.nameplates) == "table" then db.nameplates.questProgress = false end
    end
    if v < 5 then
        -- 0.17.1: Chatfenster etwas höher (Reiter der Leiste passten nicht)
        if type(db.chatwin) == "table" and db.chatwin.height == 280 then db.chatwin.height = 320 end
    end
    if v < 6 then
        -- 0.18.1: allgemeiner Chat klappt im Kampf NICHT ein (Nutzer: nur das Flüsterfenster)
        if type(db.chatwin) == "table" then db.chatwin.combatCollapse = false end
    end
    if v < 7 then
        -- Flüsterfenster leicht durchsichtig (Nutzer 28.11.) – nur den alten Standardwert ändern
        if type(db.messenger) == "table" and db.messenger.alpha == 0.96 then db.messenger.alpha = 0.8 end
    end
    db.dbVersion = DB_VERSION
end

local function prepareProfile(db)
    upgradeProfile(db)
    copyDefaults(DEFAULTS, db)
end

function ns:InitDB()
    -- Umbenennung ForeverUI → ZyborcUI (0.21): WoW lädt Einstellungen nach Ordnernamen. Ist die alte Fassung
    -- noch zusätzlich installiert, liegt ForeverUIDB hier vor → einmalig übernehmen.
    if type(ZyborcUIDB) ~= "table" and type(ForeverUIDB) == "table" then ZyborcUIDB = ForeverUIDB end
    ZyborcUIDB = ZyborcUIDB or {}
    local root = ZyborcUIDB
    if not root.profiles then migrateFlat(root) end
    root.global = root.global or {}
    -- Baupläne nur im Entwicklermodus behalten (alte Sammlungen machten die Datei ~300 KB groß)
    if not root.global.dev then root.global.dumps = nil end
    root.chars = root.chars or {}
    local name = root.chars[charKey()] or DEFAULT_PROFILE
    if type(root.profiles[name]) ~= "table" then
        name = DEFAULT_PROFILE
        root.profiles[name] = root.profiles[name] or {}
    end
    root.chars[charKey()] = name
    prepareProfile(root.profiles[name])
    self.root = root
    self.db = root.profiles[name]
    self.global = root.global
    self.profileName = name
end

function ns:ProfileNames()
    local names = {}
    for n in pairs(self.root.profiles) do names[#names + 1] = n end
    table.sort(names, function(a, b)
        if a == DEFAULT_PROFILE then return true end
        if b == DEFAULT_PROFILE then return false end
        return a < b
    end)
    return names
end

-- Profil wechseln – ohne Neuladen: alle Module übernehmen die Werte des neuen Profils.
function ns:SwitchProfile(name, copyFrom)
    local root = self.root
    if type(root.profiles[name]) ~= "table" then
        root.profiles[name] = copyFrom and deepCopy(copyFrom) or {}
    end
    root.chars[charKey()] = name
    self.db = root.profiles[name]
    self.profileName = name
    prepareProfile(self.db)
    self:RefreshAll()
end

function ns:ResetProfile()
    wipe(self.db)
    self.db.setupDone = true
    prepareProfile(self.db)
    self:RefreshAll()
end

function ns:DeleteProfile(name)
    local root = self.root
    if name == self.profileName or name == DEFAULT_PROFILE then return false end
    root.profiles[name] = nil
    for k, v in pairs(root.chars) do
        if v == name then root.chars[k] = DEFAULT_PROFILE end
    end
    return true
end

---------------------------------------------------------------------------
-- Profil als Text (Import/Export). Eigener kleiner Leser statt loadstring: ein fremder
-- Text kann so keinen Code ausführen.
---------------------------------------------------------------------------

local EXPORT_PREFIX = "FUI1:"

local function serialize(v)
    local t = type(v)
    if t == "number" then return tostring(v) end
    if t == "boolean" then return v and "true" or "false" end
    if t == "string" then return (string.format("%q", v):gsub("\n", "n")) end
    if t == "table" then
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        local parts = {}
        for _, k in ipairs(keys) do
            local kv = type(k) == "number" and ("[" .. k .. "]") or ("[" .. serialize(tostring(k)) .. "]")
            parts[#parts + 1] = kv .. "=" .. serialize(v[k])
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end

local function parse(str)
    local pos = 1
    local function ws() pos = str:find("[^%s]", pos) or (#str + 1) end
    local value
    local function parseString()
        local out = {}
        pos = pos + 1
        while pos <= #str do
            local c = str:sub(pos, pos)
            if c == '"' then pos = pos + 1; return table.concat(out) end
            if c == "\\" then
                local n = str:sub(pos + 1, pos + 1)
                if n:match("%d") then
                    local digits = str:match("^%d%d?%d?", pos + 1)
                    out[#out + 1] = string.char(tonumber(digits))
                    pos = pos + 1 + #digits
                else
                    local map = { n = "\n", t = "\t", r = "\r", ["\\"] = "\\", ['"'] = '"', ["\n"] = "\n" }
                    out[#out + 1] = map[n] or n
                    pos = pos + 2
                end
            else
                out[#out + 1] = c
                pos = pos + 1
            end
        end
        error("Text endet in einer Zeichenkette")
    end
    function value()
        ws()
        local c = str:sub(pos, pos)
        if c == "{" then
            pos = pos + 1
            local t = {}
            while true do
                ws()
                if str:sub(pos, pos) == "}" then pos = pos + 1; return t end
                if str:sub(pos, pos) ~= "[" then error("[ erwartet bei " .. pos) end
                pos = pos + 1
                local k = value()
                ws()
                if str:sub(pos, pos + 1) ~= "]=" then error("]= erwartet bei " .. pos) end
                pos = pos + 2
                t[k] = value()
                ws()
                if str:sub(pos, pos) == "," then pos = pos + 1 end
            end
        elseif c == '"' then
            return parseString()
        elseif str:sub(pos, pos + 3) == "true" then
            pos = pos + 4; return true
        elseif str:sub(pos, pos + 4) == "false" then
            pos = pos + 5; return false
        else
            local num = str:match("^-?[%d%.eE%+%-]+", pos)
            if not num or not tonumber(num) then error("Unerwartetes Zeichen bei " .. pos) end
            pos = pos + #num
            return tonumber(num)
        end
    end
    local result = value()
    return result
end

function ns:ExportProfile()
    local copy = deepCopy(self.db)
    return EXPORT_PREFIX .. serialize(copy)
end

-- Gibt true oder false, Fehlertext zurück. Überschreibt das aktive Profil (wirkt sofort).
function ns:ImportProfile(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text:sub(1, #EXPORT_PREFIX) ~= EXPORT_PREFIX then return false, "kein ZyborcUI-Profiltext" end
    local ok, tbl = pcall(parse, text:sub(#EXPORT_PREFIX + 1))
    if not ok or type(tbl) ~= "table" then return false, tostring(tbl) end
    wipe(self.db)
    for k, v in pairs(tbl) do self.db[k] = v end
    prepareProfile(self.db)
    self:RefreshAll()
    return true
end

---------------------------------------------------------------------------
-- Akzentfarbe (ersetzt Gold überall; live über ns.AccentPaint-Register)
---------------------------------------------------------------------------

local ACCENTS = {
    gold = { 0.89, 0.72, 0.36 },
    blue = { 0.35, 0.62, 0.95 },
    violet = { 0.66, 0.52, 0.95 },
    green = { 0.38, 0.80, 0.55 },
    red = { 0.92, 0.40, 0.40 },
}
ns.ACCENTS = ACCENTS

local function applyAccent()
    local key = ns.db.accent
    local c = ACCENTS[key]
    if key == "class" then
        local _, classFile = UnitClass("player")
        local cc = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
        if cc then c = { cc.r, cc.g, cc.b } end
    end
    c = c or ACCENTS.gold
    local col = ns.Theme.color
    col.gold[1], col.gold[2], col.gold[3] = c[1], c[2], c[3]
    col.goldDim[1], col.goldDim[2], col.goldDim[3] = c[1], c[2], c[3]
    -- Chat-Präfix in der Akzentfarbe
    ns.PREFIX = string.format("|cff%02x%02x%02xZyborcUI|r: ", c[1] * 255, c[2] * 255, c[3] * 255)
end
ns.ApplyAccent = applyAccent

-- Objekte, die fest in der Akzentfarbe gezeichnet sind (Linien, Titel …). Beim Farbwechsel
-- werden sie neu eingefärbt. method = "SetColorTexture", "SetTextColor", "SetVertexColor" …
local accentObjs = setmetatable({}, { __mode = "k" })
function ns.AccentPaint(obj, method, alpha)
    if not (obj and obj[method]) then return obj end
    accentObjs[obj] = { method, alpha }
    local c = ns.Theme.color.gold
    pcall(obj[method], obj, c[1], c[2], c[3], alpha or 1)
    return obj
end

function ns:SetAccent(key)
    if key then self.db.accent = key end
    applyAccent()
    local c = ns.Theme.color.gold
    for obj, m in pairs(accentObjs) do pcall(obj[m[1]], obj, c[1], c[2], c[3], m[2] or 1) end
    for _, mod in ipairs(self.modules) do
        if type(mod.OnAccentChanged) == "function" and self:ModuleEnabled(mod) then pcall(mod.OnAccentChanged, mod) end
    end
end

function ns:Print(msg, ...)
    if select("#", ...) > 0 then msg = string.format(msg, ...) end
    print(self.PREFIX .. msg)
end

-- pcall-Hülle: gibt bei Fehler nil zurück (nie einen Fehler nach außen).
function ns.safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end

---------------------------------------------------------------------------
-- Nach dem Kampf ausführen (geschützte Rahmen dürfen im Kampf nicht bewegt werden)
---------------------------------------------------------------------------

local pending = {}
function ns:AfterCombat(key, fn)
    if not InCombatLockdown() then
        fn()
    else
        pending[key] = fn
    end
end

---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Andere Addons erkennen: Ersetzt ein geladenes Addon einen ZyborcUI-Bereich (Taschen, Plaketten …), wird der
-- Bereich beim ERSTEN Erkennen je Profil ausgeschaltet und im Chat gemeldet. Schaltet der Nutzer ihn danach
-- wieder an, bleibt das so (conflictSeen merkt sich die Kombination). Der Chat prüft seine Ersatz-Addons selbst
-- (Chat.lua, bleibt bei jedem Start draußen).
---------------------------------------------------------------------------

ns.CONFLICTS = {
    { id = "bags", label = "Taschen", page = "bagsort", paths = { "bagsort.enabled", "skins.bags" },
        addons = { "Baganator", "Bagnon", "AdiBags", "ArkInventory", "BetterBags", "Combuctor", "LiteBag", "ElvUI" } },
    { id = "nameplates", label = "Namensplaketten", page = "nameplates", paths = { "modules.nameplates" },
        addons = { "Plater", "Platynator", "Kui_Nameplates", "TidyPlates_ThreatPlates", "TidyPlates", "NeatPlates", "ElvUI" } },
    { id = "unitframes", label = "Eigen-/Zielrahmen", page = "player", paths = { "modules.unitframes", "modules.auras" },
        addons = { "ShadowedUnitFrames", "PitBull4", "UnhaltedUnitFrames", "ElvUI" } },
    { id = "groups", label = "Gruppe & Schlachtzug", page = "group", paths = { "modules.group", "modules.raid" },
        addons = { "Grid2", "VuhDo", "Cell", "HealBot", "ElvUI" } },
    { id = "tooltip", label = "Tooltips", page = "tooltips", paths = { "modules.tooltip" },
        addons = { "TipTac", "TinyTooltip", "ElvUI" } },
    { id = "actionbars", label = "Aktionsleisten", page = "bars", paths = { "skins.actionbars" },
        addons = { "Bartender4", "Dominos", "ElvUI" } },
    { id = "minimap", label = "Minikarte", page = "mapchat", paths = { "modules.minimap" },
        addons = { "SexyMap", "BasicMinimap", "ElvUI" } },
    { id = "dialogue", label = "Dialog-Modus", page = "dialogue", paths = { "modules.dialogue" },
        addons = { "DialogueUI", "Immersion" } },
    { id = "friends", label = "Freundesliste", page = "windows", paths = { "skins.social" },
        addons = { "BetterFriendlist" } },
}

local function addonLoaded(name)
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return false end
    local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
    return ok and loaded and true or false
end

-- Liefert { { c = Eintrag, addon = Name, off = true/false } } für alle erkannten Ersatz-Addons
function ns:Conflicts()
    local out = {}
    for _, c in ipairs(self.CONFLICTS) do
        for _, name in ipairs(c.addons) do
            if addonLoaded(name) then
                local off = true
                for _, path in ipairs(c.paths) do
                    if self.GetPath(self.db, path) ~= false then off = false end
                end
                out[#out + 1] = { c = c, addon = name, off = off }
                break
            end
        end
    end
    return out
end

-- Beim Login vor Init: neue Kombinationen ausschalten und melden
function ns:CheckConflicts()
    self.db.conflictSeen = type(self.db.conflictSeen) == "table" and self.db.conflictSeen or {}
    for _, it in ipairs(self:Conflicts()) do
        local key = it.c.id .. ":" .. it.addon
        if not self.db.conflictSeen[key] then
            self.db.conflictSeen[key] = true
            for _, path in ipairs(it.c.paths) do self.SetPath(self.db, path, false) end
            self:Print(string.format(L["%s erkannt – ZyborcUI-Bereich „%s“ ausgeschaltet. Wieder an: /zyui → Info → Andere Addons."],
                it.addon, L[it.c.label]))
        end
    end
end

-- Bereich nach einem erkannten Ersatz-Addon wieder einschalten (Info-Seite)
function ns:EnableConflictArea(c)
    if InCombatLockdown() then self:Print(L["Im Kampf nicht möglich."]) return end
    local reload = false
    for _, path in ipairs(c.paths) do
        local toggle = path:match("^modules%.(.+)$")
        if toggle then
            if not self:SetModuleEnabled(toggle, true) then reload = true end
        else
            self.SetPath(self.db, path, true)
        end
    end
    self:ApplySettings()
    self:Print(string.format(L["„%s“ wieder eingeschaltet."], L[c.label]) .. (reload and (" " .. L["Wirkt nach /reload."]) or ""))
end

-- Fehlerbericht für GitHub/CurseForge: Version, Client, Klasse, ausgeschaltete Module, andere Addons, Fehler
function ns:BugReport()
    local lines = {}
    local function add(s) lines[#lines + 1] = s end
    local okB, ver, build, _, iface = pcall(GetBuildInfo)
    add("ZyborcUI " .. tostring(self.VERSION))
    if okB then add(string.format("Client %s (%s), Interface %s, %s", tostring(ver), tostring(build), tostring(iface),
        tostring(GetLocale and GetLocale() or "?"))) end
    local _, class = UnitClass("player")
    add(string.format("%s, Stufe %s", tostring(class), tostring(UnitLevel("player"))))
    local offMods = {}
    for k, v in pairs(self.db.modules or {}) do if v == false then offMods[#offMods + 1] = k end end
    table.sort(offMods)
    add("Module aus: " .. (#offMods > 0 and table.concat(offMods, ", ") or "-"))
    local conf = {}
    for _, it in ipairs(self:Conflicts()) do conf[#conf + 1] = it.addon .. " (" .. it.c.id .. (it.off and ", aus" or ", an") .. ")" end
    if self.Chat and self.Chat.Replacement then
        local rep = self.Chat:Replacement()
        if rep then conf[#conf + 1] = rep .. " (chat)" end
    end
    add("Andere Addons: " .. (#conf > 0 and table.concat(conf, ", ") or "-"))
    local errs = self:ErrorLines()
    add("")
    add(#errs > 0 and "Fehler:" or "Keine Fehler aufgezeichnet.")
    for _, e in ipairs(errs) do add(e) end
    return table.concat(lines, "\n")
end

-- Module: bekommen nach PLAYER_LOGIN ein :Init() und bei Sperrwechsel :OnLockChanged()
---------------------------------------------------------------------------

ns.modules = {}
function ns:RegisterModule(name, mod, toggle)
    self.modules[#self.modules + 1] = mod
    mod.name = name
    mod.toggle = toggle
    self[name] = mod
    return mod
end

-- Ist ein Modul eingeschaltet? (ns.db.modules[mod.toggle]; Module ohne Schalter immer an)
function ns:ModuleEnabled(mod)
    local key = mod.toggle
    return not key or not (self.db and self.db.modules) or self.db.modules[key] ~= false
end

local lastLockedReset
local function callModules(method, ...)
    for _, mod in ipairs(ns.modules) do
        if type(mod[method]) == "function" and ns:ModuleEnabled(mod) then
            local ok, err = pcall(mod[method], mod, ...)
            if not ok then ns:LogError((mod.name or "?") .. ":" .. method, err); geterrorhandler()(err) end
        end
    end
end

-- Alle Module übernehmen geänderte Einstellungen (Einstellungsfenster, Assistent).
function ns:ApplySettings()
    callModules("ApplySettings")
end

-- Modul live ein-/ausschalten. Module brauchen dafür :Disable() (und optional :Enable()).
-- Gibt false zurück, wenn ein Modul das nicht kann (dann braucht es /reload).
function ns:SetModuleEnabled(toggle, on)
    self.db.modules[toggle] = on and true or false
    local live = true
    for _, mod in ipairs(self.modules) do
        if mod.toggle == toggle then
            local ok, err = pcall(function()
                if on then
                    if not mod.initialized then
                        mod.initialized = true
                        if mod.Init then mod:Init() end
                    elseif mod.Enable then
                        mod:Enable()
                    end
                    if mod.ApplySettings then mod:ApplySettings() end
                elseif mod.Disable then
                    mod:Disable()
                elseif mod.initialized then
                    live = false
                end
            end)
            if not ok then ns:LogError((mod.name or "?") .. ":toggle", err); geterrorhandler()(err) end
        end
    end
    return live
end

-- Nach Profilwechsel/Import/Zurücksetzen: alles aus dem (neuen) ns.db übernehmen.
function ns:RefreshAll()
    self:AfterCombat("refreshAll", function()
        self:SetAccent()
        for _, m in ipairs(self.movers) do m:Apply() end
        for _, mod in ipairs(self.modules) do
            if mod.toggle then self:SetModuleEnabled(mod.toggle, self.db.modules[mod.toggle] ~= false) end
        end
        callModules("OnScaleChanged", self.db.scale)
        callModules("ApplySettings")
        lastLockedReset()
        self.LockChanged()
        if self.Config and self.Config.Refresh then self.Config:Refresh() end
    end)
end

---------------------------------------------------------------------------
-- Rückgängig machbare Änderungen an Blizzard-Objekten (Einkleiden ohne /reload aus- und
-- wieder einschalten). Alles, was ein Modul an fremden Objekten ändert, läuft über
-- Undo.Change: der Originalzustand wird beim ersten Mal gemerkt, Undo.Revert(gruppe) stellt
-- ihn wieder her, Undo.Reapply(gruppe) wendet die Änderungen erneut an.
-- Eigene Objekte (Flächen, Linien) meldet Undo.Own an – sie werden beim Ausschalten unsichtbar.
---------------------------------------------------------------------------

local Undo = { groups = {} }
ns.Undo = Undo

local KINDS = {
    alpha = { save = function(o) return o:GetAlpha() end, restore = function(o, v) o:SetAlpha(v or 1) end },
    own = { restore = function(o) o:SetAlpha(0) end },
    mouse = { save = function(o) return o:IsMouseEnabled() end, restore = function(o, v) o:EnableMouse(v and true or false) end },
    font = {
        save = function(o)
            local f, size, flags = o:GetFont()
            local r, g, b, a = o:GetTextColor()
            return { f, size, flags, r, g, b, a }
        end,
        restore = function(o, t)
            if t[1] then o:SetFont(t[1], t[2], t[3] or "") end
            if t[4] then o:SetTextColor(t[4], t[5], t[6], t[7]) end
        end,
    },
    points = {
        save = function(o)
            local pts = {}
            for i = 1, o:GetNumPoints() do
                local point, rel, relPoint, x, y = o:GetPoint(i)
                pts[i] = { point = point, rel = rel, relPoint = relPoint, x = x or 0, y = y or 0 }
            end
            return pts
        end,
        restore = function(o, pts)
            o:ClearAllPoints()
            for _, pt in ipairs(pts) do
                if pt.rel then
                    o:SetPoint(pt.point, pt.rel, pt.relPoint, pt.x, pt.y)
                else
                    o:SetPoint(pt.point, pt.x, pt.y)
                end
            end
        end,
    },
    texcoord = { save = function(o) return { o:GetTexCoord() } end, restore = function(o, t) o:SetTexCoord(unpack(t)) end },
    vertex = { save = function(o) return { o:GetVertexColor() } end, restore = function(o, t) o:SetVertexColor(unpack(t)) end },
    texture = {
        save = function(o)
            local okA, atlas = pcall(o.GetAtlas, o)
            return { atlas = okA and atlas or nil, file = o:GetTexture(), color = { o:GetVertexColor() } }
        end,
        restore = function(o, t)
            if t.atlas then o:SetAtlas(t.atlas) elseif t.file then o:SetTexture(t.file) end
            o:SetVertexColor(unpack(t.color))
        end,
    },
    statusbar = {
        save = function(sb)
            local tex = sb:GetStatusBarTexture()
            local okA, atlas = pcall(tex.GetAtlas, tex)
            return { atlas = okA and atlas or nil, file = tex:GetTexture(), color = { tex:GetVertexColor() } }
        end,
        restore = function(sb, t)
            local asset = t.atlas or t.file
            if asset then sb:SetStatusBarTexture(asset) end
            local tex = sb:GetStatusBarTexture()
            if tex then tex:SetVertexColor(unpack(t.color)) end
        end,
    },
    justify = { save = function(o) return o:GetJustifyH() end, restore = function(o, v) o:SetJustifyH(v) end },
    scale = { save = function(o) return o:GetScale() end, restore = function(o, v) o:SetScale(v) end },
}

function Undo.Group(name)
    local g = Undo.groups[name]
    if not g then
        g = { name = name, recs = {}, index = setmetatable({}, { __mode = "k" }), on = true }
        Undo.groups[name] = g
    end
    return g
end

-- fn mit aktueller Gruppe ausführen (alle Change/Own darin gehören zu ihr)
function Undo.Run(group, fn, ...)
    local prev = Undo.current
    Undo.current = group
    local ok, err = pcall(fn, ...)
    Undo.current = prev
    if not ok then ns:LogError("undo:" .. tostring(group), err); geterrorhandler()(err) end
    return ok
end

-- Änderung an obj; kind = Art (siehe KINDS), key unterscheidet mehrere Änderungen gleicher Art
-- (z. B. Masken). restoreFn ersetzt das Standard-Zurücksetzen der Art.
function Undo.Change(obj, kind, apply, key, restoreFn)
    if not obj then return false end
    local group = Undo.current
    if group then
        local g = Undo.Group(group)
        local idx = g.index[obj]
        if not idx then
            idx = {}
            g.index[obj] = idx
        end
        local k = key or kind
        local rec = idx[k]
        if not rec then
            local K = KINDS[kind] or {}
            local saved, okS = nil, true
            if K.save then okS, saved = pcall(K.save, obj) end
            rec = { obj = obj, kind = kind, saved = okS and saved or nil, valid = okS, restore = restoreFn }
            idx[k] = rec
            g.recs[#g.recs + 1] = rec
        end
        rec.apply = apply
    end
    return pcall(apply, obj)
end

function Undo.Own(obj)
    if obj then Undo.Change(obj, "own", function(o) o:SetAlpha(1) end) end
    return obj
end

function Undo.Hide(obj)
    if obj and obj.SetAlpha then Undo.Change(obj, "alpha", function(o) o:SetAlpha(0) end) end
end

function Undo.Revert(group)
    local g = Undo.groups[group]
    if not g then return end
    g.on = false
    for i = #g.recs, 1, -1 do
        local rec = g.recs[i]
        if rec.restore then
            pcall(rec.restore, rec.obj)
        elseif rec.valid then
            local K = KINDS[rec.kind]
            if K and K.restore then pcall(K.restore, rec.obj, rec.saved) end
        end
    end
end

function Undo.Reapply(group)
    local g = Undo.groups[group]
    if not g then return end
    g.on = true
    for _, rec in ipairs(g.recs) do
        if rec.apply then pcall(rec.apply, rec.obj) end
    end
end

function Undo.IsOff(group)
    local g = Undo.groups[group]
    return g and g.on == false
end

---------------------------------------------------------------------------
-- Sperren / Bearbeitungsmodus (wie ForeverRotation)
---------------------------------------------------------------------------

function ns:Locked()
    return self.db and self.db.locked and not self.editModeActive
end

local lastLocked
function lastLockedReset() lastLocked = nil end
local function lockChanged()
    local locked = ns:Locked() and true or false
    if locked == lastLocked then return end
    lastLocked = locked
    ns:AfterCombat("lock", function()
        for _, m in ipairs(ns.movers) do m:Refresh() end
        callModules("OnLockChanged", ns:Locked())
    end)
end
ns.LockChanged = lockChanged

local function setEditMode(on)
    if ns.editModeActive == on then return end
    ns.editModeActive = on
    lockChanged()
end

local function hookEditMode()
    if EventRegistry and EventRegistry.RegisterCallback and not ns.emRegistered then
        ns.emRegistered = true
        EventRegistry:RegisterCallback("EditMode.Enter", function() setEditMode(true) end, ns)
        EventRegistry:RegisterCallback("EditMode.Exit", function() setEditMode(false) end, ns)
    end
    if not ns.emHooked and EditModeManagerFrame and EditModeManagerFrame.HookScript then
        ns.emHooked = true
        EditModeManagerFrame:HookScript("OnShow", function() setEditMode(true) end)
        EditModeManagerFrame:HookScript("OnHide", function() setEditMode(false) end)
    end
end

---------------------------------------------------------------------------
-- Verschieben: eine Griff-Fläche über dem Rahmen, nur entsperrt und außerhalb des Kampfs
---------------------------------------------------------------------------

ns.movers = {}
-- Verschiebe-Fläche → Seite im Einstellungsfenster (Rechtsklick)
ns.MOVER_PAGES = { player = "player", target = "target", party = "group", raid = "raid", focus = "boss", boss = "boss",
    pet = "boss",
    combat = "combat", flight = "combat", infobar = "infobar", messenger = "chat", chatwin = "chattabs", tooltip = "tooltips",
    dialogue = "dialogue" }

local Mover = {}
Mover.__index = Mover

function Mover:Apply()
    local f, p = self.frame, ns.db.pos[self.key] or self.default
    f:ClearAllPoints()
    f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

function Mover:Save()
    local point, _, relPoint, x, y = self.frame:GetPoint()
    local g = ns.db.grid
    if g and g.snap and (g.size or 0) >= 4 then
        x = math.floor(x / g.size + 0.5) * g.size
        y = math.floor(y / g.size + 0.5) * g.size
        self.frame:ClearAllPoints()
        self.frame:SetPoint(point, UIParent, relPoint, x, y)
    end
    ns.db.pos[self.key] = { point, relPoint, math.floor(x + 0.5), math.floor(y + 0.5) }
    self:ShowCoords()
end

-- Pfeiltasten über dem Griff: 1 Pixel, mit Umschalt 10
function Mover:Nudge(dx, dy)
    if InCombatLockdown() then return end
    local p = ns.db.pos[self.key] or self.default
    ns.db.pos[self.key] = { p[1], p[2], (p[3] or 0) + dx, (p[4] or 0) + dy }
    self:Apply()
    self:ShowCoords()
end

function Mover:ShowCoords()
    local p = ns.db.pos[self.key] or self.default
    if self.coords then self.coords:SetFormattedText("%d, %d", p[3] or 0, p[4] or 0) end
end

function Mover:Refresh()
    local show = not ns:Locked() and not InCombatLockdown()
    self.handle:SetShown(show)
    self.handle:EnableMouse(show)
end

---------------------------------------------------------------------------
-- Ausrichtlinien beim Ziehen: Linien, sobald eine Kante oder Mitte des gezogenen Rahmens (fast) mit der
-- Bildschirmmitte oder einer Kante/Mitte eines anderen Rahmens übereinstimmt; beim Loslassen rastet er dort ein.
-- Alt gedrückt = frei ziehen. Alles in UIParent-Einheiten (Rahmen haben eigene Größen/Skalierung).
---------------------------------------------------------------------------

local SNAP = 6
local guide
local function guideFrame()
    if guide then return guide end
    guide = CreateFrame("Frame", nil, UIParent)
    guide:SetAllPoints(UIParent)
    guide:SetFrameStrata("TOOLTIP")
    guide.lines = {}
    guide:Hide()
    return guide
end

local function guideLine(i, vertical, pos, strong)
    local g = guideFrame()
    local t = g.lines[i]
    if not t then
        t = g:CreateTexture(nil, "OVERLAY")
        g.lines[i] = t
    end
    local c = ns.Theme.color.gold
    t:SetColorTexture(c[1], c[2], c[3], strong and 0.9 or 0.25)
    t:ClearAllPoints()
    if vertical then
        t:SetWidth(1)
        t:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos, 0)
        t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos, 0)
    else
        t:SetHeight(1)
        t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, pos)
        t:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, pos)
    end
    t:Show()
end

local function rectOf(f)
    local l, b, w, h = f:GetRect()
    if not l then return nil end
    local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return l * s, b * s, w * s, h * s, s
end

-- Bester Treffer: eigener Wert (Kante/Mitte) gegen Zielwerte → Verschiebung oder nil
local function bestSnap(own, targets)
    local best, bestTarget
    for _, o in ipairs(own) do
        for _, t in ipairs(targets) do
            local d = t - o
            if math.abs(d) <= SNAP and (not best or math.abs(d) < math.abs(best)) then best, bestTarget = d, t end
        end
    end
    return best, bestTarget
end

local function updateGuides(frame)
    local g = guideFrame()
    for _, t in ipairs(g.lines) do t:Hide() end
    frame.fuiSnapX, frame.fuiSnapY = nil, nil
    if IsAltKeyDown() then g:Show() return end
    local l, b, w, h = rectOf(frame)
    if not l then return end
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local xs, ys = { W / 2 }, { H / 2 }
    for _, m in ipairs(ns.movers) do
        local f = m.frame
        if f ~= frame and f:IsVisible() then
            local ol, ob, ow, oh = rectOf(f)
            if ol then
                xs[#xs + 1], xs[#xs + 2], xs[#xs + 3] = ol, ol + ow, ol + ow / 2
                ys[#ys + 1], ys[#ys + 2], ys[#ys + 3] = ob, ob + oh, ob + oh / 2
            end
        end
    end
    -- Bildschirmmitte immer schwach zeigen
    guideLine(1, true, W / 2, false)
    guideLine(2, false, H / 2, false)
    local dx, tx = bestSnap({ l, l + w / 2, l + w }, xs)
    local dy, ty = bestSnap({ b, b + h / 2, b + h }, ys)
    if dx then guideLine(3, true, tx, true) end
    if dy then guideLine(4, false, ty, true) end
    frame.fuiSnapX, frame.fuiSnapY = dx, dy
    g:Show()
end

function ns:StartGuides(frame)
    frame.fuiGuideAcc = 0
    guideFrame():SetScript("OnUpdate", function(_, el)
        frame.fuiGuideAcc = frame.fuiGuideAcc + el
        if frame.fuiGuideAcc < 0.03 then return end
        frame.fuiGuideAcc = 0
        updateGuides(frame)
    end)
    updateGuides(frame)
end

-- nach StopMovingOrSizing: an der Linie einrasten
function ns:StopGuides(frame)
    local g = guideFrame()
    g:SetScript("OnUpdate", nil)
    g:Hide()
    local dx, dy = frame.fuiSnapX, frame.fuiSnapY
    frame.fuiSnapX, frame.fuiSnapY = nil, nil
    if not (dx or dy) or IsAltKeyDown() then return end
    local _, _, _, _, s = rectOf(frame)
    local p, rel, rp, x, y = frame:GetPoint()
    if not p or not s or s == 0 then return end
    frame:ClearAllPoints()
    frame:SetPoint(p, rel or UIParent, rp, (x or 0) + (dx or 0) / s, (y or 0) + (dy or 0) / s)
end

function ns:RegisterMover(frame, key, default, label)
    local m = setmetatable({ frame = frame, key = key, default = default }, Mover)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    local h = CreateFrame("Frame", nil, frame)
    h:SetAllPoints(frame)
    h:SetFrameLevel(frame:GetFrameLevel() + 20)
    local bg = h:CreateTexture(nil, "OVERLAY")
    bg:SetAllPoints()
    bg:SetColorTexture(ns.rgba(ns.Theme.color.mover))
    local txt = h:CreateFontString(nil, "OVERLAY")
    txt:SetFont(ns.Theme.font.bold, 12, "OUTLINE")
    txt:SetPoint("CENTER")
    txt:SetText(label)
    local coords = h:CreateFontString(nil, "OVERLAY")
    coords:SetFont(ns.Theme.font.mono, 10, "OUTLINE")
    coords:SetPoint("TOP", txt, "BOTTOM", 0, -2)
    coords:SetTextColor(0.8, 0.82, 0.88)
    m.coords = coords
    local hint = h:CreateFontString(nil, "OVERLAY")
    hint:SetFont(ns.Theme.font.text, 9, "OUTLINE")
    hint:SetPoint("BOTTOM", 0, 3)
    hint:SetTextColor(0.6, 0.64, 0.72)
    hint:SetText(L["Ziehen (Alt = ohne Einrasten), Pfeiltasten (Umschalt = 10 px) · Rechtsklick: Einstellungen"])
    hint:Hide()
    local ARROWS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }
    h:SetScript("OnEnter", function()
        if InCombatLockdown() then return end
        hint:Show()
        h:EnableKeyboard(true)
    end)
    h:SetScript("OnLeave", function()
        hint:Hide()
        if not InCombatLockdown() then h:EnableKeyboard(false) end
    end)
    h:SetScript("OnKeyDown", function(_, key)
        local d = ARROWS[key]
        if InCombatLockdown() then return end
        h:SetPropagateKeyboardInput(not d)
        if d then
            local step = IsShiftKeyDown() and 10 or 1
            m:Nudge(d[1] * step, d[2] * step)
        end
    end)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end
        frame:StartMoving()
        ns:StartGuides(frame)
    end)
    h:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        ns:StopGuides(frame)
        if not InCombatLockdown() then m:Save() end
    end)
    -- Rechtsklick: passende Einstellungsseite öffnen
    h:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" or not ns.Config then return end
        local page = ns.MOVER_PAGES[key]
        if page then ns.Config:ShowPageKey(page) end
    end)
    h:Hide()
    m.handle = h

    self.movers[#self.movers + 1] = m
    m:Apply()
    m:ShowCoords()
    m:Refresh()
    return m
end

function ns:ResetPositions()
    self:AfterCombat("reset", function()
        wipe(self.db.pos)
        for _, m in ipairs(self.movers) do m:Apply() end
    end)
end

function ns:ApplyScale()
    self:AfterCombat("scale", function()
        callModules("OnScaleChanged", self.db.scale)
    end)
end

---------------------------------------------------------------------------
-- Blizzard-Rahmen ausblenden (Vorgehen wie oUF: Events abmelden, in versteckten Elternrahmen)
---------------------------------------------------------------------------

-- Eigene Fenster direkt am Kopf/Rand ziehen (ohne /zyui unlock). Position wie beim Verschiebe-Griff in ns.db.pos[key],
-- damit Entsperren, Raster-Einrasten und Zurücksetzen weiter gelten. handles = Flächen, die das Ziehen starten.
function ns:DragToMove(frame, handles, key)
    frame:SetMovable(true)
    local function save()
        for _, m in ipairs(ns.movers) do
            if m.key == key then m:Save() return end
        end
        local p, _, rp, x, y = frame:GetPoint()
        if p then ns.db.pos[key] = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) } end
    end
    for _, h in ipairs(handles) do
        h:EnableMouse(true)
        h:RegisterForDrag("LeftButton")
        h:HookScript("OnDragStart", function()
            if InCombatLockdown() and frame:IsProtected() then return end
            frame:StartMoving()
            frame.fuiMoving = true
            ns:StartGuides(frame)
        end)
        h:HookScript("OnDragStop", function()
            if not frame.fuiMoving then return end
            frame.fuiMoving = nil
            frame:StopMovingOrSizing()
            ns:StopGuides(frame)
            if frame.SetUserPlaced then pcall(frame.SetUserPlaced, frame, false) end
            save()
        end)
    end
end

local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
ns.hiddenParent = hiddenParent

-- Events bleiben angemeldet (Blizzard pflegt den Rahmen weiter, nur unsichtbar) – so lässt er
-- sich ohne /reload wieder zeigen. Nur außerhalb des Kampfs aufrufen (geschützte Rahmen).
local hiddenFrames = {}
function ns:HideBlizzardFrame(frame)
    if type(frame) == "string" then frame = _G[frame] end
    if not frame or hiddenFrames[frame] then return end
    hiddenFrames[frame] = { parent = frame:GetParent(), shown = frame:IsShown() }
    pcall(frame.Hide, frame)
    pcall(frame.SetParent, frame, hiddenParent)
end

function ns:ShowBlizzardFrame(frame)
    if type(frame) == "string" then frame = _G[frame] end
    local info = frame and hiddenFrames[frame]
    if not info then return end
    hiddenFrames[frame] = nil
    pcall(frame.SetParent, frame, info.parent or UIParent)
    if frame == PlayerFrame then
        pcall(frame.Show, frame)
    elseif frame == TargetFrame or frame == PetFrame then
        local ok, exists = pcall(UnitExists, frame == PetFrame and "pet" or "target")
        if ok and exists == true then pcall(frame.Show, frame) end
    end
end

---------------------------------------------------------------------------
-- Slash-Befehle
---------------------------------------------------------------------------

local function help()
    ns:Print(L["Befehle:"])
    print("  /zyui – " .. L["Einstellungen öffnen"])
    print("  /zyui setup – " .. L["Einrichtung erneut starten"])
    print("  /zyui <" .. L["Begriff"] .. "> – " .. L["Einstellungen durchsuchen, z. B. /zyui farbe"])
    print("  /zyui unlock – " .. L["Rahmen verschieben (oder Bearbeitungsmodus öffnen)"])
    print("  /zyui lock – " .. L["Rahmen fixieren"])
    print("  /zyui reset – " .. L["Positionen zurücksetzen"])
    print("  /zyui scale <0.5–2> – " .. L["Größe"] .. string.format(" (%.2f)", ns.db.scale))
    print("  /zyui profil – " .. L["Profil"] .. ": " .. tostring(ns.profileName))
    print("  /zyui status – " .. L["Version und Probleme beim Anlegen anzeigen"])
    print("  /zyui kb – " .. L["Tastenbelegungs-Modus (Maus über Knopf, Taste drücken)"])
    print("  /zyui neu – " .. L["Was ist neu"])
    print("  /zyui pull [10] – " .. L["Pull-Countdown für die Gruppe (0 = abbrechen)"])
    print("  /zyui w – " .. L["Flüsterfenster öffnen/schließen"])
    print("  /zyui blizzard – " .. L["Blizzard-Eigen-/Zielrahmen aus- oder einblenden"] .. " ("
        .. (ns.db.hideBlizzard and L["ausgeblendet"] or L["sichtbar"]) .. ")")
end

SLASH_ZYBORCUI1 = "/zyui"
SLASH_ZYBORCUI2 = "/fui" -- alter Befehl (ForeverUI) bleibt
SlashCmdList.ZYBORCUI = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local cmd, arg = msg:match("^(%S*)%s*(.-)$")
    if cmd == "unlock" or cmd == "lock" then
        if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]); return end
        ns.db.locked = (cmd == "lock")
        lockChanged()
        ns:Print(ns.db.locked and L["Fixiert."] or L["Entsperrt: Rahmen mit der linken Maustaste ziehen, dann /zyui lock."])
    elseif cmd == "reset" then
        ns:ResetPositions()
        ns:Print(L["Positionen zurückgesetzt."])
    elseif cmd == "scale" then
        local v = tonumber(arg)
        if not v or v < 0.5 or v > 2 then ns:Print(L["Größe zwischen 0.5 und 2 angeben, z. B. /zyui scale 0.9"]); return end
        ns.db.scale = v
        ns:ApplyScale()
        ns:Print(L["Größe"] .. ": %.2f", v)
    elseif cmd == "status" then
        ns:Print("Version %s", tostring(ns.VERSION))
        local problems = ns.Auras and ns.Auras.Status and ns.Auras:Status() or {}
        if #problems == 0 then print("  " .. L["Auren: alles angelegt."]) end
        local ok, lines = pcall(ns.Auras.Snapshot, ns.Auras, "/zyui status")
        if ok then
            for i = 2, #lines do print("  " .. lines[i]) end
        end
        local errs = ns:ErrorLines()
        if #errs == 0 then
            print("  " .. L["Fehlerprotokoll: leer."])
        else
            print("  " .. string.format(L["Fehlerprotokoll: %d Stellen (Info-Seite: kopieren/leeren)"], #errs))
            for i = 1, math.min(10, #errs) do print("    " .. errs[i]) end
        end
    elseif cmd == "" or cmd == "config" or cmd == "options" then
        if ns.Config then ns.Config:Toggle() else help() end
    elseif cmd == "help" then
        help()
    elseif cmd == "suche" or cmd == "search" or cmd == "find" then
        if ns.Config then ns.Config:Search(arg) end
    elseif cmd == "profil" or cmd == "profile" then
        ns:Print("%s: %s (%s)", L["Profil"], tostring(ns.profileName), table.concat(ns:ProfileNames(), ", "))
    elseif cmd == "dev" then
        ns.global.dev = not ns.global.dev
        ns:Print("Entwicklerdaten: %s", ns.global.dev and "an" or "aus")
    elseif cmd == "kb" or cmd == "bind" or cmd == "keybind" then
        if ns.Comfort then ns.Comfort:SetKeybindMode(not ns.Comfort.kbActive) end
    elseif cmd == "dump" then
        -- Aufbau eines Fensters speichern (zum Nachbessern), z. B. /zyui dump QuestFrame
        local name = msg:match("^%S+%s+(%S+)")
        local orig = name and (function()
            for k in pairs(_G) do
                if type(k) == "string" and k:lower() == name then return k end
            end
        end)()
        if orig and ns.Skins and ns.Skins.Dump and ns.Skins:Dump(orig, true) then
            ns:Print(L["Aufbau von %s gespeichert – nach /reload in ZyborcUIDB."], orig)
        else
            ns:Print(L["Fenster nicht gefunden: %s"], tostring(name))
        end
    elseif cmd == "w" or cmd == "whisper" or cmd == "flüstern" then
        if ns.Messenger and ns.Messenger.Toggle then ns.Messenger:Toggle() end
    elseif cmd == "pull" then
        if ns.CombatBar and ns.CombatBar.Pull then ns.CombatBar:Pull(tonumber(arg)) end
    elseif cmd == "neu" or cmd == "new" or cmd == "news" then
        if ns.Config and ns.Config.ShowPageKey then ns.Config:ShowPageKey("news") end
    elseif cmd == "setup" then
        if ns.Config then ns.Config:ShowSetup(1) end
    elseif cmd == "blizzard" then
        ns.db.hideBlizzard = not ns.db.hideBlizzard
        if ns.UnitFrames and ns.UnitFrames.ApplyBlizzard then ns.UnitFrames:ApplyBlizzard() end
        ns:Print(ns.db.hideBlizzard and L["Blizzard-Rahmen werden ausgeblendet."] or L["Blizzard-Rahmen werden wieder gezeigt."])
    else
        -- unbekanntes Wort: als Suche in den Einstellungen behandeln (/zyui farbe)
        if ns.Config then ns.Config:Search(msg) else help() end
    end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            ns:InitDB()
            applyAccent()
        end
        hookEditMode()
    elseif event == "PLAYER_LOGIN" then
        hookEditMode()
        ns:Try("conflicts", ns.CheckConflicts, ns)
        for _, mod in ipairs(ns.modules) do
            if ns:ModuleEnabled(mod) then mod.initialized = true end
        end
        callModules("Init")
        lastLocked = nil
        lockChanged()
        ns:Print(L["geladen. /zyui öffnet die Einstellungen, /zyui help zeigt die Befehle."])
    elseif event == "PLAYER_REGEN_DISABLED" then
        for _, m in ipairs(ns.movers) do m.handle:Hide() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        for key, fn in pairs(pending) do
            pending[key] = nil
            local ok, err = pcall(fn)
            if not ok then geterrorhandler()(err) end
        end
        for _, m in ipairs(ns.movers) do m:Refresh() end
    end
end)
