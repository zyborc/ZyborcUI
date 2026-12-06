-- ZyborcUI – Bedienkomfort: Tastenbelegungs-Modus (/zyui kb), Raster beim Verschieben, Profil je
-- Spezialisierung, Eintrag im Addon-Fach der Minikarte, kleiner Minikarten-Knopf, "Was ist neu".

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba

local CF = ns:RegisterModule("Comfort", {})

---------------------------------------------------------------------------
-- Was ist neu (neueste Version zuerst)
---------------------------------------------------------------------------

ns.CHANGELOG = {
    { "0.22.0", {
        L["Begleiter-Rahmen: Haustier oder Diener mit Leben, Ressource, Debuffs und (Jäger) Zufriedenheit. Hängt unter dem Eigenrahmen und wandert mit; mit /zyui unlock wegziehen gibt ihm einen eigenen Platz. Blizzards Begleiterrahmen wird ausgeblendet."],
        L["Tooltips: Bestand deiner Charaktere – wie viele deine anderen Charaktere in Taschen, Bank, Post oder angelegt haben."],
        L["Andere Addons: Läuft z. B. Baganator, Plater oder DialogueUI, schaltet ZyborcUI seinen Bereich einmal aus und sagt es. Wieder an unter Info → Andere Addons."],
        L["Info: „Fehlerbericht kopieren“ mit Version, Client, Modulen und Fehlern. Kampfleiste: Bestzeiten-Liste je Boss."],
        L["Bank: in dieselben Abschnitte wie die Tasche gruppiert (je Bankseite), abschaltbar unter Taschen sortieren."],
        L["Infoleiste: Erfahrung pro Stunde mit Zeit bis zum Stufenaufstieg (Klick beginnt neu). Kampfleiste: Vergleich mit der Bestzeit während des Bosskampfs. Flugleiste: Ankunftszeit."],
        L["Gruppe & Schlachtzug: Zielmarkierungen und Bereitschaftscheck auf den Rahmen. Chat: dein Name wird hervorgehoben, wenn dich jemand nennt (Ton optional). Begleiter: Warnung, wenn er unglücklich wird."],
        L["Info: Zustand der Module und Speicher von ZyborcUI. Einrichtung: neuer Schritt „Taschen & Chat“, Begleiter-Rahmen bei den Rahmen."],
        L["Komfort: Navigationspunkt – Blizzards Wegpunkt in der Spielwelt (verfolgte Quest, Kartenmarkierung) ist wieder sichtbar; Forever blendete ihn unsichtbar."],
    } },
    { "0.21.5", {
        L["Ziel- und Eigenrahmen zeigen die Zielmarkierung (Totenkopf, Stern …) mittig auf der Oberkante – abschaltbar unter Rahmen."],
        L["Chatfenster: Umgebrochene Meldungen überlappen nicht mehr die nächste Zeile, die Uhrzeit steht in einer eigenen Spalte und der Text bleibt beim Umbruch bündig."],
        L["Taschen: Quest-Gegenstände zeigen oben rechts, ob eine aktive Quest sie noch braucht (Haken), sie eine Quest starten (!) oder vermutlich weg können (×) – mit Questname im Tooltip."],
    } },
    { "0.21.4", {
        L["Flüsterfenster: Battle.net-Gespräche zeigen nach einem Neustart nicht mehr den Namen eines anderen Freundes, und Antworten gehen sicher an den richtigen (BattleTag statt Sitzungs-Kennung). Ältere Gespräche heißen „Battle.net-Freund (alt)“."],
        L["Chat: Webadressen sind im Chatfenster und im Flüsterfenster wieder anklickbar (Forever hat Blizzards Chat-Filter verlegt), lange Adressen werden gekürzt angezeigt. Filter anderer Addons wirken jetzt auch im Chatfenster."],
    } },
    { "0.21.3", {
        L["Minikarte: Wechsel von eckig auf rund (z. B. in der Einrichtung) ließ die Karte als gelben Kreis zurück – behoben."],
        L["Komfort: „Mouseover-Zauber nur in Gruppen“ – allein landen Buffs nicht mehr auf dir, nur weil die Maus auf deinem Charakter ruht. Veraltete Hinweise in den Einstellungen korrigiert."],
    } },
    { "0.21.2", {
        L["Charakterfenster: Reiter für Titel und Ausrüstungssets zeigen wieder ihr richtiges Symbol, Blizzards Ring ist weg, der gewählte Reiter hat einen Rand in Akzentfarbe."],
    } },
    { "0.21.1", {
        L["Questbuch (Karte, L): Zonen-Köpfe als flache Balken, Quests ohne gelben Glow, Verfolgen-Kästchen in Akzentfarbe, Details ohne Pergament-Rahmen, Belohnungen als Kacheln, Knöpfe flach."],
        L["Weltkarte: Navigationsleiste (Welt › Kontinent › Zone) flach mit schlichten Trennern, Quest-Überschriften in der ZyborcUI-Schrift."],
    } },
    { "0.21.0", {
        L["Neuer Name: ZyborcUI (vorher ForeverUI). Befehl /zyui, /fui geht weiter. Einstellungen werden übernommen."],
        L["Fehlerbehebung: Rechtsklick auf die Dialog-Vorschau im Bearbeitungsmodus zoomte die Kamera heran und blendete die Oberfläche aus."],
    } },
    { "0.20.0", {
        L["Dialog-Modus im neuen Stil: runde Seite mit Schatten, runde Knöpfe und Belohnungen, Leertaste-halten als Linie im Knopf."],
        L["Ein Stil für alle Fenster: Chatfenster, Blizzard-Chat, eingekleidete Blizzard-Fenster (Taschen, Charakter, Zauberbuch, Händler …), Menüs, Dialoge und Tooltips haben jetzt runde Ecken, Rand als feine Linie und weichen Schatten statt Akzent-Linie."],
        L["Chat-Reiter-Editor, Flüsterfenster und Kopierfenster im neuen Stil: runde Flächen, Schalter-Kästchen, Symbol-Knöpfe, Zähler als Akzent-Plakette, Sprechblasen mit runden Ecken."],
        L["Einstellungen und Einrichtung neu gestaltet: Seitenleiste mit Suche und Profil, Karten je Abschnitt, Schalter, Segmente, Aufklapplisten und runde Regler, Beschreibung direkt unter jeder Option. Layouts mit großer Vorschau (Bildschirm im Kleinen) und Kacheln, Klick = ansehen, „Übernehmen“ = anwenden. Einrichtung mit Schritten, Layout-Kacheln, Größe, Akzentfarbe und echten Porträt-Vorschauen."],
    } },
    { "0.19.0", {
        L["Namensplaketten: Stapeln mit dem neuen Plakettensystem (Stapel-Grenzen = ZyborcUI-Plakette), überlappen nicht mehr."],
        L["Einstellungen: abhängige Optionen sind ausgegraut, solange ihr Schalter aus ist. Verschieben: Ausrichtlinien zur Bildschirmmitte und zu anderen Rahmen, Einrasten (Alt = frei)."],
        L["Layouts: fertige Anordnungen (Standard, Klassisch, Zentriert, Heiler, Minimal, Groß) mit Vorschau, eigene Layouts speichern, „Zurück“. Einstellungen: Seitenleiste in Gruppen, Rechtsklick auf eine Verschiebe-Fläche öffnet ihre Seite."],
        L["Minikarte: Knöpfe anderer Addons stecken hinter einem Knopf „•••“ (Schublade). Charakterfenster: Seitenreiter sauber angeordnet."],
        L["Taschen: Gegenstände nach Art gruppiert (Quest, Sets, Ausrüstung, Tränke, Essen & Trinken, Erze, Kräuter …) und sortiert, Abschnitte und Reihenfolge unter „Taschen sortieren“ einstellbar, freie Plätze als ein Feld."],
        L["Taschen: eigene Abschnitte (Gegenstände hineinziehen oder Namensteile), Breite und Größe einstellbar."],
        L["Taschen: Abschnitte als Raster nebeneinander, Spalten oder Zeilen je Abschnitt, Reihenfolge per Ziehen."],
        L["Taschen: Knopf „Bearbeiten“ in der Tasche – Abschnitte direkt im Raster ziehen und in der Größe ändern."],
        L["Taschen: Reagenztasche in der gemeinsamen Tasche, mit einsortiert."],
        L["Flüsterfenster: Gegenstands- und andere Links anklickbar mit Tooltip, Symbole wie {Stern} werden angezeigt."],
        L["Fenster direkt verschieben: Chat und Flüstern am Rand ziehen, Blizzard-Fenster (Charakter, Tasche, Zauberbuch …) am Titel; Umschalt+Klick verlinkt Gegenstände auch ins Flüsterfenster."],
        L["Fehlerbehebung: Infoleiste öffnet Taschen und Kalender über Blizzards Knöpfe (kein Taint), kurze Kanalnamen nur noch ohne eigenes Chatfenster, Fehlerprotokoll auf der Info-Seite und unter /zyui status."],
    } },
    { "0.18.0", {
        L["Chatfenster: Reiter selbst einstellen (Rechtsklick: Name, Symbol, Nachrichtenarten, Kanäle beitreten/verlassen, eigene Reiter mit „+“), Kampf-Reiter mit Blizzards Kampflog, Einklappen per „–“ und bei Kampfbeginn. Flüsterfenster: Schriftgröße, Größe ziehen, Einklappen, Gespräche schließen, Fremde still. Dialog: Tab überspringt."],
    } },
    { "0.17.0", {
        L["Modernes Chatfenster: Kanäle als Leiste links mit Zähler für Ungelesenes, Nachrichten nach Absender gruppiert mit Klassensymbol, Name in Klassenfarbe, Kanal-Kürzel und Uhrzeit, anklickbare Links, Verlauf über /reload. Namensplaketten: Sichtweite einstellbar."],
    } },
    { "0.16.1", {
        L["Flugleiste kennt Flugzeiten von Anfang an (Daten aus InFlight, MIT-Lizenz); eigene Messungen haben Vorrang. Quest-Symbol an der Plakette außen links."],
    } },
    { "0.16.0", {
        L["Flüsterfenster wie eine Chat-App (Gespräche links, Sprechblasen mit Bild, Antworten), Flugleiste mit Ziel und Restzeit, Namensplaketten mit Quest-Markierung und Stapeln, Erfahrungsleiste in Kästen, Set-Markierung in der Tasche, Dialog-Modus ohne Kamera-Warnung und ohne Hängenbleiben."],
    } },
    { "0.15.3", {
        L["Fenster: Schadensmesser eingekleidet, Flugkarte und Münzen wieder sichtbar, Zauberbuch-Reiter mit Symbol, Schließen/Vergrößern als schlichte Zeichen, etwas Rand um alle Fenster, Minikarten-Knopf über LibDBIcon."],
    } },
    { "0.15.2", {
        L["Elite/Rare/Boss deutlich: Zielrahmen und Porträt mit Rand in Einstufungsfarbe plus Symbol, Namensplaketten mit Symbol und Rand. Dialog: Mindesthöhe, Kamera richtet sich auf den NPC aus."],
    } },
    { "0.15.1", {
        L["Dialog-Modus wie DialogueUI: hohe Seite rechts, größere Schrift, Kamera zoomt heran und rückt seitlich, übrige Oberfläche blendet aus – alles beim Beenden zurück."],
    } },
    { "0.15.0", {
        L["Dialog-Modus: Gespräche und Quests als Geschichte mit NPC-Kopf, seitenweisem Text mit Schreibmaschinen-Einblendung, Optionen per 1–9, Leertaste für weiter/annehmen/abschließen, Belohnungen mit Qualitätsrand und Markierung der wertvollsten Wahl."],
        L["Quest- und Gesprächstexte in eingekleideten Fenstern lesbar (Pergament weg, dunkle Texte hell); rote Blizzard-Knöpfe flach."],
    } },
    { "0.14.0", {
        L["Kampfleiste: Kampfzeit, Boss-Begegnung mit Versuch und Bestzeit, Sieg/Wipe, Pull-Countdown (Knopf und /zyui pull), Boss-Leben und -Zauberleiste."],
    } },
    { "0.13.0", {
        L["Namensplaketten im Stil von Plater: flacher Lebensbalken, Name/Stufe, Lebens-Text, Execute-Bereich, Zauberleiste, deine Debuffs, Ziel-Hervorhebung, Zielmarkierung, Bedrohung (falls lesbar)."],
    } },
    { "0.12.0", {
        L["Kontextmenüs (Rechtsklick) im ZyborcUI-Stil, dazu Namen kopieren, Gilde einladen, Wer ist …?, Als Freund hinzufügen."],
        L["Tooltips flach mit Rand in Qualitäts-/Klassenfarbe, Gegenstandsstufe, Ziel des Spielers, IDs; Position an der Maus oder fest."],
        L["Eigene Buffs oben rechts, Bestätigungen, Spielmenü, Würfelfenster, Bereitschaftscheck und Questtracker eingekleidet."],
        L["Fenster-Baukasten: Freunde/Gilde, Berufe, Händler/Post/Quest, Zauberbuch/Talente, Weltkarte, Gruppensuche/Sammlungen u. a."],
        L["Chat: kurze Kanalnamen, anklickbare Links, Chat kopieren, Zeitstempel, Verlauf über /reload, Mausrad, Flüster-Ton."],
        L["Neue Rahmen: Schlachtzug (40), Fokus und Boss 1–5 mit Zauberleiste."],
        L["Infoleiste, Automatik (Graues verkaufen, Reparieren, schnelles Plündern), AFK-Bildschirm."],
        L["Tastenbelegungs-Modus, Raster beim Verschieben, Profil je Spezialisierung, Addon-Fach-Eintrag."],
    } },
    { "0.11.0", { L["Gruppenrahmen mit Klick-Heilen."] } },
    { "0.10.0", { L["Eingehende Heilung und Schilde im Lebensbalken."] } },
}

