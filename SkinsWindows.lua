-- ZyborcUI – Fenster-Baukasten: Blizzard-Fenster allgemein einkleiden (Freunde, Gilde, Berufe, Händler,
-- Post, Quest-Dialog, Zauberbuch, Weltkarte, Gruppensuche, Sammlungen …).
--
-- Statt jedes Fenster einzeln zu vermessen, läuft ein Baum-Durchgang über das Fenster und erkennt die
-- üblichen Blizzard-Vorlagen an ihren Teilen:
--   * Textknopf (UIPanelButtonTemplate): .Left/.Middle/.Right       → flacher Knopf
--   * Bildlaufleiste (MinimalScrollBar/WowTrimScrollBar): .Track/.Thumb, alte Form: ThumbTexture
--   * Eingabefeld/Suchfeld (InputBoxTemplate/SearchBoxTemplate): EditBox mit Left/Middle/Right
--   * Auswahlfeld (WowStyle1DropdownTemplate / UIDropDownMenuTemplate)
--   * Häkchen (UICheckButtonTemplate): CheckButton mit Häkchen-Textur
--   * Innenfläche (InsetFrameTemplate): Frame mit NineSlice
--   * Reiter (PanelTabButtonTemplate/TabSystem)
-- Nur Optik über ns.Undo (live abschaltbar), nur hooksecurefunc/HookScript. Fenster aus Blizzard-
-- Addons, die erst später geladen werden, kommen über ADDON_LOADED dazu. Beim Öffnen wird der Baum
-- erneut durchlaufen (neue Kinder), jedes Teil merkt sich, dass es schon eingekleidet ist.

local _, ns = ...
local T = ns.Theme
local C = T.color
local rgba = ns.rgba
local W = ns.W
local Skins = ns.Skins
local K = Skins.kit
local ext, hide, own, hideTextures, backdrop = K.ext, K.hide, K.own, K.hideTextures, K.backdrop
local styleFont, skinButton, skinTab, skinInset, skinWindow, skinClose = K.styleFont, K.skinButton, K.skinTab, K.skinInset,
    K.skinWindow, K.skinClose

local SW = {}
ns.SkinsWindows = SW

---------------------------------------------------------------------------
-- Erkennen
---------------------------------------------------------------------------

-- Nur echte, nicht geschützte Objekte anfassen (geschützte Blizzard-Objekte werfen sonst Fehler)
local function usable(o)
    if type(o) ~= "table" or type(o.GetObjectType) ~= "function" then return false end
    if o.IsForbidden then
        local ok, forbidden = pcall(o.IsForbidden, o)
        if not ok or forbidden then return false end
    end
    return true
end
SW.Usable = usable

-- Name eines Objekts nur, wenn er wirklich ein Text ist (in Forever liefert GetName bei manchen Objekten eine Tabelle)
local function nameOf(o)
    if type(o) ~= "table" or type(o.GetName) ~= "function" then return nil end
    local ok, n = pcall(o.GetName, o)
    if ok and type(n) == "string" and not ns.isSecret(n) then return n end
    return nil
end
SW.NameOf = nameOf

local function isType(o, t)
    if not usable(o) then return false end
    local ok, is = pcall(o.IsObjectType, o, t)
    return ok and is or false
end

local function texInfo(tex)
    if not isType(tex, "Texture") then return "" end
    local okA, atlas = pcall(tex.GetAtlas, tex)
    local okT, file = pcall(tex.GetTexture, tex)
    return string.lower(tostring(okA and atlas or "") .. " " .. tostring(okT and file or ""))
end

local function isTexture(o) return isType(o, "Texture") end

-- Reiter (TabSystem/Kategorie-Reiter): haben aktive Seitenteile; im Zauberbuch zusätzlich ein Symbol (gemessen 23.11.)
local function isTabButton(b)
    return isType(b, "Button") and (isTexture(b.LeftActive) or isTexture(b.MiddleActive)) and true or false
end

local function isTextButton(b)
    if b and (b.Icon or b.icon) then return false end   -- Knöpfe mit Symbol nie komplett leeren
    return isType(b, "Button") and isTexture(b.Left) and isTexture(b.Right) and (isTexture(b.Middle) or isTexture(b.Center))
        and (b.GetFontString and b:GetFontString() or b.Text)
end

-- Rote Symbol-Kacheln ohne Text (Schließen/Vergrößern/Verkleinern): das Symbol IST die Grafik (gemessen 23.11.:
-- RedButton-Exit/-Expand/-Condense/-MiniCondense). → Zeichen im ZyborcUI-Stil statt leerem Kästchen.
local function redGlyph(b)
    if not isType(b, "Button") then return nil end
    local fs = b.Text or (b.GetFontString and b:GetFontString())
    if fs then
        local ok, t = pcall(fs.GetText, fs)
        if ok and type(t) == "string" and t ~= "" then return nil end
    end
    local info = texInfo(b.GetNormalTexture and b:GetNormalTexture())
    if not info:find("redbutton", 1, true) then return nil end
    if info:find("exit", 1, true) then return "×" end
    if info:find("expand", 1, true) then return "+" end
    if info:find("condense", 1, true) then return "–" end
    return nil
end

local function skinGlyphButton(b, glyph)
    if ext(b).glyph then return end
    ext(b).glyph = true
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
        if b[get] then hide(b[get](b)) end
    end
    for _, r in ipairs({ b:GetRegions() }) do
        if isType(r, "Texture") then hide(r) end
    end
    local x = own(W.Text(b, "bold", glyph == "×" and 16 or 15, nil, C.textDim))
    x:SetPoint("CENTER", 0, glyph == "–" and 1 or 0)
    x:SetText(glyph)
    b:HookScript("OnEnter", function() x:SetTextColor(rgba(C.gold)) end)
    b:HookScript("OnLeave", function() x:SetTextColor(rgba(C.textDim)) end)
end
SW.SkinGlyphButton = skinGlyphButton
SW.RedGlyph = redGlyph

