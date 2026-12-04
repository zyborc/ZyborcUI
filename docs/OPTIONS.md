# All settings

Generated from `Config.lua` – every option exactly as it appears in game under `/zyui`.

## Start

### General

*Scale, colours and behaviour of the whole interface.*

#### Appearance

- **Overall scale** – Scale of all ZyborcUI frames. Each frame also has its own scale. *(Range 0.6–1.5)*
- **Accent colour** – Colour for lines, borders and highlights. *(Choices: Gold, Blue, Violet, Green, Red, Class)*

#### Behaviour

- **Frames unlocked (for moving)** – Blizzard's Edit Mode also unlocks all ZyborcUI frames.
- **Hide Blizzard's player/target frames** – Takes effect immediately (after combat if in combat).

#### Tools

- *Buttons:* `Reset positions` · `Run setup` · `Reload`

### Layouts

*Ready-made arrangements for different tastes – or your own.*

This page has its own controls – explained in the [guide](GUIDE.md).

### Profiles

*Save, switch and share settings.*

This page has its own controls – explained in the [guide](GUIDE.md).

## Frames

### Player frame

*Your own frame, bottom left of centre.*

#### Scale

- **Scale of this frame** – In addition to the overall scale under General. *(Range 0.5–2)*
- **Width** – Bars and texts adapt. In combat only afterwards. *(Range 200–520)*
- **Height** – Height of the whole frame. The portrait grows with it. If it is too small for the bars, ZyborcUI uses the minimum height needed. *(Range 50–160)*
- **Health bar height** *(Range 8–60)*
- **Power bar height** – 0 = no power bar. *(Range 0–30)*

#### Health

- **Health text** – Value / max: current and maximum. Missing: how much is missing (empty when full). In combat Blizzard displays the secret values for us. *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health text position** – Left + right: value on the left, percent on the right. Otherwise everything on one line. *(Choices: Left + right, Left, Center, Right)*
- **Number font size** *(Range 8–20)*
- **Health bar colour** – By health: from green via yellow to red – works in combat too. *(Choices: Class/reaction, By health, Dark)*
- **Show incoming heals** – Light green bar right after the health fill: how far health will rise when the heals being cast land. Works in combat too.
- **Show shields** – Light blue bar for damage that shields (absorbs) will still soak up.

#### Power (mana, rage, energy)

- **Power text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Power text position** – Inside the bar: works best with a power bar of about 10 pixels or more. *(Choices: Next to the bar, Inside the bar)*

#### Content

- **Portrait** – 3D head: animated model. Picture: classic 2D portrait. Class: class icon for players. *(Choices: 3D head, Picture, Class, Off)*
- **Raid marker (skull etc.)** – Centred on the top edge of the frame.
- **Combo points** – Only for classes with combo points (rogue, druid in cat form).

### Target frame

*Frame of your target with cast bar and target of target.*

#### Scale

- **Scale of this frame** – In addition to the overall scale under General. *(Range 0.5–2)*
- **Width** – Bars and texts adapt. In combat only afterwards. *(Range 200–520)*
- **Height** – Height of the whole frame. The portrait grows with it. If it is too small for the bars, ZyborcUI uses the minimum height needed. *(Range 50–160)*
- **Health bar height** *(Range 8–60)*
- **Power bar height** – 0 = no power bar. *(Range 0–30)*

#### Health

- **Health text** – Value / max: current and maximum. Missing: how much is missing (empty when full). In combat Blizzard displays the secret values for us. *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health text position** – Left + right: value on the left, percent on the right. Otherwise everything on one line. *(Choices: Left + right, Left, Center, Right)*
- **Number font size** *(Range 8–20)*
- **Health bar colour** – By health: from green via yellow to red – works in combat too. *(Choices: Class/reaction, By health, Dark)*
- **Show incoming heals** – Light green bar right after the health fill: how far health will rise when the heals being cast land. Works in combat too.
- **Show shields** – Light blue bar for damage that shields (absorbs) will still soak up.

#### Power (mana, rage, energy)

