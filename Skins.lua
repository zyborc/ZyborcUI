-- ZyborcUI – Blizzard-Fenster im ZyborcUI-Stil einkleiden (Taschen, Charakterfenster, Aktionsleisten, Beute,
-- Mikromenü, Taschenleiste, Erfahrungsleiste).
--
-- Nur Optik: Blizzard-Texturen werden unsichtbar (SetAlpha 0), darunter liegt unsere Fläche mit
-- dünnem Rahmen. Logik, Klicks und sichere Knöpfe bleiben unberührt (kein Taint):
--   * keine eigenen Felder in Blizzard-Tabellen schreiben – unsere Zusätze liegen in `extras`
--   * nur hooksecurefunc / HookScript, nie Blizzard-Funktionen ersetzen
-- Beim ersten Einkleiden wird der Aufbau des Fensters in ZyborcUIDB.dumps gespeichert (Auswertung).

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local rgba = ns.rgba

local Skins = ns:RegisterModule("Skins", {}, "skins")
local extras = setmetatable({}, { __mode = "k" })   -- [Blizzard-Objekt] = { unsere Zusätze }
local Undo = ns.Undo

-- Jede Leiste/jedes Fenster ist eine eigene Gruppe (ns.db.skins[gruppe]) und lässt sich live
-- aus- und einschalten: Änderungen an Blizzard-Objekten laufen über ns.Undo (Original wird gemerkt).
local GROUP_KEYS = { "character", "bags", "actionbars", "loot", "micro", "xp", "swing", "cdm", "castbar" }
local function wanted(group)
    return ns.db and ns:ModuleEnabled(Skins) and ns.db.skins[group] and true or false
end
-- Funktion in einer Gruppe ausführen – nur, wenn die Gruppe eingeschaltet ist
local function inGroup(group, fn, ...)
    if not wanted(group) then return end
    return Undo.Run("skins." .. group, fn, ...)
end
Skins.inGroup = inGroup

local function ext(obj)
    local e = extras[obj]
    if not e then
        e = {}
        extras[obj] = e
    end
    return e
end

local hide = Undo.Hide
local own = Undo.Own

-- Alle Texturen eines Rahmens (nicht seiner Kinder) unsichtbar, außer `keep`.
local function hideTextures(frame, keep)
    if not (frame and frame.GetRegions) then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") and not (keep and keep[r]) then hide(r) end
    end
end

-- Weitere rückgängig machbare Änderungen
local function texCoord(tex, l, r, t, b)
    if tex and tex.SetTexCoord then Undo.Change(tex, "texcoord", function(o) o:SetTexCoord(l, r, t, b) end) end
end

local function repoint(region, fn)
    if region and region.ClearAllPoints then
        Undo.Change(region, "points", function(o) o:ClearAllPoints(); fn(o) end)
    end
end

-- Blizzard-Textur durch Farbfläche ersetzen (Farbe wird bei jedem Anwenden gelesen → Akzent live)
local function recolor(tex, color, alpha)
    if tex and tex.SetColorTexture then
        Undo.Change(tex, "texture", function(o) o:SetColorTexture(color[1], color[2], color[3], alpha or color[4] or 1) end)
    end
end

local function vertex(tex, color, alpha)
    if tex and tex.SetVertexColor then
        Undo.Change(tex, "vertex", function(o) o:SetVertexColor(color[1], color[2], color[3], alpha or color[4] or 1) end)
    end
end

local function hasMask(tex, mask)
    if not (tex.GetNumMaskTextures and tex.GetMaskTexture) then return true end
    for i = 1, tex:GetNumMaskTextures() do
        if tex:GetMaskTexture(i) == mask then return true end
    end
    return false
end

local function unmask(tex, mask)
    if not (tex and mask and tex.RemoveMaskTexture) or not hasMask(tex, mask) then return end
    Undo.Change(tex, "mask", function(o) o:RemoveMaskTexture(mask) end, mask, function(o) o:AddMaskTexture(mask) end)
end

-- Unsere Fläche hinter einem Blizzard-Rahmen: rund (Radius nach Größe), Rand als Linie – wie die eigenen Fenster
-- (Einstellungen, Chat). bd.panel behält die alte Schnittstelle (bg:SetColorTexture, SetBorderColor).
local function backdrop(frame, bg, border, inset)
    local e = ext(frame)
    if e.bd then return e.bd end
    local bd = CreateFrame("Frame", nil, frame)
    inset = inset or 0
    bd:SetPoint("TOPLEFT", inset, -inset)
    bd:SetPoint("BOTTOMRIGHT", -inset, inset)
    bd:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    local w, h = ns.CK.SafeSize(frame)   -- Größe kann geheim sein → 0 (kleiner Radius)
    local r = ns.CK.RadiusFor(w - 2 * inset, h - 2 * inset)
    bd.panel = ns.CK.Panel(bd, bg or { C.bg[1], C.bg[2], C.bg[3], 0.96 }, border or C.borderHi, r)
    bd.radius = r
    e.bd = own(bd)
    return bd
end

-- Fenster-Fläche hervorheben: früher Akzent-Linie oben, jetzt weicher Schatten wie bei den eigenen Fenstern
local function goldLine(bd)
    if bd.fuiShadow then return end
    bd.fuiShadow = true
    ns.CK.Shadow(bd, bd.radius or 12, 24, 0.45, -6)
end

local function styleFont(fs, kind, size, color)
    if not (fs and fs.SetFont) then return end
    local _, _, flags = fs:GetFont()
    Undo.Change(fs, "font", function(o)
        o:SetFont(T.font[kind], size, flags or "")
        if color then o:SetTextColor(rgba(color)) end
    end)
end

---------------------------------------------------------------------------
-- Bauplan speichern (für die Auswertung, je Fenster einmal)
---------------------------------------------------------------------------

local function dumpFrame(root, maxLines)
    local out = {}
    local function label(obj)
        local ok, n = pcall(obj.GetDebugName, obj)
        if ok and n then return n end
        return tostring(obj:GetName() or "?")
    end
    local function walk(f, depth)
        if #out >= maxLines then return end
        local ind = string.rep("  ", depth)
        local okS, shown = pcall(f.IsShown, f)
        local w, h = f:GetSize()
        out[#out + 1] = string.format("%s%s [%s] shown=%s %dx%d", ind, label(f), f:GetObjectType(), tostring(okS and shown),
            math.floor((w or 0) + 0.5), math.floor((h or 0) + 0.5))
        for _, r in ipairs({ f:GetRegions() }) do
            if #out >= maxLines then return end
            local t = r:GetObjectType()
            local extra = ""
            if t == "Texture" then
                local okA, atlas = pcall(r.GetAtlas, r)
                local okT, tex = pcall(r.GetTexture, r)
                extra = " atlas=" .. tostring(okA and atlas or nil) .. " tex=" .. tostring(okT and tex or nil)
                    .. " layer=" .. tostring((r:GetDrawLayer()))
            elseif t == "FontString" then
                local okT, txt = pcall(r.GetText, r)
                extra = " text=" .. ((okT and type(txt) == "string") and txt:sub(1, 30) or "?")
            end
            out[#out + 1] = ind .. "  · " .. label(r) .. " [" .. t .. "]" .. extra
        end
        if depth < 4 then
            for _, child in ipairs({ f:GetChildren() }) do walk(child, depth + 1) end
        end
    end
    pcall(walk, root, 0)
    return out
end

function Skins:Dump(name, force)
    local f = _G[name]
    if not f then return nil end
    -- Baupläne nur im Entwicklermodus (/zyui dev) – sonst bleibt die Datei klein
    if not (ns.global.dev or force) then return nil end
    ns.global.dumps = ns.global.dumps or {}
    if ns.global.dumps[name] and not force then return ns.global.dumps[name] end
    ns.global.dumps[name] = dumpFrame(f, 600)
    return ns.global.dumps[name]
end

---------------------------------------------------------------------------
-- Bausteine: Fenster, Schließen-Knopf, Reiter, Gegenstandsknopf
---------------------------------------------------------------------------

local function skinClose(btn)
    if not btn or ext(btn).done then return end
    ext(btn).done = true
    hideTextures(btn)
    local x = own(W.Text(btn, "bold", 16, nil, C.textDim))
    x:SetPoint("CENTER")
    x:SetText("×")
    btn:HookScript("OnEnter", function() x:SetTextColor(rgba(C.gold)) end)
    btn:HookScript("OnLeave", function() x:SetTextColor(rgba(C.textDim)) end)
end

local WINDOW_PARTS = { "NineSlice", "Bg", "Background", "TitleBg", "TopTileStreaks", "PortraitContainer", "portrait", "Portrait",
    "PortraitFrame", "BorderFrame" }

local function skinWindow(frame)
    if not frame or ext(frame).window then return end
    ext(frame).window = true
    hideTextures(frame)
    for _, key in ipairs(WINDOW_PARTS) do hide(frame[key]) end
    local name = frame:GetName()
    if name then
        for _, suffix in ipairs({ "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopTileStreaks" }) do hide(_G[name .. suffix]) end
    end
    -- 3 px nach außen: Blizzards Rahmen lag über dem Inhaltsrand – ohne ihn klebte der Inhalt an der Kante (Zauberbuch)
    goldLine(backdrop(frame, nil, nil, -3))
    local title = frame.TitleText or (frame.TitleContainer and frame.TitleContainer.TitleText) or (name and _G[name .. "TitleText"])
    styleFont(title, "bold", 12, C.gold)
    skinClose(frame.CloseButton or frame.ClosePanelButton or (name and _G[name .. "CloseButton"]))
end

-- Innenflächen (Inset): Rahmen weg, leicht abgesetzter Hintergrund
local function skinInset(frame)
    if not frame or ext(frame).inset then return end
    ext(frame).inset = true
    hideTextures(frame)
    hide(frame.NineSlice)
    hide(frame.Bg)
    backdrop(frame, { 0, 0, 0, 0.25 }, C.border)
end

-- Symbol eines Reiters (Zauberbuch-Schulen u. ä.): .Icon, …Icon oder eine Normal-Textur mit Symbol-Datei (keine Atlas-Kachel)
local function tabIcon(tab)
    local name = tab.GetName and tab:GetName()
    if type(name) ~= "string" then name = nil end
    local icon = tab.Icon or tab.icon or (name and _G[name .. "Icon"])
    if icon and icon.IsObjectType and icon:IsObjectType("Texture") then
        -- leeres .Icon (z. B. Talent-Reiter Primary/Secondary, gemessen 27.11.) zählt nicht als Symbol
        local okA, atlas = pcall(icon.GetAtlas, icon)
        local okT, file = pcall(icon.GetTexture, icon)
        if (okA and atlas) or (okT and file) then return icon end
        return nil
    end
    local n = tab.GetNormalTexture and tab:GetNormalTexture()
    if n then
        local okA, atlas = pcall(n.GetAtlas, n)
        local okT, file = pcall(n.GetTexture, n)
        if not (okA and atlas) and okT and (type(file) == "number"
            or (type(file) == "string" and file:lower():find("icons", 1, true))) then
            return n
        end
    end
end

local function skinTab(tab)
    if not tab then return end
    if not ext(tab).tab then
        ext(tab).tab = true
        local icon = tabIcon(tab)
        local own = tab.Icon or tab.icon
        hideTextures(tab, (icon or own) and { [icon or own] = true } or nil)
        if not icon then hide(tab.GetNormalTexture and tab:GetNormalTexture()) end
        ext(tab).tabBd = backdrop(tab, C.bgLight, C.border, 3)
        local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
        styleFont(fs, "bold", 11)
    end
    -- Symbol (kann erst später gesetzt werden, z. B. beim Öffnen des Zauberbuchs): sichtbar und eckig zugeschnitten.
    -- Rahmen bei jedem Aufruf neu: eng um ein vorhandenes Symbol (Kachel), sonst um den Text-Reiter.
    local icon = tabIcon(tab)
    local bd = ext(tab).tabBd
    if bd and ext(tab).tabIconMode ~= (icon and true or false) then
        ext(tab).tabIconMode = icon and true or false
        bd:ClearAllPoints()
        if icon then
            bd:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
            bd:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        else
            bd:SetPoint("TOPLEFT", 3, -6)
            bd:SetPoint("BOTTOMRIGHT", -3, 3)
        end
    end
    if icon then
        Undo.Change(icon, "alpha", function(o) o:SetAlpha(1) end)
        texCoord(icon, 0.08, 0.92, 0.08, 0.92)
    end
end

-- Einfacher Knopf (Blizzard-Textknopf): Texturen weg, Fläche + Rand, Schrift im Stil
local function skinButton(btn, primary)
    if not btn or ext(btn).button then return end
    ext(btn).button = true
    hideTextures(btn)
    for _, key in ipairs({ "Left", "Right", "Middle", "Center", "StateTexture" }) do hide(btn[key]) end
    local bd = backdrop(btn, primary and { C.gold[1], C.gold[2], C.gold[3], 0.15 } or C.bgLight, primary and C.goldDim or C.border, 1)
    if primary then ns.AccentPaint(bd.panel.bg, "SetColorTexture", 0.15) end
    local fs = btn.Text or (btn.GetFontString and btn:GetFontString())
    styleFont(fs, "bold", 11, primary and C.gold or C.text)
    btn:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    btn:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(primary and C.goldDim or C.border)) end)