local function isRedButton(b)
    if not isType(b, "Button") or b.Left then return false end
    -- nur rote TEXT-Knöpfe ("Contribute"); Symbol-Kacheln ohne Text bekommen ein Zeichen (redGlyph)
    if redGlyph(b) then return false end
    local n = b.GetNormalTexture and b:GetNormalTexture()
    local info = texInfo(n)
    return info:find("redbutton", 1, true) or info:find("ui-panel-button-up", 1, true)
end

local function isModernScrollBar(f)
    return f and f.Track and (f.Back or f.Forward or (f.Track.Thumb))
end

local function isOldScrollBar(f)
    return isType(f, "Slider") and (f.ThumbTexture or (f.GetThumbTexture and f:GetThumbTexture()))
        and (f.ScrollUpButton or f.ScrollDownButton or (nameOf(f) and _G[nameOf(f) .. "ScrollUpButton"]))
end

local function isDropdown(f)
    if not f then return false end
    if f.Arrow and f.Background and (f.Text or f.GetText) and not isType(f, "EditBox") then return true end
    local name = nameOf(f)
    return name and _G[name .. "Left"] and _G[name .. "Middle"] and _G[name .. "Right"] and _G[name .. "Button"] and true or false
end

-- Normal-Textur ist ein Symbol (Datei-ID oder Interface\Icons) statt Knopf-Grafik
local function hasIconTexture(b)
    local n = b.GetNormalTexture and b:GetNormalTexture()
    if not n then return false end
    local okA, atlas = pcall(n.GetAtlas, n)
    local okT, file = pcall(n.GetTexture, n)
    if okA and atlas then return false end
    return okT and (type(file) == "number" or (type(file) == "string" and file:lower():find("icons", 1, true))) and true or false
end

local function isCheck(b)
    if not isType(b, "CheckButton") then return false end
    -- Reiter mit Symbol (Zauberbuch-Schulen) sind auch CheckButtons – die sind keine Häkchen (gemessen 23.11.)
    if hasIconTexture(b) or b.Icon or b.icon then return false end
    local w, h = b:GetSize()
    if (w or 0) > 36 or (h or 0) > 36 then return false end
    local info = texInfo(b:GetNormalTexture()) .. texInfo(b:GetCheckedTexture())
    return info:find("check", 1, true) ~= nil
end

---------------------------------------------------------------------------
-- Einkleiden
---------------------------------------------------------------------------

local function flatThumb(thumb, parent)
    if not thumb then return end
    if isTexture(thumb) then
        K.recolor(thumb, C.borderHi, 0.55)
        return
    end
    hideTextures(thumb)
    for _, k in ipairs({ "Begin", "End", "Middle", "upBegin", "upEnd", "upMiddle", "overBegin", "overEnd", "overMiddle" }) do
        hide(thumb[k])
    end
    local e = ext(thumb)
    if not e.flat then
        e.flat = own(thumb:CreateTexture(nil, "ARTWORK", nil, 5))
        e.flat:SetPoint("TOPLEFT", 2, -1)
        e.flat:SetPoint("BOTTOMRIGHT", -2, 1)
        e.flat:SetColorTexture(rgba(C.borderHi))
        thumb:HookScript("OnEnter", function() e.flat:SetColorTexture(rgba(C.gold)) end)
        thumb:HookScript("OnLeave", function() e.flat:SetColorTexture(rgba(C.borderHi)) end)
    end
end

local function dimArrow(b)
    if not b then return end
    for _, r in ipairs({ b:GetRegions() }) do
        if isTexture(r) then K.vertex(r, C.textDim, 0.9) end
    end
end

local function skinScrollBar(sb)
    if not sb or ext(sb).scroll then return end
    ext(sb).scroll = true
    if isModernScrollBar(sb) then
        hideTextures(sb)
        hide(sb.Background)
        local track = sb.Track
        hideTextures(track)
        for _, k in ipairs({ "Begin", "End", "Middle" }) do hide(track[k]) end
        backdrop(track, { 0, 0, 0, 0.30 }, C.border)
        flatThumb(track.Thumb, track)
        dimArrow(sb.Back)
        dimArrow(sb.Forward)
    else
        local name = nameOf(sb)
        hideTextures(sb, { [sb.ThumbTexture or (sb.GetThumbTexture and sb:GetThumbTexture()) or false] = true })
        if name then
            for _, s in ipairs({ "Top", "Bottom", "Middle", "Track", "BG" }) do hide(_G[name .. s]) end
        end
        backdrop(sb, { 0, 0, 0, 0.30 }, C.border)
        flatThumb(sb.ThumbTexture or (sb.GetThumbTexture and sb:GetThumbTexture()))
        dimArrow(sb.ScrollUpButton or (name and _G[name .. "ScrollUpButton"]))
        dimArrow(sb.ScrollDownButton or (name and _G[name .. "ScrollDownButton"]))
    end
end
SW.SkinScrollBar = skinScrollBar

