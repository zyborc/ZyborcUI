-- ZyborcUI – Kleinteile, die man ständig sieht: Kontextmenüs (Blizzard_Menu), eigene Buffs/Debuffs
-- oben rechts, Bestätigungsfenster, Spielmenü (Esc), Bereitschaftscheck, Würfelfenster, Questtracker,
-- Fehlertext. Alles nur Optik über ns.Undo (live schaltbar), Gruppen in ns.db.skins.

local _, ns = ...
local T = ns.Theme
local C = T.color
local rgba = ns.rgba
local W = ns.W
local Skins = ns.Skins
local K = Skins.kit
local SW = ns.SkinsWindows
local ext, hide, own, hideTextures, backdrop, styleFont = K.ext, K.hide, K.own, K.hideTextures, K.backdrop, K.styleFont

local UI = {}
ns.SkinsUI = UI

local usable = SW.Usable
local nameOf = SW.NameOf
local function isType(o, t)
    if not usable(o) then return false end
    local ok, is = pcall(o.IsObjectType, o, t)
    return ok and is or false
end

---------------------------------------------------------------------------
-- Kontextmenüs (seit 11.0 alles Blizzard_Menu: Rechtsklick auf Spieler, Chatnamen, Auswahlfelder)
---------------------------------------------------------------------------

local function isMenuArt(tex)
    local ok, atlas = pcall(tex.GetAtlas, tex)
    if ok and type(atlas) == "string" then
        local a = atlas:lower()
        return a:find("dropdown%-bg") or a:find("menu%-bg") or a:find("common%-dropdown") and not a:find("check")
            and not a:find("radio")
    end
    local okT, file = pcall(tex.GetTexture, tex)
    return okT and type(file) == "string" and file:lower():find("tooltip") and true or false
end

-- Menüzeilen selbst bleiben unangetastet: Blizzards Menü-Compositor verbietet Addons SetFont & Co.
-- auf seinen Elementen ("Use of function 'SetFont' is disallowed", gemessen 23.11.).

local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local STRATA_INDEX = {}
for i, v in ipairs(STRATA) do STRATA_INDEX[v] = i end

local function skinMenu(menu)
    if not usable(menu) then return end
    -- Hintergrund: Blizzard-Grafik am Menü selbst und an Nicht-Knopf-Kindern (Stil-Rahmen)
    for _, r in ipairs({ menu:GetRegions() }) do
        if isType(r, "Texture") and isMenuArt(r) then hide(r) end
    end
    for _, child in ipairs({ menu:GetChildren() }) do
        if not isType(child, "Button") then
            for _, r in ipairs({ child:GetRegions() }) do
                if isType(r, "Texture") and isMenuArt(r) then hide(r) end
            end
            if child.NineSlice then hide(child.NineSlice) end
        end
    end
    if menu.NineSlice then hide(menu.NineSlice) end
    local bd = backdrop(menu, { C.bg[1], C.bg[2], C.bg[3], 0.97 }, C.borderHi)
    -- Blizzard setzt die Ebene des Menüs beim Öffnen neu → unsere Fläche lag darüber (Schrift kaum lesbar).
    -- Deshalb eine Darstellungsschicht (Strata) unter das Menü, dort ganz nach oben.
    local strata = menu:GetFrameStrata()
    local idx = STRATA_INDEX[strata]
    if idx and idx > 1 then
        bd:SetFrameStrata(STRATA[idx - 1])
        bd:SetFrameLevel(9000)
    end
    local e = ext(menu)
    if not e.line then
        e.line = own(bd:CreateTexture(nil, "BORDER", nil, 3))
        ns.AccentPaint(e.line, "SetColorTexture")
        e.line:SetPoint("TOPLEFT", 1, -1)
        e.line:SetPoint("TOPRIGHT", -1, -1)
        e.line:SetHeight(2)
    end
    Skins:DumpObject(menu, "Menu")
end

