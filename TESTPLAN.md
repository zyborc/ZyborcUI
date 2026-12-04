# ZyborcUI – Testplan

Stand 04.12.2026 (0.22.0). Der ausführliche Plan für 0.12–0.21.1 (Blöcke A–P, 0.20, Questbuch) steht in der Git-Geschichte
dieser Datei. Hier steht nur noch, was offen ist, plus ein kurzer Check vor jedem Release.
Rückmeldung je Punkt: **ok** / **Fehler (Text oder Screenshot)**; danach werte ich `ZyborcUIDB` aus.

## Vorbereitung
- [ ] `/console scriptErrors 1` (Lua-Fehler sichtbar).
- [ ] Neue Dateien oder TOC geändert → Client neu starten, sonst `/reload`.
- [ ] Nach dem Test: `/zyui status` bzw. Info → Fehlerprotokoll ansehen.

## Neu in 0.21.5 ✔ (04.12., laut Nutzer getestet)
- [x] Zielmarkierung (Totenkopf, Stern …) auf Ziel und auf dich setzen → Symbol mittig auf der Oberkante von Ziel- und
      Eigenrahmen. Auch in einer Instanz (dort ist die Zahl geheim). Rahmen → „Zielmarkierung (Totenkopf usw.)“ aus → weg.
- [x] ToT-Chip: schmaler Lebensbalken unter dem Namen + Prozent rechts, Farbe wie der Zielrahmen; im Kampf läuft er mit.
      Zielrahmen → Ziel des Ziels → „Leben anzeigen“ aus → Chip nach dem Kampf wieder schmal.
- [x] Tasche: Quest-Gegenstand, den eine aktive Quest braucht → Haken oben rechts; Gegenstand, der eine Quest startet → „!“;
      alter Quest-Gegenstand ohne Quest → „×“. Tooltip nennt die Quest. „Quest-Gegenstände markieren“ aus → weg.
- [x] Chatfenster in einer Instanz im Kampf: lange, umgebrochene Meldungen überlappen nicht, Uhrzeit in eigener Spalte,
      Mausrad blättert, „Neue Nachrichten“ erscheint beim Hochblättern.
- [x] Eingabeverlauf: `/tar Name` eingeben, danach Pfeil hoch → `/tar` wird übersprungen (einmalig Hinweis im Chat),
      andere Zeilen kommen normal.

## Neu in 0.22.0 – Begleiter-Rahmen (/reload reicht, keine neue Datei)
- [ ] Mit Begleiter (Jäger/Hexer, sonst Vorschau): schmaler Rahmen direkt unter dem Eigenrahmen mit Name, Leben,
      Ressource (Fokus/Mana); Blizzards Begleiterrahmen ist weg. Begleiter wegschicken → Rahmen verschwindet, rufen → kommt.
- [ ] Linksklick wählt den Begleiter an, Rechtsklick öffnet sein Menü; Tooltip beim Überfahren.
- [ ] Im Kampf: Leben/Ressource laufen mit, Debuffs am Begleiter unten rechts im Balken.
- [ ] Jäger: farbiges Kästchen oben rechts (grün/gelb/rot = Zufriedenheit). Fehlt es → bitte melden (Wert dann geheim
      oder Forever hat keine Zufriedenheit mehr).
- [ ] `/zyui unlock`: Vorschau „Begleiter“ unter dem Eigenrahmen, Koordinaten zeigen „am Eigenrahmen“. Eigenrahmen
      verschieben → Begleiter wandert mit. Begleiter wegziehen (oder Pfeiltaste) → bleibt frei an seinem Platz.
- [ ] Fokus, Boss & Begleiter → „Wieder an den Eigenrahmen hängen“ → springt zurück; „Am Eigenrahmen“ Darüber /
      Links daneben und „Abstand“ wirken sofort. Layout übernehmen → Begleiter hängt wieder am Eigenrahmen.
- [ ] „Blizzard-Begleiterrahmen ausblenden“ aus (bzw. „Begleiter-Rahmen“ aus) → Blizzards Begleiterrahmen ist sofort
      wieder da, auch wenn Blizzards Eigenrahmen ausgeblendet ist.
- [ ] Hexer: „Zauberleiste“ an → Zauber des Wichtels unter dem Rahmen.

## Neu in 0.22.0 – weitere Punkte (/reload reicht)
- [ ] Bestand je Charakter: mit Zybobanko Bank und Post öffnen, Taschen ansehen; dann mit Zyborc über einen Gegenstand
      fahren, den Zybobanko hat → Zeile „Zybobanko 20 (Bank 15, Taschen 5)“ in Klassenfarbe, bei mehreren „Gesamt“.
      Hat nur der aktuelle Charakter ihn → keine Zeile. Tooltips & Menüs → „Bestand deiner Charaktere“ aus → weg.
