# ZyborcUI 0.12–0.15 – Testplan

Wir gehen die Blöcke der Reihe nach durch. Nach jedem Block kurz melden: **ok** / **Fehler (Text oder Screenshot)**.
Ich werte dann `ZyborcUIDB` (SavedVariables) aus und bessere nach.

## Vorbereitung
- [ ] **Client komplett neu starten** (9 neue Dateien – `/reload` reicht nicht).
- [ ] `/console scriptErrors 1` (Lua-Fehler sichtbar).
- [ ] `/zyui dev` einschalten → ZyborcUI speichert beim ersten Einkleiden den Aufbau der Fenster (Menü, Buffs,
      Questtracker, Dialoge …). Damit kann ich gezielt nachbessern. Am Ende wieder `/zyui dev`.
- [ ] Beim Einloggen: Meldung „Aktualisiert auf 0.12.0 – was neu ist: /zyui neu“? `/zyui neu` öffnet die Seite.

## A – Rechtsklick-Menüs ✔ (23.11.)
- [ ] Rechtsklick auf deinen Eigenrahmen, auf ein Ziel (Spieler), auf einen Namen im Chat, auf einen Freund.
      Menü dunkel mit Akzent-Linie oben, Schrift Noto Sans, Hover-Zeile golden?
- [ ] Unten im Menü Abschnitt **ZyborcUI**: „Namen kopieren“ → Fenster mit markiertem Namen, Strg+C, Esc schließt.
- [ ] „Wer ist …?“ (Ergebnis im Chat / Wer-Fenster), „Als Freund hinzufügen“, „In die Gilde einladen“ (nur mit Rechten).
- [ ] Ein Auswahlfeld (Dropdown) in einem Blizzard-Fenster öffnen – auch dunkel?
- [ ] Im Kampf Rechtsklick auf einen Rahmen: Menü erscheint fehlerfrei.

## B – Tooltips ✔
- [ ] Maus über Gegenstand in der Tasche: flache Fläche, Rand in Qualitätsfarbe, Zeile „Gegenstandsstufe X“
      (nicht doppelt, falls Blizzard sie schon zeigt).
- [ ] Maus über Spieler: Rand in Klassenfarbe, Zeile „Ziel: …“ (bei dir: „DICH“ rot). Über NPC: Gesinnungsfarbe.
- [ ] `/zyui` → Tooltips & Menüs → Position „An der Maus“ und „Fester Platz“ (mit `/zyui unlock` verschieben).
- [ ] „Zauber- und Gegenstands-ID“ an/aus; Schrift größer/kleiner.
- [ ] Im Kampf über Gegner/Gruppe fahren: keine Lua-Fehler (Einheiten-Daten können geheim sein).

## C – Buffs, Dialoge, Questtracker ✔
- [ ] Eigene Buffs oben rechts: eckige Symbole mit dünnem Rahmen, Restzeit in Mono-Schrift.
- [ ] Esc-Spielmenü, eine Bestätigung (z. B. Gegenstand zerstören → abbrechen), Bereitschaftscheck, Würfelfenster
      (Gruppenbeute) – dunkel mit Akzent-Linie, Knöpfe flach, alles klickbar?
- [ ] Questtracker: Kopfzeilen golden mit feiner Linie, Fortschrittsbalken flach.
- [ ] Fehlertext oben („Ziel ist außer Reichweite“) in Noto Sans.

## D – Fenster-Baukasten ✔ (erster Eindruck)
Jedes Fenster einmal öffnen, auf Lesbarkeit und funktionierende Knöpfe achten:
- [ ] Freunde (O): Reiter, Liste mit Klassenfarbe + Stufe + Zone, Wer-Liste, Schlachtzug-Reiter.
- [ ] Gilde/Communities, Kanäle.
- [ ] Beruf (z. B. Erste Hilfe/Kochen), Lehrer.
- [ ] Händler, Post (Posteingang + Senden), Quest-Dialog/Gossip, Handel, Bank, Auktionshaus.
- [ ] Zauberbuch, Talente, Makros.
- [ ] Weltkarte (M): dünner Rand, Karte normal sichtbar, Schließen/Vergrößern gehen.
- [ ] Gruppensuche, PvP, Sammlungen, Erfolge, Kalender, Inspizieren, Anprobe.
- [ ] Ein Fenster im Kampf öffnen → wird erst nach dem Kampf eingekleidet, keine Fehler.
- [ ] `/zyui` → Fenster: einzelne Häkchen aus → Fenster wird sofort wieder Blizzard-Optik.