function UI:HookMenus()
    if self.menusHooked or not (Menu and Menu.GetManager) then return end
    local ok, mgr = pcall(Menu.GetManager)
    if not ok or not mgr then return end
    self.menusHooked = true
    local function onOpen()
        if not K.wanted("menus") then return end
        local okM, menu = pcall(mgr.GetOpenMenu, mgr)
        if okM and menu then K.inGroup("menus", skinMenu, menu) end
    end
    for _, m in ipairs({ "OpenMenu", "OpenContextMenu" }) do
        if type(mgr[m]) == "function" then hooksecurefunc(mgr, m, onOpen) end
    end
    -- Untermenüs: jedes Menü-Frame, das sichtbar wird, prüfen
    if type(mgr.AcquireMenu) == "function" then
        hooksecurefunc(mgr, "AcquireMenu", function()
            C_Timer.After(0, function()
                if not K.wanted("menus") then return end
                local okM, menu = pcall(mgr.GetOpenMenu, mgr)
                if okM and menu then K.inGroup("menus", skinMenu, menu) end
            end)
        end)
    end
    if MenuTemplateMixin and type(MenuTemplateMixin.OnShow) == "function" then
        -- (Mixin-Methoden werden beim Erzeugen kopiert; Hook greift nur für neue Menüs)
        pcall(hooksecurefunc, MenuTemplateMixin, "OnShow", function(menu)
            if K.wanted("menus") then K.inGroup("menus", skinMenu, menu) end
        end)
    end
end

-- Alte Dropdowns (UIDropDownMenu, falls Forever sie noch nutzt)
local function skinOldDropDownLists()
    for i = 1, (UIDROPDOWNMENU_MAXLEVELS or 3) do
        local list = _G["DropDownList" .. i]
        if list then
            hide(_G["DropDownList" .. i .. "Backdrop"])
            hide(_G["DropDownList" .. i .. "MenuBackdrop"])
            if list.NineSlice then hide(list.NineSlice) end
            backdrop(list, { C.bg[1], C.bg[2], C.bg[3], 0.97 }, C.borderHi)
        end
    end
end

Skins:RegisterGroup("menus", function()
    UI:HookMenus()
    skinOldDropDownLists()
end)

---------------------------------------------------------------------------
-- Eigene Buffs/Debuffs oben rechts (BuffFrame/DebuffFrame): Kachel-Stil, Mono-Restzeit
---------------------------------------------------------------------------

