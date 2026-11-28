# ZyborcUI – Fahrplan

Ziel: eine einheitliche Oberfläche für WoW Forever im Stil des Gemini-Entwurfs (Nachtblau, dünne Rahmen,
Goldakzente, Mono-Schrift für Zahlen). Alles in einem Addon, jedes Teil als Modul mit eigenen
Einstellungen unter `/zyui`.

Grundregeln, die für jedes Modul gelten (gemessen, siehe CLAUDE.md):
- Geheime Werte (Leben, Mana, Zauberzeiten, Auren im Kampf) nur an Blizzard-Widgets weiterreichen
  (StatusBar, SetText/SetFormattedText, SetTimerDuration, *FromBoolean, AuraContainer) – nie rechnen.
- Geschützte Rahmen (Einheiten-/Aktionsknöpfe) nur außerhalb des Kampfs anlegen, bewegen, ein-/ausblenden.
- Blizzard-Fenster nur optisch umgestalten (Texturen ausblenden, eigener Hintergrund), nichts an ihrer
  Logik ändern → kein Taint.

## Erledigt
| Modul | Stand |
|---|---|
| Eigen- und Zielrahmen | 0.1 – sichere Knöpfe, Leben/Prozent/Ressource, Gesinnungsfarben, ToT-Chip |
| Zauberleiste (Ziel) | 0.1 – Dauerobjekt + SetTimerDuration, Restzeit, „nicht unterbrechbar“ grau |
| Auren | 0.2 – AuraContainer-Gruppen über beiden Rahmen, im Kampf bestätigt |
| Porträts | 0.3 – 3D-Kopf, 2D-Bild, Klassensymbol, aus (live umschaltbar) |
| Einstellungen + Einrichtung | 0.3 – eigenes Fenster (/zyui), Assistent beim ersten Start |
| Taschen, Charakterfenster, Aktionsleisten | 0.4 – Variante A (Blizzard-Fenster eingekleidet), Qualitätsrand, Gegenstandsstufe |
| Aktionsknopf-Stile, Beutefenster | 0.5 – Kachel/Minimal, Leistenhintergrund, Beutefenster eingekleidet |
| Mikromenü, Taschenleiste, Erfahrung, Schwungtimer | 0.6 |
| Cooldown-Manager | 0.7 – Kachel-Stil wie die Aktionsknöpfe |
| Einstellungen 2.0, Profile, Minikarte, Chat, Spieler-Zauberleiste | 0.8 – Suche, Tooltips, Seite zurücksetzen, Import/Export, Akzentfarbe, Einstellungen je Rahmen |
| Alles ohne /reload, Rahmen-Maße und Text-Formate, eckige Minikarte | 0.9 – ns.Undo, Akzent/Module/Profile live, Höhe/Balkenhöhen/Schrift, Wert/Max/Fehlt, Pfeiltasten beim Verschieben |
| Eingehende Heilung + Schilde | 0.10 – Balken an der Lebensfüllung (geheime Werte) |
| Gruppenrahmen mit Klick-Heilen | 0.11 – GroupFrames.lua, ClickCast.lua, Seiten „Gruppe“ und „Klick-Zauber“ |
| Dialog-Modus (DialogueUI-Art) | 0.15 – Dialogue.lua, ungetestet |
| Kampfleiste | 0.14 – CombatBar.lua (Kampfzeit, Begegnung, Pull, Boss-Leben/-Zauber), ungetestet |
| Namensplaketten (Plater-Stil) | 0.13 – Nameplates.lua, Stil B im Spiel ok; Execute/Zauberleiste noch zu sehen |
| Stufen 1–6 in einem Zug (Testplan A–I durch, Reste offen) | 0.12 – Menüs, Tooltips, Buffs, Dialoge, Questtracker, Fenster-Baukasten, Chat 2.0, Schlachtzug, Fokus/Boss, Infoleiste, Automatik, AFK, Tastenbelegung, Raster, Profil je Spezialisierung – Testplan in TESTPLAN.md |

## Fahrplan ab 0.12 (Stand 23.11., nach Recherche) – alles in 0.12.0 umgesetzt, Test offen (TESTPLAN.md)

Leitidee: Was man **jede Minute sieht** (Menüs, Tooltips, Buffs, Chat) bringt mehr als selten geöffnete
Fenster. Darum zuerst die Kleinteile, dann ein **Fenster-Baukasten**, mit dem jedes weitere Blizzard-Fenster
nur noch eine Handvoll Zeilen kostet (so arbeiten ElvUI/BenikUI: HandleFrame/HandleButton/HandleTab …).
Jede Stufe endet mit einem Spieltest; neue Fenster zuerst per Bauplan-Dump (`/zyui dev`) vermessen.