## E – Chat 2.0 ✔ (inkl. Eingabeverlauf mit Pfeiltasten)
- [ ] Gildenchat zeigt `[G]`, Gruppe `[P]`, Flüstern `[W]`, Handelskanal `2. T`/`2. H` (je nach Sprache).
- [ ] Link posten (z. B. `https://wowhead.com`): golden, Klick → Kopierfenster.
- [ ] Maus über Chat: oben rechts Knopf „≡“ → Chat kopieren (Fenster mit Text).
- [ ] Zeitstempel einschalten, Format wechseln; wieder aus → Blizzards Einstellung von vorher.
- [ ] `/reload` → letzte Zeilen erscheinen grau mit „— Verlauf vor dem Neuladen —“. Zweites `/reload`: Verlauf noch da.
- [ ] Mausrad mit Umschalt (ganz nach oben/unten), mit Strg (3 Zeilen).
- [ ] Pfeiltasten in der Eingabezeile ohne Alt; nach Flüstern bleibt die Eingabe im Flüstern.
- [ ] Ton bei eingehendem Flüstern; „Chat-Knöpfe nur bei Maus darüber“.

## F – Schlachtzug, Fokus, Boss – Vorschau + Fokus ✔; offen: echter Schlachtzug, Dungeonboss
- [ ] `/zyui` → Schlachtzug → „Vorschau an/aus“: 20 Beispiel-Mitglieder in 4 Spalten. Größe, Abstände, Sortierung,
      „Gruppen als Zeilen“ live.
- [ ] Echter Schlachtzug: Rahmen nach Gruppe sortiert, Blizzard-Schlachtzugsrahmen weg, Gruppenrahmen ausgeblendet.
      Klick-Zauber auf Mitglieder, Debuffs, Reichweite, Rollen.
- [ ] Mitglied kommt im Kampf dazu → erscheint auf freiem Platz, nach dem Kampf richtig einsortiert.
- [ ] Fokus setzen (`/focus`): ZyborcUI-Fokusrahmen mit Leben, Name, Zauberleiste, eigenen Debuffs.
      Blizzard-Fokusrahmen weg.
- [ ] Boss-Kampf (Dungeonboss): Boss-Rahmen rechts, Zauberleiste gold/grau, Klick = anwählen (keine Heilung).
- [ ] `/zyui unlock`: Vorschau Fokus + 3 Bosse mit laufender Beispiel-Zauberleiste, verschiebbar.

## G – Infoleiste, Automatik, AFK – Kacheln (sicherer Klick), Gold-Tooltip, AFK ✔; Automatik: Nutzer hat eigenes Verkaufs-Addon
- [ ] Infoleiste oben Mitte: Gold, Rüstung %, Taschen frei/gesamt, Freunde, Gilde, FPS/ms, Uhr.
      Tooltips (Gold je Charakter, Haltbarkeit je Teil, Freundes-/Gildenliste, Addon-Speicher) und Klicks.
- [ ] Kacheln einzeln aus, Breite/Höhe ändern, verschieben (`/zyui unlock`).
- [ ] Automatik einschalten → Händler: Graues wird verkauft, Reparatur (mit Gildenbank, falls erlaubt), Meldung im Chat.
- [ ] Schnelles Plündern (mit automatischem Plündern).
- [ ] AFK-Bildschirm: `/afk` → Leiste unten mit Name, Uhr, Zeit; Kamera dreht. Klick/Bewegung beendet.

## H – Komfort – /zyui kb, Raster, Profilseite ✔; offen: Minikarten-Knopf, Profil je Spezialisierung
- [ ] `/zyui kb`: Maus über Aktionsknopf → goldener Rahmen + Tooltip mit Taste; Taste drücken (auch mit Umschalt/Strg)
      → Belegung gesetzt; Entf löscht; Esc beendet („gespeichert“). Mausrad/Maustaste 4/5 belegen.
- [ ] `/zyui unlock`: Raster über dem Bildschirm (goldene Mittellinien). Komfort → Rastergröße, „am Raster einrasten“
      → Rahmen springen beim Loslassen aufs Raster.
