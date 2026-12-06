# GPS Tracker für iPhone & Apple Watch

<p align="center">
  <img src="docs/bilder/titelbild.jpg" width="100%" alt="Cabrio auf einer Weinbergstraße bei Sonnenuntergang, der Fahrer winkt mit der Apple Watch am Handgelenk – die leuchtende Spur führt vom iPhone zum Server am Haus">
</p>

<p align="center"><b>Einfach losfahren. Jeder Kilometer ist dabei.</b><br>
Dein Fahrtenbuch in der Hosentasche – und am Handgelenk.</p>

---

## Was die App macht

**Auf dem iPhone** zeichnet „GPS Tracker“ deine Wege auf – mit dem Auto, dem Motorrad, dem Rad oder zu Fuß.
Die Strecke erscheint live auf der Karte, und später kannst du jede Fahrt im Verlauf noch einmal abspielen.
Gespeichert wird nur, wenn du dich bewegst. Das spart Akku und Speicher.

**Auf der Apple Watch** hast du die wichtigsten Knöpfe am Handgelenk. Aufzeichnung starten oder stoppen, Fahrt auf
privat oder geschäftlich stellen, das Fahrzeug wechseln und die gefahrenen Kilometer ablesen, ohne das iPhone aus der
Tasche zu holen. Die Uhr bekommt nur Daten, solange du draufschaust. Das schont ihren Akku.

**Optional, für zuhause:** Wer mag, schickt seine Fahrten automatisch an einen **eigenen Tracking-Viewer**. Das ist
ein kleiner Server, z. B. auf dem NAS. Dort gibt es große Karten, Berichte nach Woche, Monat und Jahr, die
Trennung privat/geschäftlich, Tankbuch und Verbrauch. Ohne Server funktioniert alles genauso, dann bleibt eben alles
auf dem iPhone.

### Das steckt drin

| | |
|---|---|
| 🗺️ **Live-Karte** | aktuelle Position, heutiger Weg, Genauigkeit, gefahrene Kilometer der Fahrt |
| ⏪ **Verlauf** | jeden Zeitraum ansehen und mit dem Zeit-Slider abspielen |
| ⌚ **Apple Watch** | Kilometer, Start/Stopp, privat/geschäftlich, Fahrzeugwahl |
| 💼 **Privat & geschäftlich** | ein Tipp, und alle folgenden Kilometer sind richtig zugeordnet |
| 🚗 **Fahrzeuge & Tanken** | mehrere Fahrzeuge, Tankbelege mit Preis und Kilometerstand, Nebenkosten wie Waschen |
| 📡 **Übertragung (optional)** | an bis zu vier eigene Server, live, einmal täglich oder auf Knopfdruck |
| 💾 **Backup** | alle Daten als Datei sichern und wiederherstellen, auch auf ein neues iPhone |
| 🔒 **Privat by Design** | kein Konto, keine Werbung, kein Tracking durch Dritte, deine Daten gehören dir |

<p align="center">
  <img src="docs/bilder/live.png" width="190" alt="iPhone: Live-Karte">
  <img src="docs/bilder/verlauf.png" width="190" alt="iPhone: Verlauf mit Zeit-Slider">
  <img src="docs/bilder/gps-daten.png" width="190" alt="iPhone: GPS-Daten">
</p>
<p align="center">
  <img src="docs/bilder/watch-start.png" width="170" alt="Apple Watch: Kilometer und Start/Stopp">
  <img src="docs/bilder/watch-schalter.png" width="170" alt="Apple Watch: Privat/Geschäftlich und Fahrzeug">
  <img src="docs/bilder/watch-fahrzeug.png" width="170" alt="Apple Watch: Fahrzeugauswahl">
</p>

## 🚀 So bekommst du die App

Die App ist als Testversion über Apples **TestFlight** erhältlich. Drei Schritte:

1. **TestFlight** aus dem App Store laden.
2. Den **Einladungslink** auf dem iPhone öffnen und „GPS Tracker“ installieren.
3. Die **Watch-App** kommt automatisch mit, sonst in der Watch-App des iPhones unter „Verfügbare Apps“ installieren.

👉 **[Ausführliche Installationsanleitung mit Bildern](docs/installation.md)** ·
[Bedienung](docs/bedienung.md) · [Datenschutz](docs/datenschutz.md)

Voraussetzungen: iPhone mit iOS 18 oder neuer, optional Apple Watch mit watchOS 11 oder neuer.

---

## Für Entwickler