### Stufe 0 – 0.11 fertig machen (klein)
- 0.11 im Spiel testen: Gruppenrahmen, Klick-Zauber, Blizzards „Mouseover-Zauber“ über unseren Rahmen.
- Messen: `UnitInRange` im Kampf (geheim?), Debuffs/Leben der Gruppe in Instanzen (Einschränkung „Encounter“).
- Ungeprüfte Teile aus 0.6/0.9 nachtesten: Mikromenü, Taschenleiste, Erfahrungsleiste, runde Minikarte.

### Stufe 1 – Was man ständig sieht (0.12–0.13)
1. **Kontextmenüs** (Rechtsklick auf Spieler, Chatname, Rahmen, Dropdowns): seit 11.0 alles `Blizzard_Menu`.
   - Aussehen: beim Öffnen einkleiden (Hook auf `Menu.GetManager()` OpenMenu/OpenContextMenu, dann das offene
     Menü: Hintergrund-Atlas aus, eigene Fläche, Hover-Zeile im Akzent, Noto Sans, etwas größere Zeilen).
     Muster aus ElvUI (Quelle nicht eingesehen) → erst Dump des offenen Menüs.
   - Inhalt: `Menu.ModifyMenu("MENU_UNIT_PLAYER" / _PARTY / _RAID_PLAYER / _FRIEND / _TARGET …)` + `MenuUtil.Create*`
     für nützliche Zusätze: **Namen kopieren** (Eingabefeld markiert, Strg+C), **Gilde einladen**, **Wer ist …?**,
     **Als Freund hinzufügen**. Nichts Geschütztes (Fokus etc.) selbst bauen – Blizzard-Einträge bleiben.
2. **Tooltips**: GameTooltip/ItemRefTooltip/ShoppingTooltips flach (NineSlice aus, eigene Fläche), Rand in
   Qualitäts- bzw. Klassenfarbe, Lebensbalken flach. Zusatzzeilen über `TooltipDataProcessor.AddTooltipPostCall`:
   Gegenstandsstufe, Ziel des Spielers, Gilde/Rang farbig, Spell-/Item-ID (abschaltbar). Position: Maus oder
   fester Anker (Mover). Im Kampf messen, was geheim ist (Einheiten-Tooltips) – nur durchreichen.
3. **Eigene Buffs/Debuffs** oben rechts (BuffFrame/DebuffFrame): im Kachel-Stil wie Aktionsknöpfe, Restzeit in
   Mono-Schrift, Debuff-Rand in Magie-Farbe. Blizzard-Logik bleibt (Restzeit kommt nativ, auch wenn geheim).
4. **Kleinkram mit hoher Sichtbarkeit**: Spielmenü (Esc), StaticPopups (Bestätigungen), Würfelfenster für
   Gruppenbeute, Bereitschaftscheck, Benachrichtigungen (Erfolge/Beute-Toasts), Fehlertext, Questtracker
   (Kopfzeilen flach, Fortschrittsbalken flach, Einklappknopf).

### Stufe 2 – Chat 2.0 (0.14)
Bisher nur Optik. Funktionen, die Chat-Addons (Prat, Chatter, ElvUI-Plugins) am häufigsten bieten – alle
einzeln schaltbar, alle aus, sobald Chattynator/Prat läuft:
- **Kurze Kanalnamen** („[2. Handel]“ → „[H]“, eigene Kürzel), Namen in **Klassenfarbe** (Blizzard-Schalter nutzen).
- **Links anklickbar** (URLs → Kopierfenster mit markiertem Text), **Chat kopieren** (Reiter-Rechtsklick → Fenster).
- **Zeitstempel** im Mono-Stil (Blizzard-CVar nutzen, nur einfärben), **Verlauf über /reload** behalten.
- Mausrad: Umschalt = ganz nach oben/unten, Strg = 3 Zeilen; Eingabezeile ohne Alt für Pfeiltasten; Klebe-Kanäle.
- Flüster-Ton + Reiter-Blinken in Akzentfarbe; Knöpfe (Social/Kanäle/Sprache) ausblendbar bis Maus-Hover.
- Optional: zweites Chatfenster rechts als „Beute/Handel“-Fläche passend zum Infoleisten-Look (Stufe 5).

