-- ZyborcUI – Layout-Vorlagen: Anordnung und Größen der Rahmen auf einen Klick wechseln.
--
-- Ein Layout ist nur der "Aufbau" eines Profils: Positionen der Rahmen (ns.db.pos für LAYOUT_POS) und die
-- Werte unter LAYOUT_PATHS (Größen, Porträt, Gruppen-Anordnung, Plaketten-Stil, Knopf-Stil, Minikarte …).
-- Klick-Zauber, Chat-Reiter, Taschen-Abschnitte, Farben und welche Module an sind bleiben unberührt. Nicht genannte Werte einer
-- Vorlage = ZyborcUI-Standard, damit jeder Wechsel immer gleich aussieht. Vor dem Wechsel wird der alte Stand
-- gemerkt (ns.db.layoutUndo) → "Zurück". Eigene Layouts liegen kontoweit in ns.global.layouts.
-- Aktionsleisten gehören Blizzards Bearbeitungsmodus und werden hier NICHT verschoben.

local _, ns = ...
local L = ns.L

local LY = ns:RegisterModule("Layouts", {})

-- Rahmen, deren Platz zum Layout gehört (Chat, Flüstern, Tooltip, Infoleiste, Dialog bleiben, wo du sie hast)
-- pet ohne Platz in einer Vorlage = hängt am Eigenrahmen (BossFrames.lua)
local LAYOUT_POS = { "player", "target", "pet", "focus", "boss", "party", "raid", "combat" }

local LAYOUT_PATHS = {
    "scale",
    "frames.player.scale", "frames.player.width", "frames.player.height", "frames.player.healthHeight",
    "frames.player.powerHeight", "frames.player.fontSize", "frames.player.portrait",
    "frames.target.scale", "frames.target.width", "frames.target.height", "frames.target.healthHeight",
    "frames.target.powerHeight", "frames.target.fontSize", "frames.target.portrait", "frames.target.castHeight",
    "frames.target.totWidth",
    "auras.playerSize", "auras.targetSize",
    "group.scale", "group.width", "group.height", "group.spacing", "group.layout", "group.fontSize",
    "raid.scale", "raid.width", "raid.height", "raid.spacing", "raid.groupSpacing", "raid.growth", "raid.fontSize",
    "focus.scale", "focus.width", "focus.height", "boss.scale", "boss.width", "boss.height", "boss.spacing",
    "pet.scale", "pet.width", "pet.height",
    "nameplates.style", "nameplates.width", "nameplates.height", "nameplates.scale",
    "skins.actionStyle", "minimap.shape", "combat.width",
}
LY.PATHS, LY.POS = LAYOUT_PATHS, LAYOUT_POS

