# ZyborcUI – Fahrplan

Stand: 04.12.2026, Version 0.22.0 (letzter Release v0.21.4). Der alte Stufenplan (0.12–0.19) ist komplett
umgesetzt; er steht in der Git-Geschichte dieser Datei. Gemessene Einschränkungen und technische Details: CLAUDE.md
im Projektordner. Was im Spiel noch zu prüfen ist: TESTPLAN.md.

Ziel: eine einheitliche Oberfläche für WoW Forever im Stil des Gemini-Entwurfs (Nachtblau, runde Flächen mit feinem
Rand, Akzentfarbe, Mono-Schrift für Zahlen). Alles in einem Addon, jedes Teil als Modul mit eigenen Einstellungen
unter `/zyui`, alles live ohne /reload.

Grundregeln für jedes Modul (gemessen, siehe CLAUDE.md):
- Geheime Werte (Leben, Mana, Zauberzeiten, Auren, Reichweite, im Kampf auch Textmaße) nur an Blizzard-Widgets
  weiterreichen (StatusBar, SetText/SetFormattedText, SetTimerDuration, *FromBoolean, AuraContainer) – nie rechnen,
  vergleichen oder in `if` prüfen. Fremde Rahmengrößen nur über `ns.CK.SafeSize` / `plainNumber`.
- Geschützte Rahmen (Einheiten-/Aktionsknöpfe) nur außerhalb des Kampfs anlegen, bewegen, ein-/ausblenden.
- Blizzard-Fenster nur optisch umgestalten, nie aus Addon-Code öffnen (sichere Klicks), nichts an ihrer Logik
  ändern → kein Taint. Text, den ZyborcUI per SetText in Eingabefelder schreibt, ist „tainted“.

## Erledigt

| Version | Inhalt |
|---|---|
| 0.1–0.3 | Eigen-/Zielrahmen (sichere Knöpfe), Zauberleiste, Auren (AuraContainer), Porträts, Einstellungen + Einrichtung |
| 0.4–0.7 | Eingekleidet: Charakter, Taschen, Aktionsleisten (Kachel/Minimal), Beute, Mikromenü, Erfahrung, Schwungtimer, Cooldown-Manager |
| 0.8–0.9 | Profile, Import/Export, Akzentfarbe, Minikarte, Chat; alles ohne /reload (ns.Undo), Rahmen-Maße und Text-Formate |
| 0.10–0.11 | Eingehende Heilung + Schilde, Gruppenrahmen, Klick-Zauber |
| 0.12 | Menüs, Tooltips, Buffs, Dialoge, Questtracker, Fenster-Baukasten, Chat 2.0, Schlachtzug (40), Fokus/Boss 1–5, Infoleiste, Automatik, AFK, Tastenbelegung, Raster, Profil je Spezialisierung |
| 0.13–0.14 | Namensplaketten (Plater-Stil, Execute, Zauberleiste, Debuffs, Bedrohung), Kampfleiste (Kampfzeit, Begegnungen, Pull) |
| 0.15–0.16 | Dialog-Modus (DialogueUI-Art, Kamera), Elite-/Rare-Kennzeichnung, Flüsterfenster, Flugleiste (+ InFlight-Daten), Plaketten-Quests und -Stapeln, Set-Markierung |
| 0.17–0.18 | Modernes Chatfenster (Reiter frei einstellbar, Kampf-Reiter, Einklappen, Verlauf) |
| 0.19 | Taschen in Abschnitten (eigene Abschnitte, Raster, Bearbeiten-Modus, Reagenztasche), Knopf-Sammler an der Minikarte, Layouts, Ausrichtlinien/Einrasten, Fenster direkt ziehen, Fehlerprotokoll |
| 0.20 | Neues Einstellungsfenster (ConfigKit), ein runder Stil für alle Fenster, Chat-Reiter-Editor |
| 0.21.0–0.21.4 | Erste öffentliche Fassung (GitHub + CurseForge 1838048), Questbuch/Weltkarte, Charakter-Reiter, Mouseover nur in Gruppen, Chat-Links über ChatFrameUtil, Battle.net-Flüstern über BattleTag |
| 0.21.5 (unveröffentlicht) | Zielmarkierung an Ziel-/Eigenrahmen, Leben im ToT-Chip, Quest-Markierung in der Tasche, Chatfenster ohne Textmaße (Instanz), Eingabeverlauf überspringt /tar, /cast … |
| 0.22.0 (unveröffentlicht) | Begleiter-Rahmen (BossFrames.lua): hängt am Eigenrahmen bis zum Wegziehen, Zufriedenheit (Jäger), Debuffs, optionale Zauberleiste; Blizzards PetFrame ausgeblendet |

