-- ZyborcUI – Taschen gruppieren und sortieren (kombinierte Tasche).
--
-- Blizzards eigene Taschenplätze bleiben (Benutzen, Ziehen, Verkaufen, Tränke im Kampf funktionieren wie immer);
-- ZyborcUI ordnet sie nur anders an: Abschnitte mit Überschrift (Quest, Sets, Ausrüstung, Tränke, Essen & Trinken,
-- Erze, Kräuter …), innerhalb sortiert nach Qualität/Name/Stufe/Anzahl. Freie Plätze optional als ein Feld mit Zahl.
--
-- Grundlage: Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua (Gethe/wow-ui-source, gelesen 27.11.):
-- ContainerFrameCombinedBags:UpdateItemLayout() legt die Knöpfe per AnchorUtil.GridLayout ab dem MoneyFrame nach oben
-- an, UpdateFrameSize() setzt die Höhe aus CalculateHeight(). Beides wird nachträglich per hooksecurefunc überschrieben.
-- Nur die kombinierte Tasche (Einzeltaschen bleiben, wie Blizzard sie zeigt).

local _, ns = ...
local L = ns.L
local T = ns.Theme
local C = T.color
local W = ns.W

local B = ns:RegisterModule("Bags", {})

local HEAD, GAP = 16, 6

local function opt() return ns.db.bagsort end

-- Kategorien: Prüfreihenfolge = Reihenfolge dieser Liste (erste passende gewinnt). Angezeigt wird in der
-- Reihenfolge, die der Nutzer einstellt (opt().order). Klassen-IDs: Enum.ItemClass (0 Verbrauchbar, 2 Waffe,
-- 4 Rüstung, 5 Reagenz, 6 Projektil, 7 Handwerk, 9 Rezept, 11 Köcher, 12 Quest, 15 Verschiedenes).
local CATS = {
    { key = "new", label = "Neu", match = function(i) return i.isNew end },
    { key = "quest", label = "Quest-Gegenstände", match = function(i) return i.quest or i.class == 12 end },
    { key = "junk", label = "Schrott", match = function(i) return i.quality == 0 end },
    { key = "sets", label = "Ausrüstungssets", match = function(i) return i.inSet end },
    { key = "equipment", label = "Ausrüstung", match = function(i) return i.class == 2 or i.class == 4 end },
    { key = "potions", label = "Tränke & Fläschchen", match = function(i) return i.class == 0 and (i.sub == 1 or i.sub == 2 or i.sub == 3) end },
    { key = "food", label = "Essen & Trinken", match = function(i) return i.class == 0 and i.sub == 5 end },
    { key = "bandages", label = "Verbände", match = function(i) return i.class == 0 and i.sub == 7 end },
    { key = "consumables", label = "Verbrauchbares", match = function(i) return i.class == 0 end },
    { key = "ores", label = "Erze & Steine", match = function(i) return i.class == 7 and i.sub == 7 end },
    { key = "herbs", label = "Kräuter", match = function(i) return i.class == 7 and i.sub == 9 end },
    { key = "cloth", label = "Stoff & Leder", match = function(i) return i.class == 7 and (i.sub == 5 or i.sub == 6) end },
    { key = "trade", label = "Handwerk & Reagenzien", match = function(i) return i.class == 7 or i.class == 5 or (i.class == 15 and i.sub == 1) end },
    { key = "recipes", label = "Rezepte", match = function(i) return i.class == 9 end },
    { key = "ammo", label = "Munition & Köcher", match = function(i) return i.class == 6 or i.class == 11 end },
    { key = "other", label = "Sonstiges", match = function() return true end },
    { key = "empty", label = "Freie Plätze" },   -- besonders: leere Plätze
}
B.CATS = CATS
local CAT = {}
for _, c in ipairs(CATS) do CAT[c.key] = c end

local DEFAULT_ORDER = { "new", "quest", "sets", "equipment", "potions", "food", "bandages", "consumables", "ores",
    "herbs", "cloth", "trade", "recipes", "ammo", "other", "junk", "empty" }