- [ ] Info → „Andere Addons“: „Kein Addon erkannt …“ (bei deinen Addons ist keins auf der Liste). Optional: Baganator
      kurz laden → beim Login Meldung im Chat, Taschen-Sortierung aus, Knopf „Taschen wieder an“ schaltet sie zurück.
- [ ] Info → „Fehlerbericht kopieren“: Fenster mit Version, Client, Klasse, „Module aus“, „Andere Addons“, Fehlern.
- [ ] Kampfleiste → „Bestzeiten“: Liste deiner Bosse mit Bestzeit/Siegen/Wipes; „Bestzeiten löschen“ (zweimal klicken).

## Neu in 0.22.0 – Bank in Abschnitten (/reload reicht)
- [ ] Bank öffnen: Gegenstände in denselben Abschnitten wie die Tasche (Überschriften, Sortierung, freie Plätze als ein
      Feld mit Zahl); Fenster wächst bei vielen Abschnitten nach unten, Taschenplätze/Kosten unten bleiben frei.
- [ ] Gegenstand aus der Bank nehmen (Rechtsklick), hineinlegen, innerhalb der Bank ziehen → ordnet sich neu, kein
      „Aktion blockiert“. Mehr als 88 Plätze: Seitenreiter rechts wechseln → jede Seite für sich gruppiert.
- [ ] Bank-Suche dunkelt Nicht-Treffer ab wie vorher.
- [ ] Taschen sortieren → „Bank ebenfalls gruppieren“ aus → Blizzards Raster (8 Spalten) sofort zurück; wieder an → Abschnitte.
- [ ] Bestand je Charakter: nach Bankbesuch zeigt der Tooltip „Bank n“ (Bank wird jetzt über die Bankfächer gezählt).

## Neu in 0.22.0 – Kleinigkeiten (/reload reicht)
- [ ] Infoleiste: Kachel „EP“ (zuerst %, nach einer Minute mit Erfahrung „EP 12k/h“); Tooltip mit Stufe, Rest, Ausgeruht,
      Sitzung, EP pro Stunde, Stufenaufstieg in …; Klick beginnt neu. Auf Höchststufe verschwindet die Kachel.
- [ ] Kampfleiste beim Dungeonboss mit Bestzeit: neben der Zeit „−0:12“ grün, nach Überschreiten „+0:03“ rot.
- [ ] Flug auf bekannter Strecke: „→ Ziel  an 14:32“. Flug → „Ankunftszeit anzeigen“ aus → nur Ziel.
- [ ] Gruppe: Zielmarkierung auf ein Mitglied → Symbol mittig oben auf seinem Rahmen (auch Schlachtzug, Fokus, Boss, Begleiter).
- [ ] Bereitschaftscheck: Sanduhr, dann Haken/Kreuz je Mitglied; ~8 s nach dem Ende weg. Schalter je Gruppe/Schlachtzug.
- [ ] Chat: jemand schreibt deinen Namen in Gilde/Gruppe → Name in Akzentfarbe (Links bleiben anklickbar);
      „Ton, wenn dich jemand nennt“ an → Ton, einmal pro Nachricht. Eigene Nachrichten unverändert.
- [ ] Jäger: Begleiter wird unglücklich → Chatmeldung + rote Bildschirmmeldung + Ton (einmal).
- [ ] Info: „Zustand der Module“ mit an/aus und Fehlerzahl, „Speicher von ZyborcUI“; „Speicher aufräumen“ meldet vorher/nachher.
- [ ] `/zyui setup`: Schritt „Taschen & Chat“ (Taschen, Bank, Bestand, Chatfenster, Name, erkannte Addons), bei
      „Rahmen“ der Begleiter-Rahmen; alles wirkt sofort.

## LightStep 0.21.0 (/reload reicht)
- [ ] `/lstep report`: Fenster mit Bericht, Text markiert, Strg+C kopiert, Esc schließt. Im Kampf auch fehlerfrei.
- [ ] `/lstep state` gibt wie vorher den Zustand im Chat aus.

