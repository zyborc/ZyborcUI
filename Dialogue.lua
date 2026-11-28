-- ZyborcUI – Dialog-Modus: Gespräche und Quests als Geschichte im ZyborcUI-Stil (Vorbild DialogueUI/Immersion).
--
-- Ein Fenster im unteren Drittel: NPC-Kopf (3D), Name und Questtitel, Text seitenweise mit Schreibmaschinen-
-- Einblendung (FontString:SetAlphaGradient), darunter Optionen bzw. Ziele, Belohnungen und große Knöpfe.
-- Tasten: Leertaste = weiter/annehmen/abschließen, Rücktaste = Seite zurück, 1–9 = Option/Belohnung,
-- Esc = Blizzard schließt das Gespräch (wir folgen). Nur außerhalb des Kampfs fangen wir Tasten ab.
--
-- Blizzards GossipFrame/QuestFrame bleiben offen (sonst endet das Gespräch), werden aber unsichtbar und winzig
-- (Alpha 0, Maßstab 0.001) – so liegen keine unsichtbaren Klickflächen auf dem Bildschirm.

local _, ns = ...
local T = ns.Theme
local C = T.color
local W = ns.W
local L = ns.L
local rgba = ns.rgba
local isSecret = ns.isSecret
local K = ns.CK          -- runde Flächen wie Einstellungen/Chat (ConfigKit.lua)

local D = ns:RegisterModule("Dialogue", {}, "dialogue")

local function opt() return ns.db.dialogue end
local function plain(v) return type(v) == "string" and not isSecret(v) end

---------------------------------------------------------------------------
-- Blizzard-Fenster unsichtbar halten (solange unser Dialog läuft)
---------------------------------------------------------------------------

local shrunk = {}
local function shrinkBlizzard(frame)
    if not frame or shrunk[frame] then return end
    shrunk[frame] = { alpha = frame:GetAlpha(), scale = frame:GetScale() }
    frame:SetAlpha(0)
    frame:SetScale(0.001)
end

local function restoreBlizzard(frame)
    local s = frame and shrunk[frame]
    if not s then return end
    shrunk[frame] = nil
    frame:SetScale(s.scale or 1)
    frame:SetAlpha(s.alpha or 1)
end

local function restoreAll()
    for frame in pairs(shrunk) do restoreBlizzard(frame) end
end

---------------------------------------------------------------------------
-- Text in Seiten teilen (Absätze, lange Absätze an Satzenden)
---------------------------------------------------------------------------

