-- ZyborcUI – Einstellungsfenster (/zyui) und Einrichtungs-Assistent (erster Start, /zyui setup).
--
-- Jede Option ist EIN Eintrag (Typ, Schlüssel in ns.db, Beschriftung, Beschreibung, ggf. "braucht /reload").
-- Daraus entstehen die Seiten, die Suche und "Seite zurücksetzen" (Standardwerte aus ns.DEFAULTS).
-- Aussehen: Bausteine aus ConfigKit.lua (ns.CK) – Seitenleiste, Karten je Abschnitt, Schalter, Segmente, Regler.
-- Eine Seite stapelt ihre Elemente selbst (page:Add + page:Relayout): eine Überschrift beginnt eine Karte, alles
-- danach wandert in diese Karte; Zeilen bekommen Trennlinien, umbrechende Texte passen sich über :OnWidth an.

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L
local K = ns.CK
local P = K.P
local rgba = K.rgba

local Config = ns:RegisterModule("Config", {})

local WIDTH, HEIGHT, NAV = 920, 640, 232
local CONTENT_W = WIDTH - NAV - 72
local CARD_PAD = 18
local INNER_W = CONTENT_W - 2 * CARD_PAD

---------------------------------------------------------------------------
-- Werte lesen/schreiben
---------------------------------------------------------------------------

local function getValue(spec)
    if spec.get then return spec.get() end
    return ns.GetPath(ns.db, spec.key)
end

local function setValue(spec, v)
    if spec.set then spec.set(v) else ns.SetPath(ns.db, spec.key, v) end
    if spec.onChange then spec.onChange(v) end
    if spec.reload then Config:NeedReload() end
    if not spec.noApply then ns:ApplySettings() end
    -- Schalter umgelegt: abhängige Optionen der Seite neu ausgrauen (nicht bei jedem Schieberegler-Schritt)
    if spec.type ~= "slider" then
        local cur = Config.frame and Config.frame.current
        if cur and cur.Refresh then cur:Refresh() end
    end
end

local function defaultValue(spec)
    if not spec.key then return nil end
    return ns.deepCopy(ns.GetPath(ns.DEFAULTS, spec.key))
end

local function scrollPage(delta)
    local sf = Config.frame and Config.frame.scroll
    if sf then sf:ScrollTo(sf:GetVerticalScroll() - delta * 56) end
end

---------------------------------------------------------------------------
-- Zeilen: Beschriftung + Beschreibung links, Bedienelement rechts (bei breiten Elementen darunter)
---------------------------------------------------------------------------

local measureFS
local function textWidth(text, kind, size)
    if not measureFS then
        local holder = CreateFrame("Frame", nil, UIParent)
        holder:Hide()
        measureFS = holder:CreateFontString(nil, "OVERLAY")
    end
    measureFS:SetFont(T.font[kind or "bold"], size or 12, "")
    measureFS:SetText(text or "")
    return measureFS:GetStringWidth()
end

local function SettingRow(parent, spec, clickable)
    local row = CreateFrame(clickable and "Button" or "Frame", nil, parent)
    row.row = true
    row:SetSize(INNER_W, 52)
    row.label = K.Text(row, "text", 13, P.text)
    row.label:SetWordWrap(true)
    row.label:SetJustifyV("TOP")
    row.label:SetText(spec.label or "")
    if spec.tip then
        row.desc = K.Text(row, "text", 11, P.dim)
        row.desc:SetWordWrap(true)
        row.desc:SetJustifyV("TOP")
        row.desc:SetText(spec.tip)
    end
    if spec.reload then
        row.pill = K.Pill(row, "/reload", P.dim)
        K.Tip(row.pill, L["Wirkt nach /reload."])
    end
    function row:OnWidth(w)
        if not w or w <= 0 then return end
        local ctrl = self.control
        local side = ctrl and not self.stack
        local tw = w - (side and (ctrl:GetWidth() + 28) or 0)
        local pw = self.pill and (self.pill:GetWidth() + 8) or 0
        self.label:SetWidth(math.max(40, tw - pw))
        local h = self.label:GetStringHeight()
        if self.desc then
            self.desc:SetWidth(math.max(40, tw))
            h = h + 4 + self.desc:GetStringHeight()
        end
        local textH = math.ceil(h)
        local ch = ctrl and ctrl:GetHeight() or 0
        local inner = (ctrl and self.stack) and (textH + 10 + ch) or math.max(textH, ch)
        self:SetHeight(inner + 26)
        local top = 13 + ((ctrl and not self.stack) and math.floor((inner - textH) / 2) or 0)
        self.label:ClearAllPoints()
        self.label:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
        if self.pill then
            self.pill:ClearAllPoints()
            self.pill:SetPoint("TOPLEFT", self.label, "TOPLEFT", math.min(self.label:GetStringWidth(), tw - pw) + 8, 1)
        end
        if self.desc then
            self.desc:ClearAllPoints()
            self.desc:SetPoint("TOPLEFT", self.label, "BOTTOMLEFT", 0, -4)
        end
        if ctrl then
            ctrl:ClearAllPoints()
            if self.stack then
                ctrl:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(13 + textH + 10))
            else
                ctrl:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            end
        end
    end
    if clickable then
        row.hl = K.Round(row, 8, P.hover, "BACKGROUND", -3, { -10, 2 })
        row.hl:SetAlpha(0)
    end
    return row
end

-- Schalter-Zeile: ganze Zeile klickbar
local function Check(parent, spec)
    local row = SettingRow(parent, spec, true)
    row.control = K.Toggle(row)
    function row:Refresh() self.control:SetOn(getValue(spec)) end
    row:SetScript("OnClick", function(self)
        setValue(spec, not getValue(spec))
        self:Refresh()
    end)
    row:SetScript("OnEnter", function(self) self.hl:SetAlpha(0.6) end)
    row:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) end)
    row.control:SetOn(getValue(spec), true)
    row:OnWidth(INNER_W)
    return row
end

local function Slider(parent, spec)
    local row = SettingRow(parent, spec)
    row.control = K.Slider(row, {
        min = spec.min, max = spec.max, step = spec.step, fmt = spec.fmt, label = spec.label,
        get = function() return getValue(spec) end,
        set = function(v) setValue(spec, v) end,
        default = spec.key and function() return ns.GetPath(ns.DEFAULTS, spec.key) end,
        wheel = scrollPage,
    })
    function row:Refresh() self.control:Refresh() end
    row:EnableMouseWheel(false)
    row:OnWidth(INNER_W)
    return row
end

-- Akzentfarben als Farbkreise
local function swatchColor(v)
    if v == "class" then
        local _, cf = UnitClass("player")
        local cc = cf and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cf]
        if cc then return { cc.r, cc.g, cc.b } end
    end
    return ns.ACCENTS and ns.ACCENTS[v] or { 0.5, 0.5, 0.5 }
end