## Kurzcheck vor jedem Release (~10 Minuten)
- [ ] Login ohne Lua-Fehler, „Was ist neu“ zeigt die neue Version.
- [ ] Eigen-/Zielrahmen, Zauberleiste des Ziels, Auren am Ziel – im Kampf.
- [ ] Namensplaketten im Kampf (Leben, Ziel-Rand, deine Debuffs).
- [ ] Tasche öffnen, Gegenstand benutzen, beim Händler verkaufen; Trank im Kampf aus der Tasche.
- [ ] Chatfenster: Gilde/Flüstern lesen und schreiben, Gegenstands-Link anklicken, Webadresse anklicken.
- [ ] Flüsterfenster öffnet bei neuer Nachricht, Antworten per Enter.
- [ ] NPC ansprechen (Dialog-Modus), Quest annehmen und abgeben.
- [ ] `/zyui`: eine Option umschalten (wirkt sofort), Suche (Strg+F), Modul aus/an.
- [ ] `/zyui unlock`: Rahmen verschieben, `/zyui lock`.
- [ ] Englischer Client: neue Texte englisch (vorher `python3 ../tools/check_locale.py`).

## Braucht Gruppe/Instanz
- [ ] **Schlachtzug**: Rahmen nach Gruppe sortiert, Blizzard-Schlachtzugsrahmen weg, Klick-Zauber, Debuffs, Reichweite
      (blasser außer Reichweite), Rollen. Mitglied kommt im Kampf dazu → nach dem Kampf richtig einsortiert.
- [ ] **Dungeonboss**: Boss-Rahmen rechts mit Leben und Zauberleiste (gold = unterbrechbar, grau = nicht), Klick = anwählen.
      Kampfleiste zeigt Boss-Leben %, Boss-Zauber und danach „SIEG“ / „WIPE“ mit Versuch und Bestzeit.
- [ ] **Namensplaketten**: Gegner unter 20 % → rote Füllung (Hinrichten) im Kampf; Gegner zaubert → Zauberleiste unter
      der Plakette; Aggro in der Gruppe → Rand gelb/rot; viele Gegner → Plaketten stapeln, auch wenn sie im Kampf erscheinen.
- [ ] **Gruppe**: Pull-Knopf bzw. `/zyui pull 5` als Anführer → Countdown bei allen.

## Noch nie ausdrücklich bestätigt (bei Gelegenheit)
- [ ] Minikarte: kleiner Knopf / Addon-Fach-Eintrag (Links = Einstellungen, Rechts = Verschieben).
- [ ] Profil je Spezialisierung: zweites Profil einer Spezialisierung zuordnen, wechseln → Profil wechselt.
- [ ] Einrichtung (`/zyui setup`): alle Schritte, Layout-Kacheln wirken sofort, Porträt-Vorschau.
- [ ] Layouts: Karte übernehmen, „Zurück“, eigenes Layout speichern und löschen.
- [ ] Taschen: Bearbeiten-Modus (Abschnitte ziehen, –/+ Spalten), eigener Abschnitt „Aus der Tasche wählen“, Reagenztasche
      (Umschalt+B zeigt Blizzards Reagenzfenster NICHT zusätzlich).
- [ ] Chat-Reiter-Editor (Rechtsklick auf Reiter): Name, Symbol, Nachrichtenarten, Kanal beitreten/verlassen.
- [ ] Kampf-Reiter im Chatfenster zeigt Zeilen aus Blizzards Kampflog (`global.status.combatLogFeed` = ok gemessen).
- [ ] Fenster am Titel ziehen (Charakter, Tasche, Zauberbuch), Alt+Rechtsklick setzt zurück.
- [ ] Automatik (Graues verkaufen, Reparieren) – nur falls du dein eigenes Verkaufs-Addon mal abschaltest.

## Belegt durch SavedVariables (03.12.)
Begegnungen werden mit Sieg/Bestzeit gespeichert (`global.encounters`), Flugzeiten gemessen (`global.flights`),
Gruppen-Reichweite über den geheimen `UnitInRange`-Weg (`global.status.range`), Bedrohung lesbar, Plaketten-Stapeln
Weg „A“, Zielmarkierung in Instanzen über das Sprite-Sheet. Fehlerprotokoll: nur ein alter Fehler aus 0.20.0
(Schadensmesser, Rahmengröße geheim) – seit `SafeSize` nicht wieder aufgetreten.

## Bekannte Unsicherheiten
- Fenster-Baukasten erkennt Vorlagen automatisch; neue oder selten geöffnete Fenster können Lücken oder doppelte Rahmen haben.
- Textmaße und Positionen eigener Texte sind in Instanzen geheim – überall, wo ZyborcUI Höhen aus Text ableitet, wird geschätzt.
- Blizzard ändert Forever-Fenster mit Patches (z. B. Chat-Filter nach ChatFrameUtil verlegt) → nach jedem Patch Kurzcheck.