local function paginate(text, maxChars)
    local pages = {}
    if not plain(text) or text == "" then return pages end
    text = text:gsub("\r", "")
    for para in (text .. "\n\n"):gmatch("(.-)\n%s*\n") do
        para = para:gsub("\n", " "):gsub("^%s+", ""):gsub("%s+$", "")
        if para ~= "" then
            if #para <= maxChars then
                pages[#pages + 1] = para
            else
                -- an Satzenden teilen (. ! ? – nur ASCII, damit Umlaute/UTF-8 heil bleiben)
                local cur = ""
                for sentence in para:gmatch("[^%.!%?]+[%.!%?]*[\"']?%s*") do
                    sentence = sentence:gsub("%s+$", "")
                    if sentence ~= "" then
                        if cur ~= "" and #cur + #sentence + 1 > maxChars then
                            pages[#pages + 1] = cur
                            cur = sentence
                        else
                            cur = (cur == "") and sentence or (cur .. " " .. sentence)
                        end
                    end
                end
                if cur ~= "" then pages[#pages + 1] = cur end
            end
        end
    end
    return pages
end

---------------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------------

local HOLD_DELAY, HOLD_TIME = 0.25, 0.9   -- Leertaste halten: Verzögerung, Ladedauer (s)

local function bigButton(parent, label, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(150, 30)
    b.panel = K.Panel(b, primary and { C.gold[1], C.gold[2], C.gold[3], 0.16 } or C.bgLight, primary and C.goldDim or C.border, 8)
    if primary then
        ns.AccentPaint(b.panel.bg, "SetColorTexture", 0.16)
        ns.AccentPaint(b.panel.stroke, "SetColor", C.goldDim[4])
    end
    b.text = W.Text(b, "bold", 13, nil, primary and C.gold or C.text)
    b.text:SetPoint("CENTER", 8, 0)
    b.key = W.Text(b, "monoBold", 9, nil, C.textDim)
    b.key:SetPoint("LEFT", 8, 0)
    b.primary = primary
    -- Ladebalken für "Leertaste halten": schmale Linie unten im Knopf, füllt sich von links
    b.charge = b:CreateTexture(nil, "ARTWORK")
    b.charge:SetPoint("BOTTOMLEFT", 8, 3)
    b.charge:SetHeight(2)
    b.charge:SetWidth(1)
    ns.AccentPaint(b.charge, "SetColorTexture", 0.9)
    b.charge:Hide()
    b:SetScript("OnEnter", function(self) self.panel:SetBorderColor(rgba(C.gold)) end)
    b:SetScript("OnLeave", function(self) self.panel:SetBorderColor(rgba(self.primary and C.goldDim or C.border)) end)
    function b:Set(text, key)
        self.text:SetText(text)
        self.key:SetText(key or "")
        self:SetWidth(math.max(120, self.text:GetStringWidth() + (key and 60 or 36)))
    end
    return b
end

local function optionRow(parent, i)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(24)
    r.hl = K.Round(r, 6, nil, "BACKGROUND", 1, { -4, 0 })
    r.hl:Hide()
    r.num = W.Text(r, "monoBold", 11, nil, C.gold)
    r.num:SetPoint("LEFT", 6, 0)
    r.num:SetText(i)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", 24, 0)
    r.label = W.Text(r, "text", 13, nil, C.text)
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
    r.label:SetPoint("RIGHT", -6, 0)
    r.label:SetJustifyH("LEFT")
    r:SetScript("OnEnter", function(self) self.hl:SetColor(K.Accent(0.12)); self.hl:Show() end)
    r:SetScript("OnLeave", function(self) self.hl:Hide() end)
    return r
end

local function rewardButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(176, 40)
    b.panel = K.Panel(b, C.bgLight, C.border, 8)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(30, 30)
    b.icon:SetPoint("LEFT", 6, 0)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.count = W.Text(b, "monoBold", 10, "OUTLINE", C.text)
    b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 1, 0)
    b.name = W.Text(b, "bold", 11, nil, C.text)
    b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 4)
    b.name:SetPoint("RIGHT", -4, 0)
    b.name:SetJustifyH("LEFT")
    b.sub = W.Text(b, "mono", 9, nil, C.textDim)
    b.sub:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -2)
    b.coin = b:CreateTexture(nil, "OVERLAY")
    b.coin:SetSize(12, 12)
    b.coin:SetPoint("TOPRIGHT", -3, -3)
    b.coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    b.coin:Hide()
    b:SetScript("OnEnter", function(self)
        self.panel:SetBorderColor(rgba(C.gold))
        if self.kind and self.index then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            pcall(GameTooltip.SetQuestItem, GameTooltip, self.kind, self.index)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self.panel:SetBorderColor(rgba(self.selected and C.gold or (self.qr and { self.qr, self.qg, self.qb, 0.9 } or C.border)))
        GameTooltip:Hide()
    end)
    return b
end

function D:Build()
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", "ZyborcUI_Dialogue", UIParent)
    f:SetFrameStrata("HIGH")
    f:SetSize(640, 260)
    f:EnableMouse(true)
    f:Hide()
    K.Shadow(f, 14, 26, 0.5, -6)
    f.panel = K.Panel(f, { C.bg[1], C.bg[2], C.bg[3], 0.95 }, C.borderHi, 14)

    -- NPC-Kopf
    f.portraitBg = CreateFrame("Frame", nil, f)
    f.portraitBg:SetSize(96, 96)
    f.portraitBg:SetPoint("TOPLEFT", 14, -16)
    K.Panel(f.portraitBg, { 0, 0, 0, 0.5 }, C.border, 10)
    f.model = CreateFrame("PlayerModel", nil, f.portraitBg)
    f.model:SetPoint("TOPLEFT", 1, -1)
    f.model:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon = f.portraitBg:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("CENTER")
    f.icon:SetSize(48, 48)

    -- Kopfzeile
    f.npc = W.Text(f, "bold", 12, nil, C.gold)
    f.npc:SetPoint("TOPLEFT", f.portraitBg, "TOPRIGHT", 14, 0)
    f.title = W.Text(f, "bold", 16, nil, C.text)
    f.title:SetPoint("TOPLEFT", f.npc, "BOTTOMLEFT", 0, -3)
    f.title:SetPoint("RIGHT", -40, 0)
    f.title:SetJustifyH("LEFT")
    f.close = K.IconButton(f, "close", 28, 14)
    f.close:SetPoint("TOPRIGHT", -8, -8)
    f.close:SetScript("OnClick", function() D:CloseInteraction() end)

    -- Text
    f.body = W.Text(f, "text", 14, nil, C.text)
    f.body:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -10)
    f.body:SetPoint("RIGHT", -24, 0)
    f.body:SetJustifyH("LEFT")
    f.body:SetJustifyV("TOP")
    f.body:SetWordWrap(true)
    f.body:SetSpacing(3)

    -- Seiten-Punkte
    f.dots = {}
    for i = 1, 12 do
        local d = f:CreateTexture(nil, "ARTWORK")
        d:SetTexture(K.MEDIA .. "circle16")
        d:SetSize(6, 6)
        f.dots[i] = d
    end

    -- Bereich für Optionen / Ziele / Belohnungen (wächst nach unten)
    f.extra = CreateFrame("Frame", nil, f)
    f.extra:SetPoint("TOPLEFT", f.portraitBg, "BOTTOMLEFT", 0, -12)
    f.extra:SetPoint("RIGHT", -18, 0)
    f.extra:SetHeight(10)
    f.rows, f.rewards = {}, {}
    f.extraTitle = W.Text(f.extra, "monoBold", 10, nil, C.gold)
    f.extraText = W.Text(f.extra, "text", 12, nil, C.text)
    f.extraText:SetJustifyH("LEFT")
    f.extraText:SetWordWrap(true)
    f.money = W.Text(f.extra, "mono", 11, nil, C.text)

    -- Knöpfe
    f.primary = bigButton(f, "", true)
    f.primary:SetPoint("BOTTOMRIGHT", -14, 12)
    f.secondary = bigButton(f, "", false)
    f.secondary:SetPoint("RIGHT", f.primary, "LEFT", -8, 0)
    f.back = bigButton(f, "", false)
    f.back:SetPoint("BOTTOMLEFT", 14, 12)

    -- Klick in den Text: Einblendung sofort fertig bzw. weiter
    f.textClick = CreateFrame("Button", nil, f)
    f.textClick:SetPoint("TOPLEFT", f.body, "TOPLEFT")
    f.textClick:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT")
    f.textClick:SetScript("OnClick", function() D:Advance() end)

    -- Schreibmaschine
    f:SetScript("OnUpdate", function(_, elapsed) D:OnUpdate(elapsed) end)

    -- Tasten (nur außerhalb des Kampfs; andere Tasten gehen normal weiter ans Spiel)
    f:SetScript("OnKeyDown", function(self, key) D:OnKey(key) end)
    f:SetScript("OnKeyUp", function(_, key)
        if key ~= "SPACE" or not D.holding then return end
        local h = D.holding
        D:StopHold()
        -- kurz getippt (nicht aufgeladen) = weiter wie bisher
        if not h.fired and GetTime() - h.t < HOLD_DELAY + HOLD_TIME and not InCombatLockdown() then D:Advance() end
    end)

    ns:RegisterMover(f, "dialogue", { "RIGHT", "RIGHT", -110, 30 }, L["Dialog"])
    self.frame = f
    return f
end

---------------------------------------------------------------------------
-- Darstellung
---------------------------------------------------------------------------

function D:SetPortrait()
    local f = self.frame
    local o = opt()
    f.portraitBg:SetShown(o.portrait)
    f.model:Hide()
    f.icon:Hide()
    if not o.portrait then return end
    local okE, exists = pcall(UnitExists, "npc")
    if okE and exists == true then
        f.model:ClearModel()
        f.model:Show()
        pcall(f.model.SetUnit, f.model, "npc")
        pcall(f.model.SetPortraitZoom, f.model, 0.85)
        pcall(f.model.SetCamDistanceScale, f.model, 1)
    else
        f.icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        f.icon:Show()
    end
end

