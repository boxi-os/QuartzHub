# Vor einem Release

> **Durchlaufen am 2026-11-14 für 1.0.0** (Tag auf 8b13528; Entscheidung 2026-11-13: Gleichstand mit
> QuartzControl 1.3 erreicht, 682 Funktionen gemessen, 38 bewusst anders, keine fehlt). Wer die Liste
> durchläuft, schreibt hier oben, wann, auf welchem Commit und was ihm dabei auffiel. Ein neuer
> Handgriff kommt mit dem Anlass dazu, der ihn erzwungen hat.
>
> **Durchlaufen am 2026-11-17 für 1.0.3** (Tag auf edfe8a8). Vorlage und Plugins waren schon
> veröffentlicht (Punkt 4, 10), das Handbuch nennt keine Fassung (Punkt 9 nur die Adressen geprüft).
> Aufgefallen: `xcodebuild test` braucht den Automationsmodus, und den schaltet macOS erst nach Touch ID
> ein (`automationmodetool`: „requires user authentication“); ohne jemanden am Mac scheitert der Lauf
> mit „Timed out while enabling automation mode“. Holt ein anderes Fenster den Fokus (hier der Finder),
> scheitern fast alle UI-Tests nach wenigen Sekunden; ein zweiter Lauf ohne Eingriff war grün.
>
> **Durchlaufen am 2026-11-22 für 1.1.0** (Tag auf 5b66373). Vorher quartz-multilanguage `v0.3.1` getaggt
> (Punkt 4, `options.ts` unverändert, also `sameCode`); `qc-basic` und `qc-example` neu im Vorlagen-Repo (Punkt 10,
> das Example-Projekt bekam dafür `content.scss` und `foundation.scss` der Grundvorlage). Aufgefallen: Der Export des
> Handbuchs brach ab, weil 5.7 vier Aufnahmen einband, die nie gemacht waren („Bilder, die nicht geladen haben“), gut so.
> Die Aufnahmen scheiterten zuerst still: `click at` von System Events ließ einen `Fold` zu, ein über die Bedienungshilfen
> gesetzter Wert erreichte das Suchfeld nicht; `handbook-shots.sh` nimmt dafür jetzt echte Maus- und Tastenereignisse.
> `public/` von QuartzHub-Web hielt 28 Dateien eines Builds ohne `index.html` (vom Quartz-5.2-Update), QuartzHub fragte
> vor dem Leeren.
>
> **Durchlaufen am 2026-11-25 für 1.2.0** (Tag auf 113889b). Plugins und Grundvorlage unverändert seit 1.1.0 (Punkt 4, 10).
> Das Handbuch stand schon vor der Release-Seite mit den Inhalten von 1.2 online (Punkt 9 andersherum, auf Wunsch des
> Nutzers); der Download-Kasten nennt keine Fassung, also kein zweiter Deploy. Aufgefallen: Der erste Build mit der neuen App
> stellte den css-vars-Block der Website auf `:root body` um (fde704b), dadurch neuer CSS-Hash und 148 geänderte Dateien im
> Deploy. Beim Durchklicken der Bücher drückte ein Skript „Jetzt exportieren“, solange der Build noch lief: Der Knopf ist dann
> gesperrt, der Klick verpufft ohne Meldung; erst nach dem Build drücken.
>
> **Durchlaufen am 2026-11-28 für 1.2.1** (Tag auf df1e5fd). Plugins und Grundvorlage unverändert seit 1.1.0 (Punkt 4, 10);
> `CoreUpdate.testedQuartz` vorher auf 5.3.1 gehoben (Kern-Update des Handbuch-Demos über die Seite Updates). Aufgefallen: Das
> Handbuch-Vault liegt jetzt unter `~/Documents/Obsidian/QuartzHub-Handbuch`; die Skripte suchten es am alten Ort (8ce56e8).
>
> **Durchlaufen am 2026-12-03 für 1.3.0** (Tag auf 818c3f5, Build 8). `qc-basic` mit „QuartzHub Basis“ am selben Tag ins
> Vorlagen-Repo (5a6b755), navigations 0.7.1 in `sameCode` (a5eb1fd). Das Handbuch blieb auf dem Stand davor. Aufgefallen erst nach
> dem Hochladen: 14 Variablen der Vorlage wirkten nicht mehr (Punkt 10, decisions/eigenes-theme.md, „Nach 1.3.0“), deshalb 1.3.1.
> `-QHOpenProject` gibt es nur im Debug-Bau; der Release-Bau öffnet ein Projekt über ein Wegwerf-Profil mit `projects.json`.
>
> **Durchlaufen am 2026-12-03 für 1.3.1** (Tag auf b8b5179, Build 9). Plugins unverändert (Punkt 4). `qc-basic` ohne die 14 Variablen vorab
> ins Vorlagen-Repo (5e138e4), `qc-example` neu aus dem nachgezogenen Example-Projekt (dd5a2f8), Example-Website und Vault dazu.
> Aufgefallen: `handbook-private.swift` nimmt nur volle Pfade; relative ergaben „Nichts Persönliches gefunden (0 Dateien)“ und Exit 0
> (danach behoben: ein fehlender Pfad ist Exit 2, nichts oder nicht alles geprüft Exit 3).
> Handbuch samt Büchern am selben Tag online (gh-pages 99eb898), damit auch der Stand zu 1.3.0.
>
> Aufgefallen 2026-11-14: QuartzHub-Web hatte weder `origin` noch ein Ziel „GitHub Pages“ (Punkt 9);
> der installierte QuartzHub fragte beim ersten Zugriff auf den GitHub-Zugang nach dem Schlüsselbund
> („Immer erlauben“); „Jetzt veröffentlichen“ wird erst nach einem Build oder Diff aktiv; das
> Example-Projekt hatte einen Ausgabeordner ohne Seiten, und QuartzHub fragte vor dem Leeren.

