-- ZyborcUI – Komfort-Automatik (alles standardmäßig AUS): graue Gegenstände verkaufen, automatisch
-- reparieren (Gildenbank zuerst), schnelles Plündern, AFK-Bildschirm im ZyborcUI-Stil.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba

local AU = ns:RegisterModule("Automation", {}, "auto")

local function opt() return ns.db.auto end

local function money(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    return string.format("%.2fg", copper / 10000)
end

---------------------------------------------------------------------------
-- Händler
---------------------------------------------------------------------------

local function sellJunk()
    if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems and C_MerchantFrame.GetNumJunkItems then
        local okN, n = pcall(C_MerchantFrame.GetNumJunkItems)
        if okN and type(n) == "number" and n > 0 then
            pcall(C_MerchantFrame.SellAllJunkItems)
            ns:Print(L["%d graue Gegenstände verkauft."], n)
        end
        return
    end
    local sold, value = 0, 0
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local okS, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okS and slots or 0) do
            local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            if ok and info and info.quality == 0 and not info.hasNoValue and not info.isLocked and sold < 12 then
                local price = select(11, C_Item.GetItemInfo(info.hyperlink or info.itemID)) or 0
                C_Container.UseContainerItem(bag, slot)
                sold = sold + 1
                value = value + price * (info.stackCount or 1)
            end
        end
    end
    if sold > 0 then ns:Print(L["%d graue Gegenstände verkauft (%s)."], sold, money(value)) end
end

local function repair()
    if not (CanMerchantRepair and CanMerchantRepair()) then return end
    local cost, can = GetRepairAllCost()
    if not can or not cost or cost <= 0 then return end
    local o = opt()
    if o.guildRepair and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
        local limit = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney() or 0
        if limit == -1 or limit >= cost then
            RepairAllItems(true)
            ns:Print(L["Repariert für %s (Gildenbank)."], money(cost))
            return
        end
    end
    if GetMoney() >= cost then
        RepairAllItems()
        ns:Print(L["Repariert für %s."], money(cost))
    else
        ns:Print(L["Nicht genug Gold zum Reparieren (%s)."], money(cost))
    end
end

---------------------------------------------------------------------------
-- Schnelles Plündern (nur wenn automatisches Plündern ohnehin greift)
---------------------------------------------------------------------------

local lastLoot = 0
local function fastLoot()
    if GetTime() - lastLoot < 0.3 then return end
    lastLoot = GetTime()
    local auto = GetCVarBool and GetCVarBool("autoLootDefault")
    if auto == (IsModifiedClick and IsModifiedClick("AUTOLOOTTOGGLE")) then return end
    for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
end

---------------------------------------------------------------------------
-- AFK-Bildschirm
---------------------------------------------------------------------------

function AU:AfkFrame()
    if self.afk then return self.afk end
    local f = CreateFrame("Frame", "ZyborcUI_AFK", UIParent)
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("FULLSCREEN")
    f:EnableMouse(true)
    local dim = f:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints()
    dim:SetColorTexture(0, 0, 0, 0.35)
    local band = CreateFrame("Frame", nil, f)
    band:SetPoint("BOTTOMLEFT", 0, 0)
    band:SetPoint("BOTTOMRIGHT", 0, 0)
    band:SetHeight(110)
    W.Panel(band, { C.bg[1], C.bg[2], C.bg[3], 0.94 }, C.border)
    local line = band:CreateTexture(nil, "BORDER", nil, 3)
    ns.AccentPaint(line, "SetColorTexture")
    line:SetHeight(2)
    line:SetPoint("TOPLEFT")
    line:SetPoint("TOPRIGHT")
    f.name = W.Text(band, "bold", 22, nil, C.text)
    f.name:SetPoint("TOPLEFT", 40, -24)
    f.info = W.Text(band, "text", 13, nil, C.textDim)
    f.info:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -6)
    f.clock = W.Text(band, "monoBold", 30, nil, C.gold)
    f.clock:SetPoint("RIGHT", -40, 8)
    f.since = W.Text(band, "mono", 12, nil, C.textDim)
    f.since:SetPoint("TOPRIGHT", f.clock, "BOTTOMRIGHT", 0, -4)
    f.hint = W.Text(band, "text", 11, nil, C.textDim)
    f.hint:SetPoint("BOTTOM", 0, 12)
    f.hint:SetText(L["Klick oder Bewegung beendet die Anzeige"])
    f:SetScript("OnMouseDown", function() AU:SetAfk(false) end)
    local acc = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 1 then return end
        acc = 0
        f.clock:SetText(date("%H:%M"))
        local s = math.floor(GetTime() - (f.start or GetTime()))
        f.since:SetText(string.format(L["AFK seit %d:%02d"], math.floor(s / 60), s % 60))
    end)
    f:Hide()
    self.afk = f
    return f
end

function AU:SetAfk(on)
    local f = self:AfkFrame()
    if on and not InCombatLockdown() then
        if f:IsShown() then return end
        local _, class = UnitClass("player")
        local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        f.name:SetText(UnitName("player") or "")
        if cc then f.name:SetTextColor(cc.r, cc.g, cc.b) end
        local guild = GetGuildInfo and GetGuildInfo("player")
        local level = UnitLevel("player") or ""
        f.info:SetText(string.format("%s %s%s", L["Stufe"], level, guild and ("  ·  <" .. guild .. ">") or ""))
        f.start = GetTime()
        f.clock:SetText(date("%H:%M"))
        f:Show()
        if MoveViewLeftStart then pcall(MoveViewLeftStart, 0.04) end
    elseif f:IsShown() then
        f:Hide()
        if MoveViewLeftStop then pcall(MoveViewLeftStop) end
    end
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function AU:Init()
    if self.ev then return end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "MERCHANT_SHOW", "LOOT_READY", "PLAYER_FLAGS_CHANGED", "PLAYER_REGEN_DISABLED",
            "PLAYER_STARTED_MOVING" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event, arg1)
        if not ns:ModuleEnabled(AU) then return end
        local o = opt()
        if event == "MERCHANT_SHOW" then
            if o.sellJunk then pcall(sellJunk) end
            if o.repair then pcall(repair) end
        elseif event == "LOOT_READY" then
            if o.fastLoot then pcall(fastLoot) end
        elseif event == "PLAYER_FLAGS_CHANGED" then
            if arg1 == "player" and o.afk then
                local ok, afk = pcall(UnitIsAFK, "player")
                if ok and type(afk) == "boolean" then AU:SetAfk(afk) end
            end
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_STARTED_MOVING" then
            if AU.afk and AU.afk:IsShown() then AU:SetAfk(false) end
        end
    end)
    self.ev = ev
end

function AU:Disable() if self.afk then self:SetAfk(false) end end
function AU:ApplySettings() if not opt().afk and self.afk then self:SetAfk(false) end end