function D:Layout()
    local f = self.frame
    local o = opt()
    local side = o.layout ~= "bottom"
    f:SetWidth(side and (o.sideWidth or 600) or (o.width or 760))
    f:SetScale((ns.db.scale or 1) * (o.scale or 1))
    local fs = o.fontSize or 16
    self.fs = fs
    pcall(f.body.SetFont, f.body, T.font.text, fs, "")
    pcall(f.npc.SetFont, f.npc, T.font.bold, fs - 2, "")
    pcall(f.title.SetFont, f.title, T.font.bold, fs + 4, "")
    pcall(f.extraTitle.SetFont, f.extraTitle, T.font.monoBold, fs - 4, "")
    pcall(f.extraText.SetFont, f.extraText, T.font.text, fs - 1, "")
    pcall(f.money.SetFont, f.money, T.font.mono, fs - 2, "")
    local p = side and math.floor(52 * fs / 16 + 0.5) or math.floor(96 * fs / 14 + 0.5)
    f.portraitBg:SetSize(p, p)
    f.portraitBg:ClearAllPoints()
    f.portraitBg:SetPoint("TOPLEFT", side and 20 or 14, side and -20 or -16)
    for _, b in ipairs({ f.primary, f.secondary, f.back }) do
        pcall(b.text.SetFont, b.text, T.font.bold, fs - 1, "")
        pcall(b.key.SetFont, b.key, T.font.monoBold, fs - 5, "")
        b:SetHeight(fs + 18)
    end
    local left = o.portrait and (p + 28) or 18
    f.npc:ClearAllPoints()
    if o.portrait then
        f.npc:SetPoint("TOPLEFT", f.portraitBg, "TOPRIGHT", 14, 0)
    else
        f.npc:SetPoint("TOPLEFT", 18, -16)
    end
    -- Titelzeile neben dem kleinen Porträt mittig (side)
    if side and o.portrait then
        f.npc:ClearAllPoints()
        f.npc:SetPoint("TOPLEFT", f.portraitBg, "TOPRIGHT", 12, -2)
    end
    f.extra:ClearAllPoints()
    f.extra:SetPoint("TOPLEFT", f.body, "BOTTOMLEFT", 0, -16)
    f.extra:SetPoint("RIGHT", -18, 0)
    -- Platz je Aufbau
    f:ClearAllPoints()
    local pos = ns.db.pos and ns.db.pos.dialogue
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    elseif side then
        f:SetPoint("RIGHT", UIParent, "RIGHT", -110, 30)
    else
        f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 400)
    end
end

-- Text unter den Kopf hängen: "side" = Porträt klein neben dem Titel, Text darunter über die volle Breite
function D:AnchorBody()
    local f = self.frame
    local o = opt()
    f.body:ClearAllPoints()
    if o.layout ~= "bottom" and o.portrait then
        f.body:SetPoint("TOPLEFT", f.portraitBg, "BOTTOMLEFT", 0, -14)
    elseif f.title:IsShown() then
        f.body:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -10)
    else
        f.body:SetPoint("TOPLEFT", f.npc, "BOTTOMLEFT", 0, -10)
    end
    f.body:SetPoint("RIGHT", -22, 0)
end

