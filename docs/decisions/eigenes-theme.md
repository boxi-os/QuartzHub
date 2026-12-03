# Eigenes Theme (Plan B)

Messungen zu Teil B von [`plan-weniger-nachziehen.md`](../plan-weniger-nachziehen.md): Die Gestaltung einer Website
als eigenes Theme in Obsidians Vokabular, das Quartz über `@quartz-themes/core` lädt, plus eine Website-Schicht.

## B0: Messung (2026-12-02)

Wegwerf-Kopie von gui-test, mit QuartzHubs `CoreUpdate` auf Quartz 5.4.2 gehoben (core 3.2.1), `origin` entfernt.
Gebaut mit `npx quartz build`, angesehen und gemessen in Chrome (QuartzControls `playwright-core`, 1400 × 1000,
Seite `grundlagen/farben`, hell und dunkel; Messskript liest Lage, Schrift und Variablen per `getComputedStyle`).
core's Quelltext aus der Source-Map von `dist/index.js` gelesen.

### Wie core 3 arbeitet

core ist kein Theme-Lader, sondern ein **Umsetzer**: Er schreibt Obsidian-CSS auf Quartz' DOM um (`convertObsidianCss`,
Spezifität bleibt erhalten) und legt Obsidians eigenes `app.css`, schon umgesetzt und mitgeliefert, **unter jedes
Theme**, auch unter ein lokales und unter „Obsidian default“. Quartz 5.4 rendert den Inhalt schon in Obsidians Form:
`markdown-preview-view markdown-rendered` am Inhalt, `el-p`, `el-h2` usw. um jeden Block.

Die Schichten der fertigen Website (Quartz `componentResources.ts`, core `compose.ts`):

1. `@layer quartz-base`: Quartz' Farben und Schriften aus der Config, Grundstile, **das CSS aller Komponenten und
   Plugins** (`componentCss.ts` packt es immer hier hinein).
2. `@layer obsidian`: zuerst `all: revert` für Quartz' Grundstile im Notizinhalt, dann Obsidians `app.css`, das Theme,
   die Style Settings. Dazu eine Brücke `:where(body, #quartz-root, .center) { --secondary: var(--text-accent); … }`,
   die Quartz' neun Farben und drei Schriften auf Obsidians Variablen zeigt.
3. Ohne Layer: `custom.scss`, also die Website-Schicht.

Das Theme kommt als eigene Datei `static/resource-style-<hash>.css`; `index-<hash>.css` bleibt unverändert.

### B0.1: Die heutige Gestaltung als `theme.css`

gui-test (qc-basic) als Theme `themes/GuiTest/` (`theme.css` + `manifest.json`): die neun Farben je Modus auf
Obsidians Variablen (`.theme-light`/`.theme-dark`, Umkehrung der Brücke), Noto über `--font-*-theme`, `themeFonts: false`.
core: „GuiTest: 3 rules converted“. Ergebnis neben der heutigen Fassung:

- **Farben** kommen an, hell und dunkel; Quartz' eigene Bausteine (Inhaltsverzeichnis, Explorer) folgen über die Brücke.
- **Die Variablen der Website-Schicht verlieren innerhalb der Seite.** gui-test setzt `--secondary: #399617` auf
  `:root body` (`_quartzcontrol.scss`, ohne Layer). core setzt die Brücke aber auch auf `#quartz-root` und `.center`; dort
  wird `--secondary` wieder `var(--text-accent)`, und ein Wert am Element schlägt jeden geerbten. Gemessen an `.center`:
  heute `#399617`, mit Theme `#1463a3`.
- **Das Randmenü von quartz-navigations bricht.** Obsidians `app.css` setzt `html, body { margin: 0; padding: 0 }` in
  `@layer obsidian` und schlägt damit `html.quartz-nav-rail-push-left body { padding-left: … }` aus dem Komponenten-CSS
  (`@layer quartz-base`). Gemessen: `body` `padding-left` 104 px → 0, Seitentitel x 118 → 14, `.center` x 124 → 20; Kopf und
  Titel liegen unter dem Randmenü. **Dasselbe mit dem Community-Theme „Minimal“** (gemessen: 0 px), also schon heute für
  jedes Projekt mit Randmenü und Community-Theme. Gegenprobe: dieselbe Regel ohne Layer in `custom.scss` → 104 px, alles an
  seinem Platz. Ein Plugin selbst kommt nur mit `!important` darüber (wichtige Deklarationen einer früheren Schicht schlagen
  spätere). Die übrigen eigenen Plugins (layout-box, forms, multilanguage) liegen ebenso unter dem Theme; einzeln nicht gemessen.
- **Der Notizinhalt wird Obsidians:** lesbare Zeilenbreite 700 px zentriert (heute 892 px volle Spalte), Zeilenhöhe 24 statt
  25,6 px, Anker-Symbole an Überschriften, Titel und Überschriften in `--text-normal` statt `--dark`. Wo qc-basic eine
  Eigenschaft selbst setzt (ohne Layer), gewinnt qc-basic; wo es sich auf Quartz' Grundstile verlässt, gilt jetzt Obsidian.

Folge für B: Ein eigenes Theme beginnt nicht bei qc-basic, sondern bei Obsidians Standard. Was die Website anders will,
muss das Theme selbst sagen (`--file-line-width`, `--line-height-normal`, Überschriften-Variablen) oder die Website-Schicht.
Variablen der Website-Schicht, die Quartz' Namen tragen (`--secondary` …), wirken mit Theme nur noch, wenn sie auch
`#quartz-root` und `.center` treffen; richtiger ist, sie im Theme in Obsidians Namen zu sagen.

### B0.2: Was core mit einem lokalen Theme tut

- **Pfad:** angenommen, wenn er mit `./`, `../`, `/`, `~` beginnt oder auf `.css` endet; ein Ordner heißt `<ordner>/theme.css`,
  der Name kommt aus `manifest.json` (sonst der Ordnername). Kein Cache: die Datei wird bei jedem Bau gelesen.
- **`@settings`:** gelesen wie vom Style-Settings-Plugin. Mit einer Style-Settings-Datei (`styleSettings: <pfad>`) wirkten
  eine `variable-themed-color` (`guitest@@guitest-accent@@light` → `#a20` an `.center`) und ein `class-toggle`
  (Zeilenbreite 900 px). Quartz' Schema warnt bei einem Pfad „should be an object“, core nimmt ihn trotzdem.
- **Modi:** `.theme-light`/`.theme-dark` werden zu Quartz' `[saved-theme]`; die Modi aus Obsidians Liste gibt es für ein
  lokales Theme nicht, es gilt `mode` aus der Config.
- **Eingebettete Schriften:** mit `themeFonts: true` legt core eine `@font-face` mit `data:`-Adresse als Datei ab
  (`static/plugins/quartz-themes/fonts/<hash>.ttf`, „1 embedded fonts moved“); mit `false` entfernt er die Schriften des
  Themes. Mit `true` beginnt die Schriftliste mit `"??"`, Obsidians Platzhalter für eine eigene Schrift.
- **Fehler:** ein fehlender Ordner überspringt das Plugin mit „theme file not found: …“, der Bau läuft weiter (Exit 0,
  „1 error — the build continued“). QuartzHubs `ThemeBuildLog` meldet solche Läufe schon.

### B0.4: Ein Community-Theme kopieren

