# Funktionen

Stand: v0.11.2 (31.10.2026)

Die Bilder zeigen den Release-Build im Simulator mit Daten aus der Simulation (Betriebsart „Mainz, Paderborn &
Deutschland“), also keine echten Fahrten und keine eingerichteten Server.

## Tab „Live“

<img src="bilder/live.png" width="280" alt="Live-Karte mit Simulations-Banner, Kartenausschnitt, heutigem Weg und Statusleiste">

- Karte folgt der aktuellen Position (Benutzerstandort-Button, Kompass, Maßstab).
- **Genauigkeitskreis** um die Position, Farbe nach Qualität (grün ≤ 5 m, mint ≤ 15 m, orange ≤ 50 m, rot darüber).
- Heutiger Weg (ab 0:00 Uhr) als blaue Linie.
- Statusleiste: **Start/Stopp** der Aufzeichnung, Genauigkeit, Geschwindigkeit, Anzahl Punkte heute,
  Hinweis bei Stillstand oder fehlender Berechtigung.

- **Kartenausschnitt** (Leiste oben): *Lokal* = automatisch auf die Umgebung des Trackers;
  *30 km / 100 km / 500 km* = feste Breite, zentriert auf den Tracker. Auswahl wird gespeichert.
- **Folgen** (Knopf rechts in der Leiste): Karte führt der Position nach bzw. bleibt stehen. Bei festen
  Ausschnitten wird erst nachgeführt, wenn der Tracker > 10 % der Breite aus der Mitte gewandert ist.
- **Privat/geschäftlich** (runder Button unter dem Positionsbutton): Haus = privat (grün), Koffer = geschäftlich
  (orange). Ein Tipp wechselt, die Wahl bleibt gespeichert und gilt für alle Punkte ab jetzt; die Statusleiste zeigt
  sie an. Im Verlauf steht die Art des Punkts am Slider.
- **Aktuelles Fahrzeug** (runder Button darunter, seit 0.13.0): Menü mit den aktiven Fahrzeugen und „Kein Fahrzeug“;
  blau = gewählt, grau = keins. Die Statusleiste zeigt den Namen, jeder neue Punkt trägt das Fahrzeug (`vehicleUid`),
  beim Tanken ist es vorausgewählt.
- Bei Simulation: lila Marker mit Fahrtrichtung und Banner „Simulation: <Route>“.

## Tab „Verlauf“

<img src="bilder/verlauf.png" width="280" alt="Verlauf mit Zeitraum, Kartenausschnitt, grauer und blauer Strecke und Zeit-Slider">

- Zeitraum: 1 Std., 24 Std., 7 Tage, 30 Tage oder eigener Zeitraum (Von/Bis); Vorauswahl aus den Einstellungen.
- Gesamter Weg grau, der Teil bis zur Slider-Zeit blau, Startpunkt als Flagge.
- Pausen über 5 Minuten trennen die Linie (getrennte Fahrten werden nicht verbunden).
- **Zeit-Slider**: verschiebt einen Marker entlang der Zeitachse; angezeigt werden Datum/Uhrzeit,
  Punkt x von n, Geschwindigkeit, Genauigkeit und zurückgelegte Strecke bis dahin.
- **Kartenausschnitt** (Leiste über der Karte): *Lokal* passt die ganze Spur ein; *30 / 100 / 500 km*
  zeigen eine feste Breite um den Slider-Punkt und folgen ihm beim Abspielen. Knopf ⌖ zentriert neu.
- Bei sehr vielen Punkten wird die Linie zur Darstellung ausgedünnt (max. ~4000 Stützpunkte).
- „Aktualisieren“ setzt das Ende des Zeitraums auf jetzt.

## Tab „GPS-Daten“

<img src="bilder/gps-daten.png" width="280" alt="GPS-Daten mit Position und Genauigkeit">