Was außer `scripts/package.sh` getan werden muss, damit ein Release vollständig ist. Vorbild ist
QuartzControls `docs/release.md` (dort mit Messungen und Begründungen je Punkt), ohne das, was nur
Electron, Linux und die VMs betraf. QuartzHub ist ein Paket für eine Plattform: eine DMG für macOS 26+
auf Apple Silicon, ad hoc signiert, nicht notarisiert.

Die Reihenfolge ist die, in der die Punkte voneinander abhängen.

## 1. Die Fassungsnummer

- `project.yml`: `MARKETING_VERSION` (die Fassung, semver) und `CURRENT_PROJECT_VERSION` (Build-Nummer,
  je Release um eins höher). Danach `scripts/xcodegen.sh`.
- `README.md` und `README.de.md`: der Absatz „Stand“.

**Keine Vorabfassung als Release.** Die Update-Prüfung fragt GitHubs `releases/latest`
(`AppUpdateCheck`), und das lässt Entwürfe und Vorabfassungen aus. Ein `1.0.1-rc.1` als Prerelease
erreicht also keinen Nutzer über den Hinweis; die Nummer wird mit `SemVer.isNewer` verglichen, ein
führendes „v“ im Tag fällt weg.

## 2. Alles liegt auf `main` und ist gepusht

    git status -sb                       # nichts offen, nichts voraus
    git branch -a                        # nur main (und origin/gh-pages, der Website-Branch)

Ein Fix auf einem Branch, der nie gemergt wurde, ist keiner. Nach 1.0.0 gilt wie in QuartzControl:
Fixes für die veröffentlichte Fassung auf `fix/<major>.<minor>.x`, gemergt in die Linie danach, nie
umgekehrt.

## 3. Die Prüfungen sind grün

    swift test --package-path Packages/QuartzHubCore
    xcodebuild -project QuartzHub.xcodeproj -scheme QuartzHub -derivedDataPath build/DerivedData test
    swift run --package-path Packages/QuartzHubCore qh-check i18n
    swift run --package-path Packages/QuartzHubCore qh-check handbook

Der Rauchtest bewegt Maus und Tastatur (rund 19 min, 2026-12-02). `docs/gleichstand.md` hat keine Zeile
„fehlt“ oder „gebaut“ (die Wörter stehen nur im Kopf der Übersichtstabelle).

## 4. Die eigenen Plugins sind veröffentlicht, und die App liest gegen sie

