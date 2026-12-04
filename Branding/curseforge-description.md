# ZyborcUI

**A complete, calm interface for WoW Forever – in one addon.**

Unit frames, party and raid frames with click casting, nameplates, a modern chat window, sorted bags and restyled
Blizzard windows. Night blue, one accent colour of your choice, rounded windows, monospaced numbers. Everything is
set up in one window – and every change applies **instantly, without /reload**.

![Combat](https://media.forgecdn.net/attachments/2294/737/zyborcui-1-jpg.jpg)

## Why ZyborcUI?

- **Built for WoW Forever's secret values.** Forever hides health, power, auras and cast times from addons during
  combat. ZyborcUI never calculates with them – it hands them to Blizzard's own bars, texts, timers and aura
  containers. Your frames stay correct in combat, without Lua errors.
- **One look for everything.** Frames, nameplates, chat, bags, minimap, tooltips, menus and Blizzard's windows share
  the same style – instead of ten addons that don't match.
- **Live, not "reload to apply".** Accent colour, layouts, profiles, whole modules – switch them on the fly.
- **Modular and polite.** Turn off any part on its own. ZyborcUI steps aside automatically for chat replacements
  like Chattynator or Prat.

## Settings that explain themselves

![Settings](https://media.forgecdn.net/attachments/2294/738/zyborcui-2-jpg.jpg)

- `/zyui` opens one window with **search (Ctrl+F)** – results are the real controls.
- A short explanation under every option, reset per page, a **setup wizard** on first start.
- **Accent colour:** gold, blue, violet, green, red – or your class colour.

## Layouts and profiles

![Layouts](https://media.forgecdn.net/attachments/2294/739/zyborcui-3-jpg.jpg)

- Ready-made layouts – *Default, Classic, Centered, Healer, Minimal, Large* – with a live preview of your screen,
  and one-click **Back**.
- Save your own layouts for all characters.
- Profiles per character and **per specialization** (switch to your healer layout automatically), share them as text.

## Frames

- **Player and target:** health/power text (value, %, value/max, missing), incoming heals and shields, 3D/2D/class
  portraits, combo points, cast bar with interruptible colour, target of target, elite/rare/boss markers,
  auras with your own debuffs first.
- **Party** and **raid (up to 40)** by group or role, range fading, dispellable debuffs, role icons, dark healer mode.
- **Click casting:** drag spells from your spellbook onto a binding, class suggestions, mouseover macros work too.
- **Focus and boss 1–5** with cast bars and your debuffs.

![Raid frames](https://media.forgecdn.net/attachments/2294/743/zyborcui-5-jpg.jpg)

## Bags, sorted

![Bags](https://media.forgecdn.net/attachments/2294/741/zyborcui-4-jpg.jpg)

The combined bag grouped into sections – quest items, equipment sets, gear, potions, food, consumables, ores, cloth,
trade goods, junk – sorted by quality, name, item level or count. Your own sections, editing right in the bag,
reagent bag included, set items marked so nothing gets sold by accident.

## And a lot more

- **Nameplates** – three styles, execute range, cast bar, your debuffs, quest enemies with progress (3/10), stacking.
- **Chat** – Blizzard's chat restyled, or a **modern chat window** with configurable tabs and a messenger-style
  **whisper window**.
- **Combat bar** – combat time, best time per boss, boss health and casts, group **pull timer**.
- **Flight bar** – destination and remaining flight time.
- **Dialogue mode** – quests and gossip as a story, with keyboard control and a cinematic camera.
- **Blizzard windows** – character (item levels), quest log and world map, spellbook, vendor, mail, professions,
  damage meter … restyled, functions untouched.
- **Minimap** (square or round, addon-button drawer), **info bar**, **tooltips** with item level and target,
  **right-click menus** with *Copy name*.
- **Comfort** – key binding mode, movable Blizzard windows, grid and snapping, vendor automation, AFK screen.

![Loot and tooltips](https://media.forgecdn.net/attachments/2294/747/zyborcui-7-jpg.jpg)

## Companion: LightStep

ZyborcUI has no rotation helper of its own – that is **[LightStep](https://www.curseforge.com/wow/addons/lightstep)**,
by the same author and built the same way around WoW Forever's secret values. It shows your next spell, lights up the
button on your action bar and reviews every fight. For **Retribution Paladins** it adds the **Echo display**: your
*Unsealed Wrath* copies as an **Ashbringer** banner, an Ashbringer arch or one Ashbringer on each side of your
character – drawn by Blizzard's own aura display, so the stacks are exact even in combat.
Both addons work on their own.

## Quick start

1. Install, start the game – the setup wizard opens.
2. `/zyui` for all settings, `/zyui unlock` to move frames (Blizzard's Edit Mode works too).
3. Try a layout under *Start → Layouts*, pick an accent colour under *General*.

**Commands:** `/zyui` · `/zyui <term>` · `/zyui setup` · `/zyui unlock` / `lock` · `/zyui reset` · `/zyui kb` ·
`/zyui w` · `/zyui pull 10` · `/zyui status`. `/fui` works as well.

## Documentation

- **[Guide](https://github.com/zyborc/ZyborcUI/blob/main/docs/GUIDE.md)** – everything explained, with FAQ and troubleshooting
- **[All settings](https://github.com/zyborc/ZyborcUI/blob/main/docs/OPTIONS.md)** – every option with its explanation
- **[Anleitung auf Deutsch](https://github.com/zyborc/ZyborcUI/blob/main/docs/ANLEITUNG.md)**

## Status and feedback

ZyborcUI is played daily on WoW Forever (open world, dungeons). Less tested so far: raid frames in a full raid, boss
frames in real encounters, click casting in larger groups. Found a bug or have an idea? Open an issue on
**[GitHub](https://github.com/zyborc/ZyborcUI/issues)** – the error log under *System → Info* has a copy button.

## Made with Claude Code

ZyborcUI is designed and played by zyborc and built together with **Claude Code**, Anthropic's AI coding assistant –
from measuring what WoW Forever's secret values allow, to the code, the settings window and these docs.

*Open source (GPL-3.0). Formerly ForeverUI. English and German client.*
