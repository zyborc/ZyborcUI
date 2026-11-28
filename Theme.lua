-- ZyborcUI – Thema: alle Farben, Schriften und Maße an einer Stelle.
-- Vorbild: Gemini-Entwurf (dunkles Blau/Schwarz, dünne Rahmen, Goldakzente,
-- Mono-Schrift für Zahlen). Farben als {r, g, b, a} im Bereich 0–1.

local _, ns = ...

local FONT_DIR = "Interface\\AddOns\\ZyborcUI\\Fonts\\"

ns.Theme = {
    -- Schriften (Noto, OFL – siehe Fonts/OFL.txt)
    font = {
        text = FONT_DIR .. "NotoSans-Regular.ttf",
        bold = FONT_DIR .. "NotoSans-Bold.ttf",
        mono = FONT_DIR .. "NotoSansMono-Regular.ttf",
        monoBold = FONT_DIR .. "NotoSansMono-Bold.ttf",
    },

    -- Flächen (Client-Textur, wird nicht mitgeliefert)
    flat = "Interface\\Buttons\\WHITE8x8",

    color = {
        bg        = { 0.035, 0.050, 0.085, 0.88 },  -- Rahmenhintergrund (Nachtblau)
        bgLight   = { 0.070, 0.090, 0.140, 0.95 },  -- Chips, Kopfzeilen
        barBg     = { 0.020, 0.028, 0.050, 0.95 },  -- leerer Balkenteil
        border    = { 1.000, 1.000, 1.000, 0.10 },  -- dünner Rahmen
        borderHi  = { 1.000, 1.000, 1.000, 0.22 },
        gold      = { 0.890, 0.720, 0.360, 1.00 },  -- Akzent
        goldDim   = { 0.890, 0.720, 0.360, 0.45 },
        text      = { 0.920, 0.935, 0.960, 1.00 },
        textDim   = { 0.560, 0.610, 0.700, 1.00 },
        combat    = { 0.950, 0.330, 0.400, 1.00 },  -- "KAMPF"
        boss      = { 0.950, 0.300, 0.380, 1.00 },
        -- Einstufung (fest, folgt NICHT der Akzentfarbe: Elite soll immer gleich aussehen)
        elite     = { 0.980, 0.780, 0.280, 1.00 },
        rare      = { 0.780, 0.830, 0.900, 1.00 },

        -- Balken
        hostile   = { 0.860, 0.140, 0.260, 1.00 },
        neutral   = { 0.950, 0.780, 0.200, 1.00 },
        friendly  = { 0.250, 0.780, 0.450, 1.00 },
        tapped    = { 0.450, 0.450, 0.480, 1.00 },
        dead      = { 0.300, 0.300, 0.320, 1.00 },
        healIn    = { 0.350, 0.900, 0.450, 0.55 },  -- eingehende Heilung
        absorb    = { 0.780, 0.880, 1.000, 0.50 },  -- Schilde
        cast      = { 1.000, 0.720, 0.100, 1.00 },  -- unterbrechbar (gold)
        castLocked = { 0.550, 0.560, 0.600, 1.00 }, -- nicht unterbrechbar (grau)
        castText  = { 0.140, 0.080, 0.000, 1.00 },  -- dunkle Schrift auf Gold
        combo     = { 0.900, 0.740, 0.380, 1.00 },
        mover     = { 0.200, 0.800, 0.350, 0.25 },
    },

    -- Ressourcenfarben (Enum.PowerType-Namen)
    power = {
        MANA        = { 0.150, 0.560, 0.950, 1 },
        RAGE        = { 0.900, 0.200, 0.250, 1 },
        FOCUS       = { 0.950, 0.550, 0.250, 1 },
        ENERGY      = { 0.980, 0.850, 0.250, 1 },
        RUNIC_POWER = { 0.000, 0.820, 1.000, 1 },
    },

    size = {
        unitWidth   = 330,
        unitHeight  = 88,
        border      = 1,
        accent      = 3,      -- farbige Kante links (Eigenrahmen) bzw. rechts (Ziel)
        pad         = 8,
        header      = 22,
        health      = 22,
        power       = 7,
        cast        = 18,
        combo       = 5,
        fontName    = 12,
        fontSmall   = 9,
        fontNumber  = 11,
    },
}

-- Palette für Fenster im modernen Stil (Einstellungen, Einrichtung, Chat-Fenster, Kopierfenster …): neutral dunkel,
-- unabhängig von den Rahmenfarben oben. Akzent = color.gold (folgt der Akzentfarbe). Bausteine dazu: ConfigKit.lua (ns.CK).
ns.Theme.ui = {
    bg       = { 0.043, 0.059, 0.090, 0.985 },  -- Fenster
    side     = { 0.055, 0.075, 0.114, 1 },      -- Seitenleiste
    card     = { 0.075, 0.102, 0.149, 1 },      -- Karten
    raised   = { 0.094, 0.125, 0.180, 1 },      -- Menüs, Kacheln
    hover    = { 0.110, 0.145, 0.208, 1 },
    pill     = { 0.165, 0.208, 0.290, 1 },      -- gewähltes Segment
    deep     = { 0.031, 0.043, 0.067, 1 },      -- Eingabefelder, Segment-Grund
    track    = { 0.180, 0.220, 0.298, 1 },      -- Schalter aus, Reglerspur
    stroke   = { 1, 1, 1, 0.065 },
    strokeHi = { 1, 1, 1, 0.13 },
    text     = { 0.910, 0.925, 0.953, 1 },
    dim      = { 0.560, 0.600, 0.670, 1 },
    faint    = { 0.380, 0.420, 0.490, 1 },
    knob     = { 0.965, 0.972, 0.984, 1 },
    danger   = { 0.930, 0.330, 0.350, 1 },
    success  = { 0.290, 0.840, 0.570, 1 },
    onAccent = { 0.040, 0.050, 0.075, 1 },
}

-- Farbe als Tabelle -> r, g, b, a
function ns.rgba(c, alpha)
    return c[1], c[2], c[3], alpha or c[4] or 1
end
