# Installation: TestFlight, iPhone-App und Apple-Watch-App

<p align="center">
  <img src="bilder/titelbild-motorrad.jpg" width="100%" alt="Reiseenduro auf einer Weinbergstraße, der Fahrer winkt mit der Apple Watch am Handgelenk – die leuchtende Spur führt vom iPhone am Lenker zum Server am Haus">
</p>

Die App ist noch nicht im App Store, sondern wird als Testversion über **TestFlight** verteilt – Apples
offizielle App für Testversionen. Das dauert insgesamt etwa fünf Minuten.

**Du brauchst:**
- ein iPhone mit iOS 18 oder neuer,
- optional eine Apple Watch mit watchOS 11 oder neuer, die mit diesem iPhone gekoppelt ist,
- eine **Einladung** zum Test: entweder eine E-Mail von TestFlight oder einen öffentlichen TestFlight-Link.

---

## Schritt 1: TestFlight installieren

1. Auf dem iPhone den **App Store** öffnen.
2. Nach **„TestFlight“** suchen (Anbieter: Apple).
3. **Laden** tippen und installieren.

TestFlight ist kostenlos und kommt direkt von Apple.

## Schritt 2: Die GPS-Tracker-App installieren

**Mit einem Einladungslink:**
1. Den Link **auf dem iPhone** öffnen (z. B. aus Mail oder Nachrichten).
2. TestFlight öffnet sich und zeigt „Mein GPS Tracker“ an.
3. **Annehmen** und dann **Installieren** tippen.

**Mit einer Einladungs-E-Mail:**
1. Die E-Mail von TestFlight **auf dem iPhone** öffnen.
2. **„In TestFlight ansehen“** tippen und einen eventuellen Einlösecode übernehmen.
3. **Installieren** tippen.

Danach liegt die App „GPS Tracker“ auf dem Home-Bildschirm. Ein kleiner orangefarbener Punkt vor dem Namen zeigt,
dass es eine Testversion ist.

> **Updates:** Neue Testversionen zeigt TestFlight an. Am einfachsten in TestFlight unter der App **„Automatische
> Updates“** einschalten. Eine Testversion läuft 90 Tage; bis dahin gibt es normalerweise längst eine neuere.

## Schritt 3: Die App auf der Apple Watch

Die Watch-App steckt in derselben Testversion – es gibt nichts extra zu laden.

1. Meistens erscheint sie nach der iPhone-Installation **von selbst** auf der Uhr.
2. Falls nicht: auf dem iPhone die App **„Watch“** öffnen → ganz nach unten zu **„Verfügbare Apps“** scrollen →
   bei **„GPS Tracker“** auf **„Installieren“** tippen.
3. Alternativ in **TestFlight** auf dem iPhone bei der App unter „Apple Watch“ die Installation anstoßen.

## Schritt 4: Erster Start

1. **Auf dem iPhone** die App „GPS Tracker“ öffnen.
2. Den **Standortzugriff erlauben**. „Beim Verwenden der App“ reicht für den Anfang; **„Genauer Standort“**
   eingeschaltet lassen.
3. Unten auf **Start** tippen – die Aufzeichnung läuft. Die App darf jetzt in den Hintergrund.
4. Optional, damit die Aufzeichnung wirklich lückenlos läuft und sich **auch von der Uhr starten lässt, wenn die
   iPhone-App geschlossen ist**: **Einstellungen → Aufzeichnung → „Immer“ erlauben anfragen** und in der iOS-Abfrage
   **„Immer erlauben“** wählen.
5. Unter **Einstellungen → Fahrzeuge** deine Fahrzeuge anlegen – dann kannst du sie auf iPhone und Uhr auswählen.
6. **Auf der Uhr** die App „GPS Tracker“ öffnen. Sie zeigt sofort die Kilometer und den Zustand vom iPhone.

<p>
<img src="bilder/live.png" width="200" alt="iPhone: Live-Karte mit Start/Stopp, Privat/Geschäftlich und Fahrzeug">
&nbsp;
<img src="bilder/watch-start.png" width="180" alt="Apple Watch: Kilometer der Fahrt und Start/Stopp">
<img src="bilder/watch-schalter.png" width="180" alt="Apple Watch: Privat/Geschäftlich und Fahrzeug">
<img src="bilder/watch-fahrzeug.png" width="180" alt="Apple Watch: Fahrzeugauswahl">
</p>

## Optional: An einen eigenen Server übertragen

Ohne Server funktioniert alles – die Daten bleiben dann nur auf deinem iPhone (und in deinen Backups).
Wer einen eigenen **Tracking-Viewer** betreibt (ein kleiner Server für zuhause, z. B. auf einem NAS), trägt ihn unter
**Einstellungen → Serverziele** ein: Adresse, Benutzer, Passwort, Schalter an. Details stehen in der
[Bedienungsanleitung](bedienung.md#5-server-übertragung-einrichten) und in der
[Server-Schnittstelle](server-schnittstelle.md).

---

## Hilfe, wenn etwas nicht klappt

| Problem | Lösung |
|---|---|
| Der Link öffnet nur eine Webseite | TestFlight ist noch nicht installiert (Schritt 1) oder der Link wurde am Mac/PC geöffnet – bitte auf dem iPhone öffnen. |
| „Diese Beta ist voll“ / „nimmt keine Tester mehr an“ | Beim Herausgeber der Einladung melden. |
| Die Uhr zeigt „Warte auf das iPhone …“ | Die iPhone-App einmal öffnen; Bluetooth am iPhone muss an sein und die Uhr in der Nähe. |
| Start von der Uhr klappt nur bei offener iPhone-App | Standortzugriff auf **„Immer“** stellen (Schritt 4, Punkt 4). |
| Keine Fahrzeuge auf der Uhr | Erst auf dem iPhone unter **Einstellungen → Fahrzeuge** anlegen und auf „Aktiv“ lassen. |
| Die Watch-App fehlt in der Watch-App des iPhones | iPhone und Uhr kurz neu starten; die Uhr braucht watchOS 11 oder neuer. |

## Was mit deinen Daten passiert

Kurz: Alles bleibt auf deinem iPhone, solange du keinen eigenen Server einträgst. Es gibt kein Konto, keine Werbung
und kein Tracking durch Dritte. Die vollständige [Datenschutzerklärung](datenschutz.md) erklärt die Einzelheiten.