- [ ] Profile → „Profil je Spezialisierung“: zweites Profil anlegen, einer Spezialisierung zuordnen, Spezialisierung
      wechseln → Profil wechselt (Chat-Meldung).
- [ ] Addon-Fach an der Minikarte (falls vorhanden): ZyborcUI-Eintrag, Links = Einstellungen, Rechts = Verschieben.
- [ ] Kleiner „F“-Knopf unten links in der Minikarte.
- [ ] Einrichtungs-Assistent (`/zyui setup`): neue Schritte „Gruppe & Schlachtzug“ und „Chat, Tooltips, Komfort“.

## I – Module aus/an (alles live, ohne /reload) ✔
- [ ] `/zyui` → Module: Tooltips, Menüs, Infoleiste, Automatik, Schlachtzug, Fokus/Boss einzeln aus und wieder an.
- [ ] Englischer Client: alle neuen Texte englisch.

## J – Namensplaketten (0.13) – Grundlage ✔ (Stil B, keine Doppel-Plakette); offen: Execute, Zauberleiste
- [ ] Gegner in der Nähe: flacher Lebensbalken, Name links, Stufe rechts (Farbe nach Schwierigkeit, „+“ für Elite),
      Prozent rechts im Balken. Blizzards eigene Plakette unsichtbar (kein doppelter Balken).
- [ ] Ziel anklicken: goldener Rand, übrige Plaketten leicht abgeblendet.
- [ ] Gegner unter 20 %: Füllung wird rot (Execute) – auch im Kampf.
- [ ] Gegner zaubert: Zauberleiste unter der Plakette, gold = unterbrechbar, grau mit Schild = nicht.
- [ ] Deine Debuffs (z. B. Richturteil/Weihe) über der Plakette mit Restzeit.
- [ ] Zielmarkierung setzen (Totenkopf): Symbol links neben dem Balken.
- [ ] Bedrohung: in einer Gruppe Aggro ziehen → Rand gelb/rot? (Falls nie: im Kampf geheim – ZyborcUI merkt
      sich das in `ZyborcUIDB.global.status.nameplateThreat`.)
- [ ] `/zyui` → Namensplaketten: Breite, Höhe, Texte, Execute-Grenze, Debuffs live; Modul aus → Blizzards Plaketten zurück.
- [ ] Klicks auf die Plakette (anwählen, Rechtsklick-Menü) funktionieren weiter.

## K – Kampfleiste (0.14, neue Datei → Client-Neustart)
- [ ] `/zyui unlock`: Kampfleiste oben links sichtbar („BEREIT“, 0:00, „Beispiel-Boss“), verschiebbar.
- [ ] Gegner angreifen: Chip „KAMPF“ rot, Zeit läuft; nach dem Kampf „Letzter Kampf 0:42“, Leiste verschwindet nach
      dem Nachlauf (draußen, Einstellung „Instanz + Kampf“).
- [ ] Pull-Knopf bzw. `/zyui pull 5` (in Gruppe als Anführer/Assistent): goldener Countdown-Balken; Rechtsklick bricht ab.
      Allein: Countdown nur in der Leiste (oder Blizzards eigener).
- [ ] Dungeonboss: Name rechts, Boss-Leben %, Boss-Zauberleiste; danach „SIEG“ grün bzw. „WIPE“ rot, darunter
      „Versuch N · Bestzeit m:ss“.
- [ ] `/zyui` → Kampfleiste: Wann zeigen, Nachlauf, Breite, Boss-Leben/-Zauber, Pull-Knopf live.

## L – Dialog-Modus (0.15, neue Datei → Client-Neustart)
- [ ] `/zyui unlock`: Beispiel-Dialog unten in der Mitte, verschiebbar; `/zyui lock` blendet ihn aus.
- [ ] NPC ansprechen: unser Dialog statt Blizzards Gesprächsfenster (kein Aufblitzen, keine unsichtbaren Klickflächen
      links). NPC-Kopf, Name, Text fließt ein; Optionen nummeriert mit Questlevel; 1–9 wählt, Klick geht auch.
- [ ] Quest annehmen: Text seitenweise (Punkte oben rechts), Leertaste weiter, Rücktaste zurück, „Überspringen“;
      letzte Seite mit ZIELE und Belohnungen (Qualitätsrand, Tooltip). Leertaste = Annehmen, Esc = Ablehnen/Schließen.