iOS-App, die die Position über die offiziellen Apple-APIs (CoreLocation) bei Bewegung protokolliert,
live und historisch auf einer Karte darstellt, lokal speichert und an bis zu vier Serverziele überträgt
(live, zeitgesteuert oder manuell; jedes Ziel einzeln an-/abschaltbar), dazu eine Apple-Watch-App als
Fernbedienung. Für Tests gibt es zwei Simulations-Betriebsarten (Mainz/Paderborn/Deutschland und Flughafen Köln/Bonn).

| | |
|---|---|
| **Status** | v0.14.3 (Build 27) – Startseite im Flyer-Stil, Installationsanleitung, Titelbilder in 3840 × 1600; seit 0.14.1 Apple-Watch-App (Kilometer, Start/Stopp, Privat/Geschäftlich, Fahrzeug), Daten nur bei geöffneter Uhr-App; seit 0.13.1 Exportverschlüsselung in der Info.plist erklärt; seit 0.13.0 aktuelles Fahrzeug auf der Live-Karte (geht mit jedem Punkt an den Viewer), Nebenkosten je Beleg (Waschen, Scheibenreiniger, Sonstiges – auch ohne Tanken); seit 0.12.1 Backup im Hintergrund; seit 0.12.0 Fahrzeuge, Reiter „Tanken“, Abgleich mit dem Tracking-Viewer; in TestFlight: 0.14.1 (25), seit 06.12.2026 |
| **Plattform** | iPhone, iOS 18+ · Apple Watch, watchOS 11+ (Fernbedienung) · Swift 6 · SwiftUI · SwiftData · MapKit |
| **Repository** | `<privates Git-Repo>` (privater Git-Server, privat) |
| **Lokaler Ordner** | `iphone-gps-tracker` (Git-Arbeitskopie, Synology Drive) |

## Dokumentation

| Dokument | Inhalt |
|---|---|
| [docs/installation.md](docs/installation.md) | Installation über TestFlight auf iPhone und Apple Watch (für Tester) |
| [docs/anforderungen.md](docs/anforderungen.md) | Anforderungen mit IDs und Umsetzungsstand |
| [docs/architektur.md](docs/architektur.md) | Komponenten, Datenmodell, Abläufe, Entscheidungen |
| [docs/funktionen.md](docs/funktionen.md) | Funktionsbeschreibung je Bildschirm/Dienst, mit Screenshots |
| [docs/bedienung.md](docs/bedienung.md) | Anwendung: Einrichtung, Aufzeichnung, Übertragung, Backup |
| [docs/server-schnittstelle.md](docs/server-schnittstelle.md) | Server-Schnittstelle, abgestimmt mit dem [Positions-Tracking-Viewer](positions-tracking-viewer) |
| [docs/datenschutz.md](docs/datenschutz.md) | Datenschutzerklärung (öffentlich, verlinkt in App Store Connect) |
| [CHANGELOG.md](CHANGELOG.md) | Änderungen je Version |

## Bauen & Starten

Voraussetzung: Xcode 27 (getestet mit 27.0, iOS-27-SDK). Projekt öffnen:

```bash
open GPSTracker.xcodeproj
```

- Für ein echtes iPhone die eigene Apple-Team-ID in `Config/Local.xcconfig` eintragen (Vorlage
  `Config/Local.example.xcconfig`, nicht im Git). Wird das Team in Xcode unter *Signing & Capabilities*
  gewählt, schreibt Xcode es ins Projekt – dann vor dem Commit wieder entfernen.
- Private Voreinstellungen (Server 4 mit eigener Adresse/Benutzer): `Config/PrivateDefaults.example.json`
  nach `GPSTracker/Resources/PrivateDefaults.json` kopieren und anpassen (nicht im Git). Ohne die Datei
  startet die App ohne Vorbelegung.
- Bundle-ID: `io.github.hondamz.gpstracker`.
- Simulator: *Features → Location* (z. B. „Freeway Drive“) simuliert eine Fahrt.

