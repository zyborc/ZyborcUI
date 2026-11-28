-- ZyborcUI – Klick-Zauber (Klick-Heilen) auf den eigenen Einheitenrahmen.
--
-- Forever kennt kein Clique (ClickCastFrames fehlt). Wir setzen die Belegung direkt als sichere
-- Attribute der Knöpfe (SecureUnitButtonTemplate): "<modifikator>type<taste>" = spell/target/
-- togglemenu/macro, dazu "spell<taste>" bzw. "macrotext<taste>". Der Client führt das beim Klick
-- selbst aus – auch im Kampf. Ändern lässt sich die Belegung nur außerhalb des Kampfs.
--
-- ns.db.clicks.bindings = { { mod = "shift-", button = "1", type = "spell", spell = "Flash of Light" }, … }
-- mod: "" (ohne), "shift-", "ctrl-", "alt-", Kombinationen in Blizzards Reihenfolge alt-ctrl-shift-.

local _, ns = ...
local L = ns.L

local CC = ns:RegisterModule("ClickCast", {})
CC.buttons = {}                                         -- [Knopf] = Bereich ("group", "unitframes")
local applied = setmetatable({}, { __mode = "k" })      -- [Knopf] = gesetzte Attribute

CC.MODS = {
    { "", L["Ohne"] }, { "shift-", L["Umschalt"] }, { "ctrl-", L["Strg"] }, { "alt-", L["Alt"] },
    { "ctrl-shift-", L["Strg+Umschalt"] }, { "alt-shift-", L["Alt+Umschalt"] }, { "alt-ctrl-", L["Alt+Strg"] },
}
CC.BUTTONS = {
    { "1", L["Linksklick"] }, { "2", L["Rechtsklick"] }, { "3", L["Mittelklick"] },
    { "4", L["Maustaste 4"] }, { "5", L["Maustaste 5"] },
}
CC.TYPES = {
    { "spell", L["Zauber"] }, { "target", L["Anwählen"] }, { "menu", L["Menü"] }, { "macro", L["Makro"] },
}

local DEFAULT_BINDINGS = {
    { mod = "", button = "1", type = "target" },
    { mod = "", button = "2", type = "menu" },
}

-- Heil-/Hilfszauber je Klasse für "Vorschläge" (Rang 1; der Client wirkt per Name den höchsten Rang)
local SUGGEST = {
    PALADIN = { 19750, 635, 4987, 1152, 1022, 633 },   -- Lichtblitz, Heiliges Licht, Reinigung, Läutern, Segen des Schutzes, Handauflegung
    PRIEST = { 2061, 2054, 2050, 139, 17, 527 },        -- Blitzheilung, Heilung, Geringe Heilung, Erneuerung, Machtwort: Schild, Magiebannung
    DRUID = { 774, 8936, 5185, 2782, 2893 },            -- Verjüngung, Nachwachsen, Heilende Berührung, Fluch aufheben, Giftaufhebung
    SHAMAN = { 8004, 331, 1064, 526, 2870 },            -- Geringe Welle der Heilung, Welle der Heilung, Kettenheilung, Gift heilen, Krankheit heilen
    MAGE = { 475, 1459 },                                -- Fluch aufheben, Arkane Intelligenz
    WARLOCK = { 5697 },                                  -- Unendlicher Atem
    WARRIOR = { 3411 },                                  -- Einschreiten (falls vorhanden)
    ROGUE = {}, HUNTER = {},
}
-- Reihenfolge der Belegungen für Vorschläge
local SUGGEST_SLOTS = {
    { "", "1" }, { "shift-", "1" }, { "ctrl-", "1" }, { "alt-", "1" }, { "shift-", "2" }, { "ctrl-", "2" }, { "alt-", "2" },
}

function CC:Bindings()
    local c = ns.db.clicks
    if type(c.bindings) ~= "table" then c.bindings = ns.deepCopy(DEFAULT_BINDINGS) end
    return c.bindings
end

function CC:ResetBindings()
    ns.db.clicks.bindings = ns.deepCopy(DEFAULT_BINDINGS)
    self:ApplyAll()
end

local function spellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" then return n end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok and type(n) == "string" then return n end
    end
end
CC.SpellName = spellName

