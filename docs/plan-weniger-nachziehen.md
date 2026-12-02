# Plan: Weniger nachziehen, eigenes Theme (2026-12-01)

Anlass: Quartz 5.4.0 bis 5.4.2 (30.11. und 1.12.), neun Releases in 22 Tagen seit 5.1. Drei Stellen in
QuartzHub sind dadurch falsch geworden, alle drei, weil QuartzHub eine Regel von Quartz in Swift
nachbaut (npm-Plugins unter `.quartz/plugins/@scope/name`, npm-Pins im Lockfile, Schriften folgen
`theme`). Wo QuartzHub Quartz fragt, kostete 5.4 nichts: Das Config-Schema wurde umgebaut, „Weitere
Einstellungen“ las es gleich (gemessen), `qh-check quartz-facts` meldete die geänderte Schrift-Voreinstellung.

Richtung (Gespräch mit dem Nutzer, 2026-12-01):
- QuartzHub ist für eine **komplett eigene Website** aus einer Obsidian-Vault da, mit den eigenen
  Plugins (Navigationen, Layout-Boxen, Formulare, Mehrsprachigkeit). Das eigene Gestaltungssystem bleibt
  der Kern. Quartz ist die Engine: wie Notizen zur Seite werden (Links, Bases, Canvas, Schriften laden)
  entscheidet Quartz, wie die Website aussieht und aufgebaut ist, gestaltet man in QuartzHub.
- Quartz geht sichtbar Richtung Obsidian (35 von 129 Changelog-Einträgen seit 5.1 nennen Obsidian;
  `@quartz-themes/core` 3 lädt jedes Obsidian-Theme). Das eigene Gestaltungssystem soll diese
  Schnittstelle nutzen, statt neben ihr zu stehen.

Entschieden (Nutzer, 2026-12-01):
- **C:** Kern-Updates und neue Projekte dürfen auf die geprüfte Quartz-Fassung zielen; Fixes von Quartz
  kommen dann erst nach der Prüfung bei den Nutzern an.
- **B:** Ein Obsidian-Theme ist als Ausgangspunkt denkbar. Der **Export als Obsidian-Theme ist ein echtes
  Ziel, darf die Gestaltung aber nicht einschränken.**
- Standard-Markdown (ohne Obsidian) bleibt ein Nebenweg über Quartz' Plugins (`preset: "strict"`); kein
  Teil dieses Plans.

Dazu die Antworten auf die Fragen des ersten Entwurfs (Nutzer, 2026-12-01):
- **C streng:** nur bis `testedQuartz`, auch keine Patch-Releases darüber.
- **Alter Weg:** Projekte auf Wunsch umstellen, den alten Weg (Basis-Farben in der Config, Variablen in
  `_quartzcontrol.scss`) nach einer Übergangsfassung entfernen.
- **Community-Theme als Start wird kopiert:** Weil ein eigenes Theme als Obsidian-Theme exportierbar sein
  soll, wird ein Community-Theme, von dem man ausgeht, zum eigenen Theme kopiert (mit Herkunft und Lizenz).
  Ein Community-Theme unverändert benutzen bleibt daneben möglich (Reiter Community-Themes wie heute).
- **QuartzHub bringt ein eigenes Theme mit,** gestaltet wie die eingebaute Vorlage qc-basic.
- **`extends` (A3) gehört in diesen Plan.**

Reihenfolge: **C** zuerst (nimmt sofort den Druck), dann **A0/A1** mit dem Heben auf 5.4.2, dann **A3** und **B**
(B mit seiner Messung), **A2** dazwischen, wo es B berührt.

## C: Kern-Updates zielen auf die geprüfte Fassung

Heute: `CoreUpdate.aim` (`.latestRelease`) und `ProjectCreator` nehmen das neueste Release derselben
Hauptversion (`CoreUpdate.newest`). `CoreUpdate.testedQuartz` (5.3.1) ist nur ein Hinweis
(`untested`), die Frage vor dem Update nennt ihn zuerst.