Die Editoren der vier eigenen Plugins sind gegen eine Fassung gelesen (`readAgainst`, `sameCode` in
`LayoutBoxes.swift`, `MultilanguageOptions.swift`, `NavigationVariants.swift`, `FormsOptions.swift`);
eine andere Fassung bekommt in jeder Zeile den Hinweis, die Angaben könnten abweichen. Je Repo:

    git -C ~/Development/<plugin> fetch && git -C ~/Development/<plugin> status -sb   # nichts voraus
    git -C ~/Development/<plugin> describe --tags                                     # die gelesene Fassung

Ein Commit nach dem Tag, der nur Tests, README oder `AGENTS.md` ändert, braucht keine Fassung, solange
er gepusht ist. Eine neue Fassung mit geändertem `src` heißt: den Editor gegen sie lesen und
`readAgainst` heben, sonst `sameCode` ergänzen.

**Stand 2026-11-22 (1.1.0):** layout-box `v0.4.2` (+4), multilanguage `v0.3.1`, navigations `v0.7.0`, forms `v0.7.0`;
App liest 0.4.2, 0.3.0 (0.3.1 gleicher Code), 0.6.0 (bis 0.7.0 gleicher Code), 0.6.0 (0.6.1, 0.7.0 gleicher Code).

**Stand 2026-11-17 (1.0.3):** layout-box `v0.4.2` (+4: README, LICENSE), multilanguage `v0.3.0` (+2: README),
navigations `v0.5.1`, forms `v0.6.1`; App liest 0.4.2, 0.3.0, 0.5.1, 0.6.0
(0.6.1 gleicher Code: nur Kommentare und der Kopf der Relay-Datei). Die Fassung, die QuartzHub vergleicht,
steht in `package.json` unter `quartz.version`, nicht oben.

### Die geprüfte Quartz-Fassung

`CoreUpdate.testedQuartz` nennt das neueste Quartz-Release, an dem QuartzHub gemessen ist. Kern-Updates und neue
Projekte gehen nicht darüber hinaus, auch nicht für Patches; ein neueres Release nennt die Seite Updates und holt es
nur mit „Trotzdem auf … aktualisieren“ (Entscheidung 2026-12-01, `docs/plan-weniger-nachziehen.md`, C; bis dahin
Hinweis ohne Grenze). Heben, wenn dieses Release an einem neueren gemessen ist: die Release-Notes von Quartz seit
der geprüften Fassung gegen QuartzHub lesen und das Ergebnis als Abschnitt in `decisions/phase-5-gleichstand.md`
festhalten, dann Kern-Update einer Kopie von gui-test über die Seite Updates („Trotzdem auf …“), Build,
`qh-check quartz-facts`, `qh-check export-book`, Rauchtest, Aufnahme der Seite Updates im Handbuch (7.1).

## 5. Die Liste der Google-Schriften ist nicht zu alt

`GoogleFontList.fetched` (heute `2026-11-05`) erscheint im Satz „Diesen Namen führt Google nicht
(Liste vom …)“; der Nutzer liest das Datum, wenn er entscheidet, ob er sich vertippt hat. Die Liste
entsteht aus QuartzControls `src/data/googleFonts.ts` (`npm run fetch:google-fonts` dort, dann
`Runtime/node/bin/node scripts/font-delivery-golden.mjs` hier). Älter als ein paar Monate: erneuern.

## 6. Das Paket entsteht und startet

    scripts/package.sh                   # build/package/QuartzHub.app und QuartzHub-<fassung>-arm64.dmg

Dann an der DMG selbst, nicht an `build/`:

- gemountet, `Info.plist` trägt die Fassung aus Punkt 1, `codesign -v` gültig;
- `Resources/licenses/` vollständig (`git-LICENSE.txt` nennt QuartzHub);
- aus dem gemounteten Abbild gestartet, mit Wegwerf-Profil
  (`--args -QHProfileDir <scratch>`): das Fenster „Projekte“ sagt
  „Werkzeuge bereit“, Node und npm „in QuartzHub“; git kommt vom System, wenn es eines gibt
  (`GitRuntime.resolve`), sonst das mitgelieferte. Das mitgelieferte deshalb direkt prüfen:
  `GIT_EXEC_PATH=<app>/Contents/Resources/git/libexec/git-core <app>/Contents/Resources/git/bin/git ls-remote https://github.com/boxi-os/QuartzHub HEAD`;