- [ ] Quest abgeben: Fortschritt mit BENÖTIGT „3 / 3“ grün; Weiter; Belohnung wählen (1–9 oder Klick, Goldmünze am
      wertvollsten), Leertaste = Abschließen.
- [ ] Tippen im Chat während des Dialogs: Tasten gehen normal an den Chat/das Spiel (nur Leertaste/1–9/Rücktaste
      werden abgefangen, solange der Dialog offen ist und der Chat nicht fokussiert ist).
- [ ] Modul aus (`/zyui` → Module): Blizzards Fenster sofort wieder normal.

## M – Wünsche vom 26.11. (0.16, kein Neustart nötig – /reload)
- [ ] Namensplaketten: Quest-Gegner (töten oder Quest-Gegenstand) mit Quest-Symbol links + „3/10“; erledigte Ziele ohne.
- [ ] Namensplaketten stapeln sich in Gruppen statt zu überlappen (außerhalb des Kampfs eingestellt).
- [ ] Dialog-Modus: nach dem Login keine Warnung „experimentell“ mehr; nach jedem Gespräch Zoom zurück und
      Oberfläche wieder da (auch bei schnellem Weiterklicken, Händler, Flugmeister).
- [ ] Erfahrungsleiste in 20 Kästen.
- [ ] Flüstern im Chat wieder in Blizzards Farbe, auch der Verlauf nach /reload.
- [ ] Flüsterfenster: bei neuer Nachricht öffnet es sich (nicht im Kampf), links Gespräche mit Bild/Zähler, rechts
      Sprechblasen (eigene rechts), Antworten per Enter. `/zyui w`.
- [ ] Flugleiste: Ziel + verstrichene Zeit beim ersten Flug, ab dem zweiten Flug dieselbe Strecke Restzeit + Balken.
- [ ] Tasche: Gegenstände aus Ausrüstungs-Sets mit kleinem Set-Symbol unten links.

## N – Modernes Chatfenster (0.17, neue Datei → Client-Neustart)
- [ ] Blizzards Chat ist weg, stattdessen unser Fenster unten links: Leiste links (Alle, Umgebung, Gilde, Gruppe,
      Kanäle, Flüstern, System), Zähler an Reitern mit Ungelesenem.
- [ ] Nachrichten nach Absender gruppiert: Klassensymbol, Name in Klassenfarbe, Kürzel ([G], [P], 2 …), Uhrzeit;
      mehrere Nachrichten hintereinander unter einem Kopf.
- [ ] Enter öffnet Blizzards Eingabezeile unter dem Fenster; Slash-Befehle, /g, /w usw. funktionieren.
- [ ] Links (Gegenstände, Spieler, Quests) anklickbar; Spielername anklicken = Flüstern/Menü.
- [ ] Hochscrollen → Knopf „Neue Nachrichten ↓“; Umschalt+Mausrad = ganz nach oben/unten.
- [ ] Größe über die Ecke unten rechts, Platz mit /zyui unlock; nach /reload sind die letzten Nachrichten (blasser) da.
- [ ] Modul aus (Karte & Chat → „Modernes Chatfenster“) → Blizzards Chat sofort zurück.
- [ ] Systemmeldungen, Beute, Erfahrung unter „System“; Kampflog seit 0.18 im Reiter „Kampf“.

## O – Chat-Reiter, Einklappen, Flüsterfenster, Dialog-Tasten (0.18, /reload reicht)
- [ ] „All“ zeigt keine Handels-/Allgemein-Kanäle, keine Beute und keine „No player named …“-Flut mehr.
- [ ] Rechtsklick auf einen Reiter → Fenster „Reiter einstellen“ rechts daneben: Name ändern, Symbol wählen,
      Nachrichtenarten an/aus wirken sofort; Kanäle einzeln anhaken; „Beitreten“ mit Kanalname, „Verlassen“.
- [ ] „+“ unten in der Leiste legt einen neuen Reiter an; „Hoch“/„Runter“ ordnet um, „Löschen“, „Standard“ setzt alles zurück.
- [ ] Addon-Einstellungen → Seite „Chat-Reiter“: Symbol oben wählen, alles wie im Reiter-Fenster einstellbar.
- [ ] Battle.net-Freund geht on/offline → lesbarer Text unter „System“ (nicht mehr „FRIEND_OFFLINE“).
- [ ] Reiter „Kampf“: zeigt die Zeilen aus Blizzards Kampflog (nach einem Kampf prüfen). Leer = bitte melden.
- [ ] „–“ oben rechts klappt das Chatfenster zur schmalen Leiste (Eingabezeile bleibt darunter), Klick klappt auf;
      neue Nachrichten zeigen „n neu“. Im Kampf bleibt es offen (nur das Flüsterfenster klappt dann ein).