- **Power text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Power text position** – Inside the bar: works best with a power bar of about 10 pixels or more. *(Choices: Next to the bar, Inside the bar)*

#### Content

- **Portrait** – 3D head: animated model. Picture: classic 2D portrait. Class: class icon for players. *(Choices: 3D head, Picture, Class, Off)*
- **Raid marker (skull etc.)** – Centred on the top edge of the frame.

#### Cast bar

- **Cast bar in the target frame** – Gold = interruptible, grey with shield = not interruptible.
- **Show remaining time**
- **Show spell icon**
- **Cast bar height** *(Range 10–32)*

#### Target of target

- **Target of target (ToT) above the target frame** – Showing/hiding takes effect after combat.
- **Width** *(Range 80–240)*
- **Show health** – Thin health bar and percentage – coloured like the target frame. Height changes only after combat.

### Auras

*Buffs and debuffs above the player and target frames.*

#### Player frame

- **Auras above the player frame**
- **… including buffs**
- **Icon size** *(Range 16–40)*
- **Max debuffs** *(Range 0–16)*
- **Max buffs** *(Range 0–24)*

#### Target frame

- **Auras above the target frame** – Your own debuffs first, then other debuffs, then buffs.
- **… including the target's buffs**
- **Own debuffs with accent border**
- **Icon size** *(Range 16–40)*
- **Max own debuffs** *(Range 0–16)*
- **Max other debuffs** *(Range 0–16)*
- **Max buffs** *(Range 0–16)*
> The icons are drawn by Blizzard itself (AuraContainer), so they stay correct in combat even though addons may not read aura data there.

### Party

*Party frames for you and up to four group members.*

#### Display

- *Buttons:* `Preview on/off` · `Move`
- **Show yourself** – Your own frame sits at the top of the group.
- **Show without a group too** – Handy for setting up, or for click healing yourself.
- **Hide in raids** – In raids the raid frames take over ("Raid" page) – or Blizzard's, if those are turned off.
- **Hide Blizzard party frames**

#### Scale

- **Scale** *(Range 0.5–2)*
- **Width** *(Range 80–320)*
- **Height** *(Range 20–90)*
- **Spacing** *(Range 0–30)*
- **Layout** *(Choices: Stacked, Side by side)*
- **Power bar height** – 0 = no power bar. *(Range 0–12)*
- **Font size** *(Range 8–18)*

#### Health

- **Health text** – Handy for healers: "Missing" shows how much health is missing. *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health bar colour** – Dark: dark bar, name in class color – easy to read for healers. *(Choices: Class/reaction, By health, Dark)*
- **Show incoming heals**
- **Show shields**

#### More

- **Role icon (tank, healer, damage)**
- **Fade when out of range**
- **Raid marker (skull etc.)**
- **Show ready check** – Check mark, cross or hourglass on every member while a ready check runs (and shortly after).
- **Opacity when out of range** *(Range 0.1–1)*
- **Show debuffs** – Bottom right in the health bar, drawn by Blizzard – in combat too.
- **Only debuffs you can dispel**
- **Icon size** *(Range 10–30)*
- **Max debuffs** *(Range 1–6)*
> Click healing is set up on the "Click casting" page.

### Raid

*Raid frames for up to 40 players with click casting.*

#### Display

- *Buttons:* `Preview on/off` · `Move`
- **Also show in normal parties** – Then best turn off the party frames (Modules).
- **Hide Blizzard raid frames**
- **Also hide Blizzard's raid manager on the left** – It holds raid markers and ready check – only hide it if you don't need them.

#### Layout

- **Sorting** – By group: one column per subgroup. By role: tanks, healers, damage in sequence. *(Choices: By group, By role)*
- **Groups as** *(Choices: Cols, Rows)*
- **Frames per column (by role)** *(Range 1–10)*

#### Scale

- **Scale** *(Range 0.5–2)*
- **Width** *(Range 50–200)*
- **Height** *(Range 18–80)*
- **Spacing** *(Range 0–20)*
- **Spacing between groups** *(Range 0–40)*
- **Power bar height** – 0 = no power bar. *(Range 0–8)*
- **Font size** *(Range 7–16)*