- Position: Breite, Länge (6 Nachkommastellen ≈ 0,1 m), Höhe über Meeresspiegel und Ellipsoid, ggf. Stockwerk.
- Genauigkeit: horizontal (mit Bewertung), vertikal, Geschwindigkeit, Kurs, Freigabe genau/ungefähr.
- Bewegung: Geschwindigkeit (km/h), Kurs (°), Stillstand/in Bewegung.
- Zeit: Messzeit, Alter der Messung (sekündlich aktualisiert), Quelle (Gerät/simuliert).
- Quelle: Gerät / simuliert bzw. „Simulation – <Betriebsart>“ mit aktueller Route.
- Status: Aufzeichnung, Tracker-Name, Software-Version, Standortberechtigung, Diagnosehinweise.
- Speicher: Punkte gesamt.
- Übertragung: je aktivem Serverziel offene Punkte (rot bei Fehler) und letzte Übertragung.
- Hinweis: Satellitenanzahl/Rohdaten stellt Apple nicht bereit.

## Tab „Tanken“ (seit 0.12.0)

- **Fahrzeugwahl** oben als Knöpfe (Symbol, Name, Kennzeichen); nur aktive Fahrzeuge. Vorausgewählt ist das aktuelle
  Fahrzeug der Live-Karte, sonst das zuletzt benutzte.
  Rechts oben geht es zur Fahrzeugverwaltung, links oben zeigt eine Wolke den Abgleich (Haken = abgeglichen,
  orange = offen, rot = Fehler; Tippen gleicht sofort ab). Ohne eingeschalteten Abgleich fehlt die Wolke.
- **Erfassung**: Datum und Uhrzeit (vorbelegt mit jetzt; bleibt es unverändert, gilt der Zeitpunkt des Speicherns),
  Kilometerstand, Menge mit Einheit l/kWh (nach Treibstoff vorbelegt), Preis gesamt; daraus „Preis je Liter/kWh“.
  „Weitere Angaben“: Vollgetankt (nur mit Menge), Waschen, Scheibenreiniger, Sonstiges + Beschreibung (seit 0.13.0).
  Ein Beleg nur mit Nebenkosten (ohne Menge) ist erlaubt. „Speichern“ bestätigt kurz in Grün.
- **Letzte Belege** des gewählten Fahrzeugs (mit Nebenkosten): Tippen bearbeitet (auch Fahrzeug ändern), Wischen löscht.
- Ohne Fahrzeug erscheint ein Hinweis mit „Fahrzeuge verwalten“.

## Tab „Einstellungen“

<img src="bilder/einstellungen.png" width="240" alt="Einstellungen: Tracker und Aufzeichnung"> <img src="bilder/simulation-serverziele.png" width="240" alt="Einstellungen: Simulation und Serverziele"> <img src="bilder/backup-export.png" width="240" alt="Einstellungen: Backup, Export und Import">

- **Tracker**: Name des Trackers (Vorschlag Gerätename, Button „Gerätenamen übernehmen“).
- **Simulation**: Betriebsart (Aus / Mainz, Paderborn & Deutschland / Flughafen Köln/Bonn),
  Zeitraffer 1×/5×/20×/60×, aktuelle Route. Am Flughafen zufällige Abschnitte über das ganze Gelände
  plus gelegentliche Ausflüge nach Köln/Bonn (Auto oder Bahn).
- **Aufzeichnung**: an/aus, Mindestabstand (1–500 m), max. Ungenauigkeit (5–500 m), Berechtigungsstatus,
  „Immer“ anfragen, Absprung in iOS-Einstellungen.
- **Fahrzeuge & Tanken**: Fahrzeugliste (anlegen, bearbeiten, löschen – löscht auch die Tankvorgänge), Schalter
  „Mit Tracking-Viewer abgleichen“; eingeschaltet zusätzlich Serverziel, „Jetzt abgleichen“, letzter Abgleich,
  Anzahl noch nicht abgeglichener Einträge und ggf. die Fehlermeldung des Servers. Steht seit 0.13.0 vor den Serverzielen.
- **Serverziele** (4 Stück): Zeile mit Name, Host, offenen Punkten bzw. „Fehler“ und Schalter **Aktiv**.
  Tippen öffnet die Details: Name, Aktiv, URL (Prüfung auf http/https), Benutzer, Passwort,
  Status (offen, letzte Übertragung, Fehler), „Jetzt an dieses Ziel übertragen“,
  „Rückstand verwerfen …“, „Alle Punkte erneut senden …“.