---------------------------------------------------------------------------
-- Tastenbelegungs-Modus: Maus über Aktionsknopf, Taste drücken
---------------------------------------------------------------------------

local BAR_COMMANDS = {
    { "ActionButton", "ACTIONBUTTON", 12 },
    { "MultiBarBottomLeftButton", "MULTIACTIONBAR1BUTTON", 12 },
    { "MultiBarBottomRightButton", "MULTIACTIONBAR2BUTTON", 12 },
    { "MultiBarRightButton", "MULTIACTIONBAR3BUTTON", 12 },
    { "MultiBarLeftButton", "MULTIACTIONBAR4BUTTON", 12 },
    { "MultiBar5Button", "MULTIACTIONBAR5BUTTON", 12 },
    { "MultiBar6Button", "MULTIACTIONBAR6BUTTON", 12 },
    { "MultiBar7Button", "MULTIACTIONBAR7BUTTON", 12 },
    { "PetActionButton", "BONUSACTIONBUTTON", 10 },
    { "StanceButton", "SHAPESHIFTBUTTON", 10 },
}

local commandOf = setmetatable({}, { __mode = "k" })
local IGNORE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true,
    LMETA = true, RMETA = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function bindingText(cmd)
    local keys = { GetBindingKey(cmd) }
    if #keys == 0 then return L["(keine Taste)"] end
    for i, k in ipairs(keys) do keys[i] = GetBindingText and GetBindingText(k, "KEY_") or k end
    return table.concat(keys, ", ")