-- Vorlagen. pos: Punkt, Bezugspunkt am Bildschirm, x, y (wie /zyui unlock speichert).
LY.PRESETS = {
    {
        id = "standard", label = "Standard",
        desc = "ZyborcUI wie ausgeliefert: Eigen- und Zielrahmen unten neben der Mitte, Gruppe links.",
        pos = {}, set = {},
    },
    {
        id = "classic", label = "Klassisch",
        desc = "Wie Blizzard: Eigen- und Zielrahmen oben links nebeneinander, Gruppe darunter, 3D-Porträts.",
        pos = {
            player = { "TOPLEFT", "TOPLEFT", 30, -30 }, target = { "TOPLEFT", "TOPLEFT", 320, -30 },
            focus = { "TOPLEFT", "TOPLEFT", 320, -130 }, party = { "TOPLEFT", "TOPLEFT", 30, -150 },
            raid = { "TOPLEFT", "TOPLEFT", 30, -150 }, boss = { "RIGHT", "RIGHT", -260, 120 },
            combat = { "TOP", "TOP", 0, -40 },
        },
        set = {
            ["frames.player.width"] = 260, ["frames.player.height"] = 72, ["frames.player.portrait"] = "3d",
            ["frames.target.width"] = 260, ["frames.target.height"] = 72, ["frames.target.portrait"] = "3d",
            ["group.width"] = 160, ["group.height"] = 42,
        },
    },
    {
        id = "centered", label = "Zentriert",
        desc = "Alles nah an der Bildschirmmitte, kurze Blickwege – für Nahkampf und Tanks.",
        pos = {
            player = { "BOTTOM", "BOTTOM", -170, 300 }, target = { "BOTTOM", "BOTTOM", 170, 300 },
            focus = { "BOTTOM", "BOTTOM", -170, 390 }, party = { "LEFT", "LEFT", 24, 40 },
            raid = { "LEFT", "LEFT", 24, 40 }, boss = { "RIGHT", "RIGHT", -220, 100 },
            combat = { "TOP", "TOP", 0, -80 },
        },
        set = {
            ["frames.player.width"] = 260, ["frames.player.height"] = 64, ["frames.player.healthHeight"] = 20,
            ["frames.target.width"] = 260, ["frames.target.height"] = 64, ["frames.target.healthHeight"] = 20,
            ["frames.target.castHeight"] = 16,
        },
    },
    {
        id = "healer", label = "Heiler",
        desc = "Gruppe und Schlachtzug groß unten in der Mitte, Eigen- und Zielrahmen kleiner an den Seiten.",
        pos = {
            player = { "BOTTOM", "BOTTOM", -470, 250 }, target = { "BOTTOM", "BOTTOM", 470, 250 },
            focus = { "BOTTOM", "BOTTOM", -470, 330 }, party = { "BOTTOM", "BOTTOM", 0, 250 },
            raid = { "BOTTOM", "BOTTOM", 0, 220 }, boss = { "RIGHT", "RIGHT", -200, 100 },
            combat = { "TOP", "TOP", 0, -40 },
        },
        set = {
            ["frames.player.width"] = 250, ["frames.player.height"] = 62, ["frames.player.portrait"] = "class",
            ["frames.target.width"] = 250, ["frames.target.height"] = 62, ["frames.target.portrait"] = "class",
            ["group.layout"] = "horizontal", ["group.width"] = 120, ["group.height"] = 54, ["group.fontSize"] = 12,
            ["raid.growth"] = "rows", ["raid.width"] = 96, ["raid.height"] = 44,
        },
    },
    {
        id = "minimal", label = "Minimal",
        desc = "Schlank: kleine Rahmen ohne Porträt, schmale Plaketten, Knöpfe minimal, runde Karte.",
        pos = {
            player = { "BOTTOM", "BOTTOM", -150, 250 }, target = { "BOTTOM", "BOTTOM", 150, 250 },
            focus = { "BOTTOM", "BOTTOM", -150, 310 }, party = { "TOPLEFT", "TOPLEFT", 24, -260 },
            raid = { "TOPLEFT", "TOPLEFT", 24, -260 }, boss = { "RIGHT", "RIGHT", -220, 100 },
            combat = { "TOP", "TOP", 0, -24 },
        },
        set = {
            ["frames.player.width"] = 220, ["frames.player.height"] = 46, ["frames.player.healthHeight"] = 16,
            ["frames.player.powerHeight"] = 4, ["frames.player.fontSize"] = 10, ["frames.player.portrait"] = "off",
            ["frames.target.width"] = 220, ["frames.target.height"] = 46, ["frames.target.healthHeight"] = 16,
            ["frames.target.powerHeight"] = 4, ["frames.target.fontSize"] = 10, ["frames.target.portrait"] = "off",
            ["frames.target.castHeight"] = 14, ["frames.target.totWidth"] = 100,
            ["auras.playerSize"] = 18, ["auras.targetSize"] = 20,
            ["group.width"] = 150, ["group.height"] = 36, ["raid.width"] = 80, ["raid.height"] = 36,
            ["nameplates.style"] = "bar", ["nameplates.width"] = 120, ["nameplates.height"] = 8,
            ["skins.actionStyle"] = "minimal", ["minimap.shape"] = "round",
        },
    },
    {
        id = "large", label = "Groß",
        desc = "Für große Bildschirme oder Streams: alles 20 % größer, größere Schrift und Plaketten.",
        pos = {
            player = { "BOTTOM", "BOTTOM", -230, 200 }, target = { "BOTTOM", "BOTTOM", 230, 200 },
            focus = { "BOTTOM", "BOTTOM", -420, 330 },
        },
        set = {
            ["scale"] = 1.2, ["frames.player.fontSize"] = 13, ["frames.target.fontSize"] = 13,
            ["group.fontSize"] = 13, ["raid.fontSize"] = 12,
            ["nameplates.width"] = 160, ["nameplates.height"] = 12, ["auras.playerSize"] = 26, ["auras.targetSize"] = 28,
        },
    },
}