1. **Ziel begrenzen.** `aim` und `ProjectCreator` nehmen das neueste Release `≤ testedQuartz`
   (derselben Hauptversion). Ein neueres Release kennt der Status weiter (`untestedRelease`), als
   Information, nicht als Ziel.
2. **Weiter nur ausdrücklich.** Die Seite Updates nennt das neuere Release mit „noch nicht mit QuartzHub
   geprüft“ und bietet „Trotzdem auf <Version> aktualisieren“ an, mit Frage (sichere Antwort zuerst).
   Beim Anlegen eines Projekts gibt es diese Wahl nicht.
3. **Ein Projekt über der geprüften Fassung** (vom Branch angelegt oder trotzdem aktualisiert): Updates
   und Übersicht sagen es in einem Satz, nichts wird gesperrt.
4. **Heben** bleibt der Ablauf aus `docs/release.md` (Demo-Projekt über Updates heben, `quartz-facts`,
   Export-Prüfungen, Rauchtest); er bekommt den Punkt „Folgen der Release-Notes gegen QuartzHub lesen“
   mit einem Eintrag in `decisions/phase-5-gleichstand.md` je gehobener Fassung.
5. Tests: `aim` mit Releases über, gleich und unter `testedQuartz`, mit neuerer Hauptversion; Gegenprobe
   (ohne Begrenzung rot). Texte de/en, Handbuch Teil Updates (7.1) und Projekt anlegen.

Streng `≤ testedQuartz`, auch für Patch-Releases (entschieden): Auch Patches haben Verhalten geändert
(5.4.1 Links, 5.4.2 Schriften).

## A: Quartz fragen statt nachbauen

Regel (Erweiterung der Konvention vom 2026-11-28): **Was Quartz als Funktion oder Ausgabe hat, ruft
QuartzHub auf; eine Abschrift in Swift ist die Ausnahme und hat eine Gegenprobe gegen Quartz' eigene
Funktion.**

### A0: Bestandsaufnahme und Technik (Messung, kein Umbau)

Eine Tabelle in `decisions/`: jede Stelle, an der QuartzHub eine Quartz-Regel nachbaut, mit Quartz-Datei,
Swift-Stelle, Weg zum Fragen, Risiko. Erste Liste (Kommentare in `Sources`, die Quartz-Dateien nennen):

| Regel | Quartz | QuartzHub | Mögliche Antwort |
|---|---|---|---|
| Wo ein Plugin liegt | `cli/plugin-data.js` `resolvePluginDir`, `cli/npm-plugins.js` | `PluginSchemaReader.packageDirectory`, `pageTypeEntry`, `PluginSource.isNpm`, `SiteFonts` | JS-Modul des Projekts aufrufen |
| Was ein Lockfile-Eintrag ist | `cli/npm-plugins.js` `isNpmLockEntry`, `latestNpmVersion` | `PluginUpdates.check`, `ProjectPaths.rewriteLockfile` | JS-Modul des Projekts |
| Wer Schriften lädt | `plugins/builtins/fonts.ts` `fontOriginOf`, `Head.tsx`, `componentResources.ts` | `FontDelivery.loaders`, `coreDownloadsGoogleFonts`, `GoogleFontRequest`, `BuiltinProcessing` | TS: messen, ob aufrufbar; sonst Abschrift mit Gegenprobe |
| Zusammengesetzte Config (`extends`) | `cli/plugin-data.js` `resolveEffectiveConfig` | `ConfigFile` liest die Datei als ganze Config | JS-Modul des Projekts (A3) |
| Variablen aus `theme` | `util/theme.ts` `joinStyles` | `CssVariables` | Teil von B |
| Layout-Zeilen, Bedingungen | `components/Flex.tsx`, `plugins/loader/conditions.ts` | `LayoutBoard` | Bedingungen schon über `quartz-facts` |
| Build-Ausgabe, Argumente | `build.ts`, `cli/handlers.js` | `BuildOutputGuard`, `BuildService`, `Sync` | prüfen |
| Pfade, Slugs | `util/path.ts` | `LocaleFiles` | prüfen |
| Doctor-Ausgabe | `plugin doctor` (Text) | `PluginDoctorReport` (liest den Text) | gibt es kein `--json`, bleibt es |

