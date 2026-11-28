-- ZyborcUI – Zusätze im Rechtsklick-Menü von Spielern (Rahmen, Chatnamen, Freundesliste, Gilde):
-- Namen kopieren, Gilde einladen, Wer ist …?, Als Freund hinzufügen.
--
-- Seit 11.0: Menu.ModifyMenu("MENU_UNIT_…", function(owner, rootDescription, contextData) … end).
-- Blizzards eigene Einträge bleiben unverändert; wir hängen unten einen Abschnitt "ZyborcUI" an.
-- Nichts Geschütztes (Fokus setzen, Einladen in Gruppe) – das macht Blizzards Menü selbst.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret

local MX = ns:RegisterModule("Menus", {}, "menus")

local TAGS = { "MENU_UNIT_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER", "MENU_UNIT_FRIEND", "MENU_UNIT_FRIEND_OFFLINE",
    "MENU_UNIT_BN_FRIEND", "MENU_UNIT_GUILD", "MENU_UNIT_GUILD_OFFLINE", "MENU_UNIT_COMMUNITIES_GUILD_MEMBER",
    "MENU_UNIT_COMMUNITIES_MEMBER", "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_CHAT_ROSTER", "MENU_UNIT_SELF",
    "MENU_UNIT_RAID" }

local function opt() return ns.db.menus end

---------------------------------------------------------------------------
-- Kopierfenster (Text markiert → Strg+C)
---------------------------------------------------------------------------

function MX:CopyBox()
    if self.box then return self.box end
    local K, P = ns.CK, ns.CK.P
    local f = CreateFrame("Frame", "ZyborcUI_CopyBox", UIParent)
    f:SetSize(380, 112)
    f:SetPoint("CENTER", 0, 160)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    K.Shadow(f, 12, 24, 0.55, -6)
    K.Surface(f, 12, P.bg, P.strokeHi, "BACKGROUND", -6)
    f.title = K.Text(f, "bold", 14, P.text)
    f.title:SetPoint("TOPLEFT", 18, -16)
    f.hint = K.Text(f, "text", 11, P.faint)
    f.hint:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
    f.hint:SetText(L["Strg+C kopiert, Esc schließt"])
    local close = K.IconButton(f, "close", 28, 14)
    close:SetPoint("TOPRIGHT", -10, -10)
    close:SetScript("OnClick", function() f:Hide() end)
    -- Textfeld: dunkle Fläche, Bildlauf für langen Text
    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", 16, -46)
    box:SetPoint("BOTTOMRIGHT", -16, 16)
    box.surface = K.Surface(box, 8, P.deep, P.strokeHi, "BACKGROUND", 1)
    local sf = CreateFrame("ScrollFrame", nil, box)
    sf:SetPoint("TOPLEFT", 10, -8)
    sf:SetPoint("BOTTOMRIGHT", -10, 8)
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetWidth(320)
    eb:SetHeight(20)
    sf:SetScrollChild(eb)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local max = math.max(0, eb:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - d * 30)))
    end)
    sf:SetScript("OnSizeChanged", function(_, w) eb:SetWidth(math.max(20, w)) end)
    eb:SetFont(T.font.mono, 12, "")
    eb:SetTextColor(K.rgba(P.text))
    eb:SetShadowOffset(0, 0)
    eb:SetAutoFocus(true)
    eb:SetMultiLine(false)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnEnterPressed", function() f:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user)
        if user then self:SetText(f.value or ""); self:HighlightText() end
    end)
    eb:SetScript("OnKeyUp", function(_, key)
        if key == "C" and IsControlKeyDown() then C_Timer.After(0.05, function() f:Hide() end) end
    end)
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() eb:SetFocus(); eb:HighlightText() end)
    f.edit, f.scroll = eb, sf
    f:Hide()
    tinsert(UISpecialFrames, "ZyborcUI_CopyBox")
    self.box = f
    return f
end