end

function CF:KeybindFrame()
    if self.kb then return self.kb end
    local f = CreateFrame("Button", "ZyborcUI_KeybindCatcher", UIParent)
    f:SetFrameStrata("DIALOG")
    f:EnableKeyboard(true)
    f:EnableMouseWheel(true)
    f:RegisterForClicks("AnyUp")
    f.panel = W.Panel(f, { C.gold[1], C.gold[2], C.gold[3], 0.18 }, C.gold)
    f:Hide()

    local banner = CreateFrame("Frame", nil, UIParent)
    banner:SetFrameStrata("DIALOG")
    banner:SetSize(560, 54)
    banner:SetPoint("TOP", 0, -120)
    ns.CK.Shadow(banner, 12, 20, 0.45, -5)
    ns.CK.Panel(banner, { C.bg[1], C.bg[2], C.bg[3], 0.96 }, C.borderHi, 12)
    local title = W.Text(banner, "bold", 13, nil, C.gold)
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText(L["Tastenbelegung"])
    local hint = W.Text(banner, "text", 11, nil, C.text)
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    hint:SetText(L["Maus über einen Aktionsknopf, Taste drücken. Entf löscht, Esc beendet."])
    local done = CreateFrame("Button", nil, banner)
    done:SetSize(80, 24)
    done:SetPoint("RIGHT", -12, 0)
    ns.CK.Panel(done, C.bgLight, C.goldDim, 6)
    local dt = W.Text(done, "bold", 11, nil, C.gold)
    dt:SetPoint("CENTER")
    dt:SetText(L["Fertig"])
    done:SetScript("OnClick", function() CF:SetKeybindMode(false) end)
    banner:Hide()
    f.banner = banner

    local function showTip()
        local cmd = f.cmd
        if not cmd then return end
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText(f.label or cmd, 1, 1, 1)
        GameTooltip:AddLine(bindingText(cmd), rgba(C.gold))
        GameTooltip:Show()
    end
    f.showTip = showTip

    local function bind(key)
        if not f.cmd or InCombatLockdown() then return end
        if key == "ESCAPE" then CF:SetKeybindMode(false) return end
        if key == "DELETE" or key == "BACKSPACE" then
            for _, k in ipairs({ GetBindingKey(f.cmd) }) do SetBinding(k) end
        else
            if IGNORE[key] then return end
            local mods = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
            SetBinding(mods .. key, f.cmd)
        end
        if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
        showTip()
    end
    f:SetScript("OnKeyDown", function(_, key) bind(key) end)
    f:SetScript("OnMouseWheel", function(_, delta) bind(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
    f:SetScript("OnClick", function(_, button) if MOUSE[button] then bind(MOUSE[button]) end end)
    f:SetScript("OnLeave", function()
        f:Hide()
        f.cmd = nil
        GameTooltip:Hide()
    end)
    self.kb = f
    return f
end

local function onButtonEnter(btn)
    local f = CF.kb
    if not (CF.kbActive and f) or InCombatLockdown() then return end
    local cmd = btn.commandName or btn.bindingAction or commandOf[btn]
    if not cmd then return end
    f.cmd = cmd
    f.label = btn:GetName()
    f:ClearAllPoints()
    f:SetAllPoints(btn)
    f:Show()
    f.showTip()
end

function CF:HookActionButtons()
    for _, def in ipairs(BAR_COMMANDS) do
        for i = 1, def[3] do
            local b = _G[def[1] .. i]
            if b and not commandOf[b] then
                commandOf[b] = def[2] .. i
                b:HookScript("OnEnter", onButtonEnter)
            end
        end
    end
end

function CF:SetKeybindMode(on)
    if on and InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]) return end
    local f = self:KeybindFrame()
    self:HookActionButtons()
    self.kbActive = on and true or false
    f.banner:SetShown(self.kbActive)
    if not self.kbActive then
        f:Hide()
        f.cmd = nil
        GameTooltip:Hide()
        ns:Print(L["Tastenbelegung gespeichert."])
    else
        ns:Print(L["Tastenbelegung: Maus über einen Aktionsknopf und Taste drücken. Esc beendet."])
    end