#### Health

- **Health text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health bar colour** *(Choices: Class/reaction, By health, Dark)*
- **Show incoming heals**
- **Show shields**

#### More

- **Role icon (tank, healer, damage)**
- **Fade when out of range**
- **Raid marker (skull etc.)**
- **Show ready check** – Check mark, cross or hourglass on every member while a ready check runs (and shortly after).
- **Opacity when out of range** *(Range 0.1–1)*
- **Show debuffs**
- **Only debuffs you can dispel**
- **Icon size** *(Range 8–24)*
- **Max debuffs** *(Range 1–5)*
> Click spells apply here too ("Click casting" page).

### Focus, boss & pet

*Focus frame, boss 1–5 and your pet – compact frames with cast bar and debuffs.*

#### Display

- *Buttons:* `Preview on/off` · `Move`

#### Focus

- **Focus frame**
- **Hide Blizzard focus frame**
- **Scale** *(Range 0.5–2)*
- **Width** *(Range 100–360)*
- **Height** *(Range 18–80)*
- **Spacing** – Leave room for the cast bar below each frame. *(Range 0–60)*
- **Power bar height** – 0 = no power bar. *(Range 0–12)*
- **Font size** *(Range 8–18)*
- **Health text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health bar colour** *(Choices: Class/reaction, By health, Dark)*
- **Show shields**
- **Raid marker (skull etc.)**
- **Cast bar** – Gold = interruptible, grey with shield = not interruptible.
- **Cast bar height** *(Range 8–28)*
- **Show spell icon**
- **Show remaining time**
- **Your debuffs on the enemy**
- **Icon size** *(Range 10–30)*
- **Max debuffs** *(Range 1–8)*

#### Boss 1–5

- **Boss frames**
- **Hide Blizzard boss frames**
- **Scale** *(Range 0.5–2)*
- **Width** *(Range 100–360)*
- **Height** *(Range 18–80)*
- **Spacing** – Leave room for the cast bar below each frame. *(Range 0–60)*
- **Power bar height** – 0 = no power bar. *(Range 0–12)*
- **Font size** *(Range 8–18)*
- **Health text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health bar colour** *(Choices: Class/reaction, By health, Dark)*
- **Show shields**
- **Raid marker (skull etc.)**
- **Cast bar** – Gold = interruptible, grey with shield = not interruptible.
- **Cast bar height** *(Range 8–28)*
- **Show spell icon**
- **Show remaining time**
- **Your debuffs on the enemy**
- **Icon size** *(Range 10–30)*
- **Max debuffs** *(Range 1–8)*
> Boss frames: left-click targets, right-click opens the menu – healing bindings don't apply there.

#### Pet

- **Pet frame** – Frame for your pet or minion: health, resource and debuffs.
- **Hide Blizzard pet frame**
- **At the player frame** – Applies until you drag it away with /zyui unlock – then it keeps its own spot. *(Choices: Below, Above, Left of it)*
- **Gap to the player frame** *(Range 0–40)*
- *Buttons:* `Attach to the player frame again`
- **Scale** *(Range 0.5–2)*
- **Width** *(Range 80–360)*
- **Height** *(Range 18–80)*
- **Power bar height** – 0 = no power bar. *(Range 0–12)*
- **Font size** *(Range 8–18)*
- **Health text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Health bar colour** *(Choices: Class/reaction, By health, Dark)*
- **Show incoming heals**
- **Show shields**
- **Raid marker (skull etc.)**
- **Happiness (hunter)** – Small square top right: green = happy, yellow = content, red = unhappy. Missing if the game doesn't reveal the value.
- **Warn when it becomes unhappy** – Message and sound as soon as happiness drops to red.
- **Debuffs on the pet**
- **Icon size** *(Range 10–30)*
- **Max debuffs** *(Range 1–8)*
- **Cast bar** – Your pet's casts (e.g. imp) below the frame.
- **Cast bar height** *(Range 8–28)*
- **Show spell icon**
- **Show remaining time**

