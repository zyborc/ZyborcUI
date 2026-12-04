# ZyborcUI – Anleitung

ZyborcUI ersetzt und gestaltet die Oberfläche von **World of Warcraft: Forever** in einem Addon: Einheiten-, Gruppen-,
Schlachtzugs-, Fokus- und Boss-Rahmen, Namensplaketten, Chat, Taschen, Minikarte, Tooltips und Blizzards eigene
Fenster. Alles wird in einem Fenster eingestellt (`/zyui`), und jede Änderung wirkt sofort – ohne `/reload`.

*English version: [GUIDE.md](GUIDE.md) · Jede einzelne Option: [OPTIONEN.md](OPTIONEN.md)*

**Inhalt**
1. [Installation und erster Start](#1-installation-und-erster-start)
2. [Das Einstellungsfenster](#2-das-einstellungsfenster)
3. [Verschieben und Anordnen](#3-verschieben-und-anordnen)
4. [Layouts und Profile](#4-layouts-und-profile)
5. [Einheitenrahmen](#5-einheitenrahmen)
6. [Gruppe, Schlachtzug und Klick-Zauber](#6-gruppe-schlachtzug-und-klick-zauber)
7. [Namensplaketten](#7-namensplaketten)
8. [Kampfleiste, Flugleiste, Pull-Timer](#8-kampfleiste-flugleiste-pull-timer)
9. [Chat](#9-chat)
10. [Taschen und Blizzard-Fenster](#10-taschen-und-blizzard-fenster)
11. [Dialog-Modus](#11-dialog-modus)
12. [Minikarte, Infoleiste, Tooltips, Menüs](#12-minikarte-infoleiste-tooltips-menüs)
13. [Komfort und Automatik](#13-komfort-und-automatik)
14. [Module und andere Addons](#14-module-und-andere-addons)
15. [Befehle](#15-befehle)
16. [Fragen und Fehlerhilfe](#16-fragen-und-fehlerhilfe)
17. [Stand: was getestet ist](#17-stand-was-getestet-ist)

---

## 1. Installation und erster Start

1. Über den **CurseForge-Client** installieren (Spiel auf *World of Warcraft → Forever* stellen) oder
   `ZyborcUI-vX.Y.Z-forever.zip` unter [GitHub-Releases](https://github.com/zyborc/ZyborcUI/releases) laden und nach
   `World of Warcraft/_forever_/Interface/AddOns/` entpacken. Danach muss es `…/AddOns/ZyborcUI/ZyborcUI.toc` geben.
2. Spiel starten. Beim ersten Einloggen öffnet sich die **Einrichtung** mit sieben Schritten:
   *Willkommen → Layout → Aussehen → Porträts → Rahmen → Komfort → Fertig.*
   Layout, Gesamtgröße, Akzentfarbe und Porträt-Stil wählen – alles lässt sich später ändern.
3. Die Einrichtung startet jederzeit erneut mit `/zyui setup`.

> Kommen bei einem Update neue Dateien dazu, braucht es einen **Neustart des Spiels**; sonst reicht `/reload`.

## 2. Das Einstellungsfenster

Öffnen mit **`/zyui`**, dem **ZyborcUI-Knopf** an der Minikarte oder über Blizzards *AddOns*-Fach.

- **Suche:** `Strg+F` im Fenster oder `/zyui <Begriff>` (z. B. `/zyui farbe`). Die Treffer sind die echten
  Bedienelemente mit Seite und Abschnitt darüber – du kannst direkt in der Trefferliste einstellen.
- Die **Seiten** sind in der Seitenleiste gruppiert: *Start* (Allgemein, Layouts, Profile), *Rahmen*,
  *Kampf & Leisten*, *Oberfläche*, *Chat*, *System*.
- Unter jeder Option steht eine kurze Erklärung. **Zurücksetzen** (oben rechts) setzt nur die aktuelle Seite zurück.
- Schieberegler haben ein Zahlenfeld: Wert eintippen, Enter. Rechtsklick auf einen Regler = Standardwert.
- Alles wirkt **sofort**. Die wenigen Optionen, die wirklich ein Neuladen brauchen, zeigen unten einen Hinweis.
- Die **Akzentfarbe** (Gold, Blau, Violett, Grün, Rot oder deine Klassenfarbe) färbt Ränder, Hervorhebungen und
  Überschriften überall.

## 3. Verschieben und Anordnen

- **Entsperren:** `/zyui unlock` (oder der Schalter unter *Allgemein*, oder Blizzards **Bearbeitungsmodus** – der
  entsperrt ZyborcUI mit). Jeder Rahmen zeigt eine farbige Fläche zum Ziehen. `/zyui lock` fixiert sie wieder.
- **Pixelgenau:** Ist ein Rahmen gewählt, verschieben die **Pfeiltasten** um 1 px (**Umschalt** = 10 px); die
  Position steht als Koordinate daneben.
- **Ausrichtlinien und Einrasten:** Beim Ziehen erscheinen Linien zur Bildschirmmitte und zu anderen Rahmen, der
  Rahmen rastet dort ein. **Alt** gedrückt halten = frei. Unter *Komfort* gibt es zusätzlich ein **Raster**.
- **Rechtsklick auf eine Verschiebe-Fläche** öffnet die Einstellungsseite dieses Rahmens.
- **Vorschauen:** Gruppe, Schlachtzug, Fokus/Boss und Dialog haben einen Knopf *Vorschau*, damit du sie ohne Gruppe
  oder Boss platzieren kannst.
- **Blizzard-Fenster** (Charakter, Taschen, Zauberbuch, Händler, Post …) lassen sich am Titel oder Rand ziehen, wenn
  *Komfort → Blizzard-Fenster verschiebbar* an ist. **Alt+Rechtsklick** setzt ein Fenster auf Blizzards Platz zurück.
- **Positionen zurücksetzen:** *Allgemein → Werkzeuge* oder `/zyui reset`.
- Aktionsleisten bleiben bei Blizzards Bearbeitungsmodus (Abstand, Größe) – ZyborcUI gestaltet sie nur.

## 4. Layouts und Profile

**Layouts** (*Start → Layouts*) sind komplette Anordnungen: *Standard, Klassisch, Zentriert, Heiler, Minimal, Groß*.
Kachel anklicken = große Vorschau des Bildschirms, **Übernehmen** = anwenden. **Zurück** stellt den vorherigen Stand
wieder her. Die aktuelle Anordnung lässt sich als eigenes Layout speichern – eigene Layouts gelten für alle
Charaktere des Accounts.

**Profile** (*Start → Profile*) enthalten *alle* Einstellungen:

- Neues Profil als **Kopie des aktiven** oder **leer** anlegen, wechseln, löschen. Jeder Charakter merkt sich sein Profil.
- **Profil je Spezialisierung:** je Spezialisierung/Talentgruppe ein Profil wählen – ZyborcUI wechselt automatisch
  (z. B. ein Heiler-Profil mit großen Gruppenrahmen).
- **Teilen:** *Exportieren* erzeugt einen Text (beginnt mit `FUI1:`), markiert, mit Strg+C kopieren. *Importieren*
  übernimmt so einen Text ins aktive Profil (überschreibt es). Der Import ist sicher – der Text wird als Daten
  gelesen, nie als Code ausgeführt.
- **Zurücksetzen** setzt das aktive Profil auf die Standardwerte.

## 5. Einheitenrahmen

Seiten *Eigenrahmen* und *Zielrahmen* (dazu *Auren*):

- Größe je Rahmen (zusätzlich zur Gesamtgröße), Breite, Höhe, Höhe von Lebens- und Ressourcenbalken.
- **Lebens- und Ressourcen-Text:** Wert + %, Wert / Max, Wert / Max + %, Wert, Prozent, **Fehlt** oder aus –
  links + rechts, links, Mitte oder rechts.
- **Lebensfarbe:** Klasse/Gesinnung, nach Leben (grün → gelb → rot) oder dunkel.
- **Eingehende Heilung** (hellgrün) und **Schilde** (hellblau) direkt hinter der Lebensfüllung.
- **Porträt:** 3D-Kopf, 2D-Bild, Klassensymbol oder aus.
- Eigenrahmen: **Combo-Punkte**. Zielrahmen: **Zauberleiste** (gold = unterbrechbar, grau mit Schild = nicht),
  Restzeit, Zaubersymbol, **Ziel des Ziels**.
- **Elite/Rar/Boss** am Zielrahmen und seinem Porträt.
- **Auren** über beiden Rahmen: eigene Debuffs zuerst (wahlweise mit Akzent-Rand), dann fremde, dann Buffs.
- *Allgemein → Blizzard-Eigen-/Zielrahmen ausblenden* schaltet Blizzards Rahmen aus oder wieder an (`/zyui blizzard`).

> **Warum manche Zahlen im Kampf anders aussehen:** WoW Forever versteckt im Kampf viele Werte vor Addons
> („secret values“: Leben, Ressource, Auren, Zauberzeiten). ZyborcUI rechnet nie damit, sondern gibt sie an
> Blizzards eigene Balken, Texte und Timer weiter, die sie anzeigen dürfen. Deshalb stimmen Leben, Auren und
> Zauberleisten auch im Kampf.

## 6. Gruppe, Schlachtzug und Klick-Zauber

**Gruppe** (*Rahmen → Gruppe*): du und bis zu vier Mitspieler, untereinander oder nebeneinander, Rollen-Symbole,
Abblenden außer Reichweite, Debuffs (wahlweise nur entfernbare), Lebens-Text „Fehlt“ für Heiler, dunkler
Farbmodus mit Namen in Klassenfarbe. Auf Wunsch auch ohne Gruppe (zum Einrichten und Selbst-Heilen).

**Schlachtzug** (*Rahmen → Schlachtzug*): bis zu 40 Rahmen, sortiert **nach Gruppe** (je Gruppe eine Spalte/Zeile)
oder **nach Rolle** (Tanks, Heiler, Schaden). Wahlweise auch in normalen Gruppen, wahlweise ohne Blizzards
Schlachtzugsrahmen und Schlachtzugs-Leiste.

**Fokus & Boss** (*Rahmen → Fokus & Boss*): Fokus-Rahmen und Boss 1–5 mit Zauberleiste und deinen Debuffs.

**Klick-Zauber** (*Rahmen → Klick-Zauber*):

1. **Belegung hinzufügen**, Maustaste und Zusatztaste wählen (z. B. Umschalt + Linksklick).
2. Zaubernamen eintippen, **einen Zauber aus dem Zauberbuch auf das Feld ziehen** oder ein Makro eintragen.
3. **Vorschläge für deine Klasse** trägt sinnvolle Heil- und Hilfszauber ein.

Die Belegungen gelten auf Gruppen- und Schlachtzugsrahmen, wahlweise auch auf Eigen-, Ziel- und ToT-Rahmen.
Boss-Rahmen bleiben bei Linksklick = anwählen, Rechtsklick = Menü. Tipp: Linksklick ohne Zusatztaste auf
*Anwählen* lassen, sonst wählst du Mitspieler nicht mehr per Klick an. Mouseover-Makros (`/cast [@mouseover] …`)
funktionieren auf den Rahmen ebenfalls. Änderungen gelten sofort – im Kampf direkt danach (Blizzard sperrt
geschützte Rahmen im Kampf).

## 7. Namensplaketten

*Rahmen → Namensplaketten*: drei Stile – **ZyborcUI-Rahmen** (nachtblaue Fläche, Rand in Gesinnungsfarbe, Ziel in
der Akzentfarbe), **nur Balken**, **dunkel**.

- Lebens-Text, Spieler in Klassenfarbe, **Execute-Bereich** (Füllung wird unter z. B. 20 % rot).
- Stufe, Elite/Rar/Boss-Symbol und -Rand.
- Zauberleiste mit Unterbrechbar-Farbe, eigene Debuffs mit Restzeit und Stapeln.
- Ziel hervorgehoben, andere Plaketten abgedunkelt, Schlachtzugsmarkierungen, **Quest-Gegner** mit Fortschritt (z. B. 3/10).
- **Stapeln** statt Überlappen (Blizzards Stapeln mit der Größe der ZyborcUI-Plaketten), Sichtweite.
- **Bedrohung** als Randfarbe in Gruppen.

## 8. Kampfleiste, Flugleiste, Pull-Timer

*Kampf & Leisten → Kampfleiste*:

- **Kampfzeit**, Boss-Begegnung mit Versuchen und **Bestzeit je Boss** (für alle Charaktere gespeichert).
- **Boss-Leben in Prozent** und **Boss-Zauberleiste**.
- **Pull-Knopf:** startet Blizzards Countdown für die ganze Gruppe (Leiter/Assistent), Rechtsklick bricht ab.
  Auch `/zyui pull 10` (`/zyui pull 0` bricht ab).
- **Flugleiste:** Ziel und restliche Flugzeit. Die Flugzeiten bringt das Addon mit (aus InFlight); nach deinem
  ersten Flug auf einer Strecke gilt deine eigene Messung.

## 9. Chat

Zwei Wege – unter *Chat → Chat* wählen:

- **Blizzards Chat im ZyborcUI-Stil:** dunkler Hintergrund, flache Reiter, gestaltete Eingabezeile, Noto Sans.
- **Modernes Chatfenster:** wie eine Chat-App – Kanäle links, Nachrichten nach Absender gruppiert mit
  Klassensymbol, Uhrzeit, Schriftgröße mit Strg+Mausrad, klappt bei Kampfbeginn ein. Blizzards Chat läuft
  unsichtbar im Hintergrund weiter; die Eingabezeile ist Blizzards eigene.

**Chat-Reiter** (*Chat → Chat-Reiter* oder Rechtsklick auf einen Reiter im Chatfenster): Name, Symbol, welche
Nachrichtenarten ein Reiter zeigt, welche Kanäle (dort direkt beitreten/verlassen), neue Reiter mit „+“.

**Flüsterfenster** (`/zyui w`): Gespräche links, Sprechblasen rechts, öffnet bei neuem Flüstern (wahlweise nicht
bei Fremden), kann das Flüstern aus dem Hauptchat ganz übernehmen. Umschalt+Klick-Links landen auch dort.

Extras: kurze Kanalnamen ([G], [P], [R], [W]), anklickbare Webadressen (Klick = Kopierfenster), Knopf
„Chat kopieren“, Verlauf über `/reload` hinweg, Eingabeverlauf mit Pfeil hoch/runter, Ton bei Flüstern.

## 10. Taschen und Blizzard-Fenster

*Oberfläche → Fenster* gestaltet Blizzards Fenster – **nur die Optik ändert sich**, alle Funktionen bleiben
Blizzards: Charakterfenster (Gegenstandsstufe je Platz und Durchschnitt), Taschen, Beute, Freunde/Gilde, Berufe,
Händler/Post/Bank/Auktionshaus, Zauberbuch/Talente, **Weltkarte und Questbuch**, Gruppensuche, Sammlungen, Erfolge,
Kalender, dazu Menüs, Buffs, Dialoge, Questtracker und Blizzards Schadensmesser. Jede Gruppe hat ihren eigenen Schalter.

**Taschen sortieren** (*Oberfläche → Taschen sortieren*, für die kombinierte Tasche):

- Gegenstände in Abschnitten – Quest-Gegenstände, Ausrüstungssets, Ausrüstung, Tränke, Essen & Trinken,
  Verbrauchbares, Erze, Kräuter, Stoff & Leder, Handwerkswaren, Plunder, Sonstiges … – sortiert nach Qualität,
  Name, Gegenstandsstufe oder Anzahl.
- Abschnitte als Raster nebeneinander, Zeilen/Spalten je Abschnitt, freie Plätze als ein Feld mit Zahl.
- **Eigene Abschnitte:** Gegenstände hineinziehen oder über Namensteile.
- Der Knopf **Bearbeiten** in der Tasche: Abschnitte direkt in der Tasche ziehen und in der Größe ändern.
- Die **Reagenztasche** kann in der gemeinsamen Tasche erscheinen.
- Die **Bank** nutzt dieselben Abschnitte (je Bankseite mit 88 Plätzen); abschaltbar mit *Bank ebenfalls gruppieren*.
- Rand in Qualitätsfarbe, Gegenstandsstufe, kleines Symbol an Gegenständen aus einem **Ausrüstungsset**.

## 11. Dialog-Modus

*Oberfläche → Dialog-Modus* zeigt Gespräche und Quests als Geschichte statt in Blizzards Gesprächs-/Questfenstern:

- **Seite** (hohe Textseite, Kamera rückt NPC und Charakter zur Seite) oder **Leiste unten**.
- Text seitenweise mit Schreibmaschinen-Effekt, 3D-Porträt des NPCs, Questlevel, wertvollste Belohnung markiert.
- **Tastatur:** Leertaste = weiter/annehmen/abgeben (gedrückt halten = alles bis zum Ende), Tab = Text überspringen,
  Rücktaste = vorherige Seite, 1–9 = Option oder Belohnung, Esc = schließen.
- Wahlweise Kamera-Zoom, Kamera dreht zum NPC, Schulter-Versatz und Ausblenden der übrigen Oberfläche – alles kehrt
  zu deinen vorherigen Einstellungen zurück, wenn der Dialog endet oder ein Kampf beginnt.

## 12. Minikarte, Infoleiste, Tooltips, Menüs

- **Minikarte:** eckig oder rund, Kopf mit Zone und Uhr, Fuß mit Koordinaten und FPS/Latenz, Zoom per Mausrad und
  eine **„•••“-Schublade**, die die Minikarten-Knöpfe anderer Addons sammelt.
- **Infoleiste:** Gold, Haltbarkeit, Taschen, Freunde, Gilde, FPS/Latenz und Uhr als Kacheln; Maus drüber = Details,
  Klick öffnet das passende Fenster.
- **Tooltips:** flacher Stil, Rand in Qualitäts- oder Klassen-/Gesinnungsfarbe, Gegenstandsstufe, Ziel der Einheit,
  Zauber-/Gegenstands-ID, Position an der Maus oder fest.
- **Rechtsklick-Menüs:** dunkler Stil plus *Namen kopieren*, *Wer ist …?*, *Als Freund hinzufügen*, *In die Gilde einladen*.

## 13. Komfort und Automatik

- **Tastenbelegungs-Modus** (`/zyui kb`): Maus über einen Aktionsknopf, Taste drücken. Entf löscht, Esc beendet.
- Raster und Einrasten beim Verschieben, verschiebbare Blizzard-Fenster (siehe Abschnitt 3).
- **Automatik** (alles standardmäßig aus): Graues verkaufen, reparieren (zuerst aus der Gildenbank), schnelles Plündern.
- **AFK-Bildschirm:** langsam drehende Kamera mit Name und Uhr; Klick, Bewegung oder Kampf beendet ihn.

## 14. Module und andere Addons

*System → Module* schaltet ganze Teile an oder aus – sofort, ohne Neuladen: Einheitenrahmen, Auren, Gruppe,
Schlachtzug, Fokus/Boss, Namensplaketten, Kampfleiste, Dialog-Modus, Flugleiste, Flüsterfenster, Fenster-Gestaltung,
Minikarte, Chat, Tooltips, Menü-Zusätze, Infoleiste, Automatik.

- **Chat-Ersatz** (Chattynator, Prat, Glass, ElvUI): ZyborcUIs Chat-Teile halten sich automatisch raus.
- **Questie und andere Quest-Addons:** bringen ihren eigenen Tracker mit; die Gestaltung von Questbuch und Karte bleibt.
- **Andere Einheitenrahmen- oder Plaketten-Addons:** das passende ZyborcUI-Modul ausschalten, damit sich nichts überlagert.
- **ForeverRotation / LightStep** (vom selben Autor) läuft problemlos neben ZyborcUI.

## 15. Befehle

`/fui` funktioniert genauso wie `/zyui`.

| Befehl | Wirkung |
|---|---|
| `/zyui` | Einstellungen öffnen |
| `/zyui <Begriff>` | Einstellungen durchsuchen, z. B. `/zyui farbe` |
| `/zyui setup` | Einrichtung erneut starten |
| `/zyui unlock` · `/zyui lock` | Rahmen verschieben · fixieren |
| `/zyui reset` | Alle Positionen zurücksetzen |
| `/zyui scale 0.9` | Gesamtgröße (0.5–2) |
| `/zyui profil` | Aktives Profil und alle Profile anzeigen |
| `/zyui blizzard` | Blizzards Eigen-/Zielrahmen aus- oder einblenden |
| `/zyui kb` | Tastenbelegungs-Modus |
| `/zyui w` | Flüsterfenster öffnen/schließen |
| `/zyui pull 10` | Pull-Countdown für die Gruppe (`0` bricht ab) |
| `/zyui neu` | Was ist neu |
| `/zyui status` | Version, Probleme und Fehlerprotokoll |

## 16. Fragen und Fehlerhilfe

**Ein Rahmen ist weg oder an einer seltsamen Stelle.** `/zyui unlock` zeigt alle Verschiebe-Flächen;
*Allgemein → Werkzeuge → Positionen zurücksetzen* oder `/zyui reset` stellt alles zurück.

**Im Kampf lässt sich nichts verschieben oder ändern.** Blizzard sperrt geschützte Rahmen (Einheitenknöpfe,
Klick-Zauber) im Kampf. ZyborcUI holt solche Änderungen direkt nach dem Kampf nach.

**Leben oder Mana zeigt im Kampf nur Text/Prozent, oder eine Zahl wirkt „eingefroren“.** Das sind die geheimen
Werte von WoW Forever: Addons dürfen sie anzeigen, aber nicht damit rechnen. Die Anzeige übernehmen Blizzards Elemente.

**Ich will für einen Teil Blizzards Optik zurück.** Modul ausschalten (*System → Module*) oder die Fenster-Gruppe
(*Oberfläche → Fenster*). Das wirkt sofort.

**Einstellungen sind nach einem Update weg.** Alle Profile liegen in
`WTF/Account/<Account>/SavedVariables/ZyborcUI.lua`. Vor großen Änderungen sichern; das Profil zusätzlich als Text
exportieren (*Profile → Exportieren*).

**Ich habe einen Fehler gefunden.**
1. Lua-Fehler sichtbar machen: `/console scriptErrors 1`.
2. *System → Info* öffnen – das **Fehlerprotokoll** hat einen Knopf *Kopieren*; oder `/zyui status`.
3. Auf [GitHub Issues](https://github.com/zyborc/ZyborcUI/issues) melden – mit dem kopierten Text, was du gemacht
   hast und wenn möglich einem Screenshot.

**Ich komme von ForeverUI.** ZyborcUI ist dasselbe Addon unter neuem Namen. `/fui` funktioniert weiter.

## 17. Stand: was getestet ist

ZyborcUI wird täglich in WoW Forever gespielt und weiterentwickelt (offene Welt, Dungeons). Zur Transparenz:

- **Im Spiel bestätigt:** Eigen- und Zielrahmen, Auren im Kampf, Zauberleisten, Namensplaketten,
  Einstellungsfenster, Layouts, Profile, Taschen, Charakterfenster, Questbuch und Weltkarte, Tooltips, Menüs,
  Chatfenster, Dialog-Modus, Schadensmesser.
- **Bisher weniger getestet:** Schlachtzugsrahmen in einem vollen Schlachtzug, Boss-Rahmen in echten Begegnungen,
  Klick-Zauber in größeren Gruppen, Bestzeiten der Kampfleiste, das Flüsterfenster. Rückmeldungen von
  Schlachtzüglern und Heilern sind sehr willkommen.

---

*ZyborcUI ist quelloffen unter der [GPL-3.0](../LICENSE). Schriften: Noto Sans/Noto Sans Mono (SIL OFL 1.1).
Flugzeiten: [InFlight](https://github.com/LudiusMaximus/InFlight) (MIT).*