local function auraButtons(frame)
    local list = {}
    if not frame then return list end
    if type(frame.auraFrames) == "table" then
        for _, b in pairs(frame.auraFrames) do list[#list + 1] = b end
    end
    local container = frame.AuraContainer
    if container then
        for _, b in ipairs({ container:GetChildren() }) do list[#list + 1] = b end
    end
    if #list == 0 then
        for _, b in ipairs({ frame:GetChildren() }) do if b.Icon then list[#list + 1] = b end end
    end
    -- klassische Namen
    for _, prefix in ipairs({ "BuffButton", "DebuffButton", "TempEnchant" }) do
        for i = 1, 40 do
            local b = _G[prefix .. i]
            if not b then break end
            list[#list + 1] = b
        end
    end
    return list
end

local function styleAura(b)
    if not usable(b) or ext(b).aura then return end
    local icon = b.Icon or b.icon or (nameOf(b) and _G[nameOf(b) .. "Icon"])
    if not (icon and icon.SetTexCoord) then return end
    ext(b).aura = true
    K.texCoord(icon, 0.08, 0.92, 0.08, 0.92)
    for _, key in ipairs({ "IconMask", "Mask", "CircleMask" }) do K.unmask(icon, b[key]) end
    local e = ext(b)
    e.frameBg = own(CreateFrame("Frame", nil, b))
    e.frameBg:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
    e.frameBg:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
    e.frameBg:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1))
    e.panel = W.Panel(e.frameBg, C.barBg, C.borderHi)
    local dur = b.Duration or (nameOf(b) and _G[nameOf(b) .. "Duration"])
    if dur then styleFont(dur, "monoBold", 10, C.text) end
    local count = b.Count or (b.count) or (nameOf(b) and _G[nameOf(b) .. "Count"])
    if count and count.SetFont then styleFont(count, "monoBold", 11, C.text) end
end

function UI:StyleBuffs()
    if not K.wanted("buffs") then return end
    for _, frame in ipairs({ BuffFrame, DebuffFrame }) do
        for _, b in ipairs(auraButtons(frame)) do K.inGroup("buffs", styleAura, b) end
    end
end

Skins:RegisterGroup("buffs", function()
    UI:StyleBuffs()
    if UI.buffsHooked then return end
    UI.buffsHooked = true
    Skins:Dump("BuffFrame")
    for _, frame in ipairs({ BuffFrame, DebuffFrame }) do
        if frame then
            for _, m in ipairs({ "UpdateAuraButtons", "Update", "UpdateGridLayout" }) do
                if type(frame[m]) == "function" then pcall(hooksecurefunc, frame, m, function() UI:StyleBuffs() end) end
            end
        end
    end
    if type(BuffFrame_Update) == "function" then hooksecurefunc("BuffFrame_Update", function() UI:StyleBuffs() end) end
end)

---------------------------------------------------------------------------
-- Bestätigungen, Spielmenü, Bereitschaftscheck, Würfeln, Gruppensuche-Einladung
---------------------------------------------------------------------------

local function skinDialog(frame)
    if not usable(frame) or not frame.GetRegions then return end
    if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return end
    if ext(frame).dialog then
        SW.SkinTree(frame, 3)
        SW.FlatButtons(frame, 3)
        return
    end
    ext(frame).dialog = true
    hideTextures(frame)
    for _, key in ipairs({ "NineSlice", "Bg", "BG", "Background" }) do hide(frame[key]) end
    local border = frame.Border
    if border and border.GetRegions then
        hideTextures(border)
        hide(border.Bg)
        if border.NineSlice then hide(border.NineSlice) end
    end
    local header = frame.Header
    if header and header.GetRegions then
        hideTextures(header)
        styleFont(header.Text, "bold", 13, C.gold)
    end
    K.goldLine(backdrop(frame, { C.bg[1], C.bg[2], C.bg[3], 0.97 }, C.borderHi))
    local text = frame.text or frame.Text or (nameOf(frame) and _G[nameOf(frame) .. "Text"])
    if text and text.SetFont then styleFont(text, "text", 13, C.text) end
    SW.SkinTree(frame, 3)
    -- übrige Knöpfe (z. B. rote "Abbrechen"-Knöpfe der Bestätigungen) flach
    SW.FlatButtons(frame, 3)
end

local DIALOGS = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "GameMenuFrame", "ReadyCheckFrame",
    "ReadyCheckListenerFrame", "LFGDungeonReadyDialog", "LFGDungeonReadyStatus", "LFGInvitePopup", "GroupLootFrame1",
    "GroupLootFrame2", "GroupLootFrame3", "GroupLootFrame4", "RolePollPopup", "PVPReadyDialog", "LFDRoleCheckPopup",
    "BonusRollFrame" }

function UI:SkinDialogs()
    for _, name in ipairs(DIALOGS) do
        local f = _G[name]
        if f then
            K.inGroup("popups", skinDialog, f)
            local e = ext(f)
            if not e.showHook then
                e.showHook = true
                Skins:Dump(name)
                f:HookScript("OnShow", function(self)
                    if K.wanted("popups") then K.inGroup("popups", skinDialog, self) end
                end)
            end
        end
    end
    -- Würfelfenster im neuen Behälter (GroupLootContainer)
    if GroupLootContainer then
        for _, child in ipairs({ GroupLootContainer:GetChildren() }) do K.inGroup("popups", skinDialog, child) end
    end
    -- Fehlertext (rot, Mitte oben) in Noto Sans
    if UIErrorsFrame and UIErrorsFrame.GetFont then
        K.inGroup("popups", function()
            local _, size, flags = UIErrorsFrame:GetFont()
            ns.Undo.Change(UIErrorsFrame, "font", function(o) o:SetFont(T.font.bold, size or 15, flags or "") end)
        end)
    end
end

Skins:RegisterGroup("popups", function()
    UI:SkinDialogs()
    if UI.popupsHooked then return end
    UI.popupsHooked = true
    if type(GroupLootContainer_AddFrame) == "function" then
        hooksecurefunc("GroupLootContainer_AddFrame", function(_, frame)
            if K.wanted("popups") then K.inGroup("popups", skinDialog, frame) end
        end)
    end
end)

---------------------------------------------------------------------------
-- Questtracker: flache Kopfzeilen mit Akzent-Linie, flache Fortschrittsbalken
---------------------------------------------------------------------------

local function flatBar(sb)
    if not isType(sb, "StatusBar") or ext(sb).flat then return end
    ext(sb).flat = true
    ns.Undo.Change(sb, "statusbar", function(o)
        o:SetStatusBarTexture(T.flat)
        o:GetStatusBarTexture():SetVertexColor(rgba(C.gold))
    end)
    for _, r in ipairs({ sb:GetRegions() }) do
        if isType(r, "Texture") and r ~= sb:GetStatusBarTexture() then hide(r) end
    end
    backdrop(sb, C.barBg, C.border)
    for _, k in ipairs({ "Label", "Text", "Value" }) do
        if sb[k] and sb[k].SetFont then styleFont(sb[k], "monoBold", 10, C.text) end
    end
end

local function styleHeader(h)
    if not h or ext(h).header then return end
    ext(h).header = true
    hide(h.Background)
    styleFont(h.Text, "bold", 13, C.gold)
    local e = ext(h)
    e.line = own(h:CreateTexture(nil, "ARTWORK"))
    ns.AccentPaint(e.line, "SetColorTexture", 0.55)
    e.line:SetHeight(1)
    e.line:SetPoint("BOTTOMLEFT", 0, 2)
    e.line:SetPoint("BOTTOMRIGHT", -4, 2)
end

local function walkTracker(f, depth)
    if not usable(f) or depth < 0 then return end
    if f.Header and f.Header.Text then styleHeader(f.Header) end
    for _, child in ipairs({ f:GetChildren() }) do
        if isType(child, "StatusBar") then
            flatBar(child)
        elseif child.Bar and isType(child.Bar, "StatusBar") then
            flatBar(child.Bar)
            walkTracker(child, depth - 1)
        else
            walkTracker(child, depth - 1)
        end
    end
end

function UI:StyleTracker()
    if not K.wanted("tracker") then return end
    local tracker = ObjectiveTrackerFrame or QuestWatchFrame or WatchFrame
    if not tracker then return end
    K.inGroup("tracker", walkTracker, tracker, 6)
end

local trackerPending
local function trackerSoon()
    if trackerPending then return end
    trackerPending = true
    C_Timer.After(0.2, function()
        trackerPending = false
        UI:StyleTracker()
    end)
end

Skins:RegisterGroup("tracker", function()
    UI:StyleTracker()
    if UI.trackerHooked then return end
    UI.trackerHooked = true
    Skins:Dump("ObjectiveTrackerFrame")
    local tracker = ObjectiveTrackerFrame
    if tracker then
        for _, m in ipairs({ "Update", "UpdateHeight", "MarkDirty" }) do
            if type(tracker[m]) == "function" then pcall(hooksecurefunc, tracker, m, trackerSoon) end
        end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "TRACKED_ACHIEVEMENT_UPDATE", "SCENARIO_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", trackerSoon)
end)

