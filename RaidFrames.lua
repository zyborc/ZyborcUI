-- ZyborcUI – Schlachtzugsrahmen (raid1–40) mit Klick-Zauber, gleiche Bausteine wie die Gruppenrahmen.
--
-- 40 feste SecureUnitButtons (Einheit raidN = Platz in der Schlachtzugsliste, RegisterUnitWatch).
-- Angeordnet wird außerhalb des Kampfs nach Untergruppe (je Gruppe eine Spalte oder Zeile) oder nach
-- Rolle (Tank, Heiler, Schaden). Ändert sich die Liste im Kampf, erscheint ein neues Mitglied auf einem
-- freien Platz hinter den anderen; nach dem Kampf wird neu sortiert.

local _, ns = ...
local T = ns.Theme
local C = T.color
local L = ns.L
local rgba = ns.rgba

local R = ns:RegisterModule("Raid", {}, "raid")
local buttons = {}
R.buttons = buttons

local function opt() return ns.db.raid end
local function lib() return ns.Group and ns.Group.lib end

local ROLE_ORDER = { TANK = 1, HEALER = 2, DAMAGER = 3, NONE = 4 }
local PREVIEW_CLASSES = { "WARRIOR", "PALADIN", "PRIEST", "DRUID", "MAGE", "ROGUE", "HUNTER", "WARLOCK", "SHAMAN" }

---------------------------------------------------------------------------
-- Anordnung (nur außerhalb des Kampfs)
---------------------------------------------------------------------------