- **erster Start wie beim Nutzer:** Eine heruntergeladene DMG trägt die Quarantäne; Gatekeeper
  verweigert den ersten Start, „Dennoch öffnen“ unter Systemeinstellungen ▸ Datenschutz & Sicherheit
  lässt ihn zu. So steht es im Handbuch (1.2 „Installieren und erster Start“) und in den Notizen
  (Punkt 8). Ohne Herunterladen: eine Kopie der DMG mit
  `xattr -w com.apple.quarantine "0083;$(printf %x $(date +%s));Safari;" <kopie>`, gemountet sagt
  `spctl -a -vv -t exec <mnt>/QuartzHub.app` „rejected“. Den Weg über „Dennoch öffnen“ geht einmal je
  Release ein Mensch, mit der DMG aus dem Release-Entwurf (Punkt 8).

## 7. Der Tag

Annotierter Tag auf dem Commit, der die Fassungsnummer trägt, und pushen:

    git tag -a v<fassung> -m "QuartzHub <fassung>"
    git push origin v<fassung>

## 8. Die Release-Seite

    gh release create v<fassung> build/package/QuartzHub-<fassung>-arm64.dmg --title "QuartzHub <fassung>" --notes-file <notizen> --draft

Erst als Entwurf: die DMG von der Seite herunterladen, Prüfsumme vergleichen, ersten Start (Punkt 6)
mit ihr nachgehen. Dann `gh release edit v<fassung> --draft=false`. Nie `--prerelease` (Punkt 1);
solange der Entwurf steht, sieht ihn `releases/latest` nicht. Die Notizen haben, in Englisch:

- **was neu ist**;
- **Voraussetzungen:** macOS 26 oder neuer, Apple Silicon;
- **Aktualisieren:** die DMG laden und die App ersetzen; Projekte, Einstellungen und Zugänge bleiben;
  beim ersten Lesen eines Zugangs fragt macOS einmal („Always Allow“), denn die Signatur ist ad hoc;
- **erster Start:** nicht notarisiert, „Dennoch öffnen“ (Punkt 6) oder `xattr -dr com.apple.quarantine`;
- **Prüfsummen** als eigener Abschnitt „Checksums (SHA-256)“: `shasum -a 256 <dmg>`, nach dem
  Hochladen gegen die Datei auf der Seite gehalten.

Danach antwortet `https://api.github.com/repos/boxi-os/QuartzHub/releases/latest` mit dem Tag (vorher
404, und QuartzHub zeigt dann nichts). Ein Bau mit kleinerer Fassung zeigt im Fenster „Projekte“ den
Hinweis; ansehen lässt er sich ohne zweites Release mit `-QHAppUpdateLatest <fassung>` (nur Debug).

## 9. Das Handbuch ist online, wenn die Release-Seite steht

Das Projekt `~/Documents/QuartzProjekte/QuartzHub-Web` baut aus dem Vault
`~/Documents/Obsidian/QuartzHub-Handbuch` (Entscheidung 2026-11-13: GitHub Pages im Repo
`boxi-os/QuartzHub` selbst, Branch `gh-pages`, nie `main`; Adresse `https://boxi-os.github.io/QuartzHub/`
= `Handbook.base`). Das Projekt hat dafür `origin` = `https://github.com/boxi-os/QuartzHub.git` und das
Ziel „GitHub Pages“ (Branch `gh-pages`, seit 2026-11-14); **Git-Sync dort nie benutzen**, es schöbe den
Quartz-Branch `v5` ins App-Repo. Veröffentlicht wird über QuartzHub („Veröffentlichen“, Ziel „GitHub Pages“), erst
nach Punkt 8, denn der Download-Kasten (`quartz/static/snippets/download*.html`) zeigt auf die
Release-Seite. Danach jede Seite, auf die die App verweist, mit 200:

    grep -oE '(de|en): "[^"]*"' Packages/QuartzHubCore/Sources/QuartzHubCore/L10n/Handbook.swift \
      | sed -E 's/^(de|en): "//; s/"$//' | sort -u | while read -r p; do
        printf '%s %s\n' "$(curl -s -o /dev/null -w '%{http_code}' "https://boxi-os.github.io/QuartzHub/$p")" "/$p"
      done | grep -v '^200'