end

-- Kleiner Symbolknopf (Zoom/Drehen am Modell): Rahmen-Texturen weg, Symbol bleibt
local function skinIconButton(btn)
    if not btn or ext(btn).iconbtn then return end
    ext(btn).iconbtn = true
    hide(btn.NormalTexture or (btn.GetNormalTexture and btn:GetNormalTexture()))
    hide(btn.PushedTexture or (btn.GetPushedTexture and btn:GetPushedTexture()))
    local bd = backdrop(btn, C.bgLight, C.border, 4)
    btn:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    btn:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
end

-- Texturen eines Baums mit bestimmten Blizzard-Atlas-Präfixen ausblenden (z. B. Werte-Hintergründe)
local function hideAtlasTree(frame, prefixes, depth)
    if not frame or depth < 0 then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") then
            local ok, atlas = pcall(r.GetAtlas, r)
            if ok and type(atlas) == "string" then
                for _, pre in ipairs(prefixes) do
                    if atlas:find(pre, 1, true) == 1 then hide(r) break end
                end
            end
        elseif r.IsObjectType and r:IsObjectType("FontString") and r == frame.Title then
            styleFont(r, "monoBold", 10, C.gold)
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do hideAtlasTree(child, prefixes, depth - 1) end
end

local function setTabSelected(tab, on)
    local e = extras[tab]
    if not (e and e.bd) then return end
    e.bd.panel:SetBorderColor(rgba(on and C.gold or C.border))
end

-- Gegenstandsknopf (Tasche/Ausrüstungsplatz): eigener Hintergrund, Rand in Qualitätsfarbe, Stufe.
local function skinItemButton(b, slotFrameName)
    local e = ext(b)
    if e.item then return e end
    e.item = true
    hide(b.GetNormalTexture and b:GetNormalTexture())
    hide(b.ItemSlotBackground)
    hide(b.IconBorder)
    if slotFrameName then hide(_G[slotFrameName]) end
    local name = b:GetName()
    local icon = b.icon or b.Icon or (name and _G[name .. "IconTexture"])
    if icon then
        -- runde Blizzard-Masken entfernen → eckige Symbole
        for _, key in ipairs({ "Mask", "IconMask", "SquareMask", "CircleMask" }) do unmask(icon, b[key]) end
        texCoord(icon, 0.08, 0.92, 0.08, 0.92)
    end
    e.bg = own(b:CreateTexture(nil, "BACKGROUND", nil, -8))
    e.bg:SetAllPoints()
    e.bg:SetColorTexture(rgba(C.barBg))
    local over = own(CreateFrame("Frame", nil, b))
    over:SetAllPoints()
    over:SetFrameLevel(b:GetFrameLevel() + 2)
    e.border = W.Panel(over, { 0, 0, 0, 0 }, C.border)
    e.ilvl = W.Text(over, "monoBold", 9, "OUTLINE", C.text)
    e.ilvl:SetPoint("TOPLEFT", 2, -2)
    e.ilvl:SetShadowOffset(0, 0)
    return e
end

local function qualityColor(q)
    if type(q) ~= "number" or q < 2 then return nil end
    if C_Item and C_Item.GetItemQualityColor then
        local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
        if ok and r then return r, g, b end
    end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
end

-- Stufe nur bei Ausrüstung (Waffe/Rüstung)
local function itemLevel(link)
    if not ns.db.skins.ilvl or type(link) ~= "string" then return nil end
    local ok, _, _, _, equipLoc, _, classID = pcall(C_Item.GetItemInfoInstant, link)
    if not ok or not (classID == 2 or classID == 4) or not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then
        return nil
    end
    local okL, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
    if okL and type(lvl) == "number" and lvl > 1 then return lvl end
end

local function paintItem(e, quality, link)
    local r, g, b = qualityColor(quality)
    if r and ns.db.skins.quality then
        e.border:SetBorderColor(r, g, b, 0.9)
    else
        e.border:SetBorderColor(rgba(C.border))
    end
    local lvl = itemLevel(link)
    e.ilvl:SetText(lvl and tostring(lvl) or "")
    if r then e.ilvl:SetTextColor(r, g, b) else e.ilvl:SetTextColor(rgba(C.text)) end
end

---------------------------------------------------------------------------
-- Charakterfenster
---------------------------------------------------------------------------

local SLOTS = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs", "Feet",
    "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged", "Ammo" }