end

---------------------------------------------------------------------------
-- Raster beim Verschieben
---------------------------------------------------------------------------

function CF:ShowGrid(on)
    local g = ns.db.grid
    if not on or not g.show then
        if self.grid then self.grid:Hide() end
        return
    end
    local f = self.grid
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:SetAllPoints(UIParent)
        f:SetFrameStrata("BACKGROUND")
        f.lines = {}
        self.grid = f
    end
    for _, t in ipairs(f.lines) do t:Hide() end
    local size = math.max(4, g.size or 16)
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local n = 0
    local function line(vertical, offset, center)
        n = n + 1
        local t = f.lines[n]
        if not t then
            t = f:CreateTexture(nil, "BACKGROUND")
            f.lines[n] = t
        end
        t:ClearAllPoints()
        if vertical then
            t:SetPoint("TOP", f, "TOP", offset, 0)
            t:SetPoint("BOTTOM", f, "BOTTOM", offset, 0)
            t:SetWidth(1)
        else
            t:SetPoint("LEFT", f, "LEFT", 0, offset)
            t:SetPoint("RIGHT", f, "RIGHT", 0, offset)
            t:SetHeight(1)
        end
        if center then t:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.45) else t:SetColorTexture(1, 1, 1, 0.07) end
        t:Show()
    end
    for x = 0, w / 2, size do
        line(true, x, x == 0)
        if x > 0 then line(true, -x) end
    end
    for y = 0, h / 2, size do
        line(false, y, y == 0)
        if y > 0 then line(false, -y) end
    end
    f:Show()