- Im Release-Build sind alle Ziele leer. Nur Debug-Builds mit eigener `PrivateDefaults.json` belegen Ziel 4 vor; dort
  gibt es auch den Knopf „Viewer-Adresse eintragen“. Bei Tailscale-IPs erscheint eine Warnung.
- **Übertragung an Viewer-Server**: Modus Live (Sammelintervall) / Zeitgesteuert (Uhrzeit, nächster Lauf) / Nur manuell –
  gilt für alle aktiven Ziele; „Jetzt an alle aktiven Ziele übertragen“, Summe offener Punkte.
- **Verlauf**: Standard-Zeitraum.
- **Backup**: Speicherziel wählen, Backup erstellen (inkl. Fahrzeuge und Tankvorgänge), letztes Backup, Wiederherstellen
  (optional mit Einstellungen).
- **Daten Export & Import**: Schalter „Passwörter einschließen“, „Einstellungen exportieren …“
  (alle Einstellungen inkl. Ziele), „Serverziele exportieren …“ (nur Ziele) als JSON über den Dateien-Dialog;
  „Serverziele importieren …“ mit Auswahl je Ziel (übernehmen ja/nein, Platz 1–4, Hinweis auf das ersetzte Ziel,
  Sperre bei doppelter Platzbelegung). Lesbar: Einstellungs-/Ziele-Exporte, Backups, `.gpsziel`.
- **Details eines Ziels → Weitergeben**: „Passwort mitsenden“, „Per E-Mail senden …“ (E-Mail mit `.gpsziel`-Anhang,
  Empfänger trägt man selbst ein; nur mit eingerichtetem Mail-Konto), „Teilen …“ (Teilen-Menü).
- **Öffnen von `.gpsziel`-Dateien** aus Mail/Dateien mit „GPS Tracker“ → Import-Auswahl erscheint direkt.
- **Daten**: alle GPS-Daten löschen (mit Bestätigung).
- **Info**: Software-Version „0.3.0 (3)“, Geräte-ID (wird an den Server mitgesendet), OSM-Hinweis.

## Apple Watch (seit 0.14.0)
Die Watch-App ist eine Fernbedienung: Sie zeichnet selbst nicht auf, sondern zeigt den Zustand des iPhones und
schickt Befehle dorthin.
- **Kilometer**: groß die Strecke der laufenden Fahrt (seit dem letzten Start; nach dem Stopp „Letzte Fahrt“),
  darunter die Strecke von heute.
- **Start/Stopp**: blau = starten, rot = stoppen. Wirkt wie der Knopf auf der Live-Karte.
- **Privat/Geschäftlich**: zwei Knöpfe, der aktive ist gefüllt (grün bzw. orange). Gilt für alle Punkte ab jetzt.
- **Fahrzeug**: Zeile antippen → Liste der aktiven Fahrzeuge vom iPhone und „Kein Fahrzeug“.
- **Status** unten: „iPhone nicht verbunden“, Hinweise des Standortdienstes, „Simulation aktiv“, Uhrzeit des letzten
  Stands. Ohne Verbindung gesendete Befehle werden nachgereicht.
- **Akku:** Daten bekommt die Uhr nur, solange die App geöffnet ist (Kilometer alle 10 s, Schalter sofort). Ist sie
  geschlossen oder das Handgelenk gesenkt, schickt das iPhone nichts; beim Öffnen holt sie sich sofort den Stand.

## Hintergrundverhalten
- Aufzeichnung läuft weiter, wenn die App im Hintergrund ist (blaue Standortanzeige in der Statusleiste).
- Wird die App von iOS beendet und neu gestartet, setzt sie die Aufzeichnung automatisch fort.
- Zeitgesteuerte Übertragung nutzt zusätzlich iOS-Hintergrundaktualisierung.
- Ein Befehl der Apple Watch startet die iPhone-App bei Bedarf im Hintergrund. Die Aufzeichnung lässt sich so nur
  starten, wenn der Standortzugriff auf „Immer“ steht.
