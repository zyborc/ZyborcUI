# ZyborcUI

Komplette Oberfläche für **World of Warcraft: Forever** (Client 1.60, `Interface 16001`): Einheiten-,
Gruppen-, Schlachtzugs-, Fokus- und Boss-Rahmen, Namensplaketten, Chat, Taschen, Minikarte, Tooltips
und eingekleidete Blizzard-Fenster – in einem ruhigen Nachtblau mit Akzentfarbe, runden Fenstern und
Mono-Schrift für Zahlen. Alles lässt sich unter `/zyui` einstellen, ohne `/reload`.

*English below.*

## Installation

1. Über den **CurseForge-Client** (Spiel auf *World of Warcraft* → *Forever* stellen) oder unter
   [**Releases**](https://github.com/zyborc/ZyborcUI/releases) die neueste `ZyborcUI-vX.Y.Z.zip` laden.
2. Entpacken nach `World of Warcraft/_forever_/Interface/AddOns/`.
   Danach muss es `…/AddOns/ZyborcUI/ZyborcUI.toc` geben.
3. Spiel (neu) starten. Beim ersten Start führt ein **Einrichtungs-Assistent** durch Layout, Größe,
   Akzentfarbe und Porträts.

> Nicht den grünen „Code → Download ZIP“-Knopf nehmen: der Ordner heißt dann `ZyborcUI-main`
> und WoW lädt ihn nicht.

## Was drin ist

| Bereich | Inhalt |
|---|---|
| Einheitenrahmen | Eigen-, Ziel-, Ziel-des-Ziels-, Fokus- und Boss-Rahmen, Porträts (3D, 2D, Klassensymbol), Zauberleisten, eingehende Heilung und Schilde, Elite-/Rare-Kennzeichnung |
| Gruppe & Schlachtzug | Gruppen- und Schlachtzugsrahmen mit Reichweite, Debuffs und **Klick-Zauber** (Belegungen per Drag aus dem Zauberbuch) |
| Auren | Buffs und Debuffs über den Rahmen – auch im Kampf 1:1, über Blizzards eigene Aura-Anzeige |
| Namensplaketten | eigener Stil, Execute-Tönung, Zauberleiste, eigene Debuffs, Quest-Markierung, Bedrohung in Gruppen |
| Chat | eigenes Chatfenster mit frei einstellbaren Reitern, Flüsterfenster (Messenger-Stil), Links kopieren, Eingabeverlauf |
| Fenster | Charakter, Taschen (sortiert nach Art, eigene Abschnitte), Zauberbuch, Händler, Post, Karte, Menüs, Dialoge, Tooltips … im selben Stil |
| Leisten | Aktionsknöpfe (Kachel/Minimal), Cooldown-Manager, Erfahrung/Ruf, Mikromenü, Taschenleiste, Infoleiste, Kampfleiste (Kampfzeit, Pull-Countdown, Boss) |
| Komfort | Dialog-Modus für Quests und Gespräche, Layouts, Profile (auch je Spezialisierung), Import/Export, Raster und Einrasten beim Verschieben, Automatik (Graues verkaufen, reparieren, …) |

Jedes Teil ist ein Modul und lässt sich einzeln abschalten.

## Bedienung

- **`/zyui`** öffnet die Einstellungen (Strg+F sucht), `/zyui <Begriff>` springt direkt zu einer Option.
- **`/zyui unlock`** / **`/zyui lock`** – Rahmen verschieben (auch über Blizzards Bearbeitungsmodus).
- `/zyui setup` startet die Einrichtung erneut, `/zyui status` zeigt Version und Fehlerprotokoll.
- `/fui` funktioniert weiterhin (alter Name *ForeverUI*).

## WoW Forever und „secret values“

Forever versteckt im Kampf viele Werte vor Addons (Leben, Mana, Auren, Zauberzeiten). ZyborcUI rechnet
nie damit, sondern reicht sie nur an Blizzards eigene Anzeige-Elemente weiter (Balken, Texte, Timer,
Aura-Container). Darum stimmen Leben, Auren und Zauberleisten auch im Kampf.

## Fehler melden

Bitte als [Issue](https://github.com/zyborc/ZyborcUI/issues) mit Text aus `/zyui status` und – falls
vorhanden – der Lua-Fehlermeldung (`/console scriptErrors 1`).

---

## English

A complete interface for **World of Warcraft: Forever**: unit, party, raid, focus and boss frames,
nameplates, chat, bags, minimap, tooltips and restyled Blizzard windows – calm night blue with an accent
colour, rounded windows and monospaced numbers. Everything is configured under `/zyui`, no `/reload` needed.

**Install:** via the CurseForge app (set the game to *Forever*) or download `ZyborcUI-vX.Y.Z.zip` from
[Releases](https://github.com/zyborc/ZyborcUI/releases) and extract it to
`World of Warcraft/_forever_/Interface/AddOns/`. A setup wizard runs on first start.

**Features:** unit frames with portraits, cast bars, heal prediction and absorbs · party/raid frames with
click casting · auras shown 1:1 even in combat · nameplates · custom chat window with configurable tabs
and a messenger-style whisper window · bags sorted by type · restyled character, spellbook, vendor, mail,
map windows, menus and tooltips · action bar and cooldown manager styling · info bar and combat bar ·
quest dialogue mode · layouts, profiles (per spec), import/export. Every part is a module you can turn off.

**Commands:** `/zyui` (settings, Ctrl+F to search), `/zyui unlock` / `lock`, `/zyui setup`, `/zyui status`.
`/fui` still works (former name *ForeverUI*).

**Secret values:** Forever hides many combat values from addons. ZyborcUI never computes with them; it
only passes them to Blizzard's own widgets, so health, auras and cast bars stay correct in combat.

## Lizenz / License

Copyright (C) 2026 zyborc – [GPL-3.0](LICENSE).

Mitgeliefert / bundled:
- Noto Sans, Noto Sans Mono – SIL Open Font License 1.1 ([Fonts/OFL.txt](Fonts/OFL.txt))
- Flugzeiten aus [InFlight](https://github.com/LudiusMaximus/InFlight) – MIT ([Licenses/InFlight-LICENSE.txt](Licenses/InFlight-LICENSE.txt))