- [ ] Flüsterfenster: Ecke unten rechts zieht die Größe; Schriftgröße/Deckkraft unter Karte & Chat → Flüsterfenster.
- [ ] Flüsterfenster: „–“ im Kopf klappt ein (im Kampf automatisch), × beim Überfahren eines Gesprächs schließt es.
- [ ] Schalter „Fremde nicht automatisch öffnen“: Nachricht von Fremden öffnet nichts, landet aber mit Zähler in der Liste.
- [ ] Dialog: Tab springt ans Textende; Leertaste kurz = weiter; Leertaste halten füllt den Hauptknopf und nimmt an /
      schließt ab; weiter halten erledigt das nächste Fenster ebenso; bei Belohnungswahl hält es an.

## P – Knopf-Sammler, Charakter-Seitenreiter, Talent-Reiter (0.19, /reload reicht)
- [ ] Minikarte: goldene Kachel „•••“ am linken Kartenrand (ziehbar rund um die Karte, Platz bleibt nach /reload); die
      Addon-Knöpfe am Kartenrand (Questie, TomTom, ZyborcUI …) sind weg.
- [ ] Klick auf „•••“ → Schublade neben dem Knopf (Seite mit mehr Platz) mit allen Knöpfen, die funktionieren wie vorher; schließt sich,
      wenn die Maus 1,5 s weg ist. Fehlt ein Knopf oder ist ein Blizzard-Teil drin → Name melden.
- [ ] Schublade als Liste wie Blizzards Addon-Fach („9“): Name + Symbol je Addon, Überfahren zeigt den Tooltip des Addons,
      Links-/Rechtsklick wirken wie am Original-Knopf, danach schließt die Liste. Nach „sammeln“ aus wieder rund am Kartenrand.
- [ ] Karte & Chat → Minikarte → „Addon-Knöpfe sammeln“ aus: Knöpfe kehren an den Kartenrand zurück.
- [ ] Charakterfenster: Seitenreiter rechts bündig untereinander, aktiver mit Goldrand, Hover nur Goldrand (keine Blizzard-Grafik).
- [ ] Talentfenster: „Primary“/„Secondary“ als normale Reiter ohne dunkle Kästen.
- [ ] NEUE DATEI Bags.lua → Client neu starten. Kombinierte Tasche: Abschnitte mit Überschrift (Quest, Sets, Ausrüstung,
      Tränke, Essen & Trinken, Erze …), freie Plätze als ein Feld mit Zahl (Gegenstand darauf ablegen geht).
- [ ] Benutzen/Rechtsklick, Ziehen, beim Händler verkaufen, Trank im Kampf aus der Tasche → wie gewohnt, kein Fehler.
- [ ] Beute aufheben, Gegenstand verschieben → Tasche ordnet sich neu, Höhe passt (nichts überlappt Gold/Suche).
- [ ] Einstellungen → „Taschen sortieren“: Sortierung, Überschriften, Abschnitte an/aus, Hoch/Runter wirken sofort.
      „Taschen gruppieren“ aus → Blizzards Anordnung zurück. Fehler landen in global.status.bagsort.
- [ ] „Breite (Spalten)“ 6–24 und „Größe“ wirken sofort; Suchfeld passt sich der Breite an, Gold/Währungen nicht abgeschnitten.
- [ ] „Abschnitte nebeneinander (Raster)“: kleine Abschnitte stehen nebeneinander; in der Liste „Spalten“ bzw. „Zeilen“
      eintragen (Enter) → Abschnitt so breit/hoch, leer = automatisch; Überschriften werden bei schmalen Abschnitten gekürzt.
- [ ] Tasche: Knopf „Bearbeiten“ rechts neben der Suche → Goldrahmen um jeden Abschnitt; Rahmen ziehen und auf einen
      anderen fallen lassen (Goldlinie links/rechts) ordnet um; –/+ ändern Spalten, mit Umschalt Zeilen; A = automatisch;
      × schaltet den Abschnitt aus; Rechtsklick öffnet „Taschen sortieren“. „Fertig“ oder Tasche schließen beendet.