Dazu die Technik messen, an einer Wegwerf-Kopie mit Quartz 5.4.2:
- Lassen sich `quartz/cli/*.js` (reines ESM) aus einem Helfer mit dem Node aus `Runtime/` und dem Projekt
  als Arbeitsordner laden, in welcher Zeit, ohne Nebenwirkung (`plugin-data.js` liest beim Laden Pfade
  aus `process.cwd()`)?
- Lässt sich `fonts.ts` mit Node 24s Typ-Entfernung laden, oder scheitert es an Importen ohne Endung
  bzw. an TSX? Wenn nein: Abschrift mit Feature-Erkennung (`fontOriginOf` deklariert) und einem
  `scripts/*-golden.mjs`, der Quartz' Funktion über dessen eigenes esbuild ausführt.
- Ein Helfer je Anfrage oder ein Helfer `quartz-call` mit mehreren Fragen in einem Aufruf (die Regel
  „ein Helfer ist ein Aufruf“ bleibt: JSON rein, JSON raus, Frist).

### A1: Die drei Befunde aus 5.4, mit der Technik aus A0

1. Plugin-Ort: `packageDirectory` und `pageTypeEntry` fragen Quartz' Regel (in `package.json` →
   `node_modules`, sonst `.quartz/plugins/@scope/name`); `SiteFonts` geht eine Ebene tiefer unter `@scope`.
   Gemessen an einem per `plugin add` installierten npm-Plugin: Optionsformular, Plugin-Variablen,
   `qh-check option-schema`.
2. npm-Pins in Updates: Vergleich über die npm-Version statt `git ls-remote`; Zustand „aktuell“/„neuer
   verfügbar“ wie bei Git-Plugins. Gemessen mit demselben Plugin.
3. Schriften: `FontDelivery.loaders` und die Basis-URL-Warnung nach Quartz' Regel (eingebauter Teil an →
   Quartz lädt nichts selbst; `fontOrigin` ungesetzt folgt `theme`). Gemessen mit gebauten Seiten
   (welche `<link>` und `@font-face` stehen drin) für die vier Fälle Google/Google ohne CDN/lokal/
   eingebaut aus.

Danach `testedQuartz` auf 5.4.2 nach `docs/release.md` heben.

### A2: Die übrigen Stellen der Tabelle

Nach Risiko aus A0, je Stelle ein Commit mit Gegenprobe. Was bewusst Abschrift bleibt, steht mit Grund in
der Tabelle.

### A3: `extends`

Seit 5.4.0 stabil für `default` und lokale Pfade (`https://` experimentell). QuartzHub liest heute die
Datei als ganze Config und sähe bei `extends: default` unvollständige Plugin-Listen.

1. **Messen:** Configs mit `extends: default` und mit einer lokalen Kette (zwei Dateien) an der
   5.4.2-Kopie; was jede Seite von QuartzHub heute daraus macht (lesen, speichern, Vorlagen, Duplizieren,
   Snapshot). Ob Quartz' `resolveEffectiveConfig` aus dem Helfer aufrufbar ist (A0).
2. **Lesen:** was gilt, über Quartz' `resolveEffectiveConfig`; jede Seite zeigt die geltenden Werte.
3. **Schreiben:** nur in die eigene Datei und nur, was abweicht. Ein Wert, den QuartzHub setzt, steht danach
   ausdrücklich in der Datei, damit ein neuer Quartz-Standard ihn nicht still ändert. `null` entfernt einen
   eigenen Wert (der geerbte gilt wieder), wo Quartz einen Standard hat. Keys mit `$` schreibt QuartzHub nicht.