### Stufe 3 – Fenster-Baukasten + soziale/Berufs-Fenster (0.15–0.16)
**Baukasten** (Skins.lua erweitern): vorhanden sind skinWindow/skinTab/skinButton/skinClose/skinInset. Fehlt:
Bildlaufleisten (MinimalScrollBar/WowTrimScrollBar), Dropdowns (WowStyle1DropdownTemplate), Eingabefelder,
Häkchen, Schieberegler, Suchfelder, Reiterleisten oben (TabSystem), Listenzeilen (ScrollBox-Elemente mit Hover/
Auswahl), Portrait-Rahmen (PortraitFrameTemplate/ButtonFrameTemplate). Danach je Fenster nur noch eine Liste.
Reihenfolge nach Nutzung:
1. **Freunde/Who/Gilde (Communities)**: einkleiden + Komfort: Namen in Klassenfarbe, Stufe/Zone in der Zeile,
   Online zuerst, Notiz sichtbar. Kein Ersatz wie BetterFriendlist (Gruppen, Filter) – dafür Kompatibilität
   prüfen und bei geladenem Ersatz draußen bleiben.
2. **Berufe** (ProfessionsFrame bzw. TradeSkillFrame – per Dump klären, welches Forever nutzt): einkleiden,
   Rezeptliste mit Qualitätsfarben, Suchfeld/Filter im Stil; Lehrer-Fenster (ClassTrainer) gleich mit.
3. **Händler, Post, Quest-/Gossip-Dialog, Handel, Bank**: häufig, einfach, profitieren am meisten vom Baukasten.
4. **Zauberbuch/Talente** (PlayerSpellsFrame), **Weltkarte** (Rand, Koordinaten unten), **Gruppensuche/PvP**,
   **Sammlungen, Erfolge, Kalender, Makros, Tastenbelegung, Inspizieren**.

### Stufe 4 – Fehlende Rahmen (0.17–0.18)
- **Fokusrahmen** und **Boss 1–5** (für Instanzen wichtig: Leben, Zauberleiste mit Unterbrechbar-Farbe,
  Ziel-Markierung) – Bausteine aus UnitFrames (UF.lib) wiederverwenden.
- **Schlachtzugsrahmen**: Raster 5×8, gruppiert, Rollen-Symbole, Debuffs (nur bannbare), Reichweite, Klick-Zauber.
- **Haustier-Rahmen** optional (bisher bleibt Blizzards PetFrame).
- **Namensplaketten**: in 0.13 umgesetzt (Nameplates.lua).

### Stufe 5 – Infoleiste und Komfort (0.19)
- **Infoleiste** (unten, „Datentexte“): Gold, Haltbarkeit, freie Taschenplätze, FPS/ms, Uhr, Freunde/Gilde
  online (Tooltip mit Liste, Klick = Fenster), Spezialisierung/Rolle, Beute-Spez. Jede Kachel wählbar.
- **Automatik** (alles aus per Standard): grau verkaufen, automatisch reparieren (Gilde zuerst), schnelles Plündern,
  Bestätigung bei Seelengebunden-Beute überspringen nur auf Wunsch.
- **AFK-Bildschirm** im Stil (Kamera dreht, Charaktername, Uhr) – optional.

### Stufe 6 – Bedienkomfort der Einstellungen (laufend, klein)
- Eintrag im **Addon-Fach** der Minikarte (AddonCompartment) + LibDBIcon-freier Minikartenknopf.
- **Tastenbelegungs-Modus** (`/zyui kb`): Maus über Aktionsknopf + Taste drücken = belegen (wie ElvUI /kb).
- **Raster** beim Verschieben (zuschaltbar, 8/16/32 px) und Einrasten an anderen ZyborcUI-Rahmen.
- **Profil je Spezialisierung/Rolle** automatisch wechseln (Heiler-Layout mit großen Gruppenrahmen).
- **„Was ist neu“**-Seite nach Updates; Hinweis, wenn ein Schalter einen Client-Neustart braucht (neue Dateien).
- Einrichtungs-Assistent um die neuen Bereiche erweitern (Gruppe/Klick-Zauber/Chat), „alle Vorschauen an“.
- Pro Modul ein „Status“ (was eingekleidet wurde, was scheiterte) statt nur `/zyui status`.

### Noch offen nach 0.12
- Einrasten an anderen Rahmen,
  Status je Modul (was eingekleidet wurde/scheiterte), Ersatz-Erkennung für Freundeslisten-Addons.

## Offene Mess-Punkte
- `UnitInRange` / `IsSpellInRange` für Gruppenmitglieder im Kampf (Reichweiten-Ausgrauen).
- Gruppen-Leben/-Debuffs im Schlachtzug (Einschränkung „Encounter“).
- Ob Blizzard-Fenster (Taschen, Charakter) nach dem Einkleiden im Kampf weiter fehlerfrei öffnen.
- Tooltip-Einheitendaten im Kampf (Gilde, Ziel, Stufe – geheim?).
- Kontextmenü: wird das Menü-Frame wiederverwendet (einmal einkleiden) oder je Öffnen neu erzeugt?
- Welche Berufs-/Freundes-Fenster Forever wirklich nutzt (modern vs. klassisch) – per Dump.