- [ ] Abschnittsliste: Griff (drei Striche) links ziehen → Goldlinie zeigt Ziel, Loslassen ordnet um (Tasche folgt sofort).
- [ ] Eigener Abschnitt: Arten-Schalter (z. B. Essen & Trinken + Tränke + Fläschchen) → diese landen im eigenen Abschnitt.
- [ ] Eigener Abschnitt → „Aus der Tasche wählen“: Fenster mit allen Taschen-Gegenständen + Suche, Klick = hinein (Goldrand),
      nochmal = heraus, Esc schließt.
- [ ] „Taschen sortieren“ → „Neuer Abschnitt“: Name eintippen, Gegenstand aus der Tasche auf „Gegenstand hierher ziehen“
      ziehen (Symbol erscheint, Klick entfernt), Namensteile „trank, elixier“ → Abschnitt erscheint in der Tasche mit diesen
      Gegenständen; Hoch/Runter verschiebt ihn, „Abschnitt löschen“ (zweimal klicken) entfernt ihn.

### P.x Reagenztasche in der gemeinsamen Tasche
- [ ] Mit Reagenztasche: „B“ öffnen → Reagenzien (Erze, Kräuter, Stoff …) stehen in ihren Abschnitten, leere Reagenzplätze zählen bei „Freie Plätze“ mit.
- [ ] Umschalt+B / Händler: Blizzards eigenes Reagenzfenster erscheint NICHT zusätzlich.
- [ ] Reagenz anklicken, ziehen, verkaufen, Tooltip; Rand/Stufe wie die übrigen Plätze; Suche dunkelt sie ab.
- [ ] „Reagenztasche einbeziehen“ aus → Blizzard-Verhalten wie vorher. Fehler stünden in ZyborcUIDB.global.status.bagReagent.

### P.y Chat-Links über Blizzards Klick-Code (Neustart nötig)
- [ ] Links im Chatfenster anklicken: Gegenstand, Beruf, Spieler (Links = Flüstern, Rechts = Menü), Kanal, Erfolg, Quest.
- [ ] Mauszeiger über Gegenstands-Link → Tooltip am Mauszeiger.
- [ ] `/run print(ZyborcUIHyperlinkHandler and "ok" or "fehlt")` → ok.

### P.z Fehlerbehebung, Fenster verschieben, Links ins Flüsterfenster (/reload reicht)
- [ ] Infoleiste: Klick auf Gold/Taschen öffnet die Tasche, Uhr öffnet den Kalender; danach Trank aus der Tasche im Kampf benutzen.
- [ ] Info-Seite: Abschnitt „Fehlerprotokoll“ (leer oder Einträge), „Kopieren“ öffnet Text, „Leeren“; `/zyui status` zeigt es auch.
- [ ] Chat- und Flüsterfenster direkt am Rand/Kopf ziehen (ohne /zyui unlock), Platz bleibt nach /reload.
- [ ] Charakterfenster, Tasche, Freundesliste, Zauberbuch am Titel ziehen; schließen + öffnen → bleibt am neuen Platz; zweites Fenster öffnen (z. B. Zauberbuch neben Charakter) → nichts springt zurück.
- [ ] Alt+Rechtsklick aufs Fenster → beim nächsten Öffnen Blizzards Platz. Komfort → „Fensterplätze zurücksetzen“.
- [ ] Flüsterfenster: Gegenstand/Erfolg/Beruf in einer Flüsternachricht → Qualitätsfarbe, Maus drüber = Tooltip, Klick öffnet ihn; {Stern} zeigt das Symbol.
- [ ] Flüsterfenster: ins Eingabefeld klicken, Umschalt+Klick auf angezogenen Gegenstand im Charakterfenster → Link steht im Feld. Dasselbe im Hauptchat (Enter, dann Umschalt+Klick).