4. **Plugins:** Die Plugin-Liste mit `extends` ist die zusammengeführte; Umsortieren, Ein- und Ausschalten
   und Optionen schreiben einen Eintrag in die eigene Datei, wie Quartz' eigene Plugin-Befehle es tun
   (`plugin-git-handlers.js` sucht dafür „the user's entry for a plugin of the merged configuration“;
   dieselbe Regel abfragen, nicht nachbauen).
5. **Oberfläche:** geerbte Werte als geerbt kennzeichnen, mit „Auf Standard zurücksetzen“, wo ein eigener
   Wert steht. Eine Kette über `https://` nur lesen, mit Hinweis.
6. Vorlagenpakete, Duplizieren und Snapshots nehmen die Dateien der lokalen Kette mit (oder sagen, warum
   nicht). Handbuch Teil Konfiguration.

Ob QuartzHub neue Projekte selbst mit `extends: default` anlegt, entscheidet sich nach der Messung.

## B: Das Gestaltungssystem schreibt ein eigenes Theme

Gelesen, nicht gebaut: `@quartz-themes/core` 3.2.1 (das Quartz 5.4.2 mitbringt) lädt ein Theme auch als
lokale Datei (`./…`, endet auf `.css`), mit Style Settings und `snippets`, und bildet Quartz' Variablen auf
Obsidians ab (`--secondary: var(--text-accent)`, `--light: var(--background-primary)`, `--bodyFont:
var(--font-text)` usw.). Quartz selbst geht heute umgekehrt (`joinStyles`: Obsidians Namen als Aliase der
neun Farben aus `theme.colors`); QuartzHubs Variablen-Katalog (`CssVariables`) kennt beide.

Ziel: Die Gestaltung einer Website ist **ein eigenes Theme in Obsidians Vokabular**, das Quartz über core
lädt wie jedes andere, plus eine **Website-Schicht** für das, was es nur auf der Website gibt.

- **Theme-Schicht** (exportierbar): Farben hell/dunkel, Schriften, Abstände, Callouts usw. als Obsidian-
  Variablen und Regeln, dazu ein `@settings`-Block, wo etwas einstellbar bleiben soll. Läuft in Quartz und
  in Obsidian.
- **Website-Schicht** (nicht im Export): Regeln für Quartz' eigene Bausteine (Explorer, Graph, Suche),
  die Variablen der eigenen Plugins (`--quartz-nav-…` usw.), Frames. Wie heute `custom.scss` und Frames.
- **Nicht einschränkend:** Was sich nicht im Obsidian-Vokabular sagen lässt, gehört in die
  Website-Schicht, nicht weggelassen. QuartzHub zeigt beim Export, was nur auf der Website gilt.

### B0: Messung (vor jeder Entscheidung über das Format)

