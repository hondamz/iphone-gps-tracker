# Anforderungen

Stand: 05.12.2026 (v0.13.0) · Quelle: Projektauftrag (04.10.2026), Erweiterungen Serverziele sowie Tracker-Name/Version/Simulation (04.10.2026)

Status: ✅ umgesetzt · 🟡 teilweise/vorläufig · ⬜ offen

## Erfassung

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| A-01 | GPS-Daten über die offizielle Apple-API erfassen | ✅ | CoreLocation `CLLocationUpdate.liveUpdates` |
| A-02 | Protokollierung nur bei Bewegung | ✅ | Mindestabstand (Standard 10 m) zum letzten Punkt; iOS pausiert bei Stillstand |
| A-03 | Aufzeichnung auch im Hintergrund | ✅ | `CLBackgroundActivitySession`, `UIBackgroundModes: location` – auf Gerät noch zu testen |
| A-04 | Ungenaue Messungen verwerfen | ✅ | Max. Ungenauigkeit (Standard 50 m) einstellbar |
| A-05 | Daten lokal protokollieren | ✅ | SwiftData-Datenbank im App-Container |

## Darstellung

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| D-01 | Live-Darstellung der Position auf einer Karte | ✅ | Tab „Live“, MapKit, folgt der Position |
| D-02 | Historische Bewegung über konfigurierbaren Zeitraum | ✅ | Tab „Verlauf“, Presets + eigener Zeitraum, Standard in Einstellungen |
| D-03 | Zeit-Slider im Verlauf | ✅ | Slider über die Zeitachse, Marker + Zeit/Geschwindigkeit/Strecke |
| D-04 | Bewegung als Linie auf der Karte | ✅ | `MapPolyline` (Live: heutiger Tag; Verlauf: Zeitraum, bis Slider-Zeit hervorgehoben) |
| D-05 | Live-Anzeige der GPS-Daten | ✅ | Tab „GPS-Daten“ |
| D-07 | Kartenausschnitt wählbar: lokal automatisch oder 30 / 100 / 500 km | ✅ | Leiste auf der Live-Karte, gespeichert (v0.4.0) |
| D-08 | Kartenausschnitt auch im Verlauf | ✅ | Lokal = ganze Spur, sonst feste Breite um den Slider-Punkt (v0.5.0) |
| D-09 | Über der Karte unter dem Positionsbutton einstellen, ob die Strecke privat oder geschäftlich ist | ✅ | Runder Umschalter, gilt je Punkt ab dem Umschalten (v0.10.0) |
| D-06 | Anzeige der Messgenauigkeit | ✅ | Horizontal/vertikal/Geschwindigkeit/Kurs, Farbbewertung, Genauigkeitskreis auf der Karte |

## Übertragung

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| U-01 | Übertragung an eine Server-App im Internet | ✅ | abgestimmt mit dem Positions-Tracking-Viewer (→ [server-schnittstelle.md](server-schnittstelle.md)) |
| U-02 | Modus „live“ (nahezu Echtzeit) | ✅ | Sammelintervall 1–300 s (Standard 10 s) |
| U-03 | Modus „zu konfigurierbarem Zeitpunkt“ | ✅ | tägliche Uhrzeit; Ausführung per BGAppRefresh, bei App-Aktivierung oder neuem Punkt |
| U-04 | Automatik aus, nur manuell | ✅ | Modus „Nur manuell“ + Button „Jetzt übertragen“ (in allen Modi) |
| U-05 | Keine Daten verlieren bei Netzausfall | ✅ | Punkte bleiben „nicht übertragen“ markiert, nächster Lauf sendet sie nach |
| U-06 | Drei verschiedene Serverziele konfigurierbar | ✅ | Ziele 1–3 mit Name, Adresse, Benutzer, Passwort (v0.2.0) |
| U-07 | Jedes Serverziel einzeln an-/abschaltbar | ✅ | Schalter in der Zielliste und in der Detailansicht |
| U-09 | Viertes Ziel mit Viewer über Tailscale vorkonfiguriert | ✅ | Ziel 4 „Viewer (Tailscale)“ (v0.6.0) |
| U-10 | Übertragung über Tailscale | ✅ | ATS-Ausnahme `*.ts.net`; Tailscale-IPs werden von iOS blockiert → Warnung |
| U-11 | Streckenart in den Übertragungsdaten, im Server filterbar | ✅ | `tripCategory` je Punkt; Viewer 0.9.0: Filter „Streckenart“ |
| U-08 | Alle aktiven Ziele erhalten dieselben Daten | ✅ | Übertragungsstatus pro Punkt und Ziel; Ziele unabhängig voneinander |