local function deepCopy(v) return ns.deepCopy(v) end

local function defaultOf(path) return deepCopy(ns.GetPath(ns.DEFAULTS, path)) end

-- Aktuellen Aufbau als Layout-Tabelle (für "Zurück" und "Eigenes Layout speichern")
function LY:Snapshot()
    local out = { pos = {}, set = {} }
    for _, key in ipairs(LAYOUT_POS) do
        if ns.db.pos[key] then out.pos[key] = deepCopy(ns.db.pos[key]) end
    end
    for _, path in ipairs(LAYOUT_PATHS) do
        local v = ns.GetPath(ns.db, path)
        if v ~= nil then out.set[path] = deepCopy(v) end
    end
    return out
end

-- Wert einer Vorlage (fehlt er: ZyborcUI-Standard)
function LY:Value(def, path)
    local v = def.set and def.set[path]
    if v == nil then v = defaultOf(path) end
    return v
end

local function write(def)
    for _, path in ipairs(LAYOUT_PATHS) do
        ns.SetPath(ns.db, path, deepCopy(LY:Value(def, path)))
    end
    for _, key in ipairs(LAYOUT_POS) do
        local p = def.pos and def.pos[key]
        ns.db.pos[key] = p and { p[1], p[2], p[3], p[4] } or nil
    end
end

function LY:Apply(def, name)
    if InCombatLockdown() then
        ns:Print(L["Im Kampf nicht möglich."])
        return false
    end
    ns.db.layoutUndo = self:Snapshot()
    ns.db.layoutUndo.name = ns.db.layoutName
    write(def)
    ns.db.layoutName = name or def.id
    ns:RefreshAll()
    return true
end

function LY:CanUndo() return type(ns.db.layoutUndo) == "table" end

function LY:Undo()
    local u = ns.db.layoutUndo
    if type(u) ~= "table" or InCombatLockdown() then return false end
    ns.db.layoutUndo = nil
    write(u)
    ns.db.layoutName = u.name
    ns:RefreshAll()
    return true
end