### Nameplates

*Health bars above enemies – Plater style.*

#### Style

- **Style** – ZyborcUI frame: night-blue panel with an edge in reaction colour, target framed in the accent colour. Bar only: bold bar without panel. Dark: calm bar, coloured name. *(Choices: ZyborcUI frame, Bar only, Dark)*

#### Scale

- **Width** *(Range 60–260)*
- **Height** *(Range 4–30)*
- **Scale** *(Range 0.5–2)*
- **Height above the character (offset)** *(Range -40–40)*
- **Name font size** *(Range 7–16)*
- **Health text font size** *(Range 7–16)*

#### Health

- **Health text** *(Choices: Value + %, Value / max, Value / max + %, Value, Percent, Missing, Off)*
- **Players in class colour** – Off: players in reaction colour (red/green).
- **Highlight execute range** – Below the set percentage the fill turns red – works in combat too.
- **Execute below** *(Range 5–50)*
- **Level and elite marker**
- **Elite/rare/boss icon** – Gold dragon = elite, silver = rare, skull = boss – before the level.
- **Border in classification colour** – Elite gold, rare silver, boss red (muted). Target and threat colour the border first.

#### Cast bar

- **Cast bar below the nameplate** – Gold = interruptible, grey with shield = not interruptible.
- **Cast bar height** *(Range 6–20)*
- **Show spell icon**
- **Show remaining time**

#### Debuffs

- **Your debuffs above the nameplate** – With remaining time and stacks – drawn by Blizzard, in combat too.
- **Icon size** *(Range 12–36)*
- **Max debuffs** *(Range 1–10)*

#### Highlighting

- **Target with accent border**
- **Opacity of the other nameplates** *(Range 0.2–1)*
- **Raid marker (skull etc.)**
- **Mark quest enemies** – Icon left of the name when the enemy belongs to an active quest – to kill, or because it drops quest items.
- **Quest progress next to it (e.g. 3/10)**

#### Layout

- **Stack nameplates instead of overlapping** – Blizzard stacks using the size of the ZyborcUI nameplates (name, bar, room for the cast bar). Turns on Blizzard's stacking for enemies. Applies out of combat.
- **Stacking spacing** *(Range 0.6–2)*
- **View distance (yards)** – How far away nameplates appear. 0 = Blizzard's value. The game cuts values that are too high down to its maximum. Applies out of combat. *(Range 0–100)*
- **Threat as border (if readable)** – Only in groups. Tank: red border when an enemy isn't on you. Otherwise: yellow/red when you pull aggro.
- **Friendly nameplates too** – In instances Blizzard locks friendly nameplates for addons – they keep Blizzard's look there.

### Click casting

*Cast spells by clicking party and unit frames.*

This page has its own controls – explained in the [guide](GUIDE.md).

## Combat & bars

### Combat bar

*Combat time, boss encounter, pull countdown, boss health and casts.*

#### Display

- **When to show** – Instance + combat: always in dungeons and raids, outside only in combat. After combat the bar stays for a moment (linger). *(Choices: Instance + combat, Combat only, Always)*
- **Linger after combat (seconds)** *(Range 0–30)*
- **Width** *(Range 200–420)*
- **Scale** *(Range 0.5–2)*

#### Flight

- **Flight bar (destination and remaining time)** – ZyborcUI measures the flight time on the first flight of a route – from the second flight on the bar shows the remaining time.
- **Scale** *(Range 0.6–1.6)*
- **Show arrival time** – Landing time next to the destination once the flight duration is known.

#### Boss

- **Boss health in percent**
- **Boss cast bar** – Gold = interruptible, grey with shield = not interruptible.
- **Compare with best time** – Next to the fight time: −0:12 green = time left to beat your best, +0:07 red = already slower.

#### Pull

- **Pull button** – Starts Blizzard's countdown for the whole group (leader/assist). Right-click cancels. Also /zyui pull 10
- **Pull seconds** *(Range 3–20)*