local function slotButtons()
    local list = {}
    for _, s in ipairs(SLOTS) do
        local b = _G["Character" .. s .. "Slot"]
        if b then list[#list + 1] = b end
    end
    return list
end

local avgChip
function Skins:UpdateCharacter()
    if not (CharacterFrame and CharacterFrame:IsShown()) then return end
    for _, b in ipairs(slotButtons()) do
        local e = skinItemButton(b, b:GetName() .. "Frame")
        local id = b:GetID()
        local okQ, q = pcall(GetInventoryItemQuality, "player", id)
        local okL, link = pcall(GetInventoryItemLink, "player", id)
        paintItem(e, okQ and q or nil, okL and link or nil)
    end
    if avgChip then
        local ok, avg, equipped = pcall(GetAverageItemLevel)
        local v = ok and (equipped or avg) or nil
        if type(v) == "number" and v > 0 and ns.db.skins.ilvl then
            avgChip:SetLabel(string.format("Ø %.1f", v))
            avgChip:Show()
        else
            avgChip:Hide()
        end
    end
end

local CHARACTER_INSETS = { "CharacterFrameInset", "CharacterFrameInsetRight", "PaperDollInnerBorder" }
local CHARACTER_BACKGROUNDS = { "PaperDollFrame", "PaperDollItemsFrame", "CharacterModelFrame", "CharacterModelScene",
    "CharacterStatsPane" }

function Skins:SkinCharacter()
    local f = CharacterFrame
    if not f or ext(f).character then return end
    ext(f).character = true
    self:Dump("CharacterFrame")
    skinWindow(f)
    for _, n in ipairs(CHARACTER_INSETS) do skinInset(_G[n]) end
    for _, n in ipairs(CHARACTER_BACKGROUNDS) do
        local fr = _G[n]
        if fr then
            hideTextures(fr)
            if fr.ClassBackground then hide(fr.ClassBackground) end
        end
    end
    -- Hintergrund-Ecken des Modells (Classic-Namen)
    for _, suffix in ipairs({ "BackgroundTopLeft", "BackgroundTopRight", "BackgroundBotLeft", "BackgroundBotRight", "BackgroundOverlay" }) do
        hide(_G["CharacterModelFrame" .. suffix])
        hide(_G["CharacterModelScene" .. suffix])
    end
    local okSel, selected = pcall(PanelTemplates_GetSelectedTab, f)
    for i = 1, 6 do
        local tab = _G["CharacterFrameTab" .. i]
        if tab then
            skinTab(tab)
            setTabSelected(tab, okSel and selected == i)
        end
    end
    avgChip = W.Chip(backdrop(f), "monoBold", 10, C.gold, C.goldDim)
    avgChip:SetPoint("TOPRIGHT", -34, -6)
    avgChip:Hide()

    -- Neues Forever-Layout: linke/rechte Hälfte, Kopfstreifen, Trennlinie
    for _, n in ipairs({ "CharacterFrameLeftPaneHost", "CharacterFrameRightPaneHost" }) do
        local host = _G[n]
        if host then
            hideTextures(host)
            for _, child in ipairs({ host:GetChildren() }) do hideTextures(child) end
        end
    end
    if PaperDollFrame and PaperDollFrame.TopBackgroundStripHost then hideTextures(PaperDollFrame.TopBackgroundStripHost) end
    for _, pane in ipairs({ PaperDollFrame and PaperDollFrame.TitleManagerPane, PaperDollFrame and PaperDollFrame.EquipmentManagerPane }) do
        if pane then hideTextures(pane) end
    end
    skinButton(PaperDollFrameEquipSet, true)
    skinButton(PaperDollFrameSaveSet)
    skinButton(PaperDollFrameNewSet)
    -- Modell-Steuerung (Zoom, Drehen)
    local ctrl = CharacterModelScene and CharacterModelScene.ControlFrame
    if ctrl then
        for _, child in ipairs({ ctrl:GetChildren() }) do skinIconButton(child) end
    end
    -- Seitenreiter rechts (große Symbole): Rahmen weg, Goldrand für den aktiven, Hover = Goldrand statt
    -- Blizzards Hover-Grafik; alle bündig untereinander (Blizzard rückt den aktiven Reiter heraus, gemessen 27.11.)
    local modeTabs = {}
    for i = 1, 8 do
        local tab = _G["CharacterFrameModeTab" .. i]
        if tab and tab.IsShown and tab:IsShown() then modeTabs[#modeTabs + 1] = tab end
    end
    local first = modeTabs[1]
    local topOff = -30
    if first and CharacterFrame and first:GetTop() and CharacterFrame:GetTop() then
        local ok, d = pcall(function() return first:GetTop() - CharacterFrame:GetTop() end)
        if ok and type(d) == "number" and d < 0 and d > -200 then topOff = math.floor(d + 0.5) end
    end
    local laying = false
    local function layoutModeTabs()
        local g = Undo.groups["skins.character"]
        if laying or (g and g.on == false) then return end
        laying = true
        for i, tab in ipairs(modeTabs) do
            repoint(tab, function(o)
                if i == 1 then o:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", 0, topOff)
                else o:SetPoint("TOPLEFT", modeTabs[i - 1], "BOTTOMLEFT", 0, 4) end
            end)
        end
        laying = false
    end
    for i = 1, 8 do
        local tab = _G["CharacterFrameModeTab" .. i]
        if tab then
            hide(tab.Background)
            hide(tab.TabGlow)
            hide(tab.HighlightTexture)
            if tab.GetHighlightTexture then hide(tab:GetHighlightTexture()) end
            if tab.Icon then
                unmask(tab.Icon, tab.Mask)
                texCoord(tab.Icon, 0.08, 0.92, 0.08, 0.92)
                repoint(tab.Icon, function(o)
                    o:SetPoint("TOPLEFT", 9, -9)
                    o:SetPoint("BOTTOMRIGHT", -9, 9)
                end)
            end
            local bd = backdrop(tab, C.bgLight, C.border, 7)
            local sel = tab.SelectedTexture
            local function selected()
                local ok, on = pcall(sel and sel.IsShown or function() end, sel)
                return ok and on
            end
            local function sync(hover)
                bd.panel:SetBorderColor(rgba((selected() or hover) and C.gold or C.border))
            end
            if sel then
                hide(sel)
                hooksecurefunc(sel, "Show", function() sync() end)
                hooksecurefunc(sel, "Hide", function() sync() end)
                hooksecurefunc(sel, "SetShown", function() sync() end)
            end
            if not ext(tab).modeHooks then
                ext(tab).modeHooks = true
                tab:HookScript("OnEnter", function() sync(true) end)
                tab:HookScript("OnLeave", function() sync(false) end)
                hooksecurefunc(tab, "SetPoint", layoutModeTabs)
            end
            sync()
        end
    end
    layoutModeTabs()
    -- Reiter oben in der rechten Hälfte (Werte/Titel/Sets). Forever-Vorlage (PaperDollSidebarTabTemplate, Quelltext
    -- 1.60.1): .Icon + namenloser Ring (Atlas UI-Character-Info-StatTab) + CheckedTexture (…-Selected). Titel und Sets
    -- nehmen ihr Symbol aus einem Sammelbild (PaperDollSidebarTabs) mit eigenem Ausschnitt → Ausschnitt NICHT
    -- überschreiben (sonst zerschnittene Symbole, gesehen 28.11.); nur das Porträt (Reiter 1) wird beschnitten.
    for i = 1, 4 do
        local tab = _G["PaperDollSidebarTab" .. i]
        if tab and not ext(tab).sideBd then
            for _, r in ipairs({ tab:GetRegions() }) do
                if r ~= tab.Icon and r.IsObjectType and r:IsObjectType("Texture") then hide(r) end
            end
            hide(tab.GetCheckedTexture and tab:GetCheckedTexture())
            hide(tab.TabBg)
            local bd = backdrop(tab, C.bgLight, C.border, 0)
            ext(tab).sideBd = bd
            if tab.Icon then
                repoint(tab.Icon, function(o)
                    o:SetPoint("TOPLEFT", tab, "TOPLEFT", 3, -3)
                    o:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -3, 3)
                end)
            end
            tab:HookScript("OnEnter", function(self) bd.panel:SetBorderColor(rgba(C.gold)) end)
            tab:HookScript("OnLeave", function(self)
                local okC, checked = pcall(self.GetChecked, self)
                bd.panel:SetBorderColor(rgba((okC and checked) and C.gold or C.border))
            end)
        end
    end
    self:SkinStats()
end

-- Werte-Kategorien und -Zeilen werden neu erzeugt: nach jedem Aufbau erneut ausblenden
local STAT_ATLASES = { "UI-Character-Info-Title", "UI-Character-Info-Line", "UI-Character-Info-ItemLevel",
    "common-insideframe", "UI-Character-Info-ScrollLine" }
function Skins:SkinStats()
    if CharacterStatsPane then hideAtlasTree(CharacterStatsPane, STAT_ATLASES, 4) end
    -- Forever: Werte liegen in einer ScrollBox (Zeilen werden wiederverwendet)
    for _, n in ipairs({ "CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox" }) do
        local sb = _G[n]
        if sb then
            hideAtlasTree(sb, STAT_ATLASES, 6)
            local inner = sb.ScrollBox
            if inner and not ext(inner).statHook then
                ext(inner).statHook = true
                for _, m in ipairs({ "Update", "FullUpdate" }) do
                    if type(inner[m]) == "function" then
                        pcall(hooksecurefunc, inner, m, function() inGroup("character", hideAtlasTree, sb, STAT_ATLASES, 6) end)
                    end
                end
            end
        end
    end
    if PaperDollFrame then hideAtlasTree(PaperDollFrame, STAT_ATLASES, 3) end
    for i = 1, 4 do
        local tab = _G["PaperDollSidebarTab" .. i]
        local e = tab and extras[tab]
        if e and e.sideBd then
            local okC, checked = pcall(tab.GetChecked, tab)
            e.sideBd.panel:SetBorderColor(rgba((okC and checked) and C.gold or C.border))
        end
    end
end

---------------------------------------------------------------------------
-- Taschen
---------------------------------------------------------------------------

local function bagFrames()
    local list = {}
    if ContainerFrameCombinedBags then list[#list + 1] = ContainerFrameCombinedBags end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        local f = _G["ContainerFrame" .. i]
        if f then list[#list + 1] = f end
    end
    return list
end

local function itemsOf(frame)
    local list = {}
    if frame.EnumerateValidItems then
        local ok = pcall(function()
            for _, b in frame:EnumerateValidItems() do list[#list + 1] = b end
        end)
        if ok and #list > 0 then return list end
        wipe(list)
    end
    if type(frame.Items) == "table" then
        for _, b in ipairs(frame.Items) do list[#list + 1] = b end
        if #list > 0 then return list end
    end
    local name = frame:GetName()
    for i = 1, 40 do
        local b = name and _G[name .. "Item" .. i]
        if not b then break end
        list[#list + 1] = b
    end
    return list
end

local function bagSlotOf(b)
    local okB, bag = pcall(function() return b.GetBagID and b:GetBagID() end)
    if not okB or type(bag) ~= "number" then bag = b:GetParent() and b:GetParent():GetID() end
    return bag, b:GetID()
end

-- Gegenstand gehört zu einem Ausrüstungs-Set ("Outfit")? → kleines Symbol des Sets unten links, damit man ihn nicht
-- aus Versehen verkauft oder löscht (Nutzerwunsch 26.11.). Schalter skins.outfitMark.
local function setIconFor(names)
    if type(names) ~= "string" or names == "" or not C_EquipmentSet then return nil end
    local first = names:match("^%s*([^,]+)")
    if not first then return nil end
    first = first:gsub("%s+$", "")
    local okI, id = pcall(C_EquipmentSet.GetEquipmentSetID, first)
    if not (okI and id) then return nil end
    local okS, _, icon = pcall(C_EquipmentSet.GetEquipmentSetInfo, id)
    if okS then return icon end
end

local function paintOutfit(e, bag, slot)
    local inSet, names
    if ns.db.skins.outfitMark ~= false and C_Container and C_Container.GetContainerItemEquipmentSetInfo and bag and slot then
        local ok, a, b = pcall(C_Container.GetContainerItemEquipmentSetInfo, bag, slot)
        if ok then inSet, names = a, b end
    end
    if not inSet then
        if e.setIcon then e.setIcon:Hide(); e.setFrame:Hide() end
        return
    end
    if not e.setIcon then
        local over = e.ilvl:GetParent()
        e.setFrame = CreateFrame("Frame", nil, over)
        e.setFrame:SetSize(14, 14)
        e.setFrame:SetPoint("BOTTOMLEFT", 2, 2)
        e.setFrame:SetFrameLevel(over:GetFrameLevel() + 1)
        W.Panel(e.setFrame, C.bg, C.gold)
        e.setIcon = e.setFrame:CreateTexture(nil, "ARTWORK")
        e.setIcon:SetPoint("TOPLEFT", 1, -1)
        e.setIcon:SetPoint("BOTTOMRIGHT", -1, 1)
        e.setIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    e.setIcon:SetTexture(setIconFor(names) or "Interface\\Icons\\INV_Chest_Plate16")
    e.setIcon:Show()
    e.setFrame:Show()
end

---------------------------------------------------------------------------
-- Quest-Gegenstände: braucht eine Quest im Log den Gegenstand noch? (Nutzerwunsch 02.12.)
-- Keine Quest-Datenbank → Abgleich über Texte: Gegenstandsname in Questzielen ("Wolf Pelt: 3/8"), in Questtext/
-- -beschreibung und Quest-Benutzgegenstände (GetQuestLogSpecialItemInfo). Quest-Starter über questID/isActive.
-- Zustände: "need" (aktive Quest braucht ihn), "start" (startet eine noch nicht angenommene Quest),
-- "free" (Quest-Gegenstand, aber keine aktive Quest gefunden), nil (kein Quest-Gegenstand).
-- Schalter skins.questMark (Symbol oben rechts + Tooltip-Zeile in Tooltip.lua).
---------------------------------------------------------------------------

local isSecret = ns.isSecret
local QN = { dirty = true }
ns.QuestNeed = QN

local function str(v) return type(v) == "string" and not isSecret(v) and v ~= "" and v or nil end
local function num(v) return type(v) == "number" and not isSecret(v) and v or nil end

-- ruft fn(questLogIndex, questID, title) für jede Quest im Log
local function eachQuest(fn)
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
        for i = 1, (okN and num(n) or 0) do
            local ok, info = pcall(C_QuestLog.GetInfo, i)
            if ok and type(info) == "table" and not info.isHeader and num(info.questID) then
                fn(i, info.questID, str(info.title) or "?")
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local okN, n = pcall(GetNumQuestLogEntries)
        for i = 1, (okN and num(n) or 0) do
            local ok, title, _, _, isHeader, _, _, _, questID = pcall(GetQuestLogTitle, i)
            if ok and not isHeader then fn(i, num(questID), str(title) or "?") end
        end
    end
end

-- Questziele als { text, have, need, done }
local function objectivesOf(index, questID)
    local list = {}
    if questID and C_QuestLog and C_QuestLog.GetQuestObjectives then
        local ok, objs = pcall(C_QuestLog.GetQuestObjectives, questID)
        if ok and type(objs) == "table" then
            for _, o in ipairs(objs) do
                local text = str(o.text)
                if text then
                    list[#list + 1] = { text = text, have = num(o.numFulfilled), need = num(o.numRequired), done = o.finished == true }
                end
            end
            return list
        end
    end
    if GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
        local okN, n = pcall(GetNumQuestLeaderBoards, index)
        for j = 1, (okN and num(n) or 0) do
            local ok, text, _, done = pcall(GetQuestLogLeaderBoard, j, index)
            if ok and str(text) then list[#list + 1] = { text = text, done = done == true } end
        end
    end
    return list
end

-- "Wolf Pelt: 3/8" bzw. "3/8 Wolf Pelt" → "wolf pelt", 3, 8
local function parseObjective(text)
    local name, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)")
    if not name then have, need, name = text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.+)$") end
    if name then return name:gsub("%s+$", ""):lower(), tonumber(have), tonumber(need) end
end

function QN:Rebuild()
    self.dirty = false
    self.byName, self.texts, self.special, self.titles = {}, {}, {}, {}
    local descs = {}
    eachQuest(function(index, questID, title)
        if questID then self.titles[questID] = title end
        for _, o in ipairs(objectivesOf(index, questID)) do
            local rec = { title = title, have = o.have, need = o.need, done = o.done }
            local name, have, need = parseObjective(o.text)
            if name then
                rec.have, rec.need = rec.have or have, rec.need or need
                if rec.have and rec.need and rec.have >= rec.need then rec.done = true end
                self.byName[name] = self.byName[name] or rec
            end
            self.texts[#self.texts + 1] = { title = title, text = o.text:lower(), rec = rec }
        end
        -- Gegenstand zum Benutzen (Quest-Knopf im Tracker)
        if GetQuestLogSpecialItemInfo then
            local ok, link = pcall(GetQuestLogSpecialItemInfo, index)
            local id = ok and str(link) and tonumber(link:match("item:(%d+)"))
            if id then self.special[id] = { title = title } end
        end
        -- Questtext + Zielbeschreibung (dort stehen "Benutze X …"-Gegenstände); ohne Auswahl der Quest
        if GetQuestLogQuestText then
            local ok, desc, objText = pcall(GetQuestLogQuestText, index)
            if ok then
                local t = ((str(desc) or "") .. "\n" .. (str(objText) or "")):lower()
                if #t > 1 then descs[#descs + 1] = { title = title, text = t, rec = { title = title } } end
            end
        end
    end)
    -- Liefert der Client trotz Index immer den Text der ausgewählten Quest (zweimal derselbe Text), ist die
    -- Zuordnung falsch → Beschreibungen dann gar nicht nutzen.
    local seen = {}
    for _, d in ipairs(descs) do
        if seen[d.text] then return end
        seen[d.text] = true
    end
    for _, d in ipairs(descs) do self.texts[#self.texts + 1] = d end
end

-- Eintrag der Quest, die den Gegenstand braucht (oder nil)
function QN:Find(itemID, name)
    if self.dirty or not self.byName then self:Rebuild() end
    if itemID and self.special[itemID] then return self.special[itemID] end
    name = str(name)
    if not name then return nil end
    local lname = name:lower()
    if self.byName[lname] then return self.byName[lname] end
    if #lname < 4 then return nil end   -- sehr kurze Namen träfen fast jeden Text
    for _, t in ipairs(self.texts) do
        if t.text:find(lname, 1, true) then return t.rec end
    end
end

function QN:State(itemID, name, isQuestItem, questID, isActive, classID)
    local rec = self:Find(itemID, name)
    if rec then return "need", rec end
    questID = num(questID)
    if questID then
        local title = self.titles and self.titles[questID]
        if not title and C_QuestLog and C_QuestLog.GetTitleForQuestID then
            local ok, t = pcall(C_QuestLog.GetTitleForQuestID, questID)
            title = ok and str(t) or nil
        end
        if isActive then return "need", { title = title } end
        local done
        if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
            local ok, d = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
            done = ok and d == true
        end
        if done then return "free", { turnedIn = true, title = title } end
        return "start", { title = title }
    end
    if isQuestItem or classID == 12 then return "free" end
end

function QN:ForBag(bag, slot)
    if not (C_Container and C_Container.GetContainerItemInfo and bag and slot) then return nil end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not (ok and type(info) == "table" and num(info.itemID)) then return nil end
    local q = {}
    if C_Container.GetContainerItemQuestInfo then
        local okQ, res = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
        if okQ and type(res) == "table" then q = res end
    end
    local okI, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, info.itemID)
    local name = str(info.itemName) or (str(info.hyperlink) and info.hyperlink:match("%[(.-)%]"))
    return self:State(info.itemID, name, q.isQuestItem, q.questID, q.isActive, okI and classID or nil)
end

-- für Tooltips ohne Taschenplatz (Beute, Händler …)
function QN:ForItem(itemID, name)
    local okI, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, itemID)
    return self:State(itemID, name, false, nil, nil, okI and classID or nil)
end

-- Questlog ändert sich → neu abgleichen, offene Taschen gesammelt neu zeichnen
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local queued
    ev:SetScript("OnEvent", function()
        QN.dirty = true
        if queued then return end
        queued = true
        C_Timer.After(0.3, function()
            queued = nil
            if ns.db and ns.db.skins and ns.db.skins.questMark ~= false and ns:ModuleEnabled(Skins) then Skins:UpdateBags() end
        end)
    end)
end

local QUEST_LOOK = {
    need  = { icon = "check", color = C.friendly },
    start = { glyph = "!", color = C.gold },
    free  = { icon = "close", color = { 0.95, 0.42, 0.42, 1 } },
}

local function paintQuest(e, bag, slot)
    local state
    if ns.db.skins.questMark ~= false then state = QN:ForBag(bag, slot) end
    local look = state and QUEST_LOOK[state]
    if not look then
        if e.questFrame then e.questFrame:Hide() end
        return
    end
    if not e.questFrame then
        local over = e.ilvl:GetParent()
        local f = CreateFrame("Frame", nil, over)
        f:SetSize(13, 13)
        f:SetPoint("TOPRIGHT", -2, -2)
        f:SetFrameLevel(over:GetFrameLevel() + 1)
        f.panel = W.Panel(f, C.bg, C.border)
        f.icon = ns.CK.Icon(f, "check", 9)
        f.icon:SetPoint("CENTER")
        f.glyph = W.Text(f, "bold", 10, "", C.gold)
        f.glyph:SetPoint("CENTER", 0, 0)
        e.questFrame = f
    end
    local f = e.questFrame
    if look.icon then
        f.icon:SetTexture("Interface\\AddOns\\ZyborcUI\\Media\\" .. look.icon)
        f.icon:SetVertexColor(rgba(look.color))
        f.icon:Show()
        f.glyph:Hide()
    else
        f.glyph:SetText(look.glyph)
        f.glyph:SetTextColor(rgba(look.color))
        f.glyph:Show()
        f.icon:Hide()
    end
    f.panel:SetBorderColor(look.color[1], look.color[2], look.color[3], 0.7)
    f:Show()
end

function Skins:UpdateBag(frame)
    if not (frame and frame:IsShown()) then return end
    self:UpdateBagButtons(itemsOf(frame))
    -- Reagenztasche in der gemeinsamen Tasche (eigene Knöpfe aus Bags.lua)
    if frame == ContainerFrameCombinedBags and ns.Bags and ns.Bags.ReagentList then
        self:UpdateBagButtons(ns.Bags:ReagentList())
    end
end

function Skins:UpdateBagButtons(list)
    for _, b in ipairs(list) do
        if b:IsShown() then
            local e = skinItemButton(b)
            local bag, slot = bagSlotOf(b)
            local info
            if C_Container and C_Container.GetContainerItemInfo and bag and slot then
                local ok, res = pcall(C_Container.GetContainerItemInfo, bag, slot)
                info = ok and res or nil
            end
            paintItem(e, info and info.quality, info and info.hyperlink)
            pcall(paintOutfit, e, bag, slot)
            pcall(paintQuest, e, bag, slot)
        end
    end
end

function Skins:UpdateBags()
    for _, f in ipairs(bagFrames()) do self:UpdateBag(f) end
end

function Skins:SkinBag(frame)
    if ext(frame).bag then return end
    ext(frame).bag = true
    if frame == ContainerFrameCombinedBags or frame == ContainerFrame1 then self:Dump(frame:GetName()) end
    skinWindow(frame)
    -- Taschen-Symbol oben links bleibt anklickbar, nur unsichtbarer Rahmen
    if frame.PortraitButton then hideTextures(frame.PortraitButton) end
    if frame.MoneyFrame and frame.MoneyFrame.Border then hideTextures(frame.MoneyFrame.Border) end
    if BackpackTokenFrame and BackpackTokenFrame.Border then hideTextures(BackpackTokenFrame.Border) end
    if GamepadBagBar then
        for _, b in ipairs({ GamepadBagBar:GetChildren() }) do
            if b.IsObjectType and b:IsObjectType("Button") then
                pcall(skinItemButton, b)
                hide(b.SlotHighlightTexture)
            end
        end
    end
    local search = frame.SearchBox or BagItemSearchBox
    if search and not ext(search).done then
        ext(search).done = true
        hideTextures(search)
        hide(search.Left); hide(search.Middle); hide(search.Right)
        backdrop(search, C.barBg, C.border, 0)
    end
end

---------------------------------------------------------------------------
-- Aktionsleisten (Blizzard-Knöpfe bleiben – Belegung, Abklingzeit, Reichweite, Leuchten laufen weiter)
---------------------------------------------------------------------------

local ACTION_BARS = {
    { "ActionButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "MultiBarBottomRightButton", 12 },
    { "MultiBarRightButton", 12 }, { "MultiBarLeftButton", 12 }, { "MultiBar5Button", 12 },
    { "MultiBar6Button", 12 }, { "MultiBar7Button", 12 }, { "PetActionButton", 10 }, { "StanceButton", 10 },
}
local BAR_ART = { "MainMenuBar", "MainActionBar", "MainMenuBarArtFrame", "MainMenuBarArtFrameBackground", "MultiBarBottomLeft",
    "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "StanceBar", "PetActionBar", "StanceBarFrame", "PetActionBarFrame" }

local WHITE = { 1, 1, 1, 1 }
local ACTION_STYLES = {
    tile = { inset = 3, bg = C.bgLight, border = C.border },       -- Kachel: Symbol mit Innenabstand
    minimal = { inset = 1, bg = C.barBg, border = C.borderHi },    -- Minimal: Symbol randvoll, 1px-Kante
}
local actionButtons = {}

-- Stil anwenden (nur außerhalb des Kampfs: verschiebt Texturen geschützter Knöpfe)
local function styleActionButton(b)
    local e = extras[b]
    if not (e and e.action) then return end
    local st = ACTION_STYLES[ns.db.skins.actionStyle] or ACTION_STYLES.tile
    local icon = e.icon
    if icon then
        texCoord(icon, 0.1, 0.9, 0.1, 0.9)
        local inset = st.inset
        repoint(icon, function(o)
            o:SetPoint("TOPLEFT", inset, -inset)
            o:SetPoint("BOTTOMRIGHT", -inset, inset)
        end)
        -- Abklingzeit-Spiralen auf die Symbolfläche
        for _, cd in ipairs(e.cooldowns) do repoint(cd, function(o) o:SetAllPoints(icon) end) end
    end
    e.bg:SetColorTexture(rgba(st.bg))
    e.borderColor = st.border
    e.border:SetBorderColor(rgba(st.border))
    if e.name then Undo.Change(e.name, "alpha", function(o) o:SetAlpha(ns.db.skins.macroNames and 1 or 0) end) end
end

local function skinActionButton(b)
    local e = ext(b)
    if e.action then return end
    e.action = true
    local name = b:GetName()
    hide(b.GetNormalTexture and b:GetNormalTexture())
    hide(b.SlotBackground)
    hide(b.SlotArt)
    hide(b.FloatingBG)
    hide(b.BorderShadow)
    if name then hide(_G[name .. "FloatingBG"]); hide(_G[name .. "NormalTexture"]) end
    local icon = b.icon or b.Icon or (name and _G[name .. "Icon"])
    if icon then unmask(icon, b.IconMask) end
    e.icon = icon
    e.cooldowns = {}
    for _, key in ipairs({ "cooldown", "chargeCooldown", "lossOfControlCooldown" }) do
        local cd = b[key] or (key == "cooldown" and name and _G[name .. "Cooldown"])
        if cd then e.cooldowns[#e.cooldowns + 1] = cd end
    end
    e.bg = own(b:CreateTexture(nil, "BACKGROUND", nil, -8))
    e.bg:SetAllPoints()
    local over = own(CreateFrame("Frame", nil, b))
    over:SetAllPoints()
    over:SetFrameLevel(b:GetFrameLevel() + 1)
    e.border = W.Panel(over, { 0, 0, 0, 0 }, C.border)
    b:HookScript("OnEnter", function() e.border:SetBorderColor(rgba(C.gold)) end)
    b:HookScript("OnLeave", function() e.border:SetBorderColor(rgba(e.borderColor or C.border)) end)
    -- Hover/Drücken/Aktiv: Blizzard-Texturen umfärben, nicht ersetzen
    recolor(b.GetHighlightTexture and b:GetHighlightTexture(), WHITE, 0.10)
    recolor(b.GetPushedTexture and b:GetPushedTexture(), C.gold, 0.25)
    recolor(b.GetCheckedTexture and b:GetCheckedTexture(), C.gold, 0.30)
    -- Schriften: Taste oben links (wie im Entwurf), Anzahl unten rechts
    local hotkey = b.HotKey or (name and _G[name .. "HotKey"])
    if hotkey then
        styleFont(hotkey, "monoBold", 9, C.textDim)
        repoint(hotkey, function(o) o:SetPoint("TOPLEFT", 4, -3) end)
        Undo.Change(hotkey, "justify", function(o) o:SetJustifyH("LEFT") end)
    end
    local count = b.Count or (name and _G[name .. "Count"])
    styleFont(count, "monoBold", 10, C.text)
    e.name = b.Name or (name and _G[name .. "Name"])
    styleFont(e.name, "text", 8, C.textDim)
    actionButtons[#actionButtons + 1] = b
    styleActionButton(b)
end

-- Gemeinsamer Hintergrund je Leiste (wie im Entwurf)
local BAR_FRAMES = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
    "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar" }

function Skins:StyleActionBars()
    for _, b in ipairs(actionButtons) do styleActionButton(b) end
    for _, n in ipairs(BAR_FRAMES) do
        local bar = _G[n]
        if bar then
            local e = ext(bar)
            if not e.barBd and ns.db.skins.barBackground then
                -- genau auf den Leistenrahmen: Leisten, die im Bearbeitungsmodus aneinander
                -- einrasten, stoßen sauber aneinander statt sich zu überlappen
                local bd = own(CreateFrame("Frame", nil, bar))
                bd:SetAllPoints(bar)
                bd:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
                bd.panel = W.Panel(bd, { C.bg[1], C.bg[2], C.bg[3], 0.75 }, C.border)
                e.barBd = bd
            end
            if e.barBd then e.barBd:SetShown(ns.db.skins.barBackground and true or false) end
        end
    end
end

function Skins:SkinActionBars()
    if self.barsSkinned then return end
    if InCombatLockdown() then
        ns:AfterCombat("skinBars", function() Skins:SkinActionBars() end)
        return
    end
    self.barsSkinned = true
    self:Dump("ActionButton1")
    if MainActionBar then self:Dump("MainActionBar") elseif MainMenuBar then self:Dump("MainMenuBar") end
    for _, bar in ipairs(ACTION_BARS) do
        for i = 1, bar[2] do
            local b = _G[bar[1] .. i]
            if b then pcall(skinActionButton, b) end
        end
    end
    self:StyleActionBars()
    -- Leisten-Grafik (Greifen, Endkappen, Rahmen) ausblenden
    for _, n in ipairs(BAR_ART) do
        local f = _G[n]
        if f then
            hideTextures(f)
            hide(f.BorderArt)
            hide(f.EndCaps)
            hide(f.Background)
        end
    end
    for _, n in ipairs({ "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap", "MainMenuBarTexture0", "MainMenuBarTexture1",
            "MainMenuBarTexture2", "MainMenuBarTexture3", "MainMenuMaxLevelBar0", "MainMenuMaxLevelBar1",
            "MainMenuMaxLevelBar2", "MainMenuMaxLevelBar3", "SlidingActionBarTexture0", "SlidingActionBarTexture1" }) do
        hide(_G[n])
    end
end

---------------------------------------------------------------------------
-- Beutefenster (modern: ScrollBox mit Elementen; Classic: LootButton1–4)
---------------------------------------------------------------------------

local function lootSlotOf(frame, data)
    if type(data) == "table" and type(data.slotIndex) == "number" then return data.slotIndex end
    if frame.GetSlotIndex then
        local ok, v = pcall(frame.GetSlotIndex, frame)
        if ok and type(v) == "number" then return v end
    end
    if type(frame.slot) == "number" then return frame.slot end
end

local function skinLootElement(frame, data)
    if not frame then return end
    local e = ext(frame)
    if not e.loot then
        e.loot = true
        hideTextures(frame)
        for _, key in ipairs({ "NameFrame", "BorderFrame", "HighlightNameFrame", "PushedNameFrame" }) do hide(frame[key]) end
        local name = frame:GetName()
        if name then hide(_G[name .. "NameFrame"]) end
        e.bd = backdrop(frame, C.bgLight, C.border, 0)
        styleFont(frame.Text or (name and _G[name .. "Text"]), "bold", 11)
        styleFont(frame.QualityText, "mono", 9)
    end
    local item = frame.Item or frame
    local ie = skinItemButton(item)
    local slot = lootSlotOf(frame, data)
    if slot and GetLootSlotInfo then
        local ok, _, _, _, _, quality = pcall(GetLootSlotInfo, slot)
        local okL, link = pcall(GetLootSlotLink, slot)
        paintItem(ie, ok and quality or nil, okL and link or nil)
        local r, g, b = qualityColor(ok and quality or nil)
        if r then e.bd.panel:SetBorderColor(r, g, b, 0.5) else e.bd.panel:SetBorderColor(rgba(C.border)) end
    end
end

function Skins:UpdateLoot()
    local f = LootFrame
    if not (f and f:IsShown()) then return end
    if f.ScrollBox and f.ScrollBox.ForEachFrame then
        pcall(f.ScrollBox.ForEachFrame, f.ScrollBox, function(frame, data) pcall(skinLootElement, frame, data) end)
    end
    for i = 1, 4 do
        local b = _G["LootButton" .. i]
        if b and b:IsShown() then pcall(skinLootElement, b) end
    end
end

function Skins:HookLoot()
    local f = LootFrame
    if self.lootHooked or not f then return end
    self.lootHooked = true
    f:HookScript("OnShow", function(frame)
        Skins:SkinLootWindow(frame)
        C_Timer.After(0, function() Skins:UpdateLoot() end)
    end)
    if f.ScrollBox and ScrollUtil and ScrollUtil.AddInitializedFrameCallback then
        pcall(ScrollUtil.AddInitializedFrameCallback, f.ScrollBox, function(_, frame, data)
            inGroup("loot", skinLootElement, frame, data)
        end, self, false)
    end
    if f:IsShown() then self:SkinLootWindow(f) end
end

function Skins:SkinLootWindow(frame)
    self:Dump("LootFrame")
    skinWindow(frame)
    if frame.Inset then skinInset(frame.Inset) end
    if frame.ScrollBox and frame.ScrollBox.Shadows then hide(frame.ScrollBox.Shadows) end
end

---------------------------------------------------------------------------
-- Leisten unten rechts: Mikromenü, Taschenleiste, Erfahrungs-/Rufleiste; Schwungtimer suchen
---------------------------------------------------------------------------

local MICRO_BUTTONS = { "CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "SpellbookMicroButton",
    "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "SocialsMicroButton", "GuildMicroButton",
    "LFDMicroButton", "LFGMicroButton", "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton",
    "MainMenuMicroButton", "HelpMicroButton", "WorldMapMicroButton", "PVPMicroButton", "HousingMicroButton" }

-- Leistenhintergrund hinter einer Gruppe (Mikromenü, Taschenleiste)
local function groupBackdrop(frame)
    if not frame then return end
    local e = ext(frame)
    if e.groupBd then return e.groupBd end
    -- passgenau wie bei den Aktionsleisten (kein Überstand → keine Überlappung beim Einrasten)
    local bd = own(CreateFrame("Frame", nil, frame))
    bd:SetAllPoints(frame)
    bd:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    bd.panel = W.Panel(bd, { C.bg[1], C.bg[2], C.bg[3], 0.75 }, C.border)
    e.groupBd = bd
    return bd
end

-- Mikroknopf: Symbol ist Blizzards Normal-Textur (bleibt), nur Hintergründe weg + Kachel dahinter
local function skinMicroButton(b)
    if not b or ext(b).micro then return end
    ext(b).micro = true
    hide(b.Background)
    hide(b.PushedBackground)
    local bd = backdrop(b, C.bgLight, C.border, 1)
    ext(b).microBd = bd
    b:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    b:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
end

-- Kacheln je Mikroknopf an/aus (ohne Kachel: nur der gemeinsame Hintergrund)
function Skins:StyleMicroButtons()
    for b, e in pairs(extras) do
        if e.microBd then e.microBd:SetShown(ns.db.skins.microTiles and true or false) end
    end
    for _, f in ipairs({ _G.MicroMenu, _G.BagsBar }) do
        local e = f and extras[f]
        if e and e.groupBd then e.groupBd:SetShown(ns.db.skins.barBackground and true or false) end
    end
end

function Skins:SkinMicroMenu()
    if self.microSkinned then return end
    if InCombatLockdown() then
        ns:AfterCombat("skinMicro", function() Skins:SkinMicroMenu() end)
        return
    end
    self.microSkinned = true
    local container = _G.MicroMenuContainer or _G.MicroMenu or _G.MicroButtonAndBagsBar
    if container then self:Dump(container:GetName() or "MicroMenu") end
    local seen = {}
    local menu = _G.MicroMenu
    if menu and menu.GetChildren then
        for _, b in ipairs({ menu:GetChildren() }) do
            if b.IsObjectType and b:IsObjectType("Button") then seen[b] = true; pcall(skinMicroButton, b) end
        end
    end
    for _, n in ipairs(MICRO_BUTTONS) do
        local b = _G[n]
        if b and not seen[b] then pcall(skinMicroButton, b) end
    end
    if menu then hideTextures(menu) end
    if _G.MicroButtonAndBagsBar then hideTextures(_G.MicroButtonAndBagsBar) end
    groupBackdrop(menu or container)
    self:StyleMicroButtons()
end

local BAG_BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
    "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton", "MainMenuBarKeyRing" }

function Skins:SkinBagBar()
    if self.bagBarSkinned then return end
    if InCombatLockdown() then
        ns:AfterCombat("skinBagBar", function() Skins:SkinBagBar() end)
        return
    end
    self.bagBarSkinned = true
    local bar = _G.BagsBar
    if bar then
        self:Dump("BagsBar")
        hideTextures(bar)
        -- Trennstücke zwischen den Taschen (eigene kleine Frames mit Drei-Teile-Grafik)
        for _, child in ipairs({ bar:GetChildren() }) do
            if child.TopEdge or child.Center then hideTextures(child) end
        end
    end
    for _, n in ipairs(BAG_BUTTONS) do
        local b = _G[n]
        if b then
            pcall(skinItemButton, b)
            recolor(b.GetHighlightTexture and b:GetHighlightTexture(), WHITE, 0.10)
            recolor(b.GetPushedTexture and b:GetPushedTexture(), C.gold, 0.25)
            -- offene Tasche: goldener Schimmer statt Blizzard-Rahmen
            recolor(b.SlotHighlightTexture, C.gold, 0.22)
            hide(b.CircleMask)
            local icon = b.icon or b.Icon or (b:GetName() and _G[b:GetName() .. "IconTexture"])
            if icon then unmask(icon, b.CircleMask) end
        end
    end
    if _G.BagBarExpandToggle then hideTextures(_G.BagBarExpandToggle, { [(_G.BagBarExpandToggle.GetNormalTexture and _G.BagBarExpandToggle:GetNormalTexture()) or false] = true }) end
    if bar then groupBackdrop(bar) end
    self:StyleMicroButtons()
end

-- Erfahrungs-/Rufleiste: Rahmen und Segment-Striche weg, Füllung flach, eigener Rahmen
local RESTED = { 0.25, 0.55, 0.95, 1 }
local STATUS_CONTAINERS = { "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer", "StatusTrackingBarManager",
    "MainMenuExpBar", "ReputationWatchBar" }

-- Farbe nach Blizzard-Atlas der Füllung (Blizzard färbt über die Textur, nicht über Vertex)
local function barColorFor(atlas)
    atlas = type(atlas) == "string" and atlas:lower() or ""
    -- Zauberleisten (Blizzard färbt über den Atlas je Zauberart)
    if atlas:find("castingbar", 1, true) or atlas:find("castbar", 1, true) then
        if atlas:find("channel", 1, true) then return 0.38, 0.80, 0.55 end
        if atlas:find("uninterrupt", 1, true) or atlas:find("nonint", 1, true) then return 0.55, 0.56, 0.60 end
        if atlas:find("interrupted", 1, true) or atlas:find("failed", 1, true) then return 0.86, 0.25, 0.30 end
        if atlas:find("empower", 1, true) then return 0.66, 0.52, 0.95 end
        return C.gold[1], C.gold[2], C.gold[3]
    end
    if atlas:find("rested") then return 0.25, 0.55, 0.95 end
    if atlas:find("honor") then return 0.95, 0.45, 0.15 end
    if atlas:find("artifact") or atlas:find("azerite") then return 0.90, 0.75, 0.35 end
    if atlas:find("experience") or atlas:find("xp") then return 0.45, 0.36, 0.92 end
    return nil
end

local function flattenOne(sb, atlas)
    local e = ext(sb)
    if e.flattening then return end
    e.flattening = true
    e.group = e.group or Undo.current
    local r, g, b, a = barColorFor(atlas)
    if e.forceColor then r, g, b, a = rgba(e.forceColor) end
    if not r then
        local tex = sb:GetStatusBarTexture()
        local ok, rr, gg, bb, aa = false
        if tex then ok, rr, gg, bb, aa = pcall(tex.GetVertexColor, tex) end
        if ok and rr and not (rr > 0.95 and gg > 0.95 and bb > 0.95) then r, g, b, a = rr, gg, bb, aa
        elseif e.defaultColor then r, g, b, a = rgba(e.defaultColor)
        else r, g, b = 0.45, 0.36, 0.92 end
    end
    Undo.Change(sb, "statusbar", function(o)
        e.flattening = true
        o:SetStatusBarTexture(T.flat)
        local nt = o:GetStatusBarTexture()
        if nt then
            nt:SetVertexColor(r, g, b, a or 1)
            nt:SetAlpha(1)
        end
        e.flattening = false
    end, nil, function(o)
        e.flattening = true
        local t = Undo.Group(e.group or "?").index[o]
        local rec = t and t.statusbar
        local saved = rec and rec.saved
        if saved then
            local asset = saved.atlas or saved.file
            if asset then o:SetStatusBarTexture(asset) end
            local tex = o:GetStatusBarTexture()
            if tex then tex:SetVertexColor(unpack(saved.color)) end
        end
        e.flattening = false
    end)
    e.flattening = false
end

-- Unterteilung der Erfahrungsleiste in 20 Kästen (wie Blizzards "Blasen", Nutzerwunsch 26.11.): eigene dünne
-- Trennstriche über der Füllung, passen sich der Breite an. Schalter skins.xpSegments.
local segmentBars = {}
local function layoutSegments(sb)
    local e = ext(sb)
    local seg = e.segments
    if not seg then return end
    local w = sb:GetWidth() or 0
    local n = 20
    for i = 1, n - 1 do
        local t = seg.lines[i]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", sb, "TOPLEFT", math.floor(w * i / n + 0.5), 0)
        t:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", math.floor(w * i / n + 0.5), 0)
    end
    seg:SetShown(ns.db.skins.xpSegments ~= false and w > 40)
end

local function addSegments(sb)
    local e = ext(sb)
    if e.segments then return end
    local seg = own(CreateFrame("Frame", nil, sb))
    seg:SetAllPoints(sb)
    seg:SetFrameLevel(sb:GetFrameLevel() + 3)
    seg.lines = {}
    for i = 1, 19 do
        local t = seg:CreateTexture(nil, "OVERLAY")
        -- hell + halbtransparent: sichtbar auf der Füllung UND auf dem leeren Teil (dunkle Striche verschwanden dort)
        t:SetColorTexture(1, 1, 1, 0.22)
        t:SetWidth(1)
        seg.lines[i] = t
    end
    e.segments = seg
    segmentBars[#segmentBars + 1] = sb
    sb:HookScript("OnSizeChanged", layoutSegments)
    layoutSegments(sb)
end

function Skins:UpdateSegments()
    for _, sb in ipairs(segmentBars) do layoutSegments(sb) end
end

-- withSegments: nur die Erfahrungs-/Rufleisten bekommen die Kasten-Unterteilung
local function flattenStatusBars(frame, depth, withSegments)
    if not frame or depth < 0 then return end
    if frame.IsObjectType and frame:IsObjectType("StatusBar") and not ext(frame).flat then
        ext(frame).flat = true
        local okA, atlas = pcall(function() return frame:GetStatusBarTexture():GetAtlas() end)
        flattenOne(frame, okA and atlas or nil)
        hide(frame.Background)
        hide(frame.Underlay)
        backdrop(frame, C.barBg, C.border, -1)
        if withSegments then addSegments(frame) end
        -- Blizzard setzt die Textur beim Wechsel ausgeruht/normal neu → wieder flach machen
        for _, m in ipairs({ "SetStatusBarTexture", "SetStatusBarAtlas" }) do
            if type(frame[m]) == "function" then
                pcall(hooksecurefunc, frame, m, function(self, asset)
                    local ex = ext(self)
                    if ex.flattening or asset == T.flat or not ex.group or Undo.IsOff(ex.group) then return end
                    Undo.Run(ex.group, flattenOne, self, asset)
                end)
            end
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do flattenStatusBars(child, depth - 1, withSegments) end
end

-- Segment-Striche: Blizzard legt sie bei Größen-/Werteänderung neu an → jedes Mal wieder ausblenden
local statusContainers = {}
-- rekursiv: Frames mit BarDividerTexture und Texturen mit Divider-Atlas
local function hideDividerTree(f, depth)
    if not f or depth < 0 then return end
    if f.BarDividerTexture then hide(f); hide(f.BarDividerTexture) end
    for _, r in ipairs({ f:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") then
            local ok, atlas = pcall(r.GetAtlas, r)
            if ok and type(atlas) == "string" and atlas:find("ExperienceBar%-Divider") then hide(r) end
        end
    end
    for _, child in ipairs({ f:GetChildren() }) do hideDividerTree(child, depth - 1) end
end

function Skins:HideDividers()
    for _, f in ipairs(statusContainers) do
        hide(f.BarFrameTexture)
        hideDividerTree(f, 3)
    end
end

-- Alle Blizzard-Methoden mit "Divider" im Namen (Container, Leisten, Manager) → danach wieder ausblenden
local function hookDividerMethods(obj, depth)
    if type(obj) ~= "table" or depth < 0 or ext(obj).divHooked then return end
    ext(obj).divHooked = true
    for k, v in pairs(obj) do
        if type(k) == "string" and type(v) == "function" and k:find("Divider") then
            pcall(hooksecurefunc, obj, k, function() Skins:HideDividers() end)
        end
    end
    if obj.GetChildren then
        for _, child in ipairs({ obj:GetChildren() }) do hookDividerMethods(child, depth - 1) end
    end
end

function Skins:SkinStatusBars()
    if self.statusSkinned then return end
    self.statusSkinned = true
    for _, n in ipairs(STATUS_CONTAINERS) do
        local f = _G[n]
        if f then
            if n == "MainStatusTrackingBarContainer" or n == "MainMenuExpBar" then self:Dump(n) end
            statusContainers[#statusContainers + 1] = f
            hookDividerMethods(f, 2)
            f:HookScript("OnSizeChanged", function() Skins:HideDividers() end)
            f:HookScript("OnShow", function() Skins:HideDividers() end)
            hideTextures(f)
            hide(f.BarFrameTexture)
            -- Segment-Striche (je ein kleiner Frame mit BarDividerTexture), Ausgeruht-Vorschau flach
            for _, child in ipairs({ f:GetChildren() }) do
                if child.BarDividerTexture then hide(child) end
                recolor(child.ExhaustionLevelFillBar, RESTED, 0.35)
                if child.ExhaustionTick then
                    hide(child.ExhaustionTick.Normal)
                    local tick = own(child.ExhaustionTick:CreateTexture(nil, "ARTWORK"))
                    ns.AccentPaint(tick, "SetColorTexture")
                    tick:SetWidth(2)
                    tick:SetPoint("TOP")
                    tick:SetPoint("BOTTOM")
                end
            end
            flattenStatusBars(f, 4, true)
            -- Text (XP: 35355/106300) in Mono
            for _, child in ipairs({ f:GetChildren() }) do
                local txt = child.OverlayFrame and child.OverlayFrame.Text or child.Text
                styleFont(txt, "monoBold", 10, C.text)
            end
        end
    end
end

-- Blizzards Schwungtimer ("Main Hand"): Fensternamen noch unbekannt → suchen und Bauplan speichern
local function findTextFrame(root, needle, depth)
    if not root or depth < 0 then return nil end
    for _, r in ipairs({ root:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("FontString") then
            local ok, t = pcall(r.GetText, r)
            if ok and type(t) == "string" and not ns.isSecret(t) and t == needle then return root end
        end
    end
    for _, child in ipairs({ root:GetChildren() }) do
        local hit = findTextFrame(child, needle, depth - 1)
        if hit then return hit end
    end
end

-- Alle Fenster durchgehen (EnumerateFrames) – findet auch Rahmen außerhalb von UIParent.
-- Ergebnis/Spur landet in ZyborcUIDB.status.swing (für die Auswertung).
function Skins:SearchAllFrames(needle)
    local low = needle:lower()
    local trace = { date("%H:%M:%S") .. " Suche nach '" .. needle .. "'" }
    local hit
    local count = 0
    local f = EnumerateFrames and EnumerateFrames()
    while f do
        count = count + 1
        local okF, forbidden = pcall(f.IsForbidden, f)
        if not (okF and forbidden) then
            local okR, regions = pcall(function() return { f:GetRegions() } end)
            if okR then
                for _, r in ipairs(regions) do
                    if r.IsObjectType and r:IsObjectType("FontString") then
                        local ok, t = pcall(r.GetText, r)
                        if ok and type(t) == "string" and not ns.isSecret(t) and t:lower():find(low, 1, true) then
                            trace[#trace + 1] = "Treffer: " .. tostring(f:GetDebugName()) .. " text=" .. t:sub(1, 40)
                            -- Ausrüstungs-Tooltips u. ä. überspringen: Schwungtimer hat eine StatusBar in der Nähe
                            local sb = f:IsObjectType("StatusBar") or (f:GetParent() and f:GetParent():IsObjectType("StatusBar"))
                            if not sb then
                                for _, c in ipairs({ f:GetChildren() }) do
                                    if c:IsObjectType("StatusBar") then sb = true break end
                                end
                            end
                            if sb and not hit then hit = f end
                        end
                    end
                end
            end
        end
        f = EnumerateFrames(f)
    end
    trace[#trace + 1] = count .. " Fenster durchsucht, " .. (hit and ("gewählt: " .. tostring(hit:GetDebugName())) or "kein Treffer mit Balken")
    -- Namen mit "Swing" im globalen Namensraum (Hinweis auf Blizzards Rahmen)
    local names = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:find("[Ss]wing") and type(v) == "table" and v.GetObjectType then names[#names + 1] = k end
    end
    table.sort(names)
    trace[#trace + 1] = "Globale Swing-Rahmen: " .. (#names > 0 and table.concat(names, ", ") or "keine")
    ns.global.status = ns.global.status or {}
    ns.global.status.swing = trace
    return hit
end

local function skinSwing(top)
    if not top or ext(top).swing then return end
    ext(top).swing = true
    local function walk(f, depth)
        if depth < 0 then return end
        if f.IsObjectType and f:IsObjectType("StatusBar") then
            ext(f).forceColor = C.gold
            ext(f).flat = nil
            flattenStatusBars(f, 0)
        else
            hideTextures(f)
        end
        for _, r in ipairs({ f:GetRegions() }) do
            if r.IsObjectType and r:IsObjectType("FontString") then styleFont(r, "monoBold", 10, C.text) end
        end
        for _, child in ipairs({ f:GetChildren() }) do
            if child ~= f.Selection then walk(child, depth - 1) end   -- Bearbeitungsmodus-Rahmen bleibt
        end
    end
    walk(top, 4)
end

-- Blizzards Schwungtimer (Forever, Dump 23.11.): SwingTimerMainHandFrame/OffHand/Ranged mit
-- .Background/.Border (Atlas ui-swingtimerbar-*), .Selection (Bearbeitungsmodus – bleibt!) und
-- .StatusBar (.Pip, .TypeLabelShadow, .TypeLabel, .TimeLabel).
local SWING_BARS = {
    { "SwingTimerMainHandFrame", C.gold },
    { "SwingTimerOffHandFrame", { 0.95, 0.85, 0.55, 1 } },
    { "SwingTimerRangedFrame", { 0.45, 0.80, 0.45, 1 } },
}

function Skins:SkinSwingTimers()
    local found = false
    for _, def in ipairs(SWING_BARS) do
        local f = _G[def[1]]
        if f and not ext(f).swing then
            ext(f).swing = true
            found = true
            hide(f.Background)
            hide(f.Border)
            backdrop(f, { C.bg[1], C.bg[2], C.bg[3], 0.85 }, C.borderHi, 2)
            local sb = f.StatusBar
            if sb then
                ext(sb).forceColor = def[2]
                flattenStatusBars(sb, 0)
                hide(sb.TypeLabelShadow)
                styleFont(sb.TypeLabel, "monoBold", 10, C.text)
                styleFont(sb.TimeLabel, "monoBold", 10, C.text)
                vertex(sb.Pip, WHITE, 0.9)
            end
        elseif f then
            found = true
        end
    end
    return found
end

function Skins:FindSwingTimer()
    if self.swingFrame then return end
    -- bekannte Namen zuerst, Suche nur als Ersatz für unbekannte Client-Versionen
    if ns.db.skins.swing and self:SkinSwingTimers() then self.swingFrame = true return end
    -- höchstens dreimal suchen (Start + erste Kämpfe), danach nicht mehr ruckeln
    self.swingTries = (self.swingTries or 0) + 1
    if self.swingTries > 3 then return end
    local needle = _G.INVTYPE_WEAPONMAINHAND or "Main Hand"
    local frame = self:SearchAllFrames(needle)
    local ok = frame ~= nil
    if ok and frame then
        -- nur so weit nach oben, wie der Rahmen etwa gleich groß bleibt (nie in große Sammelrahmen)
        local top = frame
        local w0, h0 = frame:GetSize()
        while true do
            local parent = top:GetParent()
            if not parent or parent == UIParent then break end
            local w, h = parent:GetSize()
            if (w or 0) > (w0 or 0) * 1.3 + 4 or (h or 0) > (h0 or 0) * 2.5 + 4 then break end
            top = parent
        end
        self.swingFrame = top
        local okD, lines = pcall(dumpFrame, top, 300)
        if okD and ns.global.dev then
            table.insert(lines, 1, "Gefunden über Text '" .. needle .. "' in " .. tostring(frame:GetDebugName()))
            ns.global.dumps = ns.global.dumps or {}
            ns.global.dumps.SwingTimer = lines
        end
        if ns.db.skins.swing then pcall(skinSwing, top) end
    end
end

---------------------------------------------------------------------------
-- Blizzard-Cooldown-Manager (Essential/Utility = Symbole, BuffIcon = Buff-Symbole, BuffBar = Balken).
-- Nur Optik: Blizzard füllt Symbol, Abklingzeit, Stapel und Restzeit selbst (auch im Kampf).
-- ForeverRotation liest die Einträge weiter (GetItemFrames, isActive …) – daran ändert das nichts.
---------------------------------------------------------------------------

local CDM_VIEWERS = { "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer", "BuffBarCooldownViewer" }

local function cdmItems(viewer)
    if type(viewer) ~= "table" or type(viewer.GetItemFrames) ~= "function" then return {} end
    local ok, a = pcall(viewer.GetItemFrames, viewer)
    if not ok or type(a) ~= "table" then return {} end
    if a.GetObjectType then return { a } end
    return a
end

-- Texturen des Cooldown-Managers (Rahmen/Overlay) erkennen wir am Atlas-Namen
local function isCdmArt(tex)
    local ok, atlas = pcall(tex.GetAtlas, tex)
    if not ok or type(atlas) ~= "string" then return false end
    atlas = atlas:lower()
    -- Funktions-Grafiken bleiben: Außer-Reichweite-Schatten, Balken-Spitze
    if atlas:find("oorshadow", 1, true) or atlas:find("pip", 1, true) then return false end
    return atlas:find("cooldownmanager", 1, true) or atlas:find("cooldownviewer", 1, true)
        or atlas:find("iconframe", 1, true) or atlas:find("iconoverlay", 1, true)
end

local function iconTextureOf(item)
    local icon = item.Icon
    if icon and icon.GetObjectType and icon:GetObjectType() ~= "Texture" then icon = icon.Icon end
    if icon and icon.GetObjectType and icon:GetObjectType() == "Texture" then return icon end
end

-- Stil (Kachel/Minimal) wie bei den Aktionsknöpfen – auch beim Umschalten
function Skins.StyleCdmIcon(item)
    local e = extras[item]
    if not (e and e.cdm and e.bg) then return end
    local st = ACTION_STYLES[ns.db.skins.actionStyle] or ACTION_STYLES.tile
    e.bg:SetColorTexture(rgba(st.bg))
    e.border:SetBorderColor(rgba(st.border))
    local icon = e.icon
    if icon then
        texCoord(icon, 0.1, 0.9, 0.1, 0.9)
        local inset = st.inset
        repoint(icon, function(o)
            o:SetPoint("TOPLEFT", item, "TOPLEFT", inset, -inset)
            o:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -inset, inset)
        end)
        repoint(item.Cooldown, function(o) o:SetAllPoints(icon) end)
        repoint(item.OutOfRange, function(o) o:SetAllPoints(icon) end)
    end
end

local function skinCdmIcon(item)
    local e = ext(item)
    if e.cdm then return end
    e.cdm = true
    local icon = iconTextureOf(item)
    local holder = (item.Icon and item.Icon ~= icon and item.Icon) or item
    for _, owner in ipairs({ item, holder }) do
        for _, r in ipairs({ owner:GetRegions() }) do
            if r.IsObjectType and r:IsObjectType("MaskTexture") and icon then
                unmask(icon, r)
            elseif r ~= icon and r.IsObjectType and r:IsObjectType("Texture") and isCdmArt(r) then
                hide(r)
            end
        end
    end
    -- Kachel wie bei den Aktionsleisten: Fläche + Rand über den ganzen Eintrag, Symbol eingerückt
    e.icon = icon
    e.holder = holder
    e.bg = own(item:CreateTexture(nil, "BACKGROUND", nil, -8))
    e.bg:SetAllPoints(item)
    local over = own(CreateFrame("Frame", nil, item))
    over:SetAllPoints(item)
    over:SetFrameLevel(item:GetFrameLevel() + 2)
    e.border = W.Panel(over, { 0, 0, 0, 0 }, C.border)
    Skins.StyleCdmIcon(item)
    -- Zahlen (Ladungen, Stapel) in Mono
    for _, key in ipairs({ "ChargeCount", "Applications" }) do
        local fr = item[key]
        if fr then
            for _, r in ipairs({ fr:GetRegions() }) do
                if r.IsObjectType and r:IsObjectType("FontString") then styleFont(r, "monoBold", 11, C.text) end
            end
        end
    end
end

local function skinCdmBar(item)
    local e = ext(item)
    if e.cdm then return end
    e.cdm = true
    -- Symbol links wie bei den Icon-Ansichten
    if item.Icon then
        local icon = iconTextureOf(item)
        local holder = (item.Icon ~= icon) and item.Icon or item
        for _, r in ipairs({ holder:GetRegions() }) do
            if r.IsObjectType and r:IsObjectType("MaskTexture") and icon then
                unmask(icon, r)
            elseif r ~= icon and r.IsObjectType and r:IsObjectType("Texture") and isCdmArt(r) then
                hide(r)
            end
        end
        if icon then
            texCoord(icon, 0.08, 0.92, 0.08, 0.92)
            local over = own(CreateFrame("Frame", nil, holder))
            over:SetAllPoints(icon)
            over:SetFrameLevel(holder:GetFrameLevel() + 2)
            e.border = W.Panel(over, { 0, 0, 0, 0 }, C.borderHi)
        end
    end
    local bar = item.Bar
    if bar and bar.IsObjectType and bar:IsObjectType("StatusBar") then
        hide(bar.BarBG)
        for _, r in ipairs({ bar:GetRegions() }) do
            if r.IsObjectType and r:IsObjectType("Texture") and r ~= bar:GetStatusBarTexture() and isCdmArt(r) then hide(r) end
            if r.IsObjectType and r:IsObjectType("FontString") then styleFont(r, "monoBold", 10, C.text) end
        end
        ext(bar).defaultColor = C.gold
        flattenStatusBars(bar, 0)
        if bar.Name then styleFont(bar.Name, "bold", 10, C.text) end
        if bar.Duration then styleFont(bar.Duration, "monoBold", 10, C.text) end
    end
end

function Skins:StyleAllCdmIcons()
    for _, vname in ipairs({ "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer" }) do
        local viewer = _G[vname]
        if viewer and type(viewer.GetItemFrames) == "function" then
            local ok, items = pcall(viewer.GetItemFrames, viewer)
            if ok and type(items) == "table" then
                if items.GetObjectType then items = { items } end
                for _, item in ipairs(items) do Skins.StyleCdmIcon(item) end
            end
        end
    end
end

function Skins:SkinCooldownViewers()
    for _, vname in ipairs(CDM_VIEWERS) do
        local viewer = _G[vname]
        if viewer then
            local items = cdmItems(viewer)
            if ns.global.dev and items[1] and not (ns.global.dumps and ns.global.dumps["CDM:" .. vname]) then
                ns.global.dumps = ns.global.dumps or {}
                local ok, lines = pcall(dumpFrame, items[1], 200)
                if ok then ns.global.dumps["CDM:" .. vname] = lines end
            end
            for _, item in ipairs(items) do
                if type(item) == "table" and item.GetObjectType then
                    if vname == "BuffBarCooldownViewer" then
                        pcall(skinCdmBar, item)
                    else
                        pcall(skinCdmIcon, item)
                        pcall(Skins.StyleCdmIcon, item)   -- nach Blizzards Neu-Anordnung wieder einrücken
                    end
                end
            end
        end
    end
end

function Skins:HookCooldownViewers()
    if self.cdmHooked then return end
    self.cdmHooked = true
    for _, vname in ipairs(CDM_VIEWERS) do
        local viewer = _G[vname]
        if viewer then
            viewer:HookScript("OnShow", function() C_Timer.After(0, function() Skins:SkinCooldownViewers() end) end)
            -- neue Einträge entstehen beim Neu-Anordnen (Pool) → danach einkleiden
            for _, m in ipairs({ "RefreshLayout", "RefreshData", "Layout", "UpdateLayout", "OnAcquireItemFrame" }) do
                if type(viewer[m]) == "function" then
                    pcall(hooksecurefunc, viewer, m, function() Skins:SkinCooldownViewers() end)
                end
            end
        end
    end
    self:SkinCooldownViewers()
end

---------------------------------------------------------------------------
-- Zauberleiste des Spielers (Blizzard, PlayerCastingBarFrame): flach, Farbe je Zauberart
---------------------------------------------------------------------------

function Skins:SkinPlayerCastbar()
    local bar = _G.PlayerCastingBarFrame or _G.CastingBarFrame
    if not bar or ext(bar).cast then return end
    ext(bar).cast = true
    self:Dump(bar:GetName() or "PlayerCastingBarFrame")
    -- Rahmen/Hintergrund/Textrahmen weg, Funke (Spark) und Leuchten bleiben
    for _, r in ipairs({ bar:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") and r ~= bar:GetStatusBarTexture() and r ~= bar.Spark
            and r ~= bar.Icon then
            local ok, atlas = pcall(r.GetAtlas, r)
            local a = (ok and type(atlas) == "string") and atlas:lower() or ""
            if a:find("frame", 1, true) or a:find("background", 1, true) or a:find("textbox", 1, true)
                or a:find("border", 1, true) or r == bar.Border or r == bar.TextBorder or r == bar.Background then
                hide(r)
            end
        end
    end
    hide(bar.Border)
    hide(bar.TextBorder)
    hide(bar.Background)
    ext(bar).defaultColor = C.gold
    flattenStatusBars(bar, 0)
    styleFont(bar.Text, "monoBold", 11, C.text)
    texCoord(bar.Icon, 0.08, 0.92, 0.08, 0.92)
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function Skins:HookCharacter()
    if self.charHooked or not CharacterFrame then return end
    self.charHooked = true
    CharacterFrame:HookScript("OnShow", function()
        Skins:SkinCharacter()
        C_Timer.After(0, function() Skins:UpdateCharacter(); Skins:SkinStats() end)
    end)
    for _, fn in ipairs({ "PaperDollFrame_UpdateStats", "PaperDollFrame_UpdateSidebarTabs" }) do
        if type(_G[fn]) == "function" then
            hooksecurefunc(fn, function()
                if extras[CharacterFrame] and extras[CharacterFrame].character then Skins:SkinStats() end
            end)
        end
    end
    if CharacterFrame:IsShown() then
        self:SkinCharacter()
        self:UpdateCharacter()
    end
end

function Skins:HookBags()
    for _, f in ipairs(bagFrames()) do
        if not ext(f).hooked then
            ext(f).hooked = true
            f:HookScript("OnShow", function(self)
                Skins:SkinBag(self)
                C_Timer.After(0, function() Skins:UpdateBag(self) end)
            end)
            if type(f.UpdateItems) == "function" then
                pcall(hooksecurefunc, f, "UpdateItems", function(self) Skins:UpdateBag(self) end)
            end
            if f:IsShown() then
                self:SkinBag(f)
                self:UpdateBag(f)
            end
        end
    end
end

-- Was eine Gruppe beim Einschalten tut (Haken einmalig, Einkleiden idempotent)
local BUILD = {
    character = function() Skins:HookCharacter(); Skins:UpdateCharacter() end,
    bags = function() Skins:HookBags(); Skins:UpdateBags() end,
    actionbars = function() Skins:SkinActionBars(); Skins:StyleActionBars() end,
    loot = function() Skins:HookLoot(); Skins:UpdateLoot() end,
    micro = function() Skins:SkinMicroMenu(); Skins:SkinBagBar() end,
    xp = function()
        Skins:SkinStatusBars()
        Skins:HideDividers()
        if StatusTrackingBarManager and not Skins.xpHooked then
            Skins.xpHooked = true
            hookDividerMethods(StatusTrackingBarManager, 0)
            for _, m in ipairs({ "UpdateBarsShown", "LayoutBars", "UpdateBars" }) do
                if type(StatusTrackingBarManager[m]) == "function" then
                    pcall(hooksecurefunc, StatusTrackingBarManager, m, function() C_Timer.After(0, function() Skins:HideDividers() end) end)
                end
            end
        end
    end,
    swing = function() Skins:SkinSwingTimers() end,
    cdm = function() Skins:HookCooldownViewers(); Skins:SkinCooldownViewers() end,
    castbar = function() Skins:SkinPlayerCastbar() end,
}
-- geschützte Knöpfe (Aktionsleisten, Mikromenü, CDM): nur außerhalb des Kampfs
local PROTECTED = { actionbars = true, micro = true, cdm = true }

function Skins:SyncGroup(group)
    local function run()
        local g = Undo.groups["skins." .. group]
        if wanted(group) then
            if g and g.on == false then Undo.Reapply("skins." .. group) end
            BUILD[group]()
        elseif g and g.on then
            Undo.Revert("skins." .. group)
        end
    end
    if PROTECTED[group] then ns:AfterCombat("skin_" .. group, run) else run() end
end

function Skins:SyncAll()
    for _, group in ipairs(GROUP_KEYS) do self:SyncGroup(group) end
end

-- Methoden einer Gruppe zuordnen: laufen nur, wenn die Gruppe an ist, und merken ihre Änderungen
local METHOD_GROUP = {
    HookCharacter = "character", UpdateCharacter = "character", SkinCharacter = "character", SkinStats = "character",
    HookBags = "bags", UpdateBags = "bags", UpdateBag = "bags", UpdateBagButtons = "bags", SkinBag = "bags",
    SkinActionBars = "actionbars", StyleActionBars = "actionbars",
    HookLoot = "loot", UpdateLoot = "loot", SkinLootWindow = "loot",
    SkinMicroMenu = "micro", SkinBagBar = "micro", StyleMicroButtons = "micro",
    SkinStatusBars = "xp", HideDividers = "xp",
    SkinSwingTimers = "swing", FindSwingTimer = "swing",
    HookCooldownViewers = "cdm", SkinCooldownViewers = "cdm", StyleAllCdmIcons = "cdm",
    SkinPlayerCastbar = "castbar",
}
for method, group in pairs(METHOD_GROUP) do
    local fn = Skins[method]
    Skins[method] = function(self, ...)
        local results
        inGroup(group, function(...) results = { fn(self, ...) } end, ...)
        if results then return unpack(results) end
    end
end

-- Barhöhen für den Tipp im Einstellungsfenster: wie groß Mikromenü/Taschen im
-- Bearbeitungsmodus sein müssten, damit sie so hoch wie die Aktionsknöpfe sind.
function Skins:BarSizeAdvice()
    local ref = _G.ActionButton1
    if not (ref and UIParent) then return nil end
    local base = UIParent:GetEffectiveScale()
    local target = ref:GetHeight() * ref:GetEffectiveScale() / base
    local out = { action = target }
    for key, b in pairs({ micro = _G.CharacterMicroButton, bags = _G.MainMenuBarBackpackButton }) do
        if b and b:GetHeight() > 0 then
            local rel = b:GetEffectiveScale() / base
            out[key] = b:GetHeight() * rel
            out[key .. "Pct"] = math.floor(target / b:GetHeight() * 20 + 0.5) * 5   -- auf 5 % gerundet
            out[key .. "Now"] = math.floor(rel * 100 + 0.5)
        end
    end
    return out
end

function Skins:Init()
    ns.db.skins = ns.db.skins or {}
    if not self.baseHooked then
        self.baseHooked = true
        if PanelTemplates_SelectTab then
            hooksecurefunc("PanelTemplates_SelectTab", function(tab) setTabSelected(tab, true) end)
        end
        if PanelTemplates_DeselectTab then
            hooksecurefunc("PanelTemplates_DeselectTab", function(tab) setTabSelected(tab, false) end)
        end
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "ADDON_LOADED", "LOOT_OPENED", "EQUIPMENT_SETS_CHANGED",
                "PLAYER_ENTER_COMBAT", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_ENTERING_WORLD", "LOOT_SLOT_CLEARED" }) do
            ev:RegisterEvent(e)
        end
        ev:SetScript("OnEvent", function(_, event)
            if not ns:ModuleEnabled(Skins) then return end
            if event == "BAG_UPDATE_DELAYED" or event == "EQUIPMENT_SETS_CHANGED" then
                Skins:UpdateBags()
            elseif event == "PLAYER_EQUIPMENT_CHANGED" then
                Skins:UpdateCharacter()
            elseif event == "PLAYER_XP_UPDATE" or event == "UPDATE_EXHAUSTION" or event == "PLAYER_ENTERING_WORLD" then
                C_Timer.After(0, function() Skins:HideDividers() end)
            elseif event == "PLAYER_ENTER_COMBAT" then
                -- Schwungtimer erscheint mit dem Autoangriff
                C_Timer.After(1, function() Skins:FindSwingTimer() end)
            elseif event == "LOOT_OPENED" or event == "LOOT_SLOT_CLEARED" then
                C_Timer.After(0, function() Skins:UpdateLoot() end)
            else
                -- falls Fenster erst später geladen werden
                Skins:HookCharacter()
                Skins:HookBags()
                Skins:HookLoot()
            end
        end)
        C_Timer.After(2, function() Skins:HideDividers() end)
        C_Timer.After(6, function() Skins:FindSwingTimer() end)
    end
    self:SyncAll()
    -- CDM-Fenster entstehen etwas später
    C_Timer.After(1, function() Skins:SyncGroup("cdm") end)
end

function Skins:Enable() self:Init() end

function Skins:Disable()
    for _, group in ipairs(GROUP_KEYS) do
        local g = Undo.groups["skins." .. group]
        if g and g.on then
            if PROTECTED[group] then
                ns:AfterCombat("skin_" .. group, function() Undo.Revert("skins." .. group) end)
            else
                Undo.Revert("skins." .. group)
            end
        end
    end
end

-- Alles live: Gruppen ein/aus, Stil, Hintergründe, Qualitätsrand/Stufe
function Skins:ApplySettings()
    self:SyncAll()
    ns:AfterCombat("actionStyle", function()
        Skins:StyleActionBars()
        Skins:StyleAllCdmIcons()
        Skins:StyleMicroButtons()
    end)
    self:UpdateCharacter()
    self:UpdateBags()
    self:UpdateSegments()
end

-- Akzentfarbe: Änderungen erneut anwenden (Farben werden beim Anwenden gelesen)
function Skins:OnAccentChanged()
    for _, group in ipairs(GROUP_KEYS) do
        local g = Undo.groups["skins." .. group]
        if g and g.on and not PROTECTED[group] then Undo.Reapply("skins." .. group) end
    end
    ns:AfterCombat("skinAccent", function()
        for group in pairs(PROTECTED) do
            local g = Undo.groups["skins." .. group]
            if g and g.on then Undo.Reapply("skins." .. group) end
        end
    end)
end

---------------------------------------------------------------------------
-- Baukasten für weitere Dateien (SkinsUI.lua, SkinsWindows.lua, Tooltip.lua, Menus.lua)
---------------------------------------------------------------------------

-- Weitere Gruppe anmelden: ns.db.skins[key] schaltet sie, build() kleidet ein (läuft in der Gruppe).
function Skins:RegisterGroup(key, build, protected)
    if not BUILD[key] then GROUP_KEYS[#GROUP_KEYS + 1] = key end
    BUILD[key] = build
    if protected then PROTECTED[key] = true end
end

-- Aufbau eines beliebigen Objekts speichern (nur /zyui dev), z. B. für namenlose Menüs
function Skins:DumpObject(obj, key, force)
    if not obj or not (ns.global.dev or force) then return nil end
    ns.global.dumps = ns.global.dumps or {}
    if ns.global.dumps[key] and not force then return ns.global.dumps[key] end
    ns.global.dumps[key] = dumpFrame(obj, 600)
    return ns.global.dumps[key]
end

Skins.kit = {
    extras = extras, ext = ext, hide = hide, own = own, hideTextures = hideTextures, texCoord = texCoord,
    repoint = repoint, recolor = recolor, vertex = vertex, unmask = unmask, backdrop = backdrop, goldLine = goldLine,
    styleFont = styleFont, skinClose = skinClose, skinWindow = skinWindow, skinInset = skinInset, skinTab = skinTab,
    skinButton = skinButton, skinIconButton = skinIconButton, hideAtlasTree = hideAtlasTree,
    setTabSelected = setTabSelected, skinItemButton = skinItemButton, qualityColor = qualityColor,
    wanted = wanted, inGroup = inGroup,
}
