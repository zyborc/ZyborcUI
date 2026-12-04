# ZyborcUI

**A complete, calm interface for World of Warcraft: Forever.** Unit frames, party and raid frames with click
casting, nameplates, a modern chat window, sorted bags and restyled Blizzard windows – night blue, one accent colour,
rounded windows, monospaced numbers. Set up in one window, every change applies instantly.

![Combat](docs/images/combat.jpg)

**[Guide](docs/GUIDE.md)** · **[All settings](docs/OPTIONS.md)** · **[Anleitung (Deutsch)](docs/ANLEITUNG.md)** ·
[CurseForge](https://www.curseforge.com/wow/addons/zyborcui) · [Releases](https://github.com/zyborc/ZyborcUI/releases) ·
[Report a bug](https://github.com/zyborc/ZyborcUI/issues)

## Why ZyborcUI

- **Made for WoW Forever.** Forever hides many combat values from addons ("secret values"). ZyborcUI never calculates
  with them – it hands them to Blizzard's own bars, texts, timers and aura containers. Health, auras and cast bars
  stay correct in combat, without errors.
- **One addon instead of ten.** Frames, nameplates, chat, bags, minimap, tooltips, menus and windows share one look.
- **Everything live.** Profiles, layouts, accent colour, modules – switch them without a loading screen.
- **Modular.** Every part can be turned off on its own, and ZyborcUI steps aside for chat replacements like
  Chattynator or Prat.

## What's inside

| | |
|---|---|
| ![Settings](docs/images/settings.jpg) | **Settings window** (`/zyui`) – search with Ctrl+F, an explanation under every option, accent colours, reset per page, setup wizard on first start. |
| ![Layouts](docs/images/layouts.jpg) | **Layouts and profiles** – ready-made arrangements with a live preview, your own layouts, profiles per character and per specialization, import/export as text. |
| ![Bags](docs/images/bags.jpg) | **Bags** – the combined bag sorted into sections (quest items, sets, gear, potions, food, ores …), your own sections, reagent bag included, free slots as one field; the bank uses the same sections. |
| ![Raid](docs/images/raid.jpg) | **Raid frames** – up to 40 players by group or by role, range fading, dispellable debuffs, click casting. |
| ![Party](docs/images/party.jpg) | **Party frames** – role icons, power bars, "missing health" text for healers, dark mode with class-coloured names. |
| ![Loot](docs/images/loot.jpg) | **Loot, tooltips, nameplates** – flat loot window, tooltips with item level and the unit's target, nameplates with execute range, cast bar and quest progress. |

Plus: focus and boss frames, combat bar (combat time, best time per boss, pull timer), flight bar with remaining
time, dialogue mode for quests and gossip, minimap with addon-button drawer, info bar, whisper window, key binding
mode, movable Blizzard windows, grid and snapping, vendor automation, AFK screen.

![Overview](docs/images/overview.jpg)

## Companion: LightStep

ZyborcUI has no rotation helper of its own – that is **[LightStep](https://github.com/zyborc/LightStep)**
([CurseForge](https://www.curseforge.com/wow/addons/lightstep)), by the same author and built the same way around
secret values: next spell, action bar glow, a coach after every fight – and for Retribution Paladins the **Echo
display**, showing your *Unsealed Wrath* copies as an **Ashbringer** banner, arch or one Ashbringer on each side of
your character, exact even in combat.

## Install

1. With the **CurseForge app** (game: *World of Warcraft → Forever*), or download the newest
   `ZyborcUI-vX.Y.Z-forever.zip` from [Releases](https://github.com/zyborc/ZyborcUI/releases).
2. Extract to `World of Warcraft/_forever_/Interface/AddOns/` – you need `…/AddOns/ZyborcUI/ZyborcUI.toc`.
   *(Don't use GitHub's green "Code → Download ZIP": the folder would be called `ZyborcUI-main` and WoW ignores it.)*
3. Start the game – the setup wizard opens on the first login.

## Commands

`/zyui` settings · `/zyui <term>` search · `/zyui setup` wizard · `/zyui unlock` / `lock` move frames ·
`/zyui reset` positions · `/zyui kb` key bindings · `/zyui w` whispers · `/zyui pull 10` pull timer ·
`/zyui status` version and error log. `/fui` works as well (former name *ForeverUI*). Full list in the [guide](docs/GUIDE.md#15-commands).

## Status

Played daily on WoW Forever (open world, dungeons). Less tested so far: raid frames in a full raid, boss frames in
real encounters, click casting in larger groups – feedback is very welcome. Details in the
[guide](docs/GUIDE.md#17-status-what-is-tested).

---

## Deutsch

**Eine komplette, ruhige Oberfläche für WoW Forever:** Einheiten-, Gruppen- und Schlachtzugsrahmen mit
Klick-Zauber, Namensplaketten, modernes Chatfenster, sortierte Taschen und eingekleidete Blizzard-Fenster – in
Nachtblau mit einer Akzentfarbe. Eingestellt wird alles unter `/zyui`, jede Änderung wirkt sofort.

Installation über den CurseForge-Client (Spiel auf *Forever*) oder die ZIP unter
[Releases](https://github.com/zyborc/ZyborcUI/releases) nach `…/_forever_/Interface/AddOns/` entpacken.
Beim ersten Start hilft die Einrichtung. Alles Weitere: **[Anleitung](docs/ANLEITUNG.md)** ·
**[Alle Einstellungen](docs/OPTIONEN.md)**.

Passend dazu: **[LightStep](https://github.com/zyborc/LightStep)** – Rotationshelfer vom selben Autor, für
Vergeltungs-Paladine mit Echo-Anzeige (Ashbringer-Banner, -Bogen oder ein Ashbringer links und rechts).

## Made with Claude Code

ZyborcUI is designed and played by zyborc and built together with [Claude Code](https://claude.com/claude-code),
Anthropic's AI coding assistant – from measuring what WoW Forever's secret values allow, to the code, the settings
window and the docs. *ZyborcUI wird mit Claude Code entwickelt.*

## License

Copyright (C) 2026 zyborc – [GPL-3.0](LICENSE).

Bundled: Noto Sans / Noto Sans Mono – SIL Open Font License 1.1 ([Fonts/OFL.txt](Fonts/OFL.txt)) ·
flight times from [InFlight](https://github.com/LudiusMaximus/InFlight) – MIT ([Licenses/InFlight-LICENSE.txt](Licenses/InFlight-LICENSE.txt)).