end

function CF:OnLockChanged(locked)
    self:ShowGrid(not locked)
end

---------------------------------------------------------------------------
-- Profil je Spezialisierung
---------------------------------------------------------------------------

function CF.SpecIndex()
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
        local ok, i = pcall(C_SpecializationInfo.GetSpecialization)
        if ok and type(i) == "number" and i > 0 then return i end
    end
    if GetSpecialization then
        local ok, i = pcall(GetSpecialization)
        if ok and type(i) == "number" and i > 0 then return i end
    end
    if GetActiveTalentGroup then
        local ok, i = pcall(GetActiveTalentGroup)
        if ok and type(i) == "number" then return i end
    end
    return 1
end

function CF.SpecCount()
    if GetNumSpecializations then
        local ok, n = pcall(GetNumSpecializations)
        if ok and type(n) == "number" and n > 0 then return n end
    end
    if GetNumTalentGroups then
        local ok, n = pcall(GetNumTalentGroups)
        if ok and type(n) == "number" and n > 0 then return math.max(n, 2) end
    end
    return 2
end

function CF.SpecName(i)
    if GetSpecializationInfo then
        local ok, _, name = pcall(GetSpecializationInfo, i)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return string.format(L["Talentgruppe %d"], i)
end

function CF.SpecProfiles()
    local root = ns.root
    root.specProfiles = root.specProfiles or {}
    local key = ns.CharKey()
    root.specProfiles[key] = root.specProfiles[key] or {}
    return root.specProfiles[key]