-- Eigene Layouts (kontoweit, für alle Charaktere)
function LY:Customs()
    ns.global.layouts = ns.global.layouts or {}
    local list = {}
    for name, def in pairs(ns.global.layouts) do
        list[#list + 1] = { id = "custom:" .. name, label = name, custom = true, pos = def.pos, set = def.set }
    end
    table.sort(list, function(a, b) return a.label:lower() < b.label:lower() end)
    return list
end

function LY:SaveCustom(name)
    if type(name) ~= "string" then return false end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return false end
    ns.global.layouts = ns.global.layouts or {}
    ns.global.layouts[name] = self:Snapshot()
    ns.db.layoutName = "custom:" .. name
    return true
end

function LY:DeleteCustom(name)
    if ns.global.layouts then ns.global.layouts[name] = nil end
    if ns.db.layoutName == "custom:" .. name then ns.db.layoutName = nil end
end

function LY:Find(id)
    for _, def in ipairs(self.PRESETS) do if def.id == id then return def end end
    for _, def in ipairs(self:Customs()) do if def.id == id then return def end end
end

---------------------------------------------------------------------------
-- Vorschau: wo die Rahmen eines Layouts am Bildschirm sitzen (Rechtecke, Maße ungefähr)
---------------------------------------------------------------------------

local FRACT = {
    TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
    RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}

-- Standardplätze (wie die Rahmen sie beim Anlegen angeben; Eigen-/Zielrahmen aus der Breite)
local function defaultPos(key, def)
    local pw = LY:Value(def, "frames.player.width") or 330
    local D = {
        player = { "BOTTOM", "BOTTOM", -(pw / 2 + 24), 210 }, target = { "BOTTOM", "BOTTOM", pw / 2 + 24, 210 },
        focus = { "BOTTOM", "BOTTOM", -420, 330 }, boss = { "RIGHT", "RIGHT", -260, 120 },
        party = { "TOPLEFT", "TOPLEFT", 24, -260 }, raid = { "TOPLEFT", "TOPLEFT", 24, -540 },
        combat = { "TOPLEFT", "TOPLEFT", 24, -24 },
    }
    return D[key]
end

-- Rechtecke { key, x, y, w, h } in Bildschirm-Koordinaten (unten links = 0, 0)
function LY:Rects(def)
    local W, H = UIParent:GetWidth(), UIParent:GetHeight()
    local gs = LY:Value(def, "scale") or 1
    local function size(key)
        local v = function(p) return LY:Value(def, p) end
        if key == "player" or key == "target" then
            return (v("frames." .. key .. ".width") or 330), (v("frames." .. key .. ".height") or 88), v("frames." .. key .. ".scale") or 1
        elseif key == "party" then
            local w, h, sp = v("group.width") or 180, v("group.height") or 46, v("group.spacing") or 4
            if v("group.layout") == "horizontal" then return 5 * w + 4 * sp, h, v("group.scale") or 1 end
            return w, 5 * h + 4 * sp, v("group.scale") or 1
        elseif key == "raid" then
            local w, h, sp, gsp = v("raid.width") or 92, v("raid.height") or 42, v("raid.spacing") or 3, v("raid.groupSpacing") or 8
            local groups = 5   -- 25er als Beispiel
            if v("raid.growth") == "rows" then return 5 * w + 4 * sp, groups * h + (groups - 1) * gsp, v("raid.scale") or 1 end
            return groups * w + (groups - 1) * gsp, 5 * h + 4 * sp, v("raid.scale") or 1
        elseif key == "focus" then
            return v("focus.width") or 200, v("focus.height") or 36, v("focus.scale") or 1
        elseif key == "pet" then
            return v("pet.width") or 150, v("pet.height") or 28, v("pet.scale") or 1
        elseif key == "boss" then
            local h, sp = v("boss.height") or 36, v("boss.spacing") or 24
            return v("boss.width") or 200, 3 * h + 2 * sp, v("boss.scale") or 1
        elseif key == "combat" then
            return v("combat.width") or 260, 40, 1
        end
    end
    local out = {}
    for _, key in ipairs(LAYOUT_POS) do
        local p = (def.pos and def.pos[key]) or defaultPos(key, def)
        local w, h, s = size(key)
        if key == "pet" and not p and w then
            -- angedockt: am Rechteck des Eigenrahmens (wie BossFrames.lua ATTACH)
            local pr
            for _, r in ipairs(out) do if r.key == "player" then pr = r end end
            if pr then
                local sc = gs * (s or 1)
                w, h = w * sc, h * sc
                local gap = (LY:Value(def, "pet.attachGap") or 6) * sc
                local side = LY:Value(def, "pet.attach")
                local x, y = pr.x, pr.y - gap - h
                if side == "above" then y = pr.y + pr.h + gap
                elseif side == "left" then x, y = pr.x - gap - w, pr.y + pr.h - h end
                out[#out + 1] = { key = key, x = x, y = y, w = w, h = h }
            end
        elseif p and w then
            local sc = gs * (s or 1)
            w, h = w * sc, h * sc
            local rel, pt = FRACT[p[2]] or FRACT.CENTER, FRACT[p[1]] or FRACT.CENTER
            local ax, ay = W * rel[1] + (p[3] or 0) * sc, H * rel[2] + (p[4] or 0) * sc
            out[#out + 1] = { key = key, x = ax - w * pt[1], y = ay - h * pt[2], w = w, h = h }
        end
    end
    return out, W, H
end

function LY:Init() end
