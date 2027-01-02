# Bericht zur Version 0.5 – erste Testversion

## Das Wichtigste zuerst

- Tintania ist von Anfang bis Ende spielbar: fünf Orte, 239 Dinge zum Anmalen, eine Geschichte, ein Riese zum Auflachen, Speichern, Mehrspieler.
- **Roblox Studio konnte ich nicht selbst bedienen.** Auf meinem Rechner läuft es nicht, und mit deinem PC war ich nicht verbunden. Ich
  habe das Spiel deshalb als fertige Datei gebaut (`Tintania.rbxl`) und in einem nachgebauten Roblox getestet.
- Wie Licht, Klang und Laufgefühl im echten Roblox wirken, hat also noch niemand gesehen. Dafür gibt es eine kurze [Prüfliste](STUDIO_TEST.md).

## Was wurde erstellt?

| | |
|---|---|
| Name | **Tintania** – Bring die Farben zurück |
| Art des Spiels | gemeinsames Abenteuer: malen, erkunden, springen, sammeln |
| Für wen | etwa 8 bis 14 Jahre und Familien, Deutsch und Englisch |
| Kern | Was seine Farbe zurückbekommt, wacht auf und kann etwas |
| Aussehen | ausgeschnittenes Papier mit dicker Stiftlinie, erst grau, dann bunt |
| Stimmung | warm, lustig, ruhig; man kann nicht verlieren |
| Wohin es geht | Schritt für Schritt neue Orte mit eigener Kraft, siehe [ROADMAP.md](ROADMAP.md) |

## Welche Skripte wurden hinzugefügt?

92 Skripte mit rund 14.800 Zeilen:

- **Server (17):** Speichern, Spieler, Malen, Orte, Kleckse, Großer Klecks, Belohnungen, Geschichte, Atelier, Tintlinge, Seiten, Bewohner
- **Spieler (23):** Steuerung, Bewegung, Farben, Leben in der Welt, Effekte, Himmel, Klänge, Musik, Wegweiser, Kamera
- **Oberfläche (19 und ein Baukasten):** Startbild, Anzeigen, Atelier, Skizzenbuch, Aufgaben, Karte, Einstellungen, Meldungen
- **Gemeinsames (32):** alle Zahlen und Texte des Spiels, Hilfsbausteine
- dazu ein Ladebild

## Welche Objekte wurden erstellt?

- Fünf Orte mit eigenem Wahrzeichen: Stiftschloss, Sonnenblumenmühle, Ringel-Leuchtturm, Großer Ballon, Sternwarte
- 239 Dinge zum Anmalen, davon 30 mit einer Kraft (Trommeln, Flüsse, Öfen mit warmer Luft, Anlaufbahnen, Mondlampen, Blättertreppen)
- neun Bewohner, 15 Farbquellen, 20 versteckte Seiten, Meer, Berge, Wolken, ein Regenbogen
- zum Anziehen und Mitnehmen: 6 Pinsel, 6 Schirme, 8 Hüte, 12 Tintlinge, dazu die Kleckse
- zusammen rund 12.800 Bauteile. Kein fremdes Modell, kein Bild und kein Klang musste hochgeladen werden.

## Welche Systeme funktionieren?

Malen und Mischen, sechs Farbkräfte, Schirm, Aufblühen und Umblättern, Kleckse, Großer Klecks, Regenbogen, Geschichte, Tageswünsche,
Stufen, Atelier, Tintlinge mit Fähigkeiten, Seiten, Stempel, Karte mit Hinreisen, Gespräche, Speichern, Einstellungen, zwei Sprachen,
Steuerung mit Tastatur, Maus, Gamepad und Fingern, gemeinsames Malen mit mehreren Spielern.

## Welche Tests wurden durchgeführt?

22 Testläufe mit zusammen 1.028 Prüfungen, alle bestanden. Nach jeder größeren Änderung wieder von vorn.

- Ein Bot spielt die ganze Geschichte mit echten Eingaben durch, und zwar jeden der 13 Schritte.
- Alle 20 Seiten geholt, alle Kräfte benutzt, jeder Knopf auf PC, Gamepad, Tablet und Handy gedrückt.
- Drei Spieler gleichzeitig: malen, aufblühen lassen, Großer Klecks, gehen und wiederkommen.
- Speichern mit kaputten Daten, mit zwei Servern gleichzeitig, bei einem Ausfall und beim Schließen des Servers.
- 741 gefälschte Mal-Nachrichten in sechs Sekunden: Der Server hat nur die 17 angenommen, die ein ehrlicher Spieler geschafft hätte.
- Belastung gemessen: Solange nichts passiert, wird nichts gesendet und nichts Neues erzeugt.

## Welche Fehler wurden gefunden und behoben?

- Drei der 20 Seiten waren nicht zu erreichen. Jetzt gibt es dort eine Rutsche, einen Ofen und eine Trommel.
- Flüsse haben Spieler wieder eingefangen oder nach einer Kartenreise zurückgezogen.
- Mit dem Gamepad ging nach dem Startbild nichts mehr, und es fehlten die Hinweise auf die Knöpfe.
- Auf dem Handy traf ein Fingertipp oft das falsche Ding. Auf dem Tablet waren ein paar Knöpfe zu klein.
- Der Pfeil über dem Ziel hatte keine Spitze, lange Überschriften lagen auf anderen Anzeigen.
- Nach einem Serverwechsel konnte ein Spielstand fünf Minuten gesperrt bleiben, und beim Schließen wurde doppelt gespeichert.
- Der Countdown des Großen Kleckses startete 60 Animationen pro Sekunde.
- Mit vielen Effekten bewegte sich mehr als doppelt so viel wie nötig. Jetzt sind es höchstens etwa 1.400 Teile pro Bild, meist unter 750.
- Kleckse tranken einem einzelnen Spieler die Farben schneller weg, als er malen konnte.

## Welche Probleme sind noch vorhanden?

- **Nicht in Roblox Studio gesehen.** Licht, Lautstärke, Laufgefühl und Bildrate auf echten Geräten sind noch offen.
- **Klänge sind Ersatz:** Musik und Geräusche sind aus Klängen gebaut, die bei Roblox dabei sind. Eigene Aufnahmen klängen besser.
- **Kein Schutz gegen Teleportieren.** Das ist Absicht: Es gibt keine Rangliste und keinen Handel, ein Schummler hat nur selbst weniger Spaß.
- Dass der Name „Tintania“ frei ist, habe ich nur mit einer Suche geprüft. Das ist kein Beweis.

## Was ist der nächste Entwicklungsschritt?

1. Du öffnest die Datei in Studio und gehst die Prüfliste durch. Schick mir, was nicht passt.
2. Ich stelle danach Licht, Klang und Tempo ein (Version 0.6).
3. Danach kommen ein großes gemeinsames Bild im Dorf (0.7) und ein sechster Ort (0.8).
