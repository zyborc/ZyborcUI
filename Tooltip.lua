-- ZyborcUI – Tooltips: flache Fläche mit dünnem Rahmen (Qualitäts-/Klassenfarbe), Noto-Schriften,
-- flacher Lebensbalken, Position (Blizzard / an der Maus / fester Platz) und Zusatzzeilen:
-- Gegenstandsstufe, Ziel des Spielers, Zauber-/Gegenstands-ID, Bestand deiner Charaktere.
--
-- Zusatzzeilen über TooltipDataProcessor.AddTooltipPostCall (moderne API). Einheiten-Daten können im
-- Kampf geheim sein: alles mit pcall + issecretvalue, Geheimes wird ausgelassen.

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local Undo = ns.Undo

local TT = ns:RegisterModule("Tooltip", {}, "tooltip")
local extras = setmetatable({}, { __mode = "k" })

local function opt() return ns.db.tooltip end
local Skins = ns.Skins

local TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
    "ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "WorldMapTooltip", "QuestScrollFrame.StoryTooltip", "FriendsTooltip",
    "GameSmallHeaderTooltip", "LibDBIconTooltip", "SettingsTooltip", "NamePlateTooltip" }

local function resolve(path)
    local obj = _G
    for part in path:gmatch("[^%.]+") do
        obj = obj and obj[part]
    end
    return obj
end

---------------------------------------------------------------------------
-- Aussehen
---------------------------------------------------------------------------

local function panelFor(tt)
    local e = extras[tt]
    if e then return e end
    e = {}
    extras[tt] = e
    local bd = CreateFrame("Frame", nil, tt)
    bd:SetAllPoints()
    bd:SetFrameLevel(math.max(0, tt:GetFrameLevel() - 1))
    bd.panel = ns.CK.Panel(bd, { C.bg[1], C.bg[2], C.bg[3], 0.96 }, C.borderHi, 8)
    e.bd = bd
    return e
end

local function skinTooltip(tt)
    if not (tt and tt.GetRegions) then return end
    local e = panelFor(tt)
    Undo.Own(e.bd)
    if tt.NineSlice then Undo.Hide(tt.NineSlice) end
    -- Lebensbalken (nur GameTooltip)
    local sb = tt.StatusBar or (tt:GetName() and _G[tt:GetName() .. "StatusBar"])
    if sb and sb.SetStatusBarTexture then
        Undo.Change(sb, "statusbar", function(o) o:SetStatusBarTexture(T.flat) end)
        local se = extras[sb] or {}
        extras[sb] = se
        if not se.bg then
            se.bg = Undo.Own(sb:CreateTexture(nil, "BACKGROUND", nil, -6))
            se.bg:SetPoint("TOPLEFT", -1, 1)
            se.bg:SetPoint("BOTTOMRIGHT", 1, -1)
            se.bg:SetColorTexture(0, 0, 0, 0.8)
        end
        Undo.Change(sb, "points", function(o)
            o:ClearAllPoints()
            o:SetPoint("BOTTOMLEFT", tt, "BOTTOMLEFT", 5, 5)
            o:SetPoint("BOTTOMRIGHT", tt, "BOTTOMRIGHT", -5, 5)
        end)
        local h0 = sb:GetHeight()
        Undo.Change(sb, "height", function(o) o:SetHeight(4) end, "height", function(o) o:SetHeight(h0) end)
    end
end

local function setBorder(tt, r, g, b, a)
    local e = extras[tt]
    if e and e.bd then e.bd.panel:SetBorderColor(r, g, b, a or 1) end
end

local function resetBorder(tt)
    setBorder(tt, rgba(C.borderHi))
end

local FONTS = { { "GameTooltipHeaderText", "bold" }, { "GameTooltipText", "text" }, { "GameTooltipTextSmall", "text" } }

local baseFont = {}   -- Originalgröße je Schriftobjekt (sonst wüchse die Schrift bei jedem Anwenden)
local function skinFonts()
    for _, f in ipairs(FONTS) do
        local obj = _G[f[1]]
        if obj and obj.GetFont then
            if not baseFont[obj] then
                local _, size, flags = obj:GetFont()
                baseFont[obj] = { size or 12, flags or "" }
            end
            local base = baseFont[obj]
            Undo.Change(obj, "font", function(o)
                o:SetFont(T.font[f[2]], base[1] + (opt().fontDelta or 0), base[2])
            end)
        end
    end
end

