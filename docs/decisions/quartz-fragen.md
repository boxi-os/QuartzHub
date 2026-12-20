# Quartz fragen statt nachbauen (A0, 2026-12-01)

Teil A von [`plan-weniger-nachziehen.md`](../plan-weniger-nachziehen.md). Anlass: Mit Quartz 5.4.0 bis 5.4.2
wurden drei Stellen in QuartzHub falsch, alle drei, weil QuartzHub eine Regel von Quartz in Swift
nachbaut. Hier steht, wie QuartzHub Quartz stattdessen fragen kann (gemessen) und wo es heute nachbaut
(Bestandsaufnahme).

## Technik: Quartz' eigenen Code aus einem Helfer aufrufen

Gemessen mit dem Node aus `Runtime/` (v24.22.2) an einem Wegwerf-Klon von Quartz 5.4.2 (mit `npm ci`) und
an gui-test (5.3.1), Arbeitsordner jeweils das Projekt, Skripte außerhalb des Projekts.

**`quartz/cli/*.js` (reines ESM) lässt sich direkt laden.** `import()` von `quartz/cli/plugin-data.js` und
`npm-plugins.js` über ihre `file://`-Adresse: 34 ms (5.4.2) bzw. 25 ms (5.3.1), der ganze Aufruf mit
Node-Start 70 ms. Beim Laden läuft nur das Anlegen von Konstanten aus `process.cwd()`; `git status` beider
Projekte war davor und danach leer. Gerufen und plausibel:
- `resolvePluginDir(source)`: 5.4.2 legt `@quartz-community/explorer` (in `package.json`) nach
  `node_modules/…`, `@someone/not-in-package` nach `.quartz/plugins/@someone/not-in-package`, Git- und lokale
  Quellen nach `.quartz/plugins/<name>`; an gui-test (5.3.1) für alle 58 Einträge dieselben Ordner, die
  QuartzHub heute selbst ausrechnet.
- `isHostDependency`, `isNpmLockEntry` (5.4.0+), `readPluginsJson`, `resolveEffectiveConfig` (an einer Config
  ohne `extends`: dieselben drei Schlüssel, 0 ms).

**TypeScript-Dateien von Quartz (`.ts`, `.tsx`) lassen sich nicht direkt laden.** Node 24 entfernt zwar Typen,
scheitert aber an Quartz' Importen ohne Dateiendung (`../../cfg`, `ERR_MODULE_NOT_FOUND`). **Mit dem esbuild
des Projekts gebündelt geht es:** `esbuild.build({ bundle: true, platform: "node", format: "esm", write: false })`
für `quartz/plugins/builtins/fonts.ts` dauerte 21 ms (71 KB, Pakete eingebündelt), `import()` als
`data:`-Adresse 6 ms. Mit `packages: "external"` (12 KB) scheitert der `data:`-Import, weil von dort kein
Paket des Projekts auflösbar ist; also einbündeln, dann schreibt der Helfer nichts ins Projekt.
`fontOriginOf({}, {fontOrigin: "googleFonts", cdnCaching: false})` ergab `selfHosted`, mit `local` `local`,
mit `cdnCaching: true` `googleFonts`, ein gesetztes `fontOrigin` gewinnt: wie die Release-Notes von 5.4.2.
esbuild steht in jeder Fassung seit 5.1 in Quartz' `package.json` (`^0.28.2`).

**Was es je Fassung gibt** (aus den Tags, `export` gesucht):

| Funktion | Datei | seit |
|---|---|---|
| `resolvePluginDir`, `readPluginsJson`, `parseGitSource`, `extractPluginName` | `quartz/cli/plugin-data.js` | 5.1.0 |
| `resolveEffectiveConfig` | `quartz/cli/plugin-data.js` | 5.3.x |
| `isHostDependency`, `isNpmLockEntry`, `npmPackageName`, `latestNpmVersion` | `quartz/cli/npm-plugins.js` | 5.4.0 |
| `getLockfilePath` | `quartz/cli/plugin-data.js` | 5.4.0 |
| `fontOriginOf` | `quartz/plugins/builtins/fonts.ts` | 5.4.2 |

**Folgerung für die Umsetzung (A1):**
- Ein Helfer `quartz-call` nach der Regel „ein Helfer ist ein Aufruf“: JSON auf stdin mit dem Projekt und
  einer Liste von Fragen aus einer festen Auswahl (keine freien Funktionsnamen), JSON auf stdout, Frist.
  Fehlt eine Funktion in der Fassung des Projekts, antwortet er für diese Frage `missing`; QuartzHub nimmt dann
  die Regel dieser älteren Fassung, die es heute schon hat (sie war für diese Fassungen richtig).
- `.js` lädt er direkt, `.ts` bündelt er mit dem esbuild des Projekts in den Speicher.
- Vertrauen: Der Helfer führt Code des Projekts aus. Das tut QuartzHub mit `npx quartz build` ohnehin; neu ist
  nur, dass es dafür nicht erst bauen muss.
- Wo eine Regel nicht in einer exportierten Funktion steckt (wer Schriften lädt, verteilt auf `Head.tsx`,
  `componentResources.ts` und `fonts.ts`), bleibt eine Abschrift mit Feature-Erkennung und einer Gegenprobe
  gegen gebaute Seiten.

## Bestandsaufnahme

Gesammelt von einem Such-Agenten über `Sources/QuartzHubCore` und `Helpers/src` gegen Quartz 5.4.2 und
`@quartz-themes/core` 3.2.1 (51 Stellen); stichprobenartig nachgelesen (markiert mit ✓), dabei die Zeitangaben
korrigiert. **Stand:** *5.4* = durch 5.4.x falsch geworden; *alt* = weicht schon länger ab (Quartz-Code vor 5.1
oder aus 5.1–5.3); *stimmt* = deckt sich mit 5.4.2. **Fragt** = QuartzHub fragt das Projekt schon (Helfer oder
Datei des Projekts). Die Quartz-Datei ist relativ zu Quartz' Wurzel.

