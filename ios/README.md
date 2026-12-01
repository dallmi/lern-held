# 🦁 Lern-Held als iPhone-/iPad-App

Native iOS-App (Swift/SwiftUI), die genau dieselben Spiele wie die Web-Version enthält.
Es gibt nur **eine** Quelle für die Spiele: die `index.html` im Hauptordner. Die App
bringt sie mit und läuft komplett offline.

## Aufbau

| Datei | Zweck |
|---|---|
| `project.yml` | Projektdefinition für [XcodeGen](https://github.com/yonaskolb/XcodeGen), daraus entsteht `LernHeld.xcodeproj` |
| `LernHeld/LernHeldApp.swift` | App-Einstieg, Vollbild, Audio-Einstellungen |
| `LernHeld/GameWebView.swift` | zeigt die Spiele an, sperrt Links ins Internet, native Dialoge |
| `LernHeld/BundleSchemeHandler.swift` | liefert `index.html` aus dem App-Bundle unter `lernheld://app/` aus |
| `LernHeld/NativeSpeech.swift` | native Sprachausgabe (iOS-Stimmen, auch Premium/Enhanced) |
| `LernHeld/PersistentStorage.swift` | Sicherungskopie von Sammel-Album & Statistik |
| `LernHeld/NativeBridge.js` | verbindet die Spiele mit den nativen Funktionen |
| `LernHeld/PrivacyInfo.xcprivacy` | Datenschutz-Manifest für Apple (keine Daten, kein Tracking) |
| `LernHeldUITests/` | Rauchtest: App startet, Menü erscheint, ein Spiel öffnet sich |

**Was die App gegenüber der Web-Version besser kann:**
- Sprachausgabe läuft über die native iOS-Sprachausgabe: sofort ab dem ersten Tipp, mit den besten installierten Stimmen und auch bei eingeschaltetem Lautlos-Schalter
- Sammel-Album und Statistik werden zusätzlich im App-Speicher gesichert (iOS darf Web-Speicher sonst unter Platzmangel löschen)
- echtes Vollbild ohne Browser, App-Icon, Startbildschirm, kein Zoomen/Wackeln
- keine Links ins Internet (wichtig für die Kinder-Kategorie im App Store)

## 1. Projekt öffnen (einmalig)

Voraussetzung: Xcode 16 oder neuer.

```bash
brew install xcodegen
```

```bash
cd ios && xcodegen
```

```bash
open LernHeld.xcodeproj
```

`xcodegen` nach Änderungen an `project.yml` erneut ausführen. Das erzeugte Projekt liegt
bewusst nicht im Git.

## 2. Im Simulator ausprobieren

In Xcode oben ein Gerät wählen (z. B. „iPhone 16“) und ▶︎ drücken.

## 3. Auf dem eigenen iPhone installieren

1. Xcode ▸ Settings ▸ Accounts: mit der Apple-ID anmelden.
2. Projekt „LernHeld“ ▸ Target „LernHeld“ ▸ **Signing & Capabilities** ▸ **Team** wählen.
   Falls die Bundle-ID schon vergeben ist: `com.dallmi.lernheld` in `project.yml` ändern.
3. iPhone per Kabel verbinden, am iPhone: Einstellungen ▸ Datenschutz & Sicherheit ▸
   **Entwicklermodus** einschalten (Neustart).
4. In Xcode das iPhone als Ziel wählen und ▶︎ drücken.

Mit einer kostenlosen Apple-ID läuft die App 7 Tage lang, danach einfach neu installieren.
Mit dem Apple Developer Program (siehe unten) gilt die Installation 1 Jahr, und über
TestFlight lässt sie sich auch an Familie und Freunde verteilen.

## 4. Spiele aktualisieren

`index.html` wie gewohnt ändern. Die App übernimmt sie beim nächsten Build automatisch.
Vor einem Upload in den App Store in `project.yml` die Build-Nummer erhöhen
(`CURRENT_PROJECT_VERSION`) und bei sichtbaren Neuerungen auch `MARKETING_VERSION`.

Jeder Push, der `ios/` oder `index.html` ändert, baut die App außerdem automatisch auf
GitHub (Workflow „iOS-App“) und testet sie im iPhone-Simulator. Die Screenshots liegen
dort als Artefakt.

## 5. Automatisch zu TestFlight (ohne Mac)

Die GitHub Action „iOS-App“ baut die App, testet sie und lädt sie danach signiert zu
TestFlight hoch. Das passiert bei jedem Push auf `main`, per Hand unter
Actions ▸ iOS-App ▸ **Run workflow** oder wenn eine Commit-Nachricht `[testflight]` enthält.
Die Build-Nummer zählt automatisch hoch.

**Einmalige Einrichtung (ca. 10 Minuten):**

1. **Bundle-ID registrieren:** <https://developer.apple.com/account/resources/identifiers/list>
   ▸ ＋ ▸ *App IDs* ▸ *App* ▸ Beschreibung „Lern-Held“, *Explicit* `com.dallmi.lernheld`,
   keine Capabilities ankreuzen ▸ Register.
2. **App anlegen:** <https://appstoreconnect.apple.com> ▸ Apps ▸ ＋ ▸ *Neue App*:
   iOS, Name „Lern-Held“ (falls vergeben: „Lern-Held – Kinderspiele“), Sprache Deutsch,
   Bundle-ID aus Schritt 1, SKU `lernheld`, Zugriff *Voller Zugriff*.
3. **API-Schlüssel erstellen:** App Store Connect ▸ *Benutzer und Zugriff* ▸ *Integrationen*
   ▸ *App Store Connect API* ▸ *Team-Schlüssel* ▸ ＋, Name „GitHub TestFlight“,
   Zugriff **Admin** (nötig, damit Apple die App in der Cloud signieren darf).
   Die `.p8`-Datei herunterladen. Das geht nur ein einziges Mal, also gut aufbewahren.
   Notieren: **Schlüssel-ID** (in der Liste) und **Issuer-ID** (über der Liste).
4. **Team-ID** nachsehen: <https://developer.apple.com/account> ▸ *Mitgliedschaft* (10 Zeichen).
5. **GitHub-Secrets anlegen:** <https://github.com/dallmi/lern-held/settings/secrets/actions>
   ▸ *New repository secret*, viermal:

   | Name | Wert |
   |---|---|
   | `APPLE_TEAM_ID` | Team-ID aus Schritt 4 |
   | `APP_STORE_CONNECT_KEY_ID` | Schlüssel-ID aus Schritt 3 |
   | `APP_STORE_CONNECT_ISSUER_ID` | Issuer-ID aus Schritt 3 |
   | `APP_STORE_CONNECT_API_KEY` | kompletter Inhalt der `.p8`-Datei (mit Kopf- und Fußzeile) |

**Auf dem iPhone installieren:**
1. In App Store Connect ▸ Lern-Held ▸ *TestFlight* ▸ *Interne Tests* ▸ ＋ eine Gruppe
   (z. B. „Familie“) anlegen, dich selbst hinzufügen und *Builds automatisch verteilen*
   einschalten.
2. Die App **TestFlight** aus dem App Store laden, mit derselben Apple-ID anmelden und
   Lern-Held installieren.

Interne Tester (bis zu 100 Personen aus deinem App-Store-Connect-Team) bekommen jeden Build
sofort und ohne Prüfung durch Apple. Für Familie und Freunde ohne eigenen Team-Zugang gibt es
unter *Externe Tests* einen öffentlichen Einladungslink. Dafür prüft Apple jeden Build
kurz (meist unter einem Tag). Ein TestFlight-Build läuft 90 Tage.

## 6. Kostenlos im App Store veröffentlichen

**Einmalig:**
1. **Apple Developer Program** beitreten: <https://developer.apple.com/programs/>
   (99 USD/Jahr, auch für kostenlose Apps nötig). Als Privatperson anmelden, dann
   erscheint dein Name als Anbieter.
2. In Xcode das Team auf dieses Konto stellen.
3. In **App Store Connect** (<https://appstoreconnect.apple.com>) ▸ Apps ▸ ＋ ▸ Neue App:
   Plattform iOS, Name, Primärsprache Deutsch, Bundle-ID `com.dallmi.lernheld`, SKU z. B. `lernheld`.
   Ist der Name „Lern-Held“ schon vergeben, z. B. „Lern-Held – Kinderspiele“ verwenden.
   (Der Name unter dem App-Icon bleibt „Lern-Held“.)

**Für jede Version:**
1. Xcode: Ziel **Any iOS Device (arm64)** ▸ Product ▸ **Archive**.
2. Im Organizer ▸ **Distribute App** ▸ **App Store Connect** ▸ Upload.
3. Optional zuerst per **TestFlight** auf dem eigenen iPhone testen.
4. In App Store Connect die Angaben ausfüllen (Vorschläge unten), Build auswählen,
   **Zur Prüfung einreichen**. Die Prüfung dauert meist 1–3 Tage.

### Angaben für App Store Connect (Vorschläge)

| Feld | Inhalt |
|---|---|
| Untertitel (max. 30) | Lernspiele für Vorschulkinder |
| Kategorie | Bildung (zweite: Spiele ▸ Lernspiele) |
| Kinder-Kategorie | „Für Kinder“ ▸ Altersgruppe **5 Jahre und jünger** (oder 6–8) |
| Preis | Kostenlos (Preis-Stufe 0), alle Länder |
| Datenschutz-URL | https://dallmi.github.io/lern-held/datenschutz.html |
| Support-URL | https://github.com/dallmi/lern-held |
| App-Datenschutz | **„Keine Daten erfasst“** |
| Altersfreigabe | alle Fragen mit „Nein“ beantworten → 4+ |
| Verschlüsselung | bereits in Info.plist beantwortet (keine) |
| Schlüsselwörter (max. 100) | Kinder,Lernspiel,Kindergarten,Vorschule,Buchstaben,Zahlen,Englisch,Flaggen,Memory,Labyrinth,offline |

**Beschreibung:**

> Lern-Held: bunte Lernspiele für Kinder im Kindergartenalter, ohne Werbung, ohne Konto, ohne Internet.
>
> Große Tipp-Flächen, gesprochene Anweisungen und sofortige Erfolgserlebnisse mit Sternen und Konfetti. Falsche Antworten sind nie schlimm, nur ein freundliches „Versuch's nochmal!“.
>
> • Buchstaben & Lesen: Buchstaben-Detektiv, Reim-Held, Wörter schreiben, Lese-Held
> • Zahlen & Logik: Zähl-Held, Plus- & Minus-Held, Zahlen malen, Muster-Held
> • Welt & Sprache: Flaggen, Hauptstädte mit gezeichneten Sehenswürdigkeiten, Englisch, Schwedisch, Farben & Formen
> • Ziehen & Spielen: Puzzles legen, kranke Tiere verarzten, Geburtstagskuchen backen, Schatten finden und in Körbe sortieren
> • Ballons & Musik: Zahlen- und Buchstaben-Ballons platzen lassen, Xylophon spielen und Kinderlieder mitspielen
> • Spaß & Gedächtnis: Tier-Geräusche, Memory, Tiere anmalen, Such-Held (Wimmelbild)
> • Labyrinthe: drei Varianten vom einfachen bis zum großen Irrgarten
> • Sammel-Album: jede gewonnene Runde schenkt ein neues Tier für den eigenen Zoo
>
> Für Eltern: Statistik je Spiel und ein Spielzeit-Wecker.
>
> Datenschutz: Lern-Held sammelt keinerlei Daten. Alles bleibt auf dem Gerät.

**Notizen für die App-Prüfung (Feld „Notes“):**

> Lern-Held is a free, offline educational game collection for preschool children (German UI). All content is bundled in the app; it makes no network requests, has no accounts, ads, analytics or in-app purchases, and contains no external links. Spoken instructions use AVSpeechSynthesizer. Game progress is stored locally only.

**Screenshots:** Pflicht sind iPhone 6,9" (z. B. Simulator „iPhone 16 Pro Max“) und, weil
die App auch auf dem iPad läuft, iPad 13" (Simulator „iPad Pro 13-inch“). Im Simulator
mit ⌘S aufnehmen, 3–5 Stück je Gerät (Menü, ein Spiel, Gewinn-Konfetti, Sammel-Album).

### Worauf Apple bei Kinder-Apps achtet (alles bereits erfüllt)
- keine Werbung, keine Analyse-Tools von Drittanbietern, kein Tracking ✔︎
- keine Links nach außen und keine Käufe, daher auch keine Eltern-Sperre („Parental Gate“) nötig ✔︎
- Datenschutzerklärung vorhanden ✔︎
- App funktioniert vollständig ohne Internet ✔︎