An einer Wegwerf-Kopie von gui-test (Quartz 5.4.2):
1. Die heutige Gestaltung (Basis, Variablen, eigenes CSS) von Hand als `theme.css` ausdrücken und über core
   als Datei laden; Seiten in hell/dunkel neben der heutigen Fassung rendern (`ScaledSite`, Screenshots).
   Was weicht ab, und warum (Reihenfolge der Layer `@layer obsidian` gegen `custom.scss`, Quartz' Aliase
   gegen core's Abbildung, Schriften über `__quartzFonts`)?
2. Was core mit einem lokalen Theme tut: `@settings`, Modi (`.theme-light`/`.theme-dark`), eingebettete
   Schriften, Cache, Fehlermeldungen.
3. Dasselbe `theme.css` als Theme in Obsidian (Vault **Example**, die einzige, in die geschrieben werden
   darf; `.obsidian/themes/<Name>/` mit `manifest.json`) ansehen: Wie nah ist der Vault an der Website?
4. Ein Community-Theme kopieren: `theme.css` eines Katalog-Themes als eigenes Theme laden; bleiben
   `@settings`, eingebettete Schriften und Modi erhalten? Woher kommt die Lizenz (Repo-Metadaten,
   `LICENSE`-Datei), und wie viele Themes der Liste haben keine?
5. qc-basic zerlegen: Welche Regeln aus `foundation`, `content`, `callouts`, `pages` lassen sich in Obsidians
   Selektoren und Variablen sagen, sodass sie in Quartz (über die Obsidian-Klassen, die core um den Inhalt
   legt) und in Obsidian greifen? Was bleibt Website-Schicht (Header, Navigation, Notizrahmen, Layout,
   Plugins, a11y)? Die Vorlage ist SCSS, ein Theme ist CSS: Kompilieren mit dem Sass des Projekts
   (`sass-check`) oder als CSS pflegen.

Ergebnis als Abschnitt in `decisions/` mit Messung; danach die Fragen unten entscheiden.
Gemessen am 2026-12-02: [`decisions/eigenes-theme.md`](decisions/eigenes-theme.md).

### Zuschnitt nach B0 (2026-12-02)

Entschieden (Nutzer, 2026-12-02, nach B0): Ein eigenes Theme beginnt bei Obsidians Standard und sagt alles in
Obsidians Namen, auch Zeilenbreite und Überschriften; qc-basics Inhaltsregeln werden dafür umgeschrieben. Das
Randmenü wird im Plugin behoben (quartz-navigations `!important`, 0.7.1). Dazu entschieden: Ort `themes/<Name>/`
im Projekt, Schriften von Quartz (`themeFonts: false`).

Was B0 für die Punkte unten heißt (decisions/eigenes-theme.md):

- **Ort:** `themes/<Name>/` im Projekt (`theme.css`, `manifest.json`, bei einer Kopie `LICENSE`), geladen mit
  `theme: ./themes/<Name>`. core nimmt den Ordner so an und liest den Namen aus `manifest.json`; Obsidian nimmt
  denselben Ordner unter `.obsidian/themes/`, Export ist Kopieren.
- **Schriften bleiben bei Quartz:** `themeFonts: false`. Dann entfernt core die Schriften des Themes und nimmt die der
  Config; Lieferung (lokal, Google) und „Stile ▸ Basis“ bleiben, wie sie sind. Dieselbe `theme.css` darf trotzdem
  `--font-*-theme` sagen, damit der Vault im Export dieselben Schriften nennt.
  Ausnahme seit 2026-12-02 (Nutzer): Die Kopie eines Community-Themes behält ihre Schriften.
- **Variablen wandern ins Theme:** Basis-Farben und die Variablen, die Quartz' Namen tragen (`--secondary` …), wirken mit
  einem Theme innerhalb der Seite nicht mehr aus `custom.scss` (core's Brücke an `#quartz-root`, `.center`). Sie werden in
  `theme.css` zu Obsidians Namen (`--background-primary`, `--text-normal`, `--text-accent`, dazu `--color-accent`/
  `--accent-h/s/l` für Obsidians Akzente), je `.theme-light`/`.theme-dark`. Die Variablen der eigenen Plugins
  (`--quartz-nav-…`) bleiben Website-Schicht.
- **Quelle:** die Datei selbst, mit verwalteten Blöcken wie in `custom.scss`; was außerhalb steht, gehört dem Nutzer.
- **QuartzHub Basis:** qc-basics `content` und `callouts` (rund 475 Deklarationen) in `.markdown-rendered …` und Obsidians
  Variablen umgeschrieben, Zeilenbreite und Zeilenhöhe als `@settings`; Rahmen, Kopf, Navigation, Plugins bleiben in der
  Website-Schicht der Vorlage.

### B1 bis B6 (Zuschnitt nach B0)

1. **Format:** wo das Theme im Projekt liegt (Vorschlag: ein Ordner im Format von Obsidians
   Theme-Ordner, `theme.css` + `manifest.json`, damit Export ein Kopieren ist), was die Quelle ist
   (Vorschlag: die Datei selbst mit verwalteten Blöcken wie `custom.scss`, keine zweite Wahrheit in
   `.quartz-gui/`), wie core es lädt (`theme: ./…/theme.css`).
2. **Kern:** Theme lesen/schreiben (`ThemeAuthoring`), Basis-Werte → Obsidian-Variablen, `@settings`-Block,
   Golden Files gegen core's Abbildung.

   **1 und 2 fertig am 2026-12-02** (decisions/eigenes-theme.md, B1): Ordner, Eintrag, verwaltete Blöcke `fonts` und
   `colors` unter `QuartzHub:managed`, Quartz' Farben und Schriften in Obsidians Namen, gegen core's `BRIDGE` und
   `FONT_FAMILY_DECL` geprüft (`scripts/theme-bridge-golden.mjs`) und am Bau gemessen. Den `@settings`-Block schreibt
   erst B3.
3. **QuartzHubs eigenes Theme** aus qc-basic: der Teil aus B0.5, der Theme werden kann, als eingebautes
   Theme (Arbeitsname „QuartzHub Basis“) mit `@settings` für Akzentfarbe, Schriften und Abstände; der Rest
   bleibt Website-Schicht der Vorlage. qc-basic und neue Projekte nutzen es. Schriften: die Noto-Dateien der
   Vorlage (OFL) eingebettet oder als Dateien, wie B0.2 ergibt. Lizenz des Themes festlegen (eigene
   Entscheidung). Ob es später in Obsidians Theme-Liste eingereicht wird, ist eine eigene, nach außen
   sichtbare Entscheidung und nicht Teil des Plans.

   **Theme fertig am 2026-12-02** (decisions/eigenes-theme.md, B3): „QuartzHub Basis“ unter MIT im Kernpaket
   (`Resources/theme-basis/`), `ThemeAuthoring.create(…, start: .basis)`, `@settings` für Zeilenbreite, Zeilenhöhe und
   Abstände (Akzent und Schriften nicht: die kommen aus der Config); Schriften bleiben Quartz' (`themeFonts: false`).
   Am Bau gegen qc-basic gemessen; die gekürzte Website-Schicht liegt in `decisions/eigenes-theme-harness/qc-basic-b3/`.
   Dass qc-basic und neue Projekte es tragen, braucht einen Vorlagenteil für `themes/` und kommt mit 6. In Obsidian
   angesehen (Vault QuartzHub-Example, hell und dunkel).
4. **Seite Stile:** „Eigenes Theme“ als Hauptweg. Start: QuartzHubs Theme, leer (Quartz' bzw. Obsidians
   Standard) oder Kopie eines Community-Themes. Eine Kopie behält Name, Autor, Quelle und Lizenz im Kopf von
   `theme.css` und in `manifest.json`; QuartzHub zeigt die Lizenz, und ohne erkennbare Lizenz sagt es, dass
   die Kopie nicht weitergegeben werden darf (keine Rechtsprüfung, nur das, was das Repo angibt). Basis und
   Variablen bearbeiten das Theme; Eigenes CSS ist die Website-Schicht. Die bestehende
   Style-Settings-Oberfläche arbeitet auch am eigenen Theme. Ein Community-Theme unverändert benutzen
   bleibt im Reiter Community-Themes.

   **Zuschnitt (Nutzer, 2026-12-02):** Ein Reiter „Themes“ statt „Community-Themes“: oben die eigenen Themes mit
   „Neues Theme…“, darunter Obsidians Liste, eine Markierung für das aktive (die Website lädt genau eins). Basis schreibt
   weiter in die Config, und beim Speichern folgen die Blöcke `colors` und `fonts` des aktiven eigenen Themes; ob die
   Quelle später wechselt, entscheidet 6. In vier Schritten, je ein Commit: a) Reiter (auflisten, anlegen aus QuartzHub
   Basis oder leer, verwenden, Style Settings, löschen), b) Basis folgt ins Theme, c) Variablen in Obsidians Namen ins Theme
   (Website-Variablen bleiben in `_quartzcontrol.scss`), d) Kopie eines Community-Themes mit GitHubs Lizenzangabe.

   **a fertig am 2026-12-02** (decisions/eigenes-theme.md, B4a), dazu zwei Fehler der Style-Settings-Form (Übersetzungen,
   Schalter mit Standard „an“).
   **b fertig am 2026-12-02** (B4b): Basis folgt ins Theme, nur in die Blöcke, die es hat.
   **c fertig am 2026-12-02** (B4c): Variablen in Obsidians Namen im Block `variables` des Themes, je Modus.
   **d fertig am 2026-12-02** (B4d): Community-Theme als eigenes kopieren, mit der Lizenz, die GitHub nennt. **B4 ist fertig.**