-- Arten für eigene Abschnitte (feiner als die festen Kategorien): ein eigener Abschnitt kann beliebig viele
-- zusammenfassen, z. B. Essen & Trinken + Tränke + Fläschchen.
local TYPES = {
    { key = "potion", label = "Tränke", match = function(i) return i.class == 0 and i.sub == 1 end },
    { key = "elixir", label = "Elixiere", match = function(i) return i.class == 0 and i.sub == 2 end },
    { key = "flask", label = "Fläschchen", match = function(i) return i.class == 0 and i.sub == 3 end },
    { key = "food", label = "Essen & Trinken", match = function(i) return i.class == 0 and i.sub == 5 end },
    { key = "bandage", label = "Verbände", match = function(i) return i.class == 0 and i.sub == 7 end },
    { key = "scroll", label = "Schriftrollen", match = function(i) return i.class == 0 and i.sub == 4 end },
    { key = "enhance", label = "Öle & Wetzsteine", match = function(i) return i.class == 0 and i.sub == 6 end },
    { key = "consumable", label = "Anderes Verbrauchbares", match = function(i) return i.class == 0 and not (i.sub and i.sub >= 1 and i.sub <= 7) end },
    { key = "ore", label = "Erze & Steine", match = function(i) return i.class == 7 and i.sub == 7 end },
    { key = "herb", label = "Kräuter", match = function(i) return i.class == 7 and i.sub == 9 end },
    { key = "cloth", label = "Stoff", match = function(i) return i.class == 7 and i.sub == 5 end },
    { key = "leather", label = "Leder", match = function(i) return i.class == 7 and i.sub == 6 end },
    { key = "meat", label = "Fleisch & Kochzutaten", match = function(i) return i.class == 7 and i.sub == 8 end },
    { key = "elemental", label = "Elementar", match = function(i) return i.class == 7 and i.sub == 10 end },
    { key = "enchanting", label = "Verzauberkunst", match = function(i) return i.class == 7 and i.sub == 12 end },
    { key = "tradeOther", label = "Anderes Handwerk", match = function(i) return i.class == 7 and not ({ [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [12] = true })[i.sub or -1] end },
    { key = "reagent", label = "Reagenzien", match = function(i) return i.class == 5 or (i.class == 15 and i.sub == 1) end },
    { key = "recipe", label = "Rezepte", match = function(i) return i.class == 9 end },
    { key = "weapon", label = "Waffen", match = function(i) return i.class == 2 end },
    { key = "armor", label = "Rüstung", match = function(i) return i.class == 4 end },
    { key = "set", label = "Ausrüstungssets", match = function(i) return i.inSet end },
    { key = "quest", label = "Quest-Gegenstände", match = function(i) return i.quest or i.class == 12 end },
    { key = "gem", label = "Edelsteine", match = function(i) return i.class == 3 end },
    { key = "ammo", label = "Munition & Köcher", match = function(i) return i.class == 6 or i.class == 11 end },
    { key = "container", label = "Taschen", match = function(i) return i.class == 1 end },
    { key = "key", label = "Schlüssel", match = function(i) return i.class == 13 end },
    { key = "pet", label = "Haustiere & Reittiere", match = function(i) return i.class == 15 and (i.sub == 2 or i.sub == 5) end },
    { key = "junk", label = "Schrott", match = function(i) return i.quality == 0 end },
}
B.TYPES = TYPES

function B:ToggleType(key, typeKey)
    local c = self:Custom(key)
    if not c then return end
    c.types = c.types or {}
    c.types[typeKey] = (not c.types[typeKey]) or nil
    self:Refresh()
end

-- Eigene Abschnitte: opt().custom = { { id = n, name = "…", items = { [itemID] = true }, words = "teil, teil" } }
-- (Liste, daher NICHT in DEFAULTS). Schlüssel in der Reihenfolge: "c:<id>". Sie werden VOR den festen Kategorien
-- geprüft (in Anzeige-Reihenfolge), damit ein Gegenstand gezielt herausgezogen werden kann.
local MAX_CUSTOM = 12

function B:Customs()
    local o = opt()
    if type(o.custom) ~= "table" then o.custom = {} end
    return o.custom
end

function B:Custom(key)
    local id = type(key) == "string" and tonumber(key:match("^c:(%d+)$"))
    if not id then return nil end
    for _, c in ipairs(self:Customs()) do if c.id == id then return c end end
end

function B:IsCustom(key) return self:Custom(key) ~= nil end

function B:AddCustom()
    local list = self:Customs()
    if #list >= MAX_CUSTOM then return nil end
    local id = 1
    for _, c in ipairs(list) do if c.id >= id then id = c.id + 1 end end
    list[#list + 1] = { id = id, name = L["Neuer Abschnitt"] .. " " .. id, items = {}, words = "", types = {} }
    local order = self:Order()
    table.insert(order, 1, "c:" .. id)
    self:Refresh()
    return "c:" .. id
end

function B:DeleteCustom(key)
    local c = self:Custom(key)
    if not c then return end
    local list = self:Customs()
    for i, x in ipairs(list) do if x == c then table.remove(list, i) break end end
    self:Order()
    self:Refresh()
end

function B:AddItem(key, itemID)
    local c = self:Custom(key)
    if not (c and itemID) then return end
    c.items = c.items or {}
    c.items[itemID] = true
    self:Refresh()
end

function B:RemoveItem(key, itemID)
    local c = self:Custom(key)
    if c and c.items then c.items[itemID] = nil end
    self:Refresh()
end

-- Namensteile ("trank, elixier") → Liste in Kleinbuchstaben
local function wordsOf(c)
    if c._wordsSrc ~= c.words then
        c._wordsSrc = c.words
        c._words = {}
        for w in tostring(c.words or ""):gmatch("[^,;]+") do
            w = w:gsub("^%s+", ""):gsub("%s+$", "")
            if w ~= "" then c._words[#c._words + 1] = w:lower() end
        end
    end
    return c._words
end

local function customMatch(c, d)
    if c.items and d.id and c.items[d.id] then return true end
    if c.types and d.id then
        for _, t in ipairs(TYPES) do
            if c.types[t.key] and t.match(d) then return true end
        end
    end
    local name = d.name and d.name:lower()
    if name and name ~= "" then
        for _, w in ipairs(wordsOf(c)) do
            if name:find(w, 1, true) then return true end
        end
    end
    return false
end

-- Reihenfolge (NICHT in DEFAULTS, weil copyDefaults Listen wieder auffüllen würde); fehlende Kategorien hinten an
function B:Order()
    local o = opt()
    if type(o.order) ~= "table" then o.order = {} end
    local seen = {}
    local clean = {}
    for _, k in ipairs(o.order) do
        if (CAT[k] or self:Custom(k)) and not seen[k] then clean[#clean + 1] = k; seen[k] = true end
    end
    for _, c in ipairs(self:Customs()) do
        local k = "c:" .. c.id
        if not seen[k] then table.insert(clean, 1, k); seen[k] = true end
    end
    for _, k in ipairs(DEFAULT_ORDER) do
        if not seen[k] then clean[#clean + 1] = k; seen[k] = true end
    end
    o.order = clean
    return clean
end

function B:ResetOrder()
    opt().order = {}
    opt().off = ns.deepCopy(ns.DEFAULTS.bagsort.off)
    opt().secSize = {}
    self:Order()
    self:Refresh()
end

function B:Move(index, dir)
    local order = self:Order()
    local j = index + dir
    if j < 1 or j > #order then return end
    order[index], order[j] = order[j], order[index]
    self:Refresh()
end

-- Größe je Abschnitt: opt().secSize[key] = { cols = n } oder { rows = n } (0/nil = automatisch).
-- Automatisch: ohne Raster volle Breite; mit Raster so breit wie nötig (mind. 3 Spalten für die Überschrift).
function B:SectionSize(key)
    local all = opt().secSize
    if type(all) ~= "table" then all = {}; opt().secSize = all end
    return all[key] or {}
end

function B:SetSectionSize(key, cols, rows)
    local all = opt().secSize
    if type(all) ~= "table" then all = {}; opt().secSize = all end
    cols, rows = tonumber(cols) or 0, tonumber(rows) or 0
    if cols <= 0 and rows <= 0 then all[key] = nil
    else all[key] = { cols = cols > 0 and math.floor(cols) or nil, rows = (cols <= 0 and rows > 0) and math.floor(rows) or nil } end
    self:Refresh()
end

function B:SectionCols(key, n, full, grid)
    local sz = self:SectionSize(key)
    local c
    if sz.cols and sz.cols > 0 then c = sz.cols
    elseif sz.rows and sz.rows > 0 then c = math.ceil(n / sz.rows)
    elseif grid then c = math.max(math.min(n, full), math.min(full, 3))
    else c = full end
    return math.max(1, math.min(full, c))
end

-- Ziehen & Ablegen: Eintrag von Platz "from" nach Platz "to"
function B:MoveTo(from, to)
    local order = self:Order()
    if not (order[from] and to) or from == to then return end
    to = math.max(1, math.min(#order, to))
    local key = table.remove(order, from)
    table.insert(order, to, key)
    self:Refresh()
end

function B:CatEnabled(key)
    local off = opt().off
    return not (type(off) == "table" and off[key] == true)
end

function B:SetCatEnabled(key, on)
    if type(opt().off) ~= "table" then opt().off = {} end
    opt().off[key] = not on   -- false statt nil, sonst füllt copyDefaults den Standard wieder ein
    self:Refresh()
end

function B:CatLabel(key)
    local c = self:Custom(key)
    if c then return (c.name and c.name ~= "") and c.name or L["Eigener Abschnitt"] end
    return CAT[key] and L[CAT[key].label] or key
end

---------------------------------------------------------------------------
-- Daten je Platz
---------------------------------------------------------------------------

local function bagSlotOf(b)
    local okB, bag = pcall(function() return b.GetBagID and b:GetBagID() end)
    if not okB or type(bag) ~= "number" then bag = b:GetParent() and b:GetParent():GetID() end
    return bag, b:GetID()
end

local function itemDataAt(b, bag, slot)
    local d = { button = b, bag = bag or 0, slot = slot or 0 }
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if not (ok and type(info) == "table" and info.itemID) then
        d.empty = true
        return d
    end
    d.id = info.itemID
    d.quality = info.quality or 1
    d.count = info.stackCount or 1
    d.link = info.hyperlink
    d.name = info.itemName or (d.link and d.link:match("%[(.-)%]")) or ""
    local okI, _, _, _, _, _, classID, subID = pcall(C_Item.GetItemInfoInstant, d.id)
    if okI then d.class, d.sub = classID, subID end
    if C_Container.GetContainerItemQuestInfo then
        local okQ, q = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
        if okQ and type(q) == "table" then d.quest = q.isQuestItem or q.questID ~= nil end
    end
    if C_Container.GetContainerItemEquipmentSetInfo then
        local okS, inSet = pcall(C_Container.GetContainerItemEquipmentSetInfo, bag, slot)
        d.inSet = okS and inSet and true or false
    end
    if C_NewItems and C_NewItems.IsNewItem then
        local okN, new = pcall(C_NewItems.IsNewItem, bag, slot)
        d.isNew = okN and new and true or false
    end
    return d
end

local function itemData(b)
    return itemDataAt(b, bagSlotOf(b))
end

local function itemLevel(d)
    if d.ilvl == nil then
        d.ilvl = 0
        if d.link and C_Item.GetDetailedItemLevelInfo then
            local ok, lvl = pcall(C_Item.GetDetailedItemLevelInfo, d.link)
            if ok and type(lvl) == "number" then d.ilvl = lvl end
        end
    end
    return d.ilvl
end

local function categoryOf(d)
    for _, key in ipairs(B.curOrder or B:Order()) do
        local c = B:Custom(key)
        if c and B:CatEnabled(key) and customMatch(c, d) then return key end
    end
    for _, c in ipairs(CATS) do
        if c.match and B:CatEnabled(c.key) and c.match(d) then return c.key end
    end
    return "other"
end

-- Sortierung innerhalb eines Abschnitts; zuletzt Tasche/Platz → stabile Reihenfolge
local SORTS = {
    quality = function(a, b)
        if a.quality ~= b.quality then return a.quality > b.quality end
        local la, lb = itemLevel(a), itemLevel(b)
        if la ~= lb then return la > lb end
        if a.name ~= b.name then return a.name < b.name end
    end,
    name = function(a, b)
        if a.name ~= b.name then return a.name < b.name end
    end,
    ilvl = function(a, b)
        local la, lb = itemLevel(a), itemLevel(b)
        if la ~= lb then return la > lb end
        if a.quality ~= b.quality then return a.quality > b.quality end
    end,
    count = function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        if a.name ~= b.name then return a.name < b.name end
    end,
    bag = function() end,
}

local function compare(a, b)
    local fn = SORTS[opt().sort] or SORTS.quality
    local r = fn(a, b)
    if r ~= nil then return r end
    if (a.id or 0) ~= (b.id or 0) then return (a.id or 0) < (b.id or 0) end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
end

---------------------------------------------------------------------------
-- Anordnen
---------------------------------------------------------------------------

local function bagFrame() return _G.ContainerFrameCombinedBags end

function B:Active()
    local f = bagFrame()
    return f and ns:ModuleEnabled(B) and opt().enabled and f.IsCombinedBagContainer and true or false
end

---------------------------------------------------------------------------
-- Reagenztasche (Tasche 5) in der gemeinsamen Tasche
-- Blizzard zeigt sie auch bei kombinierten Taschen als eigenes Fenster, und nur über "alle Taschen öffnen".
-- Daher eigene Knöpfe aus Blizzards Vorlage ContainerFrameItemButtonTemplate: Benutzen, Ziehen, Tooltip, Verkaufen
-- bleiben Blizzards Code. Die Taschen-ID kommt NICHT über SetBagID (Attribut aus Addon-Code → self.bagID wäre
-- "tainted"), sondern über den Halter: GetBagID() = self.bagID or self:GetParent():GetID() (SetID ist C-seitig).
-- Anlegen nur außerhalb des Kampfs.
---------------------------------------------------------------------------

local REAGENT_BAG = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
B.rbtn = {}

local function reagentSlots()
    if not (C_Container and C_Container.GetContainerNumSlots) then return 0 end
    local ok, n = pcall(C_Container.GetContainerNumSlots, REAGENT_BAG)
    return (ok and tonumber(n)) or 0
end

function B:ReagentOn()
    return self:Active() and opt().reagent ~= false and reagentSlots() > 0
end

-- Gezeigte Reagenz-Knöpfe (für Skins und die Anordnung)
function B:ReagentList()
    local list = {}
    if not self:ReagentOn() then return list end
    for i = 1, reagentSlots() do
        local b = self.rbtn[i]
        if b and b:IsShown() then list[#list + 1] = b end
    end
    return list
end

local function reagentError(err)
    ns.global.status = ns.global.status or {}
    ns.global.status.bagReagent = tostring(err)
    ns:LogError("bags.reagent", err)
end

-- Knöpfe anlegen/zeigen; liefert die Liste der gezeigten Knöpfe
function B:ReagentButtons(f)
    local n = self:ReagentOn() and reagentSlots() or 0
    if n > 0 and not self.rholder then
        if InCombatLockdown() then self.pending = true return {} end
        local h = CreateFrame("Frame", nil, f)
        h:SetAllPoints(f)
        h:SetID(REAGENT_BAG)
        h.GetBagID = function(s) return s:GetID() end
        h.MatchesBagID = function(s, id) return s:GetID() == id end
        h.IsCombinedBagContainer = function() return true end
        self.rholder = h
    end
    if self.rholder then self.rholder:SetShown(n > 0) end
    local list = {}
    for i = 1, math.max(n, #self.rbtn) do
        local b = self.rbtn[i]
        if i <= n and not b then
            if InCombatLockdown() then self.pending = true break end
            local ok, nb = pcall(CreateFrame, "ItemButton", "ZyborcUIReagentItem" .. i, self.rholder,
                "ContainerFrameItemButtonTemplate")
            if not ok then reagentError(nb) break end
            b = nb
            b:SetID(i)
            local okT, bg = pcall(b.CreateTexture, b, nil, "BACKGROUND", "ItemSlotBackgroundCombinedBagsTemplate", -6)
            if okT and bg then bg:SetAllPoints(b); b.ItemSlotBackground = bg end
            self.rbtn[i] = b
        end
        if b then
            if i <= n then
                b:Show()
                list[#list + 1] = b
            else
                b:Hide()
            end
        end
    end
    return list
end

-- Inhalt eines Knopfs wie ContainerFrameMixin:UpdateItems (Blizzard)
local function updateReagentButton(b, owner)
    local slot = b:GetID()
    local info = C_Container.GetContainerItemInfo(REAGENT_BAG, slot)
    local texture = info and info.iconFileID
    local quality = info and info.quality
    local q = C_Container.GetContainerItemQuestInfo(REAGENT_BAG, slot) or {}
    ClearItemButtonOverlay(b)
    b:SetHasItem(texture)
    b:SetItemButtonTexture(texture)
    SetItemButtonQuality(b, quality, info and info.hyperlink, false, info and info.isBound)
    SetItemButtonCount(b, info and info.stackCount)
    SetItemButtonDesaturated(b, info and info.isLocked)
    b:UpdateExtended()
    b:UpdateQuestItem(q.isQuestItem, q.questID, q.isActive)
    b:UpdateNewItem(quality)
    b:UpdateJunkItem(quality, info and info.hasNoValue)
    if b.UpdateItemContextMatching then b:UpdateItemContextMatching() end
    b:UpdateCooldown(texture)
    b:SetReadable(info and info.IsReadable)
    b:CheckUpdateTooltip(owner)
    b:SetMatchesSearch(not (info and info.isFiltered))
end

function B:UpdateReagents()
    local f = bagFrame()
    if not (f and f:IsShown()) then return end
    local list = self:ReagentList()
    if #list == 0 then return end
    local owner = GameTooltip:GetOwner()
    for _, b in ipairs(list) do
        local ok, err = pcall(updateReagentButton, b, owner)
        if not ok then reagentError(err) end
    end
    local S = ns.Skins
    if S and S.UpdateBagButtons then pcall(S.UpdateBagButtons, S, list) end
end

function B:HideReagents()
    if self.rholder then self.rholder:Hide() end
end

-- Blizzards eigenes Reagenzfenster ausblenden, solange die gemeinsame Tasche es mitzeigt
function B:HideBlizzardReagentFrame()
    if InCombatLockdown() or not self:ReagentOn() then return end
    local cf = bagFrame()
    if not (cf and cf:IsShown()) then return end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        local fr = _G["ContainerFrame" .. i]
        if fr and fr:IsShown() and fr.GetBagID then
            local ok, id = pcall(fr.GetBagID, fr)
            if ok and id == REAGENT_BAG then fr:Hide() end
        end
    end
end

local function headerPool(f)
    if not B.holder then
        B.holder = CreateFrame("Frame", nil, f)
        B.holder:SetAllPoints(f)
        B.holder:SetFrameLevel(f:GetFrameLevel() + 5)
        B.heads = {}
    end
    return B.holder
end

local function header(i)
    local fs = B.heads[i]
    if not fs then
        fs = W.Text(B.holder, "bold", 11, nil, C.goldDim)
        fs.count = W.Text(B.holder, "mono", 10, nil, C.textDim)
        fs.count:SetPoint("LEFT", fs, "RIGHT", 5, 0)
        fs.line = B.holder:CreateTexture(nil, "ARTWORK")
        fs.line:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.8)
        fs.line:SetHeight(1)
        fs.line:SetPoint("LEFT", fs.count, "RIGHT", 6, 0)
        B.heads[i] = fs
    end
    return fs
end

local function emptyCount(b)
    if not B.emptyText then
        B.emptyText = W.Text(B.holder, "monoBold", 13, "OUTLINE", C.textDim)
    end
    B.emptyText:ClearAllPoints()
    B.emptyText:SetPoint("CENTER", b, "CENTER", 0, 0)
    return B.emptyText
end

-- Ausgeblendete leere Plätze wieder zeigen (beim Abschalten oder ohne "kompakt")
local hiddenEmpty = {}
local function showHidden()
    for b in pairs(hiddenEmpty) do b:Show() end
    wipe(hiddenEmpty)
end

function B:Layout(f)
    f = f or bagFrame()
    if not (f and self:Active()) or self.laying then return end
    if InCombatLockdown() and (f:IsProtected() or (self.rbtn[1] and self.rbtn[1]:IsProtected())) then
        self.pending = true
        return
    end
    self.laying = true
    local ok, err = pcall(self.DoLayout, self, f)
    self.laying = false
    if not ok then
        ns.global.status = ns.global.status or {}
        ns.global.status.bagsort = tostring(err)
        ns:LogError("bags.layout", err)
    end
end

function B:DoLayout(f)
    local money = f.MoneyFrame
    if not money then return end
    showHidden()
    self.curOrder = self:Order()
    local buttons = {}
    for _, b in f:EnumerateValidItems() do buttons[#buttons + 1] = b end
    if #buttons == 0 then return end
    for _, b in ipairs(self:ReagentButtons(f)) do buttons[#buttons + 1] = b end
    self:UpdateReagents()

    -- Daten + Abschnitte
    local groups = {}
    local empties = {}
    for _, b in ipairs(buttons) do
        local d = itemData(b)
        if d.empty then
            empties[#empties + 1] = d
        else
            local key = categoryOf(d)
            groups[key] = groups[key] or {}
            table.insert(groups[key], d)
        end
    end
    table.sort(empties, function(a, b) if a.bag ~= b.bag then return a.bag < b.bag end return a.slot < b.slot end)
    if #empties > 0 then groups.empty = empties end
    for key, list in pairs(groups) do
        if key ~= "empty" then table.sort(list, compare) end
    end

    -- Maße wie Blizzard (Spalten, Abstand, Ränder um den Knopf-Block)
    local w, h = buttons[1]:GetSize()
    local sp = _G.ITEM_SPACING_X or 5
    local spY = _G.ITEM_SPACING_Y or 5
    local cols = math.max(6, math.min(24, tonumber(opt().columns) or 10))
    local rowsB = f:GetRows()
    local pad = f:CalculateHeight() - (rowsB * h + (rowsB - 1) * spY)
    local contentW = cols * w + (cols - 1) * sp
    local showHeads = opt().headers
    local compact = opt().compactEmpty

    -- Abschnitte als Raster: jeder Abschnitt hat eigene Spaltenzahl (fest, aus Zeilen errechnet oder automatisch),
    -- Abschnitte fließen nebeneinander, solange sie in die Taschenbreite passen (Regal-Packen, Reihenfolge bleibt).
    local grid = opt().grid
    local place, heads, rects = {}, {}, {}
    local x, y, bandH = 0, 0, 0
    local anyBand = false
    for _, key in ipairs(self.curOrder) do
        local list = groups[key]
        if list and #list > 0 then
            local shownList = list
            if key == "empty" and compact then
                shownList = { list[1] }
                for i = 2, #list do
                    hiddenEmpty[list[i].button] = true
                    list[i].button:Hide()
                end
            end
            local n = #shownList
            local sc = self:SectionCols(key, n, cols, grid)
            local secW = sc * w + (sc - 1) * sp
            local rows = math.ceil(n / sc)
            local secH = (showHeads and HEAD or 0) + rows * h + (rows - 1) * spY
            if x > 0 and x + secW > contentW + 0.5 then
                y = y + bandH + GAP
                x, bandH = 0, 0
            end
            anyBand = true
            local top = y
            if showHeads then
                heads[#heads + 1] = { key = key, x = x, y = top, n = #list, w = secW }
                top = top + HEAD
            end
            for i, d in ipairs(shownList) do
                local c = (i - 1) % sc
                local r = math.floor((i - 1) / sc)
                place[#place + 1] = { b = d.button, x = x + c * (w + sp), y = top + r * (h + spY) }
            end
            rects[#rects + 1] = { key = key, x = x, y = y, w = secW, h = secH, cols = sc, rows = rows }
            bandH = math.max(bandH, secH)
            x = x + secW + sp
        end
    end
    local contentH = anyBand and (y + bandH) or 0

    for _, p in ipairs(place) do
        p.b:ClearAllPoints()
        p.b:SetPoint("TOPLEFT", money, "TOPRIGHT", -contentW + p.x, 4 + contentH - p.y)
    end

    headerPool(f)
    self.holder:Show()
    for i, hd in ipairs(heads) do
        local fs = header(i)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", money, "TOPRIGHT", -contentW + hd.x, 4 + contentH - hd.y - 1)
        fs.count:SetText(hd.n)
        local cw = fs.count:GetStringWidth()
        fs:SetWidth(0)
        fs:SetText(self:CatLabel(hd.key))
        local maxText = math.max(10, hd.w - cw - 8)
        if fs:GetStringWidth() > maxText then fs:SetWidth(maxText) end
        fs.line:ClearAllPoints()
        fs.line:SetPoint("LEFT", fs.count, "RIGHT", 6, 0)
        fs.line:SetWidth(math.max(1, hd.w - math.min(fs:GetStringWidth(), maxText) - cw - 12))
        fs.line:SetShown(hd.w - math.min(fs:GetStringWidth(), maxText) - cw - 12 > 4)
        fs:Show(); fs.count:Show()
    end
    for i = #heads + 1, #self.heads do
        self.heads[i]:Hide(); self.heads[i].count:Hide(); self.heads[i].line:Hide()
    end

    self:LayoutOverlays(money, rects, contentW, contentH)

    -- Freie Plätze kompakt: Zahl auf dem einen gezeigten Feld
    local et = self.emptyText
    if compact and groups.empty and #groups.empty > 0 then
        et = emptyCount(groups.empty[1].button)
        et:SetText(#groups.empty)
        et:Show()
    elseif et then
        et:Hide()
    end

    -- Höhe: Blizzards Ränder + unser Inhalt; Breite nach Spalten (Blizzard: 10 Spalten + 15 Rand, Suche 330 breit)
    f:SetHeight(pad + contentH)
    local frameW = contentW + 15
    f:SetWidth(frameW)
    local search = f.SearchBox or _G.BagItemSearchBox
    if search and search:GetParent() == f then
        self.searchW = self.searchW or search:GetWidth()
        search:SetWidth(math.max(80, frameW - 100 - 80))
        self:PlaceEditButton(f, search)
    elseif self.editBtn then
        self.editBtn:Hide()
    end
end

-- Größe: Blizzard setzt die Skalierung in UpdateContainerFrameAnchors (passt sie dem Bildschirm an) → danach
-- mit unserem Faktor malnehmen. Blizzards Wert merken, damit sich der Faktor nicht aufschaukelt.
function B:ApplyScale()
    local f = bagFrame()
    if not f or (InCombatLockdown() and f:IsProtected()) then return end
    local base = self.baseScale or f:GetScale()
    self.baseScale = base
    local factor = (ns:ModuleEnabled(B) and tonumber(opt().scale)) or 1
    self.scaling = true
    f:SetScale(base * factor)
    self.scaling = false
end

-- Zurück zu Blizzards Anordnung
function B:Revert()
    local f = bagFrame()
    showHidden()
    if self.holder then self.holder:Hide() end
    self:HideReagents()
    self.editing = false
    if self.editBtn then self.editBtn:Hide() end
    if not f then return end
    self.laying = true
    pcall(function()
        f:UpdateFrameSize()
        f:UpdateItemLayout()
        local search = f.SearchBox or _G.BagItemSearchBox
        if search and self.searchW then search:SetWidth(self.searchW) end
    end)
    self.laying = false
end

function B:Refresh()
    if self:Active() then
        local f = bagFrame()
        if f and f:IsShown() then self:Layout(f) end
    elseif self.hooked then
        self:Revert()
    end
    self:RefreshBank()
    self:ApplyScale()
    if self.onChanged then pcall(self.onChanged) end
end

---------------------------------------------------------------------------
-- Bearbeiten direkt in der Tasche: Knopf neben der Suche schaltet um. Jeder Abschnitt bekommt einen Goldrahmen
-- (fängt die Maus, Gegenstände sind solange nicht klickbar): ziehen = umordnen (Goldlinie zeigt, wohin),
-- – / + = Spalten (Umschalt: Zeilen), A = automatisch, × = Abschnitt aus, Rechtsklick = Einstellungen.
---------------------------------------------------------------------------

local function miniButton(parent, glyph, tip, fn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    b.panel = ns.CK.Panel(b, { C.bg[1], C.bg[2], C.bg[3], 0.95 }, C.border, 4)
    b.text = W.Text(b, "bold", 11, nil, C.text)
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(glyph)
    b:SetScript("OnClick", fn)
    b:SetScript("OnEnter", function(self)
        self.panel:SetBorderColor(ns.rgba(C.gold))
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.panel:SetBorderColor(ns.rgba(C.border)); GameTooltip:Hide() end)
    return b
end

function B:PlaceEditButton(f, search)
    local b = self.editBtn
    if not b then
        b = CreateFrame("Button", nil, f)
        b:SetSize(74, 22)
        b.panel = ns.CK.Panel(b, C.bgLight, C.border, 6)
        b.text = W.Text(b, "bold", 11, nil, C.text)
        b.text:SetPoint("CENTER")
        b:SetScript("OnClick", function() B:SetEditing(not B.editing) end)
        b:SetScript("OnEnter", function(self)
            self.panel:SetBorderColor(ns.rgba(C.gold))
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L["Abschnitte bearbeiten"], 1, 1, 1)
            GameTooltip:AddLine(L["Rahmen ziehen = umordnen. – / + = Spalten (mit Umschalt: Zeilen), A = automatisch, × = Abschnitt aus. Rechtsklick auf einen Rahmen = alle Einstellungen."], nil, nil, nil, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            self.panel:SetBorderColor(ns.rgba(B.editing and C.gold or C.border))
            GameTooltip:Hide()
        end)
        f:HookScript("OnHide", function() if B.editing then B:SetEditing(false) end end)
        self.editBtn = b
    end
    b:ClearAllPoints()
    b:SetPoint("LEFT", search, "RIGHT", 6, 0)
    b:SetFrameLevel(f:GetFrameLevel() + 10)
    b.text:SetText(self.editing and L["Fertig"] or L["Bearbeiten"])
    b.text:SetTextColor(ns.rgba(self.editing and C.gold or C.text))
    b.panel:SetBorderColor(ns.rgba(self.editing and C.gold or C.border))
    b:Show()
end

function B:SetEditing(on)
    self.editing = on and true or false
    if self.dragKey then self:StopSectionDrag(true) end
    local f = bagFrame()
    if f and f:IsShown() then self:Layout(f) end
end

local function overlayAt(self, i)
    self.overlays = self.overlays or {}
    local o = self.overlays[i]
    if o then return o end
    o = CreateFrame("Button", nil, self.holder)
    o.panel = ns.CK.Panel(o, { C.gold[1], C.gold[2], C.gold[3], 0.10 }, C.gold, 6)
    o.info = W.Text(o, "mono", 10, nil, C.text)
    o.info:SetPoint("BOTTOMRIGHT", -4, 3)
    o:RegisterForClicks("RightButtonUp")
    o:RegisterForDrag("LeftButton")
    local function size(delta)
        local r = o.rect
        if not r then return end
        if IsShiftKeyDown() then
            B:SetSectionSize(r.key, 0, math.max(1, r.rows + delta))
        else
            B:SetSectionSize(r.key, math.max(1, r.cols + delta), 0)
        end
    end
    o.hide = miniButton(o, "×", L["Abschnitt ausschalten (Gegenstände landen unter „Sonstiges“)"], function()
        if o.rect then B:SetCatEnabled(o.rect.key, false) end
    end)
    o.hide:SetPoint("TOPRIGHT", -2, -2)
    o.auto = miniButton(o, "A", L["Größe automatisch"], function() if o.rect then B:SetSectionSize(o.rect.key, 0, 0) end end)
    o.auto:SetPoint("RIGHT", o.hide, "LEFT", -2, 0)
    o.plus = miniButton(o, "+", L["Eine Spalte mehr (Umschalt: eine Zeile mehr)"], function() size(1) end)
    o.plus:SetPoint("RIGHT", o.auto, "LEFT", -2, 0)
    o.minus = miniButton(o, "–", L["Eine Spalte weniger (Umschalt: eine Zeile weniger)"], function() size(-1) end)
    o.minus:SetPoint("RIGHT", o.plus, "LEFT", -2, 0)
    o:SetScript("OnClick", function()
        if ns.Config and ns.Config.ShowPageKey then ns.Config:ShowPageKey("bagsort") end
    end)
    o:SetScript("OnDragStart", function() if o.rect then B:StartSectionDrag(o) end end)
    o:SetScript("OnDragStop", function() B:StopSectionDrag() end)
    o:SetScript("OnEnter", function(self) self.panel:SetBorderColor(1, 1, 1, 1) end)
    o:SetScript("OnLeave", function(self) self.panel:SetBorderColor(ns.rgba(C.gold)) end)
    self.overlays[i] = o
    return o
end

function B:LayoutOverlays(money, rects, contentW, contentH)
    for _, o in ipairs(self.overlays or {}) do o:Hide() end
    if not self.editing then return end
    local lvl = self.holder:GetFrameLevel() + 20
    for i, r in ipairs(rects) do
        local o = overlayAt(self, i)
        o.rect = r
        o:SetFrameLevel(lvl)
        for _, c in ipairs({ o.hide, o.auto, o.plus, o.minus }) do c:SetFrameLevel(lvl + 2) end
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT", money, "TOPRIGHT", -contentW + r.x - 1, 4 + contentH - r.y + 1)
        o:SetSize(r.w + 2, r.h + 2)
        local sz = self:SectionSize(r.key)
        o.info:SetText(sz.cols and string.format(L["%d Sp."], r.cols)
            or sz.rows and string.format(L["%d Z."], r.rows) or L["auto"])
        local fixed = r.key == "other" or r.key == "empty"
        o.hide:SetShown(not fixed)
        o:Show()
    end
    -- Ablage-Linie (senkrecht vor/nach dem Ziel-Abschnitt)
    if not self.dropLine then
        -- eigene Ebene über den Rahmen (Texturen haben keine eigene Frame-Ebene)
        self.dropFrame = CreateFrame("Frame", nil, self.holder)
        self.dropFrame:SetAllPoints(self.holder)
        self.dropFrame:SetFrameLevel(lvl + 10)
        self.dropLine = self.dropFrame:CreateTexture(nil, "OVERLAY", nil, 7)
        self.dropLine:SetWidth(3)
        ns.AccentPaint(self.dropLine, "SetColorTexture")
    end
    self.dropLine:Hide()
end

function B:StartSectionDrag(o)
    self.dragKey = o.rect.key
    o:SetAlpha(0.4)
    self.dragOverlay = o
    self.holder:SetScript("OnUpdate", function()
        local target, after
        for _, t in ipairs(self.overlays or {}) do
            if t:IsShown() and t ~= o and t:IsMouseOver() then
                target = t
                local cx = GetCursorPosition() / t:GetEffectiveScale()
                local l, w = t:GetLeft(), t:GetWidth()
                after = l and w and cx > l + w / 2
                break
            end
        end
        self.dropTarget, self.dropAfter = target and target.rect.key, after
        if target then
            self.dropLine:ClearAllPoints()
            local side = after and "RIGHT" or "LEFT"
            self.dropLine:SetPoint("TOP", target, "TOP" .. side, after and 3 or -3, 0)
            self.dropLine:SetPoint("BOTTOM", target, "BOTTOM" .. side, after and 3 or -3, 0)
            self.dropLine:Show()
        else
            self.dropLine:Hide()
        end
    end)
end

function B:StopSectionDrag(cancel)
    if self.holder then self.holder:SetScript("OnUpdate", nil) end
    if self.dropLine then self.dropLine:Hide() end
    if self.dragOverlay then self.dragOverlay:SetAlpha(1) end
    local from, target, after = self.dragKey, self.dropTarget, self.dropAfter
    self.dragKey, self.dropTarget, self.dropAfter, self.dragOverlay = nil, nil, nil, nil
    if cancel or not (from and target) then return end
    local order = self:Order()
    local fi, ti
    for i, k in ipairs(order) do
        if k == from then fi = i end
        if k == target then ti = i end
    end
    if not (fi and ti) then return end
    local to = after and ti + 1 or ti
    if fi < to then to = to - 1 end
    self:MoveTo(fi, to)
end

---------------------------------------------------------------------------
-- Bank. Forever (Gethe/wow-ui-source, Zweig forever, gelesen 04.12.: Blizzard_UIPanels_Game Camelot/BankFrame.lua +
-- Mainline/BankFrameTemplates.lua): BankFrame.BankPanel zeigt alle gekauften Bankfächer zusammen in Seiten zu 88
-- Plätzen (C_Bank.ShouldUsePlayerBagsInBank: 8 Spalten, erster Knopf TOPLEFT +47/-63, Abstand 13/10, Rahmenhöhe
-- 460 + (Zeilen-6)*47), sonst je Fach 14 Spalten ab +26. Knöpfe kommen aus einem Pool (GenerateItemSlotsForSelectedTab),
-- nach BAG_UPDATE nur Refresh (RefreshAllItemsForSelectedTab). ZyborcUI hängt sich hinter beide und ordnet NUR die
-- aktiven Knöpfe der aktuellen Seite in Abschnitte – Blizzards Werte (Seitengröße …) bleiben unberührt, Blizzards
-- Funktionen werden nie aus Addon-Code aufgerufen (sonst liefen Pool-Knöpfe „tainted“ → Benutzen blockiert).
---------------------------------------------------------------------------

local BK = { heads = {} }
B.Bank = BK
local BANK_TOP, BANK_BOTTOM, BANK_MIN_H = 63, 125, 460

local function bankPanel() return _G.BankFrame and _G.BankFrame.BankPanel end

local function usesBags()
    if not (C_Bank and C_Bank.ShouldUsePlayerBagsInBank) then return true end
    local ok, v = pcall(C_Bank.ShouldUsePlayerBagsInBank)
    return not ok or v and true or false
end

function B:BankActive()
    return bankPanel() ~= nil and ns:ModuleEnabled(B) and opt().enabled and opt().bank ~= false
end

local function bankButtons(p)
    local list = {}
    local ok = pcall(function()
        for b in p:EnumerateValidItems() do list[#list + 1] = b end
    end)
    return ok and list or {}
end

local function bankSlotOf(b)
    local okT, tab = pcall(b.GetBankTabID, b)
    local okS, slot = pcall(b.GetContainerSlotID, b)
    return okT and tab or 0, okS and slot or 0
end

local function bankHolder(p)
    if not BK.holder then
        BK.holder = CreateFrame("Frame", nil, p)
        BK.holder:SetAllPoints(p)
        BK.holder:SetFrameLevel(p:GetFrameLevel() + 8)
    end
    return BK.holder
end

local function bankHeader(i)
    local fs = BK.heads[i]
    if not fs then
        local h = BK.holder
        fs = W.Text(h, "bold", 11, nil, C.goldDim)
        fs.count = W.Text(h, "mono", 10, nil, C.textDim)
        fs.count:SetPoint("LEFT", fs, "RIGHT", 5, 0)
        fs.line = h:CreateTexture(nil, "ARTWORK")
        fs.line:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.8)
        fs.line:SetHeight(1)
        fs.line:SetPoint("LEFT", fs.count, "RIGHT", 6, 0)
        BK.heads[i] = fs
    end
    return fs
end

local function hideBankHeads(from)
    for i = from, #BK.heads do
        BK.heads[i]:Hide(); BK.heads[i].count:Hide(); BK.heads[i].line:Hide()
    end
    if BK.emptyText then BK.emptyText:Hide() end
end

-- Maße wie Blizzard: Spalten, erster Knopf, Abstände
local function bankGrid()
    if usesBags() then return 8, 47 end
    return 14, 26
end

function B:LayoutBank()
    local p = bankPanel()
    if not (p and p:IsShown()) or BK.laying then return end
    if not self:BankActive() then return end
    if InCombatLockdown() and (p:IsProtected() or (_G.BankFrame and _G.BankFrame:IsProtected())) then
        BK.pending = true
        return
    end
    BK.laying = true
    local ok, err = pcall(self.DoLayoutBank, self, p)
    BK.laying = false
    if not ok then
        ns.global.status = ns.global.status or {}
        ns.global.status.banksort = tostring(err)
        ns:LogError("bags.bank", err)
    end
end

function B:DoLayoutBank(p)
    local buttons = bankButtons(p)
    if #buttons == 0 then
        if BK.holder then hideBankHeads(1) end
        return
    end
    self.curOrder = self:Order()
    bankHolder(p):Show()

    local groups, empties = {}, {}
    for _, b in ipairs(buttons) do
        local d = itemDataAt(b, bankSlotOf(b))
        if d.empty then
            empties[#empties + 1] = d
        else
            local key = categoryOf(d)
            groups[key] = groups[key] or {}
            table.insert(groups[key], d)
        end
    end
    table.sort(empties, function(a, b) if a.bag ~= b.bag then return a.bag < b.bag end return a.slot < b.slot end)
    if #empties > 0 then groups.empty = empties end
    for key, list in pairs(groups) do
        if key ~= "empty" then table.sort(list, compare) end
    end

    local cols, x0 = bankGrid()
    local w, h = buttons[1]:GetSize()
    w, h = ns.CK.plainNumber(w), ns.CK.plainNumber(h)
    if w <= 0 or h <= 0 then w, h = 37, 37 end
    local sp, spY = 13, 10
    local contentW = cols * w + (cols - 1) * sp
    local showHeads = opt().headers
    local compact = opt().compactEmpty
    local grid = opt().grid

    local place, heads, shown = {}, {}, {}
    local x, y, bandH, any = 0, 0, 0, false
    for _, key in ipairs(self.curOrder) do
        local list = groups[key]
        if list and #list > 0 then
            local shownList = list
            if key == "empty" and compact then shownList = { list[1] } end
            local n = #shownList
            local sc = self:SectionCols(key, n, cols, grid)
            local secW = sc * w + (sc - 1) * sp
            local rows = math.ceil(n / sc)
            local secH = (showHeads and HEAD or 0) + rows * h + (rows - 1) * spY
            if x > 0 and x + secW > contentW + 0.5 then
                y = y + bandH + GAP
                x, bandH = 0, 0
            end
            any = true
            local top = y
            if showHeads then
                heads[#heads + 1] = { key = key, x = x, y = top, n = #list, w = secW }
                top = top + HEAD
            end
            for i, d in ipairs(shownList) do
                local c = (i - 1) % sc
                local r = math.floor((i - 1) / sc)
                place[#place + 1] = { b = d.button, x = x + c * (w + sp), y = top + r * (h + spY) }
                shown[d.button] = true
            end
            bandH = math.max(bandH, secH)
            x = x + secW + sp
        end
    end
    local contentH = any and (y + bandH) or 0

    for _, b in ipairs(buttons) do b:SetShown(shown[b] and true or false) end
    for _, pl in ipairs(place) do
        pl.b:ClearAllPoints()
        pl.b:SetPoint("TOPLEFT", p, "TOPLEFT", x0 + pl.x, -BANK_TOP - pl.y)
    end

    for i, hd in ipairs(heads) do
        local fs = bankHeader(i)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", p, "TOPLEFT", x0 + hd.x, -BANK_TOP - hd.y - 1)
        fs.count:SetText(hd.n)
        fs:SetWidth(0)
        fs:SetText(self:CatLabel(hd.key))
        local okC, cw = pcall(fs.count.GetStringWidth, fs.count)
        cw = okC and ns.CK.plainNumber(cw) or 12
        local okT, tw = pcall(fs.GetStringWidth, fs)
        tw = okT and ns.CK.plainNumber(tw) or 60
        local maxText = math.max(10, hd.w - cw - 8)
        if tw > maxText then fs:SetWidth(maxText); tw = maxText end
        local lineW = hd.w - tw - cw - 12
        fs.line:SetWidth(math.max(1, lineW))
        fs.line:SetShown(lineW > 4)
        fs:Show(); fs.count:Show()
    end
    hideBankHeads(#heads + 1)

    if compact and groups.empty and #groups.empty > 0 then
        if not BK.emptyText then BK.emptyText = W.Text(BK.holder, "monoBold", 13, "OUTLINE", C.textDim) end
        BK.emptyText:ClearAllPoints()
        BK.emptyText:SetPoint("CENTER", groups.empty[1].button, "CENTER", 0, 0)
        BK.emptyText:SetText(#groups.empty)
        BK.emptyText:Show()
    end

    -- Höhe wie Blizzard (Kopf 63, Fuß 125 mit Taschenplätzen/Kosten), mindestens Blizzards 460
    local height = math.max(BANK_MIN_H, BANK_TOP + contentH + BANK_BOTTOM)
    local bf = _G.BankFrame
    p:SetHeight(height)
    if bf then bf:SetHeight(height) end
end

-- Blizzards Raster wiederherstellen (ohne Blizzard-Funktionen aufzurufen): aktive Knöpfe nach Fach/Platz
function B:RevertBank()
    if BK.holder then hideBankHeads(1); BK.holder:Hide() end
    local p = bankPanel()
    if not (p and p:IsShown()) then return end
    local buttons = bankButtons(p)
    if #buttons == 0 or (InCombatLockdown() and p:IsProtected()) then return end
    local order = {}
    if usesBags() and C_Bank and C_Bank.FetchPurchasedBankTabData and Enum.BankType then
        local ok, tabs = pcall(C_Bank.FetchPurchasedBankTabData, Enum.BankType.Character)
        if ok and type(tabs) == "table" then for i, td in ipairs(tabs) do order[td.ID] = i end end
    end
    table.sort(buttons, function(a, b)
        local ta, sa = bankSlotOf(a)
        local tb, sb = bankSlotOf(b)
        local oa, ob = order[ta] or ta, order[tb] or tb
        if oa ~= ob then return oa < ob end
        return sa < sb
    end)
    local cols, x0 = bankGrid()
    local w, h = buttons[1]:GetSize()
    w, h = ns.CK.plainNumber(w), ns.CK.plainNumber(h)
    if w <= 0 or h <= 0 then w, h = 37, 37 end
    for i, b in ipairs(buttons) do
        local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
        b:Show()
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", p, "TOPLEFT", x0 + c * (w + 13), -BANK_TOP - r * (h + 10))
    end
    local rows = math.ceil(#buttons / cols)
    local height = BANK_MIN_H + math.max(0, rows - 6) * 47
    p:SetHeight(height)
    if _G.BankFrame then _G.BankFrame:SetHeight(height) end
end

function B:RefreshBank()
    if self:BankActive() then self:LayoutBank() elseif BK.hooked then self:RevertBank() end
end

function B:HookBank()
    local p = bankPanel()
    if BK.hooked or not p then return end
    BK.hooked = true
    for _, m in ipairs({ "GenerateItemSlotsForSelectedTab", "RefreshAllItemsForSelectedTab" }) do
        if type(p[m]) == "function" then
            hooksecurefunc(p, m, function() B:LayoutBank() end)
        end
    end
    p:HookScript("OnShow", function() C_Timer.After(0, function() B:LayoutBank() end) end)
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function B:Init()
    local f = bagFrame()
    if not f then return end
    self:Order()
    self:HookBank()
    if not self.hooked then
        self.hooked = true
        hooksecurefunc(f, "UpdateItemLayout", function(frame) B:Layout(frame) end)
        hooksecurefunc(f, "UpdateFrameSize", function(frame) B:Layout(frame) end)
        if type(_G.UpdateContainerFrameAnchors) == "function" then
            hooksecurefunc("UpdateContainerFrameAnchors", function()
                local bf = bagFrame()
                if bf and not B.scaling then
                    B.baseScale = bf:GetScale()
                    B:ApplyScale()
                end
            end)
        end
        f:HookScript("OnShow", function(frame)
            C_Timer.After(0, function() B:Layout(frame); B:HideBlizzardReagentFrame() end)
        end)
        for i = 1, (NUM_CONTAINER_FRAMES or 13) do
            local fr = _G["ContainerFrame" .. i]
            if fr then fr:HookScript("OnShow", function() C_Timer.After(0, function() B:HideBlizzardReagentFrame() end) end) end
        end
        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "EQUIPMENT_SETS_CHANGED", "PLAYER_REGEN_ENABLED", "QUEST_ACCEPTED",
            "QUEST_REMOVED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "INVENTORY_SEARCH_UPDATE", "BAG_NEW_ITEMS_UPDATED",
            "BANKFRAME_OPENED" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        local light = { ITEM_LOCK_CHANGED = true, BAG_UPDATE_COOLDOWN = true, INVENTORY_SEARCH_UPDATE = true,
            BAG_NEW_ITEMS_UPDATED = true }
        ev:SetScript("OnEvent", function(_, e)
            if e == "BANKFRAME_OPENED" then
                B:HookBank()
                C_Timer.After(0, function() B:LayoutBank() end)
                return
            end
            if light[e] then B:UpdateReagents() return end
            if e == "PLAYER_REGEN_ENABLED" and BK.pending then
                BK.pending = nil
                B:LayoutBank()
            end
            if e == "PLAYER_REGEN_ENABLED" and not B.pending then return end
            B.pending = nil
            local bf = bagFrame()
            if bf and bf:IsShown() then B:Layout(bf) end
        end)
    end
    self:Refresh()
end

function B:Enable() self:Init() end
function B:Disable()
    self:Revert()
    self:RevertBank()
    self:ApplyScale()
end
function B:ApplySettings() if self.hooked then self:Refresh() else self:Init() end end