end

function CF:CheckSpecProfile()
    local map = self.SpecProfiles()
    local want = map[self.SpecIndex()]
    if type(want) == "string" and want ~= "" and want ~= ns.profileName and ns.root.profiles[want] then
        ns:SwitchProfile(want)
        ns:Print(L["Profil gewechselt: %s"], want)
        if ns.Config and ns.Config.Refresh then ns.Config:Refresh() end
    end
end

---------------------------------------------------------------------------
-- Addon-Fach (Minikarte) und Minikarten-Knopf
---------------------------------------------------------------------------

function ZyborcUI_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then
        if InCombatLockdown() then return end
        ns.db.locked = not ns.db.locked
        ns.LockChanged()
    elseif ns.Config then
        ns.Config:Toggle()
    end
end

function ZyborcUI_OnAddonCompartmentEnter(_, frame)
    GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
    GameTooltip:SetText("ZyborcUI", rgba(C.gold))
    GameTooltip:AddLine(L["Linksklick: Einstellungen"], 1, 1, 1)
    GameTooltip:AddLine(L["Rechtsklick: Rahmen verschieben"], 1, 1, 1)
    GameTooltip:Show()
end

function ZyborcUI_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end

-- Minikarten-Knopf über LibDBIcon (bringen andere Addons mit, z. B. Questie/TomTom): runder Knopf am Kartenrand
-- wie bei allen anderen, verschiebbar. Fehlt die Bibliothek, kommt unser eigener kleiner Knopf.
function CF:LibIcon()
    if self.ldbTried then return self.ldbIcon end
    self.ldbTried = true
    local LibStub = _G.LibStub
    if not LibStub then return nil end
    local ldb = LibStub("LibDataBroker-1.1", true)
    local icon = LibStub("LibDBIcon-1.0", true)
    if not (ldb and icon) then return nil end
    local obj = ldb:NewDataObject("ZyborcUI", {
        type = "launcher",
        text = "ZyborcUI",
        icon = "Interface\\Icons\\INV_Misc_Gear_01",
        OnClick = function(_, button) ZyborcUI_OnAddonCompartmentClick(nil, button) end,
        OnTooltipShow = function(tt)
            tt:AddLine("ZyborcUI", rgba(C.gold))
            tt:AddLine(L["Linksklick: Einstellungen"], 1, 1, 1)
            tt:AddLine(L["Rechtsklick: Rahmen verschieben"], 1, 1, 1)
        end,
    })
    if not obj then return nil end
    ns.global.minimapIcon = ns.global.minimapIcon or {}
    local ok = pcall(icon.Register, icon, "ZyborcUI", obj, ns.global.minimapIcon)
    if not ok then return nil end
    self.ldbIcon = icon
    return icon
end

function CF:MinimapButton()
    local show = ns.db.comfort.minimapButton and Minimap
    local icon = self:LibIcon()
    if icon then
        if self.mmb then self.mmb:Hide() end
        ns.global.minimapIcon.hide = not show
        if show then pcall(icon.Show, icon, "ZyborcUI") else pcall(icon.Hide, icon, "ZyborcUI") end
        return
    end
    if not show then
        if self.mmb then self.mmb:Hide() end
        return
    end
    if not self.mmb then
        local b = CreateFrame("Button", "ZyborcUI_MinimapButton", Minimap)
        b:SetSize(20, 20)
        b:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", 3, 3)
        b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
        b:RegisterForClicks("AnyUp")
        b.panel = ns.CK.Panel(b, { C.bg[1], C.bg[2], C.bg[3], 0.9 }, C.goldDim, 6)
        local t = W.Text(b, "monoBold", 10, nil, C.gold)
        t:SetPoint("CENTER", 0, 0)
        t:SetText("Z")
        b:SetAlpha(0.7)
        b:SetScript("OnClick", function(self, button) ZyborcUI_OnAddonCompartmentClick(nil, button) end)
        b:SetScript("OnEnter", function(self)
            self:SetAlpha(1)
            ZyborcUI_OnAddonCompartmentEnter(nil, self)
        end)
        b:SetScript("OnLeave", function(self)
            self:SetAlpha(0.7)
            GameTooltip:Hide()
        end)
        self.mmb = b
    end
    self.mmb:Show()
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Blizzard-Fenster verschieben: am Fensterrand/Titel ziehen (Nutzerwunsch 27.11.). Blizzard setzt Fenster beim
-- Öffnen neu (UIPanel-Verwaltung, Taschen in UpdateContainerFrameAnchors) → danach unsere Position anwenden.
-- Nur Lage per SetPoint, keine Blizzard-Funktion aus unserem Code; im Kampf nichts an geschützten Fenstern.
-- Positionen je Profil in ns.db.winpos[Fenstername] (Alt+Rechtsklick auf das Fenster = Blizzards Platz).
---------------------------------------------------------------------------