local function roster()
    local list = {}
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    if not (IsInRaid and IsInRaid()) then n = 0 end
    for i = 1, math.min(40, n) do
        local ok, name, _, subgroup, _, _, _, _, _, _, _, _, combatRole = pcall(GetRaidRosterInfo, i)
        if ok and name then
            local role = combatRole
            if not role or role == "NONE" then
                local okR, r = pcall(UnitGroupRolesAssigned, "raid" .. i)
                if okR and type(r) == "string" then role = r end
            end
            list[#list + 1] = { index = i, group = subgroup or 1, role = role or "NONE", name = name }
        end
    end
    return list
end

-- Platz k → Versatz (x, y); "columns": je Spalte perColumn Knöpfe
function R:SlotOffset(col, row)
    local o = opt()
    local w, h, sp = o.width, o.height, o.spacing
    local gsp = o.groupSpacing or sp
    if o.growth == "rows" then
        return row * (w + sp), -(col * (h + sp) + col * (gsp - sp))
    end
    return col * (w + sp) + col * (gsp - sp), -row * (h + sp)
end

function R:Layout(previewCount)
    local o = opt()
    local h = self.header
    local per = math.max(1, o.perColumn or 5)
    local placed, used = {}, {}
    local maxCol, maxRow = 0, 0
    local function place(b, col, row)
        local x, y = self:SlotOffset(col, row)
        b:SetSize(o.width, o.height)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
        placed[b] = true
        maxCol = math.max(maxCol, col)
        maxRow = math.max(maxRow, row)
    end
    if previewCount then
        for i = 1, previewCount do
            local k = i - 1
            place(buttons[i], math.floor(k / 5), k % 5)
        end
    else
        local list = roster()
        if o.sortBy == "role" then
            table.sort(list, function(a, b)
                local ra, rb = ROLE_ORDER[a.role] or 4, ROLE_ORDER[b.role] or 4
                if ra ~= rb then return ra < rb end
                if a.group ~= b.group then return a.group < b.group end
                return a.index < b.index
            end)
            for k, m in ipairs(list) do
                place(buttons[m.index], math.floor((k - 1) / per), (k - 1) % per)
                used[m.index] = true
            end
        else
            -- je Untergruppe eine Spalte (leere Gruppen werden übersprungen)
            local groups = {}
            for _, m in ipairs(list) do
                groups[m.group] = groups[m.group] or {}
                table.insert(groups[m.group], m)
            end
            local col = 0
            for g = 1, 8 do
                local members = groups[g]
                if members then
                    table.sort(members, function(a, b)
                        local ra, rb = ROLE_ORDER[a.role] or 4, ROLE_ORDER[b.role] or 4
                        if ra ~= rb then return ra < rb end
                        return a.index < b.index
                    end)
                    for row, m in ipairs(members) do
                        place(buttons[m.index], col, row - 1)
                        used[m.index] = true
                    end
                    col = col + 1
                end
            end
        end
    end
    -- freie Knöpfe auf Plätze dahinter (falls jemand im Kampf dazukommt)
    local nextCol = (next(placed) and maxCol + 1) or 0
    local k = 0
    for i = 1, 40 do
        local b = buttons[i]
        if not placed[b] then
            local x, y = self:SlotOffset(nextCol + math.floor(k / per), k % per)
            b:SetSize(o.width, o.height)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
            k = k + 1
        end
    end
    local cols, rows = maxCol + 1, math.max(maxRow + 1, 1)
    local w, hh
    if o.growth == "rows" then
        w = rows * o.width + (rows - 1) * o.spacing
        hh = cols * o.height + (cols - 1) * (o.groupSpacing or o.spacing)
    else
        w = cols * o.width + (cols - 1) * (o.groupSpacing or o.spacing)
        hh = rows * o.height + (rows - 1) * o.spacing
    end
    h:SetSize(math.max(w, o.width), math.max(hh, o.height))
    h:SetScale((ns.db.scale or 1) * (o.scale or 1))
end

---------------------------------------------------------------------------
-- Sichtbarkeit, Vorschau, Blizzard
---------------------------------------------------------------------------

local function visibilityDriver()
    return opt().showInParty and "[group] show; hide" or "[group:raid] show; hide"
end

function R:ApplyVisibility()
    ns:AfterCombat("raidVis", function()
        local h = R.header
        if not h then return end
        UnregisterAttributeDriver(h, "state-visibility")
        local on = ns:ModuleEnabled(R)
        if not on then
            h:Hide()
        elseif R.previewOn then
            h:Show()
        else
            RegisterAttributeDriver(h, "state-visibility", visibilityDriver())
        end
        for i, b in ipairs(buttons) do
            if R.previewOn and i <= 20 then
                UnregisterUnitWatch(b)
                b:Show()
            elseif on and not R.previewOn then
                RegisterUnitWatch(b)
            else
                UnregisterUnitWatch(b)
                b:Hide()
            end
        end
    end)
end

function R:SetPreview(on)
    if InCombatLockdown() then return end
    on = on and true or false
    self.previewOn = on
    local l = lib()
    for i, b in ipairs(buttons) do
        b.preview = (on and i <= 20) or nil
        if b.preview then
            local class = PREVIEW_CLASSES[(i - 1) % #PREVIEW_CLASSES + 1]
            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            local r, g, bl = cc and cc.r or 0.6, cc and cc.g or 0.6, cc and cc.b or 0.6
            local hp = ((i * 37) % 100) / 100
            if i % 7 == 0 then hp = 0 end
            b.name:SetText(L["Mitglied"] .. " " .. i)
            if opt().healthColor == "dark" then
                b.health:SetColor(0.24, 0.27, 0.34, 1); b.name:SetTextColor(r, g, bl)
            else
                b.health:SetColor(r, g, bl, 1); b.name:SetTextColor(rgba(C.text))
            end
            b.health:SetMinMaxValues(0, 1)
            b.health:SetValue(hp)
            b.healIn:SetMinMaxValues(0, 1); b.healIn:SetValue(i % 5 == 0 and 0.15 or 0)
            b.absorb:SetMinMaxValues(0, 1); b.absorb:SetValue(i % 6 == 0 and 0.1 or 0)
            b.status:SetText(hp == 0 and L["Tot"] or "")
            b.hpText:SetText(hp == 0 and "" or (hp < 1 and ("-" .. math.floor((1 - hp) * 18) .. "K") or ""))
            b.power:SetMinMaxValues(0, 1); b.power:SetValue(0.6)
            b.power:SetColor(rgba(T.power.MANA))
            l.setRole(b.role, i <= 2 and "TANK" or (i <= 5 and "HEALER" or "DAMAGER"), opt())
            b.targetGlow:SetShown(i == 3)
            b.body:SetAlpha(i % 9 == 0 and opt().rangeAlpha or 1)
        elseif not on then
            l.updateAll(b)
        end
    end
    ns:AfterCombat("raidLayout", function() R:Layout(on and 20 or nil) end)
    self:ApplyVisibility()
    self:SyncAuras()
end

function R:TogglePreview()
    if InCombatLockdown() then ns:Print(L["Im Kampf nicht möglich."]) return end
    self.manualPreview = not self.previewOn
    self:SetPreview(not self.previewOn)
end

function R:OnLockChanged(locked)
    if self.manualPreview then return end
    self:SetPreview(not locked)
end

function R:ApplyBlizzard()
    ns:AfterCombat("raidBlizzard", function()
        local o = opt()
        local hideIt = o.hideBlizzard and ns:ModuleEnabled(R)
        if hideIt then ns:HideBlizzardFrame("CompactRaidFrameContainer") else ns:ShowBlizzardFrame("CompactRaidFrameContainer") end
        local hideMgr = hideIt and o.hideManager
        if hideMgr then ns:HideBlizzardFrame("CompactRaidFrameManager") else ns:ShowBlizzardFrame("CompactRaidFrameManager") end
    end)
end

function R:SyncAuras()
    ns:AfterCombat("raidAuras", function()
        local l = lib()
        if l then l.syncAuras(buttons, opt(), R.previewOn) end
    end)
end

---------------------------------------------------------------------------
-- Modul
---------------------------------------------------------------------------

function R:Init()
    if InCombatLockdown() then
        ns:AfterCombat("raidInit", function() R:Init() end)
        return
    end
    local l = lib()
    if not l then return end
    if not self.header then
        local h = CreateFrame("Frame", "ZyborcUI_RaidHeader", UIParent, "SecureHandlerStateTemplate")
        h:SetFrameStrata("LOW")
        h:SetSize(100, 100)
        self.header = h
        for i = 1, 40 do
            local b = l.createButton(i, "raid" .. i, h, "ZyborcUI_Raid" .. i, buttons, opt, "group")
            l.hookEvents(b)
        end
        ns:RegisterMover(h, "raid", { "TOPLEFT", "TOPLEFT", 24, -540 }, L["Schlachtzug"])

        local ev = CreateFrame("Frame")
        for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_ROLES_ASSIGNED" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        ev:SetScript("OnEvent", function(_, event)
            if not ns:ModuleEnabled(R) or R.previewOn then return end
            if event == "PLAYER_TARGET_CHANGED" then
                for _, b in ipairs(buttons) do if b:IsVisible() then l.updateTarget(b) end end
            else
                for _, b in ipairs(buttons) do l.updateAll(b) end
                ns:AfterCombat("raidLayout", function() R:Layout() end)
            end
        end)
        local acc = 0
        h:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.25 then return end
            acc = 0
            for _, b in ipairs(buttons) do
                if b:IsVisible() then l.updateRange(b) end
            end
        end)
    end
    self:ApplySettings()
end

function R:Enable() self:Init() end

function R:Disable()
    self.previewOn = false
    for _, b in ipairs(buttons) do b.preview = nil end
    self:ApplyVisibility()
    self:ApplyBlizzard()
end

function R:ApplySettings()
    if not self.header then return end
    local l = lib()
    ns:AfterCombat("raidLayout", function() R:Layout(R.previewOn and 20 or nil) end)
    for _, b in ipairs(buttons) do
        l.style(b)
        if not b.preview then l.updateAll(b) end
    end
    if self.previewOn then self:SetPreview(true) end
    self:ApplyVisibility()
    self:ApplyBlizzard()
    self:SyncAuras()
end

function R:OnScaleChanged()
    ns:AfterCombat("raidLayout", function() R:Layout(R.previewOn and 20 or nil) end)
end