## Tracker-Identität & Versionierung

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| T-01 | Name des Trackers einstellbar | ✅ | Einstellungen → Tracker (v0.3.0) |
| T-02 | Vorschlag = Name des iPhones | 🟡 | `UIDevice.name`; iOS liefert ohne Apple-Sonderfreigabe nur den Modellnamen (z. B. „iPhone“) |
| T-03 | Name in den Übertragungsdaten | ✅ | `trackerName` im Paket |
| T-04 | Software-Version für jede Änderung (je Push) | ✅ | SemVer + Build, Git-Tag, CHANGELOG |
| T-05 | Version zu den GPS-Daten protokollieren | ✅ | `appVersion` je Punkt (ältere Punkte: leer) |
| T-06 | Version an die Server übertragen | ✅ | `appVersion`, `appBuild` im Paket, `appVersion` je Punkt |

## Simulation

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| S-01 | Simulation einstellbar | ✅ | Einstellungen → Simulation, Betriebsart + Zeitraffer |
| S-02 | Fahrten, Paderborn und Deutschland | ✅ | zufällig im Ortsnetz: 26 Orte in 3 Regionen, 141 Stadt-/Fußrouten, 4 Fernstrecken (OSRM), seit v0.8.0 |
| S-03 | Bewegung nur im Bereich Flughafen Köln/Bonn | ✅ | Fußweg, Rollwege (OSM-Graph), Bahnen 13L/31R |
| S-04 | Simulierte Daten erkennbar | ✅ | `source = simulation-…` je Punkt, Banner/Marker in der App |
| S-06 | Flughafen: zufällige Strecken zu Fuß und gefahren, alle Bereiche des Geländes | ✅ | Wegenetz aus OSM (Fuß 75 km, Fahrzeug 94 km, Rollwege 35 km), Ziel bevorzugt in selten besuchten Zellen (v0.7.0) |
| S-07 | Flughafen: gelegentlich Ausflug per Auto oder Bahn nach Köln- oder Bonn-Stadt und zurück | ✅ | 4 Ausflüge (Köln/Bonn × Auto/Bahn) mit Stadtrundgang, Anteil ca. 7 % (v0.7.0) |
| S-05 | Simulationsflag in den Übertragungsdaten | ✅ | `simulated: true/false` je Punkt, Viewer speichert es in `points.simulated` (v0.6.0) |

## Verteilung an Tester

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| V-01 | App anderen zum Test bereitstellen, ohne private Daten | 🟡 | Release-Build frei von privaten Voreinstellungen, Build-Sperre, Manifest, Icon (v0.9.2); App-Eintrag und Upload stehen aus |
| V-02 | Tester entscheiden selbst über einen eigenen Server | ✅ | Release startet mit leeren Serverzielen, Eintrag frei konfigurierbar |

## Einstellungen & Backup

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| E-01 | Account für den Server | ✅ | Benutzer + Passwort je Ziel (Passwort in der Keychain) |
| E-02 | Zieladresse des Servers | ✅ | http(s)-URL je Ziel mit Prüfung |
| E-03 | Backup der Einstellungen | ✅ | JSON-Backup (ohne Passwort) |
| E-04 | Backup der historischen GPS-Daten | ✅ | im selben JSON-Backup; seit 0.12.2 im Hintergrund mit Fortschrittsanzeige |
| E-05 | Speicherziel im Dateisystem konfigurierbar | ✅ | Ordnerwahl über Dateien-App (iCloud, lokal, SMB, …), dauerhaft gemerkt |
| E-06 | Wiederherstellung aus Backup | ✅ | Zusammenführung über Punkt-ID, Einstellungen optional; seit 0.12.1 im Hintergrund mit Fortschrittsanzeige |
| E-07 | Sicherung (Export) der App-Einstellungen inkl. Serverziele | ✅ | „Einstellungen exportieren …“, Passwörter optional (v0.9.0) |
| E-08 | Serverziele exportieren und importieren, beim Import Auswahl der Ziele | ✅ | Auswahl je Ziel + Zielplatz, Konfliktsperre (v0.9.0) |
| E-09 | Einzelnes Serverziel per E-Mail versenden (Empfänger frei) | ✅ | Mail mit `.gpsziel`-Anhang, Fallback Teilen-Menü (v0.9.0) |
| E-10 | Empfangenes Serverziel aus Datei importieren | ✅ | Öffnen mit „GPS Tracker“ oder über „Serverziele importieren“ (v0.9.0) |