-- Seite zeigen; typing = Schreibmaschinen-Einblendung
function D:ShowPage(i)
    local f = self.frame
    local pages = self.pages or {}
    self.page = math.max(1, math.min(i, math.max(1, #pages)))
    local text = pages[self.page] or ""
    f.body:SetText(text)
    f.body:SetAlphaGradient(0, 30)
    self.typePos = 0
    self.typing = opt().typewriter and #text > 0
    if not self.typing then f.body:SetAlphaGradient(#text + 40, 1) end
    -- Punkte
    local n = #pages
    for k, d in ipairs(f.dots) do
        if k <= n and n > 1 then
            d:ClearAllPoints()
            d:SetPoint("TOPRIGHT", f, "TOPRIGHT", -40 - (n - k) * 10, -14)
            d:SetVertexColor(rgba(k == self.page and C.gold or C.borderHi))
            d:Show()
        else
            d:Hide()
        end
    end
    self:UpdateExtra()
    self:UpdateButtons()
end

function D:IsLastPage()
    return (self.page or 1) >= #(self.pages or {})
end

-- Leertaste halten = aufladen → automatisch bis zum Ende (Nutzerwunsch 26.11.): kurz tippen = weiter wie bisher,
-- gedrückt halten füllt den Hauptknopf; voll → alle Seiten überspringen und annehmen/abschließen/weiter.
-- Weiter halten lädt erneut auf (Kette über mehrere Fenster), Belohnungswahl stoppt die Kette.
function D:StopHold()
    self.holding = nil
    local f = self.frame
    if f and f.primary then f.primary.charge:Hide() end
end

function D:UpdateHold()
    local h = self.holding
    if not h then return end
    local f = self.frame
    -- Taste losgelassen, während das Fenster zu war (dann kommt kein OnKeyUp) → Ende
    local down = IsKeyDown and IsKeyDown("SPACE")
    if InCombatLockdown() or not f or (down == false) or (down == nil and not f:IsShown()) then self:StopHold() return end
    if not f:IsShown() then return end   -- zwischen zwei Fenstern weiter gedrückt: Kette läuft weiter
    local now = GetTime()
    if h.fired then
        f.primary.charge:Hide()
        if now - h.t > HOLD_DELAY + HOLD_TIME + 0.6 then h.t, h.fired = now, false end
        return
    end
    local frac = (now - h.t - HOLD_DELAY) / HOLD_TIME
    if frac <= 0 then return end
    local b = f.primary
    if not b:IsShown() then return end
    if frac >= 1 then
        h.fired = true
        b.charge:Hide()
        self:AutoComplete()
        return
    end
    b.charge:SetWidth(math.max(1, (b:GetWidth() - 16) * frac))
    b.charge:Show()
end

function D:AutoComplete()
    self:FinishTyping()
    if not self:IsLastPage() then self:ShowPage(#self.pages) end
    if self.mode == "complete" and #(self.choices or {}) > 1 and not self.choice then
        self:StopHold()   -- Belohnung muss man selbst wählen
        return
    end
    self:Primary()
end

function D:OnUpdate(elapsed)
    if self.holding then self:UpdateHold() end
    if not self.typing then return end
    local f = self.frame
    local text = f.body:GetText() or ""
    self.typePos = self.typePos + elapsed * (opt().typeSpeed or 60)
    if self.typePos >= #text then
        self.typing = false
        f.body:SetAlphaGradient(#text + 40, 1)
        return
    end
    f.body:SetAlphaGradient(math.floor(self.typePos), 24)
end

function D:FinishTyping()
    if not self.typing then return false end
    self.typing = false
    local text = self.frame.body:GetText() or ""
    self.frame.body:SetAlphaGradient(#text + 40, 1)
    return true
end

-- Höhe an den Inhalt anpassen
function D:Resize()
    local f = self.frame
    local textH = f.body:GetStringHeight() or 40
    local fs = self.fs or 16
    local o = opt()
    local headH = 16 + (fs - 2) + 3 + (fs + 6) + 10
    local h
    if o.layout ~= "bottom" and o.portrait then
        h = 20 + f.portraitBg:GetHeight() + 14 + textH + 16 + (f.extra.h or 0) + fs + 48
    else
        h = math.max(o.portrait and (f.portraitBg:GetHeight() + 34) or 90, headH + textH) + 14 + (f.extra.h or 0) + fs + 44
    end
    -- Mindesthöhe (Seite rechts wie DialogueUI: feste große Seite, Knöpfe unten); oben begrenzt auf den Bildschirm
    if o.layout ~= "bottom" then h = math.max(h, o.minHeight or 560) end
    local maxH = UIParent and (UIParent:GetHeight() / math.max(0.1, f:GetScale()) - 80) or 900
    f:SetHeight(math.min(h, maxH))
end

---------------------------------------------------------------------------
-- Inhalte je Modus: gossip, greeting, detail, progress, complete
---------------------------------------------------------------------------

local function difficultyColor(level)
    -- Classic-Regeln wie an den Plaketten (Blizzards Funktion nutzt in Forever andere Abstände)
    local c = W.LevelColor(level)
    return c and { c.r, c.g, c.b, 1 } or C.text
end

local AVAILABLE_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local ACTIVE_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"
local INCOMPLETE_ICON = "Interface\\GossipFrame\\IncompleteQuestIcon"

-- Optionen als Liste { text, icon, color, fn }
function D:GossipOptions()
    local list = {}
    if C_GossipInfo then
        for _, q in ipairs(C_GossipInfo.GetActiveQuests and C_GossipInfo.GetActiveQuests() or {}) do
            list[#list + 1] = { text = q.title, icon = q.isComplete and ACTIVE_ICON or INCOMPLETE_ICON,
                color = q.isComplete and C.gold or C.textDim, level = q.questLevel,
                fn = function() C_GossipInfo.SelectActiveQuest(q.questID) end }
        end
        for _, q in ipairs(C_GossipInfo.GetAvailableQuests and C_GossipInfo.GetAvailableQuests() or {}) do
            list[#list + 1] = { text = q.title, icon = AVAILABLE_ICON, color = q.isTrivial and C.textDim or C.gold,
                level = q.questLevel, fn = function() C_GossipInfo.SelectAvailableQuest(q.questID) end }
        end
        local opts = C_GossipInfo.GetOptions and C_GossipInfo.GetOptions() or {}
        table.sort(opts, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
        for _, o in ipairs(opts) do
            list[#list + 1] = { text = o.name, icon = o.icon, color = C.text,
                fn = function()
                    if o.gossipOptionID then C_GossipInfo.SelectOption(o.gossipOptionID)
                    elseif o.orderIndex then C_GossipInfo.SelectOptionByIndex(o.orderIndex) end
                end }
        end
    end
    return list
end

function D:GreetingOptions()
    local list = {}
    for i = 1, (GetNumActiveQuests and GetNumActiveQuests() or 0) do
        local title, complete = GetActiveTitle(i)
        list[#list + 1] = { text = title, icon = complete and ACTIVE_ICON or INCOMPLETE_ICON,
            color = complete and C.gold or C.textDim, level = GetActiveLevel and GetActiveLevel(i),
            fn = function() SelectActiveQuest(i) end }
    end
    for i = 1, (GetNumAvailableQuests and GetNumAvailableQuests() or 0) do
        list[#list + 1] = { text = GetAvailableTitle(i), icon = AVAILABLE_ICON, color = C.gold,
            level = GetAvailableLevel and GetAvailableLevel(i), fn = function() SelectAvailableQuest(i) end }
    end
    return list
end

-- Belohnungen { kind, index, name, texture, count, quality, value }
local function questItems(kind, n)
    local list = {}
    for i = 1, n do
        local name, texture, count, quality = GetQuestItemInfo(kind, i)
        local link = GetQuestItemLink and GetQuestItemLink(kind, i)
        local value = 0
        if link and C_Item and C_Item.GetItemInfo then
            local price = select(11, C_Item.GetItemInfo(link))
            if type(price) == "number" then value = price * math.max(1, count or 1) end
        end
        list[#list + 1] = { kind = kind, index = i, name = name, texture = texture, count = count, quality = quality,
            value = value, link = link }
    end
    return list
end

local function coins(copper)
    if not copper or copper <= 0 then return nil end
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    return string.format("%.2fg", copper / 10000)
end

function D:UpdateExtra()
    local f = self.frame
    local e = f.extra
    for _, r in ipairs(f.rows) do r:Hide() end
    for _, b in ipairs(f.rewards) do b:Hide() end
    for _, k in ipairs({ "reqTitle", "choiceTitle", "fixedTitle" }) do if e[k] then e[k]:Hide() end end
    f.extraTitle:Hide()
    f.extraText:Hide()
    f.money:Hide()
    local y = 0
    local last = self:IsLastPage()
    local mode = self.mode

    if (mode == "gossip" or mode == "greeting") and last then
        for i, o in ipairs(self.options or {}) do
            if i > 12 then break end
            local r = f.rows[i] or optionRow(e, i)
            f.rows[i] = r
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            r:SetPoint("RIGHT", 0, 0)
            local fsz = self.fs or 16
            pcall(r.label.SetFont, r.label, T.font.text, fsz - 1, "")
            pcall(r.num.SetFont, r.num, T.font.monoBold, fsz - 3, "")
            r:SetHeight(fsz + 12)
            r.icon:SetSize(fsz + 2, fsz + 2)
            r.num:SetText(i <= 9 and i or "")
            if o.icon then r.icon:SetTexture(o.icon); r.icon:Show() else r.icon:Hide() end
            local lvl = (opt().questLevels and type(o.level) == "number" and o.level > 0) and ("|cff8f9bb3[" .. o.level .. "]|r ") or ""
            r.label:SetText(lvl .. (o.text or ""))
            r.label:SetTextColor(rgba(o.color or C.text))
            r:SetScript("OnClick", function() pcall(o.fn) end)
            r:Show()
            y = y + (self.fs or 16) + 14
        end
    elseif (mode == "detail" or mode == "progress" or mode == "complete") and last then
        -- Ziele (Annehmen-Seite)
        if mode == "detail" and plain(self.objectives) and self.objectives ~= "" then
            f.extraTitle:SetText(L["ZIELE"])
            f.extraTitle:ClearAllPoints()
            f.extraTitle:SetPoint("TOPLEFT", 0, -y)
            f.extraTitle:Show()
            y = y + 14
            f.extraText:SetText(self.objectives)
            f.extraText:ClearAllPoints()
            f.extraText:SetPoint("TOPLEFT", 0, -y)
            f.extraText:SetPoint("RIGHT", 0, 0)
            f.extraText:Show()
            y = y + (f.extraText:GetStringHeight() or 14) + 10
        end
        -- benötigte Gegenstände (Fortschritt)
        local items = self.required or {}
        local rewards = self.choices or {}
        local fixed = self.fixedRewards or {}
        local function placeItems(list, title, selectable)
            if #list == 0 then return end
            local t = (title == "req") and L["BENÖTIGT"] or (title == "choice" and (#list > 1 and L["WÄHLE EINE BELOHNUNG"] or L["BELOHNUNG"]) or L["DU ERHÄLTST"])
            local fs = e[title .. "Title"] or W.Text(e, "monoBold", 10, nil, C.gold)
            e[title .. "Title"] = fs
            pcall(fs.SetFont, fs, T.font.monoBold, (self.fs or 16) - 4, "")
            fs:SetText(t)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", 0, -y)
            fs:Show()
            y = y + 14
            -- wertvollste Wahl markieren
            local best, bestV = nil, 0
            if selectable and opt().markValue then
                for _, it in ipairs(list) do if (it.value or 0) > bestV then best, bestV = it, it.value end end
            end
            local col = 0
            for _, it in ipairs(list) do
                local idx = #f.rewards + 1
                for k, b in ipairs(f.rewards) do if not b:IsShown() then idx = k break end end
                local b = f.rewards[idx] or rewardButton(e)
                f.rewards[idx] = b
                local fsz = self.fs or 16
                local inset = (opt().layout ~= "bottom" or not opt().portrait) and 40 or 150
                local perRow = opt().layout ~= "bottom" and 2 or 3
                local bw = math.floor(((f:GetWidth() or 760) - inset) / perRow) - 6
                b:SetSize(bw, fsz + 30)
                b.icon:SetSize(fsz + 22, fsz + 22)
                pcall(b.name.SetFont, b.name, T.font.bold, fsz - 3, "")
                pcall(b.sub.SetFont, b.sub, T.font.mono, fsz - 5, "")
                b.kind, b.index = it.kind, it.index
                b.icon:SetTexture(it.texture)
                b.count:SetText((it.count or 1) > 1 and it.count or "")
                b.name:SetText(it.name or "")
                local qr, qg, qb
                if type(it.quality) == "number" and it.quality >= 1 and ns.Skins and ns.Skins.kit then
                    qr, qg, qb = ns.Skins.kit.qualityColor(it.quality)
                end
                b.qr, b.qg, b.qb = qr, qg, qb
                if qr then b.name:SetTextColor(qr, qg, qb) else b.name:SetTextColor(rgba(C.text)) end
                if title == "req" then
                    local have = it.link and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(it.link) or 0
                    local ok = have >= (it.count or 1)
                    b.sub:SetText(string.format("%s%d / %d|r", ok and "|cff60d080" or "|cffe06060", have, it.count or 1))
                else
                    b.sub:SetText(selectable and (#list > 1 and (L["Taste"] .. " " .. it.index) or "") or "")
                end
                b.coin:SetShown(best == it)
                b.selected = selectable and self.choice == it.index
                b.panel:SetBorderColor(rgba(b.selected and C.gold or (qr and { qr, qg, qb, 0.9 } or C.border)))
                b:SetScript("OnClick", function()
                    if selectable then
                        self.choice = it.index
                        self:UpdateExtra()
                        self:UpdateButtons()
                    end
                end)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", col * (b:GetWidth() + 6), -y)
                b:Show()
                col = col + 1
                if col >= perRow then col = 0; y = y + b:GetHeight() + 4 end
            end
            if col > 0 then y = y + (self.fs or 16) + 34 end
            y = y + 4
        end
        if mode == "progress" then placeItems(items, "req", false) end
        if mode ~= "progress" then
            placeItems(rewards, "choice", mode == "complete" or #rewards > 1)
            placeItems(fixed, "fixed", false)
        end
        local extras = {}
        if coins(self.money) then extras[#extras + 1] = coins(self.money) end
        if type(self.xp) == "number" and self.xp > 0 then extras[#extras + 1] = string.format(L["%s EP"], BreakUpLargeNumbers and BreakUpLargeNumbers(self.xp) or self.xp) end
        if #extras > 0 then
            f.money:SetText(table.concat(extras, "    "))
            f.money:ClearAllPoints()
            f.money:SetPoint("TOPLEFT", 0, -y)
            f.money:Show()
            y = y + 18
        end
    end
    e.h = y
    e:SetHeight(math.max(1, y))
    self:Resize()
end

function D:UpdateButtons()
    local f = self.frame
    local last = self:IsLastPage()
    local keys = opt().keys and not InCombatLockdown()
    local sp = keys and L["Leertaste"] or nil
    f.back:SetShown((self.page or 1) > 1)
    f.back:Set(L["Zurück"])
    f.back:SetScript("OnClick", function() D:ShowPage(self.page - 1) end)
    f.secondary:Hide()
    local mode = self.mode
    if not last then
        f.primary:Set(L["Weiter"], sp)
        f.primary:SetScript("OnClick", function() D:Advance() end)
        f.primary:Show()
        f.secondary:Set(L["Überspringen"], keys and "Tab" or nil)
        f.secondary:SetScript("OnClick", function() D:ShowPage(#self.pages) end)
        f.secondary:Show()
        return
    end
    if mode == "gossip" or mode == "greeting" then
        f.primary:Set(L["Auf Wiedersehen"], keys and "Esc" or nil)
        f.primary:SetScript("OnClick", function() D:CloseInteraction() end)
        f.primary:Show()
    elseif mode == "detail" then
        if self.autoAccept then
            f.primary:Set(L["Verstanden"], sp)
            f.primary:SetScript("OnClick", function() D:Primary() end)
        else
            f.primary:Set(L["Annehmen"], sp)
            f.primary:SetScript("OnClick", function() D:Primary() end)
            f.secondary:Set(L["Ablehnen"], keys and "Esc" or nil)
            f.secondary:SetScript("OnClick", function() if DeclineQuest then DeclineQuest() end end)
            f.secondary:Show()
        end
        f.primary:Show()
    elseif mode == "progress" then
        f.primary:Set(L["Weiter"], sp)
        f.primary:SetScript("OnClick", function() D:Primary() end)
        f.primary:SetShown(self.completable)
        f.secondary:Set(L["Auf Wiedersehen"], keys and "Esc" or nil)
        f.secondary:SetScript("OnClick", function() D:CloseInteraction() end)
        f.secondary:Show()
    elseif mode == "complete" then
        local needChoice = #(self.choices or {}) > 1 and not self.choice
        f.primary:Set(needChoice and L["Belohnung wählen"] or L["Abschließen"], sp)
        f.primary:SetScript("OnClick", function() D:Primary() end)
        f.primary:Show()
        f.primary:SetAlpha(needChoice and 0.5 or 1)
        return
    end
    f.primary:SetAlpha(1)
end

---------------------------------------------------------------------------
-- Aktionen
---------------------------------------------------------------------------

function D:Advance()
    if self:FinishTyping() then return end
    if not self:IsLastPage() then
        self:ShowPage(self.page + 1)
    else
        self:Primary()
    end
end

function D:Primary()
    local mode = self.mode
    if mode == "detail" then
        if self.autoAccept then
            if AcknowledgeAutoAcceptQuest then pcall(AcknowledgeAutoAcceptQuest) end
            if CloseQuest then CloseQuest() end
        elseif AcceptQuest then
            AcceptQuest()
        end
    elseif mode == "progress" then
        if self.completable and CompleteQuest then CompleteQuest() end
    elseif mode == "complete" then
        local n = #(self.choices or {})
        if n > 1 and not self.choice then return end
        if GetQuestReward then GetQuestReward(n > 0 and (self.choice or 1) or 0) end
    elseif mode == "gossip" or mode == "greeting" then
        -- Leertaste bei genau einer Option: diese wählen
        if #(self.options or {}) == 1 then pcall(self.options[1].fn) end
    end
end

function D:Choose(n)
    local mode = self.mode
    if (mode == "gossip" or mode == "greeting") and self.options and self.options[n] then
        pcall(self.options[n].fn)
    elseif mode == "complete" and self.choices and self.choices[n] then
        self.choice = n
        self:UpdateExtra()
        self:UpdateButtons()
    end
end

function D:CloseInteraction()
    if self.mode == "gossip" and C_GossipInfo and C_GossipInfo.CloseGossip then
        C_GossipInfo.CloseGossip()
    elseif CloseQuest then
        CloseQuest()
    end
    self:Hide()
end

function D:OnKey(key)
    local f = self.frame
    if InCombatLockdown() or not opt().keys then
        return
    end
    local handled = true
    if key == "SPACE" then
        if not self.holding then self.holding = { t = GetTime() } end   -- Auswertung beim Loslassen / im OnUpdate
    elseif key == "TAB" and not self:IsLastPage() then
        self:FinishTyping()
        self:ShowPage(#self.pages)   -- Überspringen (Nutzerwunsch 26.11.)
    elseif key == "BACKSPACE" and (self.page or 1) > 1 then
        self:ShowPage(self.page - 1)
    elseif key:match("^%d$") and key ~= "0" then
        if self:IsLastPage() then self:Choose(tonumber(key)) else handled = false end
    else
        handled = false   -- z. B. Esc: Blizzard schließt das Gespräch, wir folgen über das Ereignis
    end
    pcall(f.SetPropagateKeyboardInput, f, not handled)
end

---------------------------------------------------------------------------
-- Anzeigen
---------------------------------------------------------------------------

local MAX_CHARS = 300

-- Fokus-Ansicht: übrige Oberfläche ausblenden (unser Fenster und Tooltips bleiben), Kamera seitlich versetzen,
-- damit NPC und Figur links neben dem Dialog stehen. Alles wird beim Beenden bzw. bei Kampfbeginn zurückgesetzt.
local savedCVars
local function setCVar(name, value)
    if not (C_CVar and C_CVar.GetCVar) then return end
    local cur = C_CVar.GetCVar(name)
    if cur == nil then return end
    savedCVars = savedCVars or {}
    if savedCVars[name] == nil then savedCVars[name] = cur end
    -- auch dauerhaft merken: CVars werden gespeichert – wer mitten im Dialog ausloggt, bekäme sie sonst nie zurück
    ns.global.dialogCVars = ns.global.dialogCVars or {}
    if ns.global.dialogCVars[name] == nil then ns.global.dialogCVars[name] = cur end
    pcall(C_CVar.SetCVar, name, value)
end

local function restoreCVars()
    local list = savedCVars or ns.global.dialogCVars
    if list then
        for name, v in pairs(list) do pcall(C_CVar.SetCVar, name, v) end
    end
    savedCVars = nil
    ns.global.dialogCVars = nil
end
D.RestoreCVars = restoreCVars

-- Blizzards Warnung "experimentelle Kamera-Einstellung" abschalten: Ereignis bei ALLEN Empfängern abmelden
-- (nur UIParent reichte nicht – gemessen 26.11.: Warnung kam beim ersten Mal nach dem Login trotzdem)
local function silenceCVarWarning()
    local ev = "EXPERIMENTAL_CVAR_CONFIRMATION_NEEDED"
    if GetFramesRegisteredForEvent then
        local ok, frames = pcall(function() return { GetFramesRegisteredForEvent(ev) } end)
        if ok then
            for _, fr in ipairs(frames) do pcall(fr.UnregisterEvent, fr, ev) end
        end
    end
    if UIParent then pcall(UIParent.UnregisterEvent, UIParent, ev) end
end
D.SilenceCVarWarning = silenceCVarWarning

-- Oberfläche weich aus-/einblenden (eigener kleiner Animator; Blizzards UIFrameFade auf UIParent vermeiden)
local fader = CreateFrame("Frame")
fader:Hide()
fader:SetScript("OnUpdate", function(self, elapsed)
    local f = D.fade
    if not f or not UIParent then self:Hide() return end
    f.t = math.min(1, f.t + elapsed / 0.3)
    pcall(UIParent.SetAlpha, UIParent, f.from + (f.to - f.from) * f.t)
    if f.t >= 1 then D.fade = nil; self:Hide() end
end)
function D:FadeUI(to)
    if not UIParent then return end
    self.fade = { from = UIParent:GetAlpha(), to = to, t = 0 }
    fader:Show()
end

function D:EnterFocus()
    local o = opt()
    if InCombatLockdown() or self.focused then return end
    self.focused = true
    if o.hideUI and UIParent then
        self.uiAlpha = UIParent:GetAlpha()
        pcall(self.frame.SetIgnoreParentAlpha, self.frame, true)
        if GameTooltip then pcall(GameTooltip.SetIgnoreParentAlpha, GameTooltip, true) end
        self:FadeUI(0)
    end
    local shoulder = o.shoulder and o.layout ~= "bottom"
    if shoulder or o.focusNpc then silenceCVarWarning() end
    if shoulder then
        setCVar("CameraKeepCharacterCentered", "0")
        setCVar("test_cameraOverShoulder", tostring(o.shoulderOffset or 1.2))
    end
    -- Kamera dreht sich von selbst zum Gesprächspartner (Action-Kamera "Interaktionsziel fokussieren")
    if o.focusNpc then
        setCVar("CameraKeepCharacterCentered", "0")
        setCVar("test_cameraTargetFocusInteractEnable", "1")
        setCVar("test_cameraTargetFocusInteractStrengthYaw", tostring(o.focusStrength or 1))
        setCVar("test_cameraTargetFocusInteractStrengthPitch", tostring((o.focusStrength or 1) * 0.5))
    end
end

function D:LeaveFocus()
    if not self.focused then return end
    self.focused = false
    if self.uiAlpha and UIParent then
        if InCombatLockdown() then
            self.fade = nil
            pcall(UIParent.SetAlpha, UIParent, self.uiAlpha)
        else
            self:FadeUI(self.uiAlpha)
        end
        self.uiAlpha = nil
    end
    if GameTooltip then pcall(GameTooltip.SetIgnoreParentAlpha, GameTooltip, false) end
    restoreCVars()
end

-- Kamera: beim Öffnen heranzoomen, beim Beenden auf den alten Abstand zurück (nur außerhalb des Kampfs)
function D:ZoomIn()
    local o = opt()
    self:EnterFocus()
    if not o.zoom or InCombatLockdown() or self.savedZoom then return end
    if not (GetCameraZoom and CameraZoomIn) then return end
    local ok, cur = pcall(GetCameraZoom)
    if not ok or type(cur) ~= "number" or isSecret(cur) then return end
    self.savedZoom = cur
    local target = o.zoomDistance or 4
    if cur > target then pcall(CameraZoomIn, cur - target) end
end

function D:ZoomOut()
    self:LeaveFocus()
    local saved = self.savedZoom
    self.savedZoom = nil
    if not saved or InCombatLockdown() or not (GetCameraZoom and CameraZoomOut) then return end
    local ok, cur = pcall(GetCameraZoom)
    if ok and type(cur) == "number" and not isSecret(cur) and saved > cur then pcall(CameraZoomOut, saved - cur) end
end

-- Gesprächsarten, die Open kennt (die Vorschau gehört nicht dazu – sie zoomt nie und blendet nichts aus)
local OPEN_MODES = { gossip = true, greeting = true, detail = true, progress = true, complete = true }

function D:Open(mode)
    if not ns:ModuleEnabled(D) then return end
    if not OPEN_MODES[mode] then return end
    local f = self:Build()
    self.mode = mode
    self.choice = nil
    self.options, self.required, self.choices, self.fixedRewards = nil, nil, nil, nil
    self.money, self.xp, self.objectives, self.completable, self.autoAccept = nil, nil, nil, nil, nil
    local o = opt()
    local maxChars = o.paged and MAX_CHARS or 100000
    local npcName = UnitName("npc")
    f.npc:SetText(plain(npcName) and npcName or "")
    local text, title = "", ""

    if mode == "gossip" then
        text = C_GossipInfo and C_GossipInfo.GetText and C_GossipInfo.GetText() or ""
        self.options = self:GossipOptions()
        title = ""
        shrinkBlizzard(GossipFrame)
    elseif mode == "greeting" then
        text = GetGreetingText and GetGreetingText() or ""
        self.options = self:GreetingOptions()
        shrinkBlizzard(QuestFrame)
    elseif mode == "detail" then
        title = GetTitleText and GetTitleText() or ""
        text = GetQuestText and GetQuestText() or ""
        self.objectives = GetObjectiveText and GetObjectiveText() or ""
        self.choices = questItems("choice", GetNumQuestChoices and GetNumQuestChoices() or 0)
        self.fixedRewards = questItems("reward", GetNumQuestRewards and GetNumQuestRewards() or 0)
        self.money = GetRewardMoney and GetRewardMoney() or 0
        self.xp = GetRewardXP and GetRewardXP() or 0
        self.autoAccept = QuestGetAutoAccept and QuestGetAutoAccept() or false
        shrinkBlizzard(QuestFrame)
    elseif mode == "progress" then
        title = GetTitleText and GetTitleText() or ""
        text = GetProgressText and GetProgressText() or ""
        self.completable = IsQuestCompletable and IsQuestCompletable() or false
        self.required = questItems("required", GetNumQuestItems and GetNumQuestItems() or 0)
        self.money = GetQuestMoneyToGet and GetQuestMoneyToGet() or 0
        shrinkBlizzard(QuestFrame)
    elseif mode == "complete" then
        title = GetTitleText and GetTitleText() or ""
        text = GetRewardText and GetRewardText() or ""
        self.choices = questItems("choice", GetNumQuestChoices and GetNumQuestChoices() or 0)
        self.fixedRewards = questItems("reward", GetNumQuestRewards and GetNumQuestRewards() or 0)
        self.money = GetRewardMoney and GetRewardMoney() or 0
        self.xp = GetRewardXP and GetRewardXP() or 0
        if #self.choices == 1 then self.choice = 1 end
        shrinkBlizzard(QuestFrame)
    end

    f.title:SetText(plain(title) and title or "")
    f.title:SetShown(plain(title) and title ~= "")
    self:AnchorBody()
    self.pages = paginate(text, maxChars)
    if #self.pages == 0 then self.pages = { "" } end
    -- Gespräch mit genau einer Option automatisch wählen (Einstellung)
    if mode == "gossip" and o.autoSingle and #self.options == 1 and (self.pages[1] == "" or #self.pages == 1)
        and not IsShiftKeyDown() then
        pcall(self.options[1].fn)
        return
    end
    self:Layout()
    self:SetPortrait()
    f:Show()
    pcall(f.EnableKeyboard, f, (not InCombatLockdown() and o.keys) and true or false)
    if not InCombatLockdown() then pcall(f.SetPropagateKeyboardInput, f, true) end
    self:ShowPage(1)
    self:ZoomIn()
end

-- Gegenstandsdaten kamen nach (Namen/Symbole) – Listen neu, Seite bleibt
function D:RefreshItems()
    local mode = self.mode
    if mode == "detail" or mode == "complete" then
        self.choices = questItems("choice", GetNumQuestChoices and GetNumQuestChoices() or 0)
        self.fixedRewards = questItems("reward", GetNumQuestRewards and GetNumQuestRewards() or 0)
    elseif mode == "progress" then
        self.required = questItems("required", GetNumQuestItems and GetNumQuestItems() or 0)
    else
        return
    end
    self:UpdateExtra()
    self:UpdateButtons()
end

-- Läuft noch ein Gespräch? (Blizzards Fenster bleiben dafür offen, nur unsichtbar)
function D:InteractionOpen()
    return (GossipFrame and GossipFrame:IsShown()) or (QuestFrame and QuestFrame:IsShown()) or false
end

function D:Hide()
    if self.focused or self.savedZoom then self:ZoomOut() end
    if self.frame then
        self.frame:Hide()
        pcall(self.frame.EnableKeyboard, self.frame, false)
    end
    self.mode = nil
end

---------------------------------------------------------------------------
-- Ereignisse
---------------------------------------------------------------------------

local OPEN = { GOSSIP_SHOW = "gossip", QUEST_GREETING = "greeting", QUEST_DETAIL = "detail",
    QUEST_PROGRESS = "progress", QUEST_COMPLETE = "complete" }

function D:Init()
    if self.ev then return end
    -- vom letzten Mal hängengebliebene Kamera-Einstellungen zurück (Ausloggen mitten im Dialog)
    if ns.global.dialogCVars then restoreCVars() end
    local o = opt()
    if o.shoulder or o.focusNpc then silenceCVarWarning() end
    -- Wächter: kein Gespräch mehr offen, Dialog aber noch da → schließen und alles zurücksetzen
    local watch = CreateFrame("Frame")
    local acc = 0
    watch:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.5 then return end
        acc = 0
        if D.mode and D.mode ~= "preview" and not D:InteractionOpen() then
            D:Hide()
            restoreAll()
        elseif not D.mode and D.focused then
            D:LeaveFocus()
            D:ZoomOut()
        end
    end)
    local ev = CreateFrame("Frame")
    for e in pairs(OPEN) do pcall(ev.RegisterEvent, ev, e) end
    for _, e in ipairs({ "GOSSIP_CLOSED", "QUEST_FINISHED", "QUEST_ITEM_UPDATE", "PLAYER_REGEN_DISABLED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
        if not ns:ModuleEnabled(D) then return end
        if OPEN[event] then
            -- einen Frame warten: Blizzard zeigt sein Fenster zuerst, dann verkleinern wir es
            C_Timer.After(0, function()
                -- Gespräch inzwischen schon wieder zu (z. B. Option sofort gewählt)? Dann nicht öffnen – sonst hing
                -- der Dialog mit ausgeblendeter Oberfläche und Zoom (gemessen 26.11.)
                if not D:InteractionOpen() then return end
                local ok, err = pcall(D.Open, D, OPEN[event])
                if not ok then
                    -- Sicherheitsnetz: Blizzard-Fenster und Oberfläche sofort zurück
                    restoreAll()
                    pcall(D.LeaveFocus, D)
                    if D.frame then D.frame:Hide() end
                    geterrorhandler()(err)
                end
            end)
        elseif event == "GOSSIP_CLOSED" or event == "QUEST_FINISHED" then
            C_Timer.After(0, function()
                -- nur schließen, wenn nicht gleich das nächste Gespräch/Questfenster folgt
                local gossipOpen = GossipFrame and GossipFrame:IsShown()
                local questOpen = QuestFrame and QuestFrame:IsShown()
                if not gossipOpen and not questOpen then
                    D:Hide()
                    restoreAll()
                end
            end)
        elseif event == "QUEST_ITEM_UPDATE" then
            if D.mode and D.frame and D.frame:IsShown() then pcall(D.RefreshItems, D) end
        elseif event == "PLAYER_REGEN_DISABLED" then
            if D.frame and D.frame:IsShown() then pcall(D.frame.EnableKeyboard, D.frame, false) end
            D:LeaveFocus()
        end
    end)
    self.ev = ev
    -- Blizzard-Fenster wieder normal, wenn sie ohne uns gezeigt werden (Modul aus)
    for _, fr in ipairs({ GossipFrame, QuestFrame }) do
        if fr then
            fr:HookScript("OnShow", function(self) if ns:ModuleEnabled(D) then shrinkBlizzard(self) end end)
            fr:HookScript("OnHide", function(self) restoreBlizzard(self) end)
        end
    end
end

-- Entsperrt: Beispiel-Dialog zum Verschieben
function D:OnLockChanged(locked)
    if locked then
        if self.preview then
            self.preview = nil
            if not self.mode or self.mode == "preview" then self:Hide() end
        end
        return
    end
    if self.mode and self.mode ~= "preview" then return end
    local f = self:Build()
    self.preview = true
    self.mode = "preview"
    self.options = { { text = L["Beispiel-Quest"], icon = AVAILABLE_ICON, color = C.gold, level = 42, fn = function() end },
        { text = L["Erzähl mir mehr."], icon = "Interface\\GossipFrame\\GossipGossipIcon", color = C.text, fn = function() end } }
    f.npc:SetText(L["Beispiel-NPC"])
    f.title:SetText("")
    f.title:Hide()
    self:AnchorBody()
    self.pages = { L["So sieht der Dialog-Modus aus. Ziehe das Fenster an seinen Platz und fixiere die Rahmen wieder."] }
    self:Layout()
    self:SetPortrait()
    f:Show()
    self.mode = "gossip"
    self:ShowPage(1)
    self.mode = "preview"
end

function D:Enable() self:Init() end

function D:Disable()
    self:Hide()
    self:ZoomOut()
    restoreAll()
end

function D:ApplySettings()
    if not (self.frame and self.frame:IsShown() and self.mode) then return end
    if self.mode == "preview" then
        self.mode = nil
        pcall(self.OnLockChanged, self, false)
    else
        pcall(self.Open, self, self.mode)
    end
end
