# ZyborcUI – Guide

ZyborcUI replaces and restyles the interface of **World of Warcraft: Forever** in one addon: unit, party, raid,
focus and boss frames, nameplates, chat, bags, minimap, tooltips and Blizzard's own windows. Everything is set up
in one window (`/zyui`) and every change applies instantly – no `/reload`.

*Deutsche Fassung: [ANLEITUNG.md](ANLEITUNG.md) · Every single option: [OPTIONS.md](OPTIONS.md)*

**Contents**
1. [Installation and first start](#1-installation-and-first-start)
2. [The settings window](#2-the-settings-window)
3. [Moving and arranging](#3-moving-and-arranging)
4. [Layouts and profiles](#4-layouts-and-profiles)
5. [Unit frames](#5-unit-frames)
6. [Party, raid and click casting](#6-party-raid-and-click-casting)
7. [Nameplates](#7-nameplates)
8. [Combat bar, flight bar, pull timer](#8-combat-bar-flight-bar-pull-timer)
9. [Chat](#9-chat)
10. [Bags and Blizzard windows](#10-bags-and-blizzard-windows)
11. [Dialogue mode](#11-dialogue-mode)
12. [Minimap, info bar, tooltips, menus](#12-minimap-info-bar-tooltips-menus)
13. [Comfort and automation](#13-comfort-and-automation)
14. [Modules and other addons](#14-modules-and-other-addons)
15. [Commands](#15-commands)
16. [FAQ and troubleshooting](#16-faq-and-troubleshooting)
17. [Status: what is tested](#17-status-what-is-tested)

---

## 1. Installation and first start

1. Install with the **CurseForge app** (set the game to *World of Warcraft → Forever*) or download
   `ZyborcUI-vX.Y.Z-forever.zip` from [GitHub Releases](https://github.com/zyborc/ZyborcUI/releases) and extract it to
   `World of Warcraft/_forever_/Interface/AddOns/`. You must end up with `…/AddOns/ZyborcUI/ZyborcUI.toc`.
2. Start the game. On the first login the **setup wizard** opens with seven steps:
   *Welcome → Layout → Appearance → Portraits → Frames → Comfort → Done.*
   Pick a layout, the overall size, an accent colour and the portrait style – you can change all of it later.
3. Run the wizard again any time with `/zyui setup`.

> New files in an update need a **full client restart**; otherwise `/reload` is enough.

## 2. The settings window

Open it with **`/zyui`**, the **ZyborcUI button** on the minimap or Blizzard's *AddOns* compartment.

- **Search:** `Ctrl+F` in the window or `/zyui <term>` (e.g. `/zyui colour`). Results are the real controls, with the
  page and section above them, so you can change things right in the search list.
- **Pages** are grouped in the sidebar: *Start* (General, Layouts, Profiles), *Frames*, *Combat & bars*,
  *Interface*, *Chat*, *System*.
- Every option shows a short explanation under its name. **Reset** (top right) resets only the current page.
- Sliders have a number field: type a value and press Enter. Right-click a slider = default value.
- Everything applies **instantly**. The few options that really need a reload show a banner at the bottom.
- The **accent colour** (gold, blue, violet, green, red or your class colour) tints borders, highlights and headings
  everywhere.

## 3. Moving and arranging

- **Unlock:** `/zyui unlock` (or the switch on *General*, or Blizzard's **Edit Mode** – it unlocks ZyborcUI too).
  Every frame shows a coloured area you can drag. `/zyui lock` fixes them again.
- **Precise placement:** while a frame is selected, the **arrow keys** move it 1 px (**Shift** = 10 px); the
  position is shown as coordinates.
- **Alignment guides and snapping:** dragging shows guides to the screen centre and to other frames and snaps to
  them. Hold **Alt** to move freely. *Comfort* adds an optional **grid** with snapping.
- **Right-click a drag area** to open that frame's settings page.
- **Previews:** party, raid, focus/boss frames and the dialogue have a *Preview* button so you can place them without
  a group or boss.
- **Blizzard windows** (character, bags, spellbook, vendor, mail …) can be dragged by their title or edge when
  *Comfort → Blizzard windows movable* is on. **Alt+right-click** puts a window back to Blizzard's position.
- **Reset positions:** *General → Tools* or `/zyui reset`.
- Action bars stay with Blizzard's Edit Mode (spacing, size, padding) – ZyborcUI only restyles them.

## 4. Layouts and profiles

**Layouts** (*Start → Layouts*) are complete arrangements: *Default, Classic, Centered, Healer, Minimal, Large*.
Click a tile to see a large preview of the screen, **Apply** to use it. **Back** restores what you had before.
Save your current arrangement as your own layout – own layouts are available to all characters on the account.

**Profiles** (*Start → Profiles*) hold *all* settings:

- Create a profile as a **copy of the active one** or **empty**, switch, delete. Each character remembers its profile.
- **Profile per specialization:** pick a profile for each spec/talent group – ZyborcUI switches automatically
  (e.g. a healer profile with large party frames).
- **Share:** *Export* creates a text (starts with `FUI1:`); select it and copy with Ctrl+C. *Import* pastes such a
  text into the active profile (it overwrites it). Import is safe – the text is read as data, never run as code.
- **Reset** sets the active profile back to defaults.

## 5. Unit frames

*Player frame* and *Target frame* pages (plus *Auras*):

- Size per frame (on top of the overall scale), width, height, health and power bar height.
- **Health and power text:** value + %, value / max, value / max + %, value, percent, **missing** or off – positioned
  left + right, left, centre or right.
- **Health colour:** class/reaction, by health (green → yellow → red) or dark.
- **Incoming heals** (light green) and **shields/absorbs** (light blue) right behind the health fill.
- **Portrait:** 3D head, 2D picture, class icon or off.
- Player frame: **combo points**. Target frame: **cast bar** (gold = interruptible, grey with shield = not),
  remaining time, spell icon, **target of target**.
- **Elite/rare/boss** markers on the target frame and its portrait.
- **Auras** above both frames: your own debuffs first (optionally with an accent border), then others, then buffs.
- *General → Hide Blizzard's player/target frames* switches Blizzard's frames off or back on (`/zyui blizzard`).

> **Why some numbers look different in combat:** WoW Forever hides many values from addons during combat
> ("secret values": health, power, auras, cast times). ZyborcUI never calculates with them – it hands them to
> Blizzard's own bars, texts and timers, which may display them. That is why health, auras and cast bars stay
> correct in combat.

## 6. Party, raid and click casting

**Party** (*Frames → Party*): you plus up to four members, stacked or side by side, role icons, range fading,
debuffs (optionally only those you can dispel), health text "missing" for healers, dark colour mode with class-
coloured names. Can show without a group (handy for setup and self-healing).

**Raid** (*Frames → Raid*): up to 40 frames, sorted **by group** (one column/row per group) or **by role**
(tanks, healers, damage). Optionally also in normal parties, optionally hides Blizzard's raid frames and raid manager.

**Focus & boss** (*Frames → Focus & boss*): focus frame and boss 1–5 with cast bar and your debuffs on the enemy.

**Click casting** (*Frames → Click casting*):

1. Click **Add binding**, choose mouse button and modifier (e.g. Shift + left click).
2. Type a spell name, **drag a spell from your spellbook** onto the field, or enter a macro.
3. **Suggestions for your class** fills in sensible healing/utility spells.

Bindings work on party and raid frames, optionally also on the player, target and ToT frames. Boss frames keep
left-click = target and right-click = menu. Tip: leave plain left-click on *Target*, or you can no longer select
party members by clicking. Mouseover macros (`/cast [@mouseover] …`) work on the frames too.
Changes apply instantly – in combat right after combat (Blizzard locks secure frames during combat).

## 7. Nameplates

*Frames → Nameplates*: three styles – **ZyborcUI frame** (night-blue panel, reaction-coloured edge, target framed in
the accent colour), **bar only**, **dark**.

- Health text, players in class colour, **execute range** highlight (fill turns red below e.g. 20 %).
- Level, elite/rare/boss icon and border.
- Cast bar with interruptible colour, your debuffs with timer and stacks.
- Target highlight, other plates dimmed, raid markers, **quest enemies** with progress (e.g. 3/10).
- **Stacking** instead of overlapping (uses Blizzard's stacking with the size of ZyborcUI's plates), view distance.
- **Threat** as border colour in groups.

## 8. Combat bar, flight bar, pull timer

*Combat & bars → Combat bar*:

- **Combat time**, boss encounter with attempts and **best time per boss** (saved for all characters).
- **Boss health in percent** and **boss cast bar**.
- **Pull button:** starts Blizzard's countdown for the whole group (leader/assist); right-click cancels.
  Also `/zyui pull 10` (`/zyui pull 0` cancels).
- **Flight bar:** destination and remaining flight time. Flight times come with the addon (from InFlight) and are
  replaced by your own measurement after your first flight on a route.

## 9. Chat

There are two ways – pick one on *Chat → Chat*:

- **Blizzard's chat in ZyborcUI style:** dark background, flat tabs, styled input line, Noto Sans font.
- **Modern chat window:** a chat-app style window – channels on the left, messages grouped by sender with class
  icon, time stamps, font size with Ctrl+mouse wheel, collapses at combat start. Blizzard's chat keeps running
  invisibly in the background; the input line is still Blizzard's own.

**Chat tabs** (*Chat → Chat tabs*, or right-click a tab in the chat window): name, icon, which message types a tab
shows, which channels (join/leave right there), add tabs with "+".

**Whisper window** (`/zyui w`): conversations on the left, speech bubbles on the right, opens on new whispers
(optionally not for strangers), can take over whispers from the main chat completely. Shift-click links into it works.

Extras: short channel names ([G], [P], [R], [W]), clickable web links (click = copy window), "Copy chat" button,
history across `/reload`, input history with arrow up/down, sound on whisper.

## 10. Bags and Blizzard windows

*Interface → Windows* restyles Blizzard's windows – **only the look changes**, all functions stay Blizzard's:
character window (item level per slot and average), bags, loot, friends/guild, professions, vendor/mail/bank/
auction house, spellbook/talents, **world map and quest log**, group finder, collections, achievements, calendar,
plus menus, buffs, dialogs, quest tracker and Blizzard's damage meter. Each group has its own switch.

**Bag sorting** (*Interface → Bag sorting*, for the combined bag):

- Items are grouped into sections – quest items, equipment sets, equipment, potions, food & drink, consumables,
  ores, herbs, cloth & leather, trade goods, junk, other … – and sorted by quality, name, item level or count.
- Sections side by side as a grid, rows/columns per section, free slots as one field with a number.
- **Your own sections:** drag items in or match by name parts.
- The **Edit** button in the bag lets you drag and resize sections right in the bag.
- The **reagent bag** can be shown inside the combined bag.
- The **bank** uses the same sections (per bank page of 88 slots); switch it off with *Group the bank too*.
- Item borders in quality colour, item level, and a small icon on items that belong to an **equipment set**.

## 11. Dialogue mode

*Interface → Dialogue mode* shows conversations and quests as a story instead of Blizzard's gossip/quest windows:

- **Side panel** (tall page, camera moves NPC and character aside) or **bottom bar**.
- Text page by page with a typewriter effect, 3D NPC portrait, quest level, most valuable reward marked.
- **Keyboard:** Space = continue/accept/complete (hold to go through everything), Tab = skip text,
  Backspace = previous page, 1–9 = option or reward, Esc = close.
- Optional camera zoom, camera turning to the NPC, shoulder offset and hiding the rest of the interface – all of it
  returns to your previous settings when the dialogue ends or combat starts.

## 12. Minimap, info bar, tooltips, menus

- **Minimap:** square or round, header with zone and clock, footer with coordinates and FPS/latency, mouse-wheel
  zoom, and a **"•••" drawer** that collects other addons' minimap buttons.
- **Info bar:** gold, durability, bags, friends, guild, FPS/latency and clock as tiles; hover for details, click
  opens the window.
- **Tooltips:** flat style, border in item quality or class/reaction colour, item level, the unit's target,
  spell/item IDs, position at the cursor or fixed.
- **Right-click menus:** dark style plus *Copy name*, *Who is …?*, *Add friend*, *Invite to guild*.

## 13. Comfort and automation

- **Key binding mode** (`/zyui kb`): hover an action button and press a key. Delete removes, Esc ends.
- Grid and snapping while moving, Blizzard windows movable (see section 3).
- **Automation** (all off by default): sell grey items, repair (guild bank first), fast loot.
- **AFK screen:** slowly rotating camera with name and clock; any click, movement or combat ends it.

## 14. Modules and other addons

*System → Modules* switches whole parts on or off – instantly, without reload: unit frames, auras, party, raid,
focus/boss, nameplates, combat bar, dialogue mode, flight bar, whisper window, window restyling, minimap, chat,
tooltips, menu extras, info bar, automation.

- **Chat replacements** (Chattynator, Prat, Glass, ElvUI): ZyborcUI's chat parts stay out automatically.
- **Questie and other quest addons:** they bring their own tracker; ZyborcUI's quest log and map styling still apply.
- **Other unit frame or nameplate addons:** turn off the matching ZyborcUI module so the two don't overlap.
- **ForeverRotation / LightStep** (by the same author) works alongside ZyborcUI.

## 15. Commands

`/fui` works as well as `/zyui`.

| Command | What it does |
|---|---|
| `/zyui` | Open the settings |
| `/zyui <term>` | Search the settings, e.g. `/zyui colour` |
| `/zyui setup` | Run the setup wizard again |
| `/zyui unlock` · `/zyui lock` | Move frames · fix them |
| `/zyui reset` | Reset all frame positions |
| `/zyui scale 0.9` | Overall scale (0.5–2) |
| `/zyui profile` | Show the active profile and all profiles |
| `/zyui blizzard` | Show or hide Blizzard's player/target frames |
| `/zyui kb` | Key binding mode |
| `/zyui w` | Open/close the whisper window |
| `/zyui pull 10` | Pull countdown for the group (`0` cancels) |
| `/zyui news` | What's new |
| `/zyui status` | Version, problems and error log |

## 16. FAQ and troubleshooting

**A frame is gone or in a strange place.** `/zyui unlock` shows all drag areas; *General → Tools → Reset positions*
or `/zyui reset` puts everything back.

**I can't move or change frames in combat.** Blizzard locks secure frames (unit buttons, click casting) during
combat. ZyborcUI applies such changes right after combat.

**Health or mana shows as text/percent only, or a number looks "frozen" in combat.** That is WoW Forever's secret
values: addons may display them but not calculate with them. Display is handled by Blizzard's own widgets.

**I want Blizzard's look back for one part.** Turn off the module (*System → Modules*) or the window group
(*Interface → Windows*). It switches back instantly.

**Settings are gone after an update.** Each profile is stored in `WTF/Account/<account>/SavedVariables/ZyborcUI.lua`.
Back that file up before big changes; export your profile (*Profiles → Export*) to keep a copy as text.

**I found a bug.**
1. Turn on Lua errors: `/console scriptErrors 1`.
2. Open *System → Info* – the **error log** has a *Copy* button; or use `/zyui status`.
3. Report it on [GitHub Issues](https://github.com/zyborc/ZyborcUI/issues) with the copied text, what you did and,
   if possible, a screenshot.

**Coming from ForeverUI?** ZyborcUI is the same addon under a new name. `/fui` still works.

## 17. Status: what is tested

ZyborcUI is developed and played daily on WoW Forever (open world, dungeons). To be transparent:

- **Confirmed in game:** player/target frames, auras in combat, cast bars, nameplates, settings window, layouts,
  profiles, bags, character window, quest log and world map, tooltips, menus, chat window, dialogue mode,
  damage meter styling.
- **Less tested so far:** raid frames in a full raid, boss frames during real encounters, click casting in larger
  groups, the combat bar's best times, the whisper window. Feedback from raiders and healers is very welcome.

---

*ZyborcUI is open source under the [GPL-3.0](../LICENSE). Fonts: Noto Sans/Noto Sans Mono (SIL OFL 1.1).
Flight times: [InFlight](https://github.com/LudiusMaximus/InFlight) (MIT).*