- Minimals `theme.css` und `manifest.json` (9.1.4, aus core's Cache) als `themes/MinimalKopie/`: dasselbe Stylesheet wie
  `theme: minimal`, **byte-gleich** (`resource-style-915e8557.css`, 446.886 Byte, in beiden Bauten, `themeFonts: false`;
  nachgeprüft am 2026-12-02, alle zehn `resource-style-*.css` der Seite gleich. Hier stand zuerst `f58522a5`, eine
  473-Byte-Datei, die jeder Bau hat; das Ergebnis hält, der Beleg war die falsche Datei). `@settings` (drei
  Blöcke) und Regeln bleiben, nur die Modi der Liste und die Versionsangabe im Log fallen weg.
- **Lizenz:** `manifest.json` hat kein Feld dafür. GitHubs Angabe aller 1.017 Repos der Liste (`community-css-themes.json`,
  per `gh api graphql`, `licenseInfo.spdxId`): 824 MIT, 67 GPL-3.0, 24 Unlicense, 7 CC0, 6 AGPL-3.0, 6 Apache-2.0, 5 GPL-2.0,
  14 andere; **33 ohne Lizenz, 34 mit einer Datei, die GitHub nicht erkennt** (`NOASSERTION`). 67 von 1.017 (6,6 %) haben
  also keine erkennbare Lizenz. Die Kopie braucht die Lizenz im Kopf von `theme.css` oder als `LICENSE` im Ordner (Obsidian
  ignoriert weitere Dateien im Theme-Ordner).

### B0.5: qc-basic zerlegt

Jede Teil-Datei mit dem Sass des Projekts kompiliert, jede Regel nach ihrem Selektor eingeordnet (Deklarationen gezählt;
Heuristik, kein Urteil je Regel):

| Datei | Inhalt | Rahmen | Variablen | unklar |
|---|---:|---:|---:|---:|
| content | 414 | 12 | 0 | 8 |
| callouts | 61 | 0 | 1 | 0 |
| components-note | 72 | 145 | 0 | 49 |
| pages | 58 | 96 | 0 | 160 |
| foundation | 22 | 23 | 16 | 11 |
| layout, header, navigation, Plugins | 22 | 868 | 6 | 7 |
| übrige (a11y, fix-heading-fonts) | 16 | 12 | 0 | 9 |
| **Summe** (dazu 17 gemischt) | **665** | **1.146** | **23** | **244** |

Ein Drittel betrifft den Notizinhalt und kann Theme werden: Überschriften, Absätze, Listen, Code, Tabellen, Callouts. Weil
Quartz Obsidians Klassen rendert, greifen solche Regeln in Obsidians Selektoren (`.markdown-rendered h2`, `.callout`) und
Variablen (`--h2-size`, `--callout-…`) in Quartz und in Obsidian. qc-basic schreibt heute `article …` und Quartz' Variablen;
das müsste umgeschrieben werden. Gut die Hälfte ist Website-Rahmen (Kopf, Navigation, Layout, Plugins) und bleibt
Website-Schicht. Die unklaren sind vor allem Bases-Ansichten und Notiz-Eigenschaften: Beides hat Obsidian auch, mit
eigenem DOM (`.metadata-…`), das core umsetzt; ob qc-basics Regeln dort Theme werden können, ist offen.

Ein Theme ist CSS, qc-basic SCSS. Von 23 Variablen-Deklarationen abgesehen nutzt qc-basic SCSS vor allem für `@use` und
Verschachtelung; kompiliert ist es gewöhnliches CSS.

### B0.3: Dasselbe Theme in Obsidian

`themes/GuiTest/` (ohne die Versuche aus B0.2) als `.obsidian/themes/GuiTest/` in den Vault QuartzHub-Example, eingeschaltet
über `appearance.json`, Obsidian 1.15.1, Vault im eingeschränkten Modus (CSS-Themes laden dort), Notiz
`2-formatierung/02-struktur/ueberschriften` in der Leseansicht. Danach Ordner entfernt und `appearance.json` per git
zurückgestellt.

- Das Theme lädt ohne Anpassung: Hintergrund hell `#FCFCFA` (gemessen `#FDFDFB` nach Farbprofil der Aufnahme; Obsidians
  eigener wäre Weiß), Seitenleiste und Notiz gleich, Noto Sans, Links in `--text-accent`. Dunkel ebenso, Seitenleiste und Notiz
  gleich (Obsidians eigenes Dunkel hat zwei Grautöne).
- **Was ein Theme für Obsidian zusätzlich sagen muss:** Schlagwörter und andere Akzente färbt Obsidian über `--color-accent`
  (bzw. `--accent-h/s/l`), nicht über `--text-accent`; das Test-Theme ließ sie lila. Ein eigenes Theme setzt also Obsidians
  Akzent-Variablen, nicht nur die neun, die core's Brücke liest.
- Der Vault zeigt den Text über die volle Breite, die Website (über core) mit 700 px: Obsidians „lesbare Zeilenlänge“ ist eine
  Einstellung der Vault, die core für die Website als eingeschaltet annimmt. Wer beide gleich will, sagt die Breite im Theme.

### Nicht gemessen

- Bases-Seiten und Notiz-Eigenschaften mit Theme.

## B1: Format und Kern (2026-12-02)

Entschieden nach B0 (plan-weniger-nachziehen.md, „Zuschnitt nach B0“): `themes/<Name>/` im Projekt, Schriften von Quartz.
Gebaut als `ThemeAuthoring` im Kern, noch ohne Oberfläche:

- **Ordner:** `theme.css` + `manifest.json` mit Obsidians Feldern (`name`, `version`, `minAppVersion`, `author`).
  Ordnername und `name` sind derselbe Text, weil Obsidian ein Theme unter seinem Namen ablegt und `appearance.json` den
  Ordner nennt; ein Name ohne `/ \ :`, ohne Punkt vorn, ohne Leerraum außen, höchstens 255 Byte.
- **Eintrag:** `theme: ./themes/<Name>`, `themeFonts: false`; ein vorhandener Eintrag von `@quartz-themes/core` wird
  übernommen (Modus und Style Settings bleiben, `version` und `variation` gehen), sonst einer angehängt.
- **Quelle ist `theme.css`.** QuartzHub schreibt nur zwischen `/* --- QuartzHub:managed:<id>:start --- */` und `…:end --- */`,
  eigener Name statt `QuartzControl`, weil QuartzControl die Datei nie liest und der Kommentar mit in jeden Vault reist.
  Blöcke `fonts` (`body`) und `colors` (`.theme-light`, `.theme-dark`); eine Regel unter anderem Selektor im Block wird
  nicht gelesen und beim nächsten Schreiben verworfen. Alles außerhalb bleibt, auch wenn der Nutzer es zwischen Lesen und
  Schreiben ändert (gelesen unter der Sperre `styles`).
- **Quartz' Farben in Obsidians Namen:** je Farbe die Variable, die core's Brücke liest, dazu was Obsidian mit derselben
  Farbe zeigt: `light` → `--background-primary`, `--background-secondary`; `lightgray` → `--background-modifier-border`;
  `gray` → `--text-faint`, `--text-muted`; `darkgray` → `--text-normal`; `secondary` → `--text-accent` und Obsidians
  `--accent-h/s/l` (mit Quartz' `hexToHsl`; B0.3: ohne sie blieben Schlagwörter lila); `tertiary` → `--text-accent-hover`;
  `highlight` → `--background-modifier-hover`; `textHighlight` → `--text-highlight-bg`. `dark` hat in der Brücke keine eigene
  Variable (core zeigt `--dark` wie `--darkgray` auf `--text-normal`) und geht auf `--h1-color` … `--h6-color`, nur wenn es
  sich von `darkgray` unterscheidet.
- **Schriften für Obsidian:** `--font-text-theme`, `--font-interface-theme`, `--font-monospace-theme`, die Überschriften-
  schrift auf `--h1-font` … `--h6-font` und `--inline-title-font`, wenn sie sich von der Textschrift unterscheidet.
- **Gegen core geprüft:** `scripts/theme-bridge-golden.mjs` schneidet `BRIDGE` und `FONT_FAMILY_DECL` aus core's Bündel
  (3.2.1 in gui-test, Example und QuartzHub-Web). `ThemeAuthoringTests` prüft daran, dass jede der 18 Farben (9 je Modus)
  über die Brücke mit Quartz' Wert zurückkommt, dass core jeden Namen des Schriftblocks herausnimmt und keinen der
  Farben. Gegenprobe: `gray` nur auf `--text-muted` und ein Farbname im Schriftblock machen beide Tests rot.

### Am Bau gemessen

Ein Theme aus gui-tests Palette und Schriften, mit `ThemeAuthoring.create` erzeugt (Wegwerf-Paket im Scratchpad),
in der Messkopie aus B0 gebaut (core: „GenB1: 3 rules converted“), Seite `grundlagen/farben`, hell und dunkel, gegen den
Bau ohne Theme:

- **Acht der neun Variablen** an `body` und `.center` gleich (`--light` … `--textHighlight` außer den beiden unten).
- **`--secondary`** an `.center` `#1463a3` statt `#399617`: der Wert der Config kommt an; den heutigen setzt gui-tests
  `custom.scss` ohne Layer auf `:root body`, und er verliert innerhalb der Seite (B0.1).
- **`--dark`** wird `#333` (hell) und `#ddd` (dunkel) statt `#17171a` und `#fcfcfa`, Überschriften und Seitentitel damit
  auch. Das macht die Brücke; die Überschriftenfarben aus dem Theme kommen an, werden heute aber von qc-basics eigener Regel
  `h1, h2, … { color: var(--dark) }` (ohne Layer, `content.scss`) überdeckt. Gegenprobe im Browser: dieselbe Regel per
  `revert-layer` aufgehoben, `h2` ist `rgb(23, 23, 26)` hell und `rgb(252, 252, 250)` dunkel, aus `--h2-color`. Mit dem
  Umschreiben von qc-basics Inhaltsregeln (B3) entfällt die Regel.
- **Akzent:** `--color-accent` ist `hsl(207, 78%, 36%)` hell und `hsl(205, 43%, 59%)` dunkel (ohne Theme leer).
- **Schriften:** Text, Überschriften, Seitentitel in Noto Sans wie ohne Theme; im Stylesheet des Themes steht kein
  `--font-text-theme: "Noto Sans"` mehr, nur Obsidians Platzhalter `"??"` aus `app.css`.

### Noch nicht in B1

- `@settings` schreiben (Akzent, Zeilenbreite, Abstände als Style Settings): mit QuartzHubs eigenem Theme (B3).
- Oberfläche (B4), Export als Obsidian-Theme (B5), Umstellen bestehender Projekte (B6).

## B3: QuartzHub Basis (2026-12-02)

Lizenz MIT (Nutzer, 2026-12-02; QuartzHub selbst bleibt GPL-3.0-or-later). Das Theme liegt im Kernpaket unter
`Resources/theme-basis/`: `basis.css` (der `@settings`-Block und alle Regeln) und `LICENSE`. `ThemeAuthoring.create(…,
start: .basis)` schreibt den Kopf mit „Based on QuartzHub Basis 1.0.0, MIT License“, die Blöcke `fonts` und `colors` aus
der Config des Projekts, danach die Regeln, und legt `LICENSE` daneben. Name und Ordner `QuartzHub Basis`; core lädt
`theme: ./themes/QuartzHub Basis` mit dem Leerzeichen ohne Weiteres.

- **Inhalt:** qc-basics `content` und `callouts` in Obsidians Variablen: Überschriften (Größe, Gewicht, Laufweite,
  Zeilenhöhe je Ebene), Seitentitel (`--inline-title-*`), Zeilenhöhe, Absatz- und Überschriftenabstand, Links, Listen,
  Aufgaben mit sechs Zuständen, Zitate, Tabellen, Trennlinien, Markierung, Fußnoten, Code, Definitionen, Medien,
  Einbettungen, Callouts mit qc-basics dreizehn Typfarben je Modus. Regeln nur, wo Obsidian keine Variable hat (Abstand nur
  nach einem Absatz, Großbuchstaben für h5/h6, Masken der Aufgaben-Kästchen). Eigene Variable nur `--qh-callout-tint`.
  `ThemeAuthoringTests.basisSpeaksObsidian` prüft, dass jede gesetzte Eigenschaft eine der 1.192 Variablen aus Obsidians
  `app.css` ist (aus core's `OBSIDIAN_APP`, `scripts/theme-bridge-golden.mjs`) oder mit `--qh-` beginnt, und jede gelesene
  dazu eine der Blöcke; Gegenprobe `--tpl-space-lg` und `var(--secondary)`.
- **`@settings`** (Abschnitt `quartzhub-basis`, Titel de/en): „Text füllt die Spalte“ (an), Zeilenbreite (700 px, wenn aus),
  Zeilenhöhe (1,6), Abstand zwischen Absätzen (1,5 rem), Abstand über Überschriften (2,5 rem). Jeder Standardwert steht im
  Theme, wie das Plugin es erwartet (core schreibt nur gesetzte Werte; `basisSettingsHaveTheirDefaults`). Keine Akzentfarbe
  und keine Schriften: Auf der Website kommen beide aus der Config (eine Stelle je Einstellung), in Obsidian aus dessen
  eigenen Einstellungen.
- **Code färbt Obsidian:** Mit Theme legt core `:where(.markdown-rendered pre) :where(span[data-token-type=…]) { color:
  var(--code-…) }` in den Layer `obsidian`; Shikis Farben und qc-basics Korrekturblock (`QuartzControl:syntax`) wirken nicht
  mehr. Das Theme setzt GitHubs Farben als `--code-*`, mit qc-basics Korrekturen, je Modus mindestens 4,5:1 auf dem
  Code-Grund (gerechnet: hell 4,73 bis 11,6, dunkel 4,88 bis 9,07).
- **Website-Schicht der Vorlage:** `content.scss` und `callouts.scss`, gekürzt auf das, was es nur auf der Website gibt
  (Datum, Quartz' Codeblöcke mit Sprache, Kopier-Knopf, Zeilen, KaTeX, Mermaid, PDF, Falten der Callouts):
  `eigenes-theme-harness/qc-basic-b3/`. Dazu kommt zurück, was core in der Notiz per `all: revert` auf Quartz' Grundstile
  zurücksetzt und zum heutigen Bild gehört: Anker an Überschriften erst bei Hover, interne Links als getönte Pille, der
  Zeilenzähler der Codeblöcke (`counter-reset` am `code`, sonst überall „1“). Auf der Website ausgeblendet: Obsidians
  Pfeil an externen Links (Quartz hat seinen eigenen) und Obsidians Symbol-Link an Einbettungen (Quartz verlinkt darunter).

### Am Bau gemessen

Messkopie: Quartz 5.4.2 aus der B0-Kopie mit Config, Stilen und Inhalt des Example-Projekts (qc-basic), gebaut ohne
Theme und mit „QuartzHub Basis“ (core: „69 rules converted“). 20 Seiten aus `2-formatierung`, 44 Selektoren mit 36
Eigenschaften, hell und dunkel, Chrome 1400 × 1000 (`eigenes-theme-harness/`).

- **Was zuerst abwich und warum:** Seitentitel 28 statt 36 px mit 32 px Rand oben (Obsidians `app.css` gibt `.inline-title`
  keine Größe, nur `.inline-title h1`; so griff Quartz' eigene), Linkgewicht, Code- und Fettfarbe (Quartz' `--dark`),
  Callout-Innenabstand (qc-basic stand innen auf Quartz' Abstand), Tabellenzeilen (Obsidians enge Zeilenhöhe), Codeblöcke
  brachen um (`--code-white-space`), Zeilennummern, Bildabstand, `text-wrap: pretty`, Titel einer Einbettung, das Symbol des
  Callouts „quote“ (Obsidians `quote-glyph` ist kein Lucide-Name; core malt dann ein Quadrat, das Theme nimmt `lucide-quote`).
  Alles im Theme oder in der Website-Schicht behoben.
- **Was bleibt:** Listen nach Obsidians Aufbau (Einzug am Punkt statt an der Liste, Punkt als `.list-bullet` statt
  `::marker`, 4 px statt 8 px Abstand je Punkt; Lage gleich, Höhe ± 4 px). Eine Überschrift als Erstes in einer Einbettung
  ohne Abstand oben (Obsidians eigene Regel, in der Vault ebenso). Die Kopfzeile einer Tabelle hat 1 px wie heute: qc-basics
  2-px-Regel griff nie (`.table-container th` war spezifischer). Der Eigenschaften-Block unter der Notiz folgt Obsidians
  Eingabehöhen (28 px je Zeile), jede Seite wird 50 bis 60 px länger: Das ist qc-basics `components-note.scss` und kommt mit B6.
- **Aufnahmen:** in der Inhaltsspalte nur Verschiebungen durch die beiden Punkte oben; `Bilder` wich am stärksten ab, weil
  ohne Theme drei Bilder beim Foto noch nicht geladen waren (`loading=lazy`), nicht wegen eines Stils. Callouts falten
  weiter, obwohl `.callout-content` nun `display: block` statt Quartz' `grid` ist.
- **Style Settings, Gegenprobe:** `styleSettings` mit Zeilenbreite aus, 560 px, Zeilenhöhe 1,8: Absatz 560 px breit und
  28,8 px hoch statt 632 und 25,6 (core: „2 Style Settings applied“; der Schalter zählt dort nicht mit, wirkt aber).

### In Obsidian

Derselbe Ordner (Blöcke aus Examples Palette) als `.obsidian/themes/QuartzHub Basis/` der Vault QuartzHub-Example, Obsidian
im eingeschränkten Modus, Notizen `05-callouts/alle-typen` und `03-listen/aufgaben` in der Leseansicht, hell und dunkel;
danach Ordner entfernt und `appearance.json` per git zurückgestellt. Den Knopf der Vertrauensfrage drückte der Nutzer: weder
System Events noch ein Mausklick per CGEvent erreichten ihn (Obsidians Fenster haben keine Bedienungshilfen-Elemente). Hell
und Dunkel wechselt Obsidian, sobald `appearance.json` sich ändert.

- Noto Sans, Seitentitel fett, Callouts mit Balken, Rahmen und Tönung in qc-basics Farben je Modus, Schlagwörter in der
  Akzentfarbe, Aufgaben-Kästchen mit Haken in der Akzentfarbe und durchgestrichenem Text, Codegrund wie auf der Website.
- Die Eigenschaften zeigt Obsidian mit seinem eigenen Editor; das Theme fasst sie nicht an.

### Nicht gemessen
- Die Vorlage selbst: `qc-basic.qtpl` trägt das Theme noch nicht, `TemplatePackage` hat keinen Teil für `themes/`; mit B6.
- Bases-Ansichten und Eigenschaften mit Theme (aus B0 offen).

## B4: Seite Stile (2026-12-02)

Zuschnitt (Nutzer, 2026-12-02): ein Reiter „Themes“ statt „Community-Themes“, Basis bleibt Quelle der Farben und Schriften
und das aktive eigene Theme folgt, vier Schritte a bis d (plan-weniger-nachziehen.md, B4).

### B4a: Eigene Themes im Reiter

- **Liste:** oben „Eigene Themes“ (die Ordner unter `themes/` mit `theme.css`, `ThemeAuthoring.names`), dann ein Theme aus
  anderer Quelle, dann Obsidians Liste. Die Website lädt genau eins; „Aktiv“ steht an dem, das der Entwurf nennt. Ein Eintrag,
  dessen Ordner fehlt, bleibt als Zeile stehen (core überspringt ihn beim Bau mit Meldung).
- **Anlegen** (➕ „Neues Theme…“): Name (zugleich Ordnername und Name in Obsidian, `ThemeAuthoring.check`), Start „QuartzHub
  Basis“ oder „Leer“. Farben und Schriften aus dem Entwurf der Config (`ThemeAuthoring.blocks(from:)`). Der Ordner entsteht
  sofort, verwendet wird das Theme im Entwurf (`ThemeAuthoring.using`, `themeFonts: false`) und mit „Speichern“.
- **Inspektor:** ein eigenes Theme zeigt Ordner, Version, Autor und die erste Zeile von `LICENSE` (`licenseTitle`), „Im Finder
  zeigen“, „Verwenden“, „Theme löschen…“; das aktive dazu, wie jedes Theme, Zustand, Modus, Snippets, Style Settings und Presets,
  statt der Quellenwahl der Hinweis, was in `theme.css` dem Nutzer gehört.
- **Löschen** erst nach einem Snapshot (`styleChange`, Name des Themes; scheitert er, bleibt der Ordner). Nicht für das Theme,
  das Entwurf oder gespeicherte Config laden. Gemessen: Snapshot enthält `themes/Test/`, der Ordner ist danach weg, die
  Auswahl geht mit (vorher zeigte der Inspektor den gelöschten Ordner weiter).
- **Style Settings, zwei Fehler der Form, die das eigene Theme zeigte:** Titel kamen immer auf Englisch, obwohl das Plugin
  `title.<sprache>` kennt und QuartzHub Basis `title.de` hat; jetzt in QuartzHubs Sprache, wenn das Theme sie übersetzt. Ein
  `class-toggle` mit `default: true` stand ohne Wert auf aus und schrieb beim Ausschalten nichts (core lässt ihn dann an):
  jetzt zeigt er den Standard, und nur die Abweichung wird geschrieben (`quartzhub-basis@@qh-full-width: false`, zurück auf
  an nimmt den Eintrag heraus; in der App gemessen, Config danach gelesen). Gilt für jedes Theme.
- **Texte:** wo „Community-Theme“ jedes Theme meinte (Ausschalten, Reihenfolge der Stile, Variablen, Build-Meldung), heißt es
  jetzt „Theme“. Die Teile über Schriften des Themes und Vorlagen bleiben bis B6.
- Angesehen an einer Kopie des Example-Projekts (Quartz 5.4.2), dunkel und hell: Anlegen aus Basis und leer, Verwenden,
  Speichern (`theme: ./themes/QuartzHub Basis`, `themeFonts: false`), core lädt es („Geladen“, 5 Style Settings), Löschen.

### B4b: Basis folgt ins Theme

- Beim Speichern einer geänderten Config schreibt QuartzHub die Blöcke `colors` und `fonts` des aktiven eigenen Themes neu
  (`ThemeAuthoring.follow`). Nur Blöcke, die die Datei schon hat: Eine Kopie eines Community-Themes ohne Blöcke behält ihre
  Farben (Gegenprobe: ohne diese Prüfung bekam die Kopie Quartz' Farben). Ohne Änderung wird die Datei nicht geschrieben;
  was außerhalb der Blöcke steht, bleibt. Scheitert das Schreiben, gilt das Speichern und eine Zeile sagt es.
- Stile ▸ Basis zeigt bei einem eigenen Theme statt der Warnung „überschreibt … Farben“ den Hinweis, dass das Theme sie von
  hier nimmt; Felder werden nicht abgeblendet, „Schriften des Themes“ fehlt (ein eigenes Theme nimmt Quartz' Schriften), und
  die Reihenfolge im Inspektor nennt das eigene Theme.
- In der App: `secondary` hell auf `#A20000`, Speichern; in `theme.css` danach `--text-accent: #A20000`, `--accent-h: 0`,
  `--accent-l: 32%`, dunkel unverändert.

### B4c: Variablen ins Theme

- Mit einem eigenen Theme speichert Stile ▸ Variablen jede Variable in Obsidians Namen (die 1.192 aus `app.css`, jetzt als
  Ressource `obsidian-variables.json`, geschrieben von `scripts/theme-bridge-golden.mjs`) und jede, die das Theme selbst
  deklariert (`--qh-…`), in dessen Block `variables`; Quartz' Namen (`--secondary`), Vorlagen- (`--tpl-…`) und Plugin-Variablen
  bleiben in `_quartzcontrol.scss`. Gelesen werden beide Orte als eine Liste.
- **Immer je Modus:** `.theme-light` und `.theme-dark`, ein Wert nur für Hell nur in `.theme-light`. core macht aus beiden eine
  Regel auf `body` mit Klassengewicht (`convert.ts`, `:where(body)` vor der Modus-Klasse); so schlagen sie Obsidians `body`-Werte
  und, weil der Block nach Obsidians `app.css` und nach den Regeln des Themes steht, auch dessen `.theme-light`. Ein Wert auf
  `body` allein hätte gegen Obsidians `.theme-light` (Farben) verloren.
- Gemessen: `--text-normal` hell auf `#222222` in der App gesetzt und gespeichert; im Theme steht `.theme-light { --text-normal:
  #222222; }`, in `_quartzcontrol.scss` nichts. Bau (core: „70 rules converted“): Absatztext hell `rgb(34, 34, 34)`, dunkel
  `#ddd` wie vorher. Die 75 Werte des Example-Projekts (`--tpl-…`) blieben, wo sie waren.
- Stile ▸ Variablen sagt oben, wohin die Werte gehen.

### B4d: Ein Community-Theme kopieren

- Im Inspektor eines Themes der Liste (und des aktiven) „Als eigenes Theme kopieren…“. Das Sheet fragt GitHub nach der Lizenz
  (`GET /repos/<repo>/license`, ohne Anmeldung, 20 s) und sagt sie, bevor kopiert wird: eine erkannte Lizenz als Name, eine
  Datei, die GitHub keiner Lizenz zuordnet (`NOASSERTION`), als Warnung, „keine“ (404) als Warnung, dass die Kopie nicht
  weitergegeben werden darf. Kein Netz oder ein Limit (403) ist **nicht** „keine Lizenz“, sondern eine eigene Warnung
  (`ThemeCopy.License.unknown`). QuartzHub prüft keine Rechte; es sagt, was das Repository sagt.
- Der Inhalt ist, was core für den Eintrag lädt (`ThemeFetch`), unverändert unter einem Kopf (Name, Original mit Fassung,
  Autor, Repository, Lizenz); `manifest.json` mit Fassung und Autor des Originals, `LICENSE` aus dem Repository. Die Kopie wird
  im Entwurf verwendet wie ein neues Theme.
- **Eine Kopie bleibt das Original:** keine Blöcke, Basis folgt nicht hinein (`follow` schreibt nur in vorhandene Blöcke),
  Variablen bleiben in `_quartzcontrol.scss`, auch die in Obsidians Namen (der Kopf sagt „unchanged“). Erkannt wird sie an
  ihrem Kopf (`ThemeCopy.origin`). Basis, Variablen und der Inspektor sagen es.
- Gemessen an der Kopie des Example-Projekts mit Minimal 9.1.4 (kepano/obsidian-minimal): GitHub antwortete MIT, die
  Lizenzdatei kam mit; core lud die Kopie („Geladen“, 223 Style Settings), am Bau „963 rules converted“, Minimals Variablen in
  `@layer obsidian`. Gegenprobe der Tests: ein 403 als „keine Lizenz“ und ein anderer Kopf machen sie rot.

## B5: Export als Obsidian-Theme

Entschieden (Nutzer, 2026-12-02): drei Ziele (Ordner, ZIP, direkt in einen Vault); im Vault einschalten nur auf Wunsch
(Schalter, aus); die in QuartzHub gewählten Style Settings werden genannt, nicht in die Daten des Obsidian-Plugins geschrieben.

- **Export ist Kopieren** (`ThemeExport`): `theme.css`, `manifest.json` und, wenn da, `LICENSE` aus `themes/<Name>/`, so wie
  sie gespeichert sind; Ungespeichertes unter Stile geht nicht mit, das Sheet sagt es. Die verwalteten Blöcke bleiben in der Datei
  (Kommentare, Obsidian liest sie als CSS). Das ZIP trägt den Ordner `<Name>/` an der Wurzel.
- **Ein Ziel, das es schon gibt,** wird nur nach Frage ersetzt, und dann nur die drei Dateien des Themes: eine `LICENSE`, die das
  Theme nicht mehr hat, geht, alles andere im Ordner bleibt. Ein Link an der Stelle des Ordners wird nicht durchschrieben.
- **Vault:** ein Ordner mit `.obsidian/`, Ziel `.obsidian/themes/<Name>/`. „Im Vault verwenden“ setzt `cssTheme` in
  `.obsidian/appearance.json` und lässt jeden anderen Schlüssel an seinem Platz; eine unlesbare `appearance.json` bleibt, wie sie
  ist, und dann wird gar nichts geschrieben.
- **Gilt nur auf der Website** (`ThemeExport.websiteOnly`): Variablen in `_quartzcontrol.scss`, eigenes CSS in `custom.scss`
  (ohne die verwalteten Blöcke, `@use`-Zeilen und Kommentare), Stylesheets aus `custom/` und `imported/`, Style-Settings-Werte
  und Snippets des Eintrags (nur, wenn die Website dieses Theme lädt), die Schriften des Blocks `fonts` (Obsidian zeigt sie nur
  installiert), immer dazu Layout, Frames und Plugins. Bei einer Kopie die Lizenz, ohne Lizenz die Warnung aus B4d.
- Gemessen in der App an der Kopie des Example-Projekts: QuartzHub Basis in einen Wegwerf-Vault mit `appearance.json`
  (drei Dateien, `cssTheme: "QuartzHub Basis"`, `accentColor` und `baseFontSize` unverändert); Minimal Kopie als ZIP
  (`unzip -l`: `Minimal Kopie/theme.css`, `manifest.json`, `LICENSE`) und als Ordner, beim zweiten Mal mit „Ersetzen“
  (eine fremde `notiz.txt` im Ordner blieb). Gegenprobe der Tests: `use` immer gesetzt, Ersetzen ohne Frage und Schreiben vor der
  Prüfung der `appearance.json` machen sie rot.
- **Beim Ansehen gefunden:** Die Frage „Ersetzen?“ als Sheet am Fenster wartete hinter dem Export-Sheet, bis dieses zu war; aus
  einem Sheet heraus fragt sie deshalb als eigenes Fenster (`window: nil`). Und `strings.mjs` bekam `\n\n` aus der Shell
  wörtlich: Absätze in einem Text über die Shell mit `$'…'` übergeben oder danach im Katalog prüfen.


## B6: Übergang

Entschieden (Nutzer, 2026-12-02): Die Config bleibt Quelle, das eigene Theme folgt. Der Weg ohne eigenes Theme bleibt und
wird nicht entfernt (das ersetzt den Satz im Plan, der alte Weg gehe nach einer Übergangsfassung). Umstellen in einem
Schritt; die neue Grundvorlage ersetzt `qc-basic.qtpl` unter derselben Adresse.

### B6a: Der Vorlagenteil „Theme“ trägt den Ordner

- Lädt der Eintrag ein eigenes Theme (`theme: ./themes/<Name>` mit Ordner), nimmt der Teil `theme.css`, `manifest.json` und,
  wenn da, `LICENSE` mit (`files/themes/<Name>/…`, im Teil `own` mit Name und Dateien); der Eintrag allein zeigte sonst ins
  Leere. Der Teil heißt in der Liste „Theme“ statt „Community-Theme“.
- Der Import schreibt den Ordner vor dem Eintrag, mit derselben Regel wie der Export in einen Ordner (`ThemeExport.write`):
  nur die drei Dateien, eine `LICENSE`, die das Paket nicht hat, geht, kein Schreiben durch einen Link. „Projekt gewinnt“
  lässt einen vorhandenen Ordner des Namens, wie er ist (Warnung `themeFolderKept`). Ein Name, der kein Theme-Ordner sein
  kann oder aus `themes/` führt, wird nicht geschrieben (`outside` im Plan, `fileOutsideProject` beim Import).
- Der Plan zählt jede Datei als neu, gleich oder ersetzt/behalten. Gegenprobe des Tests: „Projekt gewinnt“ ohne Ausnahme und
  ohne Namensprüfung machen ihn rot.

### B6b: Umstellen im Kern

- `ThemeMigration`: Snapshot (`styleChange`, „QuartzHub Basis“), dann das Theme aus der Config (ein vorhandener Ordner des
  Namens wird genommen, wie er ist), die Variablen in Obsidians Namen aus `_quartzcontrol.scss` in dessen Block `variables`,
  dann `content.scss` und `callouts.scss` auf die Website-Schicht aus B3 (`Resources/theme-basis/website/`). Gekürzt wird nur
  eine Datei, die Byte für Byte eine Fassung ist, die qc-basic ausgeliefert hat (SHA-256 aus der Geschichte von
  `Resources/templates/qc-basic.qtpl`: zwei Fassungen von `content.scss`, eine von `callouts.scss`; Example hat die neuere,
  gui-test und QuartzHub-Web die ältere). Eine geänderte bleibt und wird genannt. Die Config schreibt die Seite über ihren
  Speicherweg (Eintrag, Google-Schriften, `extends`).
- Der Plan nennt außerdem Variablen in Quartz' Farbnamen (`--secondary`, gui-test hat eine): Sie bleiben, wirken mit einem Theme
  aber innerhalb der Notiz nicht mehr (B1). Und ein Theme der Liste, das die Website gerade lädt, wird ersetzt.
- **`components-note.scss` bleibt.** Die 20 px Mehrhöhe des Eigenschaften-Blocks aus B3 (Seite `2-formatierung`, 181 → 200 px)
  kommen nicht von qc-basic: Quartz 5.4 rendert die Eigenschaften mit Obsidians Klassen (`metadata-container`,
  `metadata-property` …), Quartz' eigene Regeln dafür liegen in `@layer quartz-base`, und mit einem Theme gewinnen Obsidians aus
  `@layer obsidian` (Höhe je Zeile `--metadata-input-height`, Abstände, Schlüsselspalte, Pillen). Ein Versuch, sie über Obsidians
  `--metadata-*`-Variablen an `.note-properties` zurückzubiegen, kam nicht hin (Schlüsselspalte 35 % und Ausrichtung sind Quartz'
  Regeln, keine Variablen); ganz zurück hieße, Quartz' Regeln in die Website-Schicht abzuschreiben. Obsidians Darstellung ist
  in Hell und Dunkel sauber und gleicht dem Vault. Die Datei selbst hat nur Website-Regeln (Gliederung, Rückverweise, Graph).
- Gegenprobe der Tests: Kürzen ohne Prüfung der Fassung und der Snapshot nach dem Anlegen machen sie rot.

### B6c: Umstellen in der App

- Stile ▸ Themes bietet es im Abschnitt „Eigene Themes“ an, als Zeile mit „Auf eigenes Theme umstellen…“, solange die
  gespeicherte Config kein eigenes Theme lädt und eine der beiden Dateien so ist, wie das Basis-Template sie ausgeliefert hat.
  Kein Banner über der Liste: Der Weg ohne eigenes Theme bleibt ein Weg.
- Das Sheet zeigt den Plan des Kerns (Theme neu oder vorhanden, Variablen, gekürzte Dateien, ein ersetztes Theme der Liste; als
  Warnung geänderte Dateien, als Hinweis Variablen in Quartz' Farbnamen). Mit Ungespeichertem ist „Umstellen“ gesperrt. Danach
  verwendet die Seite das Theme und speichert über ihren gewohnten Weg; die Zeile verschwindet.
- Gemessen an einer Kopie des Example-Projekts: Snapshot „styleChange · QuartzHub Basis“ vor dem Speichern
  („configChange“), Eintrag `theme: ./themes/QuartzHub Basis`, `themeFonts: false`, beide Dateien gleich der Website-Fassung,
  der Bau lädt das Theme („69 rules converted“), Callouts hell und dunkel wie in B3. Angesehen in Dunkel und Hell.

### B6d: Die Grundvorlage trägt QuartzHub Basis

- `Resources/templates/qc-basic.qtpl` neu (`scripts/template-own-theme.mjs`, dort der Ablauf): der Eintrag lädt
  `./themes/QuartzHub Basis` mit Quartz' Schriften und ist an, der Teil „Theme“ trägt den Ordner (B6a), `content.scss` und
  `callouts.scss` sind die Website-Schicht. Das Theme ist aus dem Teil `appearance` der Vorlage selbst gemacht
  (`ThemeAuthoring.create`, wie „Neues Theme“), Byte für Byte gleich dem des umgestellten Example-Projekts (B6c, dort gebaut).
  `createdAt` 2026-12-02, die Beschreibung nennt das Theme.
- `TemplatePackageTests.theBasisTemplateBringsQuartzHubBasis`: Ein frisches Projekt bekommt das Theme aktiv, dessen Farben
  gleich denen der Config (Folgen ändert nichts), MIT, und `ThemeMigration` findet nichts mehr zu tun. Mit der alten Vorlage rot.
- `BuiltinTemplateTests.findsAsQuartzControl` nahm die Repo-Kopie als die mitgelieferte des Goldlaufs; das ging, solange
  ihr Datum vor dem „neueren“ Paket des Goldlaufs lag (2026-12-01). Jetzt das Paket von QuartzControl 1.3.0, mit dem der
  Goldlauf wirklich lief.
- Dieselbe Adresse wie bisher (Nutzer, 2026-12-02): QuartzHub bis 1.2.1 setzt beim Anlegen den Eintrag, kennt den Ordner im
  Teil aber nicht; core überspringt das Theme dann beim Bau mit Meldung, und Inhalt und Callouts stehen ohne qc-basics alte
  Regeln da. Hochgeladen wird die Datei erst beim Release (docs/release.md, Punkt 10), auf Wort des Nutzers.
- Texte der Vorlagen-Seite sagen „Theme“ statt „Community-Theme“. Die Texte zu „Schriften des Themes“ bleiben: Sie betreffen
  nur Themes der Liste, ein eigenes nimmt immer Quartz' Schriften.

## B7: Handbuch (2026-12-02)

- Teil 5.6 heißt „Themes“ und beschreibt zuerst die eigenen Themes (anlegen, was QuartzHub hineinschreibt, Inspektor, Kopie mit
  GitHubs Lizenz, Export, Umstellen), dann Obsidians Liste wie bisher. **Der Dateiname bleibt** `06-community-themes` (Deutsch und
  Englisch): QuartzHub bis 1.2.1 verlinkt ihn aus Stile (`Handbook.pages`), und ein neuer Name ließe diese Links ins Leere laufen.
  Eine eigene Seite für eigene Themes hätte die Nummern 5.7 bis 5.9 verschoben, mit demselben Bruch.
- Nachgezogen: Ebenen (eigenes Theme übernimmt die Basis, eine Kopie nicht), Basis, Variablen (Herkunft heißt „Theme“), Vorlagen
  (Baustein „Theme“, das Basis-Template trägt QuartzHub Basis, „Projekt gewinnt“ lässt einen vorhandenen Ordner), neues Projekt,
  Build, Aufräumen, Übersicht, Wo die Daten liegen (`themes/<Name>/`), Verbindungen ins Netz (api.github.com für die Lizenz einer
  Kopie), Glossar („Eigenes Theme“). Veraltet waren seit B4a auch „Community-Themes deaktivieren“ (heute „Theme ausschalten“) und
  „Zu den Community-Themes“; `qh-check handbook` fand das nicht, weil es fette Namen nur auf Beinahe-Treffer prüft.
- Aufnahmen: neu `stile-themes-eigenes`, `-export`, `-umstellen`; `stile-themes` und `-katalog` neu, dazu Stile und Vorlagen,
  die noch den Reiter „Community-Themes“ und den Baustein „Community-Theme“ zeigten. `handbook-shots.sh` wählt Zeilen der
  Theme-Liste jetzt über ihre Kennung (`axdo inrow`): Mit dem Abschnitt „Eigene Themes“ oben traf die feste Zeilennummer ein
  anderes Theme, das Katalogbild zeigte Minimal statt Catppuccin (die Gegenprobe). Das eigene Theme für die Aufnahmen kommt aus
  der Grundvorlage in den Demo-Ordner und geht danach wieder; der Entwurf bleibt dabei unverändert.
- Englisch: Das Angebot zum Umstellen sagte „base template“, die App sonst „basic template“; angeglichen.
- **Befund:** Die App sagt bei einer Kopie, Farben und Schriften blieben die des Themes. Für die Schriften stimmte das auf der
  Website nicht; entschieden und behoben im nächsten Abschnitt.
- Rauchtest am 2026-12-02: 31 UI-Tests (einer übersprungen, braucht `QH_SERVER_PROJECT`) und 840 Kerntests grün. Er öffnet die
  Seite Stile, aber nicht den Reiter „Themes“; Anlegen, Kopieren, Export und Umstellen sind nur von Hand gemessen (B4 bis B6).

## Eine Kopie behält ihre Schriften (2026-12-02)

Entschieden (Nutzer): Das Verhalten folgt den Texten, nicht umgekehrt. `ThemeAuthoring.using` setzte `themeFonts: false` auch für
eine Kopie, und Basis blendete den Schalter „Schriften des Themes“ bei ihr aus.

- **Eine Regel für jeden Wechsel** (`ThemeAuthoring.themeFonts`): Ein Theme, in das QuartzHub die Schriften schreibt, nimmt die von
  Quartz (`false`). Dieses `false` gehört dem Theme und nicht dem Nutzer, beim Wechsel zu einer Kopie oder einem Theme der Liste geht
  es deshalb. Zwischen Themes mit eigenen Schriften bleibt, was unter Basis gewählt ist.
- **Dasselbe fehlte bei „Verwenden“ in Obsidians Liste:** Nach einem eigenen Theme blieb das `false` stehen, das Community-Theme
  kam ohne seine Schriften, und eine Kopie davon hätte es geerbt. `ThemeModel.use` nimmt jetzt dieselbe Regel.
- Gemessen am Bau (Kopie des Example-Projekts, Quartz 5.4.2, core 3.2.1), berechnete Schrift eines Absatzes in Chrome:

  | Kopie | Schriften des Themes an | aus |
  |---|---|---|
  | Catppuccin | `Vollkorn`, 18 Dateien unter `static/plugins/quartz-themes/fonts/` | `Noto Sans` (Basis), keine Datei |
  | Minimal (ohne Schriftdateien) | Systemschrift, wie in Obsidian | `Noto Sans` (Basis) |

  Der Seitentitel steht in allen vier Bauten in der Schrift aus Basis.
- In der App (dunkel, Basis auch hell): QuartzHub Basis → Catppuccin kopiert, der Eintrag ohne `themeFonts`; Schalter aus und
  gespeichert: `false`; QuartzHub Basis → Catppuccin aus der Liste und → Kopie: wieder ohne. Gegenprobe des Tests: jedes Theme unter
  `themes/` als eigenes behandelt und das `false` beim Wechsel behalten machen ihn rot.

## Nach B7: Kleinigkeiten (2026-12-02)

- **Die Fenster sind so hoch wie ihr Inhalt** (`fittingForm` in `Design.swift`). Ein gruppiertes Formular ist eine Scrollansicht
  und nimmt jede angebotene Höhe; mit fester Wunschhöhe blieb unter einem kurzen Formular Leerraum. Die Höhe kommt jetzt aus
  `onScrollGeometryChange`, ab 620 pt scrollt es. Gemessen am Export: Ordner 432 pt, ZIP 418 pt, Vault 496 pt, je beim Umschalten;
  mit der Grenze auf 300 pt gesetzt scrollt das Formular, und die Knöpfe bleiben unten sichtbar.
- **Ein Theme aus QuartzHub Basis hat seine eigene Style-Settings-Kennung** (`basisSettingsId`, aus dem Namen; „QuartzHub Basis“ behält
  `quartzhub-basis`). Gewählte Werte hängen an der Kennung (`styleSettings` im Eintrag, im Vault die Daten des Plugins), zwei Themes
  mit derselben teilten sie also. In der App mit `Gärten "Nord" #1`: core liest den Block (5 Optionen), „Text füllt die Spalte“
  aus steht unter der eigenen Kennung, QuartzHub Basis zeigt weiter den Standard. Schon angelegte Themes bleiben, wie sie sind.
- **`qh-check handbook` findet, was die App früher sagte.** B7 hatte gezeigt, dass „Community-Themes deaktivieren“ durchrutscht: Dem
  heutigen „Theme ausschalten“ gleicht es nicht. Ein fetter Name ist jetzt auch ein Befund, wenn der Katalog ihn einmal hatte
  (entfernte Zeilen aus `git log -p -U0`, 0,4 s) oder wenn ihn kein Aufruf mehr benutzt, und heute kein Text ihn sagt. Gelesen wird
  absatzweise: Zeilenweise fiel ein fetter Name über einen Umbruch aus, und auf der Folgezeile lagen die Sternchen-Paare falsch
  (2.198 → 2.261 fette Namen, 257 → 273 Zitate).
  Gegenprobe am Handbuch von vor B7 (2dfc87e): genau die zwei alten Namen, in beiden Sprachen. Im heutigen Handbuch waren drei
  Stellen falsch, zwei davon seit dem 13.11.: „Eingeschaltet“ (Mehrsprachigkeit aktiv), „Im Inhalt“ (Ohne Position) und „auf der
  Platte“ (Festplatte).

## Nach 1.3.0: Variablen der Vorlage ohne Wirkung (2026-12-03)

Gefunden beim Umstellen des Example-Projekts für `qc-example`, nach dem Release: Mit QuartzHub Basis liest niemand mehr 14 der 75
Variablen der Vorlage (zwölf Callout-Farben, `--tpl-text-2xl`, `--tpl-leading-tight`); gezählt über alle Stylesheets, das Theme
und die Werte der übrigen Variablen des Pakets (mit der Vorlage davor: 0). `content.scss` und `callouts.scss` waren ihre einzigen
Leser, B3 hat die Regeln ins Theme gezogen, die Variablen blieben. Folgen: Zeilen unter Stile ▸ Variablen ohne Wirkung, auch in der
Grundvorlage vom 3. Dezember, und „Auf eigenes Theme umstellen…“ in 1.3.0 ließ eine eigene Callout-Farbe ohne ein Wort zurück (aus
dem Code gelesen, nicht an 1.3.0 gemessen). B6c hatte das nicht gesehen, weil Example nur ausgelieferte Werte trägt.

- **Umstellen** (`ThemeMigrationVariables`): Ein geänderter Wert zieht unter Obsidians Namen in den Block `variables`
  (`--tpl-callout-note` → `--callout-default`, `-abstract` → `-summary`, `-failure` → `-fail`, `-danger` → `-error`, Überschriften
  → `--h1-size` bis `--h4-size`, `--line-height-tight`, `--p-spacing`, `--heading-spacing`, `--code-background`), `var(--secondary)`
  darin als `var(--text-accent)`. „Geändert“ heißt anders als ausgeliefert; die Werte waren in allen elf Fassungen der Vorlage gleich.
  Was danach nirgends im Projekt mehr steht (breit gesucht: Stylesheets, Frames, statische Dateien, Themes, Config), entfällt.
  Was nur noch um die Notiz herum wirkt (`--tpl-space-md` …), nennt das Sheet, wenn es geändert war. Eine von Hand geänderte
  `callouts.scss` bleibt samt ihren Variablen.
- **Die Titelgröße zieht nicht mit:** Der Block steht je Modus und schlüge die kleinere `--inline-title-size` auf dem Telefon.
- **Die Beschreibung der Vorlage** (`quartz-variables` in `foundation.scss`) nennt statt der weggefallenen Obsidians Variablen: Die
  Gruppe „Callouts“ bleibt, ihre Zeilen setzen den Wert des Themes. Sätze, die nur noch halb stimmten, sind neu. Vorlage und
  Umstellen schreiben dieselben Zeilen (`Resources/theme-basis/website/variables.json`, `scripts/template-theme-variables.mjs`).
- **Gemessen** an einer Kopie des Example-Projekts vor dem Umstellen, Tip und Danger in fremden Farben, h2 2,5 rem,
  `--tpl-space-md` 1,1 rem: Sheet „3 geänderte … ziehen ins Theme“, „14 … entfallen“, Hinweis `--tpl-space-md`; danach Chrome am Bau
  hell Tip `rgb(170, 0, 170)`, Danger `rgb(0, 68, 0)`, dunkel `rgb(255, 102, 255)` und `rgb(136, 255, 136)`, h2 40 px;
  `foundation`, `content` und `callouts.scss` gleich denen der neuen Vorlage. `--callout-error` im Inspektor geändert und
  gespeichert: steht im Theme, nicht in `_quartzcontrol.scss`.
- **Prüfung:** `ThemeMigrationTests.theBasisTemplateHasNoVariableWithoutEffect`, an der Vorlage vom 3. Dezember rot.
- **Variablen des Themes ohne Wirkung:** Gemessen am Bau (`eigenes-theme-harness/effect.mjs`, jede auf einen fremden Wert gesetzt,
  60 Seiten, dazu Titel, h1 und `important` einzeln; `:hover` nicht): nur `--callout-border-width` und `--callout-border-opacity`
  bewegten nichts, weil die Regel den Rand mit festen 1 px und 35 % zeichnete. Seit dem selben Tag liest sie beide, wie core 3 in
  seinem eigenen CSS; der Balken am Anfang bleibt 3 px. Am Bau einer Kopie des Example-Projekts sind alle 14 Callouts ohne eigene Werte
  hell und dunkel unverändert (Randbreite, -farbe, Radius, Größe), 4 px, 0 px und Deckkraft 1 wirken, vorher nicht. Grundvorlage über
  `scripts/template-theme-rules.mjs`, die Prüfung `theBasisTemplateBringsQuartzHubBasis` hält ihre Regeln an `basis.css`. Themes, die
  bis 1.3.1 angelegt wurden, behalten die alte Regel: ein eigenes Theme schreibt QuartzHub außerhalb seiner Blöcke nicht um.
  Die Code-Farben der Website kommen mit Theme aus `--code-…`, nicht mehr aus den fünf Korrekturen in `content.scss`.
- **Nicht repariert:** Projekte, die zwischen 1.3.0 und der neuen Vorlage angelegt oder umgestellt wurden, behalten die 14 Zeilen.
  Sie stören nicht; die Farben ändert man dort unter `--callout-…` bei „Alle Theme- und Build-Variablen“.
- **Der Sprung zu einer Variablen** (Inspektor, „Von dir geändert“ und die Verweise) öffnete die Gruppen der Vorlage nicht, sondern „Alle
  Theme- und Build-Variablen“ mit dem Namen in der Suche und „Keine zusätzlichen Variablen gefunden“. Seit 2026-12-03 öffnet er die Gruppe, in der
  die Zeile steht, und rührt die Suche nur für Variablen aus „Alle …“ an (`StylesPage.navigateToVariable`; gemessen an einer Kopie des
  Example-Projekts mit `--tpl-icon-sm`, `--tpl-focus-color` und `--secondary`).