-- Auswahl: Farbkreise, Segmente (wenn sie passen) oder Aufklappliste
local function Choice(parent, spec)
    local row = SettingRow(parent, spec)
    local get = function() return getValue(spec) end
    local set = function(v) setValue(spec, v) end
    if spec.swatch then
        local opts = {}
        for _, o in ipairs(spec.options) do opts[#opts + 1] = { o[1], o[2], function() return swatchColor(o[1]) end } end
        row.control = K.Swatches(row, opts, get, set)
    else
        local natural = 6
        for _, o in ipairs(spec.options) do natural = natural + math.ceil(textWidth(o[2], "bold", 12)) + 26 end
        if natural <= 330 and #spec.options <= 4 then
            row.control = K.Segmented(row, spec.options, get, set)
        else
            local mw = 0
            for _, o in ipairs(spec.options) do mw = math.max(mw, textWidth(o[2], "text", 12)) end
            row.control = K.Dropdown(row, math.max(170, math.min(240, math.ceil(mw) + 52)), spec.options, get, set)
        end
    end
    function row:Refresh() self.control:Refresh() end
    row:OnWidth(INNER_W)
    return row
end

-- Abschnitts-Überschrift: beginnt eine Karte
local function Heading(parent, text, pillText)
    local row = CreateFrame("Frame", nil, parent)
    row.isHeading = true
    row:SetHeight(18)
    row.text = K.Text(row, "bold", 13, P.text)
    row.text:SetPoint("BOTTOMLEFT", 0, 0)
    row.text:SetText(text or "")
    if (text or "") == "" then row.noHead = true end
    if pillText then
        row.pill = K.Pill(row, pillText, nil, true)
        row.pill:SetPoint("LEFT", row.text, "RIGHT", 10, 0)
    end
    return row
end

-- Hinweis (Kasten mit Info-Symbol); color ~= nil → hervorgehoben
local function Note(parent, text, color)
    return K.Callout(parent, text, color ~= nil)
end

local function Para(parent, text, color)
    return K.Para(parent, text, color)
end

local function Button(parent, text, width, primary)
    return K.Button(parent, text, width, primary and "primary" or "secondary")
end

local function ConfirmButton(parent, text, width, fn, kind)
    return K.ConfirmButton(parent, text, width, fn, kind)
end

-- Knopfreihe, bricht bei Bedarf um
local function ButtonRow(parent, buttons)
    local row = CreateFrame("Frame", nil, parent)
    row:SetHeight(30)
    row.buttons = {}
    for _, def in ipairs(buttons) do
        local b
        if def.confirm then
            b = K.ConfirmButton(row, def.label, nil, def.fn, def.kind or "secondary")
        else
            b = K.Button(row, def.label, nil, def.kind or (def.primary and "primary" or "secondary"))
            b:SetScript("OnClick", def.fn)
        end
        b:Fit(def.minWidth or 96)
        row.buttons[#row.buttons + 1] = b
    end
    function row:OnWidth(w)
        local x, y = 0, 0
        for _, b in ipairs(self.buttons) do
            if b:IsShown() then
                local bw = b:GetWidth()
                if x > 0 and x + bw > w then x, y = 0, y + 38 end
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
                x = x + bw + 8
            end
        end
        self:SetHeight(y + 30)
    end
    row:OnWidth(INNER_W)
    return row
end

local function Edit(parent, width, height, multi, placeholder)
    return K.Input(parent, width, height or 30, multi, placeholder)
end

-- Aufzählung (Was ist neu)
local function Bullets(parent, lines)
    local f = CreateFrame("Frame", nil, parent)
    f.items = {}
    for i, line in ipairs(lines) do
        local dot = f:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(K.MEDIA .. "circle16")
        dot:SetSize(5, 5)
        local t = K.Text(f, "text", 12, P.text)
        t:SetWordWrap(true)
        t:SetJustifyV("TOP")
        t:SetText(line)
        f.items[i] = { dot = dot, text = t }
    end
    function f:Paint() for _, it in ipairs(self.items) do it.dot:SetVertexColor(K.Accent()) end end
    function f:OnWidth(w)
        local y = 0
        for i, it in ipairs(self.items) do
            if i > 1 then y = y + 8 end
            it.text:SetWidth(w - 18)
            it.text:ClearAllPoints()
            it.text:SetPoint("TOPLEFT", self, "TOPLEFT", 18, -y)
            it.dot:ClearAllPoints()
            it.dot:SetPoint("TOPLEFT", self, "TOPLEFT", 4, -y - 6)
            y = y + math.ceil(it.text:GetStringHeight())
        end
        self:SetHeight(math.max(10, y))
    end
    K.Register(f)
    f:Paint()
    f:OnWidth(INNER_W)
    return f
end

-- Befehls-Liste: Befehl (Mono, Akzent) | Beschreibung
local function CommandList(parent, list)
    local f = CreateFrame("Frame", nil, parent)
    f.rows = {}
    for i, it in ipairs(list) do
        local cmd = K.Text(f, "mono", 12)
        cmd:SetText(it[1])
        local d = K.Text(f, "text", 12, P.dim)
        d:SetText(it[2])
        f.rows[i] = { cmd = cmd, desc = d }
    end
    function f:Paint() for _, r in ipairs(self.rows) do r.cmd:SetTextColor(K.Accent()) end end
    function f:OnWidth(w)
        for i, r in ipairs(self.rows) do
            r.cmd:ClearAllPoints()
            r.cmd:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(i - 1) * 26)
            r.desc:ClearAllPoints()
            r.desc:SetPoint("TOPLEFT", self, "TOPLEFT", 190, -(i - 1) * 26)
            r.desc:SetWidth(w - 190)
        end
        self:SetHeight(#self.rows * 26 - 8)
    end
    K.Register(f)
    f:Paint()
    f:OnWidth(INNER_W)
    return f
end

---------------------------------------------------------------------------
-- Optionen (Daten)
---------------------------------------------------------------------------

local function check(key, label, tip, extra)
    local s = { type = "check", key = key, label = label, tip = tip }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end
local function slider(key, label, min, max, step, fmt, tip, extra)
    local s = { type = "slider", key = key, label = label, min = min, max = max, step = step, fmt = fmt, tip = tip }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end
local function choice(key, label, options, tip, extra)
    local s = { type = "choice", key = key, label = label, options = options, tip = tip }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end
-- Modul-Schalter: live über ns:SetModuleEnabled
local function moduleCheck(toggle, label, tip)
    return {
        type = "check", key = "modules." .. toggle, label = label, tip = tip, noApply = true,
        set = function(v)
            if not ns:SetModuleEnabled(toggle, v) then Config:NeedReload() end
        end,
    }
end
local function header(text) return { type = "header", text = text } end
local function note(text, color) return { type = "note", text = text, color = color } end
local PORTRAIT = { { "3d", L["3D-Kopf"] }, { "2d", L["Bild"] }, { "class", L["Klasse"] }, { "off", L["Aus"] } }
local HEALTH_TEXT = { { "both", L["Wert + %"] }, { "curmax", L["Wert / Max"] }, { "curmaxpct", L["Wert / Max + %"] },
    { "value", L["Wert"] }, { "percent", L["Prozent"] }, { "deficit", L["Fehlt"] }, { "none", L["Aus"] } }
local TEXT_POS = { { "split", L["Links + rechts"] }, { "left", L["Links"] }, { "center", L["Mitte"] }, { "right", L["Rechts"] } }
local POWER_POS = { { "outside", L["Neben dem Balken"] }, { "inside", L["Im Balken"] } }
local HEALTH_COLOR = { { "class", L["Klasse/Gesinnung"] }, { "gradient", L["Nach Leben"] }, { "dark", L["Dunkel"] } }

local function frameItems(which)
    local p = "frames." .. which .. "."
    local items = {
        header(L["Größe"]),
        slider(p .. "scale", L["Größe dieses Rahmens"], 0.5, 2, 0.05, "%.2f",
            L["Zusätzlich zur Gesamtgröße unter Allgemein."]),
        slider(p .. "width", L["Breite"], 200, 520, 5, "%d", L["Balken und Texte passen sich an. Im Kampf erst danach."]),
        slider(p .. "height", L["Höhe"], 50, 160, 2, "%d",
            L["Höhe des ganzen Rahmens. Das Porträt wächst mit. Reicht die Höhe nicht für die Balken, nimmt ZyborcUI die nötige Mindesthöhe."]),
        slider(p .. "healthHeight", L["Höhe des Lebensbalkens"], 8, 60, 1, "%d"),
        slider(p .. "powerHeight", L["Höhe des Ressourcenbalkens"], 0, 30, 1, "%d", L["0 = Ressourcenbalken aus."]),
        header(L["Leben"]),
        choice(p .. "healthText", L["Lebens-Text"], HEALTH_TEXT,
            L["Wert / Max: aktuelles und maximales Leben. Fehlt: wie viel Leben fehlt (leer bei vollem Leben). Im Kampf zeigt Blizzard die geheimen Werte für uns an."]),
        choice(p .. "healthPos", L["Position des Lebens-Texts"], TEXT_POS,
            L["Links + rechts: Wert links, Prozent rechts. Sonst alles in einer Zeile."]),
        slider(p .. "fontSize", L["Schriftgröße der Zahlen"], 8, 20, 1, "%d"),
        choice(p .. "healthColor", L["Farbe des Lebensbalkens"], HEALTH_COLOR,
            L["Nach Leben: von Grün über Gelb nach Rot – funktioniert auch im Kampf."]),
        check(p .. "healPred", L["Eingehende Heilung anzeigen"],
            L["Hellgrüner Balken direkt hinter dem Leben: so weit steigt es, wenn die gerade gezauberten Heilungen landen. Funktioniert auch im Kampf."]),
        check(p .. "absorbs", L["Schilde anzeigen"], L["Hellblauer Balken für Schaden, den Schilde (Absorption) noch auffangen."]),
        header(L["Ressource (Mana, Wut, Energie)"]),
        choice(p .. "powerText", L["Ressourcen-Text"], HEALTH_TEXT),
        choice(p .. "powerPos", L["Position des Ressourcen-Texts"], POWER_POS,
            L["Im Balken: am besten mit einem Ressourcenbalken ab etwa 10 Pixel Höhe."]),
        header(L["Inhalt"]),
        choice(p .. "portrait", L["Porträt"], PORTRAIT, L["3D-Kopf: animiertes Modell. Bild: klassisches 2D-Porträt. Klasse: Klassensymbol bei Spielern."]),
        check(p .. "raidIcon", L["Zielmarkierung (Totenkopf usw.)"], L["Mittig auf der Oberkante des Rahmens."]),
    }
    if which == "player" then
        items[#items + 1] = check(p .. "combo", L["Combo-Punkte"], L["Nur für Klassen mit Combo-Punkten (Schurke, Druide in Katzengestalt)."])
    else
        items[#items + 1] = header(L["Zauberleiste"])
        items[#items + 1] = check(p .. "castbar", L["Zauberleiste im Zielrahmen"], L["Gold = unterbrechbar, grau mit Schild = nicht unterbrechbar."])
        items[#items + 1] = check(p .. "castTime", L["Restzeit anzeigen"])
        items[#items + 1] = check(p .. "castIcon", L["Zaubersymbol anzeigen"])
        items[#items + 1] = slider(p .. "castHeight", L["Höhe der Zauberleiste"], 10, 32, 1, "%d")
        items[#items + 1] = header(L["Ziel des Ziels"])
        items[#items + 1] = check(p .. "tot", L["Ziel des Ziels (ToT) über dem Zielrahmen"], L["Ein- und Ausblenden wirkt erst nach dem Kampf."])
        items[#items + 1] = slider(p .. "totWidth", L["Breite"], 80, 240, 5, "%d")
        items[#items + 1] = check(p .. "totHealth", L["Leben anzeigen"], L["Schmaler Lebensbalken und Prozent – Farbe wie im Zielrahmen. Höhe ändert sich erst nach dem Kampf."])
    end
    return items
end

local function previewButtons(modName)
    return { type = "buttons", buttons = {
        { label = L["Vorschau an/aus"], width = 150, primary = true, fn = function()
            local m = ns[modName]
            if m and m.TogglePreview then m:TogglePreview() end
        end },
        { label = L["Verschieben"], width = 120, fn = function()
            if InCombatLockdown() then return end
            ns.db.locked = not ns.db.locked
            ns.LockChanged()
        end },
    } }
end

local function compactFrameItems(p, withSpacing)
    local items = {
        slider(p .. "scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
        slider(p .. "width", L["Breite"], 100, 360, 2, "%d"),
        slider(p .. "height", L["Höhe"], 18, 80, 1, "%d"),
    }
    if withSpacing then items[#items + 1] = slider(p .. "spacing", L["Abstand"], 0, 60, 1, "%d", L["Platz für die Zauberleiste unter jedem Rahmen einplanen."]) end
    for _, it in ipairs({
        slider(p .. "powerHeight", L["Höhe des Ressourcenbalkens"], 0, 12, 1, "%d", L["0 = Ressourcenbalken aus."]),
        slider(p .. "fontSize", L["Schriftgröße"], 8, 18, 1, "%d"),
        choice(p .. "healthText", L["Lebens-Text"], HEALTH_TEXT),
        choice(p .. "healthColor", L["Farbe des Lebensbalkens"], HEALTH_COLOR),
        check(p .. "absorbs", L["Schilde anzeigen"]),
        check(p .. "raidIcon", L["Zielmarkierung (Totenkopf usw.)"]),
        check(p .. "castbar", L["Zauberleiste"], L["Gold = unterbrechbar, grau mit Schild = nicht unterbrechbar."]),
        slider(p .. "castHeight", L["Höhe der Zauberleiste"], 8, 28, 1, "%d"),
        check(p .. "castIcon", L["Zaubersymbol anzeigen"]),
        check(p .. "castTime", L["Restzeit anzeigen"]),
        check(p .. "debuffs", L["Eigene Debuffs am Gegner"]),
        slider(p .. "debuffSize", L["Symbolgröße"], 10, 30, 1, "%d"),
        slider(p .. "debuffMax", L["Höchstens Debuffs"], 1, 8, 1, "%d"),
    }) do items[#items + 1] = it end
    return items
end

local function concat(...)
    local out = {}
    for _, list in ipairs({ ... }) do for _, it in ipairs(list) do out[#out + 1] = it end end
    return out
end

local PAGES

local function buildPages()
    PAGES = {
        {
            key = "general", label = L["Allgemein"], desc = L["Größe, Farben und Verhalten der ganzen Oberfläche."],
            items = {
                header(L["Darstellung"]),
                slider("scale", L["Gesamtgröße"], 0.6, 1.5, 0.05, "%.2f", L["Größe aller ZyborcUI-Rahmen. Jeder Rahmen hat zusätzlich eine eigene Größe."],
                    { noApply = true, onChange = function() ns:ApplyScale() end }),
                choice("accent", L["Akzentfarbe"], {
                    { "gold", L["Gold"] }, { "blue", L["Blau"] }, { "violet", L["Violett"] }, { "green", L["Grün"] },
                    { "red", L["Rot"] }, { "class", L["Klasse"] },
                }, L["Farbe für Linien, Ränder und Hervorhebungen."], { swatch = true, noApply = true, onChange = function() ns:SetAccent() end }),
                header(L["Verhalten"]),
                {
                    type = "check", label = L["Rahmen entsperrt (zum Verschieben)"], noApply = true,
                    tip = L["Auch Blizzards Bearbeitungsmodus entsperrt alle ZyborcUI-Rahmen."],
                    get = function() return not ns.db.locked end,
                    set = function(v)
                        if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]); return end
                        ns.db.locked = not v
                        ns.LockChanged()
                    end,
                },
                check("hideBlizzard", L["Blizzard-Eigen-/Zielrahmen ausblenden"], L["Wirkt sofort (im Kampf erst danach)."]),
                header(L["Werkzeuge"]),
                { type = "buttons", buttons = {
                    { label = L["Positionen zurücksetzen"], width = 170, fn = function() ns:ResetPositions() end },
                    { label = L["Einrichtung starten"], width = 150, fn = function() Config:ShowSetup(1) end },
                    { label = L["Neu laden"], width = 110, fn = function() ReloadUI() end },
                } },
            },
        },
        { key = "player", label = L["Eigenrahmen"], desc = L["Dein eigener Rahmen unten links der Mitte."], items = frameItems("player") },
        { key = "target", label = L["Zielrahmen"], desc = L["Rahmen deines Ziels mit Zauberleiste und Ziel des Ziels."], items = frameItems("target") },
        {
            key = "auras", label = L["Auren"], desc = L["Buffs und Debuffs über Eigen- und Zielrahmen."],
            items = {
                header(L["Eigenrahmen"]),
                check("auras.player", L["Auren über dem Eigenrahmen"]),
                check("auras.playerBuffs", L["… dort auch Buffs"]),
                slider("auras.playerSize", L["Symbolgröße"], 16, 40, 1, "%d"),
                slider("auras.playerDebuffMax", L["Höchstens Debuffs"], 0, 16, 1, "%d"),
                slider("auras.playerBuffMax", L["Höchstens Buffs"], 0, 24, 1, "%d"),
                header(L["Zielrahmen"]),
                check("auras.target", L["Auren über dem Zielrahmen"], L["Eigene Debuffs zuerst, dann fremde Debuffs, dann Buffs."]),
                check("auras.targetBuffs", L["… dort auch Buffs des Ziels"]),
                check("auras.highlightOwn", L["Eigene Debuffs mit Akzent-Rand"]),
                slider("auras.targetSize", L["Symbolgröße"], 16, 40, 1, "%d"),
                slider("auras.targetMineMax", L["Höchstens eigene Debuffs"], 0, 16, 1, "%d"),
                slider("auras.targetOtherMax", L["Höchstens fremde Debuffs"], 0, 16, 1, "%d"),
                slider("auras.targetBuffMax", L["Höchstens Buffs"], 0, 16, 1, "%d"),
                note(L["Die Symbole zeichnet Blizzard selbst (AuraContainer). Deshalb stimmen sie auch im Kampf, obwohl Addons Aura-Daten dort nicht lesen dürfen."]),
            },
        },
        {
            key = "group", label = L["Gruppe"], desc = L["Gruppenrahmen für dich und bis zu vier Mitspieler."],
            items = {
                header(L["Anzeige"]),
                { type = "buttons", buttons = {
                    { label = L["Vorschau an/aus"], width = 150, primary = true, fn = function()
                        if ns.Group and ns.Group.TogglePreview then ns.Group:TogglePreview() end
                    end },
                    { label = L["Verschieben"], width = 120, fn = function()
                        if InCombatLockdown() then return end
                        ns.db.locked = not ns.db.locked
                        ns.LockChanged()
                    end },
                } },
                check("group.showPlayer", L["Dich selbst zeigen"], L["Dein eigener Rahmen steht oben in der Gruppe."]),
                check("group.showSolo", L["Auch ohne Gruppe zeigen"], L["Praktisch zum Einrichten oder für Klick-Heilen an dir selbst."]),
                check("group.hideInRaid", L["Im Schlachtzug ausblenden"], L["Im Schlachtzug übernehmen die Schlachtzugsrahmen (Seite „Schlachtzug“) – oder Blizzards, wenn diese aus sind."]),
                check("group.hideBlizzard", L["Blizzard-Gruppenrahmen ausblenden"]),
                header(L["Größe"]),
                slider("group.scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
                slider("group.width", L["Breite"], 80, 320, 2, "%d"),
                slider("group.height", L["Höhe"], 20, 90, 1, "%d"),
                slider("group.spacing", L["Abstand"], 0, 30, 1, "%d"),
                choice("group.layout", L["Anordnung"], { { "vertical", L["Untereinander"] }, { "horizontal", L["Nebeneinander"] } }),
                slider("group.powerHeight", L["Höhe des Ressourcenbalkens"], 0, 12, 1, "%d", L["0 = Ressourcenbalken aus."]),
                slider("group.fontSize", L["Schriftgröße"], 8, 18, 1, "%d"),
                header(L["Leben"]),
                choice("group.healthText", L["Lebens-Text"], HEALTH_TEXT,
                    L["Für Heiler praktisch: „Fehlt“ zeigt, wie viel Leben fehlt."]),
                choice("group.healthColor", L["Farbe des Lebensbalkens"], HEALTH_COLOR,
                    L["Dunkel: dunkler Balken, Name in Klassenfarbe – gut lesbar für Heiler."]),
                check("group.healPred", L["Eingehende Heilung anzeigen"]),
                check("group.absorbs", L["Schilde anzeigen"]),
                header(L["Weiteres"]),
                check("group.role", L["Rollen-Symbol (Tank, Heiler, Schaden)"]),
                check("group.range", L["Außer Reichweite abblenden"]),
                check("group.raidIcon", L["Zielmarkierung (Totenkopf usw.)"]),
                check("group.readyCheck", L["Bereitschaftscheck anzeigen"], L["Haken, Kreuz oder Sanduhr auf jedem Mitglied, solange ein Bereitschaftscheck läuft (und kurz danach)."]),
                slider("group.rangeAlpha", L["Deckkraft außer Reichweite"], 0.1, 1, 0.05, "%.2f"),
                check("group.debuffs", L["Debuffs anzeigen"], L["Unten rechts im Lebensbalken, von Blizzard gezeichnet – auch im Kampf."]),
                check("group.dispelOnly", L["Nur Debuffs, die du entfernen kannst"]),
                slider("group.debuffSize", L["Symbolgröße"], 10, 30, 1, "%d"),
                slider("group.debuffMax", L["Höchstens Debuffs"], 1, 6, 1, "%d"),
                note(L["Klick-Heilen stellst du auf der Seite „Klick-Zauber“ ein."]),
            },
        },
        {
            key = "raid", label = L["Schlachtzug"], desc = L["Schlachtzugsrahmen für bis zu 40 Spieler mit Klick-Zauber."],
            items = {
                header(L["Anzeige"]),
                previewButtons("Raid"),
                check("raid.showInParty", L["Auch in normalen Gruppen zeigen"], L["Dann am besten die Gruppenrahmen ausschalten (Module)."]),
                check("raid.hideBlizzard", L["Blizzard-Schlachtzugsrahmen ausblenden"]),
                check("raid.hideManager", L["Auch Blizzards Schlachtzugs-Leiste links ausblenden"], L["Dort liegen Zielmarkierungen und Bereitschaftscheck – nur ausblenden, wenn du sie nicht brauchst."]),
                header(L["Anordnung"]),
                choice("raid.sortBy", L["Sortierung"], { { "group", L["Nach Gruppe"] }, { "role", L["Nach Rolle"] } },
                    L["Nach Gruppe: je Untergruppe eine Spalte. Nach Rolle: Tanks, Heiler, Schaden fortlaufend."]),
                choice("raid.growth", L["Gruppen als"], { { "columns", L["Spalten"] }, { "rows", L["Zeilen"] } }),
                slider("raid.perColumn", L["Rahmen je Spalte (nach Rolle)"], 1, 10, 1, "%d"),
                header(L["Größe"]),
                slider("raid.scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
                slider("raid.width", L["Breite"], 50, 200, 1, "%d"),
                slider("raid.height", L["Höhe"], 18, 80, 1, "%d"),
                slider("raid.spacing", L["Abstand"], 0, 20, 1, "%d"),
                slider("raid.groupSpacing", L["Abstand zwischen Gruppen"], 0, 40, 1, "%d"),
                slider("raid.powerHeight", L["Höhe des Ressourcenbalkens"], 0, 8, 1, "%d", L["0 = Ressourcenbalken aus."]),
                slider("raid.fontSize", L["Schriftgröße"], 7, 16, 1, "%d"),
                header(L["Leben"]),
                choice("raid.healthText", L["Lebens-Text"], HEALTH_TEXT),
                choice("raid.healthColor", L["Farbe des Lebensbalkens"], HEALTH_COLOR),
                check("raid.healPred", L["Eingehende Heilung anzeigen"]),
                check("raid.absorbs", L["Schilde anzeigen"]),
                header(L["Weiteres"]),
                check("raid.role", L["Rollen-Symbol (Tank, Heiler, Schaden)"]),
                check("raid.range", L["Außer Reichweite abblenden"]),
                check("raid.raidIcon", L["Zielmarkierung (Totenkopf usw.)"]),
                check("raid.readyCheck", L["Bereitschaftscheck anzeigen"], L["Haken, Kreuz oder Sanduhr auf jedem Mitglied, solange ein Bereitschaftscheck läuft (und kurz danach)."]),
                slider("raid.rangeAlpha", L["Deckkraft außer Reichweite"], 0.1, 1, 0.05, "%.2f"),
                check("raid.debuffs", L["Debuffs anzeigen"]),
                check("raid.dispelOnly", L["Nur Debuffs, die du entfernen kannst"]),
                slider("raid.debuffSize", L["Symbolgröße"], 8, 24, 1, "%d"),
                slider("raid.debuffMax", L["Höchstens Debuffs"], 1, 5, 1, "%d"),
                note(L["Klick-Zauber gelten auch hier (Seite „Klick-Zauber“)."]),
            },
        },
        {
            key = "boss", label = L["Fokus, Boss & Begleiter"], desc = L["Fokusrahmen, Boss 1–5 und dein Begleiter – kompakte Rahmen mit Zauberleiste und Debuffs."],
            items = concat({
                header(L["Anzeige"]),
                previewButtons("Boss"),
                header(L["Fokus"]),
                check("focus.enabled", L["Fokusrahmen"]),
                check("focus.hideBlizzard", L["Blizzard-Fokusrahmen ausblenden"]),
            }, compactFrameItems("focus."), {
                header(L["Boss 1–5"]),
                check("boss.enabled", L["Boss-Rahmen"]),
                check("boss.hideBlizzard", L["Blizzard-Boss-Rahmen ausblenden"]),
            }, compactFrameItems("boss.", true), {
                note(L["Boss-Rahmen: Linksklick wählt an, Rechtsklick öffnet das Menü – Heil-Belegungen gelten dort nicht."]),
                header(L["Begleiter"]),
                check("pet.enabled", L["Begleiter-Rahmen"], L["Rahmen für dein Haustier oder deinen Diener: Leben, Ressource und Debuffs."]),
                check("pet.hideBlizzard", L["Blizzard-Begleiterrahmen ausblenden"]),
                choice("pet.attach", L["Am Eigenrahmen"], { { "below", L["Darunter"] }, { "above", L["Darüber"] }, { "left", L["Links daneben"] } },
                    L["Gilt, solange du ihn nicht mit /zyui unlock wegziehst – dann bleibt er an seinem eigenen Platz."]),
                slider("pet.attachGap", L["Abstand zum Eigenrahmen"], 0, 40, 1, "%d"),
                { type = "buttons", buttons = {
                    { label = L["Wieder an den Eigenrahmen hängen"], width = 240, fn = function()
                        if ns.Boss and ns.Boss.ReattachPet then ns.Boss:ReattachPet() end
                    end },
                } },
                slider("pet.scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
                slider("pet.width", L["Breite"], 80, 360, 2, "%d"),
                slider("pet.height", L["Höhe"], 18, 80, 1, "%d"),
                slider("pet.powerHeight", L["Höhe des Ressourcenbalkens"], 0, 12, 1, "%d", L["0 = Ressourcenbalken aus."]),
                slider("pet.fontSize", L["Schriftgröße"], 8, 18, 1, "%d"),
                choice("pet.healthText", L["Lebens-Text"], HEALTH_TEXT),
                choice("pet.healthColor", L["Farbe des Lebensbalkens"], HEALTH_COLOR),
                check("pet.healPred", L["Eingehende Heilung anzeigen"]),
                check("pet.absorbs", L["Schilde anzeigen"]),
                check("pet.raidIcon", L["Zielmarkierung (Totenkopf usw.)"]),
                check("pet.happiness", L["Zufriedenheit (Jäger)"], L["Kästchen oben rechts: grün = glücklich, gelb = zufrieden, rot = unglücklich. Fehlt, wenn das Spiel den Wert nicht verrät."]),
                check("pet.unhappyWarn", L["Warnen, wenn er unglücklich wird"], L["Meldung und Ton, sobald die Zufriedenheit auf Rot fällt."]),
                check("pet.debuffs", L["Debuffs am Begleiter"]),
                slider("pet.debuffSize", L["Symbolgröße"], 10, 30, 1, "%d"),
                slider("pet.debuffMax", L["Höchstens Debuffs"], 1, 8, 1, "%d"),
                check("pet.castbar", L["Zauberleiste"], L["Zauber deines Begleiters (z. B. Wichtel) unter dem Rahmen."]),
                slider("pet.castHeight", L["Höhe der Zauberleiste"], 8, 28, 1, "%d"),
                check("pet.castIcon", L["Zaubersymbol anzeigen"]),
                check("pet.castTime", L["Restzeit anzeigen"]),
            }),
        },
        {
            key = "nameplates", label = L["Namensplaketten"], desc = L["Lebensbalken über Gegnern – im Stil von Plater."],
            items = {
                header(L["Stil"]),
                choice("nameplates.style", L["Stil"], { { "frame", L["ZyborcUI-Rahmen"] }, { "bar", L["Nur Balken"] }, { "dark", L["Dunkel"] } },
                    L["ZyborcUI-Rahmen: nachtblaue Fläche mit Kante in Gesinnungsfarbe, Ziel mit Rahmen in Akzentfarbe. Nur Balken: kräftiger Balken ohne Fläche. Dunkel: ruhiger Balken, Name farbig."]),
                header(L["Größe"]),
                slider("nameplates.width", L["Breite"], 60, 260, 2, "%d"),
                slider("nameplates.height", L["Höhe"], 4, 30, 1, "%d"),
                slider("nameplates.scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
                slider("nameplates.offsetY", L["Höhe über der Figur (Versatz)"], -40, 40, 1, "%d"),
                slider("nameplates.nameSize", L["Schriftgröße Name"], 7, 16, 1, "%d"),
                slider("nameplates.fontSize", L["Schriftgröße Lebens-Text"], 7, 16, 1, "%d"),
                header(L["Leben"]),
                choice("nameplates.healthText", L["Lebens-Text"], HEALTH_TEXT),
                check("nameplates.classColors", L["Spieler in Klassenfarbe"], L["Aus: Spieler in Gesinnungsfarbe (rot/grün)."]),
                check("nameplates.execute", L["Execute-Bereich hervorheben"], L["Unter dem eingestellten Prozentwert färbt sich die Füllung rot – funktioniert auch im Kampf."]),
                slider("nameplates.executePct", L["Execute unter"], 5, 50, 1, "%d%%"),
                check("nameplates.showLevel", L["Stufe und Elite-Kennzeichen"]),
                check("nameplates.tierIcon", L["Elite-/Rare-/Boss-Symbol"], L["Goldener Drache = Elite, silberner = Rare, Totenkopf = Boss – vor der Stufe."]),
                check("nameplates.tierBorder", L["Rand in Einstufungsfarbe"], L["Elite gold, Rare silber, Boss rot (gedämpft). Ziel und Bedrohung färben den Rand vorrangig."]),
                header(L["Zauberleiste"]),
                check("nameplates.castbar", L["Zauberleiste unter der Plakette"], L["Gold = unterbrechbar, grau mit Schild = nicht unterbrechbar."]),
                slider("nameplates.castHeight", L["Höhe der Zauberleiste"], 6, 20, 1, "%d"),
                check("nameplates.castIcon", L["Zaubersymbol anzeigen"]),
                check("nameplates.castTime", L["Restzeit anzeigen"]),
                header(L["Debuffs"]),
                check("nameplates.debuffs", L["Deine Debuffs über der Plakette"], L["Mit Restzeit und Stapeln – von Blizzard gezeichnet, auch im Kampf."]),
                slider("nameplates.debuffSize", L["Symbolgröße"], 12, 36, 1, "%d"),
                slider("nameplates.debuffMax", L["Höchstens Debuffs"], 1, 10, 1, "%d"),
                header(L["Hervorhebung"]),
                check("nameplates.targetHighlight", L["Ziel mit Rand in Akzentfarbe"]),
                slider("nameplates.nonTargetAlpha", L["Deckkraft der übrigen Plaketten"], 0.2, 1, 0.05, "%.2f"),
                check("nameplates.raidIcon", L["Zielmarkierung (Totenkopf usw.)"]),
                check("nameplates.questIcon", L["Quest-Gegner markieren"], L["Symbol links neben dem Namen, wenn der Gegner zu einer aktiven Quest gehört – zum Töten oder weil er Quest-Gegenstände fallen lässt."]),
                check("nameplates.questProgress", L["Quest-Fortschritt daneben (z. B. 3/10)"]),
                header(L["Anordnung"]),
                check("nameplates.stacking", L["Plaketten stapeln statt überlappen"], L["Blizzard stapelt nach der Größe der ZyborcUI-Plaketten (Name, Balken, Platz für die Zauberleiste). Schaltet Blizzards Stapeln für Gegner ein. Wirkt außerhalb des Kampfs."]),
                slider("nameplates.overlapV", L["Abstand beim Stapeln"], 0.6, 2, 0.05, "%.2f"),
                slider("nameplates.maxDistance", L["Sichtweite (Meter)"], 0, 100, 1, "%d",
                    L["Wie weit entfernt Plaketten erscheinen. 0 = Blizzards Wert. Zu große Werte kürzt das Spiel auf sein Maximum. Wirkt außerhalb des Kampfs."]),
                note(function()
                    local m = ns.global.status and ns.global.status.nameplateMaxDistance
                    local cur = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("nameplateMaxDistance")
                    if m then return string.format(L["Gemessenes Maximum in Forever: %s m (aktuell %s m)."], m, tostring(cur)) end
                    return string.format(L["Aktuell: %s m. Das Maximum misst ZyborcUI, sobald du einen höheren Wert einstellst."], tostring(cur))
                end),
                check("nameplates.threat", L["Bedrohung als Rand (falls lesbar)"], L["Nur in Gruppen. Tank: roter Rand, wenn ein Gegner nicht an dir hängt. Sonst: gelb/rot, wenn du Aggro ziehst."]),
                check("nameplates.friendly", L["Auch freundliche Plaketten"], L["In Instanzen sperrt Blizzard freundliche Plaketten für Addons – dort bleibt Blizzards Optik."]),
            },
        },
        {
            key = "combat", label = L["Kampfleiste"], desc = L["Kampfzeit, Boss-Begegnung, Pull-Countdown, Boss-Leben und -Zauber."],
            items = {
                header(L["Anzeige"]),
                choice("combat.show", L["Wann zeigen"], { { "instance", L["Instanz + Kampf"] }, { "combat", L["Nur im Kampf"] }, { "always", L["Immer"] } },
                    L["Instanz + Kampf: in Dungeons und Schlachtzügen immer, draußen nur im Kampf. Nach dem Kampf bleibt die Leiste kurz stehen (Nachlauf)."]),
                slider("combat.linger", L["Nachlauf nach dem Kampf (Sekunden)"], 0, 30, 1, "%d"),
                slider("combat.width", L["Breite"], 200, 420, 5, "%d"),
                slider("combat.scale", L["Größe"], 0.5, 2, 0.05, "%.2f"),
                header(L["Flug"]),
                check("flight.enabled", L["Flugleiste (Ziel und Restzeit)"], L["Die Flugdauer misst ZyborcUI beim ersten Flug einer Strecke – ab dem zweiten Flug zeigt die Leiste die Restzeit."]),
                slider("flight.scale", L["Größe"], 0.6, 1.6, 0.05, "%.2f"),
                check("flight.eta", L["Ankunftszeit anzeigen"], L["Uhrzeit der Landung neben dem Ziel, sobald die Flugdauer bekannt ist."]),
                header(L["Boss"]),
                check("combat.bossHealth", L["Boss-Leben in Prozent"]),
                check("combat.bossCast", L["Boss-Zauberleiste"], L["Gold = unterbrechbar, grau mit Schild = nicht unterbrechbar."]),
                check("combat.pace", L["Vergleich mit der Bestzeit"], L["Neben der Kampfzeit: −0:12 grün = so viel Zeit bleibt bis zur Bestzeit, +0:07 rot = schon langsamer."]),
                header(L["Pull"]),
                check("combat.pullButton", L["Pull-Knopf"], L["Startet Blizzards Countdown für die ganze Gruppe (Anführer/Assistent). Rechtsklick bricht ab. Auch /zyui pull 10"]),
                slider("combat.pullSeconds", L["Pull-Sekunden"], 3, 20, 1, "%d"),
                header(L["Bestzeiten"]),
                note(function()
                    local list = {}
                    for _, e in pairs((ns.global and ns.global.encounters) or {}) do
                        if type(e) == "table" and e.name then list[#list + 1] = e end
                    end
                    if #list == 0 then return L["Versuche und Bestzeiten je Boss merkt sich ZyborcUI für alle Charaktere."] end
                    table.sort(list, function(a, b) return a.name < b.name end)
                    local out = {}
                    for i, e in ipairs(list) do
                        if i > 25 then
                            out[#out + 1] = string.format(L["… und %d weitere"], #list - 25)
                            break
                        end
                        local best = type(e.best) == "number" and string.format("%d:%02d", math.floor(e.best / 60), math.floor(e.best % 60)) or "–"
                        out[#out + 1] = string.format(L["%s – Bestzeit %s · %d Siege · %d Wipes"], e.name, best, e.kills or 0, e.wipes or 0)
                    end
                    return table.concat(out, "\n")
                end),
                { type = "buttons", buttons = {
                    { label = L["Bestzeiten löschen"], confirm = true, kind = "dangerGhost", fn = function()
                        ns.global.encounters = nil
                        ns:Print(L["Bestzeiten gelöscht."])
                        if Config.Refresh then Config:Refresh() end
                    end },
                } },
            },
        },
        {
            key = "dialogue", label = L["Dialog-Modus"], desc = L["Gespräche und Quests als Geschichte – statt Blizzards Quest- und Gesprächsfenster."],
            items = {
                header(L["Anzeige"]),
                choice("dialogue.layout", L["Aufbau"], { { "side", L["Seite rechts"] }, { "bottom", L["Leiste unten"] } },
                    L["Seite rechts: hohe Textseite wie bei DialogueUI, Kamera rückt NPC und Figur nach links. Leiste unten: breites Fenster im unteren Drittel."]),
                note(L["Zum Verschieben: /zyui unlock – ein Beispiel-Dialog erscheint."]),
                slider("dialogue.sideWidth", L["Breite (Seite rechts)"], 420, 900, 10, "%d"),
                slider("dialogue.minHeight", L["Mindesthöhe (Seite rechts)"], 200, 900, 10, "%d",
                    L["Die Seite ist mindestens so hoch – längere Texte machen sie höher. Knöpfe sitzen immer unten."]),
                slider("dialogue.width", L["Breite (Leiste unten)"], 460, 1200, 10, "%d"),
                slider("dialogue.scale", L["Größe"], 0.6, 1.6, 0.05, "%.2f"),
                slider("dialogue.fontSize", L["Schriftgröße"], 12, 24, 1, "%d"),
                check("dialogue.portrait", L["NPC-Kopf (3D)"]),
                check("dialogue.zoom", L["Kamera heranzoomen"], L["Beim Öffnen zoomt die Kamera an deine Figur heran, beim Beenden zurück auf den vorherigen Abstand. Im Kampf nicht."]),
                slider("dialogue.zoomDistance", L["Kamera-Abstand im Dialog"], 1, 15, 0.5, "%.1f"),
                check("dialogue.focusNpc", L["Kamera auf den NPC ausrichten"], L["Die Kamera dreht sich während des Gesprächs von selbst zum NPC (Blizzards Action-Kamera). Zusammen mit dem seitlichen Versatz steht der NPC links neben der Dialog-Seite."]),
                slider("dialogue.focusStrength", L["Stärke der Ausrichtung"], 0.2, 2, 0.1, "%.1f"),
                check("dialogue.shoulder", L["Kamera seitlich versetzen (Seite rechts)"], L["NPC und Figur rücken nach links neben den Dialog. Nutzt Blizzards Schulter-Kamera; die vorherige Einstellung kommt beim Beenden zurück."]),
                slider("dialogue.shoulderOffset", L["Seitlicher Versatz"], 0.5, 3, 0.1, "%.1f"),
                check("dialogue.hideUI", L["Übrige Oberfläche ausblenden"], L["Während des Dialogs nur Spielwelt und Dialog – wie bei DialogueUI. Kommt beim Beenden oder bei Kampfbeginn sofort zurück."]),
                header(L["Text"]),
                check("dialogue.paged", L["Text seitenweise"], L["Lange Texte werden an Satzenden auf Seiten verteilt. Aus: alles auf einmal."]),
                check("dialogue.typewriter", L["Schreibmaschinen-Einblendung"], L["Der Text erscheint fließend. Leertaste oder Klick in den Text zeigt sofort alles."]),
                slider("dialogue.typeSpeed", L["Geschwindigkeit"], 20, 200, 5, "%d"),
                header(L["Bedienung"]),
                check("dialogue.keys", L["Tastatur"], L["Leertaste: weiter, annehmen, abschließen; gedrückt halten lädt auf und erledigt alles bis zum Ende. Tab: Text überspringen. Rücktaste: Seite zurück. 1–9: Option bzw. Belohnung. Esc: schließen. Im Kampf aus."]),
                check("dialogue.autoSingle", L["Einzige Gesprächsoption automatisch wählen"], L["Ohne Gesprächstext und mit genau einer Option geht es direkt weiter. Mit gedrückter Umschalttaste nicht."]),
                check("dialogue.questLevels", L["Questlevel vor Questtiteln"]),
                check("dialogue.markValue", L["Wertvollste Belohnung markieren"], L["Goldmünze an der Wahl-Belohnung mit dem höchsten Verkaufswert."]),
            },
        },
        { key = "clicks", label = L["Klick-Zauber"], desc = L["Zauber per Mausklick auf Gruppen- und Einheitenrahmen."], custom = "clicks" },
        {
            key = "bars", label = L["Leisten"], desc = L["Aktionsleisten, Cooldown-Manager und die Leisten unten rechts."],
            items = {
                header(L["Aktionsknöpfe"]),
                check("skins.actionbars", L["Aktionsleisten einkleiden"]),
                choice("skins.actionStyle", L["Knopf-Stil"], { { "tile", L["Kachel"] }, { "minimal", L["Minimal"] } },
                    L["Gilt auch für den Cooldown-Manager. Wirkt außerhalb des Kampfs."]),
                check("skins.barBackground", L["Gemeinsamer Hintergrund je Leiste"]),
                check("skins.macroNames", L["Makronamen auf den Knöpfen"]),
                note(L["Abstand zwischen den Knöpfen: Blizzards Bearbeitungsmodus → Leiste anklicken → Padding. Der Hintergrund liegt genau auf dem Leistenrahmen: eingerastete Leisten stoßen sauber aneinander. Tipp: oben im Bearbeitungsmodus „Einrasten“ und „Raster“ einschalten."]),
                header(L["Weitere Leisten"]),
                check("skins.cdm", L["Cooldown-Manager (Blizzard)"]),
                check("skins.micro", L["Mikromenü und Taschenleiste"]),
                check("skins.xp", L["Erfahrungs- und Rufleiste"]),
                check("skins.xpSegments", L["Erfahrungsleiste in 20 Kästen unterteilt"]),
                check("skins.swing", L["Schwungtimer (Blizzard)"]),
                check("skins.castbar", L["Eigene Zauberleiste flach einkleiden"], L["Aus (Standard): Blizzards Zauberleiste mit ihrer Animation. An: flach, Farbe je Zauberart (gold, kanalisiert grün, nicht unterbrechbar grau)."]),
                header(L["Mikromenü und Taschen"]),
                check("skins.microTiles", L["Kachel je Mikromenü-Knopf"], L["Aus: nur der gemeinsame Hintergrund der Leiste."]),
                note(function()
                    local a = ns.Skins and ns.Skins.BarSizeAdvice and ns.Skins:BarSizeAdvice()
                    if not (a and a.micro) then return L["Größe von Mikromenü und Taschenleiste: Blizzards Bearbeitungsmodus → Leiste anklicken → Größe."] end
                    return string.format(L["Gleiche Höhe wie die Aktionsknöpfe (%d px): im Bearbeitungsmodus Mikromenü → Größe %d %% (jetzt %d %%), Taschen → Größe %d %% (jetzt %d %%). Danach die Leisten an die Aktionsleiste einrasten lassen."],
                        math.floor(a.action + 0.5), a.microPct or 100, a.microNow or 100, a.bagsPct or 100, a.bagsNow or 100)
                end),
            },
        },
        {
            key = "windows", label = L["Fenster"], desc = L["Blizzard-Fenster im ZyborcUI-Stil – nur die Optik ändert sich."],
            items = {
                header(L["Fenster"]),
                check("skins.character", L["Charakterfenster"]),
                check("skins.bags", L["Taschen"]),
                check("skins.loot", L["Beutefenster"]),
                check("skins.social", L["Freunde, Wer, Gilde, Kanäle"]),
                check("skins.friendColors", L["Freundesliste: Klassenfarbe, Stufe, Zone"]),
                check("skins.professions", L["Berufe und Lehrer"]),
                check("skins.vendors", L["Händler, Post, Quest-Dialog, Handel, Bank, Auktionshaus"]),
                check("skins.spellbook", L["Zauberbuch, Talente, Makros"]),
                check("skins.worldmap", L["Weltkarte"]),
                check("skins.journals", L["Gruppensuche, PvP, Sammlungen, Erfolge, Kalender, Inspizieren"]),
                header(L["Kleinteile"]),
                check("skins.menus", L["Kontextmenüs (Rechtsklick, Auswahlfelder)"]),
                check("skins.buffs", L["Eigene Buffs/Debuffs oben rechts"]),
                check("skins.popups", L["Bestätigungen, Spielmenü, Würfeln, Bereitschaftscheck, Fehlertext"]),
                check("skins.tracker", L["Questtracker"]),
                check("skins.meter", L["Blizzards Schadensmesser"], L["Fenster mit dunkler Fläche, flachen Balken (Farbe bleibt Blizzards, z. B. Klassenfarbe) und ZyborcUI-Schrift."]),
                header(L["Gegenstände"]),
                check("skins.quality", L["Rand in Qualitätsfarbe"]),
                check("skins.outfitMark", L["Gegenstände aus Ausrüstungs-Sets markieren"], L["Kleines Set-Symbol unten links am Gegenstand in der Tasche – damit nichts aus Versehen verkauft oder gelöscht wird."]),
                check("skins.questMark", L["Quest-Gegenstände markieren"], L["Symbol oben rechts: Haken = eine aktive Quest braucht ihn, ! = startet eine Quest, × = keine aktive Quest gefunden (kann vermutlich weg). Dazu eine Zeile im Tooltip."]),
                check("skins.ilvl", L["Gegenstandsstufe auf Ausrüstung"], L["In Taschen und im Charakterfenster, dazu der Durchschnitt oben rechts."]),
                note(L["Nur die Optik ändert sich: Benutzen, Verkaufen, Suchen, Tastenbelegung und Abklingzeiten bleiben Blizzards eigene Knöpfe."]),
                note(L["Fenster werden beim ersten Öffnen eingekleidet. Im Kampf geöffnete Fenster erst nach dem Kampf."]),
            },
        },
        { key = "bagsort", label = L["Taschen sortieren"], desc = L["Gegenstände in der kombinierten Tasche nach Art gruppieren und sortieren."], custom = "bagsort" },
        {
            key = "mapchat", label = L["Minikarte"], desc = L["Minikarte im ZyborcUI-Stil."],
            items = {
                header(L["Minikarte"]),
                choice("minimap.shape", L["Form"], { { "square", L["Eckig"] }, { "round", L["Rund"] } },
                    L["Eckig: geschlossener Block mit Kopf- und Fußleiste. Rund: Blizzards Karte mit dünnem Ring."]),
                check("minimap.header", L["Kopfzeile mit Zone"]),
                check("minimap.clock", L["Uhrzeit in der Kopfzeile"]),
                check("minimap.footer", L["Fußzeile"]),
                check("minimap.coords", L["Koordinaten"]),
                check("minimap.perf", L["FPS und Latenz"]),
                check("minimap.ring", L["Ring in Akzentfarbe (rund)"]),
                check("minimap.wheelZoom", L["Mit dem Mausrad zoomen"]),
                check("minimap.hideZoom", L["Zoom-Knöpfe ausblenden"]),
                check("minimap.collect", L["Addon-Knöpfe sammeln"], L["Die Knöpfe anderer Addons am Kartenrand stecken hinter einem Knopf „•••“ am Kartenrand (ziehbar); Klick öffnet sie als Schublade daneben."]),
                check("comfort.minimapButton", L["ZyborcUI-Knopf an der Minikarte"], L["Runder Knopf am Kartenrand wie bei anderen Addons (verschiebbar). Linksklick: Einstellungen, Rechtsklick: Rahmen verschieben."]),
            },
        },
        {
            key = "chat", label = L["Chat"], desc = L["Blizzards Chat im ZyborcUI-Stil und mit Komfort-Funktionen."],
            items = {
                header(L["Aussehen"]),
                note(function()
                    local rep = ns.Chat and ns.Chat:Replacement()
                    if rep then
                        return string.format(L["Der Chat wird von %s gezeichnet – ZyborcUI lässt ihn in Ruhe. Bei Chattynator passt der Stil „Dark“ am besten."], rep)
                    end
                    return L["Blizzards Chat wird eingekleidet."]
                end),
                check("chat.background", L["Dunkle Fläche hinter dem Chat"]),
                check("chat.tabs", L["Flache Reiter"]),
                check("chat.editBox", L["Eingabezeile im Stil"]),
                check("chat.font", L["Chatschrift Noto Sans"]),
                header(L["Modernes Chatfenster"]),
                moduleCheck("chatwin", L["Modernes Chatfenster"], L["Eigenes Chatfenster wie eine Chat-App: Kanäle links, Nachrichten nach Absender mit Bild. Blizzards Chat bleibt unsichtbar im Hintergrund, die Eingabezeile ist Blizzards eigene. Größe: Ecke unten rechts ziehen, Platz: /zyui unlock."]),
                check("chatwin.avatars", L["Bilder (Klassensymbol) am Absender"]),
                check("chatwin.timestamps", L["Uhrzeit anzeigen"]),
                slider("chatwin.fontSize", L["Schriftgröße"], 10, 20, 1, "%d", L["Auch direkt im Fenster: Strg+Mausrad. Gilt auch für die Eingabezeile."]),
                slider("chatwin.alpha", L["Deckkraft des Hintergrunds"], 0, 1, 0.05, "%.2f"),
                slider("chatwin.scale", L["Größe"], 0.6, 1.6, 0.05, "%.2f"),
                check("chatwin.hideNotFound", L["„Spieler nicht gefunden“ ausblenden"], L["Die Meldung „No player named … is currently playing“ entsteht, wenn ein Addon Spieler anfragt, die offline sind. Sie erscheint dann nicht mehr im Chatfenster."]),
                check("chatwin.combatCollapse", L["Bei Kampfbeginn einklappen"], L["Das Fenster klappt bei Kampfbeginn zur schmalen Leiste zusammen und nach dem Kampf wieder auf. Von Hand: „–“ oben rechts."]),
                { type = "buttons", buttons = {
                    { label = L["Reiter einstellen"], width = 160, primary = true, fn = function()
                        local cw = ns.ChatWindow
                        if cw and cw.frame and cw.tab then cw:OpenEditor(cw.tab) end
                    end },
                    { label = L["Reiter zurücksetzen"], width = 160, fn = function()
                        if ns.ChatWindow and ns.ChatWindow.frame then ns.ChatWindow:ResetTabs() end
                    end },
                } },
                header(L["Flüsterfenster"]),
                { type = "buttons", buttons = {
                    { label = L["Flüsterfenster öffnen"], width = 180, primary = true, fn = function()
                        if ns.Messenger then ns.Messenger:Toggle() end
                    end },
                } },
                check("messenger.popup", L["Bei neuer Flüsternachricht öffnen"], L["Wie eine Chat-App: links die Gespräche, rechts die Nachrichten als Sprechblasen. Nicht im Kampf. Auch /zyui w"]),
                check("messenger.hideInChat", L["Flüstern nur im Flüsterfenster"], L["Flüsternachrichten erscheinen dann nicht mehr im normalen Chat."]),
                slider("messenger.scale", L["Größe"], 0.6, 1.6, 0.05, "%.2f"),
                slider("messenger.fontSize", L["Schriftgröße"], 10, 18, 1, "%d", L["Auch direkt im Fenster: Strg+Mausrad über den Nachrichten."]),
                slider("messenger.alpha", L["Deckkraft des Hintergrunds"], 0.3, 1, 0.05, "%.2f"),
                check("messenger.combatCollapse", L["Bei Kampfbeginn einklappen"], L["Ein offenes Flüsterfenster klappt bei Kampfbeginn auf den Kopf zusammen und danach wieder auf."]),
                check("messenger.quietStrangers", L["Fremde nicht automatisch öffnen"], L["Nur Freunde, Battle.net-Freunde und Gilde öffnen das Fenster; Nachrichten von Fremden landen still in der Liste (mit Zähler). Gespräche schließen: × in der Liste."]),
                header(L["Funktionen"]),
                check("chat.shortChannels", L["Kurze Kanalnamen"], L["[G] Gilde, [P] Gruppe, [R] Schlachtzug, [W] Flüstern, nummerierte Kanäle als „2. H“."]),
                check("chat.urls", L["Links anklickbar"], L["Webadressen werden in der Akzentfarbe hervorgehoben; Klick öffnet ein Kopierfenster."]),
                check("chat.copy", L["Knopf „Chat kopieren“"], L["Erscheint oben rechts im Chat, wenn die Maus darüber ist."]),
                check("chat.timestamps", L["Zeitstempel"]),
                choice("chat.timeFormat", L["Format"], { { "%H:%M ", "14:05" }, { "%H:%M:%S ", "14:05:09" }, { "[%H:%M] ", "[14:05]" } }),
                check("chat.history", L["Verlauf über /reload behalten"], L["Die letzten Zeilen des Hauptfensters erscheinen nach dem Neuladen wieder (grau)."]),
                slider("chat.historyLines", L["Zeilen im Verlauf"], 20, 300, 10, "%d"),
                check("chat.wheel", L["Mausrad: Umschalt = ganz nach oben/unten, Strg = 3 Zeilen"]),
                check("chat.arrows", L["Pfeiltasten in der Eingabezeile ohne Alt"], L["Pfeil hoch/runter blättert durch deine letzten Eingaben, links/rechts bewegt den Cursor."]),
                check("chat.inputHistory", L["Letzte Eingaben über /reload behalten"], L["Die letzten 50 gesendeten Nachrichten und Befehle je Charakter – mit Pfeil hoch wieder abrufen."]),
                check("chat.sticky", L["Eingabe bleibt im zuletzt genutzten Kanal (Flüstern, Kanäle)"]),
                check("chat.whisperSound", L["Ton bei Flüstern"]),
                check("chat.mention", L["Eigenen Namen hervorheben"], L["Nennt dich jemand in Gruppe, Gilde oder einem Kanal, steht dein Name in Akzentfarbe."]),
                check("chat.mentionSound", L["Ton, wenn dich jemand nennt"]),
                check("chat.hideButtons", L["Chat-Knöpfe nur bei Maus darüber"]),
            },
        },
        { key = "chattabs", label = L["Chat-Reiter"], desc = L["Reiter des modernen Chatfensters: was jeder zeigt, Symbol, Reihenfolge, Kanäle."], custom = "chattabs" },
        {
            key = "tooltips", label = L["Tooltips & Menüs"], desc = L["Tooltips und Rechtsklick-Menüs."],
            items = {
                header(L["Tooltips"]),
                check("skins.tooltips", L["Tooltips im ZyborcUI-Stil"]),
                choice("tooltip.anchor", L["Position"], { { "default", L["Blizzard"] }, { "mouse", L["An der Maus"] }, { "fixed", L["Fester Platz"] } },
                    L["Fester Platz: im entsperrten Zustand verschiebbar (grüne Fläche „Tooltip“)."]),
                check("tooltip.qualityBorder", L["Rand in Qualitätsfarbe (Gegenstände)"]),
                check("tooltip.classBorder", L["Rand in Klassen-/Gesinnungsfarbe (Einheiten)"]),
                check("tooltip.itemLevel", L["Gegenstandsstufe anzeigen"]),
                check("tooltip.target", L["Ziel der Einheit anzeigen"]),
                check("tooltip.ids", L["Zauber- und Gegenstands-ID"]),
                check("tooltip.altItems", L["Bestand deiner Charaktere"], L["Zeigt bei Gegenständen, wie viele deine anderen Charaktere in Taschen, Bank, Post oder angelegt haben. Bank und Post werden beim Öffnen gezählt."]),
                { type = "buttons", buttons = {
                    { label = L["Andere Charaktere vergessen"], width = 220, fn = function()
                        local inv = ns.Tooltip and ns.Tooltip.Inventory
                        if inv then inv:Forget(); ns:Print(L["Gespeicherter Bestand anderer Charaktere gelöscht."]) end
                    end },
                } },
                check("tooltip.hideUnitsInCombat", L["Einheiten-Tooltips im Kampf ausblenden"]),
                slider("tooltip.fontDelta", L["Schrift größer/kleiner"], -2, 4, 1, "%d"),
                header(L["Rechtsklick-Menüs"]),
                check("skins.menus", L["Menüs im ZyborcUI-Stil"]),
                check("menus.copyName", L["Namen kopieren"]),
                check("menus.guildInvite", L["In die Gilde einladen"]),
                check("menus.who", L["Wer ist …?"]),
                check("menus.addFriend", L["Als Freund hinzufügen"]),
                note(L["Die Einträge erscheinen unten im Menü unter „ZyborcUI“."]),
            },
        },
        {
            key = "infobar", label = L["Infoleiste"], desc = L["Leiste mit Gold, Haltbarkeit, Taschen, Freunden, Gilde, Leistung und Uhr."],
            items = {
                header(L["Kacheln"]),
                check("infobar.tiles.gold", L["Gold"]),
                check("infobar.tiles.durability", L["Haltbarkeit"]),
                check("infobar.tiles.bags", L["Taschen"]),
                check("infobar.tiles.xp", L["Erfahrung pro Stunde"], L["EP pro Stunde und Zeit bis zum Stufenaufstieg in dieser Sitzung. Klick beginnt neu, auf Höchststufe ausgeblendet."]),
                check("infobar.tiles.friends", L["Freunde"]),
                check("infobar.tiles.guild", L["Gilde"]),
                check("infobar.tiles.perf", L["FPS und Latenz"]),
                check("infobar.tiles.clock", L["Uhr"]),
                header(L["Aussehen"]),
                slider("infobar.width", L["Breite"], 300, 1600, 10, "%d"),
                slider("infobar.height", L["Höhe"], 16, 36, 1, "%d"),
                slider("infobar.fontSize", L["Schriftgröße"], 8, 16, 1, "%d"),
                check("infobar.background", L["Hintergrund"]),
                check("infobar.clock24", L["24-Stunden-Uhr"]),
                note(L["Maus über eine Kachel zeigt Details, Klick öffnet das passende Fenster. Verschieben: /zyui unlock."]),
            },
        },
        {
            key = "comfort", label = L["Komfort"], desc = L["Tastenbelegung, Raster, Automatik."],
            items = {
                header(L["Tastenbelegung"]),
                { type = "buttons", buttons = {
                    { label = L["Tastenbelegung starten"], width = 200, primary = true, fn = function()
                        if ns.Comfort then ns.Comfort:SetKeybindMode(true) end
                        if Config.frame then Config.frame:Hide() end
                    end },
                } },
                note(L["Maus über einen Aktionsknopf, Taste drücken – fertig. Entf löscht die Belegung, Esc beendet. Auch: /zyui kb"]),
                header(L["Fenster verschieben"]),
                check("comfort.moveWindows", L["Blizzard-Fenster verschiebbar"], L["Charakter, Tasche, Zauberbuch, Händler, Post, Berufe … am Rand oder Titel ziehen. Der Platz wird gemerkt (je Profil). Alt+Rechtsklick aufs Fenster: wieder Blizzards Platz."]),
                note(L["Chat- und Flüsterfenster lassen sich immer direkt am Rand ziehen, ohne Entsperren."]),
                { type = "buttons", buttons = {
                    { label = L["Fensterplätze zurücksetzen"], width = 220, confirm = true, fn = function()
                        if ns.Comfort then ns.Comfort:ResetWindowPositions() end
                        ns:Print(L["Blizzard-Fenster öffnen wieder an ihrem Platz."])
                    end },
                } },
                header(L["Raster beim Verschieben"]),
                check("grid.show", L["Raster zeigen, wenn Rahmen entsperrt sind"]),
                slider("grid.size", L["Rastergröße"], 8, 64, 4, "%d"),
                check("grid.snap", L["Rahmen am Raster einrasten"]),
                header(L["Automatik"]),
                check("auto.sellJunk", L["Graue Gegenstände beim Händler verkaufen"]),
                check("auto.repair", L["Beim Händler automatisch reparieren"]),
                check("auto.guildRepair", L["… zuerst aus der Gildenbank"]),
                check("auto.fastLoot", L["Schnelles Plündern"], L["Nur wenn automatisches Plündern ohnehin greift (Blizzard-Einstellung bzw. Taste)."]),
                check("comfort.mouseoverGroupOnly", L["Mouseover-Zauber nur in Gruppen"], L["Schaltet Blizzards „Mouseover-Zauber“ in Gruppen an und allein aus. Allein landen Buffs sonst auf dir, sobald die Maus auf deinem Charakter oder Eigenrahmen ruht. Wechsel nach dem Kampf; beim Ausschalten gilt wieder deine vorherige Einstellung."]),
                check("comfort.navPoint", L["Navigationspunkt anzeigen"], L["Blizzards Wegpunkt in der Spielwelt für die verfolgte Quest oder Kartenmarkierung, mit Entfernung; außerhalb des Bildes als Pfeil am Rand. Forever blendet ihn sonst unsichtbar."]),
                check("auto.afk", L["AFK-Bildschirm"], L["Kamera dreht langsam, Name und Uhr unten. Klick, Bewegung oder Kampf beendet ihn."]),
            },
        },
        {
            key = "modules", label = L["Module"], desc = L["Ganze Teile von ZyborcUI ein- oder ausschalten."],
            items = {
                header(L["Module"]),
                moduleCheck("unitframes", L["Eigen- und Zielrahmen"]),
                moduleCheck("auras", L["Buffs und Debuffs"]),
                moduleCheck("group", L["Gruppenrahmen"]),
                moduleCheck("raid", L["Schlachtzugsrahmen"]),
                moduleCheck("boss", L["Fokus-, Boss- und Begleiter-Rahmen"]),
                moduleCheck("nameplates", L["Namensplaketten"]),
                moduleCheck("combat", L["Kampfleiste"]),
                moduleCheck("dialogue", L["Dialog-Modus"]),
                moduleCheck("flight", L["Flugleiste"]),
                moduleCheck("messenger", L["Flüsterfenster"]),
                moduleCheck("skins", L["Blizzard-Fenster und Leisten einkleiden"]),
                moduleCheck("minimap", L["Minikarte"]),
                moduleCheck("chat", L["Chat"]),
                moduleCheck("tooltip", L["Tooltips"]),
                moduleCheck("menus", L["Zusätze im Rechtsklick-Menü"]),
                moduleCheck("infobar", L["Infoleiste"]),
                moduleCheck("auto", L["Automatik und AFK-Bildschirm"]),
                note(L["Alle Schalter wirken sofort – ohne Neuladen."]),
            },
        },
        { key = "layouts", label = L["Layouts"], desc = L["Fertige Anordnungen für verschiedene Geschmäcker – oder deine eigene."], custom = "layouts" },
        { key = "profiles", label = L["Profile"], desc = L["Einstellungen speichern, wechseln, teilen."], custom = "profiles" },
        { key = "news", label = L["Was ist neu"], desc = L["Änderungen der letzten Versionen."], custom = "news" },
        { key = "info", label = L["Info"], desc = L["Version, Befehle und Entwickler-Werkzeuge."], custom = "info" },
    }
end

---------------------------------------------------------------------------
-- Seiten: Elemente stapeln, Überschrift = neue Karte
---------------------------------------------------------------------------

local SECTION_GAP = 28

local function layoutHeight(el)
    if el.GetLayoutHeight then return el:GetLayoutHeight() end
    return el:GetHeight()
end

local function margin(el) return el.row and 0 or 14 end

local function NewPage(parent, width)
    local page = CreateFrame("Frame", nil, parent)
    page.width = width or CONTENT_W
    page:SetSize(page.width, 10)
    page:Hide()
    page.blocks, page.items, page.cardPool = {}, {}, {}
    page.y = 0

    function page:Add(el, gap)
        el.gapBefore = gap
        self.items[#self.items + 1] = el
        if el.isHeading then
            local card = table.remove(self.cardPool) or K.Card(self)
            card.seps = card.seps or {}
            card:Show()
            local sec = { head = el, card = card, items = {} }
            self.blocks[#self.blocks + 1] = sec
            self.section = sec
        elseif self.section and not el.free then
            el:SetParent(self.section.card)
            self.section.items[#self.section.items + 1] = el
        else
            el:SetParent(self)
            self.blocks[#self.blocks + 1] = { free = el }
        end
        el:Show()
        if not self.batch then self:Relayout() end
        return el
    end

    -- nächste Elemente wieder frei (ohne Karte)
    function page:EndSection() self.section = nil end

    function page:Clear()
        for _, b in ipairs(self.blocks) do
            if b.free then
                b.free:Hide()
            else
                b.head:Hide()
                for _, el in ipairs(b.items) do el:Hide() end
                b.card:Hide()
                self.cardPool[#self.cardPool + 1] = b.card
            end
        end
        wipe(self.blocks)
        wipe(self.items)
        self.section = nil
    end

    function page:Relayout()
        local W = self.width
        local y = 0
        for _, b in ipairs(self.blocks) do
            if b.free then
                local el = b.free
                if el:IsShown() then
                    if y > 0 then y = y + (el.gapBefore or 16) end
                    el:ClearAllPoints()
                    el:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
                    if not el.fixedWidth then el:SetWidth(W) end
                    if el.OnWidth then el:OnWidth(W) end
                    el.pageY = y
                    y = y + layoutHeight(el)
                end
            else
                if y > 0 then y = y + SECTION_GAP end
                local head, card = b.head, b.card
                head:ClearAllPoints()
                head:SetPoint("TOPLEFT", self, "TOPLEFT", 2, -y)
                head:SetWidth(W - 4)
                if not head.noHead then y = y + head:GetHeight() + 10 end
                card:ClearAllPoints()
                card:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
                card:SetWidth(W)
                local iw = W - 2 * CARD_PAD
                local iy, prev, nsep = 4, nil, 0
                for _, el in ipairs(b.items) do
                    if el:IsShown() then
                        if not prev then
                            iy = iy + margin(el)
                        elseif el.row and prev.row then
                            nsep = nsep + 1
                            local s = card.seps[nsep]
                            if not s then
                                s = K.Line(card, P.stroke, "BORDER")
                                card.seps[nsep] = s
                            end
                            s:ClearAllPoints()
                            s:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -iy)
                            s:SetPoint("RIGHT", card, "RIGHT", -CARD_PAD, 0)
                            s:SetHeight(1)
                            s:Show()
                        else
                            iy = iy + math.max(margin(prev), margin(el))
                        end
                        el:ClearAllPoints()
                        el:SetPoint("TOPLEFT", card, "TOPLEFT", CARD_PAD, -iy)
                        if not el.fixedWidth then el:SetWidth(iw) end
                        if el.OnWidth then el:OnWidth(iw) end
                        el.pageY = y + iy
                        iy = iy + layoutHeight(el)
                        prev = el
                    end
                end
                iy = iy + (prev and margin(prev) or 10) + 4
                for k = nsep + 1, #card.seps do card.seps[k]:Hide() end
                card:SetHeight(math.max(24, iy))
                y = y + card:GetHeight()
            end
        end
        self.y = y
        self:SetHeight(y + 28)
        local f = Config.frame
        if f and f.scroll and f.current == self then f.scroll:UpdateBar() end
    end

    function page:Refresh()
        for _, el in ipairs(self.items) do
            if el.Refresh then el:Refresh() end
        end
        self:Relayout()
    end

    page:SetScript("OnShow", function(self) self:Refresh() end)
    return page
end

---------------------------------------------------------------------------
-- Abhängige Optionen ausgrauen: Unteroption wirkt nur, wenn ihr Schalter an ist (z. B. Höhe der Zauberleiste nur
-- mit Zauberleiste). Regeln nach Schlüssel-Endung; gilt nur, wenn der Schalter auf derselben Seite steht. Hat eine
-- Seite genau einen Modul-Schalter, hängt alles andere auf der Seite davon ab.
---------------------------------------------------------------------------

local DEPEND_RULES = {
    castHeight = "castbar", castTime = "castbar", castIcon = "castbar", totWidth = "tot", totHealth = "tot",
    debuffSize = "debuffs", debuffMax = "debuffs", dispelOnly = "debuffs", buffMax = "buffs",
    rangeAlpha = "range", executePct = "execute", questProgress = "questIcon", overlapV = "stacking",
    typeSpeed = "typewriter", zoomDistance = "zoom", shoulderOffset = "shoulder", focusStrength = "focusNpc",
    pullSeconds = "pullButton", historyLines = "history", timeFormat = "timestamps",
    playerBuffMax = "playerBuffs", targetBuffMax = "targetBuffs",
    playerDebuffMax = "player", playerSize = "player", playerBuffs = "player",
    targetMineMax = "target", targetOtherMax = "target", targetSize = "target", targetBuffs = "target",
    highlightOwn = "target", mentionSound = "mention",
    unhappyWarn = "happiness",
}

local function isOn(v)
    if type(v) == "number" then return v > 0 end
    return v ~= nil and v ~= false
end

-- Für die Optionen einer Seite die Schalter bestimmen (spec.dependsOn = Liste von Schlüsseln)
local function resolveDepends(items)
    local keys, modules = {}, {}
    for _, spec in ipairs(items) do
        if spec.key then
            keys[spec.key] = true
            if spec.key:match("^modules%.") then modules[#modules + 1] = spec.key end
        end
    end
    for _, spec in ipairs(items) do
        local k = spec.key
        if k and not spec.dependsOn and spec.type ~= "header" and spec.type ~= "note" then
            local list = {}
            local base, last = k:match("^(.*)%.([^%.]+)$")
            local parent = last and DEPEND_RULES[last]
            if parent and keys[base .. "." .. parent] then list[#list + 1] = base .. "." .. parent end
            -- x.enabled auf derselben Seite (Fokus, Boss, Taschen …): alles andere unter x hängt daran
            if base and last ~= "enabled" and keys[base .. ".enabled"] then list[#list + 1] = base .. ".enabled" end
            if #modules == 1 and k ~= modules[1] then list[#list + 1] = modules[1] end
            if #list > 0 then spec.dependsOn = list end
        end
    end
end

local function applyDepends(w, spec)
    if not spec.dependsOn then return end
    local on = true
    for _, key in ipairs(spec.dependsOn) do
        if not isOn(ns.GetPath(ns.db, key)) then on = false break end
    end
    if not w.depBlock then
        local b = CreateFrame("Frame", nil, w)
        b:SetAllPoints()
        b:SetFrameLevel(w:GetFrameLevel() + 30)
        b:EnableMouse(true)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L["Erst die Option darüber einschalten."], 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnMouseWheel", function(_, d) scrollPage(d) end)
        w.depBlock = b
    end
    w.depBlock:SetShown(not on)
    w:SetAlpha(on and 1 or 0.38)
end

local function widgetFor(page, spec)
    if spec.type == "header" then return Heading(page, spec.text) end
    if spec.type == "note" then return Note(page, spec.text, spec.color) end
    if spec.type == "check" then return Check(page, spec) end
    if spec.type == "slider" then return Slider(page, spec) end
    if spec.type == "choice" then return Choice(page, spec) end
    if spec.type == "buttons" then return ButtonRow(page, spec.buttons) end
end

-- frei stehende Zeile aus Bedienelement + Beschriftung (für eigene Seiten)
local function ControlRow(parent, label, tip, control)
    local row = SettingRow(parent, { label = label, tip = tip })
    control:SetParent(row)
    row.control = control
    row:OnWidth(INNER_W)
    return row
end

-- Anfangsbuchstabe (UTF-8-sicher)
local function initial(s)
    return ((s or "?"):match("^[%z\1-\127\194-\244][\128-\191]*") or "?"):upper()
end

---------------------------------------------------------------------------
-- Profile
---------------------------------------------------------------------------

local function buildProfiles(page)
    page:Add(Heading(page, L["Profile"]))
    local list = CreateFrame("Frame", nil, page)
    list.rows = {}
    function list:Refresh()
        local names = ns:ProfileNames()
        for i, name in ipairs(names) do
            local r = self.rows[i]
            if not r then
                r = CreateFrame("Frame", nil, self)
                r:SetHeight(52)
                r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(i - 1) * 52)
                r:SetPoint("RIGHT", self, "RIGHT", 0, 0)
                r.av = CreateFrame("Frame", nil, r)
                r.av:SetSize(32, 32)
                r.av:SetPoint("LEFT", 0, 0)
                r.av.bg = K.Round(r.av, 16, P.hover, "ARTWORK", 0)
                r.av.t = K.Text(r.av, "bold", 13, P.text)
                r.av.t:SetPoint("CENTER", 0, 0)
                r.label = K.Text(r, "bold", 13, P.text)
                r.label:SetPoint("LEFT", r.av, "RIGHT", 12, 0)
                r.pill = K.Pill(r, L["Aktiv"], P.success)
                r.pill:SetPoint("LEFT", r.label, "RIGHT", 10, 0)
                r.delete = K.ConfirmButton(r, L["Löschen"], 92, function()
                    if ns:DeleteProfile(r.name) then page:Refresh() end
                end, "dangerGhost")
                r.delete:SetPoint("RIGHT", 0, 0)
                r.switch = K.Button(r, L["Wechseln"], 96, "secondary")
                r.switch:SetPoint("RIGHT", r.delete, "LEFT", -8, 0)
                r.switch:SetScript("OnClick", function() ns:SwitchProfile(r.name); page:Refresh() end)
                r.sep = K.Line(r, P.stroke)
                r.sep:SetHeight(1)
                r.sep:SetPoint("TOPLEFT")
                r.sep:SetPoint("TOPRIGHT")
                self.rows[i] = r
            end
            r.name = name
            r.label:SetText(name)
            r.av.t:SetText(initial(name))
            local active = name == ns.profileName
            r.pill:SetShown(active)
            r.switch:SetShown(not active)
            r.delete:SetShown(not active and name ~= "Standard")
            r.sep:SetShown(i > 1)
            if active then r.av.bg:SetColor(K.Accent(0.22)); r.av.t:SetTextColor(K.Accent())
            else r.av.bg:SetColor(rgba(P.hover)); r.av.t:SetTextColor(rgba(P.dim)) end
            r:Show()
        end
        for i = #names + 1, #self.rows do self.rows[i]:Hide() end
        self:SetHeight(math.max(52, #names * 52))
    end
    list:Refresh()
    page:Add(list)

    -- neues Profil
    local nrow = CreateFrame("Frame", nil, page)
    nrow:SetHeight(30)
    local edit = Edit(nrow, 200, 30, false, L["Name für ein neues Profil"])
    edit:SetPoint("LEFT")
    local function newName()
        local n = edit.edit:GetText():gsub("^%s+", ""):gsub("%s+$", "")
        if n == "" then ns:Print(L["Bitte einen Namen eingeben."]); return nil end
        return n
    end
    local bCopy = K.Button(nrow, L["Kopie des aktiven"], nil, "secondary"):Fit(110)
    bCopy:SetPoint("RIGHT")
    bCopy:SetScript("OnClick", function()
        local n = newName()
        if n then ns:SwitchProfile(n, ns.db); edit.edit:SetText(""); page:Refresh() end
    end)
    local bNew = K.Button(nrow, L["Leer anlegen"], nil, "primary"):Fit(100)
    bNew:SetPoint("RIGHT", bCopy, "LEFT", -8, 0)
    bNew:SetScript("OnClick", function()
        local n = newName()
        if n then ns:SwitchProfile(n); edit.edit:SetText(""); page:Refresh() end
    end)
    function nrow:OnWidth(w) edit:SetWidth(math.max(120, w - bCopy:GetWidth() - bNew:GetWidth() - 24)) end
    page:Add(nrow)
    page:Add(Para(page, L["Wechseln, Anlegen und Import wirken sofort – ohne Neuladen."], P.faint))

    -- Profil je Spezialisierung / Talentgruppe
    local CF = ns.Comfort
    if CF and CF.SpecCount then
        page:Add(Heading(page, L["Profil je Spezialisierung"]))
        local function opts()
            local o = { { "", L["— nicht wechseln —"] } }
            for _, name in ipairs(ns:ProfileNames()) do o[#o + 1] = { name, name } end
            return o
        end
        for i = 1, CF.SpecCount() do
            local dd = K.Dropdown(page, 210, opts, function() return CF.SpecProfiles()[i] or "" end, function(v)
                CF.SpecProfiles()[i] = (v ~= "" and v) or nil
                if i == CF.SpecIndex() then CF:CheckSpecProfile() end
            end)
            local row = ControlRow(page, CF.SpecName(i), nil, dd)
            function row:Refresh()
                self.label:SetText(CF.SpecName(i) .. (i == CF.SpecIndex() and ("  |cff8f9bb3· " .. L["aktiv"] .. "|r") or ""))
                dd:Refresh()
            end
            page:Add(row)
        end
        page:Add(Note(page, L["Beim Wechsel der Spezialisierung bzw. Talentgruppe wechselt ZyborcUI automatisch in das gewählte Profil (z. B. ein Heiler-Layout mit großen Gruppenrahmen)."]))
    end

    page:Add(Heading(page, L["Teilen"]))
    local box = Edit(page, INNER_W, 120, true, L["Profil-Text hier einfügen oder exportieren"])
    page:Add(box)
    local status = Para(page, "", P.dim)
    page:Add(ButtonRow(page, {
        { label = L["Exportieren"], fn = function()
            box.edit:SetText(ns:ExportProfile())
            box.edit:SetFocus()
            box.edit:HighlightText()
            status:SetSource(L["Text markiert – mit Strg+C kopieren."])
            page:Relayout()
        end },
        { label = L["Importieren"], primary = true, fn = function()
            local ok, err = ns:ImportProfile(box.edit:GetText())
            if ok then status:SetSource("|cff4ad691" .. L["Importiert."] .. "|r")
            else status:SetSource("|cffee5459" .. L["Import fehlgeschlagen:"] .. " " .. tostring(err) .. "|r") end
            page:Relayout()
        end },
    }))
    page:Add(status)
    page:Add(Para(page, L["Import überschreibt das aktive Profil."], P.faint))

    page:Add(Heading(page, L["Zurücksetzen"]))
    page:Add(ButtonRow(page, {
        { label = L["Aktives Profil zurücksetzen"], confirm = true, kind = "dangerGhost", fn = function() ns:ResetProfile() end },
    }))
end

---------------------------------------------------------------------------
-- Klick-Zauber: eine Zeile je Belegung (Modifikator · Taste · Aktion · Zauber/Makro · löschen)
---------------------------------------------------------------------------

local function buildClicks(page)
    local CC = ns.ClickCast
    page:Add(Note(page, L["Zaubernamen eintippen oder einen Zauber aus dem Zauberbuch auf das Feld ziehen. Änderungen gelten sofort – im Kampf erst danach."], C.text))
    page:Add(Heading(page, L["Belegungen"]))
    page:Add(ButtonRow(page, {
        { label = L["Belegung hinzufügen"], primary = true, fn = function()
            local binds = CC:Bindings()
            binds[#binds + 1] = { mod = "shift-", button = "1", type = "spell", spell = "" }
            CC:ApplyAll()
            page:Refresh()
        end },
        { label = L["Vorschläge für deine Klasse"], fn = function()
            local n = CC:Suggest()
            ns:Print(L["%d Zauber vorgeschlagen."], n)
            page:Refresh()
        end },
        { label = L["Zurücksetzen"], confirm = true, kind = "ghost", fn = function()
            CC:ResetBindings()
            page:Refresh()
        end },
    }))

    local list = CreateFrame("Frame", nil, page)
    list.rows = {}
    list:SetHeight(30)
    local function row(i)
        local r = list.rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, list)
        r:SetHeight(30)
        r.index = i
        local function bind() return CC:Bindings()[r.index] end
        local changed
        local function field(k) return function() local b = bind(); return b and b[k] end end
        local function setter(k) return function(v) local b = bind(); if b then b[k] = v; changed() end end end
        function changed() CC:ApplyAll(); list:Refresh(); page:Relayout() end
        r.mod = K.Dropdown(r, 124, CC.MODS, field("mod"), setter("mod"))
        r.mod:SetPoint("TOPLEFT", 0, 0)
        r.btn = K.Dropdown(r, 120, CC.BUTTONS, field("button"), setter("button"))
        r.btn:SetPoint("LEFT", r.mod, "RIGHT", 8, 0)
        r.kind = K.Dropdown(r, 100, CC.TYPES, field("type"), setter("type"))
        r.kind:SetPoint("LEFT", r.btn, "RIGHT", 8, 0)
        r.edit = Edit(r, 150, 30, false, L["Zauber oder Makro"])
        r.edit:SetPoint("LEFT", r.kind, "RIGHT", 8, 0)
        r.edit:SetPoint("RIGHT", r, "TOPRIGHT", -40, -15)
        r.del = K.IconButton(r, "close", 30, 14, L["Belegung entfernen"])
        r.del:SetPoint("TOPRIGHT", 0, 0)
        r.del:SetScript("OnClick", function()
            table.remove(CC:Bindings(), r.index)
            CC:ApplyAll()
            page:Refresh()
        end)
        local e = r.edit.edit
        local function commit()
            local b = bind()
            if not b then return end
            local txt = e:GetText() or ""
            if b.type == "macro" then b.macro = txt else b.spell = txt end
            CC:ApplyAll()
            list:Refresh()
            page:Relayout()
        end
        e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        e:HookScript("OnEditFocusLost", commit)
        -- Zauber aus dem Zauberbuch hineinziehen
        local function drop()
            local kind, _, _, spellID = GetCursorInfo()
            if kind ~= "spell" then return end
            local name = spellID and CC.SpellName(spellID)
            if name then
                local b = bind()
                b.type = "spell"
                b.spell = name
                ClearCursor()
                CC:ApplyAll()
                list:Refresh()
                page:Relayout()
            end
        end
        e:SetScript("OnReceiveDrag", drop)
        e:HookScript("OnMouseDown", function() if GetCursorInfo() then drop() end end)
        r.edit:SetScript("OnReceiveDrag", drop)
        r.warn = K.Text(r, "text", 11, P.danger)
        r.warn:SetPoint("TOPLEFT", r.edit, "BOTTOMLEFT", 2, -4)
        function r:Refresh()
            local b = bind()
            if not b then return end
            self.mod:Refresh(); self.btn:Refresh(); self.kind:Refresh()
            local needsText = b.type == "spell" or b.type == "macro"
            self.edit:SetShown(needsText)
            if not e:HasFocus() then e:SetText((b.type == "macro" and b.macro or b.spell) or "") end
            if self.edit.UpdatePlaceholder then self.edit.UpdatePlaceholder() end
            local warn = ""
            if b.type == "spell" and (b.spell or "") ~= "" and not CC:Knows(b.spell) then warn = L["Zauber unbekannt"] end
            for j, o in ipairs(CC:Bindings()) do
                if j ~= self.index and o.mod == b.mod and o.button == b.button then warn = L["Doppelt belegt"] end
            end
            self.warn:SetText(warn)
            self:SetHeight(warn ~= "" and 48 or 30)
        end
        list.rows[i] = r
        return r
    end
    function list:Refresh()
        local binds = CC:Bindings()
        local y = 0
        for i = 1, #binds do
            local r = row(i)
            r.index = i
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
            r:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            r:Show()
            r:Refresh()
            y = y + r:GetHeight() + 10
        end
        for i = #binds + 1, #self.rows do self.rows[i]:Hide() end
        self:SetHeight(math.max(30, y - 10))
    end
    list:Refresh()
    page:Add(list)

    page:Add(Heading(page, L["Einstellungen"]))
    page:Add(Check(page, {
        label = L["Auch auf Eigen-, Ziel- und ToT-Rahmen"], noApply = true,
        tip = L["Aus: dort nur Linksklick = anwählen, Rechtsklick = Menü."],
        get = function() return ns.db.clicks.unitframes ~= false end,
        set = function(v) ns.db.clicks.unitframes = v and true or false; CC:ApplyAll() end,
    }))
    page:Add(Note(page, L["Tipp: Ohne Modifikator auf Linksklick lieber „Anwählen“ lassen – sonst wählst du Mitspieler nicht mehr per Klick an. Mouseover-Makros (/cast [@mouseover] …) funktionieren auf den Rahmen ebenfalls."]))
end

---------------------------------------------------------------------------
-- Info
---------------------------------------------------------------------------

local function buildInfo(page)
    page:Add(Heading(page, L["Befehle"]))
    page:Add(CommandList(page, {
        { "/zyui", L["Einstellungen öffnen"] },
        { "/zyui setup", L["Einrichtung erneut starten"] },
        { "/zyui unlock | lock", L["Rahmen verschieben / fixieren"] },
        { "/zyui reset", L["Positionen zurücksetzen"] },
        { "/zyui scale 0.9", L["Gesamtgröße"] },
        { "/zyui profil", L["Profile"] },
        { "/zyui status", L["Version und Probleme beim Anlegen anzeigen"] },
        { "/zyui <" .. L["Begriff"] .. ">", L["Einstellungen durchsuchen, z. B. /zyui farbe"] },
    }))
    page:Add(Heading(page, L["Andere Addons"]))
    local conflicts = ns:Conflicts()
    page:Add(Para(page, function()
        local list = ns:Conflicts()
        if #list == 0 then return L["Kein Addon erkannt, das einen ZyborcUI-Bereich ersetzt."] end
        local out = {}
        for i, it in ipairs(list) do
            out[i] = string.format("%s → %s: %s", it.addon, L[it.c.label], it.off and L["ZyborcUI aus"] or L["beide an"])
        end
        return table.concat(out, "\n")
    end, P.dim))
    if #conflicts > 0 then
        local btns = {}
        for _, it in ipairs(conflicts) do
            local c = it.c
            btns[#btns + 1] = { label = string.format(L["%s wieder an"], L[c.label]), kind = "ghost", fn = function()
                ns:EnableConflictArea(c)
                page:Refresh()
            end }
        end
        page:Add(ButtonRow(page, btns))
        page:Add(Note(page, L["Läuft ein anderes Addon für denselben Bereich, schaltet ZyborcUI seinen Teil beim ersten Start einmal aus. Beides gleichzeitig kann doppelt zeichnen oder sich stören."]))
    end
    page:Add(Heading(page, L["Zustand der Module"]))
    page:Add(Para(page, function()
        -- Namen der Module aus der Seite „Module“ (Schalter modules.*), Fehler je Bereich aus dem Protokoll
        local labels, order = {}, {}
        for _, pg in ipairs(PAGES or {}) do
            for _, it in ipairs(pg.items or {}) do
                local t = type(it) == "table" and type(it.key) == "string" and it.key:match("^modules%.(.+)$")
                if t and not labels[t] then labels[t] = it.label; order[#order + 1] = t end
            end
        end
        local errs = {}
        for site, e in pairs((ns.global and ns.global.errors) or {}) do
            local k = site:gsub("^undo:", ""):match("^(%a+)")
            if k then errs[k] = (errs[k] or 0) + (e.n or 1) end
        end
        local out = {}
        for _, t in ipairs(order) do
            local on = ns.db.modules[t] ~= false
            local line = string.format("%s: %s", labels[t] or t, on and ("|cff5ad67a" .. L["an"] .. "|r") or ("|cff8f9bb3" .. L["aus"] .. "|r"))
            if errs[t] and errs[t] > 0 then line = line .. string.format("  |cffe06060" .. L["%d Fehler"] .. "|r", errs[t]) end
            out[#out + 1] = line
        end
        -- Sonderfälle ohne eigenen Modul-Schalter
        local B = ns.Bags
        if B then
            out[#out + 1] = string.format("%s: %s", L["Taschen gruppieren"], B:Active() and L["an"] or L["aus"])
                .. ((errs.bags or 0) > 0 and string.format("  |cffe06060" .. L["%d Fehler"] .. "|r", errs.bags) or "")
        end
        if ns.Chat and ns.Chat.Replacement and ns.Chat:Replacement() then
            out[#out + 1] = string.format(L["Chat: von %s gezeichnet"], ns.Chat:Replacement())
        end
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            pcall(UpdateAddOnMemoryUsage)
            local ok, kb = pcall(GetAddOnMemoryUsage, "ZyborcUI")
            if ok and type(kb) == "number" then
                out[#out + 1] = ""
                out[#out + 1] = string.format(L["Speicher von ZyborcUI: %.1f MB"], kb / 1024)
            end
        end
        return table.concat(out, "\n")
    end, P.dim))
    page:Add(ButtonRow(page, {
        { label = L["Speicher aufräumen"], kind = "ghost", fn = function()
            if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return end
            UpdateAddOnMemoryUsage()
            local before = GetAddOnMemoryUsage("ZyborcUI") or 0
            collectgarbage("collect")
            UpdateAddOnMemoryUsage()
            local after = GetAddOnMemoryUsage("ZyborcUI") or 0
            ns:Print(string.format(L["Speicher: %.1f MB → %.1f MB"], before / 1024, after / 1024))
            page:Refresh()
        end },
    }))
    page:Add(Heading(page, L["Fehlerprotokoll"]))
    page:Add(Para(page, function()
        local errs = ns:ErrorLines()
        if #errs == 0 then return L["Keine Fehler aufgezeichnet."] end
        local shown = {}
        for i = 1, math.min(6, #errs) do shown[i] = errs[i] end
        if #errs > 6 then shown[#shown + 1] = string.format(L["… und %d weitere"], #errs - 6) end
        return table.concat(shown, "\n")
    end, P.dim))
    page:Add(ButtonRow(page, {
        { label = L["Fehlerbericht kopieren"], fn = function()
            if ns.Menus and ns.Menus.ShowCopy then ns.Menus:ShowCopy(L["Fehlerbericht"], ns:BugReport(), true) end
        end },
        { label = L["Leeren"], kind = "ghost", fn = function()
            ns.global.errors = nil
            ns:Print(L["Fehlerprotokoll geleert."])
            page:Refresh()
        end },
    }))
    page:Add(Heading(page, L["Entwickler"]))
    page:Add(Check(page, {
        label = L["Baupläne der Blizzard-Fenster sammeln"], noApply = true,
        tip = L["Speichert beim ersten Einkleiden den Aufbau der Fenster (zum Nachbessern). Macht die Datei größer."],
        get = function() return ns.global.dev end,
        set = function(v) ns.global.dev = v and true or false end,
    }))
    page:Add(ButtonRow(page, {
        { label = L["Gesammelte Daten löschen"], confirm = true, kind = "dangerGhost", fn = function()
            ns.global.dumps = nil
            ns.global.status = nil
            ns:Print(L["Entwicklerdaten gelöscht."])
        end },
    }))
    page:Add(Heading(page, L["Lizenzen"]))
    page:Add(Para(page, L["Schriften"] .. ": Noto Sans / Noto Sans Mono – SIL Open Font License 1.1 (Fonts/OFL.txt)\n"
        .. L["Flugzeiten"] .. ": InFlight (TotalPackage, Deranjata, LudiusMaximus) – MIT License (Licenses/InFlight-LICENSE.txt)", P.dim))
end

---------------------------------------------------------------------------
-- Chat-Reiter: derselbe Editor wie per Rechtsklick am Chatfenster, hier mit Reiter-Auswahl oben
---------------------------------------------------------------------------

local function buildChatTabs(page)
    local cw = ns.ChatWindow
    page:Add(Note(page, function()
        if not ns.db.modules.chatwin then
            return L["Das moderne Chatfenster ist aus (Karte & Chat). Die Reiter lassen sich trotzdem schon einstellen."]
        end
        return L["Symbol oben anklicken = diesen Reiter bearbeiten. Änderungen wirken sofort. Am Chatfenster geht dasselbe per Rechtsklick auf einen Reiter."]
    end))
    if not (cw and cw.CreateEmbeddedEditor) then return end
    -- Editor ist selbst eine Karte; Breite kommt von der Seite (e:OnWidth), Höhe meldet er über onResize
    local e
    e = cw:CreateEmbeddedEditor(page, function(h)
        if e and e.lastH ~= h then
            e.lastH = h
            page:Relayout()
        end
    end)
    e.Refresh = function() cw:RefreshEditorFrame(e) end
    page:Add(e, 20)
end

---------------------------------------------------------------------------
-- Auswahl aus den Taschen für eigene Taschen-Abschnitte: alle Gegenstände (je einmal) als Symbole, Suchfeld,
-- Klick = in den Abschnitt / wieder heraus (Akzentrand = drin)
---------------------------------------------------------------------------

function Config:OpenItemPicker(key, anchor, onChange)
    local B = ns.Bags
    local f = self.itemPicker
    if not f then
        f = CreateFrame("Frame", "ZyborcUIItemPicker", UIParent)
        f:SetSize(392, 320)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        K.Shadow(f, 12, 20, 0.55, -4)
        K.Surface(f, 12, P.raised, P.strokeHi)
        f.title = K.Text(f, "bold", 14, P.text)
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.close = K.IconButton(f, "close", 26, 14)
        f.close:SetPoint("TOPRIGHT", -10, -10)
        f.close:SetScript("OnClick", function() f:Hide() end)
        f.search = Edit(f, 360, 30, false, L["Suchen"])
        f.search:SetPoint("TOPLEFT", 16, -44)
        f.search.edit:HookScript("OnTextChanged", function() f:Fill() end)
        f.scroll = K.Scroll(f, 36)
        f.scroll:SetPoint("TOPLEFT", 16, -86)
        f.scroll:SetPoint("BOTTOMRIGHT", -24, 14)
        f.inner = CreateFrame("Frame", nil, f.scroll)
        f.inner:SetSize(350, 10)
        f.scroll:SetScrollChild(f.inner)
        f.buttons = {}
        tinsert(UISpecialFrames, "ZyborcUIItemPicker")
        function f:Fill()
            local c = B:Custom(self.key)
            if not c then self:Hide() return end
            self.title:SetText(B:CatLabel(self.key))
            local filter = (self.search.edit:GetText() or ""):lower()
            local seen, list = {}, {}
            for bag = 0, (Constants and Constants.InventoryConstants and Constants.InventoryConstants.NumBagSlots or 4) do
                local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
                for slot = 1, (okN and n or 0) do
                    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
                    if ok and type(info) == "table" and info.itemID and not seen[info.itemID] then
                        seen[info.itemID] = true
                        local name = info.itemName or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or ""
                        if filter == "" or name:lower():find(filter, 1, true) then
                            list[#list + 1] = { id = info.itemID, icon = info.iconFileID, name = name }
                        end
                    end
                end
            end
            table.sort(list, function(a, b) return a.name < b.name end)
            for _, b in ipairs(self.buttons) do b:Hide() end
            local per = 9
            for i, it in ipairs(list) do
                local b = self.buttons[i]
                if not b then
                    b = CreateFrame("Button", nil, self.inner)
                    b:SetSize(34, 34)
                    b.surface = K.Surface(b, 6, P.deep, P.strokeHi, "BACKGROUND", 1)
                    b.tex = b:CreateTexture(nil, "ARTWORK")
                    b.tex:SetPoint("TOPLEFT", 3, -3)
                    b.tex:SetPoint("BOTTOMRIGHT", -3, 3)
                    b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    b:SetScript("OnEnter", function(btn)
                        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
                        pcall(GameTooltip.SetItemByID, GameTooltip, btn.itemID)
                        GameTooltip:Show()
                    end)
                    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    b:SetScript("OnClick", function(btn)
                        local cc = B:Custom(f.key)
                        if not cc then return end
                        if cc.items and cc.items[btn.itemID] then B:RemoveItem(f.key, btn.itemID)
                        else B:AddItem(f.key, btn.itemID) end
                        f:Fill()
                        if f.onChange then f.onChange() end
                    end)
                    self.buttons[i] = b
                end
                b.itemID = it.id
                b.tex:SetTexture(it.icon or 134400)
                local inside = c.items and c.items[it.id]
                if inside then b.surface:SetStroke(K.Accent()) else b.surface:SetStroke(rgba(P.strokeHi)) end
                b.tex:SetDesaturated(not inside)
                b.tex:SetAlpha(inside and 1 or 0.7)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", ((i - 1) % per) * 39, -math.floor((i - 1) / per) * 39)
                b:Show()
            end
            self.inner:SetHeight(math.max(10, math.ceil(#list / per) * 39))
            self.scroll:UpdateBar()
        end
        self.itemPicker = f
    end
    f.key, f.onChange = key, onChange
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
    f.search.edit:SetText("")
    f.scroll:ScrollTo(0)
    f:Show()
    f:Fill()
end

---------------------------------------------------------------------------
-- Taschen sortieren
---------------------------------------------------------------------------

local function buildBagSort(page)
    local B = ns.Bags
    if not B then return end
    local function apply() B:Refresh() end
    page:Add(Heading(page, L["Allgemein"]))
    page:Add(Check(page, { key = "bagsort.enabled", label = L["Taschen gruppieren"], noApply = true, onChange = apply,
        tip = L["Ordnet Blizzards eigene Taschenplätze in Abschnitte – Benutzen, Ziehen, Verkaufen und Tränke im Kampf funktionieren wie immer."] }))
    page:Add(Choice(page, { key = "bagsort.sort", label = L["Sortierung in jedem Abschnitt"], noApply = true, onChange = apply,
        options = { { "quality", L["Qualität"] }, { "name", L["Name"] }, { "ilvl", L["Gegenstandsstufe"] },
            { "count", L["Anzahl"] }, { "bag", L["Wie in der Tasche"] } } }))
    page:Add(Check(page, { key = "bagsort.headers", label = L["Überschriften zeigen"], noApply = true, onChange = apply }))
    page:Add(Check(page, { key = "bagsort.grid", label = L["Abschnitte nebeneinander (Raster)"], noApply = true, onChange = apply,
        tip = L["Kleine Abschnitte stehen nebeneinander, solange sie in die Taschenbreite passen. Spalten/Zeilen je Abschnitt unten in der Liste."] }))
    page:Add(Check(page, { key = "bagsort.compactEmpty", label = L["Freie Plätze als ein Feld mit Zahl"], noApply = true, onChange = apply,
        tip = L["Statt vieler leerer Felder nur eins mit der Anzahl. Gegenstände lassen sich trotzdem darauf ablegen."] }))
    page:Add(Check(page, { key = "bagsort.bank", label = L["Bank ebenfalls gruppieren"], noApply = true, onChange = apply,
        tip = L["Ordnet die Bank in dieselben Abschnitte wie die Tasche. Blizzards Seiten (88 Plätze) bleiben – gruppiert wird je Seite."] }))
    page:Add(Check(page, { key = "bagsort.reagent", label = L["Reagenztasche einbeziehen"], noApply = true, onChange = apply,
        tip = L["Zeigt die Reagenztasche in der gemeinsamen Tasche statt als eigenes Fenster. Ihre Gegenstände werden mit einsortiert."] }))
    page:Add(Slider(page, { key = "bagsort.columns", label = L["Breite (Spalten)"], min = 6, max = 24, step = 1, fmt = "%d",
        noApply = true, onChange = apply, tip = L["Blizzard: 10. Wirkt, solange „Taschen gruppieren“ an ist."] }))
    page:Add(Slider(page, { key = "bagsort.scale", label = L["Größe"], min = 0.6, max = 1.6, step = 0.05, fmt = "%.2f",
        noApply = true, onChange = apply, tip = L["Faktor auf Blizzards Größe (die passt die Tasche selbst an die Bildschirmhöhe an)."] }))
    page:Add(Note(page, L["Gilt für die kombinierte Tasche (Blizzard-Einstellung „Kombinierte Taschen“ bzw. Rechtsklick aufs Taschensymbol)."]))

    page:Add(Heading(page, L["Abschnitte"]))
    page:Add(Para(page, L["Haken aus = diese Gegenstände landen unter „Sonstiges“. Reihenfolge per Ziehen am Griff links oder mit Hoch/Runter. „Neu“ ist anfangs aus, weil neue Gegenstände beim Überfahren ihren Platz wechseln würden."], P.dim))
    local ROW = 34
    local box = CreateFrame("Frame", nil, page)
    box:SetHeight(10)
    local pool = {}
    local function take(kind, make)
        pool[kind] = pool[kind] or { list = {}, used = 0 }
        local p = pool[kind]
        p.used = p.used + 1
        local el = p.list[p.used]
        if not el then el = make(); p.list[p.used] = el end
        el:ClearAllPoints()
        el:Show()
        return el
    end
    local function makeRow()
        local r = CreateFrame("Frame", nil, box)
        r:SetHeight(ROW)
        r.chk = K.Checkbox(r, "", function() return r.key and B:CatEnabled(r.key) end,
            function(v) if r.key then B:SetCatEnabled(r.key, v) end end)
        -- Griff zum Ziehen (drei Striche); Ablegen zwischen zwei Zeilen, Akzentlinie zeigt wohin
        r.grip = CreateFrame("Frame", nil, r)
        r.grip:SetSize(16, 24)
        r.grip:SetPoint("LEFT", 0, 0)
        r.grip:EnableMouse(true)
        r.grip:RegisterForDrag("LeftButton")
        r.grip.lines = {}
        for k = 1, 3 do
            local t = r.grip:CreateTexture(nil, "ARTWORK")
            t:SetSize(12, 2)
            t:SetPoint("CENTER", 0, 5 - (k - 1) * 5)
            t:SetColorTexture(rgba(P.faint))
            r.grip.lines[k] = t
        end
        local function gripColor(r_, g, b, a) for _, t in ipairs(r.grip.lines) do t:SetColorTexture(r_, g, b, a) end end
        r.grip:SetScript("OnEnter", function(self)
            gripColor(K.Accent())
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine(L["Ziehen zum Verschieben"], 1, 1, 1)
            GameTooltip:Show()
        end)
        r.grip:SetScript("OnLeave", function() if not box.dragFrom then gripColor(rgba(P.faint)) end; GameTooltip:Hide() end)
        r.grip:SetScript("OnDragStart", function() GameTooltip:Hide(); box:StartRowDrag(r) end)
        r.grip:SetScript("OnDragStop", function() gripColor(rgba(P.faint)); box:StopRowDrag() end)
        r.chk:SetPoint("LEFT", r.grip, "RIGHT", 8, 0)
        r.chk:SetPoint("RIGHT", r, "RIGHT", -268, 0)
        r.down = K.IconButton(r, "chevron", 28, 16, L["Runter"])
        r.down:SetPoint("RIGHT", 0, 0)
        r.up = K.IconButton(r, "chevron", 28, 16, L["Hoch"])
        r.up.icon:SetTexCoord(0, 1, 1, 0)
        r.up:SetPoint("RIGHT", r.down, "LEFT", -2, 0)
        -- Größe des Abschnitts: Spalten ODER Zeilen (leer = automatisch); Enter oder Wegklicken übernimmt
        local function sizeField(labelText, tip, isRows)
            local ed = Edit(r, 40, 26)
            ed.edit:SetNumeric(true)
            ed.edit:SetMaxLetters(2)
            ed.edit:SetJustifyH("CENTER")
            ed.edit:ClearAllPoints()
            ed.edit:SetPoint("TOPLEFT", 4, 0)
            ed.edit:SetPoint("BOTTOMRIGHT", -4, 0)
            local lab = K.Text(r, "text", 11, P.dim)
            lab:SetText(labelText)
            lab:SetPoint("RIGHT", ed, "LEFT", -6, 0)
            local function applySize(self)
                if not r.key then return end
                local v = tonumber(self:GetText()) or 0
                local sz = B:SectionSize(r.key)
                if isRows then B:SetSectionSize(r.key, (v > 0) and 0 or (sz.cols or 0), v)
                else B:SetSectionSize(r.key, v, (v > 0) and 0 or (sz.rows or 0)) end
                box:Rebuild()
            end
            ed.edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
            ed.edit:HookScript("OnEditFocusLost", applySize)
            K.Tip(ed, labelText, tip)
            return ed, lab
        end
        r.rowsEd, r.rowsLab = sizeField(L["Zeilen"], L["Zeilen dieses Abschnitts (Spalten ergeben sich daraus). Leer = automatisch."], true)
        r.rowsEd:SetPoint("RIGHT", r.up, "LEFT", -12, 0)
        r.colsEd, r.colsLab = sizeField(L["Spalten"], L["Spalten dieses Abschnitts (höchstens die Taschenbreite). Leer = automatisch."], false)
        r.colsEd:SetPoint("RIGHT", r.rowsLab, "LEFT", -12, 0)
        r.up:SetScript("OnClick", function() B:Move(r.index, -1); box:Rebuild() end)
        r.down:SetScript("OnClick", function() B:Move(r.index, 1); box:Rebuild() end)
        r.sep = K.Line(r, P.stroke)
        r.sep:SetHeight(1)
        r.sep:SetPoint("TOPLEFT")
        r.sep:SetPoint("TOPRIGHT")
        return r
    end
    -- Editor für einen eigenen Abschnitt: Name, Namensteile, Arten, Ablagefläche + Symbole der festen Gegenstände, Löschen
    local function makeEditor()
        local e = CreateFrame("Frame", nil, box)
        e.surface = K.Surface(e, 10, P.deep, P.stroke, "BACKGROUND", 1)
        e.nameLabel = K.Text(e, "text", 11, P.dim)
        e.nameLabel:SetPoint("TOPLEFT", 14, -12)
        e.nameLabel:SetText(L["Name"])
        e.name = Edit(e, 210, 30)
        e.name:SetPoint("TOPLEFT", 14, -30)
        e.name.edit:SetScript("OnTextChanged", function(self, user)
            local c = e.key and B:Custom(e.key)
            if user and c then c.name = self:GetText(); B:Refresh(); if e.rowLabel then e.rowLabel() end end
        end)
        e.wordsLabel = K.Text(e, "text", 11, P.dim)
        e.wordsLabel:SetPoint("TOPLEFT", 238, -12)
        e.wordsLabel:SetText(L["Name enthält (mit Komma trennen)"])
        e.words = Edit(e, 250, 30)
        e.words:SetPoint("TOPLEFT", 238, -30)
        e.words.edit:SetScript("OnTextChanged", function(self, user)
            local c = e.key and B:Custom(e.key)
            if user and c then c.words = self:GetText(); B:Refresh() end
        end)
        -- Arten als Schalter-Chips (Akzent = drin), Fließlayout
        e.typesLabel = K.Text(e, "text", 11, P.dim)
        e.typesLabel:SetPoint("TOPLEFT", 14, -72)
        e.typesLabel:SetText(L["Arten (anklicken = gehören dazu)"])
        e.chips = {}
        local x, cy = 14, 90
        for _, t in ipairs(B.TYPES) do
            local chip = CreateFrame("Button", nil, e)
            chip.bg = K.Round(chip, 12, P.hover, "BACKGROUND", 2)
            chip.text = K.Text(chip, "text", 11, P.dim)
            chip.text:SetPoint("CENTER")
            chip.text:SetText(L[t.label])
            local cw = math.ceil(chip.text:GetStringWidth()) + 22
            chip:SetSize(cw, 24)
            if x + cw > INNER_W - 14 then x = 14; cy = cy + 30 end
            chip:SetPoint("TOPLEFT", x, -cy)
            x = x + cw + 6
            chip.typeKey = t.key
            chip:SetScript("OnClick", function(self)
                if e.key then B:ToggleType(e.key, self.typeKey); e:PaintChips() end
            end)
            chip:SetScript("OnEnter", function(self) self.text:SetTextColor(rgba(P.text)) end)
            chip:SetScript("OnLeave", function() e:PaintChips() end)
            e.chips[#e.chips + 1] = chip
        end
        e.chipsBottom = cy + 24
        function e:PaintChips()
            local c = self.key and B:Custom(self.key)
            for _, chip in ipairs(self.chips) do
                local on = c and c.types and c.types[chip.typeKey]
                if on then
                    chip.bg:SetColor(K.Accent(0.2))
                    chip.text:SetTextColor(K.Accent())
                else
                    chip.bg:SetColor(rgba(P.hover))
                    chip.text:SetTextColor(rgba(P.dim))
                end
            end
        end
        e.drop = CreateFrame("Button", nil, e)
        e.drop:SetSize(190, 34)
        e.drop:SetPoint("TOPLEFT", 14, -(e.chipsBottom + 14))
        e.drop.surface = K.Surface(e.drop, 8, P.card, P.strokeHi, "BACKGROUND", 1)
        e.drop.icon = K.Icon(e.drop, "plus", 14, P.dim)
        e.drop.icon:SetPoint("LEFT", 12, 0)
        e.drop.text = K.Text(e.drop, "text", 11, P.text)
        e.drop.text:SetPoint("LEFT", e.drop.icon, "RIGHT", 8, 0)
        e.drop.text:SetText(L["Gegenstand hierher ziehen"])
        local function dropped()
            local kind, itemID = GetCursorInfo()
            if kind == "item" and itemID and e.key then
                B:AddItem(e.key, itemID)
                ClearCursor()
                box:Rebuild()
            end
        end
        e.drop:SetScript("OnReceiveDrag", dropped)
        e.drop:SetScript("OnClick", dropped)
        e.drop:SetScript("OnMouseUp", dropped)   -- Loslassen über der Fläche (OnReceiveDrag kommt nicht immer)
        e.drop:SetScript("OnEnter", function(self) self.surface:SetStroke(K.Accent()) end)
        e.drop:SetScript("OnLeave", function(self) self.surface:SetStroke(rgba(P.strokeHi)) end)
        e.pick = K.Button(e, L["Aus der Tasche wählen"], nil, "secondary", 34):Fit(150)
        e.pick:SetPoint("LEFT", e.drop, "RIGHT", 8, 0)
        e.pick:SetScript("OnClick", function(self)
            if e.key then Config:OpenItemPicker(e.key, self, function() box:Rebuild() end) end
        end)
        e.del = K.ConfirmButton(e, L["Abschnitt löschen"], nil, function()
            if e.key then B:DeleteCustom(e.key); box:Rebuild() end
        end, "dangerGhost")
        e.del:Fit(130)
        e.del:SetPoint("TOPRIGHT", -14, -(e.chipsBottom + 16))
        e.icons = {}
        return e
    end
    local function icon(e, i)
        local b = e.icons[i]
        if not b then
            b = CreateFrame("Button", nil, e)
            b:SetSize(30, 30)
            b.surface = K.Surface(b, 6, P.card, P.strokeHi, "BACKGROUND", 1)
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetPoint("TOPLEFT", 3, -3)
            b.tex:SetPoint("BOTTOMRIGHT", -3, 3)
            b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b:SetScript("OnEnter", function(self)
                self.surface:SetStroke(K.Accent())
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID)
                GameTooltip:AddLine(L["Klick: aus dem Abschnitt entfernen"], 1, 0.82, 0)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function(self) self.surface:SetStroke(rgba(P.strokeHi)); GameTooltip:Hide() end)
            b:SetScript("OnClick", function(self)
                if e.key and self.itemID then B:RemoveItem(e.key, self.itemID); GameTooltip:Hide(); box:Rebuild() end
            end)
            e.icons[i] = b
        end
        b:Show()
        return b
    end

    -- Ziehen & Ablegen der Abschnittszeilen (Zeilenraster ROW px ab Oberkante des Blocks)
    box.marker = box:CreateTexture(nil, "OVERLAY")
    box.marker:SetHeight(2)
    box.marker:Hide()
    local function dropIndex()
        local top = box:GetTop()
        if not top then return nil end
        local _, cy = GetCursorPosition()
        cy = cy / box:GetEffectiveScale()
        local n = #B:Order()
        return math.max(1, math.min(n + 1, math.floor((top - cy) / ROW + 0.5) + 1))
    end
    function box:StartRowDrag(r)
        self.dragFrom = r.index
        r:SetAlpha(0.45)
        self.dragRow = r
        self.marker:SetColorTexture(K.Accent())
        self:SetScript("OnUpdate", function()
            local at = dropIndex()
            if not at then return end
            self.marker:ClearAllPoints()
            self.marker:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -((at - 1) * ROW) + 1)
            self.marker:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            self.marker:Show()
            self.dropAt = at
        end)
    end
    function box:StopRowDrag()
        self:SetScript("OnUpdate", nil)
        self.marker:Hide()
        if self.dragRow then self.dragRow:SetAlpha(1) end
        local from, at = self.dragFrom, self.dropAt
        self.dragFrom, self.dropAt, self.dragRow = nil, nil, nil
        if from and at then
            -- Einfügen VOR Zeile "at"; beim Verschieben nach unten rückt alles um eins hoch
            local to = at > from and at - 1 or at
            if to ~= from then B:MoveTo(from, to) end
        end
        self:Rebuild()
    end

    function box:Rebuild()
        for _, p in pairs(pool) do
            for _, el in ipairs(p.list) do el:Hide() end
            p.used = 0
        end
        local y = 0
        local order = B:Order()
        for i, key in ipairs(order) do
            local r = take("row", makeRow)
            r.index, r.key = i, key
            r:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
            r:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            local custom = B:IsCustom(key)
            r.chk.label:SetText(B:CatLabel(key) .. (custom and ("  |cff8a93a6" .. L["(eigener)"] .. "|r") or ""))
            local fixed = key == "other" or key == "empty"
            r.chk.box:SetShown(not fixed)
            r.chk:EnableMouse(not fixed)
            r.chk:Refresh()
            r.sep:SetShown(i > 1)
            local sz = B:SectionSize(key)
            if not r.colsEd.edit:HasFocus() then r.colsEd.edit:SetText(sz.cols and tostring(sz.cols) or "") end
            if not r.rowsEd.edit:HasFocus() then r.rowsEd.edit:SetText(sz.rows and tostring(sz.rows) or "") end
            r.up:SetEnabled(i > 1)
            r.down:SetEnabled(i < #order)
            y = y + ROW
        end
        local reset = take("reset", function()
            return K.ConfirmButton(self, L["Abschnitte zurücksetzen"], nil, function() B:ResetOrder(); box:Rebuild() end, "ghost"):Fit(150)
        end)
        reset:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 10))
        y = y + 10 + 30

        local head = take("head", function()
            local t = CreateFrame("Frame", nil, self)
            t:SetHeight(20)
            t.text = K.Text(t, "bold", 13, P.text)
            t.text:SetPoint("BOTTOMLEFT")
            t.text:SetText(L["Eigene Abschnitte"])
            return t
        end)
        head:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 22))
        head:SetPoint("RIGHT", self, "RIGHT", 0, 0)
        y = y + 22 + 20
        local hint = take("hint", function()
            return Para(self, L["Eigene Abschnitte werden vor den festen geprüft. Was hinein soll: Arten anklicken (z. B. Essen & Trinken + Tränke + Fläschchen), „Aus der Tasche wählen“ (anklicken = hinein, nochmal = heraus), Gegenstände auf die Fläche ziehen und/oder Namensteile eintragen (z. B. „Trank, Elixier“). Platz in der Tasche oben per Ziehen am Griff oder Hoch/Runter."], P.dim)
        end)
        hint:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 8))
        hint:SetWidth(INNER_W)
        hint:OnWidth(INNER_W)
        y = y + 8 + hint:GetHeight()

        for _, c in ipairs(B:Customs()) do
            local key = "c:" .. c.id
            local e = take("editor", makeEditor)
            e.key = key
            e:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 12))
            e:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            if not e.name.edit:HasFocus() then e.name.edit:SetText(c.name or "") end
            if not e.words.edit:HasFocus() then e.words.edit:SetText(c.words or "") end
            e.rowLabel = function()
                for _, r in ipairs(pool.row.list) do
                    if r:IsShown() and r.key == key then
                        r.chk.label:SetText(B:CatLabel(key) .. "  |cff8a93a6" .. L["(eigener)"] .. "|r")
                    end
                end
            end
            for _, b in ipairs(e.icons) do b:Hide() end
            local ids = {}
            for id in pairs(c.items or {}) do ids[#ids + 1] = id end
            table.sort(ids)
            local perRow = math.max(1, math.floor((INNER_W - 28) / 34))
            local top = e.chipsBottom + 62
            for i, id in ipairs(ids) do
                local b = icon(e, i)
                b.itemID = id
                b.tex:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or 134400)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", 14 + ((i - 1) % perRow) * 34, -top - math.floor((i - 1) / perRow) * 34)
            end
            local iconRows = math.ceil(#ids / perRow)
            local h = top + iconRows * 34 + 10
            e:PaintChips()
            e:SetHeight(h)
            y = y + 12 + h
        end
        local add = take("add", function()
            local b = K.Button(self, L["Neuer Abschnitt"], nil, "primary"):Fit(150)
            b:SetScript("OnClick", function() B:AddCustom(); box:Rebuild() end)
            return b
        end)
        add:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + 14))
        add:SetEnabled(#B:Customs() < 12)
        y = y + 14 + 30

        self:SetHeight(y)
        if self:GetParent() ~= page and not self.inRelayout then
            self.inRelayout = true
            page:Relayout()
            self.inRelayout = nil
        end
    end
    box.Refresh = box.Rebuild
    box:Rebuild()
    page:Add(box)
end

---------------------------------------------------------------------------
-- Was ist neu
---------------------------------------------------------------------------

local function buildNews(page)
    for _, entry in ipairs(ns.CHANGELOG or {}) do
        page:Add(Heading(page, entry[1], entry[1] == ns.VERSION and L["installiert"] or nil))
        page:Add(Bullets(page, entry[2]))
    end
end

---------------------------------------------------------------------------
-- Layout-Vorschau: Bildschirm im Kleinen. Zur Orientierung Aktionsleisten, Minikarte und Chat (blass),
-- darauf die Rahmen des Layouts mit Lebens-/Ressourcenbalken (Positionen aus Layouts.lua LY:Rects).
---------------------------------------------------------------------------

local PV = {
    focus = { 0.66, 0.52, 0.95 }, boss = { 0.95, 0.36, 0.42 }, group = { 0.30, 0.80, 0.75 },
    combat = { 0.62, 0.66, 0.74 },
    hp = { 0.29, 0.84, 0.57 }, hostile = { 0.93, 0.33, 0.35 }, mana = { 0.30, 0.58, 0.98 },
    panel = { 0.105, 0.135, 0.190 }, barBg = { 0.040, 0.052, 0.078 }, portrait = { 0.20, 0.25, 0.34 },
    screen = { 0.047, 0.063, 0.094, 1 },
}
local KIND = { player = "accent", target = "accent", pet = "accent", focus = "focus", boss = "boss", party = "group", raid = "group", combat = "combat" }
local LEGEND = {
    { "accent", L["Du & Ziel"] }, { "group", L["Gruppe & Raid"] }, { "focus", L["Fokus"] },
    { "boss", L["Boss"] }, { "combat", L["Kampfleiste"] },
}
local HP_FILL = { 1, 0.78, 0.55, 0.92, 0.68 }

local function kindColor(k)
    if k == "accent" then
        local r, g, b = K.Accent()
        return { r, g, b }
    end
    return PV[k] or PV.combat
end

local function defName(def) return def.custom and def.label or L[def.label] end

local function Preview(parent, detail)
    local cv = CreateFrame("Frame", nil, parent)
    cv:SetSize(160, 90)
    cv.detail = detail
    cv.surface = K.Surface(cv, detail and 10 or 7, PV.screen, P.stroke, "BACKGROUND", 1)
    cv.pool, cv.used, cv.fpool, cv.fused = {}, 0, {}, 0

    function cv:Rect(x, y, w, h, c, a, sub)
        self.used = self.used + 1
        local t = self.pool[self.used]
        if not t then
            t = self:CreateTexture(nil, "ARTWORK")
            self.pool[self.used] = t
        end
        t:SetDrawLayer("ARTWORK", sub or 0)
        t:ClearAllPoints()
        t:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, y)
        t:SetSize(math.max(1, w), math.max(1, h))
        t:SetVertexColor(1, 1, 1, 1)
        t:SetColorTexture(c[1], c[2], c[3], a or c[4] or 1)
        t:Show()
        return t
    end
    function cv:Label(x, y, text, c, size)
        self.fused = self.fused + 1
        local fs = self.fpool[self.fused]
        if not fs then
            fs = K.Text(self, "bold", 9)
            self.fpool[self.fused] = fs
        end
        fs:SetFont(T.font.bold, size or 9, "")
        fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
        fs:ClearAllPoints()
        fs:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, y)
        fs:SetText(text)
        fs:Show()
        return fs
    end
    -- Fläche mit 1-px-Rand
    function cv:Box(x, y, w, h, fill, border, a)
        self:Rect(x, y, w, h, fill, 1, 0)
        self:Rect(x, y + h - 1, w, 1, border, a, 1)
        self:Rect(x, y, w, 1, border, a, 1)
        self:Rect(x, y, 1, h, border, a, 1)
        self:Rect(x + w - 1, y, 1, h, border, a, 1)
    end
    -- Balken mit Füllung
    function cv:Bar(x, y, w, h, fill, frac)
        self:Rect(x, y, w, h, PV.barBg, 1, 2)
        if frac > 0 then self:Rect(x, y, w * frac, h, fill, 0.95, 3) end
    end

    function cv:DrawUnit(key, def, x, y, w, h, col)
        local LY = ns.Layouts
        self:Box(x, y, w, h, PV.panel, col, 0.9)
        local p = math.max(1, math.floor(h * 0.1 + 0.5))
        local inner = h - 2 * p
        local bx, bw = x + p, w - 2 * p
        if (LY:Value(def, "frames." .. key .. ".portrait") or "off") ~= "off" and inner >= 3 then
            local px = key == "player" and (x + p) or (x + w - p - inner)
            self:Rect(px, y + p, inner, inner, PV.portrait, 1, 2)
            if key == "player" then bx = bx + inner + p end
            bw = bw - inner - p
        end
        local ph = math.max(1, inner * 0.16)
        local hh = math.max(1, inner * 0.46)
        self:Bar(bx, y + p, bw, ph, PV.mana, 0.7)
        local hy = y + p + ph + math.max(1, p * 0.6)
        self:Bar(bx, hy, bw, hh, key == "player" and PV.hp or PV.hostile, key == "player" and 0.86 or 0.62)
        if self.detail then
            local top = y + h - p - (hy + hh)
            if top >= 8 then
                self:Label(bx, hy + hh + 1, key == "player" and L["Du"] or L["Ziel"], { 0.9, 0.92, 0.95, 0.85 }, 8)
            end
        end
    end

    -- viele gleiche Zellen (Gruppe, Schlachtzug, Boss)
    function cv:Cells(x, y, w, h, cols, rows, gx, gy, col, fill, borderA)
        local cw = (w - (cols - 1) * gx) / cols
        local ch = (h - (rows - 1) * gy) / rows
        local n = 0
        for r = 0, rows - 1 do
            for c = 0, cols - 1 do
                n = n + 1
                local cx = x + c * (cw + gx)
                local cy = y + h - (r + 1) * ch - r * gy
                local frac = HP_FILL[(n - 1) % #HP_FILL + 1]
                if cw >= 4 and ch >= 4 then
                    self:Box(cx, cy, cw, ch, PV.panel, col, borderA)
                    local p = 1
                    self:Bar(cx + p, cy + p, cw - 2 * p, ch - 2 * p, fill, frac)
                else
                    self:Rect(cx, cy, cw, ch, PV.barBg, 1, 2)
                    self:Rect(cx, cy, cw * frac, ch, fill, 0.9, 3)
                end
            end
        end
    end

    function cv:Draw(def)
        for i = 1, self.used do self.pool[i]:Hide() end
        for i = 1, self.fused do self.fpool[i]:Hide() end
        self.used, self.fused = 0, 0
        self.def = def
        local LY = ns.Layouts
        if not (def and LY) then return end
        local ok, rects, W0, H0 = pcall(LY.Rects, LY, def)
        if not ok or not W0 or W0 <= 0 or not H0 or H0 <= 0 then return end
        local cw, ch = self:GetWidth(), self:GetHeight()
        if cw <= 0 or ch <= 0 then return end
        local fx, fy = cw / W0, ch / H0
        local white = { 1, 1, 1 }
        -- Orientierung: zwei Aktionsleisten unten mittig, Minikarte oben rechts, Chat unten links
        local bs, gap = 45, 4
        local total = 12 * bs + 11 * gap
        for row = 0, 1 do
            local x0, y0 = (W0 - total) / 2, 14 + row * (bs + gap)
            if self.detail then
                for i = 0, 11 do
                    self:Rect((x0 + i * (bs + gap)) * fx, y0 * fy, bs * fx, bs * fy, white, 0.07, 0)
                end
            else
                self:Rect(x0 * fx, y0 * fy, total * fx, bs * fy, white, 0.06, 0)
            end
        end
        local mm = 190
        local mt = self:Rect((W0 - mm - 22) * fx, (H0 - mm - 34) * fy, mm * fx, mm * fy, white, 0.07, 0)
        if LY:Value(def, "minimap.shape") == "round" then
            mt:SetTexture(K.MEDIA .. "circle64")
            mt:SetVertexColor(1, 1, 1, 0.08)
        end
        self:Rect(24 * fx, 130 * fy, 430 * fx, 180 * fy, white, 0.04, 0)

        for _, r in ipairs(rects) do
            local x, y, w, h = r.x * fx, r.y * fy, math.max(3, r.w * fx), math.max(2, r.h * fy)
            if w < cw then x = math.max(1, math.min(cw - w - 1, x)) end
            if h < ch then y = math.max(1, math.min(ch - h - 1, y)) end
            local col = kindColor(KIND[r.key])
            if r.key == "player" or r.key == "target" then
                self:DrawUnit(r.key, def, x, y, w, h, col)
            elseif r.key == "party" then
                local horiz = LY:Value(def, "group.layout") == "horizontal"
                local g = math.max(1, (LY:Value(def, "group.spacing") or 4) * fx)
                if horiz then self:Cells(x, y, w, h, 5, 1, g, g, col, PV.hp, 0.8)
                else self:Cells(x, y, w, h, 1, 5, g, g, col, PV.hp, 0.8) end
            elseif r.key == "raid" then
                local rows = LY:Value(def, "raid.growth") == "rows"
                if rows then self:Cells(x, y, w, h, 5, 5, 1, 2, col, PV.hp, 0.6)
                else self:Cells(x, y, w, h, 5, 5, 2, 1, col, PV.hp, 0.6) end
            elseif r.key == "boss" then
                self:Cells(x, y, w, h, 1, 3, 0, math.max(1, h * 0.12), col, PV.hostile, 0.85)
            elseif r.key == "pet" then
                self:Box(x, y, w, h, PV.panel, col, 0.9)
                local p = math.max(1, math.floor(h * 0.15))
                self:Bar(x + p, y + p, w - 2 * p, h - 2 * p, PV.hp, 0.85)
            elseif r.key == "focus" then
                self:Box(x, y, w, h, PV.panel, col, 0.9)
                local p = math.max(1, math.floor(h * 0.15))
                self:Bar(x + p, y + p, w - 2 * p, h - 2 * p, PV.hostile, 0.74)
            elseif r.key == "combat" then
                self:Box(x, y, w, h, PV.panel, col, 0.7)
                if self.detail and h >= 9 then self:Label(x + 4, y + h / 2 - 4, "0:42", { 0.9, 0.92, 0.95, 0.85 }, 8) end
            end
        end
    end
    return cv
end

-- Kachelraster aus Layout-Vorlagen. o = { cols, onClick(def), isSelected(def), isActive(def), onDelete(def) }
local function LayoutGrid(parent, o)
    local g = CreateFrame("Frame", nil, parent)
    g.tiles, g.defs = {}, {}
    local cols = o.cols or 3
    function g:SetDefs(list) self.defs = list or {} end
    local function tile(i)
        local t = g.tiles[i]
        if t then return t end
        t = CreateFrame("Button", nil, g)
        t.surface = K.Surface(t, 10, P.raised, P.stroke, "BACKGROUND", 1)
        t.preview = Preview(t, false)
        t.preview:SetPoint("TOPLEFT", 8, -8)
        t.title = K.Text(t, "bold", 12, P.text)
        t.title:SetPoint("TOPLEFT", t.preview, "BOTTOMLEFT", 2, -10)
        t.pill = K.Pill(t, L["Aktiv"], P.success)
        t.pill:SetPoint("TOPRIGHT", t.preview, "BOTTOMRIGHT", 0, -8)
        t.del = K.IconButton(t, "close", 24, 12)
        t.del:SetPoint("TOPRIGHT", -12, -12)
        t.del:SetFrameLevel(t:GetFrameLevel() + 6)
        t.del:SetScript("OnClick", function(self)
            if self.armed then
                self.armed = nil
                if o.onDelete then o.onDelete(t.def) end
            else
                self.armed = true
                self.color = P.danger
                self.icon:SetVertexColor(rgba(P.danger))
                C_Timer.After(3, function()
                    self.armed = nil
                    self.color = nil
                    self.icon:SetVertexColor(rgba(P.dim))
                end)
            end
        end)
        K.Tip(t.del, L["Eigenes Layout löschen"], L["Zum Löschen zweimal klicken."])
        function t:Paint()
            local sel = o.isSelected and o.isSelected(self.def)
            if sel then
                self.surface:SetStroke(K.Accent())
                self.surface:SetFill(rgba(P.hover))
            else
                self.surface:SetStroke(rgba(self.hover and P.dim or P.stroke))
                self.surface:SetFill(rgba(self.hover and P.hover or P.raised))
            end
        end
        t:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
        t:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
        t:SetScript("OnClick", function(self) if o.onClick then o.onClick(self.def) end end)
        K.Register(t)
        g.tiles[i] = t
        return t
    end
    function g:OnWidth(w)
        if not w or w <= 0 then return end
        local gap = 12
        local tw = math.floor((w - (cols - 1) * gap) / cols)
        local pw = tw - 16
        local ph = math.floor(pw * 9 / 16)
        local th = ph + 16 + 28
        for i, def in ipairs(self.defs) do
            local t = tile(i)
            t.def = def
            t:SetSize(tw, th)
            t.preview:SetSize(pw, ph)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", self, "TOPLEFT", ((i - 1) % cols) * (tw + gap), -math.floor((i - 1) / cols) * (th + gap))
            t.title:SetText(defName(def))
            t.title:SetWidth(pw - 56)
            t.pill:SetShown(o.isActive and o.isActive(def) or false)
            t.del:SetShown(def.custom and o.onDelete ~= nil or false)
            t.preview:Draw(def)
            t:Paint()
            t:Show()
        end
        for i = #self.defs + 1, #self.tiles do self.tiles[i]:Hide() end
        local rows = math.ceil(#self.defs / cols)
        self:SetHeight(math.max(1, rows * th + math.max(0, rows - 1) * gap))
    end
    function g:Refresh() self:OnWidth(self:GetWidth()) end
    return g
end

-- Große Vorschau mit Details, Legende und Knöpfen
local function LayoutHero(parent, getDef, onApply, onUndo)
    local f = CreateFrame("Frame", nil, parent)
    f.preview = Preview(f, true)
    f.preview:SetPoint("TOPLEFT")
    f.title = K.Text(f, "bold", 18, P.text)
    f.pill = K.Pill(f, L["Aktiv"], P.success)
    f.pill:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
    f.desc = K.Text(f, "text", 12, P.dim)
    f.desc:SetWordWrap(true)
    f.desc:SetJustifyV("TOP")
    f.legend = {}
    for i, it in ipairs(LEGEND) do
        local dot = f:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(K.MEDIA .. "circle16")
        dot:SetSize(8, 8)
        local t = K.Text(f, "text", 11, P.dim)
        t:SetText(it[2])
        f.legend[i] = { dot = dot, text = t, kind = it[1] }
    end
    f.apply = K.Button(f, L["Übernehmen"], nil, "primary"):Fit(120)
    f.apply:SetScript("OnClick", function() onApply(getDef()) end)
    f.undo = K.Button(f, L["Zurück"], nil, "ghost"):Fit(80)
    f.undo:SetScript("OnClick", onUndo)
    K.Tip(f.undo, L["Zurück zum vorherigen Layout"])
    function f:OnWidth(w)
        if not w or w <= 0 then return end
        local pw = math.floor(w * 0.6)
        local ph = math.floor(pw * 9 / 16)
        self.preview:SetSize(pw, ph)
        local dx = pw + 22
        local dw = w - dx
        self.title:ClearAllPoints()
        self.title:SetPoint("TOPLEFT", self, "TOPLEFT", dx, -2)
        self.title:SetWidth(math.min(dw - 60, self.title:GetStringWidth() + 2))
        self.desc:ClearAllPoints()
        self.desc:SetPoint("TOPLEFT", self, "TOPLEFT", dx, -32)
        self.desc:SetWidth(dw)
        local y = 32 + math.ceil(self.desc:GetStringHeight()) + 14
        local colW = math.floor(dw / 2)
        for i, it in ipairs(self.legend) do
            local cx = dx + ((i - 1) % 2) * colW
            local cy = y + math.floor((i - 1) / 2) * 18
            it.dot:ClearAllPoints()
            it.dot:SetPoint("TOPLEFT", self, "TOPLEFT", cx, -cy - 4)
            it.text:ClearAllPoints()
            it.text:SetPoint("TOPLEFT", self, "TOPLEFT", cx + 14, -cy)
            it.text:SetWidth(colW - 16)
        end
        y = y + math.ceil(#self.legend / 2) * 18 + 16
        local h = math.max(ph, y + 30)
        self.apply:ClearAllPoints()
        self.apply:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", dx, 0)
        self.undo:ClearAllPoints()
        self.undo:SetPoint("LEFT", self.apply, "RIGHT", 8, 0)
        self:SetHeight(h)
        self.preview:ClearAllPoints()
        self.preview:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -math.floor((h - ph) / 2))
        self.preview:Draw(getDef())
    end
    function f:Refresh()
        local def = getDef()
        local LY = ns.Layouts
        if not def then return end
        self.title:SetText(defName(def))
        self.desc:SetText(def.custom and L["Eigenes Layout – gespeichert für alle Charaktere des Kontos."] or L[def.desc or ""])
        local active = ns.db.layoutName == def.id or (not ns.db.layoutName and def.id == "standard")
        self.pill:SetShown(active)
        self.apply:SetLabel(active and L["Ist aktiv"] or L["Übernehmen"])
        self.apply:Fit(120)
        self.apply:SetEnabled(not active)
        self.undo:SetEnabled(LY and LY:CanUndo() or false)
        for _, it in ipairs(self.legend) do
            local c = kindColor(it.kind)
            it.dot:SetVertexColor(c[1], c[2], c[3], 1)
        end
        self:OnWidth(self:GetWidth())
    end
    return f
end

local function isActiveLayout(def)
    return ns.db.layoutName == def.id or (not ns.db.layoutName and def.id == "standard")
end

local function buildLayouts(page)
    local LY = ns.Layouts
    if not LY then return end
    local state = { selected = ns.db.layoutName or "standard" }
    local function selDef() return LY:Find(state.selected) or LY.PRESETS[1] end
    local function select(def) state.selected = def.id; page:Refresh() end
    local function apply(def)
        if def and LY:Apply(def, def.id) then
            ns:Print(L["Layout „%s“ übernommen."], defName(def))
        end
        page:Refresh()
    end

    page:Add(Heading(page, ""))
    page:Add(LayoutHero(page, selDef, apply, function()
        if LY:Undo() then
            ns:Print(L["Vorheriges Layout wiederhergestellt."])
            state.selected = ns.db.layoutName or "standard"
        end
        page:Refresh()
    end))

    page:Add(Heading(page, L["Vorlagen"]))
    local presets = LayoutGrid(page, {
        cols = 3, onClick = select, isActive = isActiveLayout,
        isSelected = function(def) return def.id == state.selected end,
    })
    presets:SetDefs(LY.PRESETS)
    page:Add(presets)

    page:Add(Heading(page, L["Eigene Layouts"]))
    local customs = LayoutGrid(page, {
        cols = 3, onClick = select, isActive = isActiveLayout,
        isSelected = function(def) return def.id == state.selected end,
        onDelete = function(def)
            LY:DeleteCustom(def.label)
            if state.selected == def.id then state.selected = ns.db.layoutName or "standard" end
            page:Refresh()
        end,
    })
    function customs:Refresh()
        self:SetDefs(LY:Customs())
        self:SetShown(#self.defs > 0)
        self:OnWidth(self:GetWidth())
    end
    page:Add(customs)
    local empty = Para(page, L["Noch keine eigenen Layouts. Rahmen mit /zyui unlock zurechtrücken und hier speichern."], P.dim)
    local baseEmpty = empty.Refresh
    function empty:Refresh()
        self:SetShown(#LY:Customs() == 0)
        baseEmpty(self)
    end
    page:Add(empty)
    local row = CreateFrame("Frame", nil, page)
    row:SetHeight(30)
    local name = Edit(row, 220, 30, false, L["Name des Layouts"])
    name:SetPoint("LEFT")
    local save = K.Button(row, L["Aktuelle Anordnung speichern"], nil, "primary"):Fit(150)
    save:SetPoint("RIGHT")
    local function doSave()
        local txt = name.edit:GetText()
        if LY:SaveCustom(txt) then
            ns:Print(L["Layout „%s“ gespeichert."], txt)
            name.edit:SetText("")
            name.edit:ClearFocus()
            state.selected = "custom:" .. txt:gsub("^%s+", ""):gsub("%s+$", "")
            page:Refresh()
        else
            ns:Print(L["Bitte einen Namen eingeben."])
        end
    end
    save:SetScript("OnClick", doSave)
    name.edit:SetScript("OnEnterPressed", doSave)
    function row:OnWidth(w) name:SetWidth(math.max(120, w - save:GetWidth() - 12)) end
    page:Add(row)
    page:Add(Para(page, L["Speichert die jetzige Anordnung (nach dem Verschieben mit /zyui unlock) unter einem Namen – für alle Charaktere des Kontos."], P.faint))

    page:EndSection()
    page:Add(Note(page, L["Ein Layout legt fest, wo Eigen-, Ziel-, Fokus-, Boss-, Gruppen- und Schlachtzugsrahmen sitzen und wie groß sie sind, dazu Porträt, Plaketten- und Knopf-Stil. Klick-Zauber, Chat, Taschen und Farben bleiben, wie sie sind. Aktionsleisten ordnet Blizzards Bearbeitungsmodus."]), 28)
end

---------------------------------------------------------------------------
-- Seite bauen
---------------------------------------------------------------------------

local BUILDERS = {
    profiles = buildProfiles, info = buildInfo, clicks = buildClicks, news = buildNews,
    chattabs = buildChatTabs, bagsort = buildBagSort, layouts = buildLayouts,
}

local function buildPage(def)
    local page = NewPage(Config.frame.scroll)
    page.batch = true
    local custom = def.custom and BUILDERS[def.custom]
    if custom then
        custom(page)
    else
        resolveDepends(def.items)
        for _, spec in ipairs(def.items) do
            local w = widgetFor(page, spec)
            if w then
                spec.widget = w
                page:Add(w)
                if spec.dependsOn then
                    local base = w.Refresh
                    function w:Refresh()
                        if base then base(self) end
                        applyDepends(self, spec)
                    end
                    applyDepends(w, spec)
                end
            end
        end
    end
    page.batch = false
    page:Relayout()
    return page
end

function Config:ResetPage(def)
    local needReload = false
    for _, spec in ipairs(def.items or {}) do
        if spec.key then
            local v = defaultValue(spec)
            if spec.set then spec.set(v) else ns.SetPath(ns.db, spec.key, v) end
            if spec.reload then needReload = true end
        end
    end
    ns:SetAccent()
    if needReload then self:NeedReload() end
    ns:ApplyScale()
    ns:ApplySettings()
    local page = self.frame and self.frame.pages[def.key]
    if page then page:Refresh() end
end

---------------------------------------------------------------------------
-- Suche über alle Optionen: Treffer erscheinen als echte Bedienelemente (gleich dort ändern),
-- darüber Seite › Abschnitt zum Hinspringen. Mehrere Wörter = alle müssen passen. Durchsucht
-- Beschriftung, Beschreibung, Seite, Abschnitt und die Auswahlmöglichkeiten.
---------------------------------------------------------------------------

local MAX_HITS = 12

local function searchText(def, section, spec)
    local parts = { spec.label or "", spec.tip or "", def.label, section or "", spec.key or "" }
    for _, o in ipairs(spec.options or {}) do parts[#parts + 1] = tostring(o[2]) end
    return table.concat(parts, " "):lower()
end

-- Überschrift eines Treffers: klickbar → zur Seite
local function HitHeading(parent)
    local h = CreateFrame("Button", nil, parent)
    h.isHeading = true
    h:SetHeight(18)
    h.text = K.Text(h, "bold", 12, P.dim)
    h.text:SetPoint("BOTTOMLEFT")
    h.arrow = K.Text(h, "text", 11)
    h.arrow:SetPoint("LEFT", h.text, "RIGHT", 10, 0)
    h.arrow:SetText(L["zur Seite"] .. "  ›")
    h.arrow:Hide()
    h:SetScript("OnEnter", function(self)
        self.text:SetTextColor(rgba(P.text))
        self.arrow:SetTextColor(K.Accent())
        self.arrow:Show()
    end)
    h:SetScript("OnLeave", function(self) self.text:SetTextColor(rgba(P.dim)); self.arrow:Hide() end)
    h:SetScript("OnClick", function(self) Config:JumpTo(self.pageIndex, self.spec) end)
    return h
end

local function buildSearch(f, side)
    local box = Edit(side, NAV - 36, 34, false, L["Suchen"])
    box:SetPoint("TOPLEFT", 18, -76)
    local e = box.edit
    e:ClearAllPoints()
    e:SetPoint("TOPLEFT", 34, 0)
    e:SetPoint("BOTTOMRIGHT", -54, 0)
    local icon = K.Icon(box, "search", 16, P.faint)
    icon:SetPoint("LEFT", 11, 0)
    local kbd = K.Text(box, "mono", 10, P.faint)
    kbd:SetPoint("RIGHT", -11, 0)
    kbd:SetText(L["Strg F"])
    local clear = K.IconButton(box, "close", 22, 12)
    clear:SetPoint("RIGHT", -6, 0)
    clear:SetScript("OnClick", function() e:SetText(""); e:ClearFocus() end)
    clear:Hide()

    local results = NewPage(f.scroll)
    results.captions = {}

    local function run(query)
        local terms = {}
        for t in query:lower():gmatch("%S+") do terms[#terms + 1] = t end
        results:Clear()
        results.batch = true
        local n = 0
        for pi, def in ipairs(PAGES) do
            local section
            for _, spec in ipairs(def.items or {}) do
                if spec.type == "header" then
                    section = spec.text
                elseif spec.type == "check" or spec.type == "slider" or spec.type == "choice" then
                    local hay = searchText(def, section, spec)
                    local ok = true
                    for _, t in ipairs(terms) do
                        if not hay:find(t, 1, true) then ok = false break end
                    end
                    if ok then
                        n = n + 1
                        if n <= MAX_HITS then
                            local c = results.captions[n] or HitHeading(results)
                            results.captions[n] = c
                            c.pageIndex, c.spec = pi, spec
                            c.text:SetText(def.label .. (section and ("  ›  " .. section) or ""))
                            results:Add(c)
                            if not spec.searchWidget then spec.searchWidget = widgetFor(results, spec) end
                            results:Add(spec.searchWidget)
                        end
                    end
                end
            end
        end
        results.batch = false
        if n == 0 then
            Config:SetHeader(string.format(L["Nichts gefunden für „%s“"], query), L["Andere Begriffe probieren – z. B. Farbe, Breite, Porträt, Zauberleiste."])
        elseif n > MAX_HITS then
            Config:SetHeader(string.format(L["%d Treffer für „%s“ – die ersten %d"], n, query, MAX_HITS), L["Direkt hier ändern – oder auf die Zeile darüber klicken, um zur Seite zu springen."])
        else
            Config:SetHeader(string.format(L["%d Treffer für „%s“"], n, query), L["Direkt hier ändern – oder auf die Zeile darüber klicken, um zur Seite zu springen."])
        end
        f.reset:Hide()
        Config:ShowCustomPage(results)
        results:Refresh()
    end
    e:HookScript("OnTextChanged", function(self)
        local q = self:GetText()
        clear:SetShown(q ~= "")
        kbd:SetShown(q == "")
        if #q >= 2 then run(q) elseif f.current == results then Config:ShowPage(f.lastPage or 1) end
    end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then self:SetText("") else self:ClearFocus() end
    end)

    -- Strg+F im Fenster: Suche fokussieren (andere Tasten gehen normal an das Spiel weiter)
    f:EnableKeyboard(true)
    if f.SetPropagateKeyboardInput then f:SetPropagateKeyboardInput(true) end
    f:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then return end
        local hit = key == "F" and IsControlKeyDown()
        self:SetPropagateKeyboardInput(not hit)
        if hit then
            e:SetFocus()
            C_Timer.After(0, function()
                if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            end)
        end
    end)

    f.search = box
    f.results = results
end

-- Fenster öffnen und gleich suchen (/zyui <Begriff>)
function Config:Search(text)
    local f = self:Build()
    self:Open()
    f.search.edit:SetText(text or "")
    if (text or "") == "" then f.search.edit:SetFocus() end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------

-- Gruppen der Seitenleiste (Seiten-Schlüssel); was fehlt, landet in der letzten Gruppe
local NAV_GROUPS = {
    { label = "Start", keys = { "general", "layouts", "profiles" } },
    { label = "Rahmen", keys = { "player", "target", "auras", "group", "raid", "boss", "nameplates", "clicks" } },
    { label = "Kampf & Leisten", keys = { "combat", "bars" } },
    { label = "Oberfläche", keys = { "windows", "bagsort", "mapchat", "tooltips", "infobar", "dialogue" } },
    { label = "Chat", keys = { "chat", "chattabs" } },
    { label = "System", keys = { "comfort", "modules", "news", "info" } },
}

-- Seitenleisten-Fläche: links rund (Fensterecke), rechts gerade mit Trennlinie
local function sidePanel(parent, width)
    local side = CreateFrame("Frame", nil, parent)
    side:SetPoint("TOPLEFT")
    side:SetPoint("BOTTOMLEFT")
    side:SetWidth(width)
    K.Round(side, 13, P.side, "BACKGROUND", -4, 1)
    local patch = side:CreateTexture(nil, "BACKGROUND", nil, -4)
    patch:SetColorTexture(rgba(P.side))
    patch:SetPoint("TOPLEFT", side, "TOPRIGHT", -16, -1)
    patch:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", 0, 1)
    local div = K.Line(side, P.stroke, "BORDER")
    div:SetWidth(1)
    div:SetPoint("TOPRIGHT", 0, -1)
    div:SetPoint("BOTTOMRIGHT", 0, 1)
    return side
end

local function brand(side, sub)
    local logo = K.Logo(side, 32)
    logo:SetPoint("TOPLEFT", 20, -22)
    local name = K.Text(side, "bold", 15, P.text)
    name:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -1)
    name:SetText("ZyborcUI")
    local v = K.Text(side, "mono", 10, P.faint)
    v:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
    v:SetText(sub)
    return logo
end

local function navButton(parent, text)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(32)
    b.hl = K.Round(b, 8, nil, "BACKGROUND", 1)
    b.bar = CreateFrame("Frame", nil, b)
    b.bar:SetSize(3, 14)
    b.bar:SetPoint("LEFT", 1, 0)
    b.bar.r = K.Round(b.bar, 1, nil, "ARTWORK", 2)
    b.text = K.Text(b, "text", 13, P.dim)
    b.text:SetPoint("LEFT", 14, 0)
    b.text:SetPoint("RIGHT", -8, 0)
    b.text:SetText(text)
    function b:Paint()
        if self.active then
            self.hl:SetColor(K.Accent(0.13))
            self.hl:Show()
            self.text:SetTextColor(K.Accent())
            self.text:SetFont(T.font.bold, 13, "")
            self.bar.r:SetColor(K.Accent())
            self.bar:Show()
        else
            self.hl:SetColor(P.hover[1], P.hover[2], P.hover[3], 0.8)
            self.hl:SetShown(self.hover and true or false)
            self.text:SetTextColor(rgba(self.hover and P.text or P.dim))
            self.text:SetFont(T.font.text, 13, "")
            self.bar:Hide()
        end
    end
    b:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    b:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    K.Register(b)
    b:Paint()
    return b
end

function Config:SetHeader(title, desc, showReset)
    local f = self.frame
    f.title:SetText(title or "")
    f.desc:SetText(desc or "")
    f.reset:SetShown(showReset and true or false)
    self:LayoutMain()
end

function Config:LayoutMain()
    local f = self.frame
    if not f then return end
    local y = 28 + 28 + 6 + math.ceil(f.desc:GetStringHeight()) + 22
    f.banner:ClearAllPoints()
    if f.banner:IsShown() then
        f.banner:SetPoint("TOPLEFT", f.main, "TOPLEFT", 36, -y)
        y = y + f.banner:GetHeight() + 16
    end
    f.headerLine:ClearAllPoints()
    f.headerLine:SetPoint("TOPLEFT", f.main, "TOPLEFT", 36, -(y - 12))
    f.headerLine:SetPoint("RIGHT", f.main, "RIGHT", -36, 0)
    f.scroll:ClearAllPoints()
    f.scroll:SetPoint("TOPLEFT", f.main, "TOPLEFT", 36, -y)
    f.scroll:SetPoint("BOTTOMRIGHT", f.main, "BOTTOMRIGHT", -36, 14)
    f.scroll:UpdateBar()
end

function Config:Build()
    if self.frame then return self.frame end
    buildPages()
    local f = K.Window("ZyborcUIConfig", WIDTH, HEIGHT)
    self.frame = f

    -- Seitenleiste
    local side = sidePanel(f, NAV)
    f:DragBy(side)
    f.side = side
    brand(side, ns.VERSION ~= "" and ("v" .. ns.VERSION) or "")

    -- Inhalt
    local main = CreateFrame("Frame", nil, f)
    main:SetPoint("TOPLEFT", side, "TOPRIGHT", 0, 0)
    main:SetPoint("BOTTOMRIGHT")
    f.main = main
    local hdr = CreateFrame("Frame", nil, main)
    hdr:SetPoint("TOPLEFT", 36, -28)
    hdr:SetPoint("RIGHT", main, "RIGHT", -190, 0)   -- frei lassen: "Zurücksetzen" und Schließen
    hdr:SetHeight(60)
    f:DragBy(hdr)
    f.title = K.Text(main, "bold", 22, P.text)
    f.title:SetPoint("TOPLEFT", 36, -28)
    f.title:SetPoint("RIGHT", main, "RIGHT", -200, 0)
    f.desc = K.Text(main, "text", 12, P.dim)
    f.desc:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -6)
    f.desc:SetWidth(CONTENT_W - 150)
    f.desc:SetWordWrap(true)
    f.desc:SetJustifyV("TOP")
    f.reset = K.ConfirmButton(main, L["Zurücksetzen"], nil, function()
        local def = PAGES[f.lastPage or 1]
        if def then Config:ResetPage(def) end
    end, "ghost")
    f.reset:Fit(110)
    f.reset:SetPoint("TOPRIGHT", main, "TOPRIGHT", -56, -26)
    K.Tip(f.reset, L["Seite zurücksetzen"], L["Alle Optionen dieser Seite auf den Standard."])
    f.headerLine = K.Line(main, P.stroke, "BORDER")
    f.headerLine:SetHeight(1)

    -- Hinweis "neu laden"
    local banner = CreateFrame("Frame", nil, main)
    banner:SetSize(CONTENT_W, 46)
    banner.bg = K.Round(banner, 10, nil, "BACKGROUND", 1)
    banner.icon = K.Icon(banner, "info", 18)
    banner.icon:SetPoint("LEFT", 14, 0)
    banner.text = K.Text(banner, "text", 12, P.text)
    banner.text:SetPoint("LEFT", banner.icon, "RIGHT", 10, 0)
    banner.text:SetText(L["Einige Änderungen wirken erst nach dem Neuladen."])
    banner.btn = K.Button(banner, L["Jetzt neu laden"], nil, "primary", 30):Fit(120)
    banner.btn:SetPoint("RIGHT", -8, 0)
    banner.btn:SetScript("OnClick", function() ReloadUI() end)
    function banner:Paint()
        self.bg:SetColor(K.Accent(0.12))
        self.icon:SetVertexColor(K.Accent())
    end
    K.Register(banner)
    banner:Paint()
    banner:Hide()
    f.banner = banner

    f.scroll = K.Scroll(main, 56)
    f.scroll:SetSize(CONTENT_W, 400)

    buildSearch(f, side)

    -- Navigation
    local nav = K.Scroll(side, 40)
    nav:SetPoint("TOPLEFT", 14, -124)
    nav:SetPoint("BOTTOMRIGHT", -16, 82)
    local inner = CreateFrame("Frame", nil, nav)
    inner:SetSize(NAV - 30, 10)
    nav:SetScrollChild(inner)
    f.nav = nav
    f.pages, f.navButtons = {}, {}
    local groupOf = {}
    for gi, g in ipairs(NAV_GROUPS) do
        for _, key in ipairs(g.keys) do groupOf[key] = gi end
    end
    local y = 2
    for gi, g in ipairs(NAV_GROUPS) do
        local head = K.Text(inner, "bold", 10, P.faint)
        head:SetPoint("TOPLEFT", inner, "TOPLEFT", 14, -(y + (gi > 1 and 14 or 0)))
        head:SetText(K.Upper(L[g.label]))
        y = y + (gi > 1 and 14 or 0) + 20
        for i, def in ipairs(PAGES) do
            if (groupOf[def.key] or #NAV_GROUPS) == gi then
                local b = navButton(inner, def.label)
                b:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, -y)
                b:SetPoint("RIGHT", inner, "RIGHT", 0, 0)
                b:SetScript("OnClick", function()
                    f.search.edit:SetText("")
                    Config:ShowPage(i)
                end)
                b.pageIndex = i
                f.navButtons[i] = b
                y = y + 33
            end
        end
    end
    inner:SetHeight(y + 6)
    nav:UpdateBar()

    -- Profil-Chip unten
    local chip = CreateFrame("Button", nil, side)
    chip:SetPoint("BOTTOMLEFT", 14, 16)
    chip:SetPoint("BOTTOMRIGHT", -14, 16)
    chip:SetHeight(52)
    chip.surface = K.Surface(chip, 10, P.card, P.stroke, "BACKGROUND", 1)
    chip.icon = chip:CreateTexture(nil, "ARTWORK")
    chip.icon:SetSize(30, 30)
    chip.icon:SetPoint("LEFT", 11, 0)
    K.SetClassIcon(chip.icon)
    chip.name = K.Text(chip, "bold", 12, P.text)
    chip.name:SetPoint("TOPLEFT", chip.icon, "TOPRIGHT", 10, -1)
    chip.name:SetPoint("RIGHT", -30, 0)
    chip.sub = K.Text(chip, "text", 10, P.faint)
    chip.sub:SetPoint("BOTTOMLEFT", chip.icon, "BOTTOMRIGHT", 10, 1)
    chip.sub:SetPoint("RIGHT", -30, 0)
    chip.chev = K.Icon(chip, "chevron", 16, P.faint)
    chip.chev:SetPoint("RIGHT", -10, 0)
    chip.chev:SetRotation(math.pi / 2)
    chip:SetScript("OnEnter", function(self) self.surface:SetStroke(rgba(P.strokeHi)); self.chev:SetVertexColor(rgba(P.text)) end)
    chip:SetScript("OnLeave", function(self) self.surface:SetStroke(rgba(P.stroke)); self.chev:SetVertexColor(rgba(P.faint)) end)
    chip:SetScript("OnClick", function() f.search.edit:SetText(""); Config:ShowPageKey("profiles") end)
    K.Tip(chip, L["Profile"], L["Profile wechseln, anlegen, teilen."])
    function chip:Refresh()
        self.name:SetText(tostring(ns.profileName))
        self.sub:SetText(L["Profil"] .. " · " .. (UnitName("player") or ""))
    end
    f.profileChip = chip

    f:SetScript("OnHide", function() K.CloseMenu() end)
    self:ShowPage(1)
    return f
end

local function setNav(f, active)
    for i, b in pairs(f.navButtons) do
        b.active = i == active
        b:Paint()
    end
end

-- Eine fertige Seite (z. B. Suchergebnisse) zeigen
function Config:ShowCustomPage(page)
    local f = self.frame
    if f.current and f.current ~= page then f.current:Hide() end
    f.current = page
    f.scroll:SetScrollChild(page)
    page:Show()
    f.scroll:ScrollTo(0)
    if page == f.results then setNav(f, nil) end
end

function Config:ShowPage(i)
    local f = self.frame
    local def = PAGES[i]
    if not def then return end
    if not f.pages[def.key] then f.pages[def.key] = buildPage(def) end
    f.lastPage = i
    setNav(f, i)
    self:SetHeader(def.label, def.desc, def.items ~= nil)
    self:ShowCustomPage(f.pages[def.key])
    f.pages[def.key]:Refresh()
    f.scroll:UpdateBar()
    f.profileChip:Refresh()
    -- Navigationspunkt sichtbar halten
    local b = f.navButtons[i]
    if b and b:GetTop() and f.nav:GetTop() then
        local off = f.nav:GetTop() - b:GetTop() + f.nav:GetVerticalScroll()
        if off < f.nav:GetVerticalScroll() or off + 32 > f.nav:GetVerticalScroll() + f.nav:GetHeight() then
            f.nav:ScrollTo(off - 40)
        end
    end
end

function Config:ShowPageKey(key)
    local f = self:Build()
    f:Show()
    for i, def in ipairs(PAGES) do
        if def.key == key then self:ShowPage(i) return end
    end
end

-- Aus der Suche: Seite öffnen, zur Option scrollen, kurz aufleuchten lassen
function Config:JumpTo(pageIndex, spec)
    local f = self.frame
    f.search.edit:SetText("")
    self:ShowPage(pageIndex)
    local w = spec.widget
    if not w then return end
    local page = f.current
    local off = (page:GetTop() and w:GetTop()) and (page:GetTop() - w:GetTop()) or (w.pageY or 0)
    f.scroll:ScrollTo(off - 60)
    if not w.flash then
        w.flash = K.Round(w, 8, nil, "BACKGROUND", -2, { -10, 2 })
    end
    w.flash:SetColor(K.Accent(0.16))
    w.flash:Show()
    C_Timer.After(1.4, function() w.flash:Hide() end)
end

-- Nach Profilwechsel/Import: alles neu anzeigen
function Config:Refresh()
    local f = self.frame
    if not f then return end
    for _, page in pairs(f.pages) do
        if page.Refresh and page:IsShown() then page:Refresh() end
    end
    if f.profileChip then f.profileChip:Refresh() end
end

function Config:OnAccentChanged()
    K.Repaint()
    local f = self.frame
    if f and f.current and f.current.Refresh then f.current:Refresh() end
    if self.setup and self.setup:IsShown() and self.setup.Paint then self.setup:Paint() end
end

function Config:NeedReload()
    local f = self.frame
    if not f or f.banner:IsShown() then return end
    f.banner:Show()
    self:LayoutMain()
end

function Config:Open()
    local f = self:Build()
    f:Show()
    if f.current and f.current.Refresh then f.current:Refresh() end
    if f.profileChip then f.profileChip:Refresh() end
end

function Config:Toggle()
    local f = self:Build()
    if f:IsShown() then f:Hide() else self:Open() end
end

---------------------------------------------------------------------------
-- Einrichtungs-Assistent: Schritte links, Inhalt rechts, große Auswahlkacheln
---------------------------------------------------------------------------

local SW, SH, SNAV = 860, 580, 244
local MW = SW - SNAV - 80

-- Auswahlkachel (Rand in Akzentfarbe, wenn gewählt)
local function SelectTile(parent, w, h, isSelected, onClick)
    local t = CreateFrame("Button", nil, parent)
    t:SetSize(w, h)
    t.surface = K.Surface(t, 12, P.raised, P.stroke, "BACKGROUND", 1)
    t.check = CreateFrame("Frame", nil, t)
    t.check:SetSize(20, 20)
    t.check:SetPoint("TOPRIGHT", -8, -8)
    t.check.bg = K.Round(t.check, 10, nil, "ARTWORK", 4)
    t.check.icon = K.Icon(t.check, "check", 16, P.onAccent, "OVERLAY")
    t.check.icon:SetPoint("CENTER")
    t.check:SetFrameLevel(t:GetFrameLevel() + 8)
    function t:Paint()
        local sel = isSelected(self)
        self.check:SetShown(sel and true or false)
        if sel then
            self.check.bg:SetColor(K.Accent())
            self.surface:SetStroke(K.Accent())
            self.surface:SetFill(rgba(P.hover))
        else
            self.surface:SetStroke(rgba(self.hover and P.dim or P.stroke))
            self.surface:SetFill(rgba(self.hover and P.hover or P.raised))
        end
    end
    t:SetScript("OnEnter", function(self) self.hover = true; self:Paint() end)
    t:SetScript("OnLeave", function(self) self.hover = false; self:Paint() end)
    t:SetScript("OnClick", function(self) onClick(self); if parent.Repaint then parent:Repaint() end end)
    K.Register(t)
    return t
end

-- Kacheln einer Reihe gleichmäßig verteilen
local function tileRow(holder, tiles, y, w, gap)
    local n = #tiles
    local tw = math.floor((w - (n - 1) * gap) / n)
    for i, t in ipairs(tiles) do
        t:SetWidth(tw)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", holder, "TOPLEFT", (i - 1) * (tw + gap), -y)
    end
    return tw
end

local function stepHolder(body)
    local h = CreateFrame("Frame", nil, body)
    h:SetAllPoints(body)
    h.tiles = {}
    function h:Repaint() for _, t in ipairs(self.tiles) do t:Paint() end end
    function h:Refresh() self:Repaint() end
    return h
end

local function cardPage(body, specs)
    local page = NewPage(body, MW)
    page.batch = true
    page:Add(Heading(page, ""))
    for _, spec in ipairs(specs) do
        local w = widgetFor(page, spec)
        if w then page:Add(w) end
    end
    page.batch = false
    page:SetPoint("TOPLEFT")
    page:Relayout()
    return page
end

local SETUP_STEPS = {
    {
        nav = L["Willkommen"], title = L["Willkommen bei ZyborcUI"],
        sub = L["Ein einheitlicher, ruhiger Look für WoW Forever. In ein paar Schritten ist das Wichtigste eingerichtet – alles lässt sich später unter /zyui ändern."],
        build = function(body)
            local h = stepHolder(body)
            local feats = {
                { "Interface\\Icons\\Spell_Holy_PowerWordShield", L["Rahmen"], L["Eigen-, Ziel-, Gruppen-, Schlachtzugs- und Boss-Rahmen mit Klick-Zauber und Auren."] },
                { "Interface\\Icons\\INV_Misc_Bag_08", L["Oberfläche"], L["Fenster, Taschen, Leisten, Tooltips, Minikarte und ein modernes Chatfenster."] },
                { "Interface\\Icons\\INV_Misc_PocketWatch_01", L["Komfort"], L["Layouts, Profile, Automatik beim Händler und Dialoge als Geschichte."] },
            }
            local tiles = {}
            for i, ft in ipairs(feats) do
                local t = CreateFrame("Frame", nil, h)
                t:SetHeight(176)
                t.surface = K.Surface(t, 12, P.raised, P.stroke, "BACKGROUND", 1)
                local ic = CreateFrame("Frame", nil, t)
                ic:SetSize(40, 40)
                ic:SetPoint("TOPLEFT", 16, -16)
                K.Round(ic, 10, P.hover, "BACKGROUND", 2)
                local tex = ic:CreateTexture(nil, "ARTWORK")
                tex:SetPoint("TOPLEFT", 6, -6)
                tex:SetPoint("BOTTOMRIGHT", -6, 6)
                tex:SetTexture(ft[1])
                tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                local title = K.Text(t, "bold", 14, P.text)
                title:SetPoint("TOPLEFT", ic, "BOTTOMLEFT", 0, -14)
                title:SetText(ft[2])
                local d = K.Text(t, "text", 12, P.dim)
                d:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
                d:SetPoint("RIGHT", t, "RIGHT", -16, 0)
                d:SetWordWrap(true)
                d:SetJustifyV("TOP")
                d:SetText(ft[3])
                tiles[i] = t
            end
            tileRow(h, tiles, 0, MW, 12)
            local note = K.Callout(h, L["Dauert etwa eine Minute. Jeder Schritt wirkt sofort – du siehst die Änderung gleich im Spiel."], true)
            note:SetPoint("TOPLEFT", 0, -196)
            note:SetWidth(MW)
            note:OnWidth(MW)
            return h
        end,
    },
    {
        nav = L["Layout"], title = L["Wähle ein Layout"],
        sub = L["Wo Eigen-, Ziel-, Gruppen- und Boss-Rahmen sitzen und wie groß sie sind. Klick übernimmt sofort, eigene Layouts später unter /zyui → Layouts."],
        build = function(body)
            local LY = ns.Layouts
            local h = stepHolder(body)
            local grid
            grid = LayoutGrid(h, {
                cols = 3,
                isSelected = isActiveLayout,
                isActive = function() return false end,
                onClick = function(def)
                    if LY and LY:Apply(def, def.id) then grid:Refresh() end
                end,
            })
            grid:SetDefs(LY and LY.PRESETS or {})
            grid:SetPoint("TOPLEFT")
            grid:SetWidth(MW)
            grid:OnWidth(MW)
            function h:Refresh() grid:Refresh() end
            return h
        end,
    },
    {
        nav = L["Aussehen"], title = L["Größe und Farbe"],
        sub = L["Wie groß die Rahmen sein sollen und welche Akzentfarbe Linien, Ränder und Hervorhebungen bekommen."],
        build = function(body)
            local h = stepHolder(body)
            local lab = K.Text(h, "bold", 13, P.text)
            lab:SetPoint("TOPLEFT", 0, 0)
            lab:SetText(L["Größe"])
            local sizes = { { 0.85, L["Klein"] }, { 1, L["Normal"] }, { 1.15, L["Groß"] }, { 1.3, L["Sehr groß"] } }
            local tiles = {}
            for i, o in ipairs(sizes) do
                local t = SelectTile(h, 120, 110, function() return math.abs((ns.db.scale or 1) - o[1]) < 0.01 end, function()
                    ns.db.scale = o[1]
                    ns:ApplyScale()
                end)
                local aa = K.Text(t, "bold", math.floor(15 * o[1] + 0.5), P.text)
                aa:SetPoint("CENTER", 0, 12)
                aa:SetText("Aa")
                local name = K.Text(t, "bold", 12, P.text)
                name:SetPoint("BOTTOM", 0, 26)
                name:SetText(o[2])
                local v = K.Text(t, "mono", 10, P.faint)
                v:SetPoint("BOTTOM", 0, 12)
                v:SetText(string.format("%.2f×", o[1]))
                tiles[i] = t
                h.tiles[#h.tiles + 1] = t
            end
            tileRow(h, tiles, 26, MW, 12)
            local lab2 = K.Text(h, "bold", 13, P.text)
            lab2:SetPoint("TOPLEFT", 0, -168)
            lab2:SetText(L["Akzentfarbe"])
            local opts = {}
            for _, o in ipairs({ { "gold", L["Gold"] }, { "blue", L["Blau"] }, { "violet", L["Violett"] }, { "green", L["Grün"] },
                { "red", L["Rot"] }, { "class", L["Klasse"] } }) do
                opts[#opts + 1] = { o[1], o[2], function() return swatchColor(o[1]) end }
            end
            local sw = K.Swatches(h, opts, function() return ns.db.accent end, function(v) ns:SetAccent(v) end)
            sw:SetGapColor(P.bg)
            sw:SetPoint("TOPLEFT", 0, -196)
            local hint = K.Text(h, "text", 12, P.dim)
            hint:SetPoint("TOPLEFT", 0, -244)
            hint:SetWidth(MW)
            hint:SetWordWrap(true)
            hint:SetText(L["Feiner einstellen kannst du beides später unter /zyui → Allgemein."])
            local base = h.Refresh
            function h:Refresh() base(self); sw:Refresh() end
            return h
        end,
    },
    {
        nav = L["Porträts"], title = L["Porträts"],
        sub = L["Was links im Eigen- und rechts im Zielrahmen zu sehen ist. Die Änderung siehst du sofort am Eigenrahmen."],
        build = function(body)
            local h = stepHolder(body)
            local function cur() return ns.db.frames.player.portrait end
            local function set(v)
                ns.db.frames.player.portrait = v
                ns.db.frames.target.portrait = v
                ns:ApplySettings()
            end
            local opts = {
                { "3d", L["3D-Kopf"], L["Animiertes Modell"] }, { "2d", L["Bild"], L["Klassisches Porträt"] },
                { "class", L["Klasse"], L["Klassensymbol"] }, { "off", L["Aus"], L["Mehr Platz für Balken"] },
            }
            local tiles = {}
            for i, o in ipairs(opts) do
                local t = SelectTile(h, 120, 196, function() return cur() == o[1] end, function() set(o[1]) end)
                local box = CreateFrame("Frame", nil, t)
                box:SetSize(76, 76)
                box:SetPoint("TOP", 0, -24)
                K.Round(box, 38, P.deep, "BACKGROUND", 2)
                if o[1] == "3d" then
                    local m = CreateFrame("PlayerModel", nil, box)
                    m:SetPoint("TOPLEFT", 6, -6)
                    m:SetPoint("BOTTOMRIGHT", -6, 6)
                    t.model = m
                elseif o[1] == "2d" then
                    local tex = box:CreateTexture(nil, "ARTWORK")
                    tex:SetPoint("TOPLEFT", 4, -4)
                    tex:SetPoint("BOTTOMRIGHT", -4, 4)
                    t.portrait = tex
                elseif o[1] == "class" then
                    local tex = box:CreateTexture(nil, "ARTWORK")
                    tex:SetPoint("TOPLEFT", 8, -8)
                    tex:SetPoint("BOTTOMRIGHT", -8, 8)
                    K.SetClassIcon(tex)
                else
                    local dash = K.Text(box, "bold", 22, P.faint)
                    dash:SetPoint("CENTER")
                    dash:SetText("–")
                end
                local name = K.Text(t, "bold", 13, P.text)
                name:SetPoint("TOP", box, "BOTTOM", 0, -18)
                name:SetText(o[2])
                local d = K.Text(t, "text", 11, P.dim)
                d:SetPoint("TOP", name, "BOTTOM", 0, -6)
                d:SetText(o[3])
                tiles[i] = t
                h.tiles[#h.tiles + 1] = t
            end
            tileRow(h, tiles, 0, MW, 12)
            local base = h.Refresh
            function h:Refresh()
                base(self)
                for _, t in ipairs(tiles) do
                    if t.model then
                        pcall(t.model.ClearModel, t.model)
                        pcall(t.model.SetUnit, t.model, "player")
                        pcall(t.model.SetPortraitZoom, t.model, 1)
                        pcall(t.model.SetCamDistanceScale, t.model, 1)
                    end
                    if t.portrait then pcall(SetPortraitTexture, t.portrait, "player") end
                end
            end
            return h
        end,
    },
    {
        nav = L["Rahmen"], title = L["Rahmen"],
        sub = L["Welche ZyborcUI-Rahmen du nutzen willst. Alles wirkt sofort und lässt sich jederzeit unter /zyui → Module umschalten."],
        build = function(body)
            local page
            page = cardPage(body, {
                check("hideBlizzard", L["Blizzard-Eigen-/Zielrahmen ausblenden"], L["Empfohlen. Wirkt sofort (im Kampf erst danach)."]),
                moduleCheck("group", L["Gruppenrahmen"], L["Du und bis zu vier Mitspieler, mit Klick-Zauber."]),
                moduleCheck("raid", L["Schlachtzugsrahmen"]),
                moduleCheck("boss", L["Fokus-, Boss- und Begleiter-Rahmen"]),
                check("pet.enabled", L["Begleiter-Rahmen"], L["Haustier oder Diener unter dem Eigenrahmen (Jäger, Hexer)."]),
                { type = "buttons", buttons = {
                    { label = L["Klick-Zauber für deine Klasse vorschlagen"], fn = function()
                        if ns.ClickCast then ns:Print(L["%d Klick-Zauber angelegt."], ns.ClickCast:Suggest()) end
                    end },
                } },
            })
            return page
        end,
    },
    {
        nav = L["Komfort"], title = L["Komfort"],
        sub = L["Kleinigkeiten, die den Alltag angenehmer machen. Weitere Schalter findest du unter /zyui → Komfort."],
        build = function(body)
            return cardPage(body, {
                check("skins.tooltips", L["Tooltips im ZyborcUI-Stil"]),
                check("chat.shortChannels", L["Kurze Kanalnamen"], L["[G] Gilde, [P] Gruppe, [R] Schlachtzug, [W] Flüstern."]),
                moduleCheck("infobar", L["Infoleiste"], L["Gold, Haltbarkeit, Taschen, Erfahrung pro Stunde, Freunde, Gilde, Leistung und Uhr."]),
                check("auto.sellJunk", L["Graue Gegenstände beim Händler verkaufen"]),
                check("auto.repair", L["Beim Händler automatisch reparieren"]),
            })
        end,
    },
    {
        nav = L["Taschen & Chat"], title = L["Taschen & Chat"],
        sub = L["Ordnung in Tasche und Bank, ein modernes Chatfenster und was ZyborcUI über deine anderen Charaktere weiß."],
        build = function(body)
            return cardPage(body, {
                check("bagsort.enabled", L["Taschen gruppieren"], L["Ordnet Blizzards eigene Taschenplätze in Abschnitte – Benutzen, Ziehen, Verkaufen und Tränke im Kampf funktionieren wie immer."]),
                check("bagsort.bank", L["Bank ebenfalls gruppieren"]),
                check("tooltip.altItems", L["Bestand deiner Charaktere"], L["Zeigt bei Gegenständen, wie viele deine anderen Charaktere in Taschen, Bank, Post oder angelegt haben. Bank und Post werden beim Öffnen gezählt."]),
                moduleCheck("chatwin", L["Modernes Chatfenster"], L["Kanäle als Leiste links, Nachrichten nach Absender mit Bild. Blizzards Chat bleibt unsichtbar im Hintergrund."]),
                check("chat.mention", L["Eigenen Namen hervorheben"], L["Nennt dich jemand in Gruppe, Gilde oder einem Kanal, steht dein Name in Akzentfarbe."]),
                note(function()
                    local list = ns:Conflicts()
                    if #list == 0 then return L["Kein Addon erkannt, das einen ZyborcUI-Bereich ersetzt."] end
                    local names = {}
                    for i, it in ipairs(list) do names[i] = it.addon .. " → " .. L[it.c.label] end
                    return L["Diese Addons übernehmen einen Bereich (ZyborcUI hält sich dort heraus):"] .. " " .. table.concat(names, ", ")
                end),
            })
        end,
    },
    {
        nav = L["Fertig"], title = L["Fast geschafft"],
        sub = L["Zum Schluss die Rahmen an ihren Platz ziehen – oder einfach so lassen."],
        build = function(body)
            local h = stepHolder(body)
            local ring = CreateFrame("Frame", nil, h)
            ring:SetSize(64, 64)
            ring:SetPoint("TOPLEFT", 0, -4)
            ring.bg = K.Round(ring, 32, nil, "ARTWORK", 0)
            ring.icon = K.Icon(ring, "check", 44, P.onAccent, "OVERLAY")
            ring.icon:SetPoint("CENTER")
            function ring:Paint() self.bg:SetColor(K.Accent()) end
            K.Register(ring)
            ring:Paint()
            local t = K.Text(h, "text", 13, P.text)
            t:SetPoint("TOPLEFT", ring, "TOPRIGHT", 20, -4)
            t:SetPoint("RIGHT", h, "RIGHT", 0, 0)
            t:SetWordWrap(true)
            t:SetJustifyV("TOP")
            t:SetText(L["„Verschieben“ entsperrt die Rahmen (grüne Flächen) – mit der Maus ziehen, Pfeiltasten für Feinarbeit. „Fixieren“ oder /zyui lock sperrt sie wieder."])
            local move = K.Button(h, L["Verschieben"], nil, "primary"):Fit(130)
            move:SetPoint("TOPLEFT", 84, -86)
            move:SetScript("OnClick", function()
                if InCombatLockdown() then return end
                ns.db.locked = false
                ns.LockChanged()
            end)
            local lock = K.Button(h, L["Fixieren"], nil, "secondary"):Fit(110)
            lock:SetPoint("LEFT", move, "RIGHT", 8, 0)
            lock:SetScript("OnClick", function()
                if InCombatLockdown() then return end
                ns.db.locked = true
                ns.LockChanged()
            end)
            local note = K.Callout(h, L["Alle Einstellungen findest du jederzeit mit /zyui – mit Suche (Strg+F), Layouts und Profilen. Diese Einrichtung startet erneut mit /zyui setup."])
            note:SetPoint("TOPLEFT", 0, -150)
            note:SetWidth(MW)
            note:OnWidth(MW)
            local open = K.Button(h, L["Einstellungen öffnen"], nil, "secondary"):Fit(150)
            open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
            open:SetScript("OnClick", function()
                Config.setup:Finish()
                Config:Open()
            end)
            return h
        end,
    },
}

function Config:BuildSetup()
    if self.setup then return self.setup end
    local f = K.Window("ZyborcUISetup", SW, SH)
    local side = sidePanel(f, SNAV)
    f:DragBy(side)
    brand(side, L["Einrichtung"])

    -- Schritte
    f.steps = {}
    for i, st in ipairs(SETUP_STEPS) do
        local b = CreateFrame("Button", nil, side)
        b:SetSize(SNAV - 28, 34)
        b:SetPoint("TOPLEFT", 14, -96 - (i - 1) * 48)
        b.circle = CreateFrame("Frame", nil, b)
        b.circle:SetSize(26, 26)
        b.circle:SetPoint("LEFT", 6, 0)
        b.circle.ring = K.Round(b.circle, 13, nil, "ARTWORK", 0)
        b.circle.inner = K.Round(b.circle, 11, P.side, "ARTWORK", 1, 2)
        b.circle.num = K.Text(b.circle, "monoBold", 11, P.faint)
        b.circle.num:SetPoint("CENTER", 0, 0)
        b.circle.num:SetText(tostring(i))
        b.circle.check = K.Icon(b.circle, "check", 18, P.onAccent, "OVERLAY")
        b.circle.check:SetPoint("CENTER")
        b.text = K.Text(b, "text", 13, P.dim)
        b.text:SetPoint("LEFT", b.circle, "RIGHT", 12, 0)
        b.text:SetText(st.nav)
        if i < #SETUP_STEPS then
            b.line = side:CreateTexture(nil, "ARTWORK")
            b.line:SetWidth(2)
            b.line:SetPoint("TOP", b.circle, "BOTTOM", 0, -4)
            b.line:SetHeight(48 - 26 - 8)
        end
        b:SetScript("OnClick", function() f:ShowStep(i) end)
        b:SetScript("OnEnter", function(self) if f.step ~= i then self.text:SetTextColor(rgba(P.text)) end end)
        b:SetScript("OnLeave", function() f:Paint() end)
        f.steps[i] = b
    end

    -- Kopf
    f.counter = K.Text(f, "monoBold", 10)
    f.counter:SetPoint("TOPLEFT", SNAV + 40, -38)
    f.title = K.Text(f, "bold", 24, P.text)
    f.title:SetPoint("TOPLEFT", f.counter, "BOTTOMLEFT", 0, -8)
    f.sub = K.Text(f, "text", 13, P.dim)
    f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -8)
    f.sub:SetWidth(MW)
    f.sub:SetWordWrap(true)
    f.sub:SetJustifyV("TOP")
    local hdrDrag = CreateFrame("Frame", nil, f)
    hdrDrag:SetPoint("TOPLEFT", SNAV, 0)
    hdrDrag:SetPoint("TOPRIGHT", -50, 0)
    hdrDrag:SetHeight(30)
    f:DragBy(hdrDrag)

    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", SNAV + 40, -150)
    body:SetPoint("BOTTOMRIGHT", -40, 80)
    f.body = body

    -- Fußleiste
    local line = K.Line(f, P.stroke, "BORDER")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", SNAV + 1, 64)
    line:SetPoint("BOTTOMRIGHT", -1, 64)
    local skip = K.Button(f, L["Überspringen"], nil, "ghost"):Fit(110)
    skip:SetPoint("BOTTOMLEFT", SNAV + 32, 17)
    skip:SetScript("OnClick", function() f:Finish() end)
    local nextB = K.Button(f, L["Weiter"], 120, "primary")
    nextB:SetPoint("BOTTOMRIGHT", -40, 17)
    local back = K.Button(f, L["Zurück"], 100, "secondary")
    back:SetPoint("RIGHT", nextB, "LEFT", -8, 0)

    function f:Paint()
        local cur = self.step or 1
        self.counter:SetTextColor(K.Accent())
        for i, b in ipairs(self.steps) do
            local c = b.circle
            local done, active = i < cur, i == cur
            if done then
                c.ring:SetColor(K.Accent())
                c.inner:Hide()
                c.num:Hide()
                c.check:Show()
                b.text:SetTextColor(rgba(P.dim))
                b.text:SetFont(T.font.text, 13, "")
            elseif active then
                c.ring:SetColor(K.Accent())
                c.inner:Show()
                c.num:Show()
                c.num:SetTextColor(K.Accent())
                c.check:Hide()
                b.text:SetTextColor(rgba(P.text))
                b.text:SetFont(T.font.bold, 13, "")
            else
                c.ring:SetColor(rgba(P.track))
                c.inner:Show()
                c.num:Show()
                c.num:SetTextColor(rgba(P.faint))
                c.check:Hide()
                b.text:SetTextColor(rgba(P.faint))
                b.text:SetFont(T.font.text, 13, "")
            end
            if b.line then
                if done then b.line:SetColorTexture(K.Accent(0.7)) else b.line:SetColorTexture(rgba(P.track)) end
            end
        end
    end
    K.Register(f)

    f.pages = {}
    function f:ShowStep(i)
        self.step = i
        for j, p in pairs(self.pages) do if j ~= i then p:Hide() end end
        local st = SETUP_STEPS[i]
        if not self.pages[i] then self.pages[i] = st.build(body) end
        local p = self.pages[i]
        p:Show()
        if p.Refresh then p:Refresh() end
        self.counter:SetText(string.format(L["SCHRITT %d VON %d"], i, #SETUP_STEPS))
        self.title:SetText(st.title)
        self.sub:SetText(st.sub)
        back:SetEnabled(i > 1)
        nextB:SetLabel(i == #SETUP_STEPS and L["Fertig"] or L["Weiter"])
        skip:SetShown(i < #SETUP_STEPS)
        self:Paint()
    end
    function f:Finish()
        ns.db.setupDone = true
        self:Hide()
    end
    back:SetScript("OnClick", function() f:ShowStep(math.max(1, f.step - 1)) end)
    nextB:SetScript("OnClick", function()
        if f.step < #SETUP_STEPS then
            f:ShowStep(f.step + 1)
        else
            f:Finish()
            ns:Print(L["Einrichtung abgeschlossen. /zyui öffnet die Einstellungen."])
        end
    end)
    f:HookScript("OnHide", function() ns.db.setupDone = true end)
    self.setup = f
    return f
end

function Config:ShowSetup(step)
    local f = self:BuildSetup()
    f:Show()
    f:ShowStep(step or 1)
end

---------------------------------------------------------------------------
-- Blizzard-Einstellungen (Optionen → AddOns): Eintrag mit Knopf zum eigenen Fenster
---------------------------------------------------------------------------

local function registerSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    pcall(function()
        local canvas = CreateFrame("Frame")
        canvas:Hide()
        local logo = K.Logo(canvas, 36)
        logo:SetPoint("TOPLEFT", 16, -16)
        local title = K.Text(canvas, "bold", 18, P.text)
        title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -2)
        title:SetText("ZyborcUI")
        local v = K.Text(canvas, "mono", 10, P.dim)
        v:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
        v:SetText(ns.VERSION ~= "" and ("v" .. ns.VERSION) or "")
        local desc = K.Text(canvas, "text", 13, P.text)
        desc:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -18)
        desc:SetText(L["Alle Einstellungen liegen im eigenen Fenster (/zyui)."])
        local btn = K.Button(canvas, L["Einstellungen öffnen"], nil, "primary"):Fit(180)
        btn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -14)
        btn:SetScript("OnClick", function()
            if SettingsPanel and SettingsPanel.Hide then pcall(SettingsPanel.Hide, SettingsPanel) end
            Config:Open()
        end)
        local category = Settings.RegisterCanvasLayoutCategory(canvas, "ZyborcUI")
        Settings.RegisterAddOnCategory(category)
    end)
end

function Config:Init()
    registerSettings()
    if not ns.db.setupDone then
        C_Timer.After(2, function()
            if not InCombatLockdown() then Config:ShowSetup(1) end
        end)
    end
end