---------------------------------------------------------------------------
-- Blizzards Schadensmesser (seit Midnight): Fenster finden (globale Namen mit "DamageMeter"), Fläche + Akzent-Linie,
-- flache Balken (Farbe setzt Blizzard weiter selbst, z. B. Klassenfarbe), Noto/Mono-Schrift. Einträge kommen aus
-- einem Pool und wechseln laufend → solange sichtbar, alle 0,5 s neue Einträge nachziehen (je Teil nur einmal).
-- Was gefunden wurde, landet in ZyborcUIDB.global.status.meter (zum Nachbessern).
---------------------------------------------------------------------------

local function meterFrames()
    local list, names = {}, {}
    for k, v in pairs(_G) do
        if type(k) == "string" and (k:find("^DamageMeter") or k:find("DamageMeterSession")) and type(v) == "table"
            and v.GetObjectType and SW.Usable(v) then
            local okT, t = pcall(v.GetObjectType, v)
            if okT and (t == "Frame" or t == "Button") then
                list[#list + 1] = v
                names[#names + 1] = k
            end
        end
    end
    table.sort(names)
    return list, names
end

local function flatMeterBar(sb)
    local e = ext(sb)
    ns.Undo.Change(sb, "statusbar", function(o) o:SetStatusBarTexture(T.flat) end)
    if not e.meter then
        e.meter = true
        local fill = sb:GetStatusBarTexture()
        for _, r in ipairs({ sb:GetRegions() }) do
            if isType(r, "Texture") and r ~= fill then hide(r) end
        end
        backdrop(sb, C.barBg, C.border)
    end
    for _, r in ipairs({ sb:GetRegions() }) do
        if isType(r, "FontString") then
            local okT, txt = pcall(r.GetText, r)
            local numeric = okT and type(txt) == "string" and not ns.isSecret(txt) and txt:find("^[%d%s%.,%(%)KkMm%%/]+$")
            styleFont(r, numeric and "monoBold" or "bold", 11, C.text)
        end
    end
end

local function walkMeter(f, depth)
    if not SW.Usable(f) or depth < 0 then return end
    if isType(f, "StatusBar") then flatMeterBar(f) end
    -- Eintrag mit .Icon (Frame mit .Icon-Textur): eckig zuschneiden, dünner Rand
    local ic = f.Icon
    if ic and not isType(ic, "Texture") and ic.Icon and isType(ic.Icon, "Texture") and not ext(ic).meterIcon then
        ext(ic).meterIcon = true
        K.texCoord(ic.Icon, 0.08, 0.92, 0.08, 0.92)
        backdrop(ic, C.barBg, C.border)
    end
    for _, r in ipairs({ f:GetRegions() }) do
        if isType(r, "FontString") and not ext(r).meterFont then
            ext(r).meterFont = true
            local _, size = r:GetFont()
            styleFont(r, "bold", math.max(10, math.floor((size or 11) + 0.5)), nil)
        end
    end
    for _, child in ipairs({ f:GetChildren() }) do walkMeter(child, depth - 1) end
end

-- Kopf-Knöpfe (Menü-Pfeil, Modus, Zahnrad, Zurücksetzen): Blizzards gelbe Kacheln entsättigt in ZyborcUI-Grau,
-- beim Überfahren in Akzentfarbe. Symbole bleiben erhalten.
local function tintMeterButton(btn)
    local e = ext(btn)
    if e.meterTint then return end
    e.meterTint = true
    local texs = {}
    for _, r in ipairs({ btn:GetRegions() }) do
        if isType(r, "Texture") and r ~= (btn.GetHighlightTexture and btn:GetHighlightTexture()) then texs[#texs + 1] = r end
    end
    local function paint(col)
        for _, t in ipairs(texs) do
            ns.Undo.Change(t, "vertex", function(o)
                if o.SetDesaturated then o:SetDesaturated(true) end
                o:SetVertexColor(col[1], col[2], col[3], 1)
            end, "meterTint", function(o)
                if o.SetDesaturated then o:SetDesaturated(false) end
                o:SetVertexColor(1, 1, 1, 1)
            end)
        end
    end
    paint(C.textDim)
    btn:HookScript("OnEnter", function() if K.wanted("meter") then K.inGroup("meter", paint, C.gold) end end)
    btn:HookScript("OnLeave", function() if K.wanted("meter") then K.inGroup("meter", paint, C.textDim) end end)
end

local function hasStatusBar(f, depth)
    if depth < 0 then return false end
    if isType(f, "StatusBar") then return true end
    for _, c in ipairs({ f:GetChildren() }) do if hasStatusBar(c, depth - 1) then return true end end
    return false
end

local function tintMeterButtons(f, depth)
    if not SW.Usable(f) or depth < 0 then return end
    for _, c in ipairs({ f:GetChildren() }) do
        if SW.Usable(c) and not hasStatusBar(c, 3) then
            if isType(c, "Button") then tintMeterButton(c) end
            tintMeterButtons(c, depth - 1)
        end
    end
end

-- Teile eines Sitzungsfensters (DamageMeterSessionWindowN, gemessen 24.11.): .Header (Atlas ui-damagemeters-header-bar),
-- .MinimizeButton, .SettingsDropdown(.Icon), .SessionDropdown(.Background/.Arrow/.SessionName/.ResetButton),
-- .DamageMeterTypeDropdown(.Arrow/.TypeName), .MinimizeContainer(.Background/.ScrollBox/.ScrollBar/.SourceWindow)
local function skinMeterSession(w)
    local e = ext(w)
    if not e.session then
        e.session = true
        hide(w.Header)
        local hb = own(w:CreateTexture(nil, "BACKGROUND", nil, -6))
        hb:SetColorTexture(C.bgLight[1], C.bgLight[2], C.bgLight[3], 0.95)
        hb:SetPoint("TOPLEFT", 1, -1)
        hb:SetPoint("TOPRIGHT", -1, -1)
        hb:SetHeight(24)
        local line = own(w:CreateTexture(nil, "BORDER", nil, 2))
        ns.AccentPaint(line, "SetColorTexture", 0.45)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", hb, "BOTTOMLEFT")
        line:SetPoint("TOPRIGHT", hb, "BOTTOMRIGHT")
        e.headerBg, e.headerLine = hb, line
        local mc = w.MinimizeContainer
        if mc then
            hide(mc.Background)
            local sw = mc.SourceWindow
            if sw then
                hide(sw.Background)
                K.goldLine(backdrop(sw, { C.bg[1], C.bg[2], C.bg[3], 0.96 }, C.borderHi))
            end
        end
        -- Kopf-Knöpfe
        if w.MinimizeButton then SW.SkinGlyphButton(w.MinimizeButton, "–") end
        local sd = w.SessionDropdown
        if sd then
            hide(sd.Background)
            local chip = backdrop(sd, C.bg, C.border, 1)
            sd:HookScript("OnEnter", function() chip.panel:SetBorderColor(rgba(C.gold)) end)
            sd:HookScript("OnLeave", function() chip.panel:SetBorderColor(rgba(C.border)) end)
            if sd.SessionName then styleFont(sd.SessionName, "monoBold", 10, C.gold) end
        end
        local td = w.DamageMeterTypeDropdown
        if td and td.TypeName then styleFont(td.TypeName, "bold", 12, C.gold) end
    end
    -- Symbole grau/golden (Zahnrad, Pfeile, Zurücksetzen)
    for _, b in ipairs({ w.SettingsDropdown, w.SessionDropdown, w.DamageMeterTypeDropdown,
            w.SessionDropdown and w.SessionDropdown.ResetButton }) do
        if b then tintMeterButton(b) end
    end
end

local function skinMeterWindow(f)
    local name = nameOf(f) or ""
    if name == "DamageMeter" then
        -- Behälter (Bearbeitungsmodus): keine eigene Fläche, die Sitzungsfenster tragen sie
        walkMeter(f, 7)
        return
    end
    if not ext(f).meterWindow then
        ext(f).meterWindow = true
        hideTextures(f)
        for _, key in ipairs({ "NineSlice", "Bg", "Background", "Border" }) do
            if f[key] and f[key].SetAlpha then hide(f[key]) end
        end
        K.goldLine(backdrop(f, { C.bg[1], C.bg[2], C.bg[3], 0.9 }, C.border))
        Skins:DumpObject(f, "DamageMeter:" .. (nameOf(f) or "?"))
    end
    SW.SkinTree(f, 4)
    if name:find("^DamageMeterSessionWindow") then skinMeterSession(f) else tintMeterButtons(f, 3) end
    walkMeter(f, 7)
end

function UI:SkinMeter()
    if not K.wanted("meter") then return end
    local list, names = meterFrames()
    ns.global.status = ns.global.status or {}
    ns.global.status.meter = { date("%H:%M:%S"), #names > 0 and table.concat(names, ", ") or "keine DamageMeter-Fenster gefunden" }
    for _, f in ipairs(list) do K.inGroup("meter", skinMeterWindow, f) end
    self.meterFound = #list > 0
end

local meterAcc = 0
local meterTicker = CreateFrame("Frame")
meterTicker:SetScript("OnUpdate", function(_, elapsed)
    meterAcc = meterAcc + elapsed
    if meterAcc < 0.5 then return end
    meterAcc = 0
    if not (UI.meterFound and K.wanted("meter")) then return end
    for _, f in ipairs((meterFrames())) do
        if f:IsVisible() then K.inGroup("meter", walkMeter, f, 7) end
    end
end)

Skins:RegisterGroup("meter", function()
    UI:SkinMeter()
    if UI.meterHooked then return end
    UI.meterHooked = true
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function(_, event, addon)
        if event == "PLAYER_ENTERING_WORLD" or (type(addon) == "string" and addon:find("DamageMeter")) then
            C_Timer.After(1, function() UI:SkinMeter() end)
        end
    end)
end)
