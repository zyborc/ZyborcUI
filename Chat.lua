-- ZyborcUI – Blizzard-Chat im ZyborcUI-Stil: dunkle Fläche, flache Reiter mit Akzent-Linie,
-- Eingabezeile mit dünnem Rahmen, Noto Sans als Chatschrift. Jede Einstellung live (ns.Undo).
--
-- Läuft ein Chat-Ersatz (Chattynator, Prat …), bleibt ZyborcUI draußen: Diese Addons zeichnen
-- ihre eigenen Fenster. Chattynators Stil "Dark" kommt dem ZyborcUI-Look am nächsten.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local rgba = ns.rgba
local Undo = ns.Undo

local Chat = ns:RegisterModule("Chat", {}, "chat")
local extras = setmetatable({}, { __mode = "k" })

local REPLACEMENTS = { "Chattynator", "Prat-3.0", "Glass", "ElvUI" }
local hide = Undo.Hide

local function hideTextures(frame)
    if not (frame and frame.GetRegions) then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r.IsObjectType and r:IsObjectType("Texture") then hide(r) end
    end
end

-- Welcher Chat-Ersatz ist aktiv? (nil = Blizzard-Chat)
function Chat:Replacement()
    if not (C_AddOns and C_AddOns.IsAddOnLoaded) then return nil end
    for _, name in ipairs(REPLACEMENTS) do
        if C_AddOns.IsAddOnLoaded(name) then return name end
    end
end

local function ext(obj)
    local e = extras[obj]
    if not e then
        e = {}
        extras[obj] = e
    end
    return e
end

-- runde Fläche hinter einem Blizzard-Objekt (Füllung + Rand als Linie, scheint bei Halbtransparenz nicht durch)
local function backdrop(frame, inset, bg, border, r)
    local e = ext(frame)
    if e.bd then return e.bd end
    local K = ns.CK
    local bd = CreateFrame("Frame", nil, frame)
    bd:SetPoint("TOPLEFT", -inset, inset)
    bd:SetPoint("BOTTOMRIGHT", inset, -inset)
    bd:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
    r = r or 10
    bd.fill = K.Round(bd, r, bg, "BACKGROUND", 0)
    bd.stroke = K.Stroke(bd, r, border, "BORDER", 0)
    bd.panel = { SetBorderColor = function(_, ...) bd.stroke:SetColor(...) end }
    e.bd = Undo.Own(bd)
    return bd
end

local function setFont(fs, size)
    if not (fs and fs.GetFont) then return end
    local _, cur, flags = fs:GetFont()
    Undo.Change(fs, "font", function(o) o:SetFont(T.font.text, size or cur or 13, flags or "") end)
end