-- Kennt der Spieler den Zauber (per Name)?
function CC:Knows(name)
    if type(name) ~= "string" or name == "" then return false end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok and type(info) == "table" and info.spellID then
            if C_SpellBook and C_SpellBook.IsSpellKnown then
                local okK, known = pcall(C_SpellBook.IsSpellKnown, info.spellID)
                if okK and type(known) == "boolean" then return known end
            end
            if IsPlayerSpell then
                local okP, known = pcall(IsPlayerSpell, info.spellID)
                if okP and type(known) == "boolean" then return known end
            end
            return true
        end
    end
    return false
end

-- Vorschläge: bekannte Heilzauber der Klasse auf freie Plätze legen. Gibt die Anzahl zurück.
function CC:Suggest()
    local _, class = UnitClass("player")
    local list = SUGGEST[class or ""] or {}
    local binds = self:Bindings()
    local used = {}
    for _, b in ipairs(binds) do used[b.mod .. b.button] = true end
    local slot, added = 1, 0
    for _, id in ipairs(list) do
        local name = spellName(id)
        local have = false
        for _, b in ipairs(binds) do if b.spell == name then have = true end end
        if name and not have and self:Knows(name) then
            while SUGGEST_SLOTS[slot] and used[SUGGEST_SLOTS[slot][1] .. SUGGEST_SLOTS[slot][2]] do slot = slot + 1 end
            local s = SUGGEST_SLOTS[slot]
            if not s then break end
            binds[#binds + 1] = { mod = s[1], button = s[2], type = "spell", spell = name }
            used[s[1] .. s[2]] = true
            added = added + 1
        end
    end
    self:ApplyAll()
    return added
end

-- Belegung auf einen Knopf schreiben (nur außerhalb des Kampfs)
function CC:ApplyTo(btn)
    if InCombatLockdown() then return false end
    local list = applied[btn]
    if not list then
        -- Grundbelegung der Rahmen (vom Anlegen) gehört ab jetzt uns
        list = { "*type1", "*type2" }
        applied[btn] = list
    end
    for _, attr in ipairs(list) do btn:SetAttribute(attr, nil) end
    wipe(list)
    local function set(attr, value)
        btn:SetAttribute(attr, value)
        list[#list + 1] = attr
    end
    local area = self.buttons[btn]
    -- Gruppe/Schlachtzug: immer Belegungen; Eigen-/Ziel-/Fokusrahmen: abschaltbar; Gegner (Boss): nur Anwählen/Menü
    local useBindings = area == "group" or (area == "unitframes" and ns.db.clicks.unitframes ~= false)
    local binds = useBindings and self:Bindings() or DEFAULT_BINDINGS
    for _, b in ipairs(binds) do
        local pre = (b.mod == "" or not b.mod) and "*" or b.mod
        local n = b.button or "1"
        if b.type == "target" then
            set(pre .. "type" .. n, "target")
        elseif b.type == "menu" then
            set(pre .. "type" .. n, "togglemenu")
        elseif b.type == "spell" and type(b.spell) == "string" and b.spell ~= "" then
            set(pre .. "type" .. n, "spell")
            set(pre .. "spell" .. n, b.spell)
        elseif b.type == "macro" and type(b.macro) == "string" and b.macro ~= "" then
            set(pre .. "type" .. n, "macro")
            set(pre .. "macrotext" .. n, b.macro)
        end
    end
    return true
end

function CC:Register(btn, area)
    if not btn then return end
    self.buttons[btn] = area or "group"
    if not InCombatLockdown() then btn:RegisterForClicks("AnyUp") end
    ns:AfterCombat("clicks", function() CC:ApplyAll() end)
end

function CC:ApplyAll()
    ns:AfterCombat("clicks", function()
        for btn in pairs(CC.buttons) do CC:ApplyTo(btn) end
    end)
end

function CC:Init()
    self:Bindings()
    self:ApplyAll()
end

function CC:ApplySettings()
    self:ApplyAll()
end

-- Kurzbeschreibung einer Belegung ("Umschalt + Linksklick")
function CC:Describe(b)
    local function label(list, key)
        for _, o in ipairs(list) do if o[1] == key then return o[2] end end
        return key
    end
    local m = label(self.MODS, b.mod or "")
    local k = label(self.BUTTONS, b.button or "1")
    return (b.mod == "" and "" or (m .. " + ")) .. k
end