function TT:SkinAll()
    if not ns.db.skins.tooltips then
        if Undo.groups["tooltip.skin"] and Undo.groups["tooltip.skin"].on then Undo.Revert("tooltip.skin") end
        return
    end
    local g = Undo.groups["tooltip.skin"]
    if g and g.on == false then Undo.Reapply("tooltip.skin") end
    Undo.Run("tooltip.skin", function()
        for _, path in ipairs(TOOLTIPS) do
            local tt = resolve(path)
            if tt then skinTooltip(tt) end
        end
        skinFonts()
    end)
end

local function skinOn() return ns:ModuleEnabled(TT) and ns.db.skins.tooltips end

---------------------------------------------------------------------------
-- Zusatzzeilen
---------------------------------------------------------------------------

local function readable(fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if not ok or isSecret(a) then return nil end
    return a, b, c
end

local ilvlPattern
local function hasItemLevelLine(tt)
    if not ITEM_LEVEL then return false end
    ilvlPattern = ilvlPattern or ("^" .. ITEM_LEVEL:gsub("%%d", "%%d+"):gsub("%(", "%%("):gsub("%)", "%%)"))
    local name = tt:GetName()
    if not name then return false end
    for i = 2, math.min(6, tt:NumLines() or 0) do
        local fs = _G[name .. "TextLeft" .. i]
        local ok, txt = pcall(fs and fs.GetText, fs)
        if ok and type(txt) == "string" and not isSecret(txt) and txt:find(ilvlPattern) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Bestand je Charakter (kontoweit in ns.global.inventory[CharKey]): Taschen, Bank, angelegt, Post.
-- Gezählt wird außerhalb geheimer Werte; geheime Anzahl = Stelle überspringen, alter Stand bleibt.
---------------------------------------------------------------------------

local INV = {}
TT.Inventory = INV
local BI = Enum and Enum.BagIndex or {}
local BAGS = { 0, 1, 2, 3, 4, BI.ReagentBag or 5 }
local BANK = { BI.Bank or -1 }
for i = 1, 7 do BANK[#BANK + 1] = BI["BankBag_" .. i] or (5 + i) end
local PLACES = { "bags", "bank", "equip", "mail" }
local PLACE_LABEL = { bags = "Taschen", bank = "Bank", equip = "angelegt", mail = "Post" }

local function wantInv() return ns.db and ns.db.tooltip and ns.db.tooltip.altItems ~= false end

local function store()
    if not ns.global then return nil end
    ns.global.inventory = ns.global.inventory or {}
    local key = ns.CharKey()
    local s = ns.global.inventory[key]
    if not s then
        s = {}
        ns.global.inventory[key] = s
    end
    local _, class = UnitClass("player")
    s.class = class
    s.name = UnitName("player")
    return s
end

local function plainCount(v)
    if isSecret(v) or type(v) ~= "number" then return nil end
    return v
end

local function scanBags(list)
    if not (C_Container and C_Container.GetContainerNumSlots) then return nil end
    local out = {}
    for _, bag in ipairs(list) do
        local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
        n = okN and plainCount(n) or 0
        for slot = 1, n do
            local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            if ok and type(info) == "table" then
                local id, cnt = plainCount(info.itemID), plainCount(info.stackCount)
                if id == nil and info.itemID ~= nil then return nil end   -- geheim: Stand behalten
                if id then out[id] = (out[id] or 0) + (cnt or 1) end
            end
        end
    end
    return out
end

function INV:ScanBags()
    if not wantInv() then return end
    local s = store()
    local r = s and scanBags(BAGS)
    if r then s.bags = r; s.t = time() end
end

-- Forever: Bank = gekaufte Bankfächer (C_Bank.FetchPurchasedBankTabData, Container-IDs ab CharacterBankTab_1);
-- ältere Clients: Enum.BagIndex.Bank + BankBag_1..7. Kontoweite Bank (falls sichtbar) als eigener Eintrag.
local function bankTabIDs(bankType)
    local list = {}
    if C_Bank and C_Bank.FetchPurchasedBankTabData and Enum.BankType and bankType then
        local ok, tabs = pcall(C_Bank.FetchPurchasedBankTabData, bankType)
        if ok and type(tabs) == "table" then
            for _, td in ipairs(tabs) do
                if type(td) == "table" and type(td.ID) == "number" then list[#list + 1] = td.ID end
            end
        end
    end
    return list
end

local function anySlots(list)
    for _, bag in ipairs(list) do
        local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
        if ok and plainCount(n) and n > 0 then return true end
    end
    return false
end

function INV:ScanBank()
    if not wantInv() or not self.bankOpen then return end
    local s = store()
    if not s then return end
    local list = bankTabIDs(Enum.BankType and Enum.BankType.Character)
    if #list == 0 then list = BANK end
    if not anySlots(list) then return end   -- Bank (noch) nicht lesbar → alten Stand behalten
    local r = scanBags(list)
    if r then s.bank = r end
    -- Kontoweite Bank
    local okV, canView = pcall(function() return C_Bank.CanViewBank(Enum.BankType.Account) end)
    if okV and canView == true then
        local acc = bankTabIDs(Enum.BankType.Account)
        if #acc > 0 and anySlots(acc) then
            local ra = scanBags(acc)
            if ra then
                ns.global.inventory["#account"] = { name = L["Kontobank"], bank = ra }
            end
        end
    end
end

function INV:ScanEquip()
    if not wantInv() then return end
    local s = store()
    if not s then return end
    local out = {}
    for slot = 1, 19 do
        local ok, id = pcall(GetInventoryItemID, "player", slot)
        id = ok and plainCount(id)
        if id then out[id] = (out[id] or 0) + 1 end
    end
    s.equip = out
end

function INV:ScanMail()
    if not wantInv() or not GetInboxNumItems then return end
    local s = store()
    if not s then return end
    local okN, n = pcall(GetInboxNumItems)
    n = okN and plainCount(n) or 0
    local out = {}
    local maxAtt = ATTACHMENTS_MAX_RECEIVE or 16
    for i = 1, n do
        for j = 1, maxAtt do
            local okL, link = pcall(GetInboxItemLink, i, j)
            if okL and type(link) == "string" and not isSecret(link) then
                local id = tonumber(link:match("item:(%d+)"))
                local okI, _, _, _, cnt = pcall(GetInboxItem, i, j)
                if id then out[id] = (out[id] or 0) + ((okI and plainCount(cnt)) or 1) end
            end
        end
    end
    s.mail = out
end

-- Zeilen für den Tooltip: { name, class, total, parts } je Charakter mit Bestand
function INV:Owners(itemID)
    local out = {}
    for key, s in pairs((ns.global and ns.global.inventory) or {}) do
        local total, parts = 0, {}
        for _, place in ipairs(PLACES) do
            local n = s[place] and s[place][itemID]
            if n and n > 0 then
                total = total + n
                parts[#parts + 1] = { place, n }
            end
        end
        if total > 0 then
            out[#out + 1] = { key = key, name = s.name or key:match("^(.-) %- ") or key, class = s.class, total = total, parts = parts }
        end
    end
    table.sort(out, function(a, b) return a.total > b.total end)
    return out
end

function INV:Forget()
    local keep = ns.global.inventory and ns.global.inventory[ns.CharKey()]
    ns.global.inventory = { [ns.CharKey()] = keep }
end

do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED",
            "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "MAIL_INBOX_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local pending
    local function later(fn)
        if pending then return end
        pending = true
        C_Timer.After(0.5, function()
            pending = false
            ns:Try("inventory", fn)
        end)
    end
    ev:SetScript("OnEvent", function(_, event)
        if not wantInv() then return end
        if event == "PLAYER_LOGIN" then
            later(function() INV:ScanBags(); INV:ScanEquip() end)
        elseif event == "BAG_UPDATE_DELAYED" then
            later(function() INV:ScanBags(); INV:ScanBank() end)
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            later(function() INV:ScanEquip(); INV:ScanBags() end)
        elseif event == "BANKFRAME_OPENED" then
            INV.bankOpen = true
            C_Timer.After(0.3, function() ns:Try("inventory", function() INV:ScanBank() end) end)
        elseif event == "BANKFRAME_CLOSED" then
            -- nicht mehr zählen: beim Schließen ist die Bank evtl. schon leer gemeldet (würde den Stand löschen)
            INV.bankOpen = false
        elseif event == "PLAYERBANKSLOTS_CHANGED" then
            later(function() INV:ScanBank() end)
        elseif event == "MAIL_INBOX_UPDATE" then
            later(function() INV:ScanMail() end)
        end
    end)
end

local function addOwners(tt, itemID)
    local owners = INV:Owners(itemID)
    if #owners == 0 then return end
    -- Nur dieser Charakter hat es → nichts Neues
    if #owners == 1 and owners[1].key == ns.CharKey() then return end
    tt:AddLine(" ")
    local sum = 0
    for _, o in ipairs(owners) do
        sum = sum + o.total
        local cc = o.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[o.class]
        local detail = {}
        for _, p in ipairs(o.parts) do detail[#detail + 1] = L[PLACE_LABEL[p[1]]] .. " " .. p[2] end
        local r, g, b = 0.85, 0.87, 0.9
        if cc then r, g, b = cc.r, cc.g, cc.b end
        tt:AddDoubleLine(o.name, o.total .. "  |cff8a93a6(" .. table.concat(detail, ", ") .. ")|r", r, g, b, 0.95, 0.95, 0.95)
    end
    if #owners > 1 then
        tt:AddDoubleLine(L["Gesamt"], tostring(sum), C.gold[1], C.gold[2], C.gold[3], C.gold[1], C.gold[2], C.gold[3])
    end
end

local function onItem(tt, data)
    if not ns:ModuleEnabled(TT) or tt:IsForbidden() then return end
    local o = opt()
    local link
    if TooltipUtil and TooltipUtil.GetDisplayedItem then
        local ok, _, l = pcall(TooltipUtil.GetDisplayedItem, tt)
        if ok then link = l end
    end
    if not link and data and data.hyperlink then link = data.hyperlink end
    if type(link) ~= "string" or isSecret(link) then return end
    -- Rand in Qualitätsfarbe
    if skinOn() and o.qualityBorder then
        local okQ, quality = pcall(C_Item.GetItemQualityByID, link)
        if okQ and type(quality) == "number" and quality >= 2 then
            local r, g, b
            if ns.Skins and ns.Skins.kit then r, g, b = ns.Skins.kit.qualityColor(quality) end
            if r then setBorder(tt, r, g, b, 0.9) end
        end
    end
    if o.itemLevel and not hasItemLevelLine(tt) then
        local okI, _, _, _, equipLoc, _, classID = pcall(C_Item.GetItemInfoInstant, link)
        if okI and (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
            local okL, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
            if okL and type(lvl) == "number" and lvl > 1 then
                tt:AddLine(string.format(L["Gegenstandsstufe %d"], lvl), C.gold[1], C.gold[2], C.gold[3])
            end
        end
    end
    -- Quest-Gegenstand: braucht eine aktive Quest ihn noch? (Abgleich in Skins.lua, ns.QuestNeed)
    if ns.QuestNeed and ns.db.skins and ns.db.skins.questMark ~= false then
        local owner = tt.GetOwner and tt:GetOwner()
        local state, rec
        if owner and owner.GetBagID and owner.GetID then
            local okB, bag = pcall(owner.GetBagID, owner)
            if okB and type(bag) == "number" then state, rec = ns.QuestNeed:ForBag(bag, owner:GetID()) end
        end
        if not state and data and type(data.id) == "number" and not isSecret(data.id) then
            state, rec = ns.QuestNeed:ForItem(data.id, link:match("%[(.-)%]"))
        end
        if state == "need" then
            local line = rec and rec.title and string.format(L["Quest: %s"], rec.title) or L["Für eine aktive Quest"]
            if rec and rec.have and rec.need then line = line .. string.format(" (%d/%d)", rec.have, rec.need) end
            if rec and rec.done then line = line .. " – " .. L["Ziel erfüllt, noch abgeben"] end
            tt:AddLine(line, rgba(C.friendly))
        elseif state == "free" then
            tt:AddLine(rec and rec.turnedIn and L["Quest schon abgeschlossen – kann weg"]
                or L["Keine aktive Quest braucht das – kann vermutlich weg"], 0.95, 0.42, 0.42)
        end
    end
    if o.altItems ~= false and data and type(data.id) == "number" and not isSecret(data.id) then
        addOwners(tt, data.id)
    end
    if o.ids and data and type(data.id) == "number" and not isSecret(data.id) then
        tt:AddLine("ID " .. data.id, rgba(C.textDim))
    end
end

local function onSpell(tt, data)
    if not ns:ModuleEnabled(TT) or tt:IsForbidden() then return end
    if opt().ids and data and type(data.id) == "number" and not isSecret(data.id) then
        tt:AddLine("ID " .. data.id, rgba(C.textDim))
    end
end

local function displayedUnit(tt)
    if TooltipUtil and TooltipUtil.GetDisplayedUnit then
        local ok, _, unit = pcall(TooltipUtil.GetDisplayedUnit, tt)
        if ok and type(unit) == "string" and not isSecret(unit) then return unit end
    end
    local ok, _, unit = pcall(tt.GetUnit, tt)
    if ok and type(unit) == "string" and not isSecret(unit) then return unit end
end

local function onUnit(tt)
    if not ns:ModuleEnabled(TT) or tt:IsForbidden() then return end
    local o = opt()
    if o.hideUnitsInCombat and InCombatLockdown() and tt == GameTooltip then
        tt:Hide()
        return
    end
    local unit = displayedUnit(tt)
    if not unit then return end
    -- Rand in Klassen- bzw. Gesinnungsfarbe
    if skinOn() and o.classBorder then
        if readable(UnitIsPlayer, unit) then
            local _, file = readable(UnitClass, unit)
            local cc = file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
            if cc then setBorder(tt, cc.r, cc.g, cc.b, 0.9) end
        else
            local reaction = readable(UnitReaction, unit, "player")
            if type(reaction) == "number" then
                local col = reaction <= 3 and C.hostile or reaction == 4 and C.neutral or C.friendly
                setBorder(tt, col[1], col[2], col[3], 0.8)
            end
        end
    end
    -- Ziel der Einheit
    if o.target then
        local tUnit = unit .. "target"
        if readable(UnitExists, tUnit) then
            local name = readable(UnitName, tUnit)
            if type(name) == "string" then
                local r, g, b = 0.92, 0.94, 0.96
                if readable(UnitIsUnit, tUnit, "player") then
                    name = L["DICH"]
                    r, g, b = C.hostile[1], C.hostile[2], C.hostile[3]
                elseif readable(UnitIsPlayer, tUnit) then
                    local _, file = readable(UnitClass, tUnit)
                    local cc = file and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
                    if cc then r, g, b = cc.r, cc.g, cc.b end
                end
                tt:AddDoubleLine(L["Ziel:"], name, C.textDim[1], C.textDim[2], C.textDim[3], r, g, b)
            end
        end
    end
end

---------------------------------------------------------------------------
-- Position
---------------------------------------------------------------------------

function TT:AnchorFrame()
    if self.anchor then return self.anchor end
    local a = CreateFrame("Frame", "ZyborcUI_TooltipAnchor", UIParent)
    a:SetSize(200, 80)
    ns:RegisterMover(a, "tooltip", { "BOTTOMRIGHT", "BOTTOMRIGHT", -40, 220 }, L["Tooltip"])
    self.anchor = a
    return a
end

local function onDefaultAnchor(tt, parent)
    if not ns:ModuleEnabled(TT) or tt:IsForbidden() then return end
    local mode = opt().anchor
    if mode == "mouse" then
        tt:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", 18, 4)
    elseif mode == "fixed" then
        local a = TT:AnchorFrame()
        tt:ClearAllPoints()
        tt:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, 0)
    end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function TT:Init()
    if not self.hooked then
        self.hooked = true
        self:AnchorFrame()
        if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
            local E = Enum.TooltipDataType
            if E.Item then TooltipDataProcessor.AddTooltipPostCall(E.Item, function(tt, data) pcall(onItem, tt, data) end) end
            if E.Spell then TooltipDataProcessor.AddTooltipPostCall(E.Spell, function(tt, data) pcall(onSpell, tt, data) end) end
            if E.Unit then TooltipDataProcessor.AddTooltipPostCall(E.Unit, function(tt) pcall(onUnit, tt) end) end
        end
        if type(GameTooltip_SetDefaultAnchor) == "function" then
            hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tt, parent) pcall(onDefaultAnchor, tt, parent) end)
        end
        -- Rand zurück auf neutral, NineSlice bleibt aus (Blizzard setzt den Stil bei jedem Zeigen neu)
        local function cleared(tt) if extras[tt] then resetBorder(tt) end end
        for _, path in ipairs(TOOLTIPS) do
            local tt = resolve(path)
            if tt and tt.HookScript then
                pcall(tt.HookScript, tt, "OnTooltipCleared", cleared)
                pcall(tt.HookScript, tt, "OnShow", function(self)
                    if skinOn() and self.NineSlice then self.NineSlice:SetAlpha(0) end
                end)
            end
        end
        if type(SharedTooltip_SetBackdropStyle) == "function" then
            hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tt)
                if skinOn() and extras[tt] and tt.NineSlice then tt.NineSlice:SetAlpha(0) end
            end)
        end
        local ev = CreateFrame("Frame")
        ev:RegisterEvent("ADDON_LOADED")
        ev:SetScript("OnEvent", function()
            if ns:ModuleEnabled(TT) then C_Timer.After(0, function() TT:SkinAll() end) end
        end)
    end
    self:SkinAll()
end

function TT:Enable() self:Init() end

function TT:Disable()
    local g = Undo.groups["tooltip.skin"]
    if g and g.on then Undo.Revert("tooltip.skin") end
end

function TT:ApplySettings()
    if not self.hooked then return end
    self:SkinAll()
end

function TT:OnAccentChanged()
    local g = Undo.groups["tooltip.skin"]
    if g and g.on then Undo.Reapply("tooltip.skin") end
end