Build auf der Kommandozeile (ohne `xcode-select` umzustellen):

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project GPSTracker.xcodeproj -scheme GPSTracker -destination 'generic/platform=iOS Simulator' build
```

## Versionierung

Jeder Push mit Änderungen an der App bekommt eine eigene Software-Version:

- `MARKETING_VERSION` (SemVer): Minor bei neuen Funktionen, Patch bei reinen Fehlerbehebungen.
- `CURRENT_PROJECT_VERSION` (Build): bei jedem Push um 1 erhöht.
- Git-Tag `vX.Y.Z` auf den Commit, Eintrag in [CHANGELOG.md](CHANGELOG.md).
- Die Version wird zu jedem GPS-Punkt gespeichert (`appVersion`) und mit jeder Übertragung gesendet
  (`appVersion`, `appBuild` im Paket, `appVersion` je Punkt).

| Version | Build | Tag | Inhalt |
|---|---|---|---|
| 0.1.0 | 1 | `v0.1.0` | Projektstart |
| 0.2.0 | 1¹ | `v0.2.0` | Drei Serverziele |
| 0.3.0 | 3 | `v0.3.0` | Tracker-Name, Versionierung, Simulation |
| 0.4.0 | 4 | `v0.4.0` | Kartenausschnitt Lokal / 30 / 100 / 500 km |
| 0.5.0 | 5 | `v0.5.0` | Kartenausschnitt im Verlauf, `deviceName`/`deviceType`, Test-Server |
| 0.6.0 | 6 | `v0.6.0` | Simulationsflag, Server 4 (Viewer über Tailscale), ATS-Freigabe `*.ts.net` |
| 0.7.0 | 7 | `v0.7.0` | Flughafen-Simulation: zufällige Strecken übers ganze Gelände, Ausflüge Köln/Bonn |
| 0.8.0 | 8 | `v0.8.0` | Deutschland-Simulation zufällig im Ortsnetz Mainz/Paderborn/Köln-Bonn |
| 0.8.1 | 9 | `v0.8.1` | Private Voreinstellungen/Team-ID aus dem Code gelöst, GitHub-Export-Skript |
| 0.8.2 | 10 | `v0.8.2` | GitHub-Export verfeinert (Sperrliste, Platzhalter) |
| 0.8.3 | 11 | `v0.8.3` | Scheme-Datei im Xcode-27.1-Format |
| 0.9.0 | 12 | `v0.9.0` | Export/Import Einstellungen & Serverziele, Ziel per E-Mail, Dateityp .gpsziel |
| 0.9.1 | 13 | `v0.9.1` | Doku zu Export/Import und E-Mail-Versand |
| 0.9.2 | 14 | `v0.9.2` | Release ohne private Daten mit Build-Sperre, Datenschutz-Manifest, Icon ohne Transparenz |
| 0.10.0 | 15 | `v0.10.0` | Umschalter privat/geschäftlich, Feld `tripCategory` in Übertragung und Backup |
| 0.11.0 | 16 | `v0.11.0` | Neue Bundle-ID `io.github.hondamz.gpstracker` |
| 0.11.1 | 17 | `v0.11.1` | Datenschutzerklärung `docs/datenschutz.md` (nur Doku) |
| 0.11.2 | 18 | `v0.11.2` | Screenshots in `docs/funktionen.md` (nur Doku) |
| 0.12.0 | 19 | `v0.12.0` | Fahrzeuge, Reiter „Tanken“, Abgleich mit dem Viewer (`/api/v1/sync`), Backup Format 3 |
| 0.12.1 | 20 | `v0.12.1` | Backup-Wiederherstellung im Hintergrund, mit Fortschrittsanzeige, ~30× schneller |
| 0.12.2 | 21 | `v0.12.2` | Backup erstellen im Hintergrund, mit Fortschrittsanzeige |
| 0.13.0 | 22 | `v0.13.0` | Aktuelles Fahrzeug (Live-Karte, je Punkt `vehicleUid`), Nebenkosten je Beleg, Einstellungen umsortiert |
| 0.13.1 | 23 | `v0.13.1` | `ITSAppUsesNonExemptEncryption = NO` (keine Exportfrage mehr beim Upload) |
| 0.14.0 | 24 | `v0.14.0` | Apple-Watch-App, Fahrt-Kilometer |
| 0.14.1 | 25 | `v0.14.1` | Uhr bekommt nur bei geöffneter App Daten (Akku) |
| 0.14.2 | 26 | `v0.14.2` | Startseite im Flyer-Stil, Installationsanleitung, Titelbild, Watch-Screenshots (nur Doku) |
| 0.14.3 | 27 | `v0.14.3` | Titelbilder neu in 3840 × 1600 (Real-ESRGAN X4+), nur Doku |

¹ Build-Nummer wurde vor v0.3.0 noch nicht hochgezählt.

## Test-Builds (TestFlight)

Verteilt wird der Release-Build (Xcode: *Product → Archive*, danach *Distribute App → TestFlight*). Ohne Organizer geht
es auch im Terminal mit der Apple-ID, die in Xcode angemeldet ist: `xcodebuild … -configuration Release
-destination 'generic/platform=iOS' -allowProvisioningUpdates archive`, danach `xcodebuild -exportArchive` mit
ExportOptions `method = app-store-connect`, `destination = upload`. Die Frage nach der Exportverschlüsselung entfällt
seit 0.13.1 (`ITSAppUsesNonExemptEncryption = NO`, nur iOS-eigene Verschlüsselung). Der Release-Build enthält
keine privaten Voreinstellungen, Tester starten mit vier leeren Serverzielen und können selbst einen Server eintragen:

- `PrivateDefaults.json` ist in der Release-Konfiguration ausgeschlossen (`EXCLUDED_SOURCE_FILE_NAMES`), der Code
  liest sie nur in Debug-Builds. Vom iPhone per Xcode gestartete Debug-Builds behalten die Vorbelegung.
- Die Build-Phase `tools/check_release_bundle.sh` lässt jeden Release-Build scheitern, wenn die Datei, ein konkreter
  Tailnet-Name oder eine Tailscale-/LAN-Adresse im App-Paket steht.
- `GPSTracker/PrivacyInfo.xcprivacy` (Datenschutz-Manifest): kein Tracking, keine vom Entwickler erhobenen Daten,
  UserDefaults mit Grund `CA92.1`. Das App-Icon hat keinen Transparenzkanal (Vorgabe von Apple).

Datenschutzerklärung für App Store Connect:
<https://github.com/hondamz/iphone-gps-tracker/blob/main/docs/datenschutz.md>. Sie liegt in `docs/datenschutz.md` und
muss angepasst werden, wenn sich der Umgang der App mit Daten ändert.

## GitHub-Export

Hauptrepo ist der private Git-Server. Auf GitHub (`hondamz/iphone-gps-tracker`) liegt ein
bereinigter Stand mit eigener Historie:

```bash
tools/export_github.sh --push
```

Das Skript nimmt den gepushten Stand von `main`, lässt interne Dateien weg (`CLAUDE.md`, private Dateien sind
ohnehin nicht versioniert), ersetzt Adressen/Benutzernamen in der Doku durch Platzhalter und bricht ab, sobald
die Sperrliste (Tailscale-Namen/-IPs, LAN-Adressen, Server-/Benutzernamen, Team-ID, E-Mail) einen Treffer
findet. Commits auf GitHub laufen unter der GitHub-noreply-Adresse. Ohne `--push` nur bauen und prüfen
(Ergebnis in `build/github-export`).

## Projektstruktur

```
GPSTracker.xcodeproj      Xcode-Projekt (Ordner GPSTracker/ wird automatisch synchronisiert)
Config/Info.plist         Hintergrundmodi, BGTask-ID, ATS (lokales Netz), Dateifreigabe
Config/Base.xcconfig      bindet die private Config/Local.xcconfig ein (Team-ID); Vorlagen *.example.*
GPSTracker/
  App/                    App-Einstieg, Tab-Struktur
  Model/                  SwiftData-Modelle TrackPoint, Vehicle, FuelEntry + Austauschformate (Records)
  Services/               LocationTracker, UploadService (pro Ziel), TrackUploader, BackupService,
                          SettingsStore, KeychainStore, FuelSyncService (Abgleich Fahrzeuge/Tanken)
  Views/                  Live-Karte, Verlauf, GPS-Daten, Tanken, Fahrzeuge, Einstellungen, Serverziel-Details
  Support/                Formatierung, Genauigkeitsbewertung, Segmentierung der Spur
  Resources/              SimulationRoutes.json (Routen, Ausflüge), AirportGraph.json (Flughafen-Wegenetz)