#### Best times

- *Buttons:* `Clear best times`

### Bars

*Action bars, Cooldown Manager and the bars at the bottom right.*

#### Action buttons

- **Restyle action bars**
- **Button style** – Also applies to the Cooldown Manager. Takes effect out of combat. *(Choices: Tile, Minimal)*
- **Shared background per bar**
- **Macro names on buttons**
> Button spacing: Blizzard Edit Mode → click the bar → Padding. The background sits exactly on the bar frame, so snapped bars line up cleanly. Tip: turn on "Snap" and "Grid" at the top of Edit Mode.

#### More bars

- **Cooldown Manager (Blizzard)**
- **Micro menu and bag bar**
- **Experience and reputation bar**
- **Experience bar split into 20 blocks**
- **Swing timer (Blizzard)**
- **Restyle your cast bar (flat)** – Off (default): Blizzard's cast bar with its animation. On: flat, colored by cast type (gold, channel green, uninterruptible grey).

#### Micro menu and bags

- **Tile behind each micro menu button** – Off: only the shared bar background.
> Size of the micro menu and bag bar: Blizzard Edit Mode → click the bar → Size.

## Interface

### Windows

*Blizzard windows in ZyborcUI style – only the look changes.*

#### Windows

- **Character window**
- **Bags**
- **Loot window**
- **Friends, who, guild, channels**
- **Friends list: class colour, level, zone**
- **Professions and trainers**
- **Merchant, mail, quest dialog, trade, bank, auction house**
- **Spellbook, talents, macros**
- **World map**
- **Group finder, PvP, collections, achievements, calendar, inspect**

#### Small parts

- **Context menus (right-click, dropdowns)**
- **Your buffs/debuffs top right**
- **Confirmations, game menu, loot rolls, ready check, error text**
- **Quest tracker**
- **Blizzard's damage meter** – Window with dark panel, flat bars (colour stays Blizzard's, e.g. class colour) and ZyborcUI font.

#### Items

- **Border in quality colour**
- **Mark items from equipment sets** – Small set icon bottom left on the item in your bags – so nothing gets sold or deleted by accident.
- **Mark quest items** – Icon top right: check = an active quest needs it, ! = starts a quest, × = no active quest found (can probably go). Plus a line in the tooltip.
- **Item level on equipment** – In bags and the character window, plus the average at the top right.
> Only the look changes: using, selling, searching, key bindings and cooldowns stay on Blizzard's own buttons.

> Windows are styled when first opened. Windows opened in combat only after combat.

### Bag sorting

*Group and sort items in the combined bag by type.*

This page has its own controls – explained in the [guide](GUIDE.md).

### Minimap

*Minimap in ZyborcUI style.*

#### Minimap

- **Shape** – Square: one block with header and footer. Round: Blizzard's map with a thin ring. *(Choices: Square, Round)*
- **Header with zone**
- **Clock in the header**
- **Footer**
- **Coordinates**
- **FPS and latency**
- **Ring in accent color (round)**
- **Zoom with the mouse wheel**
- **Hide zoom buttons**
- **Collect addon buttons** – Other addons' buttons around the map edge are tucked behind a “•••” button on the map edge (draggable); clicking it opens them as a drawer next to it.
- **ZyborcUI button at the minimap** – Round button at the map edge like other addons (movable). Left-click: settings, right-click: move frames.

### Tooltips & menus

*Tooltips and right-click menus.*

#### Tooltips

- **Tooltips in ZyborcUI style**
- **Position** – Fixed position: movable while unlocked (green area "Tooltip"). *(Choices: Blizzard, At the cursor, Fixed position)*
- **Border in quality colour (items)**
- **Border in class/reaction colour (units)**
- **Show item level**
- **Show the unit's target**
- **Spell and item ID**
- **Your characters' item counts** – Shows on items how many your other characters have in bags, bank, mail or equipped. Bank and mail are counted when you open them.
- *Buttons:* `Forget other characters`
- **Hide unit tooltips in combat**
- **Font larger/smaller** *(Range -2–4)*