local function chatFrames()
    local list, seen = {}, {}
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf and not seen[cf] then seen[cf] = true; list[#list + 1] = cf end
    end
    if type(CHAT_FRAMES) == "table" then
        for _, name in ipairs(CHAT_FRAMES) do
            local cf = _G[name]
            if cf and not seen[cf] then seen[cf] = true; list[#list + 1] = cf end
        end
    end
    return list
end

-- Je Einstellung eine Gruppe; jede Funktion ist idempotent (neue Fenster kommen dazu)
local PARTS = {
    background = function(cf)
        local name = cf:GetName()
        hideTextures(cf)
        hide(cf.Background)
        for _, suffix in ipairs({ "Background", "TopLeftTexture", "TopRightTexture", "BottomLeftTexture",
                "BottomRightTexture", "LeftTexture", "RightTexture", "TopTexture", "BottomTexture" }) do
            hide(name and _G[name .. suffix])
        end
        local bf = name and _G[name .. "ButtonFrame"] or cf.buttonFrame
        if bf then hideTextures(bf); hide(bf.Background) end
        backdrop(cf, 6, { ns.CK.P.bg[1], ns.CK.P.bg[2], ns.CK.P.bg[3], 0.6 }, ns.CK.P.stroke, 12)
    end,
    tabs = function(cf)
        local name = cf:GetName()
        local tab = name and _G[name .. "Tab"]
        if not tab then return end
        hideTextures(tab)
        for _, key in ipairs({ "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight",
                "HighlightLeft", "HighlightMiddle", "HighlightRight", "leftSelectedTexture", "middleSelectedTexture",
                "rightSelectedTexture", "leftHighlightTexture", "middleHighlightTexture", "rightHighlightTexture" }) do
            hide(tab[key])
        end
        local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
        if fs then
            local _, _, flags = fs:GetFont()
            Undo.Change(fs, "font", function(o) o:SetFont(T.font.bold, 11, flags or "") end)
        end
        local e = ext(tab)
        if not e.line then
            e.line = Undo.Own(tab:CreateTexture(nil, "OVERLAY"))
            ns.AccentPaint(e.line, "SetColorTexture")
            e.line:SetHeight(2)
            e.line:SetPoint("BOTTOMLEFT", 6, 2)
            e.line:SetPoint("BOTTOMRIGHT", -6, 2)
            e.line:SetShown(cf == (SELECTED_CHAT_FRAME or ChatFrame1))
        end
    end,
    editBox = function(cf)
        local name = cf:GetName()
        local eb = cf.editBox or (name and _G[name .. "EditBox"])
        if not eb then return end
        local ename = eb:GetName()
        for _, suffix in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
            hide(ename and _G[ename .. suffix])
        end
        for _, key in ipairs({ "Left", "Mid", "Right", "focusLeft", "focusMid", "focusRight" }) do hide(eb[key]) end
        local e = ext(eb)
        if not e.bd then
            local P = ns.CK.P
            local bd = backdrop(eb, -2, { P.deep[1], P.deep[2], P.deep[3], 0.94 }, P.strokeHi, 8)
            eb:HookScript("OnEditFocusGained", function() bd.stroke:SetColor(ns.CK.Accent(0.9)) end)
            eb:HookScript("OnEditFocusLost", function() bd.stroke:SetColor(ns.CK.rgba(P.strokeHi)) end)
        end
        if ns.db.chat.font then setFont(eb, 12) end
    end,
    font = function(cf) setFont(cf) end,
}

local function wanted(key)
    return ns:ModuleEnabled(Chat) and not Chat:Replacement() and ns.db.chat[key] and true or false
end

function Chat:Sync()
    local frames = chatFrames()
    for key, fn in pairs(PARTS) do
        local name = "chat." .. key
        local g = Undo.groups[name]
        if wanted(key) then
            if g and g.on == false then Undo.Reapply(name) end
            for _, cf in ipairs(frames) do Undo.Run(name, fn, cf) end
        elseif g and g.on then
            Undo.Revert(name)
        end
    end
end

local function setTabSelected(tab, selected)
    local e = extras[tab]
    if e and e.line then e.line:SetShown(selected and true or false) end
end

function Chat:Init()
    if self:Replacement() then return end
    self:InitFeatures()
    if not self.hooked then
        self.hooked = true
        if ns.Skins and ns.Skins.Dump then pcall(ns.Skins.Dump, ns.Skins, "ChatFrame1") end
        -- ausgewählter Reiter: Akzent-Linie
        if type(FCFTab_UpdateColors) == "function" then
            hooksecurefunc("FCFTab_UpdateColors", function(tab, selected) setTabSelected(tab, selected) end)
        end
        -- neue (temporäre) Fenster, z. B. Flüstern in eigenem Fenster
        if type(FCF_OpenTemporaryWindow) == "function" then
            hooksecurefunc("FCF_OpenTemporaryWindow", function() C_Timer.After(0, function() Chat:Sync() end) end)
        end
        -- Schriftgröße über Blizzards Menü geändert → unsere Schrift behalten
        if type(FCF_SetChatWindowFontSize) == "function" then
            hooksecurefunc("FCF_SetChatWindowFontSize", function(_, chatFrame, size)
                if chatFrame and wanted("font") then
                    Undo.Run("chat.font", function()
                        local _, _, flags = chatFrame:GetFont()
                        Undo.Change(chatFrame, "font", function(o) o:SetFont(T.font.text, size, flags or "") end)
                    end)
                end
            end)
        end
    end
    self:Sync()
    self:SyncFeatures()
end


---------------------------------------------------------------------------
-- Chat 2.0: Funktionen (jede einzeln schaltbar, alles aus bei Chat-Ersatz-Addons)
---------------------------------------------------------------------------

local L = ns.L
local isSecret = ns.isSecret

local function feat(key)
    return ns:ModuleEnabled(Chat) and not Chat:Replacement() and ns.db.chat[key] and true or false
end

local function plain(v) return type(v) == "string" and not isSecret(v) end

-- Kurze Kanalnamen: Blizzards Formate (CHAT_GUILD_GET …) austauschen, nummerierte Kanäle per Filter
local SHORT = {
    CHAT_GUILD_GET = "[G] %s: ", CHAT_OFFICER_GET = "[O] %s: ", CHAT_PARTY_GET = "[P] %s: ",
    CHAT_PARTY_LEADER_GET = "[PL] %s: ", CHAT_PARTY_GUIDE_GET = "[PG] %s: ", CHAT_RAID_GET = "[R] %s: ",
    CHAT_RAID_LEADER_GET = "[RL] %s: ", CHAT_RAID_WARNING_GET = "[RW] %s: ", CHAT_INSTANCE_CHAT_GET = "[I] %s: ",
    CHAT_INSTANCE_CHAT_LEADER_GET = "[IL] %s: ", CHAT_WHISPER_GET = "[W] %s: ", CHAT_WHISPER_INFORM_GET = "[@] %s: ",
    CHAT_BN_WHISPER_GET = "[W] %s: ", CHAT_BN_WHISPER_INFORM_GET = "[@] %s: ",
}
-- Blizzard schreibt die Kanal-Kopfzeilen mit Hyperlink: Link-Teil behalten, nur den sichtbaren Text kürzen
local function shortFormat(orig, short)
    if type(orig) ~= "string" then return short end
    local link, rest = orig:match("^(|H[^|]+|h)%[[^%]]*%]|h(.*)$")
    if link then
        local label = short:match("^(%[[^%]]*%])")
        return link .. label .. "|h" .. rest
    end
    return short
end

local savedGlobals = {}
local function applyShortGlobals(on)
    for key, short in pairs(SHORT) do
        if on then
            if savedGlobals[key] == nil then savedGlobals[key] = _G[key] or false end
            if savedGlobals[key] then _G[key] = shortFormat(savedGlobals[key], short) end
        elseif savedGlobals[key] ~= nil then
            if savedGlobals[key] then _G[key] = savedGlobals[key] end
            savedGlobals[key] = nil
        end
    end
end

local function initials(name)
    if not plain(name) then return nil end
    local out = {}
    for word in name:gmatch("[%a\128-\255][%w\128-\255]*") do
        out[#out + 1] = word:sub(1, 1):upper()
        if #out >= 3 then break end
    end
    if #out == 0 then return nil end
    return table.concat(out)
end

local function channelFilter(_, _, msg, author, lang, channelString, target, flags, zone, number, baseName, ...)
    if feat("shortChannels") and plain(channelString) and type(number) == "number" and not isSecret(number) then
        local short = initials(plain(baseName) and baseName:gsub(" %- .*$", "") or nil)
        if short then channelString = number .. ". " .. short end
    end
    return false, msg, author, lang, channelString, target, flags, zone, number, baseName, ...
end

-- Links: Adressen anklickbar → Kopierfenster
local URL_PATTERNS = {
    "(https?://[%w_%.%-~:/%?#%[%]@!%$&'%(%)%*%+,;=%%]+)",
    "(www%.[%w_%-]+%.[%w_%.%-~:/%?#%[%]@!%$&'%(%)%*%+,;=%%]+)",
    "(discord%.gg/[%w_%-]+)",
}
-- Link-Typ "addon": den behandelt Blizzard nicht selbst (SetItemRef reicht ihn an Addons weiter)
local LINK_PREFIX = "addon:zyborcui:url:"
local OLD_LINK_PREFIX = "addon:foreverui:url:" -- Links im Verlauf aus der Zeit als ForeverUI

-- Chat-Filter anmelden: Forever (Midnight-API) hat die Filter nach ChatFrameUtil verlegt; ChatFrame_AddMessageEventFilter
-- gibt es nur noch als Altlast-Alias (Blizzard_DeprecatedChatInfo, Quelltext 1.60.1) – neue Schnittstelle zuerst.
local function addChatFilter(event, fn)
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or _G.ChatFrame_AddMessageEventFilter
    if add then pcall(add, event, fn) end
end
ns.AddChatFilter = addChatFilter

-- Angezeigter Text eines Links: ohne "https://", lange Adressen gekürzt (der Link selbst bleibt vollständig)
local function shortUrl(url)
    local s = url:gsub("^https?://", "")
    if #s > 44 then s = s:sub(1, 41) .. "..." end
    return s
end

local function linkify(msg)
    if not plain(msg) or not msg:find("[%./]") then return msg end
    local c = ns.Theme.color.gold
    local hex = string.format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
    local out = msg
    for _, pat in ipairs(URL_PATTERNS) do
        out = out:gsub(pat, function(url)
            if url:find("|", 1, true) then return url end
            return "|H" .. LINK_PREFIX .. url .. "|h|cff" .. hex .. "[" .. shortUrl(url) .. "]|r|h"
        end)
        if out ~= msg then break end
    end
    return out
end

-- Links gehören zu allen drei Chat-Teilen (Blizzard-Chat, Chatfenster, Flüsterfenster) – nicht nur zum Modul "chat".
-- Vorher hing alles am Modul "chat": war es aus (nur modernes Chatfenster genutzt), gab es nirgends Links.
local function urlsOn()
    if not (ns.db and ns.db.chat and ns.db.chat.urls) or Chat:Replacement() then return false end
    return ns:ModuleEnabled(Chat) or (ns.ChatWindow and ns:ModuleEnabled(ns.ChatWindow))
        or (ns.Messenger and ns:ModuleEnabled(ns.Messenger)) or false
end

-- auch fürs Flüsterfenster (bekommt die Nachrichten direkt aus den Ereignissen)
function Chat.Linkify(msg)
    if not urlsOn() then return msg end
    local ok, res = pcall(linkify, msg)
    return ok and res or msg
end

local function urlFilter(_, _, msg, ...)
    if urlsOn() then
        local ok, res = pcall(linkify, msg)
        if ok and res then return false, res, ... end
    end
    return false, msg, ...
end

local URL_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER",
    "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL", "CHAT_MSG_SYSTEM" }

---------------------------------------------------------------------------
-- Eigener Name in Gruppe/Gilde/Kanälen: in Akzentfarbe, auf Wunsch mit Ton. Links (|H…|h…|h) bleiben unberührt,
-- eigene Nachrichten und Flüstern (gehen ohnehin an dich) zählen nicht. Filter laufen je Chatfenster → Ton nur
-- einmal je Nachricht (lineID).
---------------------------------------------------------------------------

local MENTION_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL" }

local function mentionsOn()
    if not (ns.db and ns.db.chat and ns.db.chat.mention ~= false) or Chat:Replacement() then return false end
    return ns:ModuleEnabled(Chat) or (ns.ChatWindow and ns:ModuleEnabled(ns.ChatWindow)) or false
end

local function isWordByte(b) return b and (b:find("[%w\128-\255]") ~= nil) end

-- Namen in einem Textstück (ohne Links) einfärben; liefert Text und ob etwas gefunden wurde
local function markName(text, name, hex)
    local lowText, lowName = text:lower(), name:lower()
    local out, pos, found = {}, 1, false
    while true do
        local s, e = lowText:find(lowName, pos, true)
        if not s then break end
        local before = s > 1 and text:sub(s - 1, s - 1) or nil
        local after = text:sub(e + 1, e + 1)
        if not isWordByte(before) and not isWordByte(after ~= "" and after or nil) then
            out[#out + 1] = text:sub(pos, s - 1)
            out[#out + 1] = "|cff" .. hex .. text:sub(s, e) .. "|r"
            found = true
        else
            out[#out + 1] = text:sub(pos, e)
        end
        pos = e + 1
    end
    out[#out + 1] = text:sub(pos)
    return table.concat(out), found
end

local function highlightMention(msg)
    local name = UnitName("player")
    if not (plain(msg) and plain(name)) or #name < 2 then return msg, false end
    local c = ns.Theme.color.gold
    local hex = string.format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
    local out, pos, any = {}, 1, false
    while true do
        local s, e = msg:find("|H.-|h.-|h", pos)
        local part = msg:sub(pos, (s or 0) - 1)
        if not s then part = msg:sub(pos) end
        local marked, found = markName(part, name, hex)
        out[#out + 1] = marked
        any = any or found
        if not s then break end
        out[#out + 1] = msg:sub(s, e)
        pos = e + 1
    end
    return table.concat(out), any
end
Chat.HighlightMention = highlightMention

local lastMentionLine, lastMentionSound = nil, 0
local function mentionFilter(_, _, msg, author, ...)
    if not mentionsOn() then return false, msg, author, ... end
    local me = UnitName("player")
    if plain(author) and plain(me) and (author == me or author:match("^(.-)%-") == me) then
        return false, msg, author, ...
    end
    local ok, res, found = pcall(highlightMention, msg)
    if not (ok and found) then return false, msg, author, ... end
    local lineID = select(9, ...)
    if ns.db.chat.mentionSound and lineID ~= lastMentionLine and GetTime() - lastMentionSound > 2 then
        lastMentionLine, lastMentionSound = lineID, GetTime()
        if SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE, "Master") end
    end
    return false, res, author, ...
end

-- Chat kopieren: alle lesbaren Zeilen eines Fensters
function Chat:CopyFrame(cf)
    cf = cf or SELECTED_CHAT_FRAME or ChatFrame1
    local lines = {}
    local n = cf.GetNumMessages and cf:GetNumMessages() or 0
    for i = math.max(1, n - 300), n do
        local ok, text = pcall(cf.GetMessageInfo, cf, i)
        if ok and plain(text) then
            text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", "")
                :gsub("|r", "")
            lines[#lines + 1] = text
        end
    end
    if ns.Menus and ns.Menus.ShowCopy then
        ns.Menus:ShowCopy(L["Chat kopieren"], table.concat(lines, "\n"), true)
    end
end

local copyButtons = setmetatable({}, { __mode = "k" })
local function copyButton(cf)
    if copyButtons[cf] then return copyButtons[cf] end
    local b = CreateFrame("Button", nil, cf)
    b:SetSize(18, 18)
    b:SetPoint("TOPRIGHT", cf, "TOPRIGHT", 2, 2)
    b:SetFrameLevel(cf:GetFrameLevel() + 6)
    local panel = ns.CK.Panel(b, { C.bg[1], C.bg[2], C.bg[3], 0.85 }, C.border, 4)
    local t = W.Text(b, "bold", 11, nil, C.textDim)
    t:SetPoint("CENTER", 0, 0)
    t:SetText("≡")
    b:SetAlpha(0)
    b:SetScript("OnEnter", function(self)
        self:SetAlpha(1)
        panel:SetBorderColor(rgba(C.gold))
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L["Chat kopieren"], 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self:SetAlpha(0)
        panel:SetBorderColor(rgba(C.border))
        GameTooltip:Hide()
    end)
    b:SetScript("OnClick", function() Chat:CopyFrame(cf) end)
    cf:HookScript("OnEnter", function() if feat("copy") then b:SetAlpha(0.8) end end)
    cf:HookScript("OnLeave", function() if not b:IsMouseOver() then b:SetAlpha(0) end end)
    copyButtons[cf] = b
    return b
end

-- Mausrad: Umschalt = ganz nach oben/unten, Strg = 3 Zeilen
local wheelHooked = setmetatable({}, { __mode = "k" })
local function hookWheel(cf)
    if wheelHooked[cf] then return end
    wheelHooked[cf] = true
    cf:HookScript("OnMouseWheel", function(self, delta)
        if not feat("wheel") then return end
        if IsShiftKeyDown() then
            if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end
        elseif IsControlKeyDown() then
            for _ = 1, 2 do if delta > 0 then self:ScrollUp() else self:ScrollDown() end end
        end
    end)
end

-- Zeitstempel über Blizzards Einstellung (CVar), Originalwert wird gemerkt
local savedTimestamp
local function applyTimestamps(on)
    if not (C_CVar and C_CVar.GetCVar) then return end
    if on then
        if savedTimestamp == nil then savedTimestamp = C_CVar.GetCVar("showTimestamps") or "none" end
        local fmt = ns.db.chat.timeFormat or "%H:%M "
        pcall(C_CVar.SetCVar, "showTimestamps", fmt)
        if CHAT_TIMESTAMP_FORMAT ~= nil then CHAT_TIMESTAMP_FORMAT = fmt end
    elseif savedTimestamp ~= nil then
        pcall(C_CVar.SetCVar, "showTimestamps", savedTimestamp)
        if CHAT_TIMESTAMP_FORMAT ~= nil then CHAT_TIMESTAMP_FORMAT = savedTimestamp ~= "none" and savedTimestamp or nil end
        savedTimestamp = nil
    end
end

-- Klebende Kanäle: nach Flüstern/Kanal bleibt die Eingabezeile dort
local STICKY = { "WHISPER", "BN_WHISPER", "CHANNEL", "OFFICER", "RAID_WARNING", "INSTANCE_CHAT" }
local savedSticky
local function applySticky(on)
    if type(ChatTypeInfo) ~= "table" then return end
    if on then
        savedSticky = savedSticky or {}
        for _, k in ipairs(STICKY) do
            local info = ChatTypeInfo[k]
            if info then
                if savedSticky[k] == nil then savedSticky[k] = info.sticky or 0 end
                info.sticky = 1
            end
        end
    elseif savedSticky then
        for k, v in pairs(savedSticky) do if ChatTypeInfo[k] then ChatTypeInfo[k].sticky = v end end
        savedSticky = nil
    end
end

-- Pfeiltasten in der Eingabezeile ohne Alt
local savedArrow = setmetatable({}, { __mode = "k" })
local function applyArrows(eb, on)
    if not (eb and eb.SetAltArrowKeyMode) then return end
    if on then
        if savedArrow[eb] == nil then savedArrow[eb] = eb.GetAltArrowKeyMode and eb:GetAltArrowKeyMode() or true end
        eb:SetAltArrowKeyMode(false)
    elseif savedArrow[eb] ~= nil then
        eb:SetAltArrowKeyMode(savedArrow[eb] and true or false)
        savedArrow[eb] = nil
    end
end

-- Chat-Knöpfe nur bei Maus darüber
local BUTTONS = { "ChatFrameMenuButton", "ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton",
    "ChatFrameToggleVoiceMuteButton", "QuickJoinToastButton", "TextToSpeechButton", "SocialsMicroButton" }
local fadeHooked = setmetatable({}, { __mode = "k" })
local function applyButtonFade(on)
    local list = {}
    for _, n in ipairs(BUTTONS) do if _G[n] then list[#list + 1] = _G[n] end end
    local bf = ChatFrame1ButtonFrame or (ChatFrame1 and ChatFrame1.buttonFrame)
    if bf then list[#list + 1] = bf end
    for _, b in ipairs(list) do
        if on then
            b:SetAlpha(0)
            if not fadeHooked[b] then
                fadeHooked[b] = true
                b:HookScript("OnEnter", function(self) if feat("hideButtons") then self:SetAlpha(1) end end)
                b:HookScript("OnLeave", function(self) if feat("hideButtons") then self:SetAlpha(0) end end)
            end
        elseif fadeHooked[b] then
            b:SetAlpha(1)
        end
    end
end

-- Verlauf über /reload (nur Hauptfenster, nur lesbare Zeilen)
local restoring
local function historyStore()
    local key = ns.CharKey and ns.CharKey() or "?"
    ns.global.chatHistory = ns.global.chatHistory or {}
    ns.global.chatHistory[key] = ns.global.chatHistory[key] or {}
    return ns.global.chatHistory[key]
end

local function recordLine(_, text, r, g, b)
    if restoring or not feat("history") or not plain(text) then return end
    local list = historyStore()
    list[#list + 1] = { text, r, g, b, time() }
    local max = ns.db.chat.historyLines or 100
    while #list > max do table.remove(list, 1) end
end

local function restoreHistory()
    if not feat("history") then return end
    local list = historyStore()
    if #list == 0 then return end
    local cf = ChatFrame1
    restoring = true
    ns.chatRestoring = true   -- ChatWindow spiegelt diese Zeilen nicht (hat eigenen Verlauf)
    -- Liste bleibt erhalten (Originaltext), damit der Verlauf auch mehrere /reload übersteht.
    -- In den Originalfarben (Flüstern rosa, Gilde grün …) – grau ließ z. B. Flüstern fremd aussehen (Nutzer 26.11.)
    for _, e in ipairs(list) do
        if type(e[2]) == "number" then
            pcall(cf.AddMessage, cf, e[1], e[2], e[3], e[4])
        else
            pcall(cf.AddMessage, cf, e[1])
        end
    end
    pcall(cf.AddMessage, cf, "|cff8f9bb3— " .. L["Verlauf vor dem Neuladen"] .. " —|r")
    restoring = false
    ns.chatRestoring = false
end

-- Eingabe-Verlauf (Pfeil hoch/runter): Blizzard vergisst ihn bei /reload → letzte Eingaben je Charakter merken
local HISTORY_MAX = 50
local addingHistory
local historyHooked = setmetatable({}, { __mode = "k" })
local function inputStore()
    local key = ns.CharKey and ns.CharKey() or "?"
    ns.global.chatInput = ns.global.chatInput or {}
    ns.global.chatInput[key] = ns.global.chatInput[key] or {}
    return ns.global.chatInput[key]
end

local function hookInputHistory(eb)
    if not eb or historyHooked[eb] or not eb.AddHistoryLine then return end
    historyHooked[eb] = true
    if eb.SetHistoryLines then pcall(eb.SetHistoryLines, eb, HISTORY_MAX) end
    hooksecurefunc(eb, "AddHistoryLine", function(_, text)
        if addingHistory or not feat("inputHistory") or not plain(text) or text == "" then return end
        local list = inputStore()
        if list[#list] == text then return end
        list[#list + 1] = text
        while #list > HISTORY_MAX do table.remove(list, 1) end
    end)
end

-- Eigenes Blättern als Absicherung: Pfeil hoch/runter → hat Blizzard den Text im selben Moment nicht
-- geändert, blättert ZyborcUI selbst durch die gespeicherten Eingaben (gemessen 23.11.: Blizzard blättert
-- in Forever nicht, obwohl der Verlauf über AddHistoryLine gefüllt wird).
local navPos = setmetatable({}, { __mode = "k" })

-- Geschützte Befehle (/tar, /cast, /use …) NICHT selbst einsetzen: Text, den ein Addon per SetText ins Eingabefeld
-- schreibt, gilt als "tainted" – Blizzards ParseText führt den Befehl dann im unsicheren Pfad aus → "ZyborcUI has been
-- blocked from an action only available to the Blizzard UI" (gemessen 03.12. mit /tar). Solche Zeilen überspringen.
local SECURE_FALLBACK = { ["/TAR"] = true, ["/TARGET"] = true, ["/CAST"] = true, ["/USE"] = true, ["/FOCUS"] = true,
    ["/ASSIST"] = true, ["/TARGETEXACT"] = true, ["/CLEARTARGET"] = true, ["/CASTSEQUENCE"] = true, ["/CLICK"] = true,
    ["/STARTATTACK"] = true, ["/STOPATTACK"] = true, ["/CANCELAURA"] = true, ["/EQUIP"] = true, ["/PETATTACK"] = true }
local secureHinted
local function isSecureLine(text)
    local cmd = type(text) == "string" and text:match("^(/[^%s]+)")
    if not cmd then return false end
    cmd = cmd:upper()
    if IsSecureCmd then
        local ok, res = pcall(IsSecureCmd, cmd)
        if ok then return res and true or false end
    end
    return SECURE_FALLBACK[cmd] or false
end

local function hookArrowNav(eb)
    local function onArrow(self, key)
        if key ~= "UP" and key ~= "DOWN" then return end
        if not feat("inputHistory") or IsAltKeyDown() then return end
        local pre = self:GetText()
        C_Timer.After(0, function()
            if not self:HasFocus() or self:GetText() ~= pre then return end
            local list = inputStore()
            if #list == 0 then return end
            local start = navPos[self] or (#list + 1)
            local step = key == "UP" and -1 or 1
            local i, skipped = start, false
            while true do
                i = i + step
                if i < 1 then i = start; break end              -- oben nichts Brauchbares mehr: stehen bleiben
                if i > #list then i = #list + 1; break end      -- unten: leere Zeile
                if not isSecureLine(list[i]) then break end
                skipped = true
            end
            if skipped and not secureHinted then
                secureHinted = true
                ns:Print(L["Befehle wie /tar oder /cast überspringt der Verlauf – Blizzard sperrt sie, wenn ein Addon den Text einsetzt."])
            end
            if i == start then return end
            navPos[self] = i
            local text = list[i] or ""
            self:SetText(text)
            self:SetCursorPosition(#text)
        end)
    end
    -- beide Wege anhängen (welcher in Forever feuert, ist ungemessen); doppelte Meldung desselben Tastendrucks
    -- innerhalb 50 ms wird ignoriert
    local lastAt = 0
    local function once(self, key)
        local now = GetTime()
        if now - lastAt < 0.05 then return end
        lastAt = now
        onArrow(self, key)
    end
    pcall(eb.HookScript, eb, "OnKeyDown", once)
    pcall(eb.HookScript, eb, "OnArrowPressed", once)
    eb:HookScript("OnEditFocusLost", function(self) navPos[self] = nil end)
    -- Blizzard setzt den Pfeiltasten-Modus beim Öffnen evtl. zurück → bei jedem Fokus erneut
    eb:HookScript("OnEditFocusGained", function(self)
        if feat("arrows") and self.SetAltArrowKeyMode then self:SetAltArrowKeyMode(false) end
    end)
end

local function restoreInputHistory(eb)
    if not (eb and eb.AddHistoryLine) or not feat("inputHistory") then return end
    addingHistory = true
    for _, text in ipairs(inputStore()) do pcall(eb.AddHistoryLine, eb, text) end
    addingHistory = false
end

-- Flüster-Ton
local whisperEv

-- Link-Filter und Klick-Erkennung: einmal, unabhängig vom Modul "chat" (siehe urlsOn)
function Chat:InitLinks()
    if self.linksHooked then return end
    self.linksHooked = true
    for _, e in ipairs(URL_EVENTS) do addChatFilter(e, urlFilter) end
    for _, e in ipairs(MENTION_EVENTS) do addChatFilter(e, mentionFilter) end
    local lastLink, lastAt = nil, 0
    local function onLink(link)
        if type(link) ~= "string" then return end
        local prefix = link:sub(1, #LINK_PREFIX) == LINK_PREFIX and LINK_PREFIX
            or link:sub(1, #OLD_LINK_PREFIX) == OLD_LINK_PREFIX and OLD_LINK_PREFIX
        if prefix then
            if link == lastLink and GetTime() - lastAt < 0.2 then return end
            lastLink, lastAt = link, GetTime()
            local url = link:sub(#prefix + 1)
            if ns.Menus and ns.Menus.ShowCopy then ns.Menus:ShowCopy(L["Link kopieren"], url) end
        end
    end
    -- moderner Weg: Blizzard meldet "addon"-Links über EventRegistry; sonst Hook auf SetItemRef
    -- (beide Wege; doppelte Meldung innerhalb 0,2 s wird ignoriert)
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("SetItemRef", function(_, link) onLink(link) end, Chat)
    end
    hooksecurefunc("SetItemRef", onLink)
end

do
    local linkEv = CreateFrame("Frame")
    linkEv:RegisterEvent("PLAYER_LOGIN")
    linkEv:SetScript("OnEvent", function() if not Chat:Replacement() then Chat:InitLinks() end end)
end

function Chat:InitFeatures()
    if self.featuresHooked then return end
    self.featuresHooked = true
    addChatFilter("CHAT_MSG_CHANNEL", channelFilter)
    Chat:InitLinks()
    if ChatFrame1 then
        hooksecurefunc(ChatFrame1, "AddMessage", recordLine)
        C_Timer.After(1, restoreHistory)
    end
    -- Eingabe-Verlauf: alle Eingabezeilen anhängen, gespeicherte Zeilen einmal zurückholen
    local restored = setmetatable({}, { __mode = "k" })
    for _, cf in ipairs(chatFrames()) do
        local eb = cf.editBox or (cf:GetName() and _G[cf:GetName() .. "EditBox"])
        if eb and not restored[eb] then
            restored[eb] = true
            hookInputHistory(eb)
            hookArrowNav(eb)
            restoreInputHistory(eb)
        end
    end
    whisperEv = CreateFrame("Frame")
    whisperEv:RegisterEvent("CHAT_MSG_WHISPER")
    whisperEv:RegisterEvent("CHAT_MSG_BN_WHISPER")
    whisperEv:SetScript("OnEvent", function()
        if feat("whisperSound") and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE, "Master") end
    end)
end

-- Blizzards Formate (CHAT_*_GET) sind Globale: unser Austausch macht sie "tainted", Blizzards Chat-Code liest sie dann
-- verunreinigt. Nur tauschen, solange Blizzards Chat sichtbar ist – mit ZyborcUIs eigenem Chatfenster ist er
-- ausgeblendet, das Kürzen dort brächte nichts. Nummerierte Kanäle laufen ohnehin über einen Filter.
local function blizzardChatVisible()
    local cw = ns.ChatWindow
    return not (cw and ns:ModuleEnabled(cw))
end

function Chat:SyncFeatures()
    if not self.featuresHooked then return end
    applyShortGlobals(feat("shortChannels") and blizzardChatVisible())
    applyTimestamps(feat("timestamps"))
    applySticky(feat("sticky"))
    applyButtonFade(feat("hideButtons"))
    for _, cf in ipairs(chatFrames()) do
        hookWheel(cf)
        local b = copyButton(cf)
        b:SetShown(feat("copy"))
        local eb = cf.editBox or (cf:GetName() and _G[cf:GetName() .. "EditBox"])
        applyArrows(eb, feat("arrows"))
    end
end

function Chat:Enable() self:Init() end
function Chat:Disable()
    self:Sync()
    self:SyncFeatures()
end
function Chat:ApplySettings()
    self:Sync()
    self:SyncFeatures()
end

---------------------------------------------------------------------------
-- Flüsterfenster ("Messenger", Nutzerwunsch 26.11.): wie eine Chat-App – links die Gespräche mit Bild, Name,
-- letzter Nachricht und Zähler für Ungelesenes, rechts die Nachrichten als Sprechblasen (eigene rechts, fremde links,
-- jeweils mit Bild), unten Eingabezeile zum Antworten. Farben wie Blizzards Flüstern. Verlauf je Charakter in
-- ns.global.messenger. Geheime Nachrichten (z. B. in Begegnungen) werden übersprungen.
---------------------------------------------------------------------------

local MS = ns:RegisterModule("Messenger", {}, "messenger")
local function mopt() return ns.db.messenger end
-- Deckkraft des Fensters (Einstellung, auch Alt+Mausrad über den Nachrichten); Sprechblasen bleiben lesbarer
local function bgAlpha() return math.max(0.3, math.min(1, mopt().alpha or 0.8)) end
local function bubbleAlpha() return math.min(0.95, 0.35 + bgAlpha() * 0.6) end

local MAX_MSGS, MAX_CONVS = 100, 25
local LIST_W, AVATAR = 170, 28

local function store()
    local key = ns.CharKey and ns.CharKey() or "?"
    ns.global.messenger = ns.global.messenger or {}
    local s = ns.global.messenger[key]
    if not s then
        s = { convs = {}, order = {} }
        ns.global.messenger[key] = s
    end
    return s
end

local function whisperColor(bnet)
    local info = ChatTypeInfo and ChatTypeInfo[bnet and "BN_WHISPER" or "WHISPER"]
    if info and info.r then return info.r, info.g, info.b end
    if bnet then return 0, 0.98, 0.96 end
    return 1, 0.5, 1
end

-- Bild: Spieler = Klassensymbol (rund, Blizzard-Grafik), Battle.net-Freund ohne Klasse = Battle.net-Symbol
local function setAvatar(tex, class, bnet)
    local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if coords then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(coords))
        return
    end
    tex:SetTexCoord(0, 1, 0, 1)
    if bnet then
        if not pcall(tex.SetAtlas, tex, "Battlenet-ClientIcon-App") then
            tex:SetTexture("Interface\\FriendsFrame\\Battlenet-Portrait")
        end
    else
        tex:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    end
end

-- Battle.net: bnetIDAccount (arg13) und der Name (|K…|k-Platzhalter) gelten NUR für die laufende Sitzung – nach einem
-- Neustart zeigen sie auf einen anderen Freund (gesehen 29.11.: falscher Name, Antwort wäre beim Falschen gelandet).
-- Dauerhaft ist das BattleTag ("Name#1234"): Schlüssel und gespeicherter Name daraus, Kennung je Sitzung neu suchen.
local function bnAccount(bnetID)
    if not (bnetID and C_BattleNet and C_BattleNet.GetAccountInfoByID) then return nil end
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, bnetID)
    return ok and type(info) == "table" and info or nil
end
local function bnTag(bnetID)
    local info = bnAccount(bnetID)
    return info and plain(info.battleTag) and info.battleTag ~= "" and info.battleTag or nil
end
-- aktuelle Kennung zu einem BattleTag (Freundesliste dieser Sitzung)
local function bnIDForTag(tag)
    if not (tag and C_BattleNet and C_BattleNet.GetFriendAccountInfo and BNGetNumFriends) then return nil end
    local ok, n = pcall(BNGetNumFriends)
    for i = 1, (ok and tonumber(n) or 0) do
        local ok2, info = pcall(C_BattleNet.GetFriendAccountInfo, i)
        if ok2 and type(info) == "table" and info.battleTag == tag then return info.bnetAccountID end
    end
    return nil
end
MS.BNIDForTag = bnIDForTag

local function convKey(name, bnetID)
    if bnetID then
        local tag = bnTag(bnetID)
        return tag and ("bt:" .. tag) or ("bn:" .. tostring(bnetID))
    end
    return "p:" .. tostring(name)
end

-- Nachricht ablegen (me = eigene Nachricht)
function MS:Add(name, text, me, guid, bnetID)
    if not plain(text) or (not bnetID and not plain(name)) then return end
    local s = store()
    local key = convKey(name, bnetID)
    local c = s.convs[key]
    local tag = bnetID and key:sub(1, 3) == "bt:" and key:sub(4) or nil
    if not c then
        c = { key = key, name = tag and tag:match("^[^#]+") or name, bnet = bnetID, tag = tag, msgs = {}, unread = 0 }
        s.convs[key] = c
    end
    if bnetID then
        c.bnet, c.tag = bnetID, tag or c.tag
        if c.tag then c.name = c.tag:match("^[^#]+") or c.tag end   -- nie den |K…|k-Platzhalter speichern
    elseif plain(name) then
        c.name = name
    end
    if guid and GetPlayerInfoByGUID then
        local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
        if ok and type(class) == "string" and not isSecret(class) then c.class = class end
    end
    c.msgs[#c.msgs + 1] = { me = me and true or false, text = text, t = time() }
    while #c.msgs > MAX_MSGS do table.remove(c.msgs, 1) end
    -- Reihenfolge: neuestes Gespräch oben
    for i, k in ipairs(s.order) do if k == key then table.remove(s.order, i) break end end
    table.insert(s.order, 1, key)
    while #s.order > MAX_CONVS do
        local old = table.remove(s.order)
        s.convs[old] = nil
    end
    if not me and (self.active ~= key or self.collapsed or not (self.frame and self.frame:IsShown())) then c.unread = (c.unread or 0) + 1 end
    local known = bnetID or self:IsKnown(c.name, guid)
    if not me and mopt().popup and not InCombatLockdown() and (known or not mopt().quietStrangers) then
        self:Open(self.active and self.frame and self.frame:IsShown() and self.active or key, true)
    end
    self:Refresh()
end

-- Freund oder Gildenmitglied? (für "Fremde nicht automatisch öffnen")
function MS:IsKnown(name, guid)
    if plain(guid) then
        if C_FriendList and C_FriendList.IsFriend then
            local ok, yes = pcall(C_FriendList.IsFriend, guid)
            if ok and yes then return true end
        end
        if IsGuildMember then
            local ok, yes = pcall(IsGuildMember, guid)
            if ok and yes then return true end
        end
    end
    if plain(name) and C_FriendList and C_FriendList.GetFriendInfo then
        local ok, info = pcall(C_FriendList.GetFriendInfo, (Ambiguate and Ambiguate(name, "short")) or name)
        if ok and info then return true end
    end
    return false
end

-- Gespräch schließen (Nutzerwunsch 26.11.): aus Liste und Verlauf entfernen
function MS:CloseConv(key)
    local s = store()
    for i, k in ipairs(s.order) do if k == key then table.remove(s.order, i) break end end
    s.convs[key] = nil
    if self.active == key then self.active = s.order[1] end
    self:Refresh()
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------

local K = ns.CK
local KP = K.P

local function listButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(44)
    b.hl = K.Round(b, 8, nil, "BACKGROUND", 1)
    b.hl:Hide()
    b.avatar = b:CreateTexture(nil, "ARTWORK")
    b.avatar:SetSize(AVATAR, AVATAR)
    b.avatar:SetPoint("LEFT", 8, 0)
    b.name = K.Text(b, "bold", 12, KP.text)
    b.name:SetPoint("TOPLEFT", b.avatar, "TOPRIGHT", 9, -1)
    b.name:SetPoint("RIGHT", -28, 0)
    b.preview = K.Text(b, "text", 10, KP.dim)
    b.preview:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -3)
    b.preview:SetPoint("RIGHT", -8, 0)
    b.badge = K.Badge(b)
    b.badge:SetPoint("TOPRIGHT", -6, -6)
    b.badge:Hide()
    -- × zum Schließen (erscheint beim Überfahren)
    b.close = K.IconButton(b, "close", 20, 10)
    b.close:SetPoint("TOPRIGHT", -4, -4)
    b.close:SetFrameLevel(b:GetFrameLevel() + 3)
    b.close:Hide()
    function b:Paint()
        local active = MS.active == self.key
        if active then
            self.hl:SetColor(K.Accent(0.14))
            self.hl:Show()
        elseif self:IsMouseOver() then
            self.hl:SetColor(1, 1, 1, 0.05)
            self.hl:Show()
        else
            self.hl:Hide()
        end
    end
    local function leave(self)
        self:Paint()
        if not (self:IsMouseOver() or self.close:IsMouseOver()) then self.close:Hide() end
    end
    b:SetScript("OnEnter", function(self) self:Paint(); self.close:Show() end)
    b:SetScript("OnLeave", leave)
    b.close:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Gespräch schließen"], 1, 1, 1)
        GameTooltip:AddLine(L["Entfernt das Gespräch samt Verlauf aus der Liste."], 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    b.close:HookScript("OnLeave", function(self)
        GameTooltip:Hide()
        leave(self:GetParent())
    end)
    b.close:SetScript("OnClick", function(self) MS:CloseConv(self:GetParent().key) end)
    b:SetScript("OnClick", function(self) MS:Open(self.key) end)
    K.Register(b)
    return b
end

-- Anzeige wie in Blizzards Chat: {Stern}, {rt1} … als Symbole (C_ChatInfo.ReplaceIconAndGroupExpressions)
function MS.DisplayText(text)
    if not plain(text) then return text end
    if C_ChatInfo and C_ChatInfo.ReplaceIconAndGroupExpressions then
        local ok, out = pcall(C_ChatInfo.ReplaceIconAndGroupExpressions, text)
        if ok and plain(out) then return out end
    end
    return text
end

local function bubble(parent)
    local r = CreateFrame("Frame", nil, parent)
    r.avatar = r:CreateTexture(nil, "ARTWORK")
    r.avatar:SetSize(AVATAR - 4, AVATAR - 4)
    r.box = CreateFrame("Frame", nil, r)
    r.box.bg = K.Round(r.box, 10, nil, "BACKGROUND", 1)
    -- Links (Gegenstände, Erfolge, Spieler …) anklickbar und mit Tooltip – wie im Chatfenster
    r.box:SetHyperlinksEnabled(true)
    local cw = ns.ChatWindow
    if cw and cw.WireLinks then
        cw.WireLinks(r.box)
        if r.SetHyperlinkPropagateToParent and r.box.GetScript and not r.box:GetScript("OnHyperlinkClick") then
            r:SetHyperlinkPropagateToParent(true)
        end
    end
    r.text = K.Text(r.box, "text", 12, KP.text)
    r.text:SetWordWrap(true)
    r.text:SetJustifyH("LEFT")
    r.text:SetSpacing(2)
    r.time = K.Text(r, "mono", 9, KP.faint)
    return r
end

function MS:Build()
    if self.frame then return self.frame end
    -- am Link-Handler des Chatfensters hängen: Klicks laufen dann über Blizzards eigenen Chat-Code (kein Taint)
    local hh = ns.ChatWindow and ns.ChatWindow.LinkHandler and ns.ChatWindow.LinkHandler()
    local f = CreateFrame("Frame", "ZyborcUI_Messenger", hh or UIParent)
    local o = mopt()
    f:SetFrameStrata("MEDIUM")
    f:SetSize(o.width or 560, o.height or 380)
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(420, 240, 1100, 900) end
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    -- runde Fläche (Deckkraft einstellbar), Rand nur als Linie – scheint bei Halbtransparenz nicht durch
    f.bg = K.Round(f, 12, nil, "BACKGROUND", -6)
    f.bg:SetColor(KP.bg[1], KP.bg[2], KP.bg[3], bgAlpha())
    f.stroke = K.Stroke(f, 12, KP.strokeHi, "BORDER", 0)
    tinsert(UISpecialFrames, "ZyborcUI_Messenger")

    -- links: Gespräche
    local list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 6, -6)
    list:SetPoint("BOTTOMLEFT", 6, 6)
    list:SetWidth(LIST_W)
    f.listBg = K.Round(list, 10, nil, "BACKGROUND", 1)
    f.listBg:SetColor(1, 1, 1, 0.035)
    local lt = K.Text(list, "bold", 10, KP.faint)
    lt:SetPoint("TOPLEFT", 12, -11)
    lt:SetText(L["FLÜSTERN"])
    f.list, f.listButtons = list, {}

    -- rechts: Kopf
    local head = CreateFrame("Frame", nil, f)
    head:SetPoint("TOPLEFT", list, "TOPRIGHT", 4, 0)
    head:SetPoint("TOPRIGHT", -6, -6)
    head:SetHeight(40)
    f.headAvatar = head:CreateTexture(nil, "ARTWORK")
    f.headAvatar:SetSize(AVATAR + 2, AVATAR + 2)
    f.headAvatar:SetPoint("LEFT", 8, 0)
    f.headName = K.Text(head, "bold", 15, KP.text)
    f.headName:SetPoint("LEFT", f.headAvatar, "RIGHT", 10, 0)
    local hl = K.Line(head, KP.stroke)
    hl:SetHeight(1)
    hl:SetPoint("BOTTOMLEFT", 8, 0)
    hl:SetPoint("BOTTOMRIGHT", -8, 0)
    f.headLine = hl
    local close = K.IconButton(head, "close", 26, 14)
    close:SetPoint("RIGHT", -4, 0)
    close:SetScript("OnClick", function() f:Hide() end)
    -- Einklappen: nur noch der Kopf mit Name + Zähler; Klick auf den Kopf klappt auf
    local col = K.IconButton(head, "minus", 26, 14)
    col:SetPoint("RIGHT", close, "LEFT", -2, 0)
    col:SetScript("OnClick", function() MS:SetCollapsed(not MS.collapsed) end)
    col:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(MS.collapsed and L["Aufklappen"] or L["Einklappen"], 1, 1, 1)
        GameTooltip:Show()
    end)
    col:HookScript("OnLeave", function() GameTooltip:Hide() end)
    f.collapseButton = col
    f.headBadge = K.Badge(head)
    f.headBadge:SetPoint("LEFT", f.headName, "RIGHT", 8, 0)
    f.headBadge:Hide()
    local hit = CreateFrame("Button", nil, head)
    hit:SetPoint("TOPLEFT")
    hit:SetPoint("BOTTOMRIGHT", col, "BOTTOMLEFT", -2, -9)
    hit:SetScript("OnClick", function() if MS.collapsed then MS:SetCollapsed(false) end end)
    hit:Hide()
    f.headHit = hit
    f.head = head

    -- Nachrichten (Bildlauf mit dem Mausrad)
    local scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -14, 50)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(10, 10)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        if IsControlKeyDown() then   -- Strg+Mausrad = Schriftgröße
            local o = mopt()
            o.fontSize = math.max(10, math.min(18, (o.fontSize or 12) + delta))
            MS:Refresh()
            return
        end
        if IsAltKeyDown() then       -- Alt+Mausrad = Deckkraft (wie der Regler in den Einstellungen)
            local o = mopt()
            o.alpha = math.floor(math.max(0.3, math.min(1, bgAlpha() + delta * 0.05)) * 100 + 0.5) / 100
            MS:ApplySettings()
            return
        end
        local max = math.max(0, content:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 40)))
    end)
    f.scroll, f.content, f.bubbles = scroll, content, {}
    if hh and f.SetHyperlinkPropagateToParent then
        for _, fr in ipairs({ f, scroll, content }) do fr:SetHyperlinkPropagateToParent(true) end
    end

    -- Eingabe
    local eb = CreateFrame("EditBox", nil, f)
    eb:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 12, 4)
    eb:SetPoint("BOTTOMRIGHT", -12, 10)
    eb:SetHeight(32)
    eb:SetAutoFocus(false)
    eb:SetFont(T.font.text, 12, "")
    eb:SetTextColor(K.rgba(KP.text))
    eb:SetShadowOffset(0, 0)
    eb:SetTextInsets(12, 12, 0, 0)
    eb:SetMaxLetters(255)
    -- Eingabefeld-Fläche als eigene Texturen am Feld (Rand + dunkle Füllung, rund)
    local ebs = K.Surface(eb, 10, KP.deep, KP.strokeHi, "BACKGROUND", 1)
    eb.hint = K.Text(eb, "text", 11, KP.faint)
    eb.hint:SetPoint("LEFT", 12, 0)
    eb.hint:SetPoint("RIGHT", -12, 0)
    eb.hint:SetText(L["Antworten … (Enter sendet, Strg+Mausrad: Schrift, Alt+Mausrad: Deckkraft)"])
    eb:SetScript("OnEditFocusGained", function() ebs:SetStroke(K.Accent(0.9)) end)
    eb:SetScript("OnEditFocusLost", function()
        ebs:SetStroke(K.rgba(KP.strokeHi))
        MS.editFocusLostAt = GetTime()   -- Klick auf einen Gegenstand kann den Fokus kurz vorher nehmen
    end)
    eb:SetScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "") end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        if text and text ~= "" then MS:Send(text) end
        self:SetText("")
    end)
    f.edit = eb

    -- Größe ändern (Ecke unten rechts)
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -3, 3)
    grip:SetFrameLevel(eb:GetFrameLevel() + 2)
    local gt = grip:CreateTexture(nil, "OVERLAY")
    gt:SetAllPoints()
    gt:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    gt:SetVertexColor(K.rgba(KP.faint))
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        local oo = mopt()
        oo.width, oo.height = math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5)
        MS:AnchorBottom(true)
        MS:Refresh()
    end)
    f.grip = grip

    f:SetScript("OnShow", function() MS:Refresh() end)
    f:Hide()
    ns:RegisterMover(f, "messenger", { "BOTTOMLEFT", "BOTTOMLEFT", 430, 140 }, L["Flüstern"])
    ns:DragToMove(f, { f, head, list }, "messenger")   -- direkt am Kopf oder an der Gesprächsliste ziehen
    -- Platz immer als UNTERE linke Ecke merken: das Fenster klappt nach unten zusammen (Kopf bleibt unten stehen,
    -- Nutzer 28.11.) und wächst beim Aufklappen nach oben – auch nach /reload an derselben Stelle.
    for _, m in ipairs(ns.movers or {}) do
        if m.key == "messenger" and not m.fuiBottomSave then
            m.fuiBottomSave = true
            local orig = m.Save
            m.Save = function(mm, ...)
                orig(mm, ...)
                MS:AnchorBottom(true)
                if mm.ShowCoords then mm:ShowCoords() end
            end
        end
    end
    self.frame = f
    if mopt().collapsed then self:SetCollapsed(true) end
    return f
end

function MS:Send(text)
    local c = self.active and store().convs[self.active]
    if not c then return end
    if c.bnet and BNSendWhisper then
        -- Kennung aus einer früheren Sitzung wäre ein anderer Freund → nur über das BattleTag senden
        local id = c.tag and bnIDForTag(c.tag)
        if not id then
            ns:Print(L["Dieser Battle.net-Freund ist gerade nicht erreichbar – Antwort nicht gesendet."])
            return
        end
        c.bnet = id
        pcall(BNSendWhisper, id, text)
    elseif c.name then
        local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
        pcall(send, text, "WHISPER", nil, c.name)
    end
end

-- auto = von einer neuen Nachricht geöffnet (dann bleibt ein eingeklapptes Fenster eingeklappt)
function MS:Open(key, auto)
    local f = self:Build()
    if not auto and self.collapsed then self:SetCollapsed(false) end
    local s = store()
    key = key or self.active or s.order[1]
    self.active = key
    local c = key and s.convs[key]
    if c then c.unread = 0 end
    f:SetScale((ns.db.scale or 1) * (mopt().scale or 1))
    f:Show()
    self:Refresh()
end

-- Einklappen wie ein Akkordeon; auto = bei Kampfbeginn (klappt danach von selbst wieder auf)
function MS:SetCollapsed(on, auto)
    local f = self:Build()
    on = on and true or false
    if on == (self.collapsed or false) then
        if not on then self.autoCollapsed = false end
        return
    end
    self.collapsed = on
    self.autoCollapsed = on and auto and true or false
    if not auto then mopt().collapsed = on end
    local o = mopt()
    f.list:SetShown(not on)
    f.scroll:SetShown(not on)
    f.edit:SetShown(not on)
    f.grip:SetShown(not on)
    f.headHit:SetShown(on)
    f.head:ClearAllPoints()
    -- unten festhalten: eingeklappt sitzt der Kopf an der Unterkante, aufgeklappt wächst das Fenster nach oben
    self:AnchorBottom(not auto)
    if on then
        f.edit:ClearFocus()
        f.head:SetPoint("TOPLEFT", 6, -2)
        f.head:SetPoint("TOPRIGHT", -6, -2)
        if f.SetResizeBounds then f:SetResizeBounds(240, 40, 1100, 900) end
        f:SetHeight(44)
    else
        f.head:SetPoint("TOPLEFT", f.list, "TOPRIGHT", 4, 0)
        f.head:SetPoint("TOPRIGHT", -6, -6)
        if f.SetResizeBounds then f:SetResizeBounds(420, 240, 1100, 900) end
        f:SetHeight(o.height or 380)
        local c = self.active and store().convs[self.active]
        if c then c.unread = 0 end
    end
    f.collapseButton.icon:SetTexture(K.MEDIA .. (on and "plus" or "minus"))
    f.headLine:SetShown(not on)
    self:Refresh()
end

-- Fenster an seiner unteren linken Ecke verankern (save: auch als Platz merken)
function MS:AnchorBottom(save)
    local f = self.frame
    if not f then return end
    local l, b = f:GetLeft(), f:GetBottom()
    if not (l and b) then return end
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    if save and not InCombatLockdown() then
        ns.db.pos.messenger = { "BOTTOMLEFT", "BOTTOMLEFT", math.floor(l + 0.5), math.floor(b + 0.5) }
    end
end

function MS:Toggle()
    local f = self:Build()
    if f:IsShown() then f:Hide() else self:Open() end
end

local function displayName(c)
    local n = c.name or "?"
    if c.bnet then
        -- alte Gespräche ohne BattleTag: gespeicherter Name ist ein Sitzungs-Platzhalter → nicht anzeigen
        if not c.tag then n = L["Battle.net-Freund (alt)"] end
        -- in dieser Sitzung: Blizzards Anzeigename (Echtname bzw. BattleTag, wie in der Freundesliste)
        local id = c.tag and bnIDForTag(c.tag)
        local info = id and bnAccount(id)
        if info and info.accountName then n = info.accountName end
    else
        n = Ambiguate and Ambiguate(n, "short") or n
    end
    local cc = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
    if cc then return string.format("|cff%02x%02x%02x%s|r", cc.r * 255, cc.g * 255, cc.b * 255, n) end
    return n
end

function MS:Refresh()
    local f = self.frame
    if not (f and f:IsShown()) then return end
    local s = store()
    local fs = mopt().fontSize or 12
    -- eingeklappt: nur Kopf + Zähler aller ungelesenen
    if self.collapsed then
        local n = 0
        for _, c in pairs(s.convs) do n = n + (c.unread or 0) end
        if n > 0 then
            f.headBadge:SetLabel(string.format(L["%s neu"], n))
            f.headBadge:Show()
        else
            f.headBadge:Hide()
        end
    else
        f.headBadge:Hide()
    end
    -- Liste
    for i, key in ipairs(s.order) do
        local c = s.convs[key]
        local b = f.listButtons[i] or listButton(f.list)
        f.listButtons[i] = b
        b.key = key
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f.list, "TOPLEFT", 4, -30 - (i - 1) * 46)
        b:SetPoint("RIGHT", f.list, "RIGHT", -4, 0)
        setAvatar(b.avatar, c.class, c.bnet)
        pcall(b.name.SetFont, b.name, T.font.bold, fs, "")
        pcall(b.preview.SetFont, b.preview, T.font.text, math.max(9, fs - 2), "")
        b.name:SetText(displayName(c))
        local last = c.msgs[#c.msgs]
        b.preview:SetText(last and ((last.me and (L["Du"] .. ": ") or "") .. last.text) or "")
        local active = key == self.active
        b:Paint()
        if (c.unread or 0) > 0 and not active then
            b.badge:SetLabel(c.unread)
            b.badge:Show()
        else
            b.badge:Hide()
        end
        b:Show()
    end
    for i = #s.order + 1, #f.listButtons do f.listButtons[i]:Hide() end
    pcall(f.edit.SetFont, f.edit, T.font.text, fs, "")

    -- Gespräch
    local c = self.active and s.convs[self.active]
    for _, r in ipairs(f.bubbles) do r:Hide() end
    if not c then
        f.headName:SetText(L["Noch keine Flüsternachrichten"])
        f.headAvatar:Hide()
        return
    end
    f.headAvatar:Show()
    setAvatar(f.headAvatar, c.class, c.bnet)
    f.headName:SetText(displayName(c))
    local width = f.scroll:GetWidth()
    if not width or width < 50 then width = 360 end
    f.content:SetWidth(width)
    local maxW = math.floor(width * 0.72)
    local wr, wg, wb = whisperColor(c.bnet)
    local _, myClass = UnitClass("player")
    local y = 0
    local first = math.max(1, #c.msgs - 60)
    for i = first, #c.msgs do
        local m = c.msgs[i]
        local idx = i - first + 1
        local r = f.bubbles[idx] or bubble(f.content)
        f.bubbles[idx] = r
        pcall(r.text.SetFont, r.text, T.font.text, fs, "")
        r.text:SetWidth(maxW - 16)
        r.text:SetText(MS.DisplayText(m.text))
        -- Textmaße können im Kampf (Instanz) GEHEIM sein → dann volle Breite und Höhe aus der Zeichenzahl schätzen
        local okW, uw = pcall(r.text.GetUnboundedStringWidth or r.text.GetStringWidth, r.text)
        uw = okW and K.plainNumber(uw) or 0
        local tw = uw > 0 and math.min(maxW - 16, uw) or (maxW - 16)
        r.text:SetWidth(math.max(20, tw + 2))
        local okH, th = pcall(r.text.GetStringHeight, r.text)
        th = okH and K.plainNumber(th) or 0
        if th <= 0 then
            local chars = #(m.text or "")
            th = math.max(1, math.ceil(chars * fs * 0.5 / math.max(20, tw))) * (fs + 2)
        end
        r.box:SetSize(math.max(36, tw + 22), th + 16)
        r.text:ClearAllPoints()
        r.text:SetPoint("TOPLEFT", 11, -8)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, -y)
        r:SetSize(width, th + 32)
        r.avatar:ClearAllPoints()
        r.box:ClearAllPoints()
        r.time:ClearAllPoints()
        if m.me then
            setAvatar(r.avatar, myClass, false)
            r.avatar:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
            r.box:SetPoint("TOPRIGHT", r.avatar, "TOPLEFT", -6, 0)
            r.time:SetPoint("TOPRIGHT", r.box, "BOTTOMRIGHT", 0, -2)
            r.box.bg:SetColor(C.gold[1] * 0.28, C.gold[2] * 0.28, C.gold[3] * 0.28, bubbleAlpha())
            r.text:SetTextColor(K.rgba(KP.text))
        else
            setAvatar(r.avatar, c.class, c.bnet)
            r.avatar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
            r.box:SetPoint("TOPLEFT", r.avatar, "TOPRIGHT", 6, 0)
            r.time:SetPoint("TOPLEFT", r.box, "BOTTOMLEFT", 0, -2)
            r.box.bg:SetColor(KP.raised[1], KP.raised[2], KP.raised[3], bubbleAlpha())
            r.text:SetTextColor(wr, wg, wb)   -- Blizzards Flüsterfarbe
        end
        r.time:SetText(date("%H:%M", m.t or time()))
        r:Show()
        y = y + th + 36
    end
    f.content:SetHeight(math.max(10, y))
    C_Timer.After(0, function()
        local max = math.max(0, f.content:GetHeight() - f.scroll:GetHeight())
        f.scroll:SetVerticalScroll(max)
    end)
end

-- Ereignisse
local function onWhisper(event, text, sender, ...)
    if not ns:ModuleEnabled(MS) then return end
    if Chat.Linkify then text = Chat.Linkify(text) end
    local guid = select(10, ...)          -- arg12
    local bnetID = select(11, ...)        -- arg13
    if event == "CHAT_MSG_WHISPER" then
        MS:Add(sender, text, false, guid)
    elseif event == "CHAT_MSG_WHISPER_INFORM" then
        MS:Add(sender, text, true, guid)
    elseif event == "CHAT_MSG_BN_WHISPER" then
        MS:Add(sender, text, false, nil, bnetID)
    elseif event == "CHAT_MSG_BN_WHISPER_INFORM" then
        MS:Add(sender, text, true, nil, bnetID)
    end
end

-- Flüstern nur im Fenster (Schalter): aus dem normalen Chat filtern
local function hideFilter()
    return ns:ModuleEnabled(MS) and mopt().hideInChat and true or false
end

-- Umschalt+Klick auf Gegenstand/Zauber/Erfolg: Blizzard fügt Links nur in seine aktive Chat-Zeile ein
-- (ChatFrameUtil.InsertLink → ACTIVE_CHAT_EDIT_BOX). Hat unser Flüster-Eingabefeld den Fokus, landet der Link dort.
-- Nachgelagerter Haken (hooksecurefunc): Blizzards Code läuft unverändert vorher.
local lastInsert, lastInsertAt
local function insertIntoMessenger(text)
    if type(text) ~= "string" or text == "" or ns.isSecret(text) then return end
    local eb = MS.frame and MS.frame.edit
    if not (eb and eb:IsVisible() and (eb:HasFocus() or GetTime() - (MS.editFocusLostAt or -10) < 0.6)) then return end
    -- gleicher Aufruf über zwei Haken (neuer und alter Funktionsname) → nur einmal einfügen
    if lastInsert == text and lastInsertAt == GetTime() then return end
    lastInsert, lastInsertAt = text, GetTime()
    -- Blizzard hat schon in seine eigene, aktive Zeile eingefügt (und ihr den Fokus gegeben)? Dann nicht doppelt.
    local active = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
    if active and active ~= eb and active:IsVisible() and active:HasFocus() then return end
    eb:Insert(text)
    eb:SetFocus()
end

function MS:HookInsertLink()
    if self.insertHooked then return end
    self.insertHooked = true
    if ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" then
        hooksecurefunc(ChatFrameUtil, "InsertLink", insertIntoMessenger)
    end
    if type(_G.ChatEdit_InsertLink) == "function" and _G.ChatEdit_InsertLink ~= (ChatFrameUtil and ChatFrameUtil.InsertLink) then
        hooksecurefunc("ChatEdit_InsertLink", insertIntoMessenger)
    end
end

function MS:Init()
    self:HookInsertLink()
    if self.ev then return end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }) do
        pcall(ev.RegisterEvent, ev, e)
        addChatFilter(e, hideFilter)
    end
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function(_, event, ...)
        if event == "PLAYER_REGEN_DISABLED" then
            -- Kampfbeginn: offenes Fenster kurz einklappen (Schalter), nach dem Kampf wieder auf
            if ns:ModuleEnabled(MS) and mopt().combatCollapse and MS.frame and MS.frame:IsShown() and not MS.collapsed then
                MS:SetCollapsed(true, true)
            end
            return
        elseif event == "PLAYER_REGEN_ENABLED" then
            if MS.autoCollapsed then MS:SetCollapsed(false) end
            return
        end
        local ok, err = pcall(onWhisper, event, ...)
        if not ok and ns.global.dev then geterrorhandler()(err) end
    end)
    self.ev = ev
end

function MS:Disable() if self.frame then self.frame:Hide() end end
function MS:ApplySettings()
    local f = self.frame
    if not f then return end
    local o = mopt()
    f:SetWidth(o.width or 560)
    f:SetHeight(self.collapsed and 44 or (o.height or 380))
    f:SetScale((ns.db.scale or 1) * (o.scale or 1))
    f.bg:SetColor(KP.bg[1], KP.bg[2], KP.bg[3], bgAlpha())
    if f:IsShown() then self:Refresh() end
end