local MOVE_WINDOWS = {
    "CharacterFrame", "ContainerFrameCombinedBags", "FriendsFrame", "MerchantFrame", "MailFrame", "BankFrame",
    "PlayerSpellsFrame", "ProfessionsFrame", "ProfessionsBookFrame", "CollectionsJournal", "EncounterJournal",
    "CommunitiesFrame", "AchievementFrame", "DressUpFrame", "InspectFrame", "QuestLogFrame", "GossipFrame",
    "QuestFrame", "TradeFrame", "ItemSocketingFrame", "ItemUpgradeFrame", "MacroFrame", "KeyBindingFrame",
    "AuctionHouseFrame", "ClassTrainerFrame", "TaxiFrame", "PVEFrame", "GuildBankFrame",
}

local function moveOn() return ns.db.comfort.moveWindows ~= false end

local function applyWinPos(f)
    if not (f and moveOn()) then return end
    local p = ns.db.winpos and ns.db.winpos[f:GetName() or ""]
    if not p or (InCombatLockdown() and f:IsProtected()) then return end
    CF.placing = true
    pcall(function()
        f:ClearAllPoints()
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    end)
    CF.placing = nil
end

local hookedWin = {}
local function hookWindow(name)
    local f = _G[name]
    if not f or hookedWin[f] or not f.HookScript or (f.IsForbidden and f:IsForbidden()) then return end
    if InCombatLockdown() and f:IsProtected() then return end
    hookedWin[f] = true
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
    f:HookScript("OnDragStart", function(self)
        if not moveOn() or (InCombatLockdown() and self:IsProtected()) then return end
        self:StartMoving()
        self.fuiMoving = true
    end)
    f:HookScript("OnDragStop", function(self)
        if not self.fuiMoving then return end
        self.fuiMoving = nil
        self:StopMovingOrSizing()
        if self.SetUserPlaced then pcall(self.SetUserPlaced, self, false) end
        local p, _, rp, x, y = self:GetPoint()
        if p then
            ns.db.winpos = ns.db.winpos or {}
            ns.db.winpos[name] = { p, rp, math.floor(x + 0.5), math.floor(y + 0.5) }
        end
    end)
    -- Alt+Rechtsklick: zurück an Blizzards Platz (beim nächsten Öffnen)
    f:HookScript("OnMouseUp", function(self, button)
        if button == "RightButton" and IsAltKeyDown() and ns.db.winpos and ns.db.winpos[name] then
            ns.db.winpos[name] = nil
            ns:Print(L["Fenster kommt beim nächsten Öffnen wieder an Blizzards Platz."])
        end
    end)
    f:HookScript("OnShow", function(self)
        applyWinPos(self)
        C_Timer.After(0, function() applyWinPos(self) end)
    end)
    if f:IsShown() then applyWinPos(f) end
end

function CF:HookWindows()
    for _, name in ipairs(MOVE_WINDOWS) do hookWindow(name) end
    if not self.winHooked then
        self.winHooked = true
        local function reapply()
            if CF.placing then return end
            for f in pairs(hookedWin) do
                if f:IsShown() then applyWinPos(f) end
            end
        end
        if type(_G.UpdateUIPanelPositions) == "function" then hooksecurefunc("UpdateUIPanelPositions", reapply) end
        if type(_G.UpdateContainerFrameAnchors) == "function" then hooksecurefunc("UpdateContainerFrameAnchors", reapply) end
        -- Fenster aus nachgeladenen Blizzard-Addons (Zauberbuch, Berufe, Sammlungen …)
        local ev = CreateFrame("Frame")
        ev:RegisterEvent("ADDON_LOADED")
        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
        ev:SetScript("OnEvent", function()
            C_Timer.After(0, function() if not InCombatLockdown() then CF:HookWindows() end end)
        end)
    end