#### Right-click menus

- **Menus in ZyborcUI style**
- **Copy name**
- **Invite to guild**
- **Who is …?**
- **Add friend**
> The entries appear at the bottom of the menu under "ZyborcUI".

### Info bar

*Bar with gold, durability, bags, friends, guild, performance and clock.*

#### Tiles

- **Gold**
- **Durability**
- **Bags**
- **Experience per hour** – XP per hour and time to level in this session. Click restarts, hidden at max level.
- **Friends**
- **Guild**
- **FPS and latency**
- **Clock**

#### Appearance

- **Width** *(Range 300–1600)*
- **Height** *(Range 16–36)*
- **Font size** *(Range 8–16)*
- **Background**
- **24-hour clock**
> Hover a tile for details, click opens the matching window. Move: /zyui unlock.

### Dialogue mode

*Conversations and quests as a story – instead of Blizzard's quest and gossip windows.*

#### Display

- **Layout** – Side panel: tall text page like DialogueUI, the camera moves NPC and character to the left. Bottom bar: wide window in the lower third. *(Choices: Side panel, Bottom bar)*
> To move it: /zyui unlock – a sample dialogue appears.

- **Width (side panel)** *(Range 420–900)*
- **Minimum height (side panel)** – The panel is at least this tall – longer texts make it taller. Buttons always sit at the bottom. *(Range 200–900)*
- **Width (bottom bar)** *(Range 460–1200)*
- **Scale** *(Range 0.6–1.6)*
- **Font size** *(Range 12–24)*
- **NPC portrait (3D)**
- **Zoom camera in** – On open the camera zooms in on your character, on close back to the previous distance. Not in combat.
- **Camera distance in dialogue** *(Range 1–15)*
- **Point the camera at the NPC** – During the conversation the camera turns to the NPC by itself (Blizzard's ActionCam). Together with the sideways offset the NPC stands left of the dialogue panel.
- **Focus strength** *(Range 0.2–2)*
- **Offset camera sideways (side panel)** – NPC and character move left next to the dialogue. Uses Blizzard's shoulder camera; the previous setting returns on close.
- **Sideways offset** *(Range 0.5–3)*
- **Hide the rest of the interface** – During the dialogue only the world and the dialogue – like DialogueUI. Returns immediately on close or when combat starts.

#### Text

- **Paged text** – Long texts are split into pages at sentence ends. Off: everything at once.
- **Typewriter reveal** – Text appears smoothly. Space or a click into the text shows everything at once.
- **Speed** *(Range 20–200)*

#### Controls

- **Keyboard** – Space: continue, accept, complete; hold it to charge up and finish everything to the end. Tab: skip text. Backspace: previous page. 1–9: option or reward. Esc: close. Off in combat.
- **Pick the only gossip option automatically** – Without gossip text and with exactly one option it continues directly. Not while holding Shift.
- **Quest level before quest titles**
- **Mark most valuable reward** – Gold coin on the choice reward with the highest sell value.

## Chat

### Chat

*Blizzard's chat in ZyborcUI style with comfort features.*

#### Appearance

- **Dark background behind the chat**
- **Flat tabs**
- **Styled input line**
- **Chat font Noto Sans**

#### Modern chat window

- **Modern chat window** – Own chat window like a chat app: channels on the left, messages grouped by sender with picture. Blizzard's chat stays invisible in the background, the input line is Blizzard's own. Size: drag the bottom right corner, position: /zyui unlock.
- **Pictures (class icon) next to the sender**
- **Show time**
- **Font size** – Also right in the window: Ctrl+mouse wheel. Applies to the input line too. *(Range 10–20)*
- **Background opacity** *(Range 0–1)*
- **Scale** *(Range 0.6–1.6)*
- **Hide “player not found”** – The message “No player named … is currently playing” appears when an addon queries players who are offline. It will no longer show in the chat window.
- **Collapse when combat starts** – The window collapses to a slim bar when combat starts and expands again afterwards. By hand: “–” top right.
- *Buttons:* `Tab settings` · `Reset tabs`

#### Whisper window

- *Buttons:* `Open whisper window`
- **Open on new whisper** – Like a chat app: conversations on the left, messages as speech bubbles on the right. Not in combat. Also /zyui w
- **Whispers only in the whisper window** – Whispers then no longer appear in the normal chat.
- **Scale** *(Range 0.6–1.6)*
- **Font size** – Also right in the window: Ctrl+mouse wheel over the messages. *(Range 10–18)*
- **Background opacity** *(Range 0.3–1)*
- **Collapse when combat starts** – An open whisper window collapses to its header when combat starts and expands again afterwards.
- **Don't open automatically for strangers** – Only friends, Battle.net friends and guild open the window; messages from strangers land quietly in the list (with a counter). Close conversations: × in the list.

#### Features

- **Short channel names** – [G] guild, [P] party, [R] raid, [W] whisper, numbered channels as "2. T".
- **Clickable links** – Web addresses are highlighted in the accent colour; clicking opens a copy window.
- **"Copy chat" button** – Appears top right in the chat when the mouse is over it.
- **Timestamps**
- **Format**
- **Keep history across /reload** – The last lines of the main window reappear after reloading (grey).
- **Lines in history** *(Range 20–300)*
- **Mouse wheel: Shift = to top/bottom, Ctrl = 3 lines**
- **Arrow keys in the input line without Alt** – Arrow up/down cycles through your last inputs, left/right moves the cursor.
- **Keep last inputs across /reload** – The last 50 sent messages and commands per character – recall them with arrow up.
- **Input stays in the last used channel (whispers, channels)**
- **Sound on whisper**
- **Highlight your own name** – When someone mentions you in group, guild or a channel, your name appears in the accent colour.
- **Sound when someone mentions you**
- **Chat buttons only on mouseover**

### Chat tabs

*Tabs of the modern chat window: what each shows, icon, order, channels.*

This page has its own controls – explained in the [guide](GUIDE.md).

## System

### Comfort

*Key bindings, grid, automation.*

#### Key bindings

- *Buttons:* `Start key binding mode`
> Hover an action button, press a key – done. Delete clears the binding, Esc ends. Also: /zyui kb

#### Moving windows

- **Blizzard windows movable** – Drag character, bags, spellbook, vendor, mail, professions … by the edge or title. The position is remembered (per profile). Alt+right-click the window: back to Blizzard's position.
> Chat and whisper windows can always be dragged by their edge directly, without unlocking.

- *Buttons:* `Reset window positions`

#### Grid while moving

- **Show grid while frames are unlocked**
- **Grid size** *(Range 8–64)*
- **Snap frames to the grid**

#### Automation

- **Sell grey items at vendors**
- **Repair automatically at vendors**
- **… from the guild bank first**
- **Fast loot** – Only when auto loot applies anyway (Blizzard setting or key).
- **Mouseover cast only in groups** – Turns Blizzard's "Mouseover Cast" on in groups and off when solo. Solo, buffs otherwise land on you whenever the mouse rests on your character or player frame. Switches after combat; turning this off restores your previous setting.
- **AFK screen** – Camera turns slowly, name and clock at the bottom. A click, movement or combat ends it.

### Modules

*Turn whole parts of ZyborcUI on or off.*

#### Modules

- **Player and target frames**
- **Buffs and debuffs**
- **Party frames**
- **Raid frames**
- **Focus, boss and pet frames**
- **Nameplates**
- **Combat bar**
- **Dialogue mode**
- **Flight bar**
- **Whisper window**
- **Restyle Blizzard windows and bars**
- **Minimap**
- **Chat**
- **Tooltips**
- **Extras in the right-click menu**
- **Info bar**
- **Automation and AFK screen**
> All switches take effect immediately – no reload.

### What's new

*Changes in recent versions.*

This page has its own controls – explained in the [guide](GUIDE.md).

### Info

*Version, commands and developer tools.*

This page has its own controls – explained in the [guide](GUIDE.md).

---
*Generated automatically from the addon's settings definitions.*