-- Text zum Kopieren zeigen (auch von Chat/Infoleiste genutzt). Mehrzeilig → größeres Fenster.
function MX:ShowCopy(title, text, multi)
    local f = self:CopyBox()
    f.value = text or ""
    f.title:SetText(title or L["Kopieren"])
    f.edit:SetMultiLine(multi and true or false)
    f:SetSize(multi and 580 or 380, multi and 380 or 112)
    f.scroll:SetVerticalScroll(0)
    f.edit:SetHeight(multi and 20 or 34)
    f.edit:SetText(f.value)
    f:Show()
    f.edit:SetFocus()
    f.edit:HighlightText()
    f.edit:SetCursorPosition(0)
    f.edit:HighlightText()
end

---------------------------------------------------------------------------
-- Einträge
---------------------------------------------------------------------------

local function fullName(ctx)
    local name, server = ctx.name, ctx.server
    if (not name or name == "") and ctx.unit then
        local ok, n, s = pcall(UnitName, ctx.unit)
        if ok and not isSecret(n) then name, server = n, s end
    end
    if type(name) ~= "string" or name == "" or isSecret(name) then return nil end
    if name:find("-", 1, true) then return name end
    if type(server) == "string" and server ~= "" and not isSecret(server) then return name .. "-" .. server end
    return name
end

local function isSelf(ctx, name)
    if ctx.unit then
        local ok, me = pcall(UnitIsUnit, ctx.unit, "player")
        if ok and me == true then return true end
    end
    return name and Ambiguate and Ambiguate(name, "short") == UnitName("player")
end

local function isFriend(name)
    if not (C_FriendList and C_FriendList.GetFriendInfo) then return false end
    local ok, info = pcall(C_FriendList.GetFriendInfo, name)
    return ok and info ~= nil
end

local function addEntries(owner, root, ctx)
    if not ns:ModuleEnabled(MX) or type(ctx) ~= "table" then return end
    local o = opt()
    local name = fullName(ctx)
    local bnet = ctx.bnetIDAccount
    if not name and not bnet then return end
    local me = isSelf(ctx, name)
    root:CreateDivider()
    root:CreateTitle("ZyborcUI")
    if o.copyName and name then
        root:CreateButton(L["Namen kopieren"], function() MX:ShowCopy(L["Namen kopieren"], name) end)
    end
    if o.guildInvite and name and not me and IsInGuild and IsInGuild() and CanGuildInvite and CanGuildInvite() then
        local okU, inGuild = false, nil
        if ctx.unit then okU, inGuild = pcall(UnitIsInMyGuild, ctx.unit) end
        if not (okU and inGuild == true) then
            root:CreateButton(L["In die Gilde einladen"], function()
                if C_GuildInfo and C_GuildInfo.Invite then C_GuildInfo.Invite(name) elseif GuildInvite then GuildInvite(name) end
            end)
        end
    end
    if o.who and name and not me and C_FriendList and C_FriendList.SendWho then
        root:CreateButton(L["Wer ist …?"], function()
            local short = Ambiguate and Ambiguate(name, "none") or name
            C_FriendList.SendWho('n-"' .. short .. '"')
        end)
    end
    if o.addFriend and name and not me and not bnet and C_FriendList and C_FriendList.AddFriend and not isFriend(name) then
        root:CreateButton(L["Als Freund hinzufügen"], function() C_FriendList.AddFriend(name) end)
    end
end

function MX:Init()
    if self.hooked then return end
    if not (Menu and Menu.ModifyMenu) then
        self.unsupported = true
        return
    end
    self.hooked = true
    for _, tag in ipairs(TAGS) do
        pcall(Menu.ModifyMenu, tag, function(owner, root, ctx)
            local ok, err = pcall(addEntries, owner, root, ctx)
            if not ok and ns.global and ns.global.dev then ns:Print("Menü: %s", tostring(err)) end
        end)
    end
end

-- Einträge prüfen beim Aufbau ns:ModuleEnabled → aus = nichts angehängt; kein Abhängen nötig
function MX:Enable() self:Init() end
function MX:Disable() end