local function skinEdit(eb)
    if not eb or ext(eb).edit then return end
    local name = nameOf(eb)
    local found = false
    for _, k in ipairs({ "Left", "Middle", "Mid", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
        local t = eb[k] or (name and _G[name .. k])
        if isTexture(t) then hide(t); found = true end
    end
    if eb.NineSlice then hide(eb.NineSlice); found = true end
    if not found then return end
    ext(eb).edit = true
    local bd = backdrop(eb, { 0, 0, 0, 0.45 }, C.border)
    bd:ClearAllPoints()
    bd:SetPoint("TOPLEFT", -5, 0)
    bd:SetPoint("BOTTOMRIGHT", 0, 0)
    styleFont(eb, "text", 12)
    eb:HookScript("OnEditFocusGained", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    eb:HookScript("OnEditFocusLost", function() bd.panel:SetBorderColor(rgba(C.border)) end)
end
SW.SkinEdit = skinEdit

local function skinDropdown(dd)
    if not dd or ext(dd).dropdown then return end
    ext(dd).dropdown = true
    local name = nameOf(dd)
    if dd.Background then
        hide(dd.Background)
        local bd = backdrop(dd, C.bgLight, C.border)
        dd:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
        dd:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
        styleFont(dd.Text, "text", 12)
    elseif name then
        for _, s in ipairs({ "Left", "Middle", "Right" }) do hide(_G[name .. s]) end
        local bd = backdrop(dd, C.bgLight, C.border)
        bd:ClearAllPoints()
        bd:SetPoint("TOPLEFT", 18, -2)
        bd:SetPoint("BOTTOMRIGHT", -18, 6)
        styleFont(_G[name .. "Text"], "text", 12)
    end
end
SW.SkinDropdown = skinDropdown

local function skinCheck(cb)
    if not cb or ext(cb).check then return end
    ext(cb).check = true
    hide(cb:GetNormalTexture())
    hide(cb:GetPushedTexture())
    local hl = cb:GetHighlightTexture()
    if hl then K.recolor(hl, C.gold, 0.15) end
    local bd = backdrop(cb, { 0, 0, 0, 0.45 }, C.borderHi)
    bd:ClearAllPoints()
    bd:SetPoint("TOPLEFT", 5, -5)
    bd:SetPoint("BOTTOMRIGHT", -5, 5)
    local checked = cb:GetCheckedTexture()
    if checked then K.vertex(checked, C.gold) end
end

local function skinRedButton(b)
    if not b or ext(b).red then return end
    ext(b).red = true
    hide(b:GetNormalTexture())
    hide(b:GetPushedTexture())
    hide(b.GetDisabledTexture and b:GetDisabledTexture())
    local hl = b:GetHighlightTexture()
    if hl then K.recolor(hl, C.gold, 0.12) end
    local bd = backdrop(b, C.bgLight, C.border, 1)
    local fs = b.Text or (b.GetFontString and b:GetFontString())
    styleFont(fs, "bold", 11)
    b:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    b:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
end

-- Beliebiger Knopf mit Beschriftung (Dialoge): alle Grafiken weg, flache Fläche – egal welche Vorlage
local function flatButton(b)
    local e0 = ext(b)
    if not isType(b, "Button") or e0.button or e0.red or e0.flat or e0.tab or e0.dropdown or e0.iconbtn or e0.scroll then return end
    local fs = b.Text or (b.GetFontString and b:GetFontString())
    if not fs then return end
    -- Gegenstands-/Symbolknöpfe (Würfeln, Gegenstand im Dialog) behalten ihre Grafik
    local name = nameOf(b)
    if b.Icon or b.icon or b.IconTexture or (name and _G[name .. "IconTexture"]) then return end
    -- Münzen (Gold/Silber/Kupfer in Geldanzeigen): das Münzsymbol IST die Knopf-Grafik (gemessen 23.11., Lehrer)
    if name and (name:find("GoldButton") or name:find("SilverButton") or name:find("CopperButton")) then return end
    local info = texInfo(b.GetNormalTexture and b:GetNormalTexture())
    if info:find("money", 1, true) or info:find("coin", 1, true) or info:find("goldicon", 1, true) then return end
    local parent = b:GetParent()
    local pname = nameOf(parent)
    if pname and pname:find("MoneyFrame") then return end
    if parent and (parent.GoldButton or parent.SilverButton or parent.CopperButton) then return end
    ext(b).flat = true
    for _, r in ipairs({ b:GetRegions() }) do
        if isType(r, "Texture") and r ~= (b.GetHighlightTexture and b:GetHighlightTexture()) then hide(r) end
    end
    hide(b.GetNormalTexture and b:GetNormalTexture())
    hide(b.GetPushedTexture and b:GetPushedTexture())
    hide(b.GetDisabledTexture and b:GetDisabledTexture())
    local hl = b.GetHighlightTexture and b:GetHighlightTexture()
    if hl then K.recolor(hl, C.gold, 0.12) end
    local bd = backdrop(b, C.bgLight, C.border, 1)
    styleFont(fs, "bold", 11)
    b:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    b:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
end

local function flatButtons(f, depth)
    if not usable(f) or depth < 0 then return end
    for _, child in ipairs({ f:GetChildren() }) do
        if isType(child, "Button") and not isType(child, "CheckButton") then flatButton(child) end
        flatButtons(child, depth - 1)
    end
end
SW.FlatButtons = flatButtons

-- Innenflächen erkennen: kein Knopf, hat NineSlice (InsetFrameTemplate) oder heißt …Inset
local function isInset(f, key)
    if isType(f, "Button") or isType(f, "EditBox") then return false end
    if key and key:find("Inset") then return true end
    local name = nameOf(f)
    if name and name:find("Inset$") then return true end
    return f.NineSlice and f.Bg and true or false
end

-- Kinder-Schlüssel (für "Inset"-Namen) einmal je Elternrahmen
local function childKeys(f)
    local keys = {}
    for k, v in pairs(f) do
        if type(k) == "string" and type(v) == "table" and v.GetObjectType then keys[v] = k end
    end
    return keys
end

local SKIP = { ScrollTarget = true, ModelScene = true, Model = true }

-- Baum durchlaufen und Bekanntes einkleiden
local function skinTree(f, depth, keys)
    if not usable(f) or depth < 0 then return end
    local okK, k = pcall(childKeys, f)
    keys = okK and k or {}
    for _, child in ipairs({ f:GetChildren() }) do
        local key = keys[child]
        if usable(child) and not (key and SKIP[key]) and not isType(child, "ModelScene") and not isType(child, "PlayerModel")
            and not isType(child, "Model") and not isType(child, "Cooldown") then
            if isModernScrollBar(child) or isOldScrollBar(child) then
                skinScrollBar(child)
            elseif isType(child, "EditBox") then
                skinEdit(child)
                skinTree(child, depth - 1)
            elseif isDropdown(child) then
                skinDropdown(child)
            elseif redGlyph(child) then
                if redGlyph(child) == "×" then skinClose(child) else skinGlyphButton(child, redGlyph(child)) end
            elseif isTabButton(child) then
                skinTab(child)
                local icon = child.Icon or child.icon
                if icon and child.IconMask then K.unmask(icon, child.IconMask) end
            elseif isTextButton(child) then
                skinButton(child)
            elseif isRedButton(child) then
                skinRedButton(child)
            elseif isCheck(child) then
                skinCheck(child)
            elseif key == "CloseButton" or key == "ClosePanelButton" then
                skinClose(child)
            else
                if isInset(child, key) then skinInset(child) end
                skinTree(child, depth - 1)
            end
        end
    end
end
SW.SkinTree = skinTree

local function skinTabs(frame)
    local name = nameOf(frame)
    local tabs = {}
    if type(frame.Tabs) == "table" then for _, t in ipairs(frame.Tabs) do tabs[#tabs + 1] = t end end
    if frame.TabSystem and type(frame.TabSystem.tabs) == "table" then
        for _, t in ipairs(frame.TabSystem.tabs) do tabs[#tabs + 1] = t end
    end
    if name then
        for i = 1, 10 do
            local t = _G[name .. "Tab" .. i]
            if t then tabs[#tabs + 1] = t end
        end
    end
    -- Zauberbuch: Schul-Reiter mit Symbol
    if name == "SpellBookFrame" then
        for i = 1, 8 do
            local t = _G["SpellBookSkillLineTab" .. i]
            if t then tabs[#tabs + 1] = t end
        end
    end
    for _, t in ipairs(tabs) do if usable(t) then skinTab(t) end end
end

-- Ganzes Fenster: Rahmen + Baum + Reiter
-- Karten-Grafiken (Flugkarte) wieder zeigen: alles Große, das unser Einkleiden unsichtbar gemacht hat (Rahmen und
-- Kanten sind schmal und bleiben weg). Die Karte liegt in Forever nicht direkt am Fenster (gemessen 23.11.).
local function keepMapTextures(frame, depth)
    depth = depth or 4
    if not usable(frame) or depth < 0 then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if isType(r, "Texture") then
            local okA, alpha = pcall(r.GetAlpha, r)
            local w, h = r:GetSize()
            local name = (nameOf(r) or ""):lower()
            local info = texInfo(r)
            local mapLike = name:find("map", 1, true) or info:find("taxi", 1, true) or info:find("flightmap", 1, true)
            if okA and alpha == 0 and (mapLike or ((w or 0) >= 200 and (h or 0) >= 200)) then
                ns.Undo.Change(r, "alpha", function(o) o:SetAlpha(1) end)
            end
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do keepMapTextures(child, depth - 1) end
end

local function skinPanel(frame, opts)
    if not usable(frame) then return end
    opts = opts or {}
    if not opts.noWindow then skinWindow(frame) end
    if opts.borderFrame and frame.BorderFrame then
        local bf = frame.BorderFrame
        hideTextures(bf)
        hide(bf.NineSlice)
        hide(bf.Bg)
        hide(bf.TitleBg)
        hide(bf.TopTileStreaks)
        hide(bf.PortraitContainer)
        if bf.TitleContainer then styleFont(bf.TitleContainer.TitleText, "bold", 12, C.gold) end
        skinClose(bf.CloseButton)
        -- nur ein dünner Rand (keine Fläche: die Karte liegt darunter)
        local e = ext(bf)
        if not e.edge then
            local edge = CreateFrame("Frame", nil, bf)
            edge:SetAllPoints(bf)
            edge:SetFrameLevel(bf:GetFrameLevel() + 1)
            edge.panel = ns.CK.Panel(edge, { 0, 0, 0, 0 }, C.borderHi, ns.CK.RadiusFor(ns.CK.SafeSize(bf)))
            e.edge = own(edge)
        end
    end
    for _, k in ipairs({ "Inset", "LeftInset", "RightInset" }) do
        if frame[k] then skinInset(frame[k]) end
    end
    skinTabs(frame)
    skinTree(frame, opts.depth or 6)
    -- übrige beschriftete Knöpfe (rote Blizzard-Knöpfe wie "Contribute") flach
    if not opts.noWindow then flatButtons(frame, opts.depth or 6) end
    -- nach dem Baum (der die Innenfläche leert): Karte wieder zeigen
    if opts.keepMap then keepMapTextures(frame) end
    for _, extra in ipairs(opts.extra or {}) do
        local f = type(extra) == "string" and _G[extra] or extra
        if usable(f) then
            if opts.extraWindows then skinWindow(f) end
            skinTabs(f)
            skinTree(f, opts.depth or 6)
        end
    end
end
SW.SkinPanel = skinPanel

---------------------------------------------------------------------------
-- Fensterliste: Gruppe → { Fenstername, Blizzard-Addon (lädt später), Optionen }
---------------------------------------------------------------------------

local WINDOWS = {
    social = {
        { "FriendsFrame", nil, { extra = { "WhoFrame", "RaidFrame", "FriendsListFrame", "IgnoreListFrame", "RecruitAFriendFrame" } } },
        { "AddFriendFrame" }, { "FriendsFriendsFrame" }, { "RaidInfoFrame" },
        { "CommunitiesFrame", "Blizzard_Communities" }, { "GuildFrame", "Blizzard_GuildUI" },
        { "ChannelFrame", "Blizzard_Channels" }, { "GuildBankFrame", "Blizzard_GuildBankUI" },
    },
    professions = {
        { "ProfessionsFrame", "Blizzard_Professions" }, { "TradeSkillFrame", "Blizzard_TradeSkillUI" },
        { "ClassTrainerFrame", "Blizzard_TrainerUI" }, { "CraftFrame", "Blizzard_CraftUI" },
        { "ProfessionsBookFrame", "Blizzard_ProfessionsBook" },
    },
    vendors = {
        { "MerchantFrame" }, { "MailFrame", nil, { extra = { "InboxFrame", "SendMailFrame" } } }, { "OpenMailFrame" },
        { "GossipFrame" }, { "QuestFrame" }, { "TradeFrame" }, { "BankFrame" }, { "ItemTextFrame" }, { "TabardFrame" },
        { "PetStableFrame" }, { "TaxiFrame", nil, { keepMap = true } }, { "GuildRegistrarFrame" }, { "PetitionFrame" },
        { "AuctionHouseFrame", "Blizzard_AuctionHouseUI" }, { "AuctionFrame", "Blizzard_AuctionUI" },
        { "ItemSocketingFrame", "Blizzard_ItemSocketingUI" },
    },
    spellbook = {
        { "PlayerSpellsFrame", "Blizzard_PlayerSpells" }, { "SpellBookFrame" }, { "ClassTalentFrame", "Blizzard_ClassTalentUI" },
        { "PlayerTalentFrame", "Blizzard_TalentUI" }, { "TalentFrame", "Blizzard_TalentUI" }, { "MacroFrame", "Blizzard_MacroUI" },
    },
    worldmap = {
        { "WorldMapFrame", nil, { noWindow = true, borderFrame = true, depth = 3 } },
        { "BattlefieldMapFrame", "Blizzard_BattlefieldMap", { noWindow = true, borderFrame = true, depth = 2 } },
        { "QuestLogFrame" },
        { "FlightMapFrame", "Blizzard_FlightMap", { noWindow = true, borderFrame = true, depth = 2 } },
    },
    journals = {
        { "PVEFrame" }, { "LFGParentFrame" }, { "PVPUIFrame", "Blizzard_PVPUI" }, { "CollectionsJournal", "Blizzard_Collections" },
        { "AchievementFrame", "Blizzard_AchievementUI" }, { "CalendarFrame", "Blizzard_Calendar" },
        { "EncounterJournal", "Blizzard_EncounterJournal" }, { "InspectFrame", "Blizzard_InspectUI" }, { "DressUpFrame" },
        { "AddonList" }, { "TimeManagerFrame", "Blizzard_TimeManager" }, { "WardrobeFrame", "Blizzard_Collections" },
    },
}
SW.WINDOWS = WINDOWS
SW.GROUPS = { "social", "professions", "vendors", "spellbook", "worldmap", "journals" }

---------------------------------------------------------------------------
-- Dunkle Texte aufhellen: Blizzard schreibt Quest-/Gesprächs-/Buchtexte dunkelbraun für Pergament – auf unserer
-- nachtblauen Fläche unlesbar (gemessen 23.11., GossipFrame). Jeder FontString mit dunkler Farbe wird hell,
-- bekannte Überschriften golden. Blizzard färbt beim Neubefüllen zurück → nach jedem Füllen erneut.
---------------------------------------------------------------------------

local HEADLINES = { QuestInfoTitleHeader = true, QuestProgressTitleText = true, QuestInfoDescriptionHeader = true,
    QuestInfoObjectivesHeader = true, QuestInfoRewardsHeader = true, QuestTitleText = true, ItemTextPageText = false }

local function isDark(fs)
    local ok, r, g, b = pcall(fs.GetTextColor, fs)
    if not ok or type(r) ~= "number" or ns.isSecret(r) then return false end
    return (0.299 * r + 0.587 * g + 0.114 * b) < 0.4
end

-- dunkle Farbcodes im Text (|cff000000 …) hell machen
local function lightCodes(txt)
    return (txt:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", function(a, r, g, b)
        local lum = (0.299 * tonumber(r, 16) + 0.587 * tonumber(g, 16) + 0.114 * tonumber(b, 16)) / 255
        if lum < 0.4 then return "|cffebeef4" end
        return "|c" .. a .. r .. g .. b
    end))
end

local function brightenFont(fs)
    local okT, txt = pcall(fs.GetText, fs)
    if okT and type(txt) == "string" and not ns.isSecret(txt) and txt:find("|c%x%x%x%x%x%x%x%x") then
        local new = lightCodes(txt)
        if new ~= txt then pcall(fs.SetText, fs, new) end
    end
    local name = nameOf(fs)
    local headline = name and HEADLINES[name]
    if not (headline or isDark(fs)) then return end
    local ok, r, g, b, a = pcall(fs.GetTextColor, fs)
    if not ok then return end
    ns.Undo.Change(fs, "textcolor", function(o)
        if headline then o:SetTextColor(rgba(C.gold)) else o:SetTextColor(rgba(C.text)) end
    end, "textcolor", function(o) o:SetTextColor(r, g, b, a) end)
end

-- Pergament-/Quest-Hintergründe (Blizzard-Grafiken für helles Papier) – erkannt am Atlas- bzw. Dateinamen
local ART_PATTERNS = { "parchment", "questbg", "questbackground", "quest%-bg", "bookbg", "itemtextframe", "ui%-quest",
    "questdetail", "questgreeting", "questprogress", "questreward", "gossipframe", "questframe\\", "paper" }
local function isParchment(tex)
    local info = texInfo(tex)
    if info == "" or info:find("icon", 1, true) or info:find("bullet", 1, true) or info:find("highlight", 1, true) then
        return false
    end
    for _, pat in ipairs(ART_PATTERNS) do
        if info:find(pat) then return true end
    end
    return false
end

local function brightenTree(f, depth)
    if not usable(f) or depth < 0 then return end
    for _, r in ipairs({ f:GetRegions() }) do
        if isType(r, "FontString") then
            brightenFont(r)
        elseif isType(r, "Texture") and isParchment(r) then
            -- durch dunkle Fläche ersetzen (gleiche Größe) – nur Ausblenden ließ z. B. im Questbuch neben der
            -- Weltkarte die Spielwelt durchscheinen (gemessen 23.11.)
            K.recolor(r, C.bg, 0.94)
        end
    end
    if isType(f, "SimpleHTML") or isType(f, "EditBox") then
        if isDark(f) then brightenFont(f) end
    end
    for _, child in ipairs({ f:GetChildren() }) do brightenTree(child, depth - 1) end
end
SW.BrightenTree = brightenTree

local TEXT_WINDOWS = { "GossipFrame", "QuestFrame", "QuestLogFrame", "QuestLogDetailFrame", "ItemTextFrame",
    "QuestMapFrame", "ClassTrainerFrame", "TabardFrame", "GuildRegistrarFrame", "PetitionFrame", "MerchantFrame" }

local pendingBright
function SW:BrightenTexts()
    if pendingBright then return end
    pendingBright = true
    C_Timer.After(0, function()
        pendingBright = false
        for _, name in ipairs(TEXT_WINDOWS) do
            local f = _G[name]
            if usable(f) and f:IsShown() then K.inGroup("vendors", brightenTree, f, 10) end
        end
    end)
end

local textEv = CreateFrame("Frame")
for _, e in ipairs({ "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_GREETING", "QUEST_ITEM_UPDATE",
        "ITEM_TEXT_READY", "QUEST_LOG_UPDATE", "TRAINER_UPDATE", "MERCHANT_UPDATE" }) do
    pcall(textEv.RegisterEvent, textEv, e)
end
textEv:SetScript("OnEvent", function()
    if ns.db and ns:ModuleEnabled(Skins) then SW:BrightenTexts() end
end)
local textHooked
function SW:HookTextUpdates()
    if textHooked then return end
    textHooked = true
    for _, fn in ipairs({ "QuestInfo_Display", "QuestFrameProgressItems_Update", "GossipFrameUpdate" }) do
        if type(_G[fn]) == "function" then hooksecurefunc(fn, function() SW:BrightenTexts() end) end
    end
    if GossipFrame and type(GossipFrame.Update) == "function" then
        pcall(hooksecurefunc, GossipFrame, "Update", function() SW:BrightenTexts() end)
    end
    -- Bildlauf in Gesprächs-/Questlisten: neue Zeilen kommen erst beim Scrollen
    for _, name in ipairs(TEXT_WINDOWS) do
        local f = _G[name]
        if usable(f) then pcall(f.HookScript, f, "OnMouseWheel", function() SW:BrightenTexts() end) end
    end
end

---------------------------------------------------------------------------
-- Questbuch: Forever zeigt das moderne Quest-Panel in der Weltkarte (QuestMapFrame, gemessen 28.11. – kein
-- QuestLogFrame). Aufbau laut Bauplan + Blizzards Forever-Quelltext (Gethe/wow-ui-source, Branch forever, 1.60.1):
--   Liste: QuestScrollFrame (.Background, .BorderFrame{Border,TopDetail,Shadow}, .Edge, .SearchBox, .ScrollBar),
--     QuestLogCount (Left/Middle/Right). Zeilen kommen aus Pools und werden in QuestLogQuests_Update neu belegt:
--     headerFramePool = Zonen-Kopf (ListHeaderVisualTemplate: NormalTexture = Balken, CollapseButton, ButtonText),
--     titleFramePool = Quest (.Text, .HighlightTexture = Glow, .Checkbox{.CheckMark}), objectiveFramePool (.Dash/.Text).
--   Details: QuestMapFrame.QuestsFrame.DetailsFrame (.Bg, .SealMaterialBG, .BorderFrame, .BackFrame{.BackButton},
--     .RewardsFrameContainer.RewardsFrame{Top,Bottom,Background,Label}, Abandon/Share/TrackButton),
--     QuestMapDetailsScrollFrame. Belohnungen: MapQuestInfoRewardsFrame (RewardButtons, XPFrame, MoneyFrame …,
--     SmallItemButtonTemplate: .Icon/.NameFrame/.Name).
-- Die Stufenfarben der Quests kommen von Blizzard (C_PlayerInfo.GetContentDifficultyQuestForPlayer, Server) – bleiben.
---------------------------------------------------------------------------

local QM = {}

local function desat(tex, color)
    if not (tex and tex.SetDesaturated) then return end
    ns.Undo.Change(tex, "desat", function(o) o:SetDesaturated(true) end, "desat", function(o) o:SetDesaturated(false) end)
    if color then K.vertex(tex, color) end
end

local function questBorder(bf)
    if not usable(bf) then return end
    hideTextures(bf)
    hide(bf.Border)
    hide(bf.TopDetail)
    hide(bf.Shadow)
end

-- Zonen-Kopf ("Feralas"): flacher Balken, Akzent-Schrift, Auf-/Zuklappen in Akzentfarbe
local function questHeader(h)
    if not usable(h) or ext(h).qh then return end
    ext(h).qh = true
    hide(h.GetNormalTexture and h:GetNormalTexture())
    hide(h.GetHighlightTexture and h:GetHighlightTexture())
    hide(h.Background)
    hide(h.Divider)
    local bd = backdrop(h, C.bgLight, C.border, 1)
    styleFont(h.ButtonText or (h.GetFontString and h:GetFontString()), "bold", 12)
    h:HookScript("OnEnter", function() bd.panel:SetBorderColor(rgba(C.gold)) end)
    h:HookScript("OnLeave", function() bd.panel:SetBorderColor(rgba(C.border)) end)
    local cb = h.CollapseButton
    if usable(cb) then
        desat(cb.GetNormalTexture and cb:GetNormalTexture(), C.gold)
        desat(cb.GetPushedTexture and cb:GetPushedTexture(), C.gold)
        desat(cb.GetHighlightTexture and cb:GetHighlightTexture(), C.gold)
    end
end

-- Quest-Zeile: Schrift, Hover/Auswahl als schwache Akzentfläche statt gelbem Glow, Verfolgen-Kästchen in Akzent
local function questTitle(b)
    if not usable(b) or ext(b).qt then return end
    ext(b).qt = true
    styleFont(b.Text, "text", 12)
    styleFont(b.TagText, "text", 11)
    if b.HighlightTexture then K.recolor(b.HighlightTexture, C.gold, 0.10) end
    local cbx = b.Checkbox
    if usable(cbx) then
        for _, r in ipairs({ cbx:GetRegions() }) do
            if isTexture(r) then desat(r, r == cbx.CheckMark and C.gold or C.textDim) end
        end
    end
end

local function questObjective(o)
    if not usable(o) or ext(o).qo then return end
    ext(o).qo = true
    styleFont(o.Dash, "text", 11)
    styleFont(o.Text, "text", 11)
end

-- Belohnungsknöpfe (XP, Geld, Gegenstände): Namensrahmen weg, flache Kachel
local function rewardButton(b)
    if not usable(b) or ext(b).qr then return end
    ext(b).qr = true
    hide(b.NameFrame)
    local bd = backdrop(b, { 0, 0, 0, 0.30 }, C.border)
    bd:ClearAllPoints()
    if b.Icon then
        bd:SetPoint("TOPLEFT", b.Icon, "TOPRIGHT", 2, 0)
        bd:SetPoint("BOTTOMLEFT", b.Icon, "BOTTOMRIGHT", 2, 0)
        bd:SetPoint("RIGHT", b, "RIGHT", 0, 0)
    else
        bd:SetAllPoints(b)
    end
    if b.Name then styleFont(b.Name, "text", 11) end
end

function QM:Rewards()
    local rf = MapQuestInfoRewardsFrame
    if not usable(rf) then return end
    for _, b in ipairs(rf.RewardButtons or {}) do rewardButton(b) end
    for _, k in ipairs({ "XPFrame", "HonorFrame", "ArtifactXPFrame", "WarModeBonusFrame", "MoneyFrame", "SkillPointFrame" }) do
        rewardButton(rf[k])
    end
    for _, k in ipairs({ "ItemChooseText", "ItemReceiveText", "PlayerTitleText" }) do styleFont(rf[k], "text", 11, C.textDim) end
end

function QM:List()
    local sf = QuestScrollFrame
    if not usable(sf) then return end
    for _, poolKey in ipairs({ "headerFramePool", "campaignHeaderMinimalFramePool", "covenantCallingsHeaderFramePool" }) do
        local pool = sf[poolKey]
        if pool and pool.EnumerateActive then for h in pool:EnumerateActive() do questHeader(h) end end
    end
    if sf.titleFramePool then for b in sf.titleFramePool:EnumerateActive() do questTitle(b) end end
    if sf.objectiveFramePool then for o in sf.objectiveFramePool:EnumerateActive() do questObjective(o) end end
end

function QM:Details()
    local qf = QuestMapFrame and QuestMapFrame.QuestsFrame
    local df = qf and qf.DetailsFrame
    if not usable(df) then return end
    if df.Bg then K.recolor(df.Bg, C.bg, 0.96) end
    hide(df.SealMaterialBG)
    questBorder(df.BorderFrame)
    local back = df.BackFrame
    if usable(back) then
        hideTextures(back)
        skinButton(back.BackButton)
    end
    for _, k in ipairs({ "AbandonButton", "ShareButton", "TrackButton" }) do
        local b = df[k]
        if usable(b) then
            hideTextures(b, { [b.GetHighlightTexture and b:GetHighlightTexture() or false] = true })
            skinButton(b)
        end
    end
    local rc = df.RewardsFrameContainer
    local rf = rc and rc.RewardsFrame
    if usable(rf) then
        hide(rf.Top)
        hide(rf.Bottom)
        hide(rf.Background)
        styleFont(rf.Label, "bold", 13, C.gold)
        local bd = backdrop(rc, C.bgLight, C.border, 2)
        bd:SetFrameLevel(math.max(0, rf:GetFrameLevel() - 1))
    end
    if QuestMapDetailsScrollFrame then skinScrollBar(QuestMapDetailsScrollFrame.ScrollBar) end
    self:Rewards()
end

function QM:Frame()
    local qmf = QuestMapFrame
    if not usable(qmf) then return end
    hide(qmf.VerticalSeparator)
    local sf = QuestScrollFrame
    if usable(sf) then
        if sf.Background then K.recolor(sf.Background, C.bg, 0.96) end
        hide(sf.Edge)
        questBorder(sf.BorderFrame)
        if sf.SearchBox then skinEdit(sf.SearchBox) end
        skinScrollBar(sf.ScrollBar)
        local c = sf.Contents
        if c then
            if c.Separator then hide(c.Separator.Divider) end
            if c.StoryHeader then
                hide(c.StoryHeader.Background)
                hide(c.StoryHeader.Divider)
                styleFont(c.StoryHeader.Text, "bold", 12, C.gold)
            end
        end
    end
    local cnt = QuestLogCount
    if usable(cnt) and not ext(cnt).qc then
        ext(cnt).qc = true
        for _, k in ipairs({ "Left", "Middle", "Right" }) do hide(cnt[k]) end
        backdrop(cnt, { 0, 0, 0, 0.45 }, C.border)
        styleFont(QuestLogQuestCount, "mono", 11)
    end
    self:List()
    self:Details()
    self:Heads()
    self:NavBar()
end

-- Überschriften der Quest-Details (QuestInfo, auch im Quest-Dialog): Noto Sans statt Blizzards Zierschrift.
-- Farbe kommt aus brightenFont (HEADLINES → Akzent).
local QUEST_HEADS = { QuestInfoTitleHeader = 15, QuestInfoDescriptionHeader = 13, QuestInfoObjectivesHeader = 13,
    QuestInfoRewardsHeader = 13 }
function QM:Heads()
    for name, size in pairs(QUEST_HEADS) do
        local fs = _G[name]
        if fs then styleFont(fs, "bold", size) end
    end
end

-- Navigationsleiste der Karte (World › Kalimdor › Feralas; NavBarTemplate/NavButtonTemplate, Forever-Quelltext):
-- Balken-Kacheln (CS_HelpTextures_Tile), Pfeilformen (.arrowUp/.arrowDown), .selected → weg; flacher Balken,
-- Trenner als "›", Aufklapp-Dreieck (.MenuArrowButton.Art) gedämpft. Knöpfe entstehen in NavBar_AddButton.
local function navButton(b)
    if not usable(b) or ext(b).nav then return end
    ext(b).nav = true
    for _, r in ipairs({ b:GetRegions() }) do
        if isTexture(r) and r ~= b:GetHighlightTexture() then hide(r) end
    end
    hide(b:GetNormalTexture())
    hide(b:GetPushedTexture())
    local hl = b:GetHighlightTexture()
    if hl then K.recolor(hl, C.gold, 0.10) end
    styleFont(b.text or b:GetFontString(), "bold", 12)
    local sep = own(W.Text(b, "bold", 14, nil, C.textDim))
    sep:SetPoint("LEFT", b, "RIGHT", 3, 0)
    sep:SetText("›")
    local mb = b.MenuArrowButton
    if usable(mb) and mb.Art then desat(mb.Art, C.textDim) end
end

function QM:NavBar()
    local nb = WorldMapFrame and WorldMapFrame.NavBar
    if not usable(nb) then return end
    if not ext(nb).nav then
        ext(nb).nav = true
        hideTextures(nb)
        if nb.overlay then hideTextures(nb.overlay) end
        backdrop(nb, C.bgLight, C.border, 0)
    end
    navButton(nb.home or nb.homeButton)
    if usable(nb.overflow) then desat(nb.overflow:GetNormalTexture(), C.textDim) end
    for _, list in ipairs({ nb.navList or {}, nb.freeList or {} }) do
        for _, b in ipairs(list) do navButton(b) end
    end
end

local function runQuest(method)
    K.inGroup("worldmap", function() pcall(QM[method], QM) end)
end

local questHooked
function SW:SkinQuestMap()
    runQuest("Frame")
    if questHooked or not QuestMapFrame then return end
    questHooked = true
    QuestMapFrame:HookScript("OnShow", function() C_Timer.After(0, function() runQuest("Frame") end) end)
    if type(QuestLogQuests_Update) == "function" then hooksecurefunc("QuestLogQuests_Update", function() runQuest("List") end) end
    if type(QuestMapFrame_ShowQuestDetails) == "function" then
        hooksecurefunc("QuestMapFrame_ShowQuestDetails", function() runQuest("Details") end)
    end
    if type(QuestInfo_Display) == "function" then
        hooksecurefunc("QuestInfo_Display", function() runQuest("Rewards"); runQuest("Heads") end)
    end
    if type(NavBar_AddButton) == "function" then
        hooksecurefunc("NavBar_AddButton", function(bar)
            if WorldMapFrame and bar == WorldMapFrame.NavBar then runQuest("NavBar") end
        end)
    end
    if WorldMapFrame then
        WorldMapFrame:HookScript("OnShow", function() C_Timer.After(0, function() runQuest("NavBar") end) end)
    end
end

local hooked = {}
local skinNamed
function skinNamed(group, entry)
    local frame = _G[entry[1]]
    if not usable(frame) or not frame.GetChildren then return end
    -- im Kampf nichts an Fenstern bauen (manche enthalten geschützte Knöpfe) – danach nachholen
    if InCombatLockdown() then
        ns:AfterCombat("win_" .. entry[1], function() skinNamed(group, entry) end)
        return
    end
    K.inGroup(group, skinPanel, frame, entry[3])
    if not hooked[frame] then
        hooked[frame] = true
        Skins:Dump(entry[1])
        -- beim Öffnen neue Kinder (Listen, Reiter) nachziehen
        frame:HookScript("OnShow", function()
            C_Timer.After(0, function()
                pcall(skinNamed, group, entry)
                SW:BrightenTexts()
            end)
        end)
    end
end

local function buildGroup(group)
    for _, entry in ipairs(WINDOWS[group]) do pcall(skinNamed, group, entry) end
    if group == "worldmap" then pcall(SW.SkinQuestMap, SW) end
    if group == "vendors" then
        SW:HookTextUpdates()
        SW:BrightenTexts()
    end
end

for _, group in ipairs(SW.GROUPS) do
    Skins:RegisterGroup(group, function() buildGroup(group) end)
end

-- später geladene Blizzard-Fenster
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, addon)
    if not (ns.db and ns:ModuleEnabled(Skins)) then return end
    for group, list in pairs(WINDOWS) do
        for _, entry in ipairs(list) do
            if entry[2] == addon then
                C_Timer.After(0, function() pcall(skinNamed, group, entry) end)
            end
        end
    end
end)

---------------------------------------------------------------------------
-- Freundesliste: Namen in Klassenfarbe, Stufe und Zone (nur Text, Blizzard-Knöpfe bleiben)
---------------------------------------------------------------------------

local classByName
local function classFile(localized)
    if type(localized) ~= "string" then return nil end
    if not classByName then
        classByName = {}
        for file, n in pairs(LOCALIZED_CLASS_NAMES_MALE or {}) do classByName[n] = file end
        for file, n in pairs(LOCALIZED_CLASS_NAMES_FEMALE or {}) do classByName[n] = file end
    end
    return classByName[localized] or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[localized:upper()] and localized:upper())
end

local function colorName(name, class)
    local file = classFile(class)
    local cc = file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
    if not (cc and type(name) == "string") then return name end
    return string.format("|cff%02x%02x%02x%s|r", cc.r * 255, cc.g * 255, cc.b * 255, name)
end

local function friendInfo(button)
    local id = button.id
    if not id then return nil end
    local bnet = FRIENDS_BUTTON_TYPE_BNET and button.buttonType == FRIENDS_BUTTON_TYPE_BNET
    local wow = FRIENDS_BUTTON_TYPE_WOW and button.buttonType == FRIENDS_BUTTON_TYPE_WOW
    if wow and C_FriendList and C_FriendList.GetFriendInfoByIndex then
        local ok, info = pcall(C_FriendList.GetFriendInfoByIndex, id)
        if ok and info and info.connected then
            return { name = info.name, class = info.className, level = info.level, area = info.area }
        end
    elseif bnet and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
        local ok, acc = pcall(C_BattleNet.GetFriendAccountInfo, id)
        local g = ok and acc and acc.gameAccountInfo
        if g and g.isOnline and g.characterName and g.clientProgram == (BNET_CLIENT_WOW or "WoW") then
            return { name = g.characterName, class = g.className, level = g.characterLevel, area = g.areaName,
                account = acc.accountName }
        end
    end
end

local function updateFriendButton(button)
    if not (K.wanted("social") and ns.db.skins.friendColors) then return end
    local info = friendInfo(button)
    if not (info and button.name and button.name.SetText) then return end
    local name = colorName(info.name, info.class)
    local lvl = info.level and info.level > 0 and ("|cff8f9bb3" .. info.level .. "|r ") or ""
    if info.account then
        button.name:SetText(info.account .. " |cff8f9bb3(|r" .. lvl .. name .. "|cff8f9bb3)|r")
    else
        button.name:SetText(lvl .. name)
    end
    if button.info and info.area and info.area ~= "" then button.info:SetText(info.area) end
end

function SW:HookFriends()
    if self.friendsHooked or type(FriendsFrame_UpdateFriendButton) ~= "function" then return end
    self.friendsHooked = true
    hooksecurefunc("FriendsFrame_UpdateFriendButton", function(button) pcall(updateFriendButton, button) end)
end

local ev2 = CreateFrame("Frame")
ev2:RegisterEvent("PLAYER_LOGIN")
ev2:SetScript("OnEvent", function() SW:HookFriends() end)