## Als Nächstes (Reihenfolge)

1. **0.21.5 und 0.22.0 im Spiel prüfen** (TESTPLAN.md → „Neu in …“), dann Release – nur auf Ansage.
2. **Gruppen-Tests nachholen**, sobald sich Gelegenheit ergibt: echter Schlachtzug, Dungeonboss mit Boss-Rahmen,
   Plaketten Hinrichten/Zauberleiste im Kampf (TESTPLAN.md → „Braucht Gruppe/Instanz“).
3. **Gegenstände aller Charaktere** im Tooltip und in der Tasche („Zybobanko: 20 · Zyborc: 3“): Taschen, Bank und
   Post je Charakter in `global` speichern (beim Schließen bzw. BANKFRAME_CLOSED), Tooltip-Zeile über
   TooltipDataProcessor. Gold je Charakter gibt es schon (`global.gold`).
4. **Bank im Abschnitts-Stil** der Tasche (Bags.lua wiederverwenden), danach optional Gildenbank nur einkleiden.
5. **Andere Addons erkennen** und das jeweilige Modul dann nicht anfassen: Taschen (Baganator, Bagnon, AdiBags),
   Plaketten (Plater, Kui, TidyPlates), Freundesliste (BetterFriendlist), Tooltips (TipTac), Einheitenrahmen
   (ElvUI, Shadowed, oUF-Layouts). Chat macht das bereits (Chattynator, Prat, Glass, ElvUI) – gleiche Hilfsfunktion
   für alle, Hinweis auf der Info-Seite und beim Einrichten.

## Später / Ideen

- **Status je Modul** auf der Info-Seite (was eingekleidet wurde, was scheiterte) statt nur `/zyui status`.
- **Leistung messen**: Speicher und CPU je Modul im Schlachtzug (`UpdateAddOnMemoryUsage`, Profiler, falls Forever
  ihn erlaubt); Plaketten, Chatfenster und Taschen-Sortierung sind die Kandidaten.
- **Fehlerprotokoll für Nutzer**: Knopf „Fehlerbericht kopieren“ mit Version, Client, aktiven Modulen und den letzten
  Fehlern – für GitHub-/CurseForge-Meldungen.
- **Einrichtungs-Assistent** um Taschen-Abschnitte und Chatfenster ergänzen; „alle Vorschauen an“.
- **Englische Anleitung** (docs/GUIDE.md) mit Bildern des aktuellen Stands nachziehen, wenn sich die Optik ändert.
- Gruppenrahmen: bannbare Debuffs hervorheben (Rand in Magie-Farbe), Rollen-Sortierung im Schlachtzug.
- Kampfleiste: Bestzeiten je Boss als Liste (Daten liegen schon in `global.encounters`).

## Offene Mess-Punkte

- Gruppen-Leben/-Debuffs im Schlachtzug unter der Einschränkung „Encounter“.
- Tooltip-Einheitendaten im Kampf (Gilde, Ziel, Stufe – geheim?).
- Ob eingekleidete Blizzard-Fenster (Taschen, Charakter) im Kampf weiter fehlerfrei öffnen (bisher keine Fehler gemeldet).
- Begleiter: Ist `GetPetHappiness` in Forever vorhanden und im Kampf lesbar? Sind Begleiter-Leben/-Zauber geheim?
- Boss-Rahmen: boss1–5-Leben/-Zauber in Dungeons (CombatBar zeichnet Begegnungen schon auf, die Rahmen selbst sind
  noch nicht gesehen).

Geklärt seit dem alten Fahrplan: `UnitInRange` ist in Gruppen GEHEIM → Ausgrauen über `SetAlphaFromBoolean`
(`global.status.range`); Bedrohung in der offenen Welt lesbar; Zielmarkierung in Instanzen geheim → Sprite-Sheet-Weg;
Menüzeilen nicht anfassbar (nur Hintergrund); Berufs-/Freundesfenster über den Baukasten ok.