end

function CF:ResetWindowPositions()
    ns.db.winpos = {}
end

---------------------------------------------------------------------------
-- Mouseover-Zauber nur in Gruppen (Blizzard-CVar enableMouseoverCast). Ist er allein an, landet jeder Buff auf dir,
-- sobald der Mauszeiger auf deinem Charakter oder Eigenrahmen ruht – trotz anderem Ziel (gemessen 28.11.).
-- Nur wenn die Option an ist; der Wert davor wird gemerkt (global) und beim Ausschalten zurückgesetzt.
---------------------------------------------------------------------------

function CF:UpdateMouseoverCast()
    local c, g = ns.db.comfort, ns.global
    if not c.mouseoverGroupOnly then
        if g.mouseoverOrig ~= nil then
            local orig = g.mouseoverOrig
            g.mouseoverOrig = nil
            ns:AfterCombat("mouseoverCast", function() pcall(SetCVar, "enableMouseoverCast", orig) end)
        end
        return
    end
    if g.mouseoverOrig == nil then g.mouseoverOrig = GetCVar("enableMouseoverCast") or "0" end
    local want = IsInGroup() and "1" or "0"
    ns:AfterCombat("mouseoverCast", function()
        if GetCVar("enableMouseoverCast") ~= want then pcall(SetCVar, "enableMouseoverCast", want) end
    end)
end

---------------------------------------------------------------------------
-- Navigationspunkt (Blizzards SuperTrackedFrame, Blizzard_QuestNavigation). Forever legt den Rahmen an und liefert
-- Position/Entfernung, meldet den Zustand aber immer als Invalid → Blizzards Mixin blendet ihn auf Alpha 0
-- (gemessen 04.12.; CVar showInGameNavigation fehlt in Forever). Die öffentliche Mixin-Methode
-- SetTargetAlphaForState gibt Invalid eine sichtbare Deckkraft; ohne gültige Bildschirmposition bleibt er trotzdem 0.
-- Blizzard liest den Wert erst am Ende seines OnUpdate (UpdateAlpha) – Entfernung/Position laufen davor sauber.
---------------------------------------------------------------------------

function CF:UpdateNavPoint()
    local f = SuperTrackedFrame
    if not (f and f.SetTargetAlphaForState) then
        if not self.navWait and EventUtil and EventUtil.ContinueOnAddOnLoaded then
            self.navWait = true
            EventUtil.ContinueOnAddOnLoaded("Blizzard_QuestNavigation", function() CF:UpdateNavPoint() end)
        end
        return
    end
    local invalid = Enum.NavigationState and Enum.NavigationState.Invalid or 0
    local on = ns.db.comfort.navPoint ~= false
    if on then
        ns:Try("comfort.navPoint", f.SetTargetAlphaForState, f, invalid, 1)
        self.navSet = true
    elseif self.navSet then
        -- nur zurücksetzen, wenn wir es gesetzt haben (Blizzard-Standard für Invalid = 0)
        ns:Try("comfort.navPoint", f.SetTargetAlphaForState, f, invalid, 0)
        self.navSet = nil
    end
end

function CF:Init()
    if not self.ev then
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_REGEN_DISABLED",
                "TRAIT_CONFIG_UPDATED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        local pending
        ev:SetScript("OnEvent", function(_, event, unit)
            if event == "PLAYER_REGEN_DISABLED" then
                if CF.kbActive then CF:SetKeybindMode(false) end
                return
            end
            if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
                CF:UpdateMouseoverCast()
                return
            end
            if event == "PLAYER_SPECIALIZATION_CHANGED" and unit and unit ~= "player" then return end
            if pending then return end
            pending = true
            C_Timer.After(0.5, function()
                pending = false
                CF:CheckSpecProfile()
            end)
        end)
        self.ev = ev
        -- Was ist neu
        local last = ns.global.lastVersion
        if ns.VERSION ~= "" and last ~= ns.VERSION then
            if last then
                ns:Print(L["Aktualisiert auf %s – was neu ist: /zyui neu"], ns.VERSION)
            end
            ns.global.lastVersion = ns.VERSION
        end
        C_Timer.After(1, function() CF:CheckSpecProfile() end)
    end
    self:ApplySettings()
end

function CF:ApplySettings()
    if not InCombatLockdown() then ns:Try("comfort.windows", self.HookWindows, self) end
    self:MinimapButton()
    self:ShowGrid(not ns:Locked())
    self:UpdateMouseoverCast()
    self:UpdateNavPoint()
end