### P.L Layouts und Einstellungsfenster (neue Datei Layouts.lua → Client-Neustart)
- [ ] /zyui: Seitenleiste in Gruppen (START, RAHMEN, …), Klick auf Gruppe klappt auf/zu, aktive Seite öffnet ihre Gruppe; Info-Seite unten erreichbar.
- [ ] /zyui → Layouts: 6 Karten mit Vorschau (Rechtecke grob an der richtigen Stelle). Karte anklicken → Rahmen springen sofort um, Karte „AKTIV“.
- [ ] „Zurück zum vorherigen Layout“ stellt den Stand davor her (auch eigene Verschiebungen).
- [ ] Heiler: Gruppe nebeneinander unten mittig, Schlachtzug in Zeilen; Minimal: ohne Porträt, Plaketten schmal, Karte rund.
- [ ] Eigenes Layout: verschieben (/zyui unlock), Name eingeben, Speichern → eigene Karte; Umschalt+Klick auf × löscht sie.
- [ ] /zyui unlock: Rechtsklick auf eine grüne Fläche öffnet die passende Einstellungsseite.
- [ ] /zyui setup: Schritt „Layout“ mit Auswahl, wirkt sofort.
- [ ] Ausgrauen: Zielrahmen → „Zauberleiste“ aus → Restzeit/Symbol/Höhe grau, Maus drüber = Hinweis; wieder an → normal. Ebenso Plaketten (Debuffs, Hinrichten), Dialog (Schreibmaschine, Zoom), Fokus/Boss (Rahmen aus).
- [ ] Ausrichtlinien: /zyui unlock, Eigenrahmen ziehen → schwache Linien in der Bildschirmmitte, goldene Linie bei Kante/Mitte gleich mit Zielrahmen oder Mitte; loslassen → rastet ein. Mit Alt: frei. Auch beim Chat-/Flüsterfenster.

### P.N Plaketten stapeln (Midnight-System)
- [ ] Mehrere Gegner nah beieinander: Plaketten stehen übereinander statt sich zu überdecken; „Abstand beim Stapeln“ vergrößert die Lücke.
- [ ] `/run print(C_CVar.GetCVar("nameplateStackingTypes"))` → nicht 0. Fehler stünden im Fehlerprotokoll (nameplates.bounds / nameplates.stacking).
- [ ] Plaketten, die im Kampf neu erscheinen, stapeln spätestens nach dem Kampf richtig (kein „Aktion blockiert“).

## Bekannte Unsicherheiten (bitte besonders darauf achten)
- Kontextmenü-Optik: Blizzards Menü-Aufbau ist nicht dokumentiert – ich blende Grafiken über ihren Atlas-Namen aus.
- Fenster-Baukasten erkennt Vorlagen automatisch; einzelne Fenster können Lücken oder doppelte Rahmen haben.
- Anklickbare Links nutzen Blizzards „addon“-Link-Typ – falls Forever ihn nicht kennt, kommt eine Fehlermeldung beim Klick.
- `UnitInRange` im Kampf (Reichweite der Gruppe/des Schlachtzugs) ist noch nicht gemessen.