### Plugins und Lockfile

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `PluginSchemaReader.packageDirectory`, `BuiltinProcessing.providedCapabilities` | Ordner eines Plugins (`cli/plugin-data.js` `resolvePluginDir`) | 5.4 ✓ | `resolvePluginDir` (seit 5.1) | hoch |
| `PluginSchemaReader.pageTypeEntry`/`entryPath` | Einstieg eines Plugins (`loader/gitLoader.ts` `getPluginEntryPoint`, mit Rückfällen auf `module`, `dist/index.js`) | 5.4 (Ordner) ✓, alt (Rückfälle) | `getPluginEntryPoint` (TS) | hoch |
| `TemplatePackage` (`.quartz/plugins/<name>` vorhanden?), `StyleFiles.references`, `SiteFonts` (eine Ebene unter `.quartz/plugins`) | dieselbe Ordnerregel | 5.4 ✓ | `resolvePluginDir` | mittel |
| `PluginSource.quartzName`/`isLocal`/`isNpm` | Quellen lesen (`parseGitSource`, `extractPluginName`, `isLocalSource`): auch `owner/repo[#ref]` als GitHub, `.\`/`..\` als lokal | alt ✓ (`isGithubShorthand` seit 2026-11-07): `owner/repo` hält QuartzHub für npm | `parseGitSource`, `extractPluginName` (seit 5.1) | hoch |
| `PluginUpdates.check` | Lockfile-Eintrag: npm-Pins ohne `commit`, `resolved` = Paketdatei | 5.4 ✓ | `isNpmLockEntry`, `latestNpmVersionAsync` (5.4) | hoch |
| `PluginCommands.readLockfile`, `SnapshotStore+Restore`, `ProjectPaths.rewriteLockfile` | Ort und Form von `quartz.lock.json` (`getLockfilePath`, `writeLockfile` sortiert die Schlüssel) | stimmt für die Config im Projektordner; sortiert nicht | `getLockfilePath`, `readLockfile`/`writeLockfile` | mittel |
| `ProjectDependencies.missingDependencies` | was fehlt (nur `node_modules`) | 5.4: npm-Pins und fehlende Git-Plugins sieht es nicht | `isPinnedNpmPluginInstalled` | mittel |
| `PluginDoctorReport.parse`, Fehlersuche nach `plugin install` | Text der Ausgabe (`✗`/`⚠`, englische Sätze) | stimmt | kein `--json`; bleibt | mittel |
| `BuiltinProcessing` (`absorbing`, `pendingMigrations`, `replacedBy`, `markdownOrderProblem`) | eingebaute Verarbeitung (`builtins/index.ts` `planBuiltins`, `cli/builtin-migration.js`) | alt ✓: `absorbs` liest `quartz-facts` schon, benutzt wird die Konstante | `absorbs` aus den Facts; `findBuiltinMigrations` (JS) | hoch |
| `BuiltinProcessing.Builtin.defaults` | Standardwerte | Rückfall veraltet (`disableBrokenWikilinks`, `fontOrigin`), gefragt wird `quartz-facts` | fragt | niedrig |
| `QuartzFeatures.read` | was die Fassung kann, per Textsuche in `cfg.ts`, `fonts.ts`, core's `index.d.ts` | stimmt, bricht bei Umformatierung | Funktionen gibt es nicht; `export`-Suche wie hier | mittel |
| CLI-Argumente (`plugin install --latest`, `create`, `sync`) | `cli/args.js` | stimmt | – | niedrig |

### Config

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `ConfigFile`, `QuartzConfig` | was gilt: `extends`, `QUARTZ_CONFIG_PATH`, Rückfall auf `quartz.config.default.yaml` | 5.4 (`extends` stabil) | `resolveEffectiveConfig` (5.3), `readEffectivePluginsJson` → **A3** | hoch |
| `yaml-edit.ts` | Schreiben wie `stringifyConfigYaml`, ohne den Kopf `yaml-language-server` | alt ✓ (betrifft nur Dateien ohne Kopf) | `stringifyConfigYaml` (exportiert) | mittel |
| `QuartzConfigSchema` | Schema des Projekts | fragt (gemessen: 5.4.2 liest gleich) | fragt | niedrig |
| `ToolEnvironment.withheld` | Umgebungsvariablen | stimmt | – | niedrig |

### Schriften und Theme

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `FontDelivery` (`loaders`, `coreDownloadsGoogleFonts`, `themeFontsAsQuartzReadsIt`, `withBuiltinFontOrigin`) | wer Schriften lädt (`Head.tsx`, `componentResources.ts`, `builtins/fonts.ts`) | 5.4 ✓ (5.4.2, #2741) | `fontOriginOf` (5.4.2, TS) für den eingebauten Teil; der Rest Abschrift mit Feature-Erkennung | hoch |
| `GoogleFontRequest` | Google-Adresse, Gewichte, Kursiv je Rolle (`resolveFontSpecs`, `googleFontHref`) | stimmt; `fonts.ts` änderte sich im November dreimal | `resolveFontSpecs` + `googleFontHref` (TS) | hoch |
| `FontDelivery.withFontsOnAsBefore` | Basis-CSS (`--font-interface: var(--bodyFont)`) | stimmt | – | mittel |
| `CssVariables`, `StyleSettingsValues.hslToHex` | `joinStyles` (`util/theme.ts`), Callout-Farben | stimmt | **B** (eigenes Theme) | niedrig |
| `SiteFonts`, `PluginVariables`, `VariableGraph`, `ThemeSelector` | Namen und Form der Build-Ausgabe, core's Selektoren | stimmt | – (Ausgabe lesen bleibt) | mittel |
| `StyleSettingsSchema`/`StyleSettingsValues`, `ThemeLegacy`, `ThemeCatalog`, `ThemeBuildLog` | core's Style-Settings-Regeln, alte Optionen, Theme-Liste (1 Tag Cache), Logzeile | stimmt | core exportiert `parseStyleSettings`, `getRegistry` | mittel |
| `ThemeFetch` (`theme-fetch.ts`) | was ein Theme-Eintrag lädt | fragt | fragt | niedrig |

### Layout

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `LayoutEntries` (Position, Priorität) | `buildLayoutForEntries`: ohne `layout:` gelten `defaultPosition`/`defaultPriority` des Plugins, dann 50 | alt ✓ (seit 2026-07): QuartzHub braucht einen `layout:`-Block | `buildLayoutForEntries` (TS, `@internal`) | hoch |
| `PageTypeOverride`, `GroupLayouts.candidates` | `buildQuartzLayout`, `resolveGroups`, `isExcluded` (auch der kurze Name eines npm-Pakets) | alt ✓ (`layoutNameAliases` seit 2026-11-07) | `buildQuartzLayout`, `resolveGroups` (TS) | hoch |
| `LayoutBoard.builtinConditions` | Bedingungen | fragt (`quartz-facts`) | fragt | niedrig |
| `LayoutBoard` (Frame-Plätze, `Flex`-Standards, Seitentypen) | `frames/*.tsx`, `Flex.tsx` | stimmt | – | niedrig–mittel |
| `FrameEditing.quartzMeasures` | Rückfall der Spaltenmaße; gefragt wird Sass (`ScssCheck.frameMeasures`) | Rückfall veraltet ✓ (`minmax(0, 1fr)`) | fragt | niedrig |
| `ScssCheck.frameMeasures` | Variablennamen `$desktopGrid` usw. | stimmt | – | mittel |
| `LayoutFrames` (`FrameModule`, `GridFrameCss`) | wie ein Frame-Plugin aussieht und rendert (`frameLoader.ts`, `.page[data-frame]`) | stimmt | – (eigene Plugins, innere Details) | hoch |

### Inhalt und Pfade

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `FormUsages.slug` | Slug einer Notiz (`slugifyFilePath`, `slugs.stripDiacritics`, `permalink`) | alt ✓ (5.3) | `slugifyFilePath` + `applySlugOptions` (TS) | hoch |
| `FormUsages.frontmatter`, Entwurfsregel | Frontmatter, `publish` | stimmt | – | mittel |
| `ContentIndexPage` (`content-files.ts`) | welche Notizen gebaut werden | fragt (globby des Projekts) | `glob()` (TS) | niedrig |
| `ExportModel`, `SiteFacts`, `explorerOrder` | Form der Build-Ausgabe, Explorer-Sortierung | stimmt | – | mittel |
| `LocaleFiles` | Form der Sprachdateien | stimmt | – | niedrig |
| Pfad-Konventionen (`ProjectIcon`, Ausnahmelisten, `SnapshotStore.isContent`) | Ordner von Quartz | stimmt | – | niedrig |

### Build und Ausgabe der Befehle

| QuartzHub | Regel von Quartz | Stand | Antwort aus Quartz | Risiko |
|---|---|---|---|---|
| `BuildOutputGuard`, `ProjectPrefsStore.buildDirectory` | Ausgabeordner, was ein Build ist | stimmt | – | niedrig |
| `BuildActivity.follow`, `BuildService.serverSaid`, `ServerScan` | Logzeilen von Build und Server | stimmt | – | mittel |
| `Sync.run` | `quartz sync` endet mit 0 trotz Fehler | stimmt | – | mittel |
| `CoreUpdate` (`ReleaseNotes.sections`, Tags, Repo) | `quartz upgrade` (`cli/upgrade.js`) | stimmt; QuartzHubs eigener Weg (Releases, Merge) ist Absicht | `changelogSections` (JS) | mittel |

### Reihenfolge für A1 und A2

- **A1** (im Plan): Plugin-Ordner (`packageDirectory`, `pageTypeEntry`, `TemplatePackage`, `StyleFiles`,
  `SiteFonts`, `ProjectDependencies`), npm-Pins in Updates, Schriften. Zuerst der Helfer `quartz-call`.
- **A2**, nach Risiko: Quellen lesen (`owner/repo`), Layout ohne `layout:`-Block und Namens-Aliase,
  Slugs in `FormUsages`, `absorbs` aus den Facts, `GoogleFontRequest`, Lockfile-Form, YAML-Kopf.
- **A3:** `ConfigFile` über `resolveEffectiveConfig`.
- **B:** `CssVariables` und das übrige Gestaltungssystem.
- Bleibt Abschrift oder Lesen der Ausgabe, mit Grund: Text von `doctor` und Logzeilen (es gibt keine
  strukturierte Form), Form der Build-Ausgabe, `LayoutFrames` (QuartzHubs eigene Frame-Plugins),
  `QuartzFeatures` (Feature-Erkennung ist gerade das Lesen der Quelle).

## A1: Plugin-Ordner aus Quartz (2026-12-01)

`PluginDirectories.ask` (Helfer `quartz-call`, `resolvePluginDir`) in `PluginSchemaReader.optionSchemas` und
`pageTypeFrames`, `PluginVariables.read`, `BuiltinProcessing.providedCapabilities`, `OptionSchemaCheck`; `SiteFonts`
sucht unter `@scope` eine Ebene tiefer. Ohne Antwort gilt die Regel von 5.1 bis 5.3 wie bisher.

Gemessen am Wegwerf-Klon von Quartz 5.4.2: `npx quartz plugin add @quartz-community/obsidian-plugin-leaflet` legt das
Plugin nach `.quartz/plugins/@quartz-community/obsidian-plugin-leaflet` (nicht nach `node_modules`) und pinnt es in
`quartz.lock.json` mit der Paketadresse als `resolved`. `qh-check option-schema --plugin obsidian-plugin-leaflet`
vorher (Stand vor diesem Schritt, eigener Arbeitsbaum): Quelle „–“, 0 Optionen aus dem Plugin; nachher: Quelle
`optionSchema`, 7 von 7. Offen für A2: `TemplatePackage` (prüft `.quartz/plugins/<name>`), `StyleFiles.references`
(nimmt keinen Namen mit „/“), `ProjectDependencies` (sieht npm-Pins nicht).

## A1: npm-Pins in Updates (2026-12-01)

`PluginUpdates.status` fragt Quartz, welche Lockfile-Einträge npm-Pins sind (`isNpmLockEntry`), und für diese die
neueste Fassung (`latestNpmVersionAsync`, `npm view` mit dem Node der Projektumgebung); verglichen wird `version`
gegen `latest`, ein Pin über `latest` ist kein Update. Git- und lokale Einträge wie bisher. Updates zeigt bei
npm-Pins Fassungen statt gekürzter Commits. Gemessen am 5.4.2-Klon mit dem gepinnten Leaflet-Plugin: vorher
„unbekannt“ (`git ls-remote` auf die Paketadresse), jetzt „aktuell, 1.1.0 → 1.1.0“. Kerntest mit Gegenprobe
(`npmPinsAreComparedByVersion`; ohne `isNpmLockEntry` im Stellvertreter rot).

## A1: Schriften nach Quartz 5.4.2 (2026-12-01)

5.4.2 (#2741, gelesen in `builtins/fonts.ts`, `Head.tsx`, `componentResources.ts`): Ist das eingebaute Fonts an, lädt es
alle Schriften und Quartz selbst keine (kein `<link>` im Kopf, kein Download beim Build); sein ungesetztes `fontOrigin`
folgt `theme` (`local` → nichts, `cdnCaching: false` → beim Build geladen, sonst Google). QuartzHub erkennt das an der
Deklaration `export function fontOriginOf(` (`QuartzFeatures.fontsFollowTheme`) und rechnet mit einer Abschrift
(`FontDelivery.builtinOrigin`): Basis fragt sie bei jeder Änderung des Entwurfs, ein Helferaufruf je Tastendruck wäre zu
teuer. Die Abschrift prüft `qh-check quartz-facts` gegen die Funktion des Projekts (36 Fälle, `QuartzCall.fontOrigins`),
am 5.4.2-Klon alle gleich; Gegenprobe mit vertauschter `cdnCaching`-Regel: Exit 1, 4 Abweichungen.

Folgen: `FontDelivery.loaders` zählt core nicht mehr, solange das eingebaute an ist; der Hinweis auf die fehlende
Basis-URL unter Stile ▸ Basis kommt dann nicht mehr (core lädt nichts herunter); Konfiguration ▸ Verarbeitung zeigt die
wirksame Quelle; QuartzHubs Rückfall-Standardwert `fontOrigin: googleFonts` gilt auf 5.4.2 nicht (Quartz' eigener ist leer,
so liest ihn auch `quartz-facts`). Kerntests mit Gegenprobe gegen 5.2 (`onQuartz542TheBuiltInFollowsTheThemeAndLoadsAlone`).
Nicht in der App angesehen: gui-test steht auf 5.3.1, dort ändert sich nichts; das kommt mit dem Heben auf 5.4.2.

## A2: Rest der Plugin-Ordner (2026-12-01)

- **Vorlagen** (`TemplatePackage.hasNodeModule`/`installedVersion`): Plan, Anwenden und Erstellen fragen Quartz'
  Ordner. Am 5.4.2-Klon mit dem gepinnten Leaflet-Plugin vorher „fehlt“ (Anwenden hätte es mit `npm install` zusätzlich
  in `package.json` geschrieben, wo es gewinnt) und ohne Fassung im Paket; jetzt installiert, 1.1.0.
- **Stylesheets eines Plugins** (`StyleFiles.references`, Stile ▸ Eigenes CSS): liest Quartz' Ordner, solange er unter
  `.quartz/plugins` liegt (auch `@scope/name`), wie bisher nichts aus `node_modules`. Kerntest mit Gegenprobe; Leaflet
  bringt keine `.scss` mit, am Klon nicht messbar.
- **`ProjectDependencies` bleibt**: Fehlende npm-Pins meldet es nicht, muss es aber nicht. QuartzHub ruft vor jedem
  Plugin-Lauf `quartz plugin install` auf (`PluginCommands.installFromLock`), das seit 5.4 auch npm-Pins holt, und ein
  Build installiert einen fehlenden Pin selbst (Release-Notes 5.4.0, `config-loader.ts`). Fehlende Git-Plugins meldet
  es ebenso wenig, aus demselben Grund.

## A2: Plugin-Quellen lesen (2026-12-01)

`PluginSource` (31 Aufrufer, alle synchron) bleibt eine Abschrift, jetzt von Quartz statt von QuartzControl:
`owner/repo[#ref]` ist GitHub (`isGithubShorthand`, Quartz seit 2026-11-07), heißt nach dem Repo und ist kein npm-Paket
mehr; `.\` und `..\` sind lokal. Ein Name ohne Scope (`plain`) bleibt npm wie in QuartzControl: Quartz kann ihn gar nicht
lesen (`parseGitSource` wirft), QuartzHubs Antwort schadet dort nicht, und die Goldens aus QuartzControl bleiben gültig
(nur deren `a/b` weicht jetzt gewollt ab, `PluginSourceTests.githubShorthand`).

`qh-check quartz-facts` vergleicht Name, npm und lokal mit `extractPluginName` und `parseGitSource` des Projekts (neue Frage
`sources` in `quartz-call`) über 23 Quellen aller Formen aus Quartz' `SOURCE_FORMATS_HELP`: am 5.4.2-Klon und an gui-test
(5.3.1) 21 von Quartz gelesen, alle gleich. Gegenprobe mit der alten npm-Regel: Exit 1, 4 Abweichungen (`owner/repo`,
mit Ref, mit Punkt im Namen, als Objekt).

## A2: Komponenten ohne `layout:`-Block (2026-12-01)

Quartz setzt eine eingeschaltete Komponente ohne Block an `defaultPosition`/`defaultPriority` ihres Manifests
(`buildLayoutForEntries`, seit 2026-07; Priorität sonst 50). QuartzHubs Bühne, aus QuartzControl portiert und gegen es
gemessen, kennt nur Einträge mit Block; solche Komponenten fehlten auf der Layout-Seite ganz. `quartz plugin add` und
QuartzHub schreiben den Block selbst, betroffen ist also eine von Hand geschriebene Config oder ein eingeschalteter
Eintrag aus Quartz' Standard-Config (`recent-notes`, `afterBody` 50).

Nachgebaut wird die Bühne nicht (sie bräuchte Quartz' geladene Komponenten). `LayoutDefaults` liest das Manifest aus
Quartz' Ordner (`PluginDirectories`; `quartz.components`, die erste Komponente mit `defaultPosition`, wie `plugin add`),
die Layout-Seite nennt die Komponenten in einem Hinweis, „Standardposition übernehmen“ schreibt Quartz' Platz als Block
in den Entwurf. Gleichstand bei gleicher Priorität: Quartz setzt Manifest-Plätze hinter konfigurierte, ein geschriebener
Block zählt als konfiguriert; das ist der einzige Unterschied danach.

Gemessen am 5.4.2-Klon: `recent-notes` ohne Block eingeschaltet, `npx quartz build -d docs` rendert `.recent-notes` auf
`index.html`; die Layout-Seite nannte „recent-notes (Nach dem Inhalt)“, nach dem Knopf stand es dort auf der Bühne, Speichern
aktiv (angesehen in Dunkel). Kerntest `LayoutDefaultsTests` mit Gegenprobe (ohne Übernahme kennt die Bühne nur den Eintrag
mit Block). Offen: Ein Block ohne `priority` nimmt bei Quartz die des Manifests, bei QuartzHub zählt er wie in QuartzControl
als „gleich“; QuartzHub und `plugin add` schreiben immer eine.

Nachtrag 2026-12-02: Solche Komponenten fehlten auch unter „Komponente hinzufügen“ (die Leiste kannte nur Einträge mit
Block). Jetzt stehen sie dort; abgelegt bekommen sie erst Quartz' Platz als Block (wie der Knopf) und rücken dann, wohin
sie gezogen wurden. Der Hinweis oben fragt den Entwurf, nicht den Stand beim Laden: Eine abgelegte Komponente nennt er
nicht mehr. Angesehen am 5.4.2-Klon (`backlinks` ohne Block, auf die rechte Seitenleiste gezogen, gespeichert: Block mit
`position: right`, die Seitenleiste neu nummeriert wie bei jedem Ablegen).

## A2: Ausschluss je Seitentyp über den kurzen Namen (2026-12-01)

Quartz schließt eine Komponente unter `layout.byPageType.<typ>.exclude` seit 2026-11-07 auch über den Teil nach dem Scope
aus (`layoutNameAliases`: `reader-mode` für `@quartz-community/reader-mode`), und seine eigene Standard-Config schreibt es
so (`folder` und `tag` ohne `reader-mode`). QuartzHub, wie QuartzControl, kannte nur den ganzen Namen: Die Layout-Seite
zeigte `reader-mode` dort als sichtbar, und `deadExcludes` hielt den kurzen Namen für tot und strich ihn beim nächsten
Schreiben des Seitentyps, womit die Website den Knopf dort wieder gezeigt hätte. Jetzt `PageTypeOverride.aliases` wie
Quartz: ausgeschlossen über jede Schreibweise, nicht tot, beim Wieder-Einblenden fallen alle Schreibweisen.

Gemessen am 5.4.2-Klon mit Quartz' Standard-Config: Die Übersicht zeigt `reader-mode` auf Ordner- und Tag-Seiten
ausgeblendet; der Build (`-d docs`) hat `.readermode` auf `index.html`, nicht auf `features/index.html` und `tags/index.html`.
Die Goldens aus QuartzControl (`layout-board-golden.mjs`) weichen für die Seitentypen mit kurzem Ausschluss gewollt ab;
`LayoutBoardTests` lässt genau diese (1 bis 4) aus und prüft Quartz' Regel in `excludesByAlias`. Dasselbe in `GroupLayouts.candidates` (welche Reihenfolge der Gruppen ein Frame je Seitentyp sieht); im Golden-Fall „exclude by quartz name“ steht damit Seitentyp `a` dort, wo QuartzControl `b` führte.

## A2: Seitenadressen der Formular-Seiten (2026-12-01)

`FormUsages` (Plugins ▸ Formulare: welche Seiten ein Formular nutzen, „In der Vorschau zeigen“, die Ziel-Liste für
Weiterleitungen) bildete Slugs mit einer Abschrift von `@quartz-community/utils` 1.0.1. Quartz 5.4.2 (utils 1.3.5)
normalisiert auf NFC, kann Diakritika entfernen (`configuration.slugs.stripDiacritics`, über `setSlugOptions`) und nimmt
ein Frontmatter-`permalink` als Adresse (`collectPermalinks`, `slugForFile`, seit 5.3). `scan` ist asynchron und fragt jetzt
Quartz (Frage `slugs` in `quartz-call`, die Quartz-Dateien gebündelt; ohne `permalinks.ts` nur `slugifyFilePath`); die
Abschrift bleibt der Rückfall.

Gemessen am 5.4.2-Klon mit drei Notizen: `Über Uns.md` mit NFD-Namen (wie macOS ihn oft anlegt) hatte bei QuartzHub den
Slug `über-uns` in NFD (10 Bytes), Quartz schreibt `über-uns.html` in NFC (9 Bytes), jetzt gleich; `perma.md` mit
`permalink: x/Front` war `perma`, Quartz schreibt `x/front.html`, jetzt gleich; `Groß Klein.md` war und ist `groß-klein`.
An gui-test (127 Notizen) keine Abweichung. Kerntest mit Stellvertreter (`slugsAreQuartzsWithPermalinks`).

## A2: Welche Plugins die eingebaute Verarbeitung übernimmt (2026-12-01)

`BuiltinProcessing.absorbing` nimmt Quartz' `absorbs` (`QuartzFacts`, aus `builtins/index.ts`), wo die Seite sie gelesen hat
(`features.facts`), sonst QuartzHubs Liste. Heute gleich (5.3.1 und 5.4.2). `qh-check quartz-facts` meldet eine Liste, die hinter
Quartz zurückbleibt, mit Exit 1, weil Aufrufer ohne gelesene Werte sie weiter nutzen; Gegenprobe mit `remove-drafts`
statt `remove-draft`: Exit 1 mit der Zeile „übernimmt laut Quartz …“. Kerntest `AbsorbedByQuartzTests`.

## A2: Gewichte je Schriftrolle (2026-12-01)

QuartzHubs Tabelle in `GoogleFontRequest` stammt aus `quartz/util/theme.ts` (Titel 400/600). Das eingebaute Fonts
(`builtins/fonts.ts`) fragt den Titel mit 400/700 an, gelesen an 5.3.1 und 5.4.2; wer Schriften lokal ausliefert, bekam
für den Titel kein echtes Bold. Quartz' Tabelle ist nicht exportiert, `resolveFontSpecs` und `googleFontHref` sind es:
`quartz-call` (Frage `fontRoles`) liest die Standardwerte je Rolle aus der Adresse, die Quartz für eine erfundene Familie
je Rolle baut. `FontService.fetchGoogleFonts` nimmt sie (`GoogleFontRequest.quartzDefaults`), ohne Antwort (vor 5.2.1)
gilt QuartzHubs Tabelle, die dort mit `theme.ts` übereinstimmt.

Gemessen an der gui-test-Kopie (5.4.2) mit Titelschrift Lora: vorher `Lora:wght@400;600`, jetzt `Lora:wght@400;700`; ohne
eigene Titelschrift (gui-test selbst) bleibt die Anfrage gleich. Ein Projekt mit Titelschrift holt beim nächsten Build
einmal neu (die Anfrage im verwalteten Block ändert sich). Kerntest mit Stellvertreter `fontRolesComeFromQuartzsGoogleAddress`.

## A2: Form von `quartz.lock.json` (2026-12-01)

Beim Duplizieren und Verschieben schreibt QuartzHub `source` und `resolved` im Lockfile um (`ProjectPaths.rewriteLockfile`).
Quartz' `writeLockfile` sortiert die Plugins nach Schlüssel (5.3.1 und 5.4.2, `Object.keys(…).sort()`); QuartzHub behielt die
Reihenfolge der Datei wie QuartzControl. Seitdem sortiert QuartzHub ebenso (UTF-16-Einheiten wie JS). Der Pfad stimmt schon:
`getLockfilePath` legt das Lockfile neben die Config, und QuartzHubs Kindprozesse erben kein `QUARTZ_CONFIG_PATH`.

Gemessen: Quartz 5.4.2s eigenes `writeLockfile` schrieb eine unsortierte Datei (`zeta`, `ä`, `Alpha`, `@x/b`, `b`) als
`@x/b`, `Alpha`, `b`, `zeta`, `ä`; diese Bytes sind die Erwartung im Kerntest `theLockfileIsWrittenAsQuartzWritesIt`.
Gewollte Abweichung von QuartzControl: der Golden-Fall `duplicate` sortiert das Erwartete vor dem Vergleich. Gegenprobe
ohne Sortierung: beide Tests rot.

## A2: Schema-Kopf der Config (2026-12-01)

Quartz' `stringifyConfigYaml` setzt `# yaml-language-server: $schema=…` vor eine Config, der die Zeile fehlt; QuartzHub ließ
sie weg, und jeder Wechsel zwischen QuartzHub und einem CLI-Befehl zeigte eine Änderung. `quartz-call` (Frage `yamlHeader`)
lässt Quartz' Writer eine einzeilige Datei schreiben und nimmt, was davor steht (zwischengespeichert, solange
`plugin-data.js` gleich bleibt); `yaml-edit` setzt diese Zeile unter Quartz' Bedingung davor. Ohne Antwort wie bisher.
Gemessen am 5.4.2-Klon: Config ohne Kopf → nach einem Speichern genau eine Kopfzeile, Datei byte-gleich mit dem Original;
ein zweites Speichern fügt keine zweite hinzu.

## A3, Schritt 1: `extends` gemessen (2026-12-02)

Am 5.4.2-Klon, eine Config mit `extends: default`, `pageTitle` und zwei Plugin-Einträgen (graph aus, explorer mit einer Option):

- **Quartz** (`resolveEffectiveConfig` aus `cli/plugin-data.js`): 40 Plugins, das Theme aus dem Standard, graph aus. Aus
  dem Helfer aufrufbar wie die übrigen CLI-Funktionen (lädt `config-extends.ts` selbst über tsx): Import 17 ms, Auflösen
  26 ms, Node-Lauf 70 ms. Eine lokale Kette (Config → `presets/basis.yaml` → `default`) ergibt ebenso 40 Plugins mit den
  Werten beider Ebenen; `extendedConfigFiles` nennt beide Dateien.
- **QuartzHub** (`ConfigFile.read`): 2 Plugins, kein Theme, kein Layout. Jede Seite zeigt also nur die Abweichungen als ganze Config.
- **Speichern ist schädlich:** `ConfigFile.read` macht aus jedem fehlenden `enabled` ein `false` (richtig für eine ganze
  Config, wo Quartz' Build nur ein wahres `enabled` baut). In einem Overlay heißt ein fehlendes `enabled` „wie geerbt“;
  nach einem Speichern ohne jede Änderung am Explorer stand dort `enabled: false`, und Quartz schaltete den Explorer ab
  (vorher an). Die übrigen Änderungen (Titel, graph an) landeten richtig in der eigenen Datei, `extends` blieb stehen.
- `quartz create` legt keine Config mit `extends` an; betroffen ist, wer sie selbst schreibt.

Offen für Schritt 2 ff.: wie die Seiten die geltenden Werte zeigen und nur Abweichungen schreiben.

## A3, Schritte 2 bis 5: `extends` lesen und schreiben (2026-12-02)

**Lesen.** Nennt die Datei `extends`, fragt `ConfigFile.read` Quartz (`quartz-call`, Frage `extendsConfig`): die
zusammengeführte Config (`resolveExtends`, wie `resolveEffectiveConfig` sie ruft), was die Basen allein geben (`{ extends }`,
wie Quartz' `plugin remove` fragt), `pluginMatchKey` je Quelle und die Dateien der Kette (`localExtendsFiles`; Basen über
https merkt der Helfer an einem eigenen `fetchRemote`). Die Seiten bekommen die zusammengeführte Config, `QuartzConfig.layers`
trägt die Ebenen. Eine Basis, die nicht lädt, ist ein eigener Fehler mit Quartz' Satz (`Failure.extendsUnreadable`); kennt
Quartz kein `extends` (vor 5.3), bleibt alles wie bisher.

**Schreiben** (`ConfigLayers.overlay`): verglichen wird mit dem, was die Datei beim Speichern ergibt (die Seiten lesen nach
eigenem Speichern nicht neu; ein gesetzter und zurückgenommener Wert bliebe sonst stehen). `configuration` mit `theme` und
`layout`: Geändertes wird geschrieben, auch wenn es dem geerbten Wert gleicht; Entferntes wird `null`, wo eine Basis es setzt,
sonst fällt es weg; Ungeändertes bleibt, wie die Datei es hat. `plugins`: je Plugin nach Quartz' Schlüssel in den eigenen
Eintrag (der letzte, wie `overlayEntryFor`; angelegt als `{ source }`), `options` und `layout` wie oben, ein neues Plugin ganz
angehängt; ein Plugin der Basis wird nur abgeschaltet, ein eigenes entfernt. `yaml-edit` schreibt im Modus `overlay` keine leere
Plugin-Liste und keine Layout-Schlüssel, die die Anfrage nicht nennt. Eine Kette über https schreibt QuartzHub nicht
(`Failure.extendsRemote`, mit Hinweis auf den Seiten).

**Oberfläche:** Konfiguration und Plugins ▸ Installiert sagen, worauf die Config aufbaut (`ExtendsHint`); der Inspektor eines
Plugins sagt „Kommt aus der Basis“ und bietet bei eigenem Eintrag „Eigene Einstellungen entfernen“ (`ConfigFile.removeOwnEntry`).

Gemessen am 5.4.2-Klon (`extends: default`, Titel, graph aus, explorer mit Option ohne `enabled`):

- gelesen 40 Plugins und 4 Theme-Schlüssel (vorher 2 und 0); unverändert gespeichert: Datei byte-gleich (vorher kam
  `enabled: false` an den Explorer, und Quartz schaltete ihn ab);
- Titel geändert und darkmode aus: nur `pageTitle` und ein Eintrag `{ source: darkmode, enabled: false }` kamen dazu; Titel
  zurück: wieder der alte Wert in der Datei; „Eigene Einstellungen entfernen“ für darkmode: Eintrag weg. Quartz danach: 40
  Plugins, explorer an, graph aus, darkmode an;
- lokale Kette (Config → `presets/basis.yaml` → `default`): Basen „Quartz’ Standard, presets/basis.yaml“, `locale` aus der
  Mitte gelesen; eine Priorität am Explorer landete als `layout: { priority: 5 }` im eigenen Eintrag, `basis.yaml` unberührt;
- in der App (dunkel): Hinweis auf beiden Seiten, Inspektor des Explorers mit eigenem Eintrag, nach „Entfernen“ die Vorgabe der
  Basis (`collapsed`) und die Datei ohne Explorer-Eintrag.

Kerntests `ConfigLayersTests` (Überlagerung) und `extendsIsMergedByQuartzAndWrittenAsChanges` (Stellvertreter-Quartz;
Gegenprobe ohne Zusammenführen: 4 Befunde). Nicht gemessen: eine Basis über https (braucht Netz).

Offen aus dem Plan: einzelne Felder der Konfiguration als geerbt kennzeichnen (Schritt 5, bisher nur je Plugin); Vorlagen,
Duplizieren und Snapshots mit den Dateien der Kette (Schritt 6: Duplizieren kopiert das Projekt samt Dateien darin, eine Basis
außerhalb bricht; Snapshots halten nur `quartz.config.yaml`); Handbuch Teil Konfiguration.

### Nachtrag: mehrere Einträge desselben Plugins (2026-12-20)

Ab Quartz 5.6 (`82c62eaa`, gelesen auf `v5`) ist unter `extends` jeder weitere Eintrag der Datei für dasselbe Plugin eine eigene
Instanz: der erste geht in den ersten der Basis, die übrigen stehen für sich. Bis 5.5 führt Quartz alle zu einem zusammen, der
letzte gewinnt. `ConfigLayers.pluginsOverlay` kannte je Schlüssel nur einen Eintrag und schrieb bei jedem Speichern, auch nur des
Seitentitels, die Werte des ersten über den letzten. Schon mit 5.5 überschrieb eine zweite Navigation die erste in der Datei.

Jetzt ordnet `PluginPlaces` jeden Eintrag der zusammengeführten Liste seinem Platz zu; ob Quartz zusammenführt, sagt die Zahl der
Einträge, nicht die Version. Eine weitere Instanz zu einem Plugin der Basis bekommt ein leeres `{ source }` vor sich, sonst ginge
sie selbst in die Basis. Zwei Fälle kann die Datei nicht ausdrücken, sie werden abgelehnt, ohne zu schreiben: eine Änderung am
zweiten Eintrag einer Basis (`Failure.extendsBaseEntry`) und eine neue Instanz, wo Quartz sie verschluckt
(`Failure.extendsOneInstance`; gefragt wird Quartz mit der neuen Datei). „Eigene Einstellungen entfernen“ lässt weitere Instanzen stehen.

Gemessen mit `ConfigFile.write` und `read` gegen das echte Quartz, je 144 zufällige Änderungen (Titel, hinzufügen, Optionen ersetzen,
entfernen, umschalten; recent-notes aus der Basis und navigations nur in der Datei, 0 bis 2 Einträge am Anfang):

| | `v5` (`82c62eaa`) | 5.5.0 |
| --- | --- | --- |
| vorher | 39 falsch | 20 falsch |
| jetzt | 0 falsch | 0 falsch, 17 neue Instanzen abgelehnt |

Nicht gemessen: an der App.

## A3, Schritt 5: Felder als geerbt kennzeichnen (2026-12-02)

Auf Konfiguration ▸ Website steht unter jedem Feld, woher sein Wert kommt (`ConfigLayers.origin`): „Geerbt“, wenn eine Basis ihn
setzt, „Eigener Wert“ mit dem Link „Zurücksetzen“, wenn die eigene Datei ihn setzt; nichts, wenn keiner ihn setzt (Quartz'
Vorgabe). Statistik und die eingebaute Verarbeitung sagen es je Abschnitt, weil der Abschnitt ein Schlüssel der Config ist.
„Zurücksetzen“ holt den geerbten Wert in den Entwurf und merkt den Pfad (`ConfigLayers.resets`); Speichern nimmt den eigenen
Wert dann aus der Datei, statt den geerbten als eigenen zu schreiben, und nur, solange das Feld noch den geerbten Wert zeigt.
Bleibt kein eigener Schlüssel unter `configuration`, fällt der Schlüssel ganz weg (`yaml-edit`, Modus `overlay`).

In der App (hell): Seitentitel „Eigener Wert · Zurücksetzen“, die übrigen Felder „Geerbt“; nach „Zurücksetzen“ zeigte das Feld
„Quartz 5“ aus dem Standard, Speichern war aktiv, ⌘S nahm `pageTitle` aus der Datei. Kerntests `originSaysWhoSetsAValue`,
`aResetTakesTheOwnValueOut` (Gegenprobe ohne das Herausnehmen: rot). Die Seiten Stile und Layout kennzeichnen nicht je Feld.

## A3, Schritt 6: Duplizieren, Snapshots, Vorlagen (2026-12-02)

- **Duplizieren** schlug mit `extends` fehl: `ProjectPaths.repointProjectPaths` las die Config der Kopie über `ConfigFile.read`,
  bevor deren `node_modules` installiert sind; ohne sie lässt sich der Quartz der Kopie nicht fragen (gemessen: „Cannot find
  package 'yaml' imported from …/quartz/cli/plugin-data.js“). Das Umschreiben aufgezeichneter Pfade arbeitet an der Datei selbst
  und liest sie jetzt so (`ConfigFile.readOwn`): ohne Zusammenführen, und in einer Datei mit `extends` bleibt ein fehlendes
  `enabled` fehlend (es heißt dort „wie geerbt“). Gemessen an einer Kopie ohne `node_modules`: läuft durch, Datei byte-gleich; ein
  Eintrag mit dem alten Projektpfad wurde umgeschrieben, ohne dass `enabled` dazukam. Kerntest
  `aConfigWithExtendsIsRepointedFromTheFile` (Gegenprobe mit `read`: rot). Dieselbe Funktion richtet Pfade nach einer
  Wiederherstellung und an der Build-Tür.
- Was mitkommt: Duplizieren kopiert das Projekt ohne `node_modules`, `public` und Teile von `.quartz-gui/`, also auch Dateien der
  Kette im Projekt (`quartz.config.default.yaml`, `presets/…`). Eine Basis außerhalb des Projekts kommt nicht mit; ein relativer
  Pfad trägt, solange die Kopie in derselben Tiefe liegt.
- **Snapshots** nehmen den Projektordner (`git add -A` ohne Ausnahmen), also auch Dateien der Kette im Projekt, nicht eine
  Basis außerhalb.
- **Vorlagen** lesen und schreiben über `ConfigFile`: Erstellen nimmt die geltende (zusammengeführte) Config, Anwenden schreibt
  in ein Projekt mit `extends` nur die Änderungen. Die Dateien der Kette brauchen sie nicht.