## Fahrzeuge & Tanken

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| F-01 | Fahrzeuge unter den Einstellungen anlegen: Name, Kennzeichen, Treibstoff | ✅ | Einstellungen → Fahrzeuge & Tanken → Fahrzeuge; zusätzlich Art und aktiv/inaktiv (v0.12.0) |
| F-02 | Fahrzeuge mit dem Tracking-Viewer abgleichen | ✅ | `POST /api/v1/sync`, gleiche `uid` auf beiden Seiten, neuere Bearbeitung gewinnt (v0.12.0) |
| F-03 | Abgleich ein- und ausschaltbar, ohne Abgleich funktioniert alles lokal | ✅ | Schalter „Mit Tracking-Viewer abgleichen“, Standard aus (v0.12.0) |
| F-04 | Eigener Punkt für Tankvorgänge mit Symbol in der Tab-Leiste | ✅ | Reiter „Tanken“ (`fuelpump.fill`) vor den Einstellungen (v0.12.0) |
| F-05 | Oben Knöpfe zum schnellen Fahrzeugwechsel, zuletzt benutztes vorausgewählt | ✅ | Knopfleiste aktiver Fahrzeuge, `lastVehicleUID` (v0.12.0) |
| F-06 | Datum (vorbelegt mit heute), Menge in Liter oder kWh, Preis | ✅ | Datum + Uhrzeit, ohne Änderung gilt der Speicherzeitpunkt; Einheit nach Treibstoff vorbelegt, umschaltbar (v0.12.0) |
| F-07 | Optional Kilometerstand und „vollgetankt“ | ✅ | „Weitere Angaben“ (v0.12.0) |
| F-08 | Tankvorgänge nach Wiederverbindung mit dem Server abgleichen (wenn eingeschaltet) | ✅ | `NWPathMonitor` stößt den Abgleich an, ebenso jede Änderung und das Öffnen der App (v0.12.0) |
| F-09 | Tankvorgänge im Backup sichern und beim Restore zurückspielen | ✅ | Backup Format 3 mit `vehicles` und `fuelEntries` (v0.12.0) |
| F-10 | Kilometerstand über der Literangabe abfragen | ✅ | eigenes Feld über „Menge“ (v0.13.0) |
| F-11 | Unter „Weitere Angaben“ Waschen, Scheibenreiniger, Sonstiges – auch ohne Tanken speicherbar | ✅ | Felder je Beleg, Menge darf leer sein, Abgleich mit Viewer 0.23.0 (v0.13.0) |
| F-12 | Aktuelles Fahrzeug auf der Live-Karte per Knopf einstellen | ✅ | Fahrzeug-Knopf unter Privat/Geschäftlich; je Punkt `vehicleUid`, Viewer ordnet Fahrten zu (v0.13.0) |
| F-13 | Einstellungen: „Übertragung an Viewer-Server“, Fahrzeuge vor Serverzielen, „Daten Export & Import“ | ✅ | v0.13.0 |

## Apple Watch

| ID | Anforderung | Status | Umsetzung |
|---|---|---|---|
| W-01 | Zusätzliche App für die Apple Watch | ✅ | Target `GPSTrackerWatch`, eingebettet in die iPhone-App, WatchConnectivity (v0.14.0) |
| W-02 | Anzeige der aktuell aufgezeichneten Kilometer | ✅ | Fahrt seit letztem Start + heute, vom iPhone gezählt (v0.14.0) |
| W-03 | Aufzeichnung starten/stoppen | ✅ | Befehl an `LocationTracker.setRecording` (v0.14.0) |
| W-04 | Auswahl privat oder geschäftlich | ✅ | zwei Knöpfe, setzt `SettingsStore.tripCategory` (v0.14.0) |
| W-05 | Fahrzeugauswahl | ✅ | Liste der aktiven Fahrzeuge, setzt `currentVehicleUID` (v0.14.0) |

## Projekt

| ID | Anforderung | Status |
|---|---|---|
| P-01 | Neues Git-Repository | ✅ privater Git-Server `iphone-gps-tracker` |
| P-02 | Eigener Ordner im lokalen Entwicklungsordner | ✅ `iphone-gps-tracker` |
| P-03 | Anforderungen, Architektur, Funktionen, Anwendung und Änderungen dokumentieren und beide Orte aktuell halten | ✅ `docs/`, `CHANGELOG.md`, jede Änderung wird committet und gepusht |

## Offen / Ideen

- ⬜ HTTP 400 vom Server: Paket nicht endlos wiederholen
- ⬜ Test auf echtem Gerät: Hintergrund über Stunden, Akkuverbrauch, Neustart nach Beenden durch iOS
- ⬜ GPX-/CSV-Export
- ⬜ Automatisches, regelmäßiges Backup
- ⬜ Aufzeichnungsprofile (zu Fuß / Fahrrad / Auto) → `LiveConfiguration`
- ⬜ Aufbewahrungsfrist / automatisches Löschen übertragener Punkte
- ⬜ Übertragungsmodus pro Ziel (derzeit gilt ein Modus für alle aktiven Ziele)
- ⬜ Echten Gerätenamen als Vorschlag (Entitlement `user-assigned-device-name` bei Apple beantragen)
- ✅ Deutschland-Simulation zufällig (v0.8.0)