5. **Export:** als Obsidian-Theme (Ordner oder ZIP; wahlweise direkt in einen Vault), mit Liste dessen, was
   nur auf der Website gilt, und dem Lizenzhinweis einer Kopie.
   **Fertig am 2026-12-02** (decisions/eigenes-theme.md, B5): Ordner, ZIP, Vault (einschalten auf Wunsch), Style Settings nur genannt.
6. **Übergang:** bestehende Projekte (gui-test, Example, QuartzHub-Web) auf Wunsch umstellen, mit
   Snapshot; Vorlagenpakete (`TemplatePackage`, Teil Stile/Theme) anpassen. Der alte Weg (Basis-Farben in
   der Config, Variablen in `_quartzcontrol.scss`) bleibt eine Übergangsfassung lang lesbar und wird dann
   entfernt (entschieden). Neue Dateien liest QuartzControl 1.3 nicht, das ist unkritisch.

   **Zuschnitt (Nutzer, 2026-12-02):** Die Config bleibt Quelle der Farben und Schriften, das eigene Theme folgt (wie
   B4). Der Weg ohne eigenes Theme (Quartz' Standard oder ein Community-Theme unverändert, Variablen in Quartz' Namen in
   `_quartzcontrol.scss`) bleibt vollwertig und wird **nicht** entfernt; das ersetzt den Satz oben. „Auf eigenes Theme
   umstellen…“ macht an einem qc-basic-Projekt alles in einem Schritt nach einem Snapshot: „QuartzHub Basis“ anlegen und
   verwenden, Variablen in Obsidians Namen hinein, qc-basics `content`, `callouts` und `components-note` auf die
   Website-Schicht kürzen, nur wo die Datei unverändert qc-basics ist (geänderte bleiben und werden genannt). Die neue
   Grundvorlage ersetzt `qc-basic.qtpl` unter derselben Adresse; ältere Fassungen bekommen damit ein Projekt ohne Theme-Ordner.
   In vier Schritten: a) der Vorlagenteil „Theme“ trägt den Ordner eines eigenen Themes, b) Umstellen im Kern, c) Umstellen
   in der App, d) die Grundvorlage mit QuartzHub Basis.
   **Fertig am 2026-12-02** (decisions/eigenes-theme.md, B6a bis B6d). `components-note.scss` bleibt: Die Mehrhöhe der
   Eigenschaften kommt von Obsidians Regeln für Quartz' Klassen, nicht von qc-basic (B6b). Hochladen der Grundvorlage und
   Neuerzeugen der Example-Vorlage gehören zum Release.
7. **Handbuch** Teil Gestaltung (4), Aufnahmen, `decisions/`, Rauchtest.
   **Fertig am 2026-12-02** (decisions/eigenes-theme.md, B7): Teil 5.6 „Themes“ unter dem alten Dateinamen, die übrigen
   Seiten nachgezogen, neue Aufnahmen; Rauchtest grün. **Plan B ist fertig.**

## Noch offen

- Ob QuartzHub neue Projekte mit `extends: default` anlegt (nach der Messung in A3).