Still heißt gut (52 Adressen: 25 Seiten je Sprache und die zwei Startseiten, Stand 2026-11-14). Die Seite der Website und die Start-Seiten `/` und `/en/` dazu im Browser ansehen.
**PDF und ePub des Handbuchs** liegen seit 2026-11-14 auf der Website unter `downloads/`
(`quartzhub-handbuch.pdf`/`.epub`, `quartzhub-handbook.pdf`/`.epub`); verlinkt sind sie im Kasten
„Über dieses Handbuch“ (`quartz/static/snippets/sidebar-note*.md`). Das Ziel „GitHub Pages“ nimmt die
zuletzt exportierten Bücher mit (`withDocuments`). Ändert sich das Handbuch, deshalb vor dem
Veröffentlichen „Handbuch (de)“ und „Handbook (en)“ exportieren (je Ziel erst „Jetzt bauen“, sonst
bleibt „Jetzt exportieren“ gesperrt), dann prüfen: kein Persönliches und nichts Überholtes im Text
(PDFKit für das PDF, das ePub entpackt), QuartzControls `npm run check:export -- --files <ordner>
--book <id> --formats pdf,epub` mit dem epubcheck aus `scripts/epubcheck.sh` (Aufruf im Kopf des Skripts;
bekannt: „nicht getaggt“), und nach dem Veröffentlichen die vier
Adressen mit 200.

## 10. Die Grundvorlage liegt im Vorlagen-Repo

QuartzHub holt `qc-basic.qtpl` aus `boxi-os/quartzcontrol-templates` (`BuiltinTemplate.url`, ein Tag
Cache; der Name des Repos ist Adresse und bleibt). Ändert sich eine Vorlage, am Release-Tag nach Punkt 8:

- `Resources/templates/qc-basic.qtpl` dorthin kopieren (Wegwerf-Klon mit `gh repo clone`); das
  Paket trägt ein neueres `createdAt` als das alte, sonst gewinnt ein Cache;
- seit 2026-12-02 trägt die Grundvorlage das eigene Theme „QuartzHub Basis“ (`scripts/template-own-theme.mjs`); Fassungen
  bis 1.2.1 bekommen daraus ein Projekt ohne Theme-Ordner (entschieden, decisions/eigenes-theme.md, B6d);
- nach jeder Änderung an `Resources/theme-basis/` (`basis.css`, `website/*.scss`) die Vorlage nachziehen (`scripts/template-theme-rules.mjs`;
  sonst ist `theBasisTemplateBringsQuartzHubBasis` rot) und `theme.css` des Example-Projekts ebenso;
- wer an Stylesheets oder Theme der Vorlage etwas ändert, lässt `ThemeMigrationTests` laufen (keine Variable ohne Wirkung; nach 1.3.0
  waren es 14) und hält die Zahlen in der README des Repos gegen das Manifest;
- die README des Repos nennt QuartzHub;
- `createdBy.app` alter Pakete und die Marker `QuartzControl:syntax:` sind Format und bleiben;
- **die Example-Vorlage** `qc-example.qtpl` baut auf der Grundvorlage auf und wird mit ihr neu erzeugt
  (Entscheidung 2026-11-13, docs/plan.md): mit QuartzHub, „Vorlagen ▸ Erstellen“ am Example-Projekt, das dafür vorher unter
  Stile ▸ Themes auf „QuartzHub Basis“ umgestellt ist (B6c).
  Vorher die Bausteine gegen `qc-basic` halten (Frames, Theme, Farben, Layout, Variablen, Schriften,
  Stylesheets gleich; 2026-11-14 wich nur `a11y.scss` ab, die Druck-Regel des Example kam darauf
  in `qc-basic`) und die gebaute Example-Seite auf `<br>` an jedem Zeilenende prüfen: Die Seiten sind
  bei Spalte 100 umbrochen, und Quartz 5.1 macht daraus ohne `strictLineBreaks: true` bei
  Obsidian-Markdown sichtbare Umbrüche (3.081 auf 228 Seiten). Zuletzt erzeugt 2026-11-16 auf der Grundvorlage mit vollem Kopf und Fuß:
  Das Example-Projekt bekam dafür dieselben Frames, Variablen und drei Stylesheets, danach glichen alle gemeinsamen Bausteine
  denen von `qc-basic`, und gegen das alte Paket unterschieden sich nur diese Einträge und das Manifest.