## 0.20 – Neues Einstellungsfenster, Layouts, Einrichtung (ungetestet)
- [ ] **Client neu starten** (neue Dateien ConfigKit.lua und Media/*.tga).
- [ ] `/zyui`: Fenster mit runden Ecken und Schatten, Seitenleiste (Logo, Suche, Gruppen, Profil-Chip unten).
      Ecken sauber (keine Lücken/Nähte an den Rundungen), Texte gestochen scharf?
- [ ] Allgemein: Schalter gleiten beim Klick, Regler (Daumen rund, Füllung in Akzentfarbe, Zahl eintippen, Rechtsklick =
      Standard), Akzentfarbe als Farbkreise → alles färbt sofort um (Logo, Schalter, Navigation).
- [ ] Eigenrahmen: „Lebens-Text“ als Aufklappliste (Menü öffnet unter dem Feld, Klick daneben schließt), „Porträt“ als
      Segmente. Abhängige Optionen grau, solange ihr Schalter aus ist.
- [ ] Mausrad blättert die Seite (auch über Reglern), Leiste rechts ziehbar. Strg+F → Suche; Treffer direkt änderbar,
      Klick auf „Seite › Abschnitt“ springt hin und lässt die Option aufleuchten.
- [ ] Layouts: große Vorschau zeigt Rahmen, Aktionsleisten, Minikarte, Chat; Kachel anklicken = Vorschau wechselt,
      „Übernehmen“ wendet an, „Zurück“ holt den vorherigen Stand. Eigenes Layout speichern/löschen (× zweimal).
- [ ] Profile, Klick-Zauber (Aufklapplisten je Zeile), Taschen sortieren, Chat-Reiter, Info, Was ist neu: alles da?
- [ ] `/zyui setup`: Schritte links (Haken bei erledigten), Layout-Kacheln wenden sofort an, Größe/Akzent, Porträt-Vorschau
      zeigt 3D-Kopf, Bild und Klassensymbol, Fertig → Verschieben/Fixieren.
- [ ] Chat-Reiter (Einstellungen → Chat-Reiter): Editor als Karte in voller Breite, Reiter-Symbole oben (Rand = gewählt),
      Kästchen für Nachrichten in 3 Spalten, Kanäle mit „Verlassen“, Beitreten, Schriftgröße –/+, Pfeile/Löschen/Standard.
      Rechtsklick auf einen Reiter am Chatfenster: derselbe Editor als eigenes Fenster daneben.
- [ ] Flüsterfenster (/zyui w): runde Ecken, Rand sichtbar, Deckkraft mit Alt+Mausrad – keine hellen Streifen am Rand,
      Gesprächsliste als eingesetzte Fläche, Sprechblasen rund, Zähler als goldene Plakette, Einklappen (–/+) ok.
- [ ] Kopierfenster (Rechtsklick auf Spieler → Namen kopieren; Info → Fehlerprotokoll kopieren): neuer Stil, Strg+C, Esc.
- [ ] Modernes Chatfenster: runde Ecken, Rand als Linie, Reiterleiste als eingesetzte Fläche, aktiver Reiter in
      Akzentfarbe, Zähler-Plakette, „Neue Nachrichten“ als Pille, Einklappen (–) und eingeklappte Leiste (+).
      Eingabezeile darunter rund, Akzent-Rand beim Tippen.
- [ ] Blizzard-Fenster (Taschen, Charakter, Zauberbuch, Händler, Post, Freunde, Weltkarte …), Rechtsklick-Menüs,
      Bestätigungsdialoge, Tooltips: runde Ecken, feiner Rand, Schatten bei Fenstern. Keine Lücken/Nähte an den Ecken?
      Kleine Teile (Häkchen, Bildlaufleisten, Reiter) sauber, nichts „ausgefranst“?
- [ ] Dialog-Modus (NPC ansprechen, Quest annehmen/abgeben): runde Seite mit Schatten, runde Knöpfe, Optionen mit runder
      Hervorhebung, Belohnungen rund (gewählte mit Akzent-Rand), Leertaste halten → Linie füllt sich unten im Knopf.

## Questbuch 0.21.1 (Karte, Quest-Panel rechts – QuestMapFrame)
- [ ] `/reload` reicht (keine neue Datei). Questie aus. Karte mit `L` öffnen.
- [ ] Liste: Hintergrund nachtblau ohne Pergament-Rahmen/Filigran, Suchfeld und „Quests: x/40“ flach.
- [ ] Zonen-Köpfe („Feralas“): flacher Balken mit dünnem Rand, Rand beim Überfahren in Akzentfarbe, „–/+“ in Akzentfarbe,
      Auf-/Zuklappen geht.
- [ ] Quests: Stufenfarben wie vorher (Blizzard), Überfahren/Auswahl = schwache Akzentfläche statt gelbem Glow,
      Verfolgen-Kästchen grau mit Haken in Akzentfarbe, Klick auf Kästchen verfolgt/entfolgt. Ziele lesbar.
- [ ] Quest anklicken → Details: kein brauner Rahmen oben, „Back“ flach statt rot, Text hell, Überschriften golden.
- [ ] Belohnungen: „Rewards“ golden auf flacher Fläche, XP/Geld/Gegenstände als dunkle Kacheln neben dem Symbol,
      Wahl-Belohnung anklickbar. Abandon/Share/Untrack flach.
- [ ] Bildlauf in Liste und Details: dünne Leiste. Mehrmals öffnen/schließen, Zonen auf-/zuklappen: nichts springt zurück.
- [ ] Navigationsleiste oben (World › Kalimdor › Feralas): flacher Balken, Trenner „›“, Klick auf Stufe und ▼-Auswahl gehen,
      beim Wechseln der Zone kommen neue Stufen gleich im Stil. Überschriften in den Details in Noto Sans (auch im Quest-Dialog).
- [ ] `/zyui` → Fenster → Weltkarte aus: Questbuch wieder Blizzard-Optik (ohne /reload).