GPSTrackerWatch/          Apple-Watch-App (eigenes Target): PhoneLink (WatchConnectivity), Hauptansicht, Fahrzeugwahl
Shared/                   Dateien für beide Targets: WatchLink.swift (WatchState, WatchCommand)
tools/                    build_simulation_routes.py (Routen/Wegenetz aus OSM/OSRM/BRouter),
                          export_github.sh (bereinigter Export nach GitHub)
docs/                     Projektdokumentation
```

Neue Swift-Dateien einfach im Ordner `GPSTracker/` (iPhone), `GPSTrackerWatch/` (Uhr) oder `Shared/` (beide) anlegen –
Xcode nimmt sie automatisch ins passende Target auf. Die Watch-App baut automatisch mit dem Schema `GPSTracker` mit
(Abhängigkeit + Einbettung); zum Starten auf der Uhr das Schema `GPSTrackerWatch` wählen.

## Offene Punkte

- Bei HTTP 400 nicht endlos wiederholen (Server-Empfehlung)
- Test auf echtem iPhone (Hintergrundbetrieb, Akkuverbrauch, Upload bei gesperrtem Gerät)
- Ideen: GPX-Export, automatisches Backup, Aufzeichnungsprofil (Fuß/Rad/Auto), Unit-Tests

Weitere Details siehe [docs/anforderungen.md](docs/anforderungen.md).

---

*Öffentlicher Export (Version 0.14.3). Private Voreinstellungen: `Config/PrivateDefaults.example.json` nach
`GPSTracker/Resources/PrivateDefaults.json` kopieren, Signatur: `Config/Local.example.xcconfig` nach
`Config/Local.xcconfig`.*
