# Phase 5: Gleichstand

Was beim Schließen der Lücken aus [`gleichstand.md`](../gleichstand.md) gemessen und entschieden
wurde, ein Abschnitt je Lücke.

## Aufräumen beim Start, Abbrechen beim Beenden

Der Kern hatte seit Punkt 9 alles dafür (`SiteCopy.sweep`, `FormsRelay.sweepTempDirs` und
`removeOpenTempDirs`, `ExportBook.cancelAll`), die App rief nichts davon auf: phase-3-dienste.md
hatte es „für Phase 4“ vorgemerkt, und keine Seite brauchte es. Aufgefallen ist es erst beim
Zusammenstellen der Liste, obwohl die Folge vorher schon zu sehen war: Im Temp-Ordner lagen zwei
Export-Kopien und vier Regel-Ordner vom 2026-11-08 und überstanden Dutzende Starts.

Jetzt wie in QuartzControl (`electron/main/index.ts`):

- **Beim Start**, nach dem Fenster und der Frage nach verwaisten Servern, im Hintergrund:
  `SiteCopy.sweep` (die Kopien und die Regel-Ordner der Exportfenster, gleiches Präfix) und
  `FormsRelay.sweepTempDirs`. Beide lassen alles stehen, was jünger als eine Stunde ist.
- **Beim Beenden** (`applicationWillTerminate`, QuartzControls `will-quit`): die Relay-Ordner, die
  ein Lauf noch hält, sofort löschen, denn in ihnen liegen `config.php` und das Relay-Geheimnis.
  Dazu `ExportBook.cancelAll()`.

Nicht beim Schließen des letzten Fensters, wie es der Kommentar in `ExportBook` vorsah: Unter macOS
läuft die App ohne Fenster weiter, und ein Export gehört dem Projekt (`PublishModel.shared`), nicht
dem Fenster. Geschlossen und wieder geöffnet zeigt die Seite ihn laufen.

Gemessen am 2026-11-09 mit einem Wegwerf-Profil:

- **Start:** Die sechs Ordner vom Vortag und ein `qh-relay-…`, mit `touch` auf den Vortag gesetzt,
  waren danach weg.
- **Gegenprobe:** Ein eben angelegter `quartzhub-export-frisch` und eine Kopie von 16:14 (Start um
  16:53) blieben stehen.
- **Beenden über das Menü** ohne laufenden Lauf beendet sauber.

Nicht gemessen: das Löschen offener Relay-Ordner beim Beenden (braucht einen Relay-Lauf, also das
Netz) und das Beenden während eines Exports. Ein `pkill` ruft `applicationWillTerminate` nicht auf;
was dabei liegen bleibt, räumt der nächste Start nach einer Stunde.

## Handlungsbedarf führt auf den Reiter

`ProjectAttention.Issue.tab` stand seit der Übersicht im Kern („Die Seiten lesen sie, sobald sie
Tabs haben“), gelesen hat es niemand, auch nachdem Konfiguration und Stile Reiter bekamen. Ein
SCSS-Fehler führte damit auf den zuletzt offenen Reiter der Stile, nicht auf Eigenes CSS.

Die Übersicht setzt jetzt vor dem Wechsel den gespeicherten Reiter der Zielseite
(`@SceneStorage("config.tab")` bzw. `"styles.tab"`), so wie Updates Snapshots den offenen Snapshot
übergibt; der Schlüssel hat denselben Typ wie auf der Seite. Ein Reiter, den die Seite nicht kennt,
wird nicht gesetzt. Dazu der Nachbarfall: „Konfiguration ›“ unter „Die Seite“ führt auf Website,
weil alle vier Zeilen dort Felder von Website sind (QuartzControl `config?tab=site`, sein 28. Review,
Befund 5).

Gemessen am 2026-11-09 an der gui-test-Kopie mit einer unvollständigen Regel in `custom.scss`
(danach zurückgesetzt), Dunkel, 1400×860:

- Stile auf Basis gestellt, zurück zur Übersicht, „Stile ›“ am Eintrag öffnet Eigenes CSS mit der
  Fehlermeldung.
- Konfiguration auf Übersetzungen gestellt, „Konfiguration ›“ unter „Die Seite“ öffnet Website.
- **Gegenprobe:** Konfiguration auf Übersetzungen, über die Seitenleiste geöffnet, bleibt auf
  Übersetzungen („Wo war ich“).

Nebenbei gesehen: Der Eintrag heißt „Dein CSS lässt sich nicht übersetzen“; das Projekt schreibt
„konnte nicht … werden“. Nicht geändert.

## „Keine passende Seite“

QuartzControls Combobox für die Zielseite eines Formulars zeigte bei einer Eingabe ohne Treffer
die leere Liste mit „Keine passende Seite“. `textInputSuggestions` zeigt bei null Vorschlägen gar
nichts, die Eingabe blieb also ohne Antwort, bis das Feld verlassen und „Keine Seite der Website
hat diesen Slug“ darunter stand. Jetzt sagt die Zeile unter dem Feld schon beim Tippen „Keine
passende Seite“, solange keiner der Slugs den Text enthält.

Gemessen am 2026-11-09 an der gui-test-Kopie (Formular „Kontakt“, Nach dem Senden „Zu einer Seite
wechseln“, die Config danach zurückgesetzt): „xyzq“ getippt, die Zeile sagt „Keine passende Seite“;
**Gegenprobe** „anim“: die Vorschläge erscheinen (`animation/…`, `quellen/artikel/css-animations-mdn` …).

## Das Hilfe-Menü

Wie QuartzControls `menu.ts` (Nutzer, 2026-11-09: alle Einträge): Rückmeldung senden, Quartz-
Dokumentation, Plugin-Katalog, Datenordner von QuartzHub öffnen, Lizenzen öffnen
(`App/Shell/HelpCommands.swift`, `CommandGroup(replacing: .help)`; das Suchfeld des Systems bleibt).
Hilfe ▸ Handbuch kommt mit dem Handbuch. Zoom, Neu laden und Entwicklerwerkzeuge entfallen (Nutzer):
Eine macOS-App zoomt nicht als Ganzes, und ohne Webseite gibt es nichts neu zu laden.

- **Rückmeldung** öffnet ein neues Issue in `boxi-os/QuartzHub` mit Fassung und System im Text, wie
  QuartzControls `sendFeedback`. Solange das Repo privat ist, antwortet GitHub allen außer den
  Mitwirkenden mit 404 (QuartzControl hat das am 2026-09-09 gemessen); der Punkt gehört zur
  Release-Liste.
- **Lizenzen** öffnen den Ordner `Contents/Resources/licenses` (scripts/package.sh), im Debug-Bau den
  des Repos. Fehlt er, sagt ein Dialog es, statt dass der Klick ins Leere geht.
- Zwei Texte nannten noch QuartzControl (`main.menuDataFolder`, `main.licensesMissingDetail`).

Gemessen am 2026-11-09 mit einem Wegwerf-Profil: Das Menü liest „Rückmeldung senden…, —,
Quartz-Dokumentation, Plugin-Katalog, —, Datenordner von QuartzHub öffnen, Lizenzen öffnen“ (System
Events). „Datenordner …“ öffnete im Finder den mit `-QHProfileDir` gesetzten Ordner, „Lizenzen“ den
Ordner im Repo. Nicht geklickt: die drei Web-Links (öffnen den Browser, also das Netz). Nicht
gemessen: der Lizenzordner im Paket und der Dialog, wenn er fehlt.

## Projektkopf in der Seitenleiste

QuartzControls `ProjectLayout` zeigte über der Navigation eine Karte mit Projektbild, Name und
Pfad; in QuartzHub stand der Name nur im Fenstertitel, der Pfad nur im Inspektor der Übersicht.
Jetzt sitzt `SidebarProjectHeader` als `safeAreaInset` oben in der Seitenleiste: `ProjectAvatar`
aus dem Fenster „Projekte“ (eigenes Bild oder Anfangsbuchstabe auf der Farbe der Kennung), der Name,
darunter der Pfad, in der Mitte gekürzt (dort unterscheiden sich lange Pfade am wenigsten) und
ganz als Tooltip. Ein neues Projektbild kommt über `ProjectsModel.reload()`, das die
Konfiguration schon ruft.

Gemessen am 2026-11-09 an der gui-test-Kopie: Dunkel in 1400×860, Hell in 1000×700 (Thema über das
Wegwerf-Profil), der Kopf mit dem Bild von gui-test und „/private/tmp/…pad/pub/proj“. Nicht
gemessen: das Bild nach einer Änderung auf Konfiguration.

## Rollposition je Seite

QuartzControls `useRestoreScroll` merkte sich je Route, wie weit gescrollt war, solange die App
lief, und setzte es beim Zurückkehren wieder, auch während die Seite noch nachlud. In QuartzHub
baut jeder Besuch die Seite neu, sie stand also immer oben. Jetzt hängt `PageScaffold` jeder Seite
`ScrollMemory` an, im Speicher je Projekt und Seite, nicht über einen Neustart.

Was beim Bauen nicht so war wie gedacht, je gemessen:

- **Welche Scrollansicht:** Eine Seite gibt ihre nicht heraus, also nimmt `ScrollMemory` die mit der
  größten Überlappung mit dem Seitenrahmen. Ganz enthalten ist keine: Das Formular der Übersicht
  reicht unter die Symbolleiste (1400×860, so groß wie das Fenster).
- **Die alte Seite steht noch da:** Beim Wechsel war die Scrollansicht der verlassenen Seite einen
  Moment im Fenster, die neue Seite hängte sich an sie und schrieb ihre Bewegungen unter dem
  eigenen Schlüssel. Gesucht wird deshalb erst nach dem nächsten Durchlauf.
- **Nur was der Nutzer scrollt, wird gespeichert:** SwiftUI setzt das Formular nach dem Erscheinen
  noch einmal auf seinen oberen Rand (−52), und gespeichert löschte das die Stelle. Auch der Klick
  in die Seitenleiste ist ein Ereignis, unter dem die neue Seite ihr erstes Layout macht. Es zählen
  Rad, Ziehen und Tasten, die auf diese Scrollansicht zielen. Andere Bewegungen werden in den ersten
  fünf Sekunden rückgängig gemacht, danach gehören sie der Seite.
- **Fünf Sekunden, nicht anderthalb:** Plugins liest die Config länger als anderthalb Sekunden;
  danach blieb die Liste oben.
- **Eine Liste merkt sich die Zeile, nicht den Abstand:** Die Liste ist eine Outline-Ansicht, die
  Höhen nicht gezeichneter Zeilen nur schätzt. Derselbe Abstand landete einen Abschnitt daneben
  („Verarbeitung (25)“ statt „Navigationen (3)“). Gemerkt wird die oberste Zeile mit dem Anteil, wie
  weit sie verdeckt ist, wiederhergestellt mit `scrollRowToVisible`. Die Zeile bestimmt
  `rect(ofRow:)`, nicht `row(at:)`: Das antwortete in SwiftUIs Liste mit einer Zeile, die über dem
  Punkt endete (Anteil 1,0), und die Liste lag zwei Zeilen daneben.

Gemessen am 2026-11-09 an der gui-test-Kopie, 1400×860: Übersicht zwölf Radschritte hinab, Plugins
zwölf hinab, Snapshots, zurück zur Übersicht: dieselbe Stelle („…vor 4 Wochen · boxi-os“, „Plugins“,
„46 von 64 aktiv“); Plugins: dieselbe Stelle („Navigationen (3)“, „quartz-navigations … priority:
20“). **Gegenprobe:** Snapshots, vorher nie gescrollt, öffnet oben.

Nicht gemessen: Seiten, deren größte Scrollansicht ein Editor ist (Eigenes CSS, Zusätzliche
Inhalte), und Seiten mit Reitern, die sich eine Position für alle Reiter teilen (wie in
QuartzControl, dessen Schlüssel der Pfad ohne Reiter war).

## Rückweg nach einem Verweis

QuartzControls `state/returnLink.ts`: Schickt die App den Nutzer woandershin („Auf der Bühne
zeigen“, „Alle Optionen in der Plugin-Liste“, „Zu den Snapshots“), steht über der Zielseite
„‹ Zurück zu „Plugins › Zusätzliche Inhalte““. In Phase 4 war nur der Verzicht für die Übersicht
entschieden; für die übrigen Verweise wollte der Nutzer ihn (2026-11-09).

`App/Shell/ReturnLink.swift`, ein Objekt je Fenster, mit QuartzControls Regeln:

- **Ein Ort ist eine Seite und, auf den vier Seiten mit Reitern, der Reiter.** Den Reiter kennt das
  Fenster nicht: Eine zweite `@SceneStorage` mit dem Schlüssel der Seite im selben Fenster macht
  deren Schreiben rückgängig (gemessen in Phase 4 am Layout). Jede Seite mit Reitern meldet ihn
  deshalb mit `.returnTab(page:tab:)` und nimmt darüber auch den Reiter an, auf den sie
  zurückgeschickt wird.
- **Gesetzt wird ohne Zutun der Seiten.** `openPage` und `openLayout` setzen den Rückweg, sobald die
  Seite gewechselt hat, nicht wenn die Frage nach ungespeicherten Änderungen mit Abbrechen endete.
  Nur die Sprünge innerhalb einer Seite sagen es selbst: Plugins (alle vier „Alle Optionen“),
  Layout (Übersicht ▸ Komponenten oder Frames, „Frame bearbeiten“).
- **Lebensdauer:** Die Leiste steht, solange der Nutzer auf der Zielseite bleibt, über ihre Reiter
  hinweg; nach einem Sprung innerhalb einer Seite nur auf dem Reiter, zu dem er führte. Jeder andere
  Weg beendet sie. Zurück innerhalb einer Seite ist ein Reiterwechsel und fragt nichts, zwischen
  Seiten fragt es wie die Seitenleiste.
- **Von der Übersicht aus keiner**, wie in Phase 4 entschieden: Dort ist die Seitenleiste der Weg
  zurück.
- Dazu wie in QuartzControl: „Konfiguration“ beim fehlenden `index.md` auf Vorschau & Build führt
  auf den Reiter Website (`openPage(_:tab:)`).

Die Leiste sitzt in `PageScaffold` über der mittleren Spalte, nicht als `safeAreaInset` um die
ganze Seite im Fenster: Dort lagen Seite und Inspektor darunter, der Reiter-Umschalter von Layout
und der Kopf des Inspektors waren verdeckt (gesehen 1400×860).

Gemessen am 2026-11-09 an der gui-test-Kopie, Dunkel in 1400×860:

- Plugins ▸ Zusätzliche Inhalte, Box „mark“, „Auf der Bühne zeigen“: Layout ▸ Komponenten mit
  „Zurück zu „Plugins › Zusätzliche Inhalte““; der Klick führt auf den Reiter, „mark“ gewählt, die
  Leiste ist weg.
- „Alle Optionen in der Plugin-Liste“: Installiert mit quartz-layout-box #1 im Inspektor und
  derselben Leiste. **Gegenprobe:** von Hand auf Navigationen, die Leiste ist weg und kommt auf
  Installiert nicht wieder.
- Updates ▸ „Zu den Snapshots“: „Zurück zu „Updates““. **Gegenprobe:** über die Seitenleiste zu
  Konfiguration und zurück zu Snapshots, keine Leiste.
- Layout ▸ Übersicht, Spalte „Tag-Seiten“: Komponenten mit „Zurück zu „Layout › Übersicht““, der
  Klick stellt den Reiter Übersicht wieder ein.

Hell in 1000×700: Updates ▸ Snapshots mit der Leiste und zurück; **Gegenprobe:** „Konfiguration ›“
auf der Übersicht öffnet Konfiguration ohne Leiste.

Nicht gemessen: der Rückweg zwischen Seiten mit ungespeicherten Änderungen (die Frage), der Weg von
Vorschau & Build auf Website (braucht ein Projekt ohne `index.md`) und der Verweis von
Konfiguration zu den Stilen (erschien an gui-test nicht).

Nebenbei gesehen: `CoexistenceBand` sitzt noch als `safeAreaInset` um die ganze Seite und dürfte
Seite und Inspektor genauso verdecken; nicht geprüft, weil es dafür ein laufendes QuartzControl
braucht. Nicht geändert.

## Frames mit der Tastatur

QuartzControl platzierte und verschob einen Bereich im Frame-Editor auch mit der Tastatur: dnd-kits
Griff aufnehmen, Pfeile, ablegen (`placeArea`, `moveArea`; Handbuch „Das geht auch mit der
Tastatur“). Die Entscheidung 4b gibt der Tastatur dafür in Raster und Board den Inspektor; auf der
Bühne war das gebaut, im Frame-Editor fehlte es (Lücke 12).

Jetzt hat der Inspektor eines Bereichs unter den Spannen einen Abschnitt mit Zeile, Spalte und
einem Knopf (`App/Pages/Layout/FramesTab.swift`):

- **„Verschieben nach“** mit „Bereich … verschieben“ für einen Bereich im Raster. Der Knopf ist
  aus, solange Zeile und Spalte sein jetziger Platz sind.
- **„Platzieren auf“** mit „Bereich … platzieren“ für einen Bereich im Vorrat. Angeboten wird sein
  eigener Platz, wenn er nur ausgeblendet ist (Platzieren zeigt ihn dann wieder, wie das Ablegen
  auf dem Raster), sonst die erste Zelle Zeile für Zeile, auf der er landen darf.
- **Erst wählen, dann anwenden:** Zeile und Spalte gelten zusammen. So springt ein Bereich über
  einen anderen hinweg, statt auf halbem Weg abgelehnt zu werden, was bei zwei sofort wirkenden
  Wählern passiert wäre.
- **Eine Regel mit dem Ablegen:** Beide Wege gehen durch `FramePlacing.place`, also
  `FrameEditing.dropping` (Spannen am Rasterrand gekürzt, abgelehnt über einem anderen Bereich),
  und sagen denselben Satz an (`dnd.dropped`, `dropNarrowed`, `dropRefused`). Eine Ablehnung steht
  im Inspektor wie die der Spannen.

Gemessen am 2026-11-09 an der gui-test-Kopie, Frame „boxi-test“ (5 × 3, alle Zellen belegt).
Zeile und Spalte wurden über die Tastatur im Menü des Wählers gesetzt (Ziffer, Return), der Knopf
geklickt:

- **Dunkel, 1400 × 860:** „right“ (4/3) nach Zeile 2: **abgelehnt** mit „right bleibt, wo es war:
  Dort überschneidet es sich mit einem bestehenden Bereich.“ Dann „right“ aus dem Raster gelöst,
  „after-body“ von 4/2 nach 4/3 verschoben. „right“ im Vorrat bot 4/2 an, „Platzieren“ legte ihn
  dorthin. Raster und „Beginnt in Zeile 4, Spalte 2“ stimmen überein.
- **Hell, 1000 × 700:** „Sichtbar auf Desktop“ für „right“ aus. Der Vorrat zeigt „right
  ausgeblendet“, der Inspektor „Platzieren auf“ mit 4/3; „Platzieren“ zeigt ihn dort wieder, und
  der Abschnitt heißt danach „Verschieben nach“.
- Nichts gespeichert. Alle `frame.json` der Kopie sind byte-gleich, in der Kopie wurde nichts
  geschrieben.

Nicht gemessen: Tab bis zu den Wählern, das hängt an der Systemeinstellung
„Tastaturnavigation“ und ist dieselbe wie bei jedem Formular des Inspektors; die Ansage mit
VoiceOver.

## Fenster „Projekte“ an der App gemessen

Der erste Durchgang über die `gebaut`-Zeilen (docs/gleichstand.md, „Wie weiter“, Punkt 2). Gemessen
am 2026-11-09 mit einem Wegwerf-Profil (`-QHProfileDir`) und sieben Einträgen: die gui-test-Kopie
mit eigenem Bild, vier kleine Ordner mit nur einer `quartz.config.yaml` (mit und ohne Basis-URL),
ein Ordner ohne sie und ein Pfad, den es nicht gibt. Zuletzt geöffnet vor zwei Stunden, gestern,
vor drei und vor neun Tagen, drei nie. Dunkel 1000 × 640, Hell 1000 × 640 und leer.

- **Liste:** Bild bzw. Buchstabe, Name, „„Titel“ · Adresse“ (ohne Adresse nur der Titel), der in
  der Mitte gekürzte Pfad, „Zuletzt geöffnet vor 2 Stunden / gestern / vor 3 Tagen / letzte
  Woche“, „Noch nie geöffnet“. Reihenfolge wie `Home.tsx`: nach dem Öffnen absteigend, dann die nie
  geöffneten nach Namen.
- **Warnzeilen:** „Ordner nicht gefunden …“ und „Kein Quartz-Projekt …“ in Liste und Inspektor;
  bei beiden ist „Öffnen“ grau, ohne Ordner fehlt „Duplizieren…“. Ein Doppelklick auf den Ordner
  ohne Quartz öffnet kein Fenster.
- **„Ordner suchen…“:** Ein Ordner, der schon in der Liste steht, ergibt „Dieser Ordner ist
  bereits als anderes Projekt registriert.“ unter dem Knopf; ein neuer setzt Pfad und Namen
  (der Ordnername, wie in QuartzControl), Kennung und Farbe bleiben, die `quartz.config.yaml` im
  Ziel bleibt byte-gleich.
- **Suche:** sieben Einträge zeigen das Feld. „gärten“ findet „Mein Gärten-Blog“ über den Titel,
  „HOME/P“ die fünf Ordner unter `home/p` über den Pfad, „xyzq“ zeigt „Keine Ergebnisse für
  „xyzq““. Gegenprobe der Schwelle: nach zwei Mal Entfernen, bei fünf Einträgen, ist das Feld weg,
  mit einem neu aufgenommenen Ordner wieder da.
- **Entfernen:** aus dem Kontextmenü und aus dem Inspektor; „Abbrechen“ lässt den Eintrag, die
  Ordner bleiben. Mit laufendem Dev-Server lautet die Frage „Der laufende Dev-Server wird dabei
  beendet. …“, und nach „Aus der Liste entfernen“ ist der Prozess weg, Port 8080 frei,
  `running-servers.json` leer. Das offene Projektfenster sagt danach „Dieses Projekt steht nicht
  mehr in der Projektliste.“ mit „Projekte zeigen“. Die zwei Fassungen mit Relay-Geheimnissen
  brauchen ein eingerichtetes Relay und sind nicht gemessen.
- **Kontextmenü:** Öffnen, Im Finder zeigen, Duplizieren…, Entfernen…; beim Ordner ohne Quartz
  sind Öffnen und Duplizieren grau. „Im Finder zeigen“ öffnet den übergeordneten Ordner mit dem
  Projekt markiert.
- **Öffnen:** ⌘O mit einem Ordner ohne `quartz.config.yaml` nimmt ihn auf und öffnet nichts; der
  Knopf in der Symbolleiste mit einem Quartz-Ordner öffnet sein Fenster, stempelt
  `lastOpenedAt` und schreibt nichts in den Ordner. Ein zweiter Doppelklick holt das offene Fenster
  nach vorn, ein zweites entsteht nicht. ⇧⌘0 holt „Projekte“ nach vorn.
- **„Neues Quartz-Projekt“** (⌘N): Ort aus `defaultProjectDirectory` der Einstellungen, „Angelegt
  wird:“ mit dem vollen Pfad, die vier Grundgerüste, drei Notizenquellen (bei „kopieren“ der
  Quellordner, und „Projekt anlegen“ bleibt grau, bis er gewählt ist), drei Wikilink-Formen,
  Basis-URL „localhost“. „Basis-Template mitinstallieren“ mit „Mit Beispielseiten“ (22 Seiten);
  bei „kopieren“ ist das aus und grau, mit dem Satz, warum. Ein Name, unter dem schon Dateien
  liegen, ergibt im Dialog „In „…/blog“ liegen bereits Dateien. …“, bevor ein Prozess startet; der
  Ordner bleibt unverändert. Esc bricht ab, ohne etwas anzulegen.
- **Duplizieren:** „„zeta“ duplizieren“, Name „zeta-2“ vorgeschlagen, die drei Inhaltsarten, bei
  „hineinkopieren“ der Quellordner und „Duplizieren“ grau, darunter „Nicht mitkopiert werden: …“.
- **Leere Liste (Hell):** „Erste Schritte“ mit den drei Schritten, „Neues Projekt erstellen“
  hervorgehoben vor „Vorhandenes Projekt öffnen“. Im Inspektor ohne Auswahl „Werkzeuge bereit ·
  in QuartzHub: node 24.22.2, npm 11.19.1 · vom System: git 2.54.0“, „Was ist Quartz?“ mit den
  zwei Links (gelesen, nicht geöffnet) und „Was du hier tun kannst“.

Zwei Befunde, beide behoben:

- **Das Abzeichen „Dev-Server auf Port …“ kam nicht.** Das Fenster las die Liste beim Start und
  wenn QuartzHub wieder aktiv wurde. Ein Server, der im Projektfenster startete, erschien erst,
  nachdem QuartzHub den Fokus verloren und wiederbekommen hatte (Gegenprobe: Finder aktiviert,
  zurück, da war es). QuartzControl las die Liste bei jeder Rückkehr auf die Startseite neu; hier
  steht das Fenster daneben offen. Jetzt liest es neu, sobald ein Server zur Ruhe kommt
  (`BuildMonitor.settledServers`, wie die Liste der Server auf dem Rechner). Nachmessung ohne
  Fokuswechsel: Starten im Projektfenster, das Abzeichen steht im hinteren Fenster; Stoppen, es ist
  weg.
- **Der Assistent lud die Beispielvorlage aus dem Netz,** auch mit `-QHNoUpdateCheck YES`: Ohne
  frische Kopie im Profil fragt `BuiltinTemplate.find` GitHub. Die Seite Vorlagen kannte den
  Schalter, der Assistent nicht, und der Rauchtest öffnet ihn. Beide nehmen jetzt
  `BuiltinTemplate.app()`. Nachmessung: Dialog geöffnet, die Vorlage mit 22 Seiten angeboten, im
  Profil entstand kein `templates/`.

Nicht gemessen: das Werkzeug-Band (fehlend, kaputt, inkompatibel), weil es sich nur durch einen
Eingriff in Runtime oder PATH herstellen ließe; was nach einem echten Anlegen oder Duplizieren
kommt (Netz).

## Fenster „Einstellungen“ an der App gemessen

Zweiter Durchgang über die `gebaut`-Zeilen, am 2026-11-09. Wegwerf-Profil mit zwei Projekten
(`alpha`, `zeta`) und darin vier Veröffentlichungszielen, dazu in `connections.json` ein
GitHub-Eintrag mit `secretInKeychain`, aber ohne Geheimnis (`-QHMemorySecrets YES`), ein
SSH-Zugang mit SSH-Agent und gemerktem Host-Key, ein FTP- und ein SSH-Zugang ohne Geheimnis; in
`theme-docs/` drei `.json` und eine `notes.tmp`; `running-servers.json` kaputt. Dunkel, Hell und
mit dem leeren Profil. Nichts davon ging ins Netz: Die Token-Prüfung endet ohne Geheimnis vor der
Anfrage (`GitHubAPI.api`, 401 wie in QuartzControl), und das Zugangs-Sheet ruft nichts auf.

- **Allgemein:** „relativ/ordner“ und „Speichern“ ergibt „Das ist kein vollständiger Pfad. …“,
  `settings.json` bleibt unverändert. „~/Documents/QH Ü-Test“ und Return speichert
  `/Users/…/Documents/QH Ü-Test` (Ü als NFC-Bytes, wie getippt), der Knopf sagt „Gespeichert.“. Ein
  leeres Feld entfernt `defaultProjectDirectory`. „Auswählen“ öffnet den Ordnerdialog; ⇧⌘G zu
  `home/p/alpha` und „Öffnen“ speichert den Pfad sofort. Die drei Wahlen unter „Beim Beenden“
  schreiben `keep`, `stop`, `ask` und wechseln den Satz darunter. (Was beim Beenden passiert, ist in
  „Hülle und Menü“ gemessen.)
- **Zugänge:** Der GitHub-Eintrag zeigt „Abgelehnt“ mit Hinweis, „Erneut prüfen“ ebenso, „Token
  entfernen“ nimmt den Eintrag aus der Datei, danach das leere Feld. Die Liste: „qchost@debian.invalid:22
  · von 3 Projekten verwendet“, „von 1 Projekt verwendet“, „kein Passwort/Key“ bei den zwei ohne
  Geheimnis. Löschen des genutzten Zugangs fragt „Dieser Zugang wird von 3 Projekten verwendet.“,
  „Abbrechen“ zuerst; der ungenutzte wird nach „Diesen Zugang löschen?“ gelöscht. Das Sheet des
  SSH-Zugangs zeigt „Host-Key bestätigt: SHA256:…“; „Host-Key vergessen“ fragt mit dem Host, danach
  fehlt `hostKey` in der Datei und das Sheet sagt „Host-Key noch nicht bestätigt …“. Ein neuer
  Webhook-Zugang speichert nur den Ursprung (`login: https://api.netlify.com`) in die Datei, die URL
  ins Geheimnis. Leeres Profil: „Noch keine Zugänge angelegt.“
- **Laufzeit:** „Im Einsatz: Node v24.22.2 und npm 11.19.1 aus QuartzHub.“, der Hinweis nennt das
  Node des Rechners (v26.5.1). „Vom System“ schreibt `nodeRuntime: system` und zeigt „Im Einsatz:
  Node v26.5.1 von diesem Rechner.“; zurück ebenso. git: „git 2.54.0 von diesem Rechner. …“.
- **Daten & Wartung:** „4 Einträge · 16 kB“ (16.007 Bytes); „Cache leeren“ löscht die drei `.json`,
  danach „1 Eintrag · 2 B“ für die `notes.tmp`. Leeres Profil: „0 Einträge · 0 B“, der Knopf grau.
  Speicherort mit Pfad, „Im Finder zeigen“ öffnet `home` mit `einst` markiert. Versionszeile
  „QuartzHub 0.1.0 · macOS Version 27.2 (Build 26B123)“. Nach einem Start mit kaputter
  `running-servers.json` steht oben „Eine gespeicherte Datei war nicht lesbar“ mit dem Pfad der
  beiseitegelegten Datei; ohne Vorfall in diesem Prozess (die Datei lag schon beim vorigen Start
  beiseite) steht nichts.

Drei Befunde, alle behoben:

- **Das Feld für den Projektordner war unsichtbar, solange es leer war,** also in jedem neuen
  Profil: Als beschriftetes Feld eines gruppierten Formulars war es randlos und so breit wie sein
  Text, der Platzhalter „~/Documents“ erschien nicht. Mit einem langen Pfad lief es links aus dem
  Abschnitt. Jetzt steht die Beschriftung darüber und das Feld mit Rahmen über die Zeile. Nachmessung:
  leer mit Platzhalter, langer Pfad im Feld, Hell und Dunkel.
- **Das Token-Feld** hatte dieselbe Form: so breit wie „ghp_…“, bei gespeichertem Token „gespeichert
  (zum Erse“. Ebenso geändert, nachgemessen in Hell.
- **Die Werkzeugzeile im Fenster „Projekte“ blieb nach dem Umschalten der Laufzeit stehen**
  („in QuartzHub: node 24.22.2“ nach „Vom System“). Das Fenster prüfte nur beim Öffnen; QuartzControls
  Startseite fragte bei der Rückkehr aus den Einstellungen neu. Jetzt lässt der Schalter das Fenster
  neu prüfen. Nachmessung: „vom System: node 26.5.1, npm 11.17.0, git 2.54.0“ und zurück.

Nicht gemessen: das mitgelieferte git mit Lizenz und Quelltext-Link (nur ohne git auf dem Rechner),
ein Token speichern und prüfen (Netz).

## Hülle und Menü an der App gemessen

Dritter Durchgang über die `gebaut`-Zeilen, am 2026-11-09, mit einem Wegwerf-Profil und der Kopie
von gui-test (`scratchpad/pub/proj`; ihre Veröffentlichungsziele blieben unberührt). Gestartet wie
immer ohne Netz; der Dev-Server lief lokal auf Port 8080.

- **Menüs:** Die Menüleiste gelesen (QuartzHub, Ablage, Bearbeiten, Darstellung, Anordnen, Fenster,
  Hilfe). „Über „QuartzHub““ zeigt Name, „Version 0.1.0 (1)“ und „GPL-3.0-or-later“. Darstellung ▸
  Vollbildmodus geht in den Vollbildmodus (`AXFullScreen` wahr, die Seite füllt den Bildschirm),
  „Vollbildmodus aus“ zurück; das Kürzel ist das von macOS 27 (Globus-F), nicht ⌃⌘F. Fenster: ⌘M legt
  das Projektfenster ins Dock, sein Eintrag „gui-test (Übersicht)“ holt es zurück; „Zoomen“ macht es
  bildschirmgroß (2560×1410) und wieder 1200×800; „Projekte“ holt das Fenster „Projekte“ nach vorn.
  ⌘, öffnet die Einstellungen.
- **Bearbeiten:** Im Feld „Seitentitel“ sind Ausschneiden, Kopieren, Einsetzen und Alles auswählen
  aktiv, ohne Feld grau. Alles auswählen und Kopieren legt „gui-test“ in die Zwischenablage,
  Ausschneiden und zweimal Einsetzen ergibt „gui-testgui-test“, Ablage ▸ Speichern wird aktiv.
  Widerrufen nimmt ein getipptes Zeichen zurück, Wiederholen ist danach aktiv.
- **Link auf der Seite:** Mit geändertem Titel fragt „Zu den Stilen“ (Konfiguration) wie die
  Seitenleiste: Escape bleibt auf Konfiguration mit der Änderung, „Änderungen verwerfen“ geht zu Stile
  mit der Rückweg-Leiste, `quartz.config.yaml` unverändert (SHA-1 gleich).
- **Speichern scheitert:** Projektordner schreibgeschützt (`chmod a-w`), Titel geändert, Seitenleiste
  „Plugins“, „Speichern“: Die Seite bleibt Konfiguration, die Änderung und „Nicht gespeichert“ bleiben,
  oben steht der Fehler. Die Datei ist unverändert, kein neuer Snapshot.
- **Konsole:** Dev-Server gestartet; die Konsole zeigt die Ausgabe ab „Quartz v5.0.0“. Nach Übersicht
  und zurück steht dieselbe Ausgabe da, mit der ersten Zeile „Cleaned output directory `public`“.
- **„Nicht mehr fragen“:** ⌘Q mit laufendem Server zeigt „Es laufen noch Dev-Server.“ mit
  „gui-test — Port 8080“. Angekreuzt und „Server beenden“: `settings.json` bekommt
  `"serversOnQuit": "stop"`, der Port ist zu, `running-servers.json` leer, die App beendet. Nächster
  Start, Server gestartet, ⌘Q: keine Frage, der Server ist aus.
- **Letzte Seite:** Mit `-NSQuitAlwaysKeepsWindows YES` (sonst schließt macOS die Fenster beim
  Beenden, die Systemeinstellung ist Standard) Plugins geöffnet, beendet, ohne `-QHOpenProject` neu
  gestartet: Das Fenster „gui-test“ kommt auf Plugins zurück. Ohne Wiederherstellung öffnet ein
  Projekt auf der Übersicht.
- **Nicht mehr in der Liste:** Bei offenem Projektfenster im Fenster „Projekte“ „Aus der Liste
  entfernen“: Das Projektfenster heißt „QuartzHub“ und sagt „Dieses Projekt steht nicht mehr in der
  Projektliste.“, „Projekte zeigen“ holt die Liste nach vorn.
- **⌘O:** Öffnet aus jedem Fenster den Ordnerdialog; ⇧⌘G zum Projekt und „Öffnen“ nimmt es in die
  Liste auf (Name nach dem Ordner) und öffnet sein Fenster.
- **Übernahme „Später“:** Gefälschtes QuartzControl-Profil mit einem Projekt und Einstellungen, ohne
  Geheimnis. Der Dialog zeigt „1 Projekt“ und „Einstellungen“; „Später“ schließt ihn, im eigenen Profil
  liegt danach nur `running-servers.json`. Der nächste Start fragt wieder.

Kein Befund, der hier zu beheben war. Nicht gemessen: eine abgelehnte Schlüsselbund-Abfrage bei der
Übernahme (braucht den echten Eintrag von QuartzControl) und die drei Hilfe-Links ins Netz.

## Übersicht an der App gemessen

Vierter Durchgang, am 2026-11-09. Zwei Projekte im Wegwerf-Profil: ein APFS-Klon der gui-test-Kopie
ohne Veröffentlichungsziele (`scratchpad/ov/proj`) und ein eigenes kleines Testprojekt
(`scratchpad/ov/mini`: Config von gui-test, leere Abhängigkeiten, eine Notiz, ein frisches
git-Repository ohne Remote). Unter `content/` des Klons wurde nichts geändert; die Fälle des
Content-Ordners stehen im Testprojekt. Jede Änderung mit Sicherung und danach zurückgestellt; die Seite
liest beim Erscheinen neu, also über eine andere Seite und zurück.

- **Grundzustand gegen die Platte:** Titel, Basis-URL und Sprache wie in `quartz.config.yaml`;
  „Eigener Ordner · 228 Dateien“ (229 Dateien, eine davon `.DS_Store`); Git „v5“, „↑ 0, ↓ 0“,
  „90 noch nicht committete Änderungen“ wie `git status --porcelain`, letzter Commit mit Betreff,
  Alter und Autor; „5 eigene Frames · 14 Stylesheets“, „CSS übersetzt“; Build „465 Dateien · 33 MB“
  (465 Dateien, 32,5 MB). „Alles ok“ oben.
- **Fünf Einträge auf einmal:** Zeile `baseUrl` entfernt, ein Frame-Ordner aus `authored-frames`
  genommen, Syntaxfehler in `custom.scss`, `.git/MERGE_HEAD` angelegt, `node_modules/@clack/prompts`
  beiseite. „Handlungsbedarf (5)“: „1 npm-Paket fehlt“ mit „Installieren“ (nicht geklickt), „1 eigener
  Frame fehlt“, „Ein merge ist angefangen und nicht abgeschlossen“, „custom.scss · Zeile 30 · Expected
  expression.“, „Keine Basis-URL gesetzt“. Darunter „nicht gesetzt“, „merge läuft“, „4 eigene
  Frames“, „CSS-Fehler“.
- **Einzeln:** README.md im Index als Konflikt (`git update-index` mit drei Stufen): „1 Datei im
  Konflikt“. Abgeschnittene `package.json`: „Ob alle npm-Pakete installiert sind, konnte nicht geprüft
  werden“, dazu „CSS ungeprüft“ und kein „Alles ok“. Kaputte `.git/index`: „Der Git-Stand konnte nicht
  gelesen werden“ mit „fatal: .git/index: index file smaller than expected“; kaputtes `.git/HEAD`
  dagegen liest git als „Kein Git-Repository“, wie in QuartzControl. Ohne `public/`: „Noch nie gebaut“.
- **Testprojekt:** ohne index.md „Die Website hat keine Startseite“, „1 Datei“, Git „ohne
  Remote-Branch“. Content als Verknüpfung: das Ziel mit Ketten-Symbol, wie QuartzControl. Ziel
  entfernt: „Der Content-Ordner zeigt ins Leere“ mit dem Pfad, „Ziel fehlt“. Ohne Ordner: „Es gibt
  keinen Content-Ordner“, „nicht vorhanden“. In Hell angesehen.
- **Dev-Server:** Starten zeigt „Läuft“, die Adresse, „Gestartet vor 14 Sekunden · WebSocket 3001 ·
  PID 3749“ (die PID aus `running-servers.json`); Neu starten gibt eine neue PID; Stoppen schließt den
  Port und leert `running-servers.json`. „Snapshots ›“ öffnet Snapshots, „Projektordner öffnen“ den
  Finder im Projektordner.

Ein Befund, behoben:

- **Ein Server-Fehler kam nie in den Handlungsbedarf.** Mit dem fehlenden Paket endete der Start mit
  „Fehler“ und dem Grund im Abschnitt Dev-Server, der Handlungsbedarf blieb bei 5 und hätte ohne die
  anderen Fehler „Alles ok“ gezeigt. Die Seite las den Server-Zustand nur für ihren Abschnitt; die
  Regeln (`ProjectAttention`) bekamen immer „gestoppt“. QuartzControl gibt den Zustand mit
  (`ProjectDashboard.tsx`, `serverError`). Jetzt bekommen die Regeln den Zustand aus dem BuildMonitor.
  Nachmessung: „Handlungsbedarf (6)“ mit „Der Dev-Server ist mit einem Fehler beendet worden“; nach
  einem guten Start und Stoppen wieder „Alles ok“.

Auf `Netz` gestellt: „Installation läuft“ (nur während npm), „Kern-Update angefangen“ und „Nicht
prüfbar“ (beide aus der Update-Prüfung gegen GitHub).

## Vorschau & Build an der App gemessen

Fünfter Durchgang, am 2026-11-09, mit dem Klon und dem Testprojekt aus „Übersicht an der App
gemessen“. Ein belegter Port war ein Python-`http.server` auf 127.0.0.1:8080; der fremde Server ein
`npx quartz build --serve --port 8090 --wsPort 3091`, aus dem Terminal in der gui-test-Kopie
gestartet, die das Profil nicht kennt. Beide danach beendet, alle Ports zu.

- **Server:** Starten, „Gestartet vor 13 Sekunden · WS-Port 3001 · PID 13564 · lädt automatisch
  neu“, Neustarten (neue PID), Stoppen (Port zu). „Kopieren“ legt die Adresse in die Zwischenablage.
  „Vorschau neu laden“ ruft die Seite neu ab (ein weiteres „[200] /“ im Server-Protokoll). Bei
  laufendem Server sind Port, WS-Port und Remote-Host grau, „Zum Ändern zuerst den Server stoppen.“
- **Tunnel:** Remote-Host „tunnel.example.invalid“: Die Adresse zeigt ihn, der Hinweis wechselt auf
  „Mit Remote-Dev-Host weicht der Server nicht aus …“. Mit belegtem 8080 endet der Start in „Fehler“
  mit „Belegte Ports: 8080. …“; ohne Host startet er auf 8081.
- **Liste:** „Von QuartzHub“ mit Projektname, „Außerhalb gestartet“ mit dem Seitentitel und PID, „Port
  8080 ist belegt, aber von keinem erkennbaren Quartz-Server …“. Beenden fragt mit dem Ordner des
  Servers und „Abbrechen“ zuerst; danach ist Port 8090 frei.
- **Build:** „Jetzt bauen“ zeigt „Baue…“ und „Build läuft seit 0:02 · liest die Notizen“, danach
  „Erfolgreich in 12,2s“ und „475 Dateien · 32 MB“ (475 Dateien auf der Platte). „Ordner öffnen“ zeigt
  `public/` im Finder. „Auswählen“ mit einem Ordner aus drei Textdateien: Pfad in
  `project-prefs.json`, „Achtung: In diesem Ordner liegen 3 Dateien …“; „Jetzt bauen“ fragt „In „…“
  bauen?“, Escape lässt die Dateien liegen. „Zurücksetzen“ schreibt `"outputDir": ""`.
- **Testprojekt ohne index.md:** „Im Content-Ordner fehlt die index.md. …“ mit „Startseite anlegen →“,
  das Konfiguration ▸ Website öffnet, mit Rückweg-Leiste.

Zwei Befunde, behoben:

- **Ein beendeter fremder Server blieb in der Liste,** als „Projekt unbekannt … antwortet nicht“, bis
  zum nächsten Aktualisieren. Die Liste las sofort nach dem Signal neu, als der Kindprozess den Port
  noch hielt. Jetzt liest sie eine Sekunde später ein zweites Mal, wie schon bei eigenen Servern.
  Nachmessung: Liste leer. Der Fall selbst trat beim zweiten Versuch nicht wieder auf; der erste
  Durchlauf fand den Prozess dort schon nicht mehr.
- **„Zuletzt gebaut in 13 Sekunden“:** Übersicht und Vorschau & Build rechneten das Alter mit der Zeit
  des letzten 30-Sekunden-Takts. Neu gezeichnet zwischen zwei Takten, war ein eben gewählter Ordner
  „neuer als jetzt“. Jetzt zählt die Zeit des Zeichnens. Nachmessung: 15 Sekunden nach dem Öffnen
  eine Datei angelegt, Ordner gewählt: „vor 4 Sekunden“.

Nicht gemessen: „Im Browser öffnen“ (öffnet den Browser), eine Suche, die `ps` oder `lsof` nicht
beantworten (unvollständig oder unmöglich), und ein Beenden, das scheitert.

## Konfiguration an der App gemessen

Sechster Durchgang, am 2026-11-09, mit dem gui-test-Klon und dem Testprojekt aus „Übersicht an der
App gemessen“. Bild, Content-Ordner und Sprachdateien wurden am Testprojekt geändert; was im Klon
geändert wurde (Config, Sprachdateien), ist zurückgestellt.

- **Website:** Titel-Zusatz „ · Testseite“, Basis-URL „example.org/sub“, beide Schalter aus, ⌘S:
  `diff` zeigt genau `pageTitleSuffix`, `enableSPA: false`, `enablePopovers: false` und `baseUrl`.
  `locale: xx-XX` in der Datei: das Feld sagt „xx-XX (nicht im Projekt)“. Kaputtes YAML: „quartz.config.yaml
  konnte nicht gelesen werden.“ mit dem Grund, Speichern grau. Die Schalter und Felder haben keinen
  eigenen Titel, aber ein verknüpftes Beschriftungs-Element (`AXTitleUIElement`): VoiceOver liest sie
  mit Namen.
- **Content-Ordner (Testprojekt):** „Echter Ordner, 1 Dateien“ mit „Keine Startseite …“ und
  „Startseite anlegen…“. „Quelle ändern…“ auf einen Ordner mit zwei Notizen, „Verknüpfen“: `content`
  ist danach ein Link, der alte Ordner liegt unter `.quartz-gui/content-backups/<Zeit>/content`,
  `.gitignore` nennt `.quartz-gui/`; die Seite zeigt „Symbolischer Link, 2 Dateien“ und das Ziel.
  „Startseite anlegen…“ sagt, dass die Datei im verknüpften Ordner landet, und legt dort `index.md` mit
  Titel und Liste an; danach der Hinweis, dass die Liste ohne npm install die Ausschlussregeln nicht
  kennt. „Quelle ändern…“ mit „Kopieren“: echter Ordner mit den Dateien, der Link ist als
  `symlink.json` gesichert, der Vault unberührt. Link ins Leere: „(Ziel existiert nicht)“; ohne
  Ordner: „Kein Content-Ordner gefunden.“
- **Projektbild (Testprojekt):** wählen (128 × 128, „Liegt als quartz/static/icon.png im Projekt, 128 ×
  128 Pixel.“, `project-icon.json` mit `custom: true`), dunkles wählen (`customDark: true`), hell ersetzen
  (96 × 96), dunkles entfernen, hell entfernen (ohne ursprüngliches Bild ist `quartz/static` leer,
  `project-icon.json` weg). Favicon-Plugin ausgeschaltet: „Das Favicon-Plugin ist ausgeschaltet.“;
  Eintrag entfernt: „… nicht installiert.“; „Zu den Plugins“ öffnet Plugins. Im Klon: „Die Seite zeigt
  ein Bild, das nicht in QuartzHub gewählt wurde …“ und „Angezeigt im Kopfbereich: Eine Layout-Box …“.
- **Übersetzungen:** Reiter und Sprache bleiben über einen Seitenwechsel. Suche „callout.ti“ zeigt nur
  `components.callout.tip`, „zzqq“ „Keine Treffer.“ `readingTime` trägt „JS“; ein abgebrochenes
  Template ergibt beim Speichern den Fehler unter dem Eintrag, die Datei bleibt. Gesperrter Ordner: der
  Fehler beim Speichern, „1 ungespeichert“ bleibt. Sprachwechsel mit „1 ungespeichert“ verwirft ohne
  Frage, wie QuartzControl (`setEdits({})`). Testprojekt: „Keine Locale-Dateien gefunden …“.

Zwei Befunde, behoben:

- **Eine gesperrte Sprachdatei hieß „no such file or directory“.** `LocaleFiles.readText` warf bei
  jedem Lesefehler ENOENT, weil `FileManager.contents` keinen Grund nennt; Node, also QuartzControl,
  sagt EACCES. Jetzt liest es über `open` und reicht `errno` durch. Test `anUnreadableFileSaysWhy`
  (Gegenprobe: ohne den Fix scheitert er). Nachmessung: „Error: EACCES: permission denied, open '…'“.
- **Die Sprachauswahl hieß für VoiceOver doppelt** („Sprache der Website, Sprache der Website“): zum
  versteckten Titel kam ein eigenes Label. Das Label ist weg, nachgemessen: einmal.

## Plugins ▸ Installiert an der App gemessen

Siebter Durchgang, am 2026-11-09, am gui-test-Klon aus „Übersicht an der App gemessen“ (64 Plugins,
fünf eigene Frames), ohne Netz. Config, Lockfile, `.quartz/plugins`, `authored-frames` und die
`package.json` von `description` waren vorher gesichert und sind danach zurückgestellt (`cmp` gleich).
Ansagen mitgelesen über `kAXAnnouncementRequestedNotification`.

- **Liste:** „46 von 64 aktiv“; „Eigene Frames“ (5, „Frame“, „7 Bereiche“), „Sichtbare Komponenten“ je
  Position mit Rohschlüssel und Anzahl, nach `priority` (header 10–70, …), „Verarbeitung“ mit den
  Seitentypen und „Transformer, Filter & Emitter“ (25) nach `order`. Inaktive Zeilen blasser. Bei 1200 pt
  sind die Reiter ein Menü. Inspektor ohne Auswahl: Aktiv 46 von 64, 29, 30, 5.
- **Suche und Filter:** „Inaktiv“ „18 von 64 angezeigt“ mit „Solange gefiltert wird, ist das
  Umsortieren abgeschaltet.“; „Aktiv“ + „layout-box“ 7; „zzzq“ „Kein Plugin passt zu Filter und Suche.“
  Gefiltert: kein Nach oben/unten im Kontextmenü, Anordnen grau, keine Bedienungshilfe-Aktion.
- **Schalter:** „Plugin aktiv“ im Inspektor schreibt `enabled: false` (Snapshot `configChange`), der
  Schalter der Zeile stellt zurück; die Datei ist danach byte-gleich.
- **Umsortieren:** Kontextmenü „Nach oben“ an note-properties nummeriert afterBody in Zehnern
  (10 … 80); die Bedienungshilfe-Aktion „Nach unten: note-properties“ stellt zurück; Ziehen von
  quartz-forms unter note-properties schreibt 40/30/20 wie erwartet. Ansage „note-properties ist jetzt an
  Position 4 von 8.“
- **Platzierung:** `priority` 45 mit Return, `display` desktop-only, `groupOptions.grow` an: genau diese
  Zeilen in der Datei, „Gespeichert“ an Zeile und Inspektor, Ansage „Einstellungen von darkmode
  gespeichert.“ `condition` und `group` schnell nacheinander (Klick, tippen, Klick, tippen, Return):
  beide in der Datei. Snapshots `configChange` werden wie in QuartzControl in einem Zeitfenster
  zusammengefasst.
- **Optionen:** explorer: „Leer setzen“ schreibt `title: ""` („leer gesetzt“, „Zurücksetzen“ nimmt es
  heraus), Zurücksetzen von `folderClickBehavior` nimmt den Schlüssel heraus, das Feld zeigt „Vorgabe:
  link“. quartz-layout-box: Suche ab acht Optionen („byLang“ „Ein Treffer“, „zzzq“ „Keine Option passt
  zur Suche.“), „Selten gebraucht“, `file`/`dir` mit „wirkt nicht“ und dem Grund, Gruppen „2 · 1
  geändert“; „Sprache hinzufügen“ en schreibt `byLang: en: {}`, darin „wie oben“, „„en“ entfernen“
  nimmt es heraus. darkmode (ohne Schema): „Dieses Plugin hat keine Optionen.“; „Weitere Option
  eintragen“ `foo` = `42` (Zahl), `obj` = `{"a": 1}`, `mix` = `[1, "a", null]`; „Diese Option ist bereits
  gesetzt.“; die drei stehen unter „Unbekannte Schlüssel“; `mix` als Liste mit JSON-Feldern: ungültiges
  JSON „Kein gültiges JSON – nicht gespeichert.“, Datei unverändert; Eintrag nach unten, entfernen,
  hinzufügen. `description` ohne `optionSchema` und ohne `.d.ts`: „Das Plugin beschreibt seine Optionen
  nicht. Die Felder kommen aus seinen Vorgaben.“; kaputte `package.json`: „Die Beschreibung der Optionen
  konnte nicht gelesen werden: …“.
- **Entfernen:** roam über das Kontextmenü: „Plugin „roam“ wirklich entfernen? Vorher wird automatisch
  ein Snapshot angelegt.“, danach 63 Plugins, Snapshot `pluginChange` „@quartz-community/roam“. Während
  des Laufs sind Schalter und Wartung grau; die Abweisung „Während ein Plugin entfernt wird …“ ist so über
  diese Seite nicht auslösbar. Frame „drawing“: aus Config, Lockfile, `authored-frames` und
  `.quartz/plugins` weg.
- **Wartung:** ein verwaister Eintrag (Lockfile und Ordner, ohne Config-Eintrag): „Verwaiste
  Plugin-Ordner entfernen“ fragt, danach „Verwaiste Plugin-Ordner entfernt.“ (angesagt); Lockfile und
  Ordner sind danach gleich der Sicherung.
- **Config unlesbar:** „quartz.config.yaml konnte nicht gelesen werden.“ mit dem Grund.
- **Wo war ich:** Reiter Navigationen, Suche „search“, Filter Aktiv, Auswahl search, Platzierung offen;
  ⌘Q und Neustart mit Fensterwiederherstellung: alles wieder da.

Sechs Befunde, behoben:

- **Die Erklärungen unter den Gruppen endeten in „…“** (Eigene Frames, Verarbeitung, Wartung): Sie
  standen im Kopf des Abschnitts, der eine Zeile behält. Jetzt sind sie die erste Zeile des Abschnitts,
  nicht wählbar. Nachgemessen: ganz.
- **Geöffnet mit gespeicherter Suche, waren die Zeilen eine Zeile hoch** (nur der Name, ohne Quelle und
  Kurzangabe; die Wartungs-Erklärung angeschnitten), reproduzierbar mit Seitenwechsel; ohne Suche
  richtig. Die Liste wird neu aufgebaut, sobald die Config da ist. Nachgemessen: ganze Zeilen; Umsortieren
  und Ansagen danach unverändert.
- **Im mehrzeiligen Feld wurden Anführungszeichen typografisch**: `"b"` kam als „b“ an (kein JSON),
  `title="q"` im `html` von layout-box ebenso. `.autocorrectionDisabled()` half nicht (gemessen); beim
  Fokus werden an der Textansicht Anführungs-, Strich- und Textersetzung ausgeschaltet, wie im
  Code-Editor. Nachgemessen: `<b title="q">x</b> -- a` steht so in der Datei.
- **„Sprache hinzufügen | Schlüssel | Hinzufügen“ war im Inspektor gequetscht** („Sch“, „H…“). Jetzt
  kommen Feld und Button darunter, wenn die Breite nicht reicht. Dabei gefunden: schnell getipptes „fr“
  mit Return kam als „f“ an, weil die Aktion den Schlüssel aus dem letzten Zeichnen nahm; jetzt liest sie
  das Feld. Nachgemessen: `byLang: fr: {}`.
- **Ein Frame wurde ohne Snapshot gelöscht**, obwohl die Frage einen ankündigt; QuartzControls
  `deleteFrame` geht über `removePlugin` mit Snapshot. Die CLI-Anbindung der Frame-Befehle reicht ihn
  jetzt durch. Test `addAndRemoveTakeASnapshotFirstWhenAsked` (Gegenprobe: ohne den Fix scheitert er);
  nachgemessen: Snapshot `pluginChange` „frame-editorial“.
- **„… versteht QuartzControl nicht“** (Anzahl unverstandener Schema-Angaben) sagt jetzt QuartzHub.

Hell geprüft (Liste, Inspektor, die umbrechende Zeile). Nicht gemessen: „Repository auf GitHub öffnen“
(öffnet den Browser), „Keine Plugins installiert.“, der Satz „Wirkt nur, wenn …“ einer Schema-Bedingung
(gesehen nur der eigene Grund von layout-box) und die Abweisung während des Entfernens.

## Plugins ▸ Navigationen und die Vorschau an der App gemessen

Achter Durchgang, am 2026-11-09, am selben gui-test-Klon in 1200×800, ohne Netz; der Dev-Server lief
lokal auf Port 8080 und ist danach beendet. Für den leeren Zustand, „nicht platziert“ und den
Fassungshinweis wurden Config und `package.json` der Plugins vorübergehend geändert und danach
zurückgestellt (`cmp` gleich). quartz-forms ist im Klon ein Link auf das echte Repo: Dafür stand
während der Messung eine Kopie (`package.json`, `dist`, `types`) an seiner Stelle. Das Repo hat einmal
eine geänderte `package.json` gesehen und ist zurückgestellt (`git status` sauber).

- **Liste:** „2 Navigationen“, „Akkordeon #1 · Akkordeon · Linke Seitenleiste“, „Test #2 · Baum ·
  Rechte Seitenleiste“. Ohne `layout`-Block: „Akkordeon · nicht platziert“, im Inspektor „nicht
  platziert“. Aus: Abzeichen „aus“.
- **„Navigation aktiv“** schreibt `enabled: false`, noch einmal zurück; die Datei ist danach byte-gleich.
- **Optionen:** die Einstellungen der Variante oben („Einstellungen der Variante „Baum““), darunter die
  Gruppen Seitenauswahl, Ausblenden, Reihenfolge, Beschriftung und Symbole, Auf dem Smartphone,
  Technisches mit Anzahl und „· n geändert“. `persistState` aus und an: eine Zeile, danach byte-gleich.
- **„wirkt nicht“:** bei „Test #2“ (Baum) stehen `align`, `trigger`, `chevrons`, `folderClick`,
  `persistState` mit „wirkt nicht“ und dem Satz „Wirkt nur bei den Varianten …“, bei `chevrons` und
  `persistState` mit „Bei „Baum“ nur, wenn auf dem Smartphone „Akkordeon“ gewählt ist.“ Mit `mobile:
  accordion` in der Gruppe „Auf dem Smartphone“ fällt „wirkt nicht“ bei den beiden weg; Zurücksetzen nimmt
  den Schlüssel heraus, die Datei ist byte-gleich.
- **„Auf der Bühne zeigen“:** Layout ▸ Komponenten mit „Zurück zu „Plugins › Navigationen““ und
  „quartz-navigations #2“ (bzw. #1) im Inspektor.
- **Anlegen, Duplizieren, Entfernen:** „Neue Navigation“ ▸ Leiste: „Leiste #3 · Leiste · Kopfbereich“
  (`nav-bar`, Priorität 80); Duplizieren nummeriert den Kopfbereich neu; Entfernen fragt „Navigation
  „Leiste #4“ entfernen?“. Angesagt: „Navigation „Leiste“ angelegt, im Bereich Kopfbereich.“, „„Leiste
  #3“ dupliziert.“, „„Leiste #4“ entfernt.“
- **Nicht installiert** (Config ohne Einträge): „quartz-navigations ist nicht installiert“ mit dem
  Verweis auf den Marktplatz.
- **Andere Fassung:** mit `version` und `quartz.version` auf 0.9.9 sagen alle vier Editor-Reiter „Dieser
  Editor kennt quartz-navigations 0.4.2 (quartz-layout-box 0.4.2, quartz-multilanguage 0.3.0,
  quartz-forms 0.6.0), installiert ist 0.9.9. Angaben können deshalb abweichen.“ Die Fassung kommt wie in
  QuartzControl zuerst aus `quartz.version`.
- **Vorschau:** „Vorschau starten“ zeigt „Der Dev-Server startet…“ und „Vorschau beenden“, dann die
  Website mit „Gerendert mit 1280 px Breite, gezeigt mit 52 %.“ und „Markiert: „Akkordeon #1“.“ Tablet
  901 px (74 %), Mobil 390 px (100 %) mit „„Akkordeon #1“ steht auf dieser Seite, ist in dieser Ansicht
  aber nicht zu sehen (etwa ausgeblendet oder in einer Schublade).“ (angesagt). Seite
  `animation/view-transitions` mit Return lädt sie, die Markierung folgt; „Vorschau neu laden“ holt sie
  noch einmal (zweiter Abruf im Server-Log). Mit Remote-Dev-Host `example.invalid` (Server mit
  `--remoteDevHost example.invalid`): „Der Dev-Server läuft über einen entfernten Host und lässt sich
  hier nicht einbetten. …“, ohne „Vorschau neu laden“. „Vorschau beenden“: Port frei, „… und der läuft
  gerade nicht.“

Vier Befunde, behoben:

- **Eine Gruppe der Optionen klappte nur über ihren Pfeil auf**; ein Klick auf Titel oder Anzahl tat
  nichts. In QuartzControl ist das ganze Band ein Button (`FoldBox`). Nachgemessen: Titel öffnet, Anzahl
  schließt.
- **„Auf der Bühne zeigen“ wählte beim ersten Besuch von Layout nichts**: der Inspektor blieb bei „Wähle
  eine Komponente aus.“ Die Seite schrieb die Auswahl beim Erscheinen, ihr Body las sie aber nie, nur der
  Inspektor-Abschluss in `PageScaffold`; der blieb auf dem alten Wert. Mit einem Protokoll-`onChange`
  verschwand der Fehler, weil der Body den Wert dann las. Jetzt liest ihn der Body und reicht ihn weiter.
  Vorher drei von drei Kaltstarts ohne Auswahl, nachher drei von drei mit; Wählen auf der Bühne
  unverändert.
- **Der leere Zustand „nicht installiert“ war so schmal wie sein Text**; der Reiter-Wähler darüber
  rückte nach links. Jetzt füllt er die Spalte.
- **Der Satz unter der Vorschau verlor seine zweite Zeile** an der Fensterkante (1200×800, Mobil): Für
  die Website waren 240 pt fest. Jetzt bekommt der Satz zuerst Platz, die Website den Rest bis 160 pt.
  Nachgemessen: ganz.

Hell geprüft (Liste, Inspektor mit „wirkt nicht“). Nicht gemessen: der Sprung der Vorschau auf eine Seite
mit dem Eintrag und „Eigene Klasse vergeben“; beide gibt es nur auf Reitern, deren Einträge Seiten kennen
oder keine eigene Klasse haben (Zusätzliche Inhalte, Formulare).

## Plugins ▸ Zusätzliche Inhalte an der App gemessen

Neunter Durchgang, am 2026-11-09, am selben gui-test-Klon in 1200×800, ohne Netz; der Dev-Server lief
lokal auf Port 8080 und ist danach beendet. `quartz/static` und die Config waren gesichert und sind
zurückgestellt (`diff -r` und `cmp` gleich). Für die Fehlerfälle wurde die Config vorübergehend
geändert, für „Konfiguration nicht schreibbar“ der Projektordner des Klons kurz auf 555 gesetzt. Eine
leere Testdatei (`notiz-neu.md` aus dem Klon) liegt im Papierkorb des Macs.

- **Liste:** „7 Boxen“, „Text · Linke Seitenleiste · Nur Desktop“, „Datei
  quartz/static/snippets/sidebar-note.md · …“, „Text · Nach dem Inhalt · Nur Mobil“. Ohne `layout`:
  „Text · nicht platziert“, im Inspektor „nicht platziert“. „Box aktiv“ aus: Abzeichen „aus“ und
  `enabled: false`; zurück, die Datei ist byte-gleich.
- **Wo das Plugin abbricht** (installiert 0.4.2, ein Wert, der kein Text ist): in der Liste „Fehler:
  „html“ ohne Wert · Text · …“, im Inspektor „„html“ hat keinen Wert, und quartz-layout-box bricht daran
  mit einem Fehler ab. …“, für `byLang.en` „Für en hat „html“ keinen Wert …“. Ein `html` mit eigenem
  Text in `byLang.en` einer Datei-Box: „Für en gilt eine eigene Angabe unter „Je Sprache und Seite“ …“,
  und `sidebar-note.en.md` steht danach „von keiner Box benutzt“.
- **Snippet-Feld:** die Dateiwahl schreibt `file: import-note.html`, die Liste zieht mit. „Neu“ legt
  `neu-schnipsel.md` an (0 Byte), wählt sie und öffnet den Editor. „Importieren…“ mit einem Namen, den
  es gibt: „„import-note.html“ gibt es in quartz/static/snippets schon. Ersetzen?“ mit „Vorhandene
  verwenden“, „Ersetzen“, „Abbrechen“; „Vorhandene verwenden“ wählt die Datei. Getippt zeigt der Editor
  „Ungespeichert“; „Schließen“ fragt „Änderungen an „neu-schnipsel.md“ verwerfen?“, „Abbrechen“ behält
  den Text, „Verwerfen“ lässt die Datei bei 0 Byte.
- **„Bild einfügen…“** mit einem Bild, das es gibt: Frage, „Vorhandene verwenden“ setzt `<img
  src="{{root}}/static/images/testbild.png" alt="">` ein und speichert. Eine SVG-Datei: „Die SVG-Datei
  als Code einfügen?“, „Als Code einfügen“ setzt `<svg … class="svg-kreis">` ohne `onload` und
  `<script>` ein, darunter „2 Stellen aus dem SVG-Code entfernt, …“. Das Kopieren eines neuen Bilds lief
  über „Bild hinzufügen“ (derselbe Kern-Aufruf), nicht über das Feld.
- **Dateien:** „Neue Datei“ legt `testnotiz.md` an; mit einem vergebenen Namen kommt dieselbe Frage,
  „Abbrechen“ lässt alles, wie es war. „Datei hinzufügen“ kopiert `import-note.html` byte-gleich,
  angesagt „„import-note.html“ hinzugefügt.“ „Bild hinzufügen“ legt `quartz/static/images` an (vorher
  „Den Ordner gibt es noch nicht; die erste Datei legt ihn an.“), ein zweites Mal kommt die Frage.
  Umbenennen auf einen vergebenen Namen: „„sidebar-note.md“ gibt es in diesem Ordner schon. …“; sonst
  „„testnotiz.md“ heißt jetzt „notiz-neu.md“.“ Ein Bild, das eine Box zeigt, fragt vorher („Benutzt von
  Über diese Website. Diese Verweise stehen im Text, QuartzHub ändert sie nicht. …“), danach steht es
  „von keiner Box benutzt“. Papierkorb: „Benutzt von Über dieses Handbuch. Dort fehlt die Datei danach.“
  bei einer benutzten Datei, ohne den Satz bei einer unbenutzten; angesagt „… liegt im Papierkorb.“
  Mit nicht schreibbarer Config heißt die umbenannte Datei wieder wie vorher: „„import-x.html“ heißt
  wieder „import-note.html“: … (Meldung oben).“ „renameStuck“ (auch das Zurückbenennen scheitert) ist
  nicht ausgelöst.
- **Projektbild:** `icon.png` und `icon-dark.png` mit `{{root}}/static/icon.png`, Schloss und „benutzt von
  mark“, ohne Umbenennen und Papierkorb.
- **Ordner:** `images` als Verknüpfung: „Der Ordner liegt hinter einer Verknüpfung. Lesen funktioniert,
  QuartzHub ändert hier nichts.“, ohne Buttons. Ein `dir: ../aussen`: „QuartzHub liest und schreibt in
  diesem Ordner nicht.“
- **„Auf der Bühne zeigen“** nach einem Kaltstart: Layout ▸ Komponenten mit „quartz-layout-box #2“ im
  Inspektor, der Rückweg führt auf den Reiter mit derselben Box. „Alle Optionen in der Plugin-Liste“:
  Installiert mit „quartz-layout-box #2“, zurück ebenso.
- **Vorschau:** „Über diese Website“ und „Über dieses Handbuch“ teilen `layout-box-note`: „„Über diese
  Website“ teilt seine CSS-Klasse mit anderen Einträgen. Markiert ist jeder davon, auf dieser Seite 2.“
  „Eigene Klasse vergeben“ schreibt `className: layout-box-note layout-box-ueber-diese-website`, angesagt
  „… hat jetzt die Klasse layout-box-ueber-diese-website.“, danach „Markiert: „Über diese Website“.“ Auf
  einer 404-Seite: „„Weiterlesen“ kommt auf dieser Seite nicht vor.“ Der Sprung zu einer Seite mit dem
  Eintrag kommt hier nicht: Nur Formulare gibt der Vorschau die Seiten eines Eintrags mit (`pages:`).

Sieben Befunde, behoben:

- **Der Hinweis nannte eine Gruppe, die es nicht gibt:** „Je Seite und Sprache“; quartz-layout-box nennt
  sie „Je Sprache und Seite“. Und die Bild-Frage nannte „Vorhandenes verwenden“ neben dem Button
  „Vorhandene verwenden“. Beides kam so aus QuartzControl 1.3.
- **Die Bild-Frage unter der Liste nannte den Ordner doppelt:** „„images/testbild.png“ gibt es in
  quartz/static/images schon“ (in QuartzControl ebenso). Jetzt „„testbild.png“ gibt es in …“.
- **Ein Snippet aus dem Feld fehlte unter „Dateien“:** „Neu“ und „Importieren…“ in der Box schreiben die
  Datei und nennen sie, die Liste darunter las aber nur beim eigenen Tun neu. Jetzt gehören die Dateien
  der Boxen zu ihrem Schlüssel; nachgemessen mit `fokus-test.md`, „benutzt von Über dieses Handbuch“.
- **Die Zeile „Neu“ zerfiel im Inspektor:** „Name des neuen Snippets“ stand über drei Zeilen neben dem
  Feld, das Feld zeigte „z. B. hinw“. Der Fokus kam nie im Feld an; was man tippte, ging in die Suche
  der Optionen oder ins Leere (auch unter „Dateien“). Jetzt ist das Etikett nur für VoiceOver, wo die
  Zeile nicht passt, steht der Name über Format und Button, und der Fokus wird einen Takt später
  gesetzt. Nachgemessen an beiden Stellen.
- **`quartz/static/images` als Datei** zeigte „Der Vorgang konnte nicht abgeschlossen werden.
  (QuartzHubCore.NodeFileError-Fehler 1.)“. `NodeFileError` ist jetzt ein `LocalizedError` und liest
  sich wie in QuartzControl: „Error: ENOTDIR: not a directory, scandir '…/quartz/static/images'“. Wie
  dort leert der Fehler die ganze Liste der Dateien.
- **Der leere Zustand „nicht installiert“** war so schmal wie sein Text, wie bei Navigationen.
- **Der Satz neben „Eigene Klasse vergeben“** brach nach einer Zeile ab („Markiert ist jeder…“): Die
  Vorschau bekommt hier bei 1200×800 nur ihre 310 pt, die Website hielt 160 davon. Jetzt gibt sie bis
  120 pt nach. Eine größere Vorschau (360 pt) ließ von der Liste der Boxen eine Zeile; verworfen.
  Nachgemessen: zwei Zeilen, ganz.

Hell geprüft (Liste, Inspektor einer Datei-Box, Dateien). Nebenbei, nicht behoben: Nach „Eigene Klasse
vergeben“ sagt die Vorschau vor dem Neubau kurz „„Über diese Website“ kommt auf dieser Seite nicht vor.“
an. Die Frage vor dem Umbenennen eines benutzten Bilds hat drei Sätze. Die Meldung bei nicht
schreibbarer Config ist Nodes Text („Error: EACCES: permission denied, open '…'“), wie die schon
gesammelten Parser-Meldungen.

## Plugins ▸ Mehrsprachigkeit an der App gemessen

Zehnter Durchgang, am 2026-11-09, am selben gui-test-Klon in 1200×800, ohne Netz. Config und die
`package.json` von quartz-multilanguage (im Klon ein Ordner, kein Link) waren für die Hinweise
vorübergehend geändert und sind zurückgestellt (`cmp` gleich).

- **Kopf und Liste:** „quartz-multilanguage“ mit „Eingeschaltet“ schreibt `enabled: true`, zurück
  byte-gleich. „2 Sprachen“, „Deutsch · de · de-DE“ mit „Standard“, „English · en · en-US“.
- **Standardsprache:** bei English eingeschaltet schreibt `defaultLanguage: en`, angesagt „English ist
  jetzt die Standardsprache.“; das Abzeichen wandert, bei English steht dann „Um das abzugeben, mache
  eine andere Sprache zur Standardsprache.“
- **Veröffentlichen:** Deutsch aus schreibt `publishLanguages: [en]`, Abzeichen „nicht
  veröffentlicht“. Bei English steht „Die einzige veröffentlichte Sprache bleibt aktiv.“; ein Klick auf
  den Schalter ändert nichts (`cmp` gleich).
- **Reihenfolge:** die Bedienungshilfe-Aktion „Nach oben: English“, das Kontextmenü „Nach oben“ und
  Ziehen mit der Maus tauschen die Einträge, je angesagt („English steht jetzt an Stelle 1 von 2.“);
  hin und zurück ist die Datei byte-gleich.
- **Einstellungen:** sechs Bereiche mit ihrer Zeile („Erkennung: Ordner, Suffix, Frontmatter“,
  „Aufklappmenü · Eigenname“, „hreflang an · og:locale an“ …). Ohne Auswahl zeigt der Inspektor den
  Überblick (Sprachen, Standardsprache, Veröffentlicht „alle“, Erkennung).
- **Sprachwechsler:** „Steht im Bereich Kopfbereich.“; ohne `layout` „Steht noch nirgends auf der
  Seite.“ „Auf der Bühne zeigen“ wählt quartz-multilanguage in Layout ▸ Komponenten, der Rückweg führt
  auf denselben Bereich. „Alle Optionen“ wählt den Eintrag unter Installiert.
- **Hinweise:** `defaultLanguage: xx`: „Die Standardsprache „xx“ ist keine der Sprachen. Das Plugin
  nimmt deshalb die erste, Deutsch.“ Zwei Einträge: „Die Konfiguration nennt quartz-multilanguage 2-mal.
  …“ Eine unlesbare `package.json`: „Die Beschreibung der Optionen konnte nicht gelesen werden: …“ und
  „Ohne die Beschreibung des Plugins gibt es keine Gliederung. …“. Ohne `configSchema`, aber mit den
  Typ-Dateien, gibt es nur den Bereich „Weitere Optionen“ und keinen Hinweis; so auch QuartzControl
  (`!schema`).
- **Nicht installiert:** „quartz-multilanguage ist nicht installiert“ mit Verweis auf den Marktplatz.

Ein Befund, behoben: Der leere Zustand war so schmal wie sein Text, wie bei Navigationen und
Zusätzliche Inhalte; der Reiter-Wähler steht jetzt wieder in der Mitte. Hell geprüft (Liste, Inspektor
einer Sprache). Die Vorschau dieses Reiters ist dieselbe wie auf den anderen.

## Plugins ▸ Formulare an der App gemessen

Elfter Durchgang, am 2026-11-09, am selben gui-test-Klon in 1200×800, ohne Netz. quartz-forms ist
im Klon ein Link auf das echte Repo `~/Development/quartz-forms`; für die Messung zeigten Link,
`source` und Lock auf eine Kopie im Scratchpad (Ordnername `quartz-forms`: unter einem anderen Namen
hält der Reiter das Plugin für nicht installiert, die Kennung kommt aus dem Ordner). Danach Config und
Lock aus der Sicherung (`cmp` gleich), der Link wieder auf das Repo, dessen `git status` leer blieb.
Geheimnisse nur mit `-QHMemorySecrets`; Ziele gibt es im Testprofil keine, „Relay hochladen“ war
gesperrt und wurde nicht gedrückt. Unter `content/` wurde nichts geschrieben. Testschlüssel mit gpg
in einem eigenen Wegwerf-Schlüsselbund, danach gelöscht.

- **Kopf und Liste:** „Eingeschaltet“ schreibt `enabled: false` und zurück; „Alle Optionen“ öffnet
  „Installiert“ mit quartz-forms, der Rückweg behält die Auswahl. Abzeichen „Layout“, „anonym“,
  „2 Probleme“; zwei Einträge von Hand: „Die Konfiguration nennt quartz-forms 2-mal. …“.
- **Allgemein und Versand:** Titel, Betreff, Text je Sprache (`title: {de: …, en: …}`),
  „Zu einer Seite wechseln“ mit Vorschlägen und „Keine Seite der Website hat diesen Slug. …“, eigener
  Versandweg endpoint (format wirkt dann), „Neuer Empfänger …“ mit „@example.“-Warnung.
- **Felder:** Skala, Eine Wahl, Einwilligung, Schlüssel des Besuchers (ein zweites gesperrt, die Hilfe
  nennt den Grund). Bedingung auf die Skala; nach max 3 „„5“ (gibt es dort nicht)“, über der Skala
  „„bewertung“ (steht nicht davor)“. Umsortieren über Kontextmenü und Bedienungshilfe-Aktion,
  angesagt „„Eine Wahl“ steht jetzt an Stelle 3 von 3.“ Fassung 0.3.0 (nur die Versionsnummer der
  Kopie): „Breite, Anordnung, Bedingungen und Seitenumbrüche gibt es ab quartz-forms 0.4.0 …“. Ohne
  Felder: „Das Formular hat keine Felder. Ohne Feld bricht der Build ab.“
- **Schlüssel:** aus einer Datei nach `quartz-forms/keys/probe.asc`, ein privater abgewiesen, bevor
  etwas geschrieben ist, dieselbe Datei erneut fragt „… ersetzen?“; „läuft ab am 2027-01-15“,
  „verschlüsselt für: kontakt“; ein kaputter Block „Nicht übernommen: …“; ohne `dist/cli.js`
  „Konnte nicht geprüft werden: …“.
- **Texte:** Suche, Ersatzsprache („Für „fr“ hat quartz-forms keinen eigenen Wortlaut; grau steht der
  aus „en-US“.“, fr nur mit eingeschaltetem quartz-multilanguage), mehrere Einträge (de, de-DE),
  unbekannter Text als Hinweis des Plugins. Die ältere Fassung lässt sich mit der Kopie nicht
  nachstellen: ihr Code liefert die Texte trotz Versionsnummer.
- **Relay:** Unterordner „..“ abgewiesen; Absender und „https://quartzmac.example.net eintragen“ in
  `.quartz-gui/forms-relay.json`; Adressen und Captcha-Secret gespeichert, ersetzt, entfernt
  (`relay-secrets.json` nur mit Namen); sendmail, Zähler-Ordner, 0644, `-f`; „Neues Secret erzeugen“
  mit Rückfrage; „Noch nicht bereit: Kein Ziel gewählt. Kein Absender. …“; als Ordner gespeichert
  (send.php, config.php, config.generated.php, counters/), mit Problemen abgewiesen.
- **Vorschau:** „Zeigen“ und der Sprung von der Startseite auf /kontakt; „Neu suchen“.

Zehn Befunde, behoben:

1. Ein Teil im Inspektor klappte nur am Pfeil auf, in QuartzControl über die ganze Kopfzeile. Jetzt
   faltet die Kopfzeile.
2. Farbige Abzeichen blieben auf einer ausgewählten Zeile in ihrer Farbe: „Layout“ grün auf Blau, hell
   kaum zu lesen. `WordBadge` nimmt die Farbe jetzt als `tint` und lässt sie auf einer Auswahl weg
   (alle 13 Aufrufer).
3. Nach Return in „Zielseite“ blieb „Keine passende Seite“ stehen, solange das Feld den Fokus hielt,
   und verdeckte, dass der Build abbricht. Der Satz gilt nur noch beim Tippen.
4. Wählte man ein Formular, wurde der Inspektor 22 pt breiter und die Mitte sprang: „Dank anzeigen |
   Zu einer Seite wechseln“ ist 282 pt breit. Wo die Segmente nicht passen, steht ein Menü
   (Optionsfelder zeigten in der Form nur eine der zwei Möglichkeiten).
5. Die Adresse von send.php stand als „quartz-mac.bor-kel.net“ da, ein Empfänger als „probe-empf“:
   Text trennt nach der Sprache der Oberfläche. `verbatimLineBreaks()` setzt die Satzsprache „zxx“
   (kein sprachlicher Inhalt), dann bricht die Zeile ohne Bindestrich; nebeneinander gerendert
   verglichen. Der Name hat dazu Vorrang vor den Abzeichen.
6. Der Hinweis zum Unterordner blieb, wenn man wieder den gespeicherten Wert eintippte: `CommitField`
   schreibt dann nichts. Es meldet das jetzt (`revert`). QuartzControl hat denselben Fehler
   (`DraftInput` ruft `onCommit` nur bei einer Änderung); nicht kritisch, nur notiert.
7. „Adresse für … gespeichert.“ und „Captcha-Secret gespeichert.“ standen nur da; in QuartzControl
   ist die Zeile eine Statusmeldung und wird vorgelesen. Jetzt beim Speichern angesagt.
8. Der leere Zustand „nicht installiert“ war so schmal wie sein Text, wie auf den anderen Reitern.
9. Das Seitenfeld der Vorschau hatte keinen Namen, nur den Platzhalter; gefüllt las VoiceOver
   „kontakt, Textfeld“. Gilt für alle Reiter mit Vorschau.
10. Nach dem Sprung zu einer Seite mit dem Formular wurde „„Umfrage“ kommt auf dieser Seite nicht
    vor.“ angesagt, dann „Markiert“: quartz-forms baut das Formular erst per Skript, der erste Bericht
    der Seite findet es noch nicht. Der Satz unter der Vorschau wird jetzt erst angesagt, wenn er
    sich 0,8 s gehalten hat. Das war auch der Nebenbefund nach „Eigene Klasse vergeben“.

Kein Befund, aber beim Messen gelernt: Entfernen-Buttons per Bedienungshilfe gedrückt, während eine
Rückfrage offen war, stellten die Rückfragen in eine Warteschlange, und jede spätere Bestätigung galt
einer älteren mit dem alten Feldstand. Mit Maus oder Tastatur geht das nicht, die Rückfrage sperrt das
Fenster.

Offen geblieben (die Zeilen stehen weiter auf `gebaut`): der Grund bei nicht gebauten Seiten unter
„Einbinden“ (bräuchte eine Seite unter `content/`), die ältere Fassung bei den Texten, Ziel und
rsync beim Unterordner und der rsync-Konflikt (kein Ziel im Testprofil), Captcha-Secrets je
Formular, „Noch nicht bereit“ mit Konflikt oder ohne verschlüsselte Ablage.

Nebenbei aufgefallen, nicht behoben: Ein Reiterwechsel liest die Config nicht neu, die Prüfung des
Plugins aber schon; nach einer Änderung von außen zeigten Hinweise und Editor kurz verschiedene
Stände. „Ein eigener Text“ hängt als Satzteil am Hinweis der Texte (so auch QuartzControl). Der
Platzhalter „neue Adresse, ersetzt die gespeicherte“ ist im Inspektor abgeschnitten. Getippte „-----“
werden im Feld „Öffentlicher Schlüssel im Textformat“ zu Geviertstrichen (gehört zu den Ersetzungen in
Texteditoren; eingefügter Text wird nicht ersetzt). Ist der Eintrag des Relays im Schlüsselbund weg,
scheitert jedes Speichern mit „Die gespeicherten Zugangsdaten fehlen …“, und „Neues Secret erzeugen“
hilft nicht; der Satz verweist auf Einstellungen ▸ Zugänge (ob das Relay dort zu heilen ist, nicht
geprüft). „Geändert“ steht
auch an Werten, die der Vorgabe gleichen, aber in der Config stehen (frontmatterKey `form`). Andere
Monospace-Namen und -Pfade der App können ebenso getrennt werden; geprüft ist nur dieser Reiter.

## Updates, Snapshots und Git-Sync an der App gemessen

Zwölfter Durchgang, am 2026-11-09, an den Wegwerf-Projekten aus Phase 4 in 1200×800, ohne Netz
(`-QHNoUpdateCheck`): `upd` (zwei Plugin-Repos über `file://`) für Updates und Snapshots, die Kopie
`sync` mit einem lokalen Bare-Repository als origin (`pre-receive` wartet 8 s) für Git-Sync. Von den 18
Zeilen dieser drei Seiten, die noch `gebaut` hießen, sind 16 gemessen; alles in Dunkel und Hell. Beide Projekte stehen danach wieder wie vorher (Notiz,
Lock-Datei, Snapshot-Speicher, HEAD und Remote-Branch, `content` ein echter Ordner).

- **Updates:** Ohne Update-Notiz sagt der Kern „Nicht prüfbar“ (grau, „Installiert: — · Neueste
  Version: —“), „Update durchführen“ bleibt an wie in QuartzControl. „Erneut prüfen“ liest neu: Aus
  „Nicht abgeschlossen“ wurde nach dem Wegräumen der Notiz „Nicht prüfbar“, nach Leeren von `plugins`
  in der Lock-Datei kam „Keine über den Marktplatz oder per Kommandozeile hinzugefügten Plugins
  gefunden.“ Nicht gemessen: ein zweiter Lauf neben einem laufenden; ohne Netz hält ein Lauf am Fetch
  sofort an.
- **Snapshots:** Ohne Speicher „Snapshots (0)“ und „Noch keine Snapshots. …“, und das Ansehen legt
  keinen an. „Content-Ordner mitsichern“ aus schreibt `includeContent: false`, der Snapshot danach hat
  kein `content/index.md`; an, und der nächste hat es. Ohne Content-Ordner ist der Schalter gesperrt
  und lesbar mit „Es gibt keinen Content-Ordner, den man mitsichern könnte.“ Ein eben angelegter
  Snapshot: „Keine Unterschiede zum heutigen Stand.“ Der Inspektor ohne Auswahl: „2, davon 2 von
  dir“, Neuester, Ältester, „wird mitgesichert“. Entwurf und offener Snapshot überstehen den Weg über
  Updates.
- **Git-Sync:** Letzter Commit mit Autor und Zeit, der Erklärsatz mit „v5“, „vorgemerkt“ nach
  `git add`. 430 neue Dateien: „519 lokale Änderungen“, 500 Zeilen und „… und 19 weitere“ (ein neuer
  Ordner zählt als ein Eintrag, wie `git status` ohne `-uall`). Mit einem GitHub-origin der Link „Auf
  GitHub öffnen“, nicht geklickt. „Aktualisieren“ liest ohne Fetch neu. „Push + Pull“ ohne Commit
  holte einen Remote-Commit von `v5` und pushte den Branch, die lokalen Änderungen blieben. Mit
  `content` als Link auf eine Wegwerf-Kopie und Commit: „Erfolgreich.“, im Remote die Notizen als
  Dateien, danach wieder der Link, die Kopie unverändert (`diff -r`).

Kein Befund an QuartzHub; was auffiel, verhält sich in QuartzControl genauso (gegen dessen Code
gelesen):

- **Wiederherstellen löscht Notizen, die ein älterer Snapshot nicht kannte.** Ein Snapshot von
  „mitsichern“ aus, später wieder an, dann „Alles wiederherstellen“ aus dem alten: Der Vergleich nennt
  `content/index.md` „seitdem neu“, und `read-tree -u --reset` löschte den ganzen Content-Ordner.
  Die Frage sagt „Dateien, die es damals nicht gab, werden dabei gelöscht“, und der Snapshot „Vor
  Wiederherstellung“ holte ihn zurück; dass damit die Notizen gemeint sind, sagt sie nicht.
- **Ein Content-Ordner als Link zählt in Git-Sync jede Notiz als gelöscht**, weil git dem Link nicht
  folgt: vor dem Sync 139 statt 89 Änderungen, danach 229, und „Alle 229 lokalen Änderungen werden in
  einem Commit zusammengefasst“ stimmt nicht.
- „Kein Textunterschied (z. B. eine Binärdatei).“ erscheint bei einer Binärdatei nicht: git schreibt
  „Binary files a/probe.bin and b/probe.bin differ“, und das Sheet zeigt diese Zeile.

Eine Abweichung ohne Entscheidung: Ohne hinzugefügte Plugins fehlt auf Updates „Alle aktualisieren“;
in QuartzControl steht der Button grau da.

## Layout an der App gemessen

Dreizehnter Durchgang, am 2026-11-10, an der Layout-Kopie aus Phase 4 (`layout/proj`, APFS-Kopie
von gui-test mit echtem Content-Ordner) in 1400×860, ohne Netz. Config, Lock, `authored-frames` und
`layout-breakpoints.json` vorher gesichert und danach zurückgelegt (`cmp` und `diff -r` gleich).
Gezogen wurde mit synthetischen Mausereignissen: SwiftUIs `draggable` startet erst mit einer
Ereignisquelle `hidSystemState`, Klickzustand 1, einigen kleinen Anfangsschritten und Verweilen
am Ziel (`drag3.swift` im Scratchpad); ohne das kam kein Zug zustande. Für den Neustart-Hinweis lief
der Dev-Server der Kopie kurz (über die App gestartet und gestoppt).

- **Seite und Übersicht:** Reiter, Seitentyp und Auswahl überstehen den Weg über die Seitenleiste.
  „darkmode“ in der Tabelle öffnet die Bühne mit darkmode im Inspektor, der Frame-Chip „editorial“
  den Frame-Editor mit Rückweg. Ohne `template` für Canvas-Seiten zeigt die Spalte den Frame
  „canvas“ des Plugins und „?“ in den Zellen; Excalidraw liegt unter `.quartz/plugins` und zählt,
  wie in QuartzControl, nicht. Die Tabelle scrollt seitlich bis „404-Seite“.
- **Bühne:** Desktop, Tablet (rechte Leiste unter dem Inhalt), Mobil (einspaltig, „Nur Desktop“
  gestrichelt). Aus dem Vorrat ein Duplikat und ein Einschalten, in den Vorrat ein Ausschalten und
  ein entferntes Duplikat, jedes angesagt. Inspektor: „Nur Mobil“, eine eigene Bedingung, Gruppe
  mit ihren Optionen, Optionen des Plugins, „In den Vorrat legen“ mit dem Satz für ein ganzes Plugin,
  „Einschalten“ (ans Ende, wie QuartzControl), „Duplizieren“ und „Duplikat entfernen“. Flex-Gruppe
  angelegt und eingestellt. Seitentyp: Frame wählen, „Minimal“ nennt die fehlenden Positionen,
  „Anpassung entfernen“, ein toter Ausschluss mit Hinweis. „Leer: hierher ziehen“ in einer
  geleerten Leiste.
- **Frames:** Maße, Ausrichtung, Spur- und Zeilengrößen, „Spurgrößen zurücksetzen“, „Auf Tablet
  kopieren“, benannte Grid-Lines, neue Breakpoint-Breiten (alle fünf Frames neu geschrieben).
  Bereich: Name, Belegung, „Eigener Bereich“, eine überschneidende Spanne abgewiesen, „Sichtbar auf
  Desktop“ aus, „Aus Raster lösen“, aus der Liste auf eine Zelle, ein Bereich mit Spanne 3 auf die
  letzte Spalte gekürzt und angesagt, auf einen belegten Platz abgewiesen und angesagt, löschen mit
  Rückfrage. Nicht gemessen: Frame anlegen, anpassen, duplizieren und löschen; das läuft über
  `quartz plugin add/remove`.

Fünf Befunde, behoben:

1. **Ablagefläche zu klein.** In einer Spalte mit wenigen Chips nahm die leere Fläche darunter nichts
   an; QuartzControl macht die ganze Fläche unter dem Namen zum Ziel (`flex-1`, dort mit Messung).
   Jetzt füllt die Ablage ihren Kasten.
2. **„bei left abgelegt“.** Ein Bereich ohne Gruppe hieß in der Ansage mit dem Namen aus dem Frame;
   QuartzControl sagt die Position („bei Linke Seitenleiste abgelegt.“), nur ein Bereich mit eigener
   Gruppe heißt nach sich.
3. **Flex-Gruppen ohne Beschriftung.** Abstand und Priorität standen als „0.75rem“ und „10“ da; ein
   `TextField` außerhalb eines `Form` zeigt seinen Titel nicht. Jetzt „Abstand“ und „Priorität“ davor.
4. **Rohe Werte für VoiceOver.** Ein Chip las „all“ und „desktop-only“ vor, die Bedingung und „aus“
   gar nicht, und die Gruppe hing so an „Ausgeblendet auf: 404-Seite“, dass „custom-8“ wie ein
   weiterer Seitentyp klang. Jetzt „Nur Desktop“, die Bedingung, „aus“ und „Flex-Gruppe „custom-8““,
   auf der Bühne und in der Zusammenfassung.
5. **Neustart-Hinweis ohne Server.** Nach jedem Speichern eines bestehenden Frames stand „Der
   laufende Dev-Server zeigt die Änderung erst nach einem Neustart.“ in der Symbolleiste, ohne
   Abstand an „Gespeichert“, auch ohne laufenden Server; ein Neustart wurde nicht angeboten. Jetzt
   QuartzControls `DevServerRestartHint` (`App/Components/DevServerRestartHint.swift`): nur mit
   laufendem Server, mit „Dev-Server neu starten“, im Reiter Frames; auch nach den Breakpoints. Die
   frühere Zeile „anders“ ist damit gemessen.

Nebenbei, nicht behoben (QuartzControl verhält sich gleich, gegen dessen Code gelesen):

- „Duplizieren“ im Inspektor und „Auf Tablet kopieren“ werden nicht angesagt.
- Der rote Satz einer abgewiesenen Ablage steht oben über dem Editor, außer Sicht, während man unten
  am Raster arbeitet; angesagt wird er.
- Nach den Breakpoints steht oben noch „Dev-Server neu gestartet“ vom Frame davor, unten schon wieder
  „… erst nach einem Neustart“.

Nur QuartzHub: Ein Feld der Zeilenhöhen, durch das der Fokus nur lief, schreibt einen leeren Eintrag
(`rowSizes: ['4rem', '']`); leer heißt „auto“, es ist also nur Rauschen in der Datei.

## Stile an der App gemessen

Vierzehnter Durchgang, am 2026-11-10, an der Stile-Kopie aus Phase 4 (`styles/proj`, gui-test mit
Fonts-Plugin) in 1400×860, ohne Netz, in Dunkel. Config, Lock, `quartz/styles`, `.quartz-gui` und
das gebaute Stylesheet vorher gesichert und danach zurückgelegt (`cmp`, `diff -r`; `git status`
danach wie davor). Gespeichert wurde nur, was die Config nicht berührt: In dieser Kopie steht die
Font-Quelle auf Google mit lokaler Auslieferung, und jedes Speichern der Config holt dann die
Schriften erneut von Google. Deshalb sind Community-Themes (Katalog und Theme brauchen Netz oder
ein aktives Theme) und die Schriftfelder offen geblieben.

- **Seite:** Ein Entwurf übersteht den Reiterwechsel, das Verlassen fragt, der Inspektor nennt die
  Kaskade („Kein Community-Theme aktiv … 68 Variable(n) überschrieben“). Die gelöschte Zeile
  `@use "./quartzcontrol";` kommt beim Speichern zurück, mit Satz.
- **Basis:** Umschalten auf „Eigene lokale Schriftart“ mit seinem Satz (nicht gespeichert); ohne
  Basis-URL und mit lokaler Auslieferung die rote Warnung; Schriftimport mit „weight 400 aus der
  Datei gelesen“, ohne die Config zu ändern.
- **Variablen:** Filter, Teilen und Zusammenführen der Modi, Zurücksetzen, Entfernen einer eigenen
  Variable mit Rückfrage, der Hinweis auf custom.scss, ohne Build-Output und „Neu einlesen“,
  „nicht auflösbar (eine Variable darin hat hier keinen Wert)“ an einer Probe im gebauten CSS.
- **Eigenes CSS:** Umbenennen, Nach oben/unten, Einbinden einer fremden Datei, Importieren, die
  verwaltete Datei mit Warnung, der veraltete Entwurf (Entwurf in `_quartzcontrol.scss`, dann ein
  Schriftimport) mit „Von Festplatte neu laden“, „Komponente wählen“, das Nachschlagen (Suche,
  `var(--…)`, Wert, ⌥-Klick kopiert), Callout-Grundgerüste, Original-Styles eines Plugins, Kopieren
  aus „Aktuell geltende Farben und Schriften“.

Vier Befunde, behoben:

1. **Absturz bei ⌘Z.** Im Editor getippt, Reiter gewechselt, zurück, ⌘Z: QuartzHub stürzte in
   `-[_NSUndoStack popAndInvoke]` ab (Bericht `QuartzHub-2026-11-10-005913.ips`). Der `NSTextView`
   legte seine Schritte in den Undo-Manager des Fensters, und die überlebten den abgebauten Editor.
   Jetzt hat jeder `CodeEditor` einen eigenen (`undoManager(for:)`), der beim Abbau geleert wird;
   derselbe Ablauf läuft durch, ⌘Z und ⇧⌘Z im Editor wirken weiter. Betrifft jeden Code-Editor der App.
2. **„Seit 1.1“** im Hinweis auf custom.scss: eine Versionsnummer von QuartzControl. Jetzt ohne.
3. **Verschieben ohne Ziel:** Nach oben/unten sagte nur den Dateinamen. Jetzt „„foundation.scss“
   steht jetzt an Stelle 1 von 14 in der Ladereihenfolge.“ (QuartzControl sagt hier nichts.)
4. **Namenlose Farbfelder** bei den Callout-Typen: drei Knöpfe je Zeile ohne Namen. Jetzt
   „[!note] --color: Wert einfügen“.

Nebenbei, nicht behoben:

- Eine Änderung von außen an custom.scss wird beim Speichern eines Entwurfs ohne Hinweis
  überschrieben; der Schutz gilt nur für QuartzHubs eigene Schreiber (in QuartzControl ebenso).
- Einmal zeichnete der Editor von Eigenes CSS nichts, obwohl die Bedienungshilfen den Text lasen;
  in fünf Versuchen danach nicht wieder nachzustellen.
- Die Gruppe „Callout-Typen“ im Inspektor klappt nur am Pfeil auf, nicht an der Beschriftung.
- Der Satz zum Zusammenlegen alter Vorlagen-Stylesheets spricht von „bis 1.0“ und „seit 1.1“; da
  sind Fassungen von QuartzControl gemeint, das sagt er nicht.
- Messwerkzeug: Synthetische Klicks fokussierten Editor und Felder auf dieser Seite nicht immer;
  `AXFocused` über die Bedienungshilfen setzen ging (`focusarea.swift`, `focusfield.swift`).

## Vorlagen an der App gemessen

Fünfzehnter Durchgang, am 2026-11-10, an der Vorlagen-Kopie aus Phase 4 (`tpl/proj`) in 1400×860,
ohne Netz, hell. Angewendet wurde nichts: Ein Paket kann Plugins hinzufügen, und das läuft über
`quartz plugin add`. Gespeichert wurde eine Vorlage nach `tpl/out/messung.qtpl` und danach gelöscht.

- **Erstellen:** Name „Messvorlage“ und Beschreibung landen in `manifest.json`; ohne „Inhalt“ fehlt
  der Baustein; „Alle Texte (1293)“ statt „Nur deine Änderungen (11)“ gibt 30 Sprachen mit 1293
  Einträgen, darüber der Hinweis, dass für 29 Sprachen die Vergleichsbasis fehlt.
- **Anwenden:** Vier Pakete aus `~/Documents/QuartzProjekte` über „Vorlage wählen…“ geladen, nur
  gelesen. Der Plan sagt, welche Plugins eingeschaltet werden, welche Schriftdateien gehen, und bei
  quartz-forms, was das Projekt behält und welches Formular es schon hat.

Kein Befund. Offen bleiben die Zeilen, die ein gebautes Paket oder ein Anwenden bräuchten:
Obergrenzen, verknüpfter Content-Ordner, Pfade außerhalb des Projekts, ungültige Frames und
unbekannte Bausteine, ein Seitenwechsel während des Imports; dazu die Plan-Sätze für ausgeschaltete
Plugins und fehlende CSS-Variablen, die in keinem der vier Pakete vorkamen.

Messwerkzeug: Die Felder für Name und Beschreibung haben ihren Namen über das Titel-Element (wie
Schalter im `Form`), nicht als Beschreibung; `focusfield.swift` nimmt deshalb auch die Kennung.

## Veröffentlichen an der App gemessen

Sechzehnter Durchgang, am 2026-11-10, an der Veröffentlichen-Kopie aus Phase 4 (`pub/proj`) in
1400×860, dunkel, ein Blick hell. Ohne Netz: Die echten Ziele der Kopie (example.net, GitHub, Ordner
auf dem Schreibtisch) waren für den Durchgang aus `publish-targets.json` genommen. Im Wegwerf-Profil
standen dazu erfundene Zugänge mit Hosts unter `.invalid` (Passwort, Schlüsseltext, gespeicherter
Host-Key, FTP ohne Passwort, Webhook ohne URL). Gelaufen ist nur das Ordner-Ziel in den Scratchpad.
`quartz-forms` zeigte für den Durchgang auf eine Kopie. Danach war alles zurückgesetzt.

- **Formular:** Bearbeiten und Speichern, Abbrechen mit und ohne Änderung. Der Remote-Pfad lehnt
  leer, „/“ mit Löschen, `..` und für rsync Leerzeichen und `$` mit QuartzControls Sätzen ab.
  Die drei Anbieter haben ihre Hinweise, und ein eigener Branch bleibt beim Anbieterwechsel.
- **rsync:** Gesperrt mit Grund für „kein Zugang“, „Host-Key nicht bestätigt“, „Passwort“ und
  „Schlüsseltext“, frei mit gespeichertem Host-Key. „rsync fehlt“ ist nicht gemessen, weil macOS
  rsync mitbringt.
- **Inspektor:** Die Warnung „kein Passwort“ und der Host-Key-Zustand. „Host-Key vergessen“ fragt
  mit dem Host und entfernt `hostKey` aus dem Profil.
- **Löschen und Webhook:** Ziel löschen fragt, und der Zugang bleibt. Ein Webhook ohne URL zeigt
  „keine URL hinterlegt“. Die Frage vor dem Auslösen ist gesehen und abgebrochen worden.
- **Ordner-Ziel:** Der Zielordner fehlt, oder er hat nur eine `.DS_Store`: Beide Läufe brechen mit
  ihrem Satz ab und legen nichts an. Mit Löschen an verschwinden 14 entfernte Dateien. Mit Löschen
  aus bleibt `404.html`, und der Hinweis steht unter dem Knopf.
- **Seite:** Die Basis-URL-Warnung bei `localhost`. Der Ausgabeordner ist mit Vorschau & Build
  geteilt, in beide Richtungen; „../x“ wird abgelehnt. Ist `origin` nicht auf github.com, sagt die
  GitHub-Pages-Karte das, ohne GitHub zu fragen.

Zwei Befunde, behoben:

- **Escape verwarf ein geändertes Ziel ohne Frage.** Der Knopf „Abbrechen“ fragte, Escape schloss
  das Sheet selbst (zweimal gesehen). Das Sheet hält jetzt still (`interactiveDismissDisabled`),
  solange der Entwurf vom geöffneten abweicht. Dann kommt Escape beim Abbrechen-Knopf an und
  fragt. Unverändert schließt es weiter still.
- **Die Frage vor dem Lauf zählte falsch, wenn Löschen aus ist.** Sie sagte in Rot „1 Datei(en)
  werden auf dem Server gelöscht“, der Lauf löschte nichts. Gezählt wird jetzt nach der Regel des
  Laufs (`deleteRemoved == true`). Danach hieß es „0 … gelöscht“, nicht rot; mit Löschen an wieder
  „1 … gelöscht“ in Rot. QuartzControl zählt genauso falsch (`Publish/index.tsx`), dort nicht
  behoben, weil es kein kritischer Fehler ist.

Nebenbei, nicht behoben:

- Ein Webhook-Zugang ohne URL bekommt „(kein Passwort/Key hinterlegt)“. In QuartzControl ist
  das genauso.
- Ein SFTP-Ziel auf rsync behält `transfer: rsync`, wenn der Host-Key danach vergessen wird. Der
  Inspektor sagt nicht, dass rsync jetzt gesperrt ist.
- Die Frage vor dem Lauf sagt auch bei einem Ordner-Ziel „auf dem Server“.
- Im Inspektor heißt die Zeile mit den Ausschlüssen „Nie veröffentlichen (ein Pfad pro Zeile)“,
  die Werte stehen dort mit Kommas. In QuartzControl ist das genauso.

Noch offen bleiben die Netz-Zeilen (SFTP, rsync, FTP, Host-Key-Dialog, Branch-Push, Webhook
auslösen, GitHub Pages mit Token, nicht löschbare Dateien auf dem Server).

## Dokumente und Export an der App gemessen

Siebzehnter Durchgang, am 2026-11-10, an derselben Kopie (`pub/proj`) mit dem Testbuch. Exportiert
wurde über das Dokument-Ziel in den Scratchpad, ohne Netz. Die echten Ziele waren wieder aus der
Datei genommen. Danach waren Buchdateien, Exportordner und Ziele zurückgesetzt.

- **Seiten:** „Wieder der Navigation folgen“ und „Verwerfen“ in beide Richtungen. Eine Seite, die
  in `order` fehlt, steht unter „Neu in der Navigation“, und der Export hängt sie an.
- **Inspektor:** Deckblatt, Papierformat, Querformat, Rückverweise, Register und „Als Text“ landen
  in der Datei, und der Export folgt ihnen. Getestet wurde mit `bases-beispiele`, weil `animation`
  keine Tags hat; das Register steht im PDF mit Seitenzahlen. 510 Zeichen im Untertitel lehnt
  QuartzHub mit dem Satz aus QuartzControl ab.
- **Wege:** „Zu Veröffentlichen“ hat einen Rückweg. Ohne Build steht „Zu Vorschau & Build“, so
  gemessen mit dem Ausgabeordner „nicht-da“.
- **Export:** Ein Abbruch nach 0,7 s schreibt nichts (gleiche Prüfsumme). Der Bericht nennt alles,
  was die Einstellungen versprechen.

Behoben:

- **Absturz beim Löschen des offenen Buchs.** Der Inspektor band seine Zeilen mit
  `Binding($model.draft)`, das ein Optional erzwungen auspackt. Nach „Buch löschen“ las eine Zeile
  die Bindung noch einmal, und QuartzHub stürzte in `BindingOperations.ForceUnwrapping` ab
  (`QuartzHub-2026-11-10-063329.ips`). Jetzt fällt die Bindung auf den Entwurf zurück, mit dem sie
  gebaut wurde. Danach lief das Löschen des offenen Buchs ohne Absturz. Die Form kam in der App
  nur hier vor.
- **„1 Seiten“ im Bericht.** Die 18 zählenden Sätze haben jetzt eine Einzahl, de und en. Die
  Mehrzahl ist QuartzControls Wortlaut. Ein Test prüft „1 Seite“, die Gegenprobe ohne die
  Katalog-Änderung scheitert.

Entschieden mit dem Nutzer (2026-11-10), eine Abweichung von QuartzControl:

- **Das Deckblatt richtet sich nach dem Papier.** `.cover { height: 230mm }` passte nur in A4 hoch
  (257 mm Satzspiegel). In A5 quer (108 mm) stand das Bild abgeschnitten auf Seite 1, Titel,
  Untertitel und Datum auf Seite 2, mit Fußzeile. Auch A4 quer, A5 hoch und Letter quer liefen über.
  QuartzControl hat dieselbe Zeile (`documentHtml.ts`). Jetzt ist die Höhe der Satzspiegel des
  Papiers minus dieselben 27 mm (`DocumentHTML.coverHeightMM`). A4 hoch bleibt damit QuartzControls
  230 mm, byte-gleich. Die Golden-Tests erwarten QuartzControls Ausgabe mit genau dieser einen
  Ersetzung, ein Test hält die Höhen je Format fest; mit der alten Zeile scheitern 14 Prüfungen.
  An der App: A5 quer, A4 quer, Letter quer und A4 hoch haben das Deckblatt ganz auf Seite 1, ohne
  Fußzeile.

Nebenbei, nicht behoben:

- Nach einem Abbruch steht in Rot „Veröffentlichung fehlgeschlagen.“ In QuartzControl ist das
  genauso.
- Beim Exportieren heißt der Knopf „Speichere…“.
- Ein Kerntest scheiterte einmal in vier Läufen. Welcher es war, ist nicht festgehalten; die
  drei Läufe danach waren grün.

Nicht gemessen: Seiten aufnehmen, die die Navigation nicht zeigt, weil gui-test keine hat. Die
Sprachwahl nicht, weil gui-test nur eine Sprache hat. Ebenso nicht die HTML-Datei, die
Ablehnungen vor dem Export und „Dokumente mit hochladen“.

## Export ohne Netz an der App gemessen

Achtzehnter Durchgang, am 2026-11-10, an derselben Kopie. Es gab nur das Dokument-Ziel und das
Ordner-Ziel im Scratchpad. Zurückgesetzt wurden danach Ziele, Exportordner, Zielordner, Manifest
und der Zeitstempel von `public/index.html`.

- **HTML:** Eine Datei mit 0,2 MB, ohne Skripte und Stylesheets. Das Deckblatt steckt als `data:`
  darin; nach außen zeigen nur die Verweise auf die Website.
- **Ablehnungen:** Ein Zielordner in `public/` und der Projektordner werden schon beim Diff
  abgelehnt, und der Knopf ist dann gesperrt. Beim Projektordner greift zuerst die Prüfung
  „Build-Ordner oder umgekehrt“, vor der eigenen für das Projekt (wie in QuartzControl). Fehlt
  der Ordner darüber oder das Buch, bricht der Lauf mit einem Satz ab. Das Formular nennt ein
  fehlendes Buch.
- **PDF:** Lesezeichen, `/Lang` und „Titel im Fenster“ aus dem App-Export gelesen.
- **Dokumente mit hochladen:** Die Dokumente landen unter `downloads/` im Ordner-Ziel. Ist der
  Build neuer, steht „… ist älter als der Build …“ je Datei. „Kopieren“ legt den Markdown-Link in
  die Zwischenablage.
- **⌘Q während eines Exports:** QuartzHub beendet sich ohne Frage und ohne Absturz und schreibt
  nichts.

Behoben:

- **Ein Klick auf die leere Liste hob die Auswahl auf.** Danach fehlte alles unter der Liste, und
  der Inspektor sagte „Noch kein Ziel … Lege eins an“, obwohl zwei Ziele da waren. In QuartzControl
  ist immer ein Ziel gewählt. Jetzt bleibt die Auswahl, solange ihr Ziel existiert. Gegenprobe
  am alten Bau: derselbe Klick, kein Ziel gewählt.
- **Drei Knöpfe hießen für VoiceOver nur „Kopieren“.** Jetzt heißen sie „Kopieren: Als PDF
  herunterladen“ usw., gelesen über die Bedienungshilfen. QuartzControl hat dort nur „Kopieren“.

Nebenbei, nicht behoben:

- Nach ⌘Q während eines Exports bleibt die Website-Kopie (32 MB) mit ihrem Regel-Ordner im
  Temp-Ordner. Der Start räumt sie erst nach einer Stunde.
- Ein leerer Ordner `.quartz-gui/staging/` bleibt nach einem Lauf mit „Dokumente mit hochladen“.

Nicht gemessen: Ersatzsätze für Formular, Video und Leinwand, weil kein Buch mit solchen Seiten
exportiert wurde. Ebenso nicht „Keine fremden Ressourcen“ mit Netz und epubcheck (VM).

## Frames anlegen und löschen an der App gemessen

Am 2026-11-10 an der Layout-Kopie (`layout/proj`) in 1400×860, mit Freigabe des Nutzers für
`quartz plugin add/remove` (bei einem Frame ein lokaler Ordner, kein Netz). quartz-forms war für
den Lauf auf eine Kopie umgebogen, weil `regeneratePluginIndex` alle Plugins liest. Config, Lock,
`package.json`, `.quartz-gui` und die Liste unter `.quartz/plugins` vorher gesichert und danach
zurückgelegt (`cmp`, `diff -r`, `git status` gleich). In Hell, die Ablehnung zusätzlich in Dunkel.

- **Neuer Frame:** ohne Namen „Bitte einen Frame-Namen vergeben.“, mit einem vergebenen Namen
  „Dieser Name ist bereits vergeben …“; beide schreiben nichts. Mit Namen: Ordner unter
  `authored-frames`, Symlink unter `.quartz/plugins`, Eintrag in Config und Lock in derselben Form
  wie die vorhandenen Frames.
- **Duplizieren:** „Probe Frame-kopie“ als Entwurf, gespeichert wie ein neuer Frame.
- **Als eigenen Frame anpassen:** Entwurf „standard“ mit den Maßen des Projekts (320px · 1fr ·
  320px, 5px, 1500px) und den Breakpoints des Projekts, wie der Satz darüber sagt.
- **Löschen:** fragt mit Namen; danach sind Ordner, Symlink, Config- und Lock-Eintrag weg, Lock und
  `index.ts` byte-gleich mit vorher. Ein Seitentyp, der den Frame benutzte (404, von Hand auf ihn
  gestellt), behält den Namen in der Config. Die Übersicht zeigt ihn als Chip, der nichts öffnet,
  und rechnet die Zellen mit dem Standard-Frame. So macht es auch QuartzControl
  (`frameShape`/`openable` in `LayoutOverview.tsx`).

Ohne Befund. Nebenbei, nicht behoben:

- Einmal hatte ein Duplikat ein Leerzeichen am Ende des Namens („Probe Frame-kopie “); `duplicate`
  hängt keins an. Nachgestellt in drei Versuchen nicht: mit und ohne Fokus im Namensfeld, nach
  Tippen und nach Speichern. Wie QuartzControl trimmt QuartzHub den Namen beim Speichern nicht.
- Die Frage beim Verlassen eines nie gespeicherten Frames sagt „Der Frame bleibt, wie er zuletzt
  gespeichert wurde.“ (QuartzControl ebenso).
- Messwerkzeug: Die Tippsuche in einem geöffneten Picker-Menü traf das Ziel nicht; das Menüelement
  über die Bedienungshilfen drücken ging (`menupick.swift`).

## Stile mit Google Fonts an der App gemessen

Am 2026-11-10 an der Stile-Kopie (`styles/proj`) in 1400×860, mit Freigabe des Nutzers für Google
Fonts, in Dunkel, die Hinweise auch in Hell. quartz-forms war für den Lauf auf eine Kopie umgebogen.
Config, Lock, `quartz/styles`, `quartz/static` und `.quartz-gui` vorher gesichert und danach
zurückgelegt (`cmp`, `diff -r`, `git status` gleich). Tippen in die Schriftfelder kam diesmal an:
erst auf das Feld klicken, dann `keystroke` in einem eigenen Aufruf.

- **Schriftfelder:** „lora“ schlägt Lora, Explora, Grandiflora One mit Kategorie vor und sagt
  „Google unterscheidet Groß- und Kleinschreibung. Gemeint ist vermutlich „Lora“.“; „Quatschfont
  Sans“ sagt „Diesen Namen führt Google nicht (Liste vom 2026-11-05) …“. Bei lokaler Quelle kommen
  die Familien des Projekts mit ihrer Datei. Ein eigener Wert für `--headerFont` auf Variablen graut
  das Feld aus, mit „Die Variable --headerFont im Projekt überschreibt diese Schrift …“ und einem
  Sprung zurück.
- **Speichern holt bei Google:** Quatschfont Sans: „Google kennt diese Schrift nicht und hat sie
  stillschweigend weggelassen …“, keine Datei; Lora: sieben Dateien, kein eigener Satz (wie in
  QuartzControl); zurück auf Noto Sans: „Nicht mehr gewählt und aus dem Projekt entfernt: Lora
  (7 Dateien).“ Der verwaltete Block kommt jedes Mal neu von Google, mit Googles heutigen
  `unicode-range`-Werten.
- **Auslieferung:** Schalter an setzt beim Fonts-Plugin `fontOrigin: selfHosted`. Aus: der Kern auf
  `googleFonts`/`cdnCaching: true`, „Die lokalen Kopien der Google-Schriften sind entfernt
  (20 Dateien) …“; die drei eigenen `noto-sans-*.woff2` bleiben. Wieder an holt dieselben 20
  Dateien. Mit `fontOrigin: googleFonts` von Hand erscheint „Jetzt ins Projekt holen“ mit Warnung;
  der Knopf schreibt `local`, die Warnung geht.
- **Font-Quelle:** „Eigene lokale Schriftart“ gespeichert nimmt die 20 Google-Dateien weg, die Config
  bleibt gleich (wie in QuartzControl unterscheidet nur der verwaltete Block die beiden Quellen).
  Zurück auf Google holt sie wieder.

Der Schalter „lokal ausliefern“ hat keinen eigenen Titel, sein Label hängt über `AXTitleUIElement`
an ihm; VoiceOver liest es. Ohne Befund. Nebenbei, nicht behoben:

- Beim Wechsel auf „Eigene lokale Schriftart“ sagt die Meldung „… die Website lädt sie jetzt von
  Google“, obwohl dann nichts mehr von Google kommt (QuartzControl ebenso, derselbe Schlüssel
  `styles.googleFontsDropped` für beide Wege).
- Kein Hinweis zur Schreibweise bei „noto sans“: Das Projekt deklariert Noto Sans selbst, und dazu
  zählt auch der verwaltete Google-Block. Absicht in QuartzControl (dreiunddreißigstes Review), hier
  gleich; ein falsch geschriebener Name einer schon geholten Familie bleibt so ohne Satz.
- Nicht gemessen: „Theme-Schriften“ und „vom Theme“ (brauchen ein Theme, also `npm install`),
  „n ungenutzte Schriftdateien“ ohne entfernte Familie, „Die Datei nennt kein ‚weight‘“.

## Themes mit npm an der App gemessen

Am 2026-11-10 an der Stile-Kopie (`styles/proj`) in 1400×860, Dunkel, mit Freigabe des Nutzers für
`npm install`. `package.json`, `package-lock.json`, `node_modules` (APFS-Klon), Config, Lock,
`quartz/` und `.quartz-gui` sowie das Testprofil vorher gesichert und danach zurückgelegt (`diff -r`
leer, `git status` gleich). Ob npm lief, zeigt sein Log unter `~/.npm/_logs` (`argv`, `exit 0`).

- **Wieder aktivieren:** minimal stand mit `enabled: false`; der Knopf und ⌘S ändern nur `enabled`.
- **Theme-Schriften (Basis):** an nimmt `themeFonts: false` heraus, und die Zeile „Community-Theme:
  lädt seine Schriften von unpkg.com.“ erscheint; aus schreibt es an dieselbe Stelle zurück. „Wird
  vom aktiven Theme überschrieben“ stand mit minimal an allen drei Schriftfeldern.
- **Installieren & aktivieren:** nord aus dem Katalog (Suche „nord“: nord, obsidian-nord), npm
  `install @quartz-themes/core @quartz-themes/nord` in rund 3 s. `package.json` bekommt nord, und
  npm hebt dabei core von `^2.0.0` auf `^2.0.1` (npm, nicht QuartzHub; QuartzControl ruft dasselbe).
  Gespeichert ist `theme: nord`, `mode` und `themeFonts` bleiben wie bei QuartzControls
  `{...base.options, theme}`. nord hat keine Style Settings: „Das Theme nord bietet keine eigenen
  Farbeinstellungen an.“, ohne Sprung, wie QuartzControl (Theme.tsx:260); „Zu den Variablen →“
  steht in beiden Apps unter den Style Settings und springt zum Reiter Variablen.
- **Preset anwenden:** bei aktivem nord „Basis — dunkel“: npm `install @quartz-themes/core
  @quartz-themes/minimal`, danach die Optionen des Presets (`theme: minimal`, `mode: dark`,
  `fonts`). Ist das Theme des Presets aktiv, steht „Aktiv“ statt „Anwenden“; das vergleicht in
  beiden Apps `options.theme`, also stehen beide minimal-Presets auf „Aktiv“.
- **Style Settings von ultra-lobster** (installiert über den Katalog): „139 Optionen“; die Suche
  „gap“ lässt „Column gap“ in seiner Gruppe; ein gesetzter Wert zeigt „Zurücksetzen“, das ihn
  wieder nimmt. „Doku neu laden“ schreibt `theme-docs/ultra-lobster.json` im Profil neu: dieselben
  139 Felder, nur `repo` ist upstream umgezogen (`7368697661/…` → `ble-ss/Ultra-Lobster`).

**Befund, behoben (c45b5e8):** Ein Zahlenfeld der Style Settings verlor nach jeder Taste den
Fokus (Bedienungshilfen: nach „2“ hatte das Fenster den Fokus, die „4“ ging verloren), und eine
aufgeklappte Gruppe klappte bei jeder Änderung darin wieder zu. Ursache: `StyleSettingsValues.Group`
nahm `ObjectIdentifier(self)` als Kennung, und `groups()` baut bei jedem Zeichnen neue Objekte;
SwiftUI baute damit jede Zeile neu. QuartzControl schlüsselt die Gruppen nach Position
(`key={i}`). Jetzt ist die Kennung der Platz im Baum („/0/2“); die Suche behält alle Überschriften,
also bleibt er gleich. Nachher gemessen: „Canvas“ bleibt beim Umschalten darin offen, das Feld
behält den Fokus über drei Tasten. Test `aGroupKeepsItsIdAcrossRendersAndSearches`, Gegenprobe mit
`UUID()` als Kennung lässt ihn scheitern.

Nebenbei, nicht behoben:

- Return in einem leeren Zahlenfeld schreibt `styleSettings: {}` in die Config, ohne dass sich ein
  Wert ändert: SwiftUIs Feld meldet den leeren Text, und `apply` legt das Objekt an. QuartzControl
  schreibt dasselbe `{}`, aber nur bei einer echten Eingabe. Quartz liest `{}` wie kein Eintrag.
- Der Inspektor zeigt nach „Preset anwenden“ weiter das zuvor installierte Katalog-Theme (nord) mit
  „Installieren & aktivieren“ und der alten Erfolgsmeldung, obwohl nord nicht mehr aktiv ist.
- `ServerScanTests.aPortNobodyHoldsIsClosedAndAPortSomeoneHoldsIsOpen` scheiterte einmal im vollen
  Lauf (der Port war nach dem Belegen nicht offen); allein läuft die Suite grün.
- Nicht gemessen: „Katalog nicht ladbar“ (braucht einen gescheiterten `npm search`).

## Veröffentlichen gegen debian-vm gemessen

Am 2026-11-10 an der Publish-Kopie (`pub/proj`, 465 Dateien in `public/`), Dunkel, mit Freigabe des
Nutzers für SFTP, rsync und FTP gegen debian-vm. Vorher `.quartz-gui`, Testprofil und Config
gesichert, die Ziele auf Testbuch und Scratch-Ordner gefiltert, quartz-forms auf die Kopie
umgebogen; danach alles zurück (`diff -r` leer, `git status` gleich), auf der VM die Testordner
gelöscht. Einen eigenen Testschlüssel bei `qchost` einzutragen hat die Rechteprüfung abgelehnt;
SFTP und rsync liefen deshalb als `boxi` mit dessen Schlüsseldatei (die App bekommt nur den Pfad),
FTP als `qchost` mit dem Testpasswort, Geheimnisse nur im Speicher (`-QHMemorySecrets`).

- **macOS fragt nach dem lokalen Netz.** Der erste Lauf scheiterte sofort mit `ssh: connect to host
  debian.local port 22: No route to host`, dazu die Systemfrage „Darf „QuartzHub“ nach Geräten in
  lokalen Netzwerken suchen?“. Erst nach „Erlauben“ (durch den Nutzer) erreichen die Kindprozesse
  der App die VM; das Terminal hatte die Freigabe schon. `project.yml` setzt keinen
  `NSLocalNetworkUsageDescription`, der Dialog zeigt also nur den Systemsatz.
- **SFTP:** Ziel und Zugang im Formular angelegt; der erste Kontakt fragt „debian.local ist zum
  ersten Mal kontaktiert worden.“ mit dem Fingerprint, der `ssh-keyscan` entspricht. „Verbinden und
  merken“ legt `hostKey` (fingerprint, blob) am Zugang ab, der Inspektor zeigt „Host-Key bestätigt“
  mit „Host-Key vergessen“. 465 Dateien, alle sha-256-gleich, 644 und Ordner 775 (umask der VM).
  `~/.ssh/id_ed25519` wird wie in QuartzControl zum absoluten Pfad.
- **rsync:** erst wählbar, wenn der Zugang eine Schlüsseldatei hat (mit Passwort: „rsync ist mit
  Passwort-Anmeldung nicht möglich …“). 465 Dateien, gleich, Ordner 755. Nach Änderungen von Hand
  sagt der Diff vom Server „Geändert: 1 · Entfernt: 3“; der Lauf löscht die fremden Dateien, auch
  aus einem Ordner von boxi mit 555 (rsync gibt sich selbst Schreibrecht).
- **FTP:** als qchost mit relativem Pfad `qhp5-ftp`, der ab dem Anmeldeverzeichnis zählt: 465
  Dateien, gleich, 644/755. Ohne FTPS steht die Warnung zum Klartext am Zugang. Mit FTPS gegen
  vsftpd ohne TLS: `FTPError: 530 Please login with USER and PASS.`, roh wie bei QuartzControl
  (`${output}\n${String(err)}`, auch mit derselben leeren ersten Zeile). Ein FTPS-Lauf mit TLS ist
  nicht gemessen.
- **Nicht löschbare Datei** (Ordner von root im Ziel, bei SFTP und FTP dazu ein Eintrag im
  Manifest): SFTP „gesperrt/alt.html konnte auf dem Server nicht gelöscht werden (delete:
  Permission denied …). Der nächste Upload versucht es wieder.“, FTP ebenso mit „550 Delete
  operation failed“; der Eintrag bleibt im Manifest, der Lauf zählt als erfolgreich.

**Befund, behoben (06be3b7):** Bei rsync stand über `delete_file: unlink(gesperrt/alt.html)
failed: Permission denied (13)` der Satz „Der Server hat die Anmeldung als boxi@debian.local
abgelehnt … Prüfe, ob genau dieser Schlüssel …“, obwohl die Anmeldung geklappt hatte.
`SSHFailure` nahm jedes „Permission denied (“ für ssh's abgelehnte Anmeldung; QuartzControl prüft
„(publickey“, was einen Server nur mit Passwort verfehlt. Jetzt muss die Klammer Namen von
Anmeldeverfahren enthalten. Test `aRefusedDeletionIsNotARefusedLogin` mit der Ausgabe von der VM,
Gegenprobe mit der alten Regel scheitert; an der App nachgemessen: nur noch rsyncs eigene Zeilen.

Nebenbei, nicht behoben:

- `NSLocalNetworkUsageDescription` fehlt (siehe oben); solange die Frage offen oder abgelehnt ist,
  sieht man nur die rohe ssh-Meldung. Behoben im nächsten Abschnitt.
- Nach dem Ändern eines Zugangs in den Einstellungen zeigt der Inspektor auf Veröffentlichen bis
  zum nächsten Lauf den alten Stand („(kein Passwort/Key hinterlegt)“). QuartzControl liest die
  Zugänge beim Betreten der Seite; dort sind die Einstellungen eine Route, hier ein eigenes Fenster.
- „von 2 Projekten verwendet“ an einem Zugang, den zwei Ziele desselben Projekts nutzen: gezählt
  werden Ziele. QuartzControl zählt genauso (`usage.length`) mit demselben Text.
- Ohne gewähltes Ziel sagt der Inspektor „Noch kein Ziel … Lege eins an“, obwohl es Ziele gibt.
- Eine Return-Taste bei geschlossenem Menü speichert das Zugangsformular (Standardtaste), so
  entstand der Zugang zuerst mit Passwort-Anmeldung; das ist macOS-Verhalten, kein Fehler.
- Ein Lauf ging versehentlich an das Ziel „Scratch-Ordner“ (die Auswahl war nach dem Neustart eine
  andere); `pub/out/site` im Scratchpad hat seitdem diesen Stand, das Manifest ist zurückgesetzt.

## Freigabe „Lokales Netzwerk“

macOS fragt, bevor QuartzHub einen Rechner im eigenen Netz erreicht; ssh und Node, die QuartzHub
startet, zählen dazu. Ohne `NSLocalNetworkUsageDescription` stand unter der Frage kein Grund, und
solange sie offen oder abgelehnt war, kam bei jedem Lauf nur die rohe Meldung an.

- **Der Grund** steht jetzt in `project.yml` (Deutsch) und in `App/InfoPlist.xcstrings` (Englisch).
  Das ist die eine Ausnahme vom einen Katalog: macOS liest Texte der `Info.plist` aus
  `<sprache>.lproj/InfoPlist.strings` im Bundle, nicht über `L10n`. Im gebauten Bundle geprüft
  (beide `lproj`, Wert in der `Info.plist`). Den Dialog selbst zeigt macOS nicht noch einmal: Die
  Freigabe vom ersten Lauf galt auch für den Neubau (ad hoc signiert); gesehen ist der Text also
  nicht.
- **Der Hinweis** „debian.local ist nicht erreichbar. Liegt der Server in deinem Netzwerk, erlaube
  QuartzHub den Zugriff in den Systemeinstellungen unter Datenschutz & Sicherheit ▸ Lokales
  Netzwerk.“ steht über der rohen Meldung. Gemessen mit ausgeschalteter Freigabe gegen debian-vm:
  - SFTP (ssh): `ssh: connect to host debian.local port 22: No route to host`.
  - FTP (Node): `AggregateError:  (control socket)`, ohne jede Adresse oder Ursache: debian.local
    hat mehrere Adressen, Node probiert alle und wirft einen AggregateError mit leerer Meldung und
    dem Code des ersten Versuchs. Der Helfer `ftp-session` gab nur bei FTP-Antworten einen Code
    weiter, der erste Einbau (über den Text, `EHOSTUNREACH`) griff deshalb an der App nicht. Jetzt
    trägt die Antwort `nodeCode`, und der Satz hängt an `EHOSTUNREACH`. Test
    `aRefusedConnectionCarriesNodesCode` (localhost hat ebenfalls zwei Adressen, ein geschlossener
    Port ergibt dieselbe Form mit `ECONNREFUSED`); Gegenprobe ohne `nodeCode` scheitert.
  - rsync läuft über dasselbe ssh und dieselbe Übersetzung (`SSHFailure`), nicht eigens gemessen.
- **Abgrenzung:** Ein Rechner im selben Netz, der aus ist, meldet bei ssh `Host is down`, nicht
  `No route to host` (ssh auf eine freie Adresse im Subnetz der VM); er behält seine rohe Meldung.
  Ein Text ohne Freigabe-Bezug wäre für den häufigeren Fall der falsche Rat gewesen.

Nebenbei: Der Relay-Test (`RelayProbe`) übersetzt `EHOSTUNREACH` in Chromiums
`net::ERR_ADDRESS_UNREACHABLE` wie QuartzControl und sagt nichts zur Freigabe; nicht geändert.


## Vorlagen: Grenzfälle an der App gemessen

Nachtrag zu „Vorlagen an der App gemessen“, am 2026-11-10, an derselben Kopie (`tpl/proj`), ohne
Netz, hell. Die Fälle, die kein vorhandenes Paket enthielt, kamen aus gebauten Paketen im
Scratchpad (`tpl/grenz/`), geladen über „Vorlage wählen…“:

- **`grenzfaelle.qtpl`**: ein Frame mit zwei Bereichen „header“, ein Plugin-Eintrag
  `created-modified-date` mit `enabled: false`, ein Stylesheet mit `var(--tpl-fehlt)`, je ein Pfad
  mit `..` in Inhalt, Eigenem CSS und Statischen Dateien, dazu ein Baustein `zukunft`. Der Plan
  nennt jeden Fall mit QuartzControls Satz: „1 Frame nicht lesbar“ mit Grund, „Schaltet
  „created-modified-date“ aus.“, die fehlende Variable, dreimal „Wird abgelehnt: … würde außerhalb
  des Projekts geschrieben werden.“ und die unbekannten Bausteine. Ohne `source.projectName` steht
  „aus dem Projekt „unbekannt““, wie dort (`templates.unknownProject`).
- **Ordner im alten Format** (`manifest.json` mit `categories`, `colors.json`): Abzeichen „Altes
  Format“, Farben als „1 wird ersetzt“.
- **Verknüpfter Content-Ordner:** `content` der Kopie kurz als Symlink; „Inhalt, ändert nichts“ mit
  „Wird übersprungen: Der Content-Ordner dieses Projekts ist ein Link …“. Danach zurückgestellt.
- **Seitenwechsel im Import:** Ein reiner Farb-Import ist in unter einer Sekunde fertig, ein Inhalt
  mit 4000 Dateien in rund 1,4 s; beides zu kurz. Mit 400 MB Zufallsbytes in der Kopie braucht der
  Snapshot davor rund 10 s. 0,57 s nach „Anwenden“ zu Stile und zurück: „Wird angewendet…“ und
  „Snapshot wird angelegt…“, danach „Fertig: alles übernommen, nichts blieb offen.“ Die Config war
  8,6 s nach der Rückkehr geschrieben, der Lauf also wirklich noch offen.
- **Obergrenzen:** Mit 27 MB unter `quartz/static` fehlt „Statische Dateien“ in „Vorlage
  erstellen“, mit 106 MB im Content „Inhalt“; beide Male „11 von 11 Bausteinen“ und kein Satz.
  QuartzControl tut dasselbe: `inspectProject` fängt den Fehler von `collect` ab und lässt den
  Baustein weg. Gleichstand, aber der Satz „eine Vorlage ist keine Mediathek“ erscheint so in
  keiner der beiden Apps (Nebenbefund, nicht geändert).

Kein Befund. Aufgeräumt: Config und Ziele md5-gleich mit der Sicherung, die großen Dateien und
`content/importlauf/` gelöscht, die drei Snapshots des Durchgangs entfernt.

## Stile: Grenzfälle an der App gemessen

Nachtrag zu „Stile an der App gemessen“, am 2026-11-10, an derselben Kopie (`styles/proj`), ohne
Netz, in Dunkel. `quartz/styles`, `.quartz-gui` und die Config vorher gesichert und danach
zurückgelegt (`diff -r`, `cmp`); gespeichert wurde nichts, was die Config berührt (sie holt in dieser
Kopie bei jedem Speichern die Google-Schriften neu).

- **Verschachtelter Import-Block:** In custom.scss ein `Quartz-GUI`-Importblock innerhalb eines
  `QuartzControl`-Blocks, beide mit `@use "./custom/callouts-2"`. Die Prüfung meldet `There's already
  a module with namespace "callouts-2".` mit QuartzControls Satz und „Ladereihenfolge neu
  schreiben“; der Link macht custom.scss wieder byte-gleich mit dem Stand davor, danach „SCSS
  kompiliert fehlerfrei.“ In der ersten Messung hieß das „nicht nachstellbar“; es braucht kein
  Projekt von 1.0, nur den Block.
- **Zusammenlegen:** Die 30 Stylesheets des Stands vor 1.1 kamen aus QuartzControls
  `minimal-lesbar.qtpl` im Commit 57b0f843, als Paket nur mit „Eigenes CSS“ über Vorlagen
  eingespielt (der Plan sagte vorher „10 Stylesheets aus der Aufteilung von 1.1 lädt das Projekt
  danach nicht mehr …“). Danach der Hinweis mit „Zusammenlegen“, die Frage, ein Snapshot
  `styleMigration`, 13 Dateien in der Ladereihenfolge, und die liegengebliebenen Dateien der 1.1-Form
  weichen als `-2` aus, mit je einem Satz. Das mit dem Sass des Projekts übersetzte CSS hat vorher und
  nachher dieselben Zeilen (sortiert gleich), nur in anderer Reihenfolge: QuartzControl legt als reine
  Verkettung nach Bereichen zusammen und hat dort am gerenderten Ergebnis „kein Wert anders“ gemessen
  (`styles-and-fonts.md`, „Bestehende Projekte zusammenlegen“); der Kern ist gegen dessen Funktion
  über `style-files-golden.mjs` geprüft.
- **Nicht schreibbarer Wert:** `3px; color: red` als eigener Wert von `--tpl-accent-bar`, Speichern:
  „Nichts wurde gespeichert: …“, Stylesheet und Config md5-gleich.
- **Ladefehler:** custom.scss mit `chmod 000`: „Die Stile konnten nicht geladen werden.“, darunter
  `Error: EACCES: permission denied, open '…'`.
- **Schrift ohne Gewicht:** eine Systemschrift mit `usWeightClass` 0 (außerhalb 1…1000, so liest
  der Kern kein Gewicht) importiert, „Direkt verwenden für“ leer: der Satz „Die Datei nennt kein
  „weight“ …“, die Regel ohne `font-weight`, die Config unverändert.
- **Suche über 150:** 160 eigene Variablen `--grenz-NNN` im `css-vars`-Block, Suche „grenz“: 150
  Zeilen und „10 weitere Treffer. Weiter tippen zum Eingrenzen.“
- **Anspringen ohne Auswahl:** `--tpl-accent-bar` unter „Von dir geändert“: Suche, Auswahl und
  Inspektor folgen.

Kein Befund. Offen bleiben „Extern öffnen“ (öffnet CotEditor, in dem gerade eigene Dokumente
offen waren), „nur in einem Selektor“ (eine solche Variable steht nicht in der Liste), der
Theme-Katalog ohne Netz und die Meldung „n ungenutzte Schriftdateien“ (braucht ein Speichern mit
Google-Schriften).

Messwerkzeug: Tastenanschläge ohne Fokus im Suchfeld gingen an die Tippsuche der Seitenleiste
(„grenz“ sprang auf Git-Sync); vor dem Tippen `focused.swift` fragen.

## Dokumente: Navigation und Sprache an der App gemessen

Nachtrag zu „Dokumente und Export an der App gemessen“, am 2026-11-10, an APFS-Klonen von
navigations-testprojekt und Example im Scratchpad. Die Symlinks unter `.quartz/plugins` (Frames und
`quartz-navigations`) zeigten in den Klonen auf die Originale und wurden vorher auf Kopien
umgebogen; Example hatte ein GitHub-Pages-Ziel, das aus der Kopie genommen wurde. Example-`content`
ist ein Link in den Vault; geschrieben wurde dort nichts.

- **Seiten ohne Navigation:** navigations-testprojekt nimmt seine Reihenfolge aus
  quartz-navigations. Ein neues Buch zeigt unter „Diese Seiten zeigt die Website nicht in ihrer
  Navigation. …“ die Seiten aus `ausgeblendeter-ordner/`, `optionen/` und andere; nach „Eigene
  Reihenfolge“ hat jede „Aufnehmen: <Titel>“. „Versteckt per navHide“ aufgenommen und gespeichert:
  der 43. Eintrag in `order`.
- **Sprache:** Example (de/en) zeigt „Hauptsprache der Website (Deutsch)“, „Deutsch“ und
  „English“. Mit „English“ sind alle 137 Einträge Seiten unter `en/`; gespeichert `"language":
  "en"`. Exportiert wurde nicht (siehe unten).

Kein Befund.

**Nicht ohne Netz, wie vorher angenommen:** Ein Export der pub-Kopie mit einem Buch an der Wurzel
lief durch alle 137 Seiten und wurde nach 29 abgebrochen („Der Export wurde abgebrochen. Es wurde
nichts geschrieben.“, die Dateien danach gleich; der Abbruch griff erst nach rund 10 s). Dabei fiel
auf: Das Exportfenster lässt nach QuartzControls Regel fremde Stylesheets, Schriften, Bilder und
Mermaid-Skripte durch, und jede gebaute Seite von gui-test bindet `katex.min.css` von jsdelivr ein,
die Seiten mit Diagrammen Mermaid von cdnjs. Dieser Export hat also wahrscheinlich bei jsdelivr und
cdnjs geladen, und die Export-Durchgänge vorher an dieser Kopie, die oben „ohne Netz“ heißen, haben
mindestens das KaTeX-Stylesheet geholt. Nur Abrufe, hochgeladen wurde nichts. Wer künftig ohne Netz
exportieren will, braucht einen Build ohne diese Verweise (wie `cdn-build.mjs` für die Kerntests).
Deshalb offen: die Ersatzsätze für Formular, Video und Leinwand und das Zählen fremder Anfragen an
der App (im Kern gemessen, P3 9b), ePub mit epubcheck (VM).

## Einstellungen ▸ Laufzeit: git an der App gemessen

Am 2026-11-10, an der styles-Kopie mit Wegwerf-Profil. Auf diesem Rechner liegt nur `/usr/bin/git`
(Xcode). Ohne Eingriff steht dort „git 2.54.0 von diesem Rechner. QuartzHub bringt zwar eines mit,
benutzt es aber nur, wenn keines installiert ist. …“. Für den anderen Fall wurde die App mit
`open --env DEVELOPER_DIR=/nonexistent` gestartet: Xcodes git antwortet dann mit „missing
DEVELOPER_DIR path“, `xcode-select -p` aber nicht mit einem Fehler, also gilt es nicht als
Platzhalter, und `GitRuntime.resolve` fällt auf das mitgelieferte zurück. Dann steht dort
„git 2.53.0 aus QuartzHub. Auf diesem Rechner ist keines installiert, deshalb wird das
mitgelieferte benutzt.“, darunter „git steht unter der GPL v2; der vollständige Lizenztext liegt
in QuartzHub.“ und der Link „Quelltext ansehen“ auf `https://github.com/git/git/tree/v2.53.0`
(über die Bedienungshilfen gelesen, nicht geklickt). In Hell und Dunkel gesehen; Hell über die
eigene Einstellung im Wegwerf-Profil, danach zurückgestellt. Der Lizenztext liegt im Release-Paket
(`Contents/Resources/licenses/git-LICENSE.txt`, `package.sh`), nicht im Debug-Bau.

Kein Befund. Das Werkzeug-Band mit fehlendem oder kaputtem git bleibt offen: Dafür müsste auch das
mitgelieferte fehlen.

## Plugins ▸ Installiert: leere Liste und Schema-Bedingungen

Am 2026-11-10. **Leere Liste:** ein Mini-Projekt im Scratchpad (die `configuration` von gui-test,
`plugins: []`, eine Notiz) zeigt „Keine Plugins installiert.“, „0 von 0 aktiv“ und im Inspektor
„Aktiv 0 von 0“, darunter weiter die Wartung. In Hell (eigene Einstellung im Wegwerf-Profil) und
Dunkel gesehen.

**Schema-Bedingungen:** an der styles-Kopie (gui-test). quartz-multilanguage hat zwei Optionen mit
`x-quartz-when`. `switcher.separator` (`"style": "links"`) steht bei der Vorgabe mit „wirkt
nicht“ und „Wirkt nur, wenn „style“ auf Links steht.“ Das Feld `style` hat keinen Titel und heißt
deshalb mit seinem Schlüssel; der Wert kommt aus dem deutschen Enum-Text. `seo.xDefault`
(`"hreflang": true`) hat bei eingeschaltetem `hreflang` keinen Satz; nach dem Ausschalten steht
dort „Wirkt nur, wenn „hreflang“ eingeschaltet ist.“, in der Config `hreflang: false`. Das
Wiedereinschalten machte die Config byte-gleich mit der Sicherung; den einen Snapshot, den der
Schalter anlegte, habe ich danach entfernt.

Kein Befund. „Während ein Plugin entfernt wird …“ bleibt offen (die Felder sind dabei grau, die
Abweisung ist auf dieser Seite nicht auslösbar).

## Snapshots: leerer Unterschied an der App gemessen

Am 2026-11-10, am Mini-Projekt aus „Plugins ▸ Installiert: leere Liste …“. Der Satz „Kein
Textunterschied (z. B. eine Binärdatei).“ kommt nur, wenn `git diff --cached <snapshot> -- <pfad>`
nichts ausgibt; eine Binärdatei gibt „Binary files … differ“ aus (gemessen am 2026-11-09). Die
leere Ausgabe ist so nachgestellt: einen Snapshot angelegt, `content/notiz.md` geändert, den
Snapshot gewählt („1 Datei unterscheidet sich“, „content/notiz.md, geändert“), die Datei auf
der Platte zurückgesetzt und dann „Unterschied in content/notiz.md anzeigen“ gedrückt. Das Sheet
zeigt den Pfad, den Satz und „Schließen“, in Hell und Dunkel. Die Liste sagt dabei weiter
„geändert“: Sie ist der Vergleich vom Zeitpunkt der Auswahl, das Sheet fragt git neu.

Kein Befund.

## Fenster „Projekte“: Entfernen mit Relay-Geheimnissen

Am 2026-11-10, an einem APFS-Klon der pub-Kopie (`$S/rel`) mit eigenem Wegwerf-Profil. Die Ziele
des Klons sind drei erfundene SFTP-Ziele auf einer erfundenen Verbindung (Host
`relay-probe.invalid`); quartz-forms zeigt mit Link, `source` und Lock auf die Kopie im Scratchpad,
nicht auf das Repo. Geheimnisse nur mit `-QHMemorySecrets`. Hochgeladen wurde nichts.

Nach dem Speichern einer Empfänger-Adresse im Projektfenster fragte „Aus der Liste entfernen…“ im
Fenster „Projekte“ nur „„proj“ aus der Liste entfernen? Der Ordner auf der Festplatte bleibt
unangetastet.“, obwohl `ProjectList.remove` die Relay-Geheimnisse löscht. Nach einem Wechsel zum
Finder und zurück kam die Fassung mit „Die Empfänger-Adressen und Captcha-Secrets des
Formular-Relays löscht QuartzHub dabei; …“. Ursache: Das Fenster liest seine Zeilen beim
Aktivwerden und bei Serverwechseln neu; ein gespeichertes Geheimnis ist keins von beiden.
QuartzControl las die Liste bei jeder Rückkehr auf die Startseite, dort trat das nicht auf.

Behoben: Beide Wege zur Frage (Inspektor und Kontextmenü) lesen die Zeilen jetzt erst neu und
fragen dann (`askRemove`). Gegenprobe nach einem Neustart ohne Geheimnisse: Adresse gespeichert,
ohne QuartzHub zu verlassen gefragt, jetzt mit dem Satz über die Geheimnisse; abgebrochen, das
Projekt blieb in der Liste. Offen bleibt die vierte Fassung (laufender Server und Geheimnisse): Der
Server zeigt gui-test, und dessen Seiten laden KaTeX vom CDN.

## Plugins ▸ Formulare: Relay mit erfundenen Zielen

Am 2026-11-10, am selben Klon wie „Fenster „Projekte“: Entfernen mit Relay-Geheimnissen“: drei
erfundene SFTP-Ziele auf der Verbindung `relay-probe.invalid` („Probe Website“ `/www` mit rsync und
„Gelöschtes entfernen“, „Probe Relay“ `/www` mit sftp, „Probe Relay rsync“ `/relay` mit rsync). Der
Zustand des Relays entsteht lokal (quartz-forms in ein Temp-Verzeichnis); ins Netz gehen nur „Relay
hochladen“ und „Lesbar machen und neu hochladen“, beide nicht gedrückt.

- **Konflikt:** mit „Probe Relay“ und Unterordner `forms` steht unter dem Unterordner „Das Ziel
  „Probe Website“ überträgt per rsync und löscht, was der Build nicht hat, also auch „forms“.“ und
  „Noch nicht bereit: … Ein Website-Ziel würde das Relay löschen.“ „„forms“ dort ausschließen“
  schreibt `excludes: ["forms"]` in das Website-Ziel; danach sind beide Sätze weg.
- **Ziel und rsync:** „Probe Relay rsync“ gewählt (`targetId` in `forms-relay.json`). „for ms“ gibt
  „Einen Unterordner mit Leerzeichen kann rsync nicht sicher übertragen, und das Ziel lädt mit rsync
  hoch. …“, „form$s“ „Einen Unterordner mit „$“ …“. Der Satz sperrt das Hochladen nicht, auch in
  QuartzControl nicht (`canUpload` in `FormsRelay.tsx`); die Abweisung kommt erst beim Hochladen.
- **Secret je Formular:** „kontakt“ bekam in der Config einen eigenen Anbieter (`spam: {captcha:
  turnstile, captchaSiteKey: …}`). Dann steht „Captcha-Secret für „kontakt““ mit „Dieses Formular hat
  unter „Spamschutz“ einen eigenen Anbieter oder Site-Key (turnstile), also auch ein eigenes
  Secret.“, das Secret für alle entfällt, und „Noch nicht bereit“ nennt „Captcha-Secret fehlt für
  kontakt.“. Gespeichert („gesetzt“, „Captcha-Secret gespeichert.“, in `relay-secrets.json` nur
  `captchaSecrets: ["kontakt"]`), entfernt ohne Rückfrage, danach wieder „fehlt“.
- Eine Empfänger-Adresse unter „@example.“ wird abgewiesen („Eine Adresse unter „@example.“ hält
  das Relay für den Platzhalter …“), wie am 2026-11-09; das kostete hier einen Versuch.

Kein Befund auf dieser Seite. Offen: „keine verschlüsselte Ablage“ (mit `-QHMemorySecrets` gibt es
immer eine). Messwerkzeug: Die Verbindung braucht eine UUID als Kennung; mit „probe-conn“ wies
„dort ausschließen“ mit „Das Feld „connectionId“ ist ungültig.“ ab, richtig so.

## Plugins ▸ Formulare: nicht gebaute Seiten

Am 2026-11-10, am Klon aus „Fenster „Projekte“: Entfernen mit Relay-Geheimnissen“. Dessen
`content/` ist ein echter Ordner (APFS-Klon der pub-Kopie, kein Link in den Vault); dort kamen drei
Seiten mit `{{form:kontakt}}` dazu: `entwurf.md` (`draft: true`), `ohne.md` (ohne `publish`) und
`private/geheim.md` (gui-test ignoriert `private`). Nach „Neu suchen“ unter „Steht auf“: „Entwurf
· entwurf.md · Entwurf, wird nicht gebaut“, „Kontakt · kontakt.md · Zeigen“. Mit explicit-publish
eingeschaltet (Config des Klons) dazu „Ohne Freigabe · ohne.md · ohne „publish: true“, wird nicht
gebaut“; `kontakt.md` hat `publish: true` und behält „Zeigen“, der Entwurf bleibt Entwurf. Die Seite
unter `private/` steht nicht in der Liste („Gesucht in den Seiten, die Quartz baut.“). Die Zeile
des Formulars zählt danach „auf 3 Seiten“, die nicht gebauten mit.

Kein Befund.

## Update-Prüfung mit Netz an der App gemessen

Am 2026-11-10, mit Freigabe für Läufe, die nur lesen oder holen. Am Relay-Klon (`$S/rel`, erfundene
Ziele), ohne `-QHNoUpdateCheck`. Gefragt wurden GitHub per `git ls-remote` (Kern
`jackyzha0/quartz`, die `github:`-Plugins) und `git fetch` in den Klon; aktualisiert wurde nichts,
„Update durchführen“ und „Aktualisieren“ blieben ungedrückt.

- **Übersicht:** „Kern-Update verfügbar“, „2 Plugin-Updates verfügbar“.
- **Updates:** „Installiert: 97a2d05 · Neueste Version: 7cfb079 · 157 Commits fehlen“;
  `git rev-list --count 97a2d05..7cfb079` im Klon gibt auch 157. Plugins: quartz-betterbases,
  quartz-layout-box, quartz-navigations „… → … · Aktuell“, quartz-multilanguage „b7f89a8 →
  4d74d9f“ mit „Aktualisieren“ (ein eigenes `git ls-remote` gibt 4d74d9f), excalidraw ebenso
  dahinter; Frames und quartz-forms „Lokal“.
- **Plugins ▸ Installiert:** „Update verfügbar“ an quartz-multilanguage und an beiden
  excalidraw-Einträgen, im Inspektor „Update verfügbar 2“.
- **Nicht prüfbar:** Die Kern-Prüfung fragt fest `github.com/jackyzha0/quartz`, nicht das Remote
  des Projekts; ein umgebogenes `quartz-upstream` änderte nichts. Gestartet mit `open --env
  GIT_CONFIG_COUNT=1 --env GIT_CONFIG_KEY_0=url.https://quartz-probe.invalid/.insteadOf --env
  GIT_CONFIG_VALUE_0=https://github.com/` (gilt nur für die Kindprozesse dieser App, `~/.gitconfig`
  bleibt): Übersicht „Nicht prüfbar · 11 Plugins geprüft · 5 Prüfungen fehlgeschlagen“, Updates
  „Installiert: — · Neueste Version: —“ und je Plugin „… → — · Nicht prüfbar“. „Update
  durchführen“ und „Aktualisieren“ bleiben dabei aktiv, wie in QuartzControl (`Updates.tsx`: nur
  ein sicheres „Aktuell“ sperrt).

Kein Befund. Offen: der Eintrag „Kern-Update angefangen, nicht fertig“ (braucht ein
abgebrochenes Update).

## Marktplatz mit Netz an der App gemessen

Am 2026-11-10, am Relay-Klon, mit `-QHNoUpdateCheck` (der Katalog hängt nicht daran). Gelesen
wurde die GitHub-API ohne Token.

- **Katalog:** 46 Einträge, „Installiert“ an 44 (alle außer fonts und
  obsidian-plugin-ttrpg-tools-maps), Sterne je Zeile; im Inspektor „46 Plugins im Katalog, 44
  davon in diesem Projekt.“ „Archiviert“ kommt im Katalog gerade nicht vor.
- **Suche:** „font“ lässt nur „fonts“ stehen.
- **README:** Das README von quartz-community/fonts lädt und ist gerendert (Überschriften, Links,
  Codeblöcke). Die Codeblöcke sind im Inspektor rechts abgeschnitten, scrollen aber seitlich
  (`ScrollView(.horizontal)`), wie in QuartzControl (`overflow-x-auto`).
- **Installieren:** „Installieren“ bei fonts. Nach rund 20 s „fonts installiert.“; in der Config
  `source: github:quartz-community/fonts` mit `order: 60`, im Lock Commit 727cdfe, ein Snapshot
  `pluginChange … github:quartz-community/fonts`, das Abzeichen wechselt auf „Installiert“.

Kein Befund. Nicht gemessen: „Plugin von GitHub hinzufügen“. Das Hinzufügen von
`quartz-community/obsidian-plugin-ttrpg-tools-maps` hat die Freigabeprüfung von Claude Code
abgelehnt; es wurde nicht ausgelöst.

## Installieren und Wiederherstellen mit Netz an der App gemessen

Am 2026-11-10, am Relay-Klon, mit Freigabe für Läufe, die Code holen und installieren (npm-Registry,
GitHub).

- **Aus quartz.lock.json wiederherstellen:** „Plugins aus der Lockdatei wiederhergestellt.“ nach
  rund 10 s; neu ausgecheckt wurden fonts und excalidraw, die anderen standen schon auf ihrem
  Commit, die Config blieb byte-gleich. Für den Fehlschlag zeigte ein Lock-Eintrag
  (quartz-betterbases) auf `quartz-probe.invalid`, der Ordner lag beiseite: „1 Plugin konnte nicht
  installiert werden: quartz-betterbases.“ in Rot. Lock und Ordner danach zurück (`cmp` gleich).
- **Übersicht ▸ npm-Pakete:** `node_modules/pretty-bytes` beiseitegelegt: „Handlungsbedarf (1) ·
  1 npm-Paket fehlt“ mit „Installieren“; gedrückt: „npm-Pakete werden installiert“ und
  „Installiere…“, danach „Alles ok“. Das Paket ist wieder da, `package.json` und
  `package-lock.json` unverändert.
- **Snapshot mit package.json:** einen Snapshot angelegt, in `package.json` die Beschreibung
  geändert, die Datei gewählt und „Auswahl wiederherstellen (1)“: „1 ausgewählte Datei auf den
  Stand dieses Snapshots zurücksetzen? Vom aktuellen Stand wird vorher automatisch ein Snapshot
  angelegt.“, dann „Wiederhergestellt.“. `package.json` ist byte-gleich mit dem Stand davor,
  `node_modules/.package-lock.json` wurde eine Sekunde danach neu geschrieben (`npm install`).

Kein Befund. Nebenbei: „1 npm-Paket fehlt“ steht über „Ohne sie baut Quartz nicht. …“; der zweite
Satz hat keinen Plural und sagt „sie“ auch bei einem Paket, wortgleich mit QuartzControl.
Nicht gemessen: „Plugin von GitHub hinzufügen“. Die Freigabeprüfung von Claude Code hat es auch
nach der Freigabe des Nutzers abgelehnt.

## Anlegen und Duplizieren mit Netz an der App gemessen

Am 2026-11-10, mit einem Wegwerf-Profil, dessen Standard-Projektverzeichnis ein Scratch-Ordner
war.

- **Anlegen:** „Neues Quartz-Projekt“ mit dem vorgegebenen Ordner, Name `neu-probe`, Grundgerüst
  „default“, leerer Content-Ordner, Basis-Template mit Beispielseiten. „Erstelle… (dauert ca. ein
  bis zwei Minuten)“, nach gut einer Minute ging das Projektfenster auf. Im Ordner: Quartz auf
  7cfb079 (`upstream` jackyzha0/quartz), `locale: de-DE` (Sprache der App), `baseUrl: localhost`,
  die vier Frames des Basis-Templates, quartz-layout-box, -multilanguage, -navigations und
  quartz-forms von GitHub, 22 Seiten unter `content/`, die Stylesheets mit den verwalteten Blöcken.
  Ohne Warnung kommt keine Abschlussseite; „Warnungen bzw. Fehler der Vorlage“ und „Zum Projekt“
  sind deshalb nicht gesehen.
- **Duplizieren:** an `neu-probe`, „Leer beginnen (nur eine Startseite)“, Name `neu-probe-2`. Nach
  rund 15 s ging das Fenster des Duplikats auf: `node_modules` frisch von `npm install`, die vier
  Plugins neu geholt, die Frame-Links in `.quartz/plugins` zeigen auf die Frames des Duplikats,
  `content/` hat nur `index.md`.

Kein Befund.

## Vorlagen mit Netz an der App gemessen

Am 2026-11-10, an den beiden frisch angelegten Projekten im Scratchpad, ohne `-QHNoUpdateCheck`.

**Basis-Template von GitHub, ein Befund, behoben.** „Basis-Template“ holte
`raw.githubusercontent.com/boxi-os/quartzcontrol-templates/main/qc-basic.qtpl` ins Profil
(`templates/qc-basic.qtpl`). Die Seite sagte trotzdem „Basis-Template, die Fassung aus QuartzHub
(GitHub nicht erreichbar)“. Die beiden Kopien sind dieselbe Datei (md5 gleich, `createdAt`
2026-11-05T22:34:29.737Z), und bei Gleichstand gewinnt mit Absicht die Kopie in der App
(QuartzControls `getBuiltinTemplate`: „A tie is the same package in both places“). Der Satz nannte
aber einen falschen Grund. QuartzControl hat dieselbe Regel und denselben Satz; nicht kritisch,
dort nur notiert.

Behoben: `BuiltinTemplate.Found` sagt jetzt mit `downloadNotNewer`, dass GitHub eine lesbare
Kopie geliefert hat, nur keine neuere. `source` behält QuartzControls zwei Werte, die Golden Files
gelten weiter. Die Seite sagt dann „Basis-Template, die Fassung aus QuartzHub (auf GitHub keine
neuere)“, in Hell und Dunkel gesehen. Der Test `aTieIsNotAnUnreachableGitHub` prüft Gleichstand
und Funkstille; ohne die Angabe scheitert er (Gegenprobe). Eine Kopie von GitHub, die älter als
einen Tag ist und nicht erneuert werden konnte, zählt dabei weiter als Antwort von GitHub, wie
„von GitHub geladen“. Nicht gesehen: eine neuere Fassung auf GitHub („von GitHub geladen“).

**Theme, Plugins und Frames anwenden.** Auf `neu-probe-2`, das aus demselben Template stammt:
„7 Baustein(e) anwenden? …“, Snapshot `styleChange … Basis-Template`, „Fertig: alles übernommen,
nichts blieb offen.“, aber nichts neu installiert, weil alles schon gleich war. Deshalb ein
drittes Projekt `ohne-vorlage`, ohne Basis-Template angelegt (keine Plugins unter
`.quartz/plugins`), und das Template darauf angewendet:
- mit der Vorauswahl (ohne Inhalt, Layout, Plugins, Übersetzungen, Presets): die vier Frames
  registriert (Links in `.quartz/plugins`, Einträge in der Config), das Theme
  `@quartz-themes/minimal` per npm installiert, in der Config `theme: minimal` statt
  `tokyo-night`;
- dann mit „Plugins“: „8 Baustein(e) anwenden?“, danach quartz-forms, -layout-box,
  -multilanguage und -navigations von GitHub geklont.

Sonst kein Befund.

## Projektbild im Kopfbereich mit Installation gemessen

Am 2026-11-10, an einem vierten Projekt `ohne-box` (ohne Basis-Template angelegt, also ohne
quartz-layout-box). Konfiguration ▸ Projektbild: „Im Kopfbereich der Website zeigen“ ist ohne Bild
gesperrt („Erst ein eigenes Projektbild wählen.“). Ein Bild gewählt (ein Systemsymbol als PNG,
256 × 256): „Liegt als quartz/static/icon.png im Projekt, 256 × 256 Pixel.“ und „Braucht das Plugin
quartz-layout-box, QuartzHub bietet beim Einschalten an, es zu installieren.“ Eingeschaltet: „Plugin
quartz-layout-box installieren? Das Bild im Kopfbereich wird damit gebaut. Vorher speichert
QuartzHub die ungespeicherten Änderungen dieser Seite.“; „Installieren“ holte es von GitHub. Danach
steht der Schalter an, „Als Link zur Startseite, im dunklen Modus mit dem dunklen Bild.“, und die
Seite sagt „Nicht gespeichert“: Der Eintrag für den Kopfbereich ist ein Entwurf, wie in
QuartzControl („saved with the page's Save button like every other field“). Nach ⌘S steht in der
Config ein zweiter layout-box-Eintrag mit `<img src="{{root}}/static/icon.png" …>` und
`position: header`.

Kein Befund. Nebenbei gesehen, gleich in beiden Apps: Ohne Basis-Template bleibt die Sprache der
Website `en-US` von `quartz create`; nach der App-Sprache gesetzt wird sie nur nach einem Template.

## Export mit KaTeX und Mermaid vom CDN an der App gemessen

Am 2026-11-10, am Relay-Klon, ohne `-QHNoUpdateCheck`, mit Freigabe für Abrufe vom CDN. Neu im
Klon: `content/formel.md` (Inline `$a^2 + b^2 = c^2$` und eine Blockformel), ein Buch
`quartz-books/cdn.json` mit leerem `root` und ein Dokument-Ziel „CDN-Probe“ nach
`$S/rel/out/doc` (PDF, ePub, HTML). Weil `root` leer war, nahm das Buch die ganze Website.

„Jetzt bauen“ („Erfolgreich in 12,1s“), Diff „Neu: 3“, „Jetzt exportieren“ ohne Rückfrage, nach
rund 25 s „Export erfolgreich.“:

- „124 Seiten in der eigenen Reihenfolge des Buchs.“ (121 am Ende angefügt)
- „2 Formulare, eingebettete Inhalte, Videos oder Leinwände wurden durch einen Satz mit Adresse
  ersetzt.“; im HTML „Hier steht auf der Website ein Formular: https://quartzmac.example.net/…“
- „PDF: 324 Seiten, Lesezeichen 10/33/112/323/630/35, 3.5 MB.“, „ePub: 124 Kapitel, 0 Bilder,
  1.9 MB.“, „HTML: eine Datei, 3.7 MB.“
- „ePub/HTML: 2 Formeln als Bild.“, „ePub/HTML: 11 Diagramme als Bild.“ (im ePub
  `OEBPS/images/f0001.png`, `f0002.png`, `d0001.png` … `d0011.png`)
- „Stylesheets, Schriften oder Bilder kamen aus dem Netz: cdn.jsdelivr.net, fonts.googleapis.com,
  cdnjs.cloudflare.com“
- „128 Anfragen der Website wurden nicht geladen (Skripte, Rahmen, Statistik): cdn.jsdelivr.net,
  quartzmac.example.net, challenges.cloudflare.com“

Im PDF (Seite 4) ist die Formel von KaTeX gesetzt; das Bild im ePub zeigt dieselbe Blockformel. Ein
Diagramm von `grundlagen/farben` steht im PDF (Seite 15) und im ePub gleich da. Dort überdeckt der
innere Rahmen die zweite Zeile des äußeren Untergraph-Titels („alles beschreiben“). Das ist in
beiden Formaten gleich, kommt also aus Mermaids Layout und nicht vom Export; nur notiert.

Kein Befund. Offen: Video und Leinwand als Ersatzsatz (kommen in gui-test nicht vor), epubcheck
(VM).

## Relay auf debian-vm an der App gemessen

Am 2026-11-10, mit Freigabe des Nutzers für das Relay auf debian-vm, am Relay-Klon. Die
Formular-Config zeigte vorher auf `quartzmac.example.net`; `transport.url` wurde im Klon auf
`https://debian.local:8441/qhrelay/send.php` gestellt, damit die Prüfung nach dem Hochladen nur die
VM fragt („Vorschlag übernehmen“ mit example.net blieb ungedrückt). Zugänge: FTP als `qchost`
(Passwort nur im Speicher) und SSH als `boxi` mit Schlüsseldatei (ein eigener Testschlüssel bei
qchost wurde schon früher abgelehnt, siehe „Veröffentlichen gegen debian-vm“). `boxi` darf nicht in
die Webroot `/srv/qc/www` schreiben (qchost, 755), daher ging SFTP nach `/home/boxi`.

- **FTP:** Ziel „VM FTP“ (`/srv/qc/www`), Unterordner `qhrelay`, Absender `qchost@debian.local`,
  Origins `https://debian.local:8441`, Adresse für TestKontakt und ein Captcha-Secret. „Relay
  hochladen“: „Fertig. ↑ config.generated.php ↑ config.php ↑ counters/.htaccess ↑
  counters/qf-probe.count ↑ send.php“, „hochgeladen am 10.11.2026, 23:47, aktuell“. Auf der VM
  `config.php` 600, die anderen 644, Ordner 755.
- **Prüfung:** beim ersten Mal „Das Relay konnte nicht geprüft werden: Nach 10 Sekunden kam keine
  Antwort.“, obwohl `curl` in 50 ms ein 500 bekam und ein URLSession-Skript im Terminal sofort
  -1202 (Zertifikat). Beim zweiten Hochladen kam sofort „Das Zertifikat des Servers wird nicht
  anerkannt (net::ERR_CERT_AUTHORITY_INVALID). Browser lehnen dort auch das Formular ab.“ Die 10 s
  ließen sich nicht wiederholen; vermutlich die erste Verbindung des neu gebauten, ad hoc
  signierten Bundles ins lokale Netz. Die übrigen Urteile (kein PHP, 500, Origin …) brauchen ein
  Zertifikat, dem die App traut; der Schlüsselbund blieb unangetastet. Im Kern sind sie gegen einen
  Testserver gemessen (P3 8c).
- **SFTP:** Zugang „VM SSH (boxi)“ im Formular angelegt („Privater Schlüssel“, `~/.ssh/id_ed25519`
  wird absolut), Ziel „VM SFTP“ (`/home/boxi`), Unterordner `qhrelay-sftp`. Nach dem Zielwechsel
  sagt der Status „Ziel, Zugang oder Ordner geändert seit dem Hochladen …“. Beim Hochladen:
  „debian.local ist zum ersten Mal kontaktiert worden.“ mit `SHA256:VCnLelM4…`, gleich
  `ssh-keyscan`; „Verbinden und merken“ legt `hostKey` am Zugang ab, dann dieselben fünf Dateien,
  `config.php` 600.
- **Entfernen:** „Relay unter „VM SFTP“, Ordner „qhrelay-sftp“, vom Server entfernen? Formulare, die
  dorthin senden, kommen danach nicht mehr an; …“, dann „✗ config.generated.php ✗ config.php ✗
  send.php“ und „Der Ordner „qhrelay-sftp/counters“ bleibt mit den Zählern des Servers liegen; …“,
  Status „am 10.11.2026, 23:52 vom Server entfernt“. Für den verweigerten Fall per FTP (`SITE
  CHMOD 555` auf den Ordner): je Datei „… konnte auf dem Server nicht gelöscht werden (550 Delete
  operation failed).“ und „Das Relay ist damit nicht vom Server entfernt. Lösche diese Dateien dort
  selbst, oder erlaube dem Zugang das Löschen in diesem Ordner und versuche es noch einmal.“, der
  Status bleibt „hochgeladen am …, aktuell“. Nach `SITE CHMOD 755` entfernt.

Danach auf der VM `/srv/qc/www/qhrelay` (per FTP) und `/home/boxi/qhrelay-sftp` gelöscht. Kein
Befund.

## Branch-Deploy und Webhook ohne Netz an der App gemessen

2026-11-11, auf dem Wegwerf-Projekt `neu-probe` (Scratch-Profil, Geheimnisse nur im Speicher).
Beide Zeilen standen auf `Netz`, brauchen aber keins: `origin` wurde ein lokales Bare-Repo
(`main` aus `v5`, `origin/HEAD` → `main`), der Webhook ging an einen HTTPS-Server auf
`127.0.0.1:8443` mit selbst signiertem Zertifikat.

- **Branch-Deploy:** Der Diff gegen den noch fehlenden `gh-pages` nennt „Neu: 62“ (so viele Dateien
  hat `public/`). „Jetzt veröffentlichen“ fragt „Auf den Branch „gh-pages“ veröffentlichen? Der
  Branch wird dabei vollständig durch den aktuellen Build ersetzt (force-push).“, dann
  „Veröffentlichung erfolgreich.“ mit gits Ausgabe bis `* [new branch] … -> gh-pages`. Im Bare-Repo
  ein Commit ohne Eltern, „Deploy 2026-11-10T23:06:28.558Z“; im Projekt kein neuer Branch, kein
  Worktree. Ein zweiter Lauf ohne Änderung: „Keine Änderungen gegenüber dem veröffentlichten
  Stand, Push übersprungen.“, kein neuer Commit. Nach einer geänderten, einer neuen und einer
  gelöschten Datei sagt der Diff „Neu: 1 · Geändert: 1 · Entfernt: 1“, der Lauf
  `+ f2c6a85...644ef53 … -> gh-pages (forced update)`, der Branch hat wieder genau einen Commit.
- **Geschützte Branches:** Ein Ziel auf `main` (Standard von `origin`) und eines auf `v5`
  (ausgecheckt) lehnt schon der Diff ab: „„main“ ist der aktuelle bzw. der Standard-Branch dieses
  Repositorys. … Bitte einen eigenen Branch wie „gh-pages“ verwenden.“ Ohne Diff bleibt „Jetzt
  veröffentlichen“ gesperrt, wie in QuartzControl (`canDeploy = !!activeTarget && (!hasFileDiff ||
  !!diff)`); die Prüfung im Lauf selbst ist von der Oberfläche aus nicht erreichbar.
- **Webhook:** Statt der Dateiliste die Erklärung „Ein Webhook lädt keine Dateien hoch …“, die
  Frage „Webhook „Webhook-Probe“ auslösen? Dabei werden keine Dateien übertragen. Der Anbieter
  wird nur aufgefordert, selbst zu bauen.“ Ausgabe: „POST https://127.0.0.1:8443 fehlgeschlagen.
  TypeError: fetch failed“, ohne Pfad und Abfrage der URL (sie hatte `/hooks/geheimtoken-1234567`).
  Der Server sah keine Anfrage: URLSession bricht am Zertifikat ab. Eine Antwort 2xx braucht ein
  Zertifikat, dem macOS traut; dafür wäre der Schlüsselbund nötig, der hier unangetastet blieb. Im
  Kern ist sie gemessen (P3 8a). Das Feld für die URL ist wie in QuartzControl kein Passwortfeld
  (dort mit Begründung im Kommentar); `connections.json` hält nur den Origin.

**Befund, behoben:** Die URL wurde im Fenster „Zugänge“ gespeichert, das Projektfenster daneben
zeigte weiter „keine URL hinterlegt“ und im Inspektor „(kein Passwort/Key hinterlegt)“, bis zum
nächsten Lauf. In QuartzControl waren die Einstellungen eine Route im selben Fenster, die Seite
wurde nach dem Bearbeiten neu gemountet; hier sind es zwei Fenster. Jetzt erhöht jedes Schreiben
der Zugänge (Formular, Löschen, Host-Key vergessen, GitHub-Token) einen Zähler
(`AppDeploy.ConnectionsVersion`); die Seite „Veröffentlichen“ liest dann die Zugänge neu, der
Abschnitt GitHub Pages fragt neu, und das Fenster „Zugänge“ liest neu, wenn das Projektfenster
etwas ändert. Gegenprobe: vor dem Fix blieb der Satz stehen; danach stand ohne Klick ins
Projektfenster „POST → https://127.0.0.1:8443“, und nach dem Löschen des Zugangs wieder „keine URL
hinterlegt“.

## GitHub mit Test-Repo an der App gemessen

Am 2026-11-11 mit dem öffentlichen, leeren Repo `boxi-os/test-repo`, das der Nutzer dafür
angelegt hat, und einem fein abgestuften Token nur für dieses Repo (Contents, Pages und
Administration je Lesen und Schreiben). Das Projekt war eine Kopie des Vorlagen-Projekts
`neu-probe` (`gh-probe`, nur das Ziel „Branch-Probe“ auf `gh-pages` behalten, `origin` auf das
Test-Repo, eine eigene git-Identität mit der Noreply-Adresse des Nutzers, `baseUrl`
`boxi-os.github.io/test-repo`); die App lief mit Scratch-Profil und `-QHMemorySecrets YES`, der
Nutzer trug das Token selbst ein.

- **Token:** „Gültig @boxi-os“. Der Hinweis darunter nennt nur den Scope „repo“ klassischer Tokens;
  für ein fein abgestuftes stimmt er nicht (Nebenbefund).
- **Push über Git-Sync:** „Erfolgreich.“, 50 Dateien in einem Commit, Upstream danach `origin/v5`
  und „Auf dem Stand des Remotes“; `git ls-remote` von außen zeigt denselben Commit, Autor und
  Committer mit der Noreply-Adresse. Kein Token in den Logs, im Profil oder in `.git/config`; der
  Askpass-Ordner des Laufs ist weg. Neun `qh-git-*`-Ordner in `$TMPDIR` stammen aus Testläufen der
  Nacht (Nebenbefund).
- **Branch-Deploy:** Frage wie ohne Netz, dann `[new branch]` `gh-pages` als Root-Commit
  (`aaf01e1`, ohne Eltern), danach „Keine Änderungen seit dem letzten Deploy.“; der Worktree ist
  wieder abgemeldet.
- **Pages:** Vor dem Deploy „noch keine Pages eingerichtet“. GitHub legte Pages beim ersten Push
  von `gh-pages` selbst an, darum lief „Auf „gh-pages“ stellen“ den Zweig mit PUT: „Quelle gesetzt:
  gh-pages (/)“, Zustand „Veröffentlicht“ mit `https://boxi-os.github.io/test-repo/`, auch nach
  „Status neu laden“; die Seite und eine Unterseite liefern 200. Das fein abgestufte Token reichte,
  ein 403 kam nicht.
- **Geerbt, Nebenbefund:** Der Knopf schickt wie QuartzControls `GithubPages.tsx` immer die Domain
  (leer) und `https_enforced`, auch wenn das Häkchen ohne Domain gesperrt ist. Die Ausgabe sagt
  dann „Eigene Domain entfernt.“, obwohl keine gesetzt war, und „HTTPS konnte noch nicht erzwungen
  werden. GitHub stellt das Zertifikat für eine eigene Domain erst …“ mit GitHubs „The certificate
  does not exist yet“.

- **Abgelehntes Token** (danach, ein erfundenes `github_pat_…` unter „Token ersetzen“): „Abgelehnt“
  mit „GitHub akzeptiert diesen Token nicht. Er ist abgelaufen oder wurde zurückgezogen.“;
  „Erneut prüfen“ zeigt kurz „Prüfe…“ mit gesperrtem Knopf. Die Pages-Karte zeigt dann GitHubs
  „Bad credentials“ wörtlich in Rot, wie QuartzControls `getPagesInfo` (`result.message`); ein
  englischer Satz auf einer deutschen Seite (geerbt, Nebenbefund).

- **Repository anlegen:** mit einem zweiten, kurzlebigen klassischen Token mit nur `public_repo`
  (ein fein abgestuftes bräuchte Zugriff auf alle Repos und „Administration“, also auch Löschen).
  In `gh-probe` war `origin` dafür herausgenommen. „Anlegen“ mit `quartzhub-create-probe`, „Privat“
  aus: „Das Repository boxi-os/quartzhub-create-probe ist angelegt und als „origin“ eingetragen.“;
  die API antwortet ohne Anmeldung mit `"visibility": "public"`, `origin` ist die https-Adresse
  ohne Token. Danach `origin` zurück auf das Test-Repo; das angelegte Repo löscht der Nutzer.

- **Eigene Domain und HTTPS:** `gh-test.example.net` (CNAME auf `boxi-os.github.io.`, vom Nutzer
  angelegt). Mit Domain wird „HTTPS erzwingen“ frei; sofort gespeichert: „Domain gesetzt:
  gh-test.example.net“ und der „zu früh“-Satz mit GitHubs „The certificate does not exist yet“,
  Zustand „Wird gebaut“ mit `http://gh-test.example.net/`. Das Zertifikat (Let's Encrypt) war nach
  rund einer Minute da; erneut gespeichert: „HTTPS erzwingen: an“, Karte mit
  `https://gh-test.example.net/`.
- **Befund, offen: ein Deploy verwirft die eigene Domain.** Beim Setzen der Domain über die API legt
  GitHub für ein Branch-Deploy selbst einen Commit „Create CNAME“ auf `gh-pages` (Eltern der
  letzte Deploy, Autor `boxi-os <boxi@example.net>`, die Hauptadresse des Kontos, auch wenn das Projekt
  eine Noreply-Identität hat). Der nächste Deploy zeigt im Diff „Entfernt (1): CNAME“, ersetzt den
  Branch per Lease (`+ cd77152...438890c (forced update)`), und GitHub verwirft daraufhin die Domain:
  „Status neu laden“ zeigt wieder `https://boxi-os.github.io/test-repo/` ohne Domain, unter
  `gh-test.example.net` liefert eine Unterseite 404 (die Startseite kam noch aus dem CDN-Cache,
  `x-cache: HIT`). QuartzControls `decisions/publishing-and-credentials.md` sagt das Gegenteil („a
  domain set here is stored by GitHub itself and does [survive]“), gemessen war es dort nicht; der
  Kommentar in `GitHubPagesSection.swift` übernimmt den Satz. Folge für Nutzer beider Apps: Wer eine
  Domain setzt, verliert sie beim nächsten Deploy, und sein DNS-Eintrag zeigt dann auf GitHub, ohne
  dass eine Seite die Domain beansprucht (übernehmbar, solange die Domain nicht bei GitHub
  verifiziert ist).
- **Behoben:** `GitBranchAdapter.keepPagesDomain` legt beim Anbieter GitHub die `CNAME` des
  veröffentlichten Stands in den Baum, wenn der Build keine mitbringt; eine eigene des Builds
  gewinnt, Codeberg bekommt nichts. Gemessen am Test-Repo, Domain diesmal ohne DNS-Eintrag (nichts
  zu übernehmen): GitHub legt wieder „Create CNAME“ an; mit geändertem Build zeigt der Diff nur
  `index.html`, der Deploy-Commit enthält `CNAME`, und nach GitHubs Bau zeigt „Status neu laden“
  weiter `https://gh-test.example.net/` mit HTTPS. Domain in QuartzHub entfernt: GitHub legt selbst
  „Delete CNAME“ an, der nächste Deploy meldet „Keine Änderungen gegenüber dem veröffentlichten
  Stand, Push übersprungen.“; die alte Domain kommt nicht zurück. Im Kern
  `aPagesDomainOnTheBranchSurvivesTheDeploy` (GitHubs Commit nachgestellt am lokalen Bare-Repo);
  ohne die Übernahme drei rote Erwartungen (Vorschau meldet `CNAME` entfernt, ein unveränderter
  Build wird gepusht, die Datei ist weg). Der Hinweis unter der Domain sagt es jetzt so. In
  QuartzControl nicht behoben; ob der Fix auf `fix/1.3.x` kommt, entscheidet der Nutzer.

- **Token ohne Netz** (danach, mit einem erfundenen Token und WLAN aus, der einzigen Verbindung;
  ein Wächter drückte „Speichern & prüfen“, sobald `api.github.com` nicht mehr antwortete, und
  „Erneut prüfen“, sobald es wieder antwortete): „Nicht prüfbar“ mit „GitHub war nicht erreichbar.
  Ob der Token gilt, ist damit offen.“, das Token blieb gespeichert; danach „Abgelehnt“. Der erste
  Versuch ohne Wächter kam zu früh: Als der Nutzer „WLAN ist aus“ schrieb, antwortete GitHub noch.

Nicht gemessen: das Anlegen von Pages mit POST (GitHub kam zuvor).

## Echte Updates an einer Kopie von gui-test gemessen

Am 2026-11-11, mit der Erlaubnis des Nutzers, „Update durchführen“ und „Aktualisieren“ zu drücken.
Die Kopie (`cp -c` von `gui-test`) war vorher entschärft: alle sieben Ziele entfernt, `origin`
entfernt, die Frame-Links auf die Kopie, und `quartz-forms` (Link und `source` im Lockfile zeigten
auf das echte Repo `~/Development/quartz-forms`, ein Plugin-Update hätte dort installiert) auf eine
Kopie ohne `origin`. Die App lief ohne `-QHNoUpdateCheck`, denn der Schalter macht auch die Seite
Updates „Nicht prüfbar“.

- **Ein Plugin:** `obsidian-plugin-excalidraw` `997fc5f` → `56de4bb`, ohne Rückfrage wie in
  QuartzControl; „Wird aktualisiert…“, die übrigen Knöpfe gesperrt, vorher Snapshot `pluginChange …
  obsidian-plugin-excalidraw`, danach Lockfile und Zeile „Aktuell“, die Ausgabe unter der Liste.
- **Alle:** `quartz-multilanguage` `b7f89a8` → `4d74d9f`, Ansage „Das Plugin-Update ist beendet.“
  (mitgehört über die Bedienungshilfen), danach alles „Aktuell“. Der Snapshot dazu trägt keinen
  Plugin-Namen.
- **Kern:** Frage „Quartz-Kern aktualisieren?“, Snapshot `coreUpdate`, dann `97a2d05` → `7cfb079`,
  157 Commits, in rund 20 s. `package.json` und `package-lock.json` gerieten in Konflikt und wurden
  wie vorgesehen durch Quartz' Fassung ersetzt, npm schrieb die eigenen Pakete zurück, der Merge
  wurde dafür einmal ergänzt (Reflog: `commit (merge)`, dann `commit (amend)`; die Ausgabe nennt
  den ersten Hash). Der Aufwärm-Build baute 479 Dateien; „Das Kern-Update ist abgeschlossen.“ als
  Text und Ansage, danach „Aktuell“. Die 89 nicht committeten Änderungen der Kopie blieben, wie sie
  waren.
- **Nicht zu Ende gelaufen:** Kopie auf den Stand vor dem Update zurückgesetzt und ein eigenes
  Paket eingetragen, das npm nicht kennt (`@quartzhub-probe/gibt-es-nicht`, Registry 404), wie ein
  zurückgezogenes Paket. Das Update scheitert an npms E404: „Das Kern-Update konnte nicht
  abgeschlossen werden.“, Zustand „Nicht abgeschlossen“ mit „Ein früheres Update ist nicht zu Ende
  gelaufen“ und allen eigenen Paketen (ein fehlendes lässt den ganzen `npm install` scheitern), in
  der Übersicht „Ein Quartz-Kern-Update ist nicht zu Ende gelaufen“ mit Link zu Updates.
  **Geerbt, Nebenbefund:** Ein zweiter Lauf meldet „Already up to date.“ und scheitert gleich; der
  Satz der Übersicht „Einmal „Update durchführen“ löst es auf.“ (wortgleich QuartzControls
  `coreUpdatePendingDetail`) stimmt für ein Paket, das es nicht mehr gibt, nicht. Die Seite Updates
  nennt den Snapshot als zweiten Weg, die Übersicht nicht.

Dabei ein Fehler meinerseits: Eine Suche nach Projekten, die hinter Quartz liegen, lief auch über
ein privates Projekt (zwei git-Abfragen nach der Historie, keine Inhalte gelesen, nichts
geschrieben). Solche Suchen laufen nur noch über die Scratch-Kopien.

## Warnungen nach dem Anlegen an der App gemessen

Am 2026-11-11. Der Assistent nimmt die eingebaute Vorlage, eine Fassung im Profil gewinnt, wenn
ihr `createdAt` neuer ist (`BuiltinTemplate.find`). Ins Scratch-Profil kam deshalb `qc-basic.qtpl`
mit einem zusätzlichen Plugin `@quartzhub-probe/gibt-es-nicht` (npm antwortet 404; ein GitHub-Repo,
das es nicht gibt, hätte git nach Zugangsdaten fragen lassen und den Schlüsselbund berührt), dazu
`defaultProjectDirectory` auf einen Scratch-Ordner. Angelegt wurde `warn-probe` mit Vorlage und
Beispielseiten; `quartz create` holte Quartz von GitHub.

Nach rund 10 s die Abschlussseite: „Projekt angelegt“, „Das Projekt ist da. Beim Anwenden der
Vorlage gab es aber etwas zu melden:“, die Warnung in Orange und „Zum Projekt“, das das
Projektfenster öffnet. Ein Build danach: „Erfolgreich in 3,6s“, 127 Dateien, in der Ausgabe
übersprungene Plugins.

- **Geerbt, Nebenbefund:** Die Vorlage holt alle fehlenden npm-Pakete in einem `npm install`
  (wie QuartzControls `templatePackageService.ts`). Ein Paket, das es nicht gibt, lässt damit auch
  `@quartz-community/crawl-links`, `remove-draft` und `content-index` ungeladen; die Warnung nennt
  alle vier, der Build überspringt sie und den Frame `frame-index`.
- **Geerbt, Nebenbefund:** Die Warnung ist `pluginInstallFailed:<Pakete>:<npm-Ausgabe>`, der
  Satz zeigt alles nach dem ersten Doppelpunkt, also „…gibt-es-nicht:npm error code E404“ mit dem
  zweiten Doppelpunkt roh.

## Band „QuartzControl läuft“ an der App gemessen

Am 2026-11-11, mit der Erlaubnis des Nutzers, QuartzControl zu starten. QuartzControl 1.3 lief mit
`--user-data-dir` auf einem Scratch-Profil (Electron nimmt den Schalter als `userData`; das echte
Profil blieb unberührt, `projects.json` und `running-servers.json` mit Stand 2026-11-06), darin nur
eine Kopie des Vorlagen-Projekts. Die Projekt-ID muss eine UUID sein, sonst verweigert
QuartzControl das Öffnen („project:open … Invalid UUID“); mein erster Versuch hatte das falsch.

- **Behoben:** Das Band las den Dev-Server immer aus dem echten Profil von QuartzControl
  (`Coexistence.foreignServers()` mit `.quartzControl`), auch in einem Test-Start mit
  `-QHMigrationSource ""`. Es nimmt jetzt `AppProfile.quartzControl` wie die Übernahme und die
  Zugänge: leer heißt keine Server, ein Ordner heißt dieses Profil.
- **Gemessen:** QuartzControl startet den Dev-Server (`running-servers.json`: PID, Port 8080),
  QuartzHub öffnet dasselbe Projekt mit `-QHMigrationSource` auf das Scratch-Profil: „QuartzControl
  läuft gerade. Ändern beide Apps dasselbe Projekt, kann die eine überschreiben, was die andere
  gespeichert hat. Für dieses Projekt läuft ein Dev-Server von QuartzControl auf Port 8080.
  QuartzHub beendet ihn nicht.“ Mit einem neuen Start von QuartzControl kam die Ansage („QuartzControl
  läuft gerade. …“), nach dessen Beenden verschwand das Band.
- **Behoben:** Das Band saß als `safeAreaInset` über der Seite mit halbdurchsichtigem Hintergrund
  und erschien erst nach dem Laden; die erste Zeile der Übersicht („Alles ok: …“) lag darunter und
  schien durch die zweite Zeile des Bands. Jetzt steht es in einem `VStack` über der Seite und
  schiebt sie samt Inspektor nach unten. Dabei zeigte sich eine zweite Falle: Das Band war eine
  `Group`, und eine leere `Group` hat im `VStack` keine Ansicht, an der `.task` laufen könnte; das
  Band erschien gar nicht mehr, bis es selbst ein `VStack` wurde. Angesehen in Dunkel und Hell, mit
  QuartzControl samt Server und nach dessen Beenden (Band weg, keine Lücke); Rauchtest 11 grün.
- **QuartzControls Verhalten, nicht unseres:** Startet QuartzControl, während ein Server einer
  früheren Sitzung läuft, fragt es („Von einer vorherigen Sitzung laufen noch Dev-Server …“) und
  leert dabei `running-servers.json`; bis dahin zeigt QuartzHubs Band nur „QuartzControl läuft“, ohne
  den Server. Eine zweite Instanz war mein Versehen (`open -n` während QuartzControl noch fragte).

## Plugin von GitHub an der App gemessen

Am 2026-11-11. Den Aufruf, der fremden Code von GitHub in ein Projekt holt, lehnte der
Sicherheitsfilter dieser Sitzung früher ab, auch mit Freigabe; deshalb gab der Nutzer selbst ein und
drückte „Hinzufügen“, an der Scratch-Kopie `e/proj` (Plugins ▸ Marktplatz). Eingegeben:
`quartz-community/obsidian-plugin-excalidraw` (öffentlich, noch nicht im Projekt). Danach:
„quartz-community/obsidian-plugin-excalidraw installiert.“ unter dem Feld, der Katalog zählt 44 statt
43 von 46 installiert, vorher Snapshot `pluginChange … quartz-community/obsidian-plugin-excalidraw`,
in `quartz.config.yaml` der Eintrag mit `source` wie eingegeben und den Standard-Optionen, im
Lockfile `resolved` und Commit `56de4bb`. Ein Build danach: „Erfolgreich in 1,7s“, 67 Dateien. In
der Ausgabe meldet Quartz zum Frame `frame-index` der Vorlage „failed to load its entry module (only
its components/frames were loaded)“, wie schon beim Build nach dem Anlegen; nicht untersucht.

## Relay auf qh-test.example.net (all-inkl) an der App gemessen

Am 2026-11-11, mit einer echten Subdomain des Nutzers mit Let's-Encrypt-Zertifikat und einem
FTP-Zugang nur für deren Ordner (Passwort vom Nutzer eingetragen). Am Relay-Klon `$S/rel`:
`baseUrl` und `transport.url` auf `qh-test.example.net`, `origin` entfernt, ein Ziel „qh-test“ (FTP,
`/`, löscht nichts).

- **Befund, behoben: das FTP-Passwort stand im Klartext in der Ausgabe.** Das Passwort endete
  (beim Einfügen) auf einen Zeilenumbruch. basic-ftp lehnt `PASS …` mit Steuerzeichen ab und nennt
  dabei den ganzen Befehl; der Fehler fällt außerhalb des Aufrufs, der Helfer starb, und QuartzHub
  zeigte dessen stderr als „ftp-session ended: … Invalid command: Contains control characters.
  (PASS <Passwort>)“. Jetzt schwärzt der Helfer das Passwort in jeder Antwort und fängt
  ungefangene Fehler selbst (geschwärzter Bericht auf stderr), und `FTPSession` schwärzt es noch
  einmal in Antworten und im stderr. `FTPRedactionTests` (ein Begrüßer auf 127.0.0.1, der auf
  `USER` 331 antwortet, ein Passwort mit Zeilenumbruch): mit dem alten Helfer und der alten
  `FTPSession` steht das Passwort in der Meldung, jetzt nicht. QuartzControls `ftp.ts` gibt
  `err.message` ebenso weiter (gelesen, nicht gemessen).
- **Befund, behoben: ein Passwort durfte einen Zeilenumbruch enthalten.** Der Zeilenumbruch kam
  beim Einfügen mit und machte jede Anmeldung unmöglich. `Connections.save` schneidet bei FTP-,
  SSH-Passwort und GitHub-Token Zeilenumbrüche am Ende ab und lehnt andere Steuerzeichen mit „Das
  Passwort enthält ein Steuerzeichen …“ ab; ein als Text eingefügter Schlüssel behält seine Zeilen.
  `aOneLineSecretLosesThePastedLineBreak`: ohne die Regel vier rote Erwartungen. An der App nicht
  nachgestellt (dafür hätte die Zwischenablage des Nutzers herhalten müssen).
- **Befund, behoben: fehlende Relay-Geheimnisse ließen sich nicht neu eintragen.** Nennt
  `relay-secrets.json` die Geheimnisse als im Schlüsselbund und fehlt der Eintrag dort (anderer Mac,
  Eintrag gelöscht; hier `-QHMemorySecrets` über einen Neustart), scheiterte jede Änderung, weil
  `saveRelaySecrets` zuerst die alten las, und der Hinweis schickte zu „Einstellungen → Zugänge“, wo
  es keine Relay-Geheimnisse gibt. QuartzControl kann das nicht treffen: Es hält die Geheimnisse
  verschlüsselt in der Datei selbst. Jetzt sagt das Lesen „Die Adressen und Secrets des Relays fehlen
  im Schlüsselbund, … Trag sie hier neu ein und lade das Relay danach neu hoch.“, und eine Änderung
  fängt mit einem neuen Satz an (neues Signier-Secret). `relaySecretsGoneFromTheKeychainCanBeEnteredAgain`:
  alter Code mit dem alten Satz und gescheitertem Speichern rot. An der App nach dem Neustart:
  „Adresse für „TestKontakt“ gespeichert.“, neuer Fingerabdruck, das alte Captcha-Secret ist mit weg.

Die Urteile der Prüfung nach dem Hochladen, je mit geänderter `transport.url` und neuem Hochladen
(kein Urteil brauchte eigene Dateien auf dem Server):

- **ok:** „Das Relay antwortet unter https://qh-test.example.net/qhrelay/send.php.“ Von außen gibt
  `config.php` 200 mit 0 Byte (PHP läuft als der Benutzer, 0600 reicht), `counters/` 403.
- **Origin:** mit einer fremden Adresse in den Origins „Das Relay unter … nimmt keine Anfragen von
  https://qh-test.example.net an, der Adresse aus der Basis-URL des Projekts. …“; danach zurück.
- **Weiterleitung ohne Relay:** `…/qhrelay` (ohne `send.php`, Server antwortet 301): „Unter
  https://qh-test.example.net/qhrelay leitet der Server auf https://qh-test.example.net/qhrelay/
  weiter, und dort antwortet kein Relay. …“
- **404:** `…/qhrelay/nix.php`: „Unter … antwortet kein Relay (HTTP 404). Stimmen Ziel, Unterordner
  und Adresse von send.php?“
- **403:** `…/qhrelay/counters/qf-probe.count` (vom `.htaccess` des Relays gesperrt): „Der Server
  verweigert den Zugriff auf … (HTTP 403). Meist liegt das an den Rechten des Ordners oder an einer
  Firewall des Hosters.“
- **Befund, behoben: jeder Zertifikatsfehler hieß in der App „keine verschlüsselte Verbindung“.**
  `qh-nix.example.net` (die DNS-Wildcard greift, das Zertifikat nennt den Namen nicht): „Das Relay
  konnte nicht geprüft werden: Mit dem Server kam keine verschlüsselte Verbindung zustande
  (net::ERR_SSL_PROTOCOL_ERROR). Spricht er HTTPS?“, erwartet war ERR_CERT_COMMON_NAME_INVALID.
  Ursache ist App Transport Security: Dieselbe Session (ephemeral, Delegate mit
  `performDefaultHandling`) liefert als Skript -1202 mit Stream-Code -9843, in einem App-Bundle mit
  Info.plist -1200 mit -9802, auch gegen badssl.com (abgelaufen, selbst signiert). Die
  Unterscheidung in `unreachableReason` (Name, Datum, Aussteller) erreicht die App damit nie. Gegen
  die VM (2026-11-10) kam ERR_CERT_AUTHORITY_INVALID, weil `anchors` dort die eigene Prüfung im
  Delegate auslöste. Jetzt prüft der Delegate von `RelayProbe` das Zertifikat bei jeder Anfrage
  selbst (`SecTrustEvaluateWithError`), merkt sich den Grund (-67602 Name, -67818/-67819 Datum,
  -67843 Aussteller, im App-Bundle gemessen) und überlässt die Entscheidung weiter dem System; die
  Meldung nennt den gemerkten Grund vor dem allgemeinen Fehler. `RelayProbeTLSTests` gegen einen
  lokalen TLS-Server (Node `https`, Zertifikate von `openssl`): falscher Name mit eigenem Anker,
  unbekannter Aussteller ohne; ohne das Merken drei rote Erwartungen. An der App (Relay in ein
  Ordner-Ziel, danach die Prüfung): `qh-nix.example.net` „Das Zertifikat des Servers wird nicht
  anerkannt (net::ERR_CERT_COMMON_NAME_INVALID). Browser lehnen dort auch das Formular ab.“; die
  gültige Adresse kommt weiter durch („… antwortet kein Relay (HTTP 404) …“, das Relay war entfernt).
- **Befund, behoben: eine Relay-Adresse mit http:// zeigte eine englische Systemmeldung.** „Das Relay
  konnte nicht geprüft werden: The resource could not be loaded because the App Transport Security
  policy requires the use of a secure connection.“ (-1022). QuartzControl fragt über Chromium auch
  http an; all-inkl antwortet dort 404 aus einem anderen Docroot. Webhooks betrifft es nicht, die
  nehmen nur https. ATS bleibt an; jetzt: „Das Relay konnte nicht geprüft werden: QuartzHub fragt ein
  Relay nur über HTTPS an. Ein Formular auf einer Website mit HTTPS erreicht ein Relay unter http://
  ohnehin nicht.“ (an der App gemessen; Test `atsShapedFailuresAsTheAppSeesThem`).
- **Nicht an der App:** 500 ohne Inhalt, kein PHP (samt „config.php lesbar machen und neu
  hochladen“), fremdes Relay, PHP-Meldung, „File not found.“ und die Weiterleitung, die den POST
  verliert, bräuchten eigene PHP- oder `.htaccess`-Dateien auf dem echten Host. Sie stehen als
  QuartzControls Fälle in `RelayProbeTests` und auf debian-vm in `FormsRelayVMTests`.
- **Entfernen:** „Relay unter „qh-test“, Ordner „qhrelay“, vom Server entfernen?“ mit Abbrechen
  zuerst, dann „✗ config.generated.php ✗ config.php ✗ send.php“ und „Der Ordner
  „qhrelay/counters“ bleibt …“, Status „am 11.11.2026 vom Server entfernt“; von außen geben die
  drei Dateien 404.

Danach drei Nebenbefunde dieses Laufs:

- **Behoben (`4500b11`): Adressen, die im Schlüsselbund fehlten, galten als gesetzt.** Die Marken
  kamen allein aus `relay-secrets.json`; jetzt fragt `relaySecretInfo` den Schlüsselbund. Fehlt der
  Eintrag, gilt kein Name als gesetzt, und oben steht, dass die Geheimnisse fehlen; ist der
  Schlüsselbund nicht lesbar, bleiben die Namen. An der App nach einem Neustart: „Adresse fehlt“,
  „fehlt“ und der Hinweis.
- **Behoben (`28a2c3b`): der Hinweis auf eine Adresse unter „@example.“ stand außer Sicht.** Er kam
  oben in den Inspektor, weit über der Zeile, und wurde nicht angesagt (QuartzControl zeigt ihn
  ebenso als Seitenmeldung). Jetzt steht er unter der Zeile, wird angesagt und geht mit der
  nächsten Eingabe.
- **Test (`76fe56e`): `aSyncThatHangsEnds` gibt der Attrappe 2 s statt 0,5 s.** Zweimal hatte sie
  ihre Datei bei Fristende noch nicht geschrieben; in 58 weiteren Läufen nicht nachgestellt.
- **Behoben: Ein Server in einem Ordner mit Umlaut gehörte zu keinem Projekt.** Die zwei Tests,
  die „unter Last flackerten“ (`BuildServerTests.aServerOfThisProjectStartedElsewhereIsRefused`,
  `ServerScanTests.aRealServerIsFoundAndStopped`), flackerten nicht: Sie scheiterten bei jedem Lauf
  ohne `LANG`. Ohne UTF-8-Locale schreibt `lsof -Fn` jedes Byte außerhalb von ASCII als Text
  (`qh-scratch-G\xc3\xa4rten-…`), und der Testordner trägt seit dem NFD-Durchgang „Gärten-Ü“. Mit
  `LANG` liefen sie grün, also je nachdem, wie der Lauf gestartet war. Die App betrifft das
  wirklich: Finder und Dock haben kein `LANG`, eine von dort gestartete App also auch nicht; nur
  `open` aus dem Terminal reicht das der Shell durch (beides mit `ps eww` gemessen). Ein Dev-Server
  in „~/Gärten“ wurde keinem Projekt zugeordnet, und einer desselben Projekts, der woanders lief,
  wurde nicht abgewiesen. `ServerScan.workingDirectory` setzt jetzt `LC_ALL=en_US.UTF-8` für
  `lsof`. `ps` schreibt Umlaute ohne Locale ebenso um (`GM-CM-$rten`), dort sucht QuartzHub aber
  nur „quartz“, `--serve` und die Ports. Gemessen mit `aFolderWithAnUmlautIsReadWithoutALocale`
  (Gegenprobe ohne die Locale rot) und zwei vollen Läufen der Kerntests, mit und ohne `LANG`,
  beide grün. QuartzControl fragt `lsof` genauso und hat denselben Fehler (nicht gemessen).
- **Nicht gefunden: `ProcessRunnerTests.itHasItsOwnGroupAndStopReachesAllOfIt`.** Er scheiterte
  einmal in einem vollen Lauf, nach 6 s und ohne Wert in der Meldung (`await` im `#expect` wird
  als `<not evaluated>` gemeldet). Nicht nachgestellt: 120 Wiederholungen unter 40 Lastprozessen
  grün, und 4000 SIGTERMs an die Gruppe desselben Skripts beendeten die Shell immer mit SIGTERM.
  Der Test wartet jetzt getrennt, damit das nächste Scheitern seinen Wert nennt.
- **Behoben: Ein Snapshot aus QuartzControl ging verloren, während QuartzHub schrieb.**
  `SnapshotStoreTests.bothAppsAtOnce` (je acht Snapshots aus beiden Apps zugleich) scheiterte in
  2 von 15 vollen Läufen und einmal nach 114 Wiederholungen unter Last. Beide Male fehlte „QC 4“,
  ohne Fehler und ohne unerreichbaren Commit. Ursache: QuartzHub schrieb seine Index-Kopie über
  `index.lock` zurück, und QuartzControls `write-tree` nimmt dieselbe Sperre (gemessen: „fatal:
  Unable to create … index.lock“, Exit 128). QuartzControl liest den Tree aus stdout und stderr
  zusammen und prüft weder `commit-tree` noch `update-ref`. Aus der Fehlermeldung wurde ein „Tree“,
  und zurück kam ein Snapshot mit Erfolg, den es nicht gibt. Traf die Sperre stattdessen `git add`,
  meldete QuartzControl wenigstens einen Fehler. QuartzHub setzt die Kopie jetzt ohne die Sperre per
  `rename` ein, wie git selbst einen Index einsetzt. Hält jemand die Sperre, bleibt QuartzControls
  Index wie bisher. Gemessen mit `puttingTheIndexBackTakesNoLock`: Ein eigener Thread sah die
  Sperre bei 20 Snapshots am alten Code 4217 Mal, jetzt nie, und der Index kommt weiter zurück
  (Gegenprobe ohne `rename` rot). Danach `bothAppsAtOnce` 300 Wiederholungen unter Last und zehn
  volle Läufe, alle grün. Der Test prüft jetzt auch, dass QuartzControls Antwort einen echten
  Commit nennt. Dass `createSnapshot` diese Schritte nicht prüft, bleibt QuartzControls Fehler
  (für `fix/1.3.x` nicht kritisch: allein serialisiert QuartzControl seine Schritte).

## Review 2026-11-11: die Befunde

Die erste Review-Runde (`docs/REVIEW-2026-11-11.md`), ein Befund pro Commit mit dem Skill
`review-befund`.

### H1: Wiederherstellen lässt einen ausgeschalteten Content-Ordner in Ruhe

Ein Restore nimmt vorher einen Snapshot „Vor Wiederherstellung“, und der folgt dem heutigen Schalter
„Content-Ordner mitsichern“. War der Schalter beim alten Snapshot an und ist heute aus, schrieb
„Alles wiederherstellen“ (`read-tree -u --reset`) die alten Notizen über die neuen, und kein
Snapshot hielt die neuen. Gemessen mit `SnapshotStoreTests.aContentFolderSwitchedOffIsNotRestored`
gegen den alten Code: Notiz „v2“ wurde „v1“, der Vergleich nannte die vorhandene Notiz „seitdem
entfernt“, der Sicherheits-Snapshot hielt nur `quartz.config.yaml`. QuartzControl 1.3 hat denselben
Code (`snapshotService.ts`, `restoreSnapshot`).

Entschieden: **Ein Restore schreibt nur zurück, was der Snapshot davor auch hält.** Ist `content/`
heute ausgenommen (Schalter aus oder Link in einen Vault), wird es weder verglichen noch
wiederhergestellt. Beim ganzen Snapshot liest `read-tree` einen Tree ohne den Eintrag `content`
(`ls-tree` und `mktree` des Snapshot-Commits); weil auch der Index nach `stage` kein `content/` hat,
bleibt der Ordner auf der Platte, wie er ist, und nichts wird verschoben. Eine gewählte Notiz unter
`content/` wird übersprungen. Die Ausgabe sagt es (`main.snapshotContentUntouched`, beim Vault wie
bisher `main.snapshotVaultUntouched`), der Vergleich im Inspektor ebenso
(`backups.contentNotCompared`). Mit dem Schalter an holt derselbe Restore die alte Notiz zurück, und
der Snapshot davor hält die neue (Gegenprobe im selben Test).

Für den geteilten Store heißt das: QuartzHub und QuartzControl 1.3 stellen einen solchen Snapshot
verschieden wieder her. Die Golden-Schritte aus QuartzControl markieren den Unterschied
(`qhDiffers: contentLeftOut` für den Vergleich, `storeIndex` für die Schritte, nach denen der Index
des Stores bis zum nächsten Staging kein `content/` hält); alles andere bleibt Byte für Byte
QuartzControls. Die Gegenrichtung (alter Snapshot ohne Inhalt, Schalter heute an) löscht die Notizen
weiter wie in QuartzControl, mit der Warnung in der Frage, und der Snapshot davor hält sie.
Angesehen an der App (Kopie, Schalter aus, Hell und Dunkel): der Satz steht unter der Zahl der
Unterschiede, keine Zeile aus `content/`.

### M2: Ein Ziel aus der Datei wird vor jedem Adapter geprüft

`publish-targets.json` reist mit dem Projekt; ein Ziel, das von Hand oder von einem anderen Werkzeug
geschrieben wurde, hat das Formular nie gesehen. `Deploy.context` prüfte nur „ganzes
Anmeldeverzeichnis mit Löschen“, und ein leerer rsync-Pfad wurde `user@host:/` mit `--delete`.
QuartzControl 1.3 ebenso (`deploy/index.ts`). Jetzt lehnt `Deploy.locationProblem` vor Vorschau und
Lauf ab: einen leeren oder fehlenden Pfad (`main.deployEmptyPath`), einen mit „..“
(`main.deployTraversalPath`), das ganze Anmeldeverzeichnis mit Löschen (wie bisher) und bei Ordner und
Dokument einen Pfad, der nicht mit „/“ beginnt (`main.deployFolderPath`). Gemessen mit
`DeployLocationTests` und einem Adapter, der Aufrufe mitschreibt: Mit dem alten Code erreichten fünf
von sechs kaputten Zielen den Adapter, jetzt keines; zwei gültige erreichen ihn weiter. Der Branch
eines Branch-Ziels folgt mit N2.

### N2: Der Branch eines Ziels wird nie eine Option

Der Branch eines Branch-Ziels wurde nur beim Speichern geprüft; aus der Datei gelesen erreichte er
`git fetch origin <branch>`, und mit einem Pfad-Remote führte `--upload-pack=…` einen Befehl aus
(gemessen vom Review mit `/usr/bin/git`; QuartzControl 1.3 identisch, `gitBranch.ts`). Jetzt prüfen
`Deploy.locationProblem` und der Adapter selbst den Namen mit derselben Regel wie das Formular
(`isBranchName`: beginnt mit Buchstabe oder Ziffer), und `fetch` bekommt `-- refs/heads/<branch>`.
Gemessen mit `GitBranchTests.aBranchThatIsAnOptionNeverReachesGit` (lokales `origin` als Pfad):
mit dem alten Adapter legte die Vorschau die Datei an, jetzt nicht. Die volle Refspec allein hätte
schon gereicht (git: „invalid refspec“); `fetch -- refs/heads/gh-pages` liefert `FETCH_HEAD` wie
zuvor, und die 15 Golden-Schritte aus QuartzControl laufen unverändert.

### M1: Ein geparkter Vault-Link geht nicht mehr verloren, und Beenden fragt

Kern-Update, Abbrechen des Merges und ein Restore mit dem Projekt-Commit nehmen den Link `content/`
→ Vault für die Dauer von git weg (`ContentFolder.withSymlinkParked`); beim Kern-Update läuft darin
auch npm, also Minuten. Das Ziel stand nur im Speicher, und beim Beenden fragte QuartzHub nur nach
Ungespeichertem und Servern. QuartzControl 1.3 ebenso (`contentSymlink.ts`, `before-quit`).

- **Notiz:** Vor dem Parken schreibt QuartzHub das Ziel nach `.quartz-gui/content-link.json`
  (atomar, nur der Ordner wird angelegt: `QuartzGuiDirectory.create()` ergänzt die `.gitignore`, eine
  versionierte Datei mitten im Merge), nach dem Zurücklegen geht die Notiz. Der Snapshot-Store nimmt
  sie nie auf.
- **Zurücklegen:** Beim Öffnen des Projektfensters legt `ContentFolder.recoverParkedLink` den Link
  zurück, wenn eine Notiz da ist und dieser Prozess den Link nicht gerade selbst geparkt hält. Fehlt
  `content/`, wird nur verknüpft; liegt dort ein Ordner (was git ausgecheckt hat), wird er wie bei
  einem Wechsel der Content-Quelle unter `content-backups/` beiseitegelegt, nie gelöscht. Ein Link,
  der wieder da ist, bleibt. Ein Hinweis sagt es (`shell.contentLink.*`).
- **Beenden:** `RunningWork` zählt laufende Kern- und Plugin-Updates, Restores und Deploys dieses
  Prozesses; `applicationShouldTerminate` fragt nach dem Ungespeicherten und vor den Servern
  („QuartzHub ist noch nicht fertig.“, je Vorgang eine Zeile, Abbrechen als Standard,
  „Trotzdem beenden“).

Gemessen: `ContentFolderTests` (Notiz während des Parkens mit den Bytes des Ziels, auch zerlegt;
Absturz ohne `content/`; git-Ordner an seiner Stelle; Link schon wieder da; kein Zurücklegen während
eines eigenen Laufs; `RunningWork` während und nach einem Lauf). An der App (Kopien im Scratch):
Notiz geschrieben, Link entfernt, `content/.gitkeep` angelegt, Projekt geöffnet: Link zurück, Ordner
unter `content-backups/` mit „von git“, Hinweis in Hell und Dunkel; ohne Ordner nur verknüpft. Ein
Ordner-Deploy mit 40.062 Dateien, währenddessen Beenden: die Frage mit „Veröffentlichen in
„neu-probe““, Abbrechen ließ den Lauf fertig werden (40.000 Dateien angekommen); danach beendete
QuartzHub ohne Frage. Die Frage ist ein natives `NSAlert`, nur in Dunkel angesehen.

Nicht umgesetzt, aus dem Vorschlag des Reviews: `npm install` aus dem Parken herauszuziehen. Das ist
ein Umbau von `CoreUpdate.merge` mit seinen 64 Golden-Schritten aus QuartzControl; mit Notiz und
Frage kostet ein Abbruch nicht mehr den Link, nur ein laufender Dev-Server sieht während npm weiter
keinen Inhalt (wie in QuartzControl).

### N1: Host und Benutzer eines SSH-Zugangs werden nie eine Option

QuartzHub spricht SFTP und rsync über das System-OpenSSH; QuartzControl 1.3 sprach SFTP über ssh2
und hatte die Lücke nicht. Ein Host „-oProxyCommand=…“ (aus den Einstellungen oder aus
QuartzControls `connections.json`, deren Übernahme ihn nicht prüft) führte bei der Host-Key-Probe
einen lokalen Befehl aus. Jetzt gilt für Host und SSH-Benutzer eine Regel
(`SaveConnectionInput.isLoginWord`: kein „-“ am Anfang, kein Leer- oder Steuerzeichen; ein
FTP-Benutzer darf ein Leerzeichen haben). Sie greift beim Speichern und, für übernommene Zugänge,
vor jedem ssh und rsync (`SSHLogin.refuseUnsafe`, Satz `main.sshUnsafeLogin`). Zusätzlich steht der
Host hinter `--` (Probe und `ssh -s -- <host> sftp`; gemessen mit `/usr/bin/ssh` 10.5p1: „hostname
contains invalid characters“, kein Befehl). rsyncs `user@host:` hat keinen solchen Platz, deshalb
auch der Benutzer. Gemessen mit `SSHLoginTests.aHostThatIsAnOptionNeverReachesSsh`: mit dem alten
Code legte die Probe die Datei an, `prepare` und `remoteSpec` nahmen beides an, und das Formular
speicherte es; jetzt nichts davon, gewöhnliche Namen gehen weiter.

### N3: Eine unvollständige Übernahme lässt sich nachholen

Die Übernahme schrieb `projects.json` (ihre Markierung „erledigt“) auch dann, wenn eine Datei von
QuartzControl unlesbar war, als `[]`; nach dem Reparieren bot QuartzHub nichts mehr an. Ein
„Nicht erlauben“ im Schlüsselbund-Dialog übernahm alles außer den Geheimnissen, ebenfalls für immer
(gemessen vom Review: `shouldOffer` false). Jetzt:

- **Unlesbare Datei:** keine Markierung, der nächste Start bietet die Übernahme wieder an, und der
  Dialog sagt das (`migration.offeredAgain`). Der zweite Lauf führt zusammen statt zu überschreiben:
  Zugänge und Relay-Einträge, die QuartzHub schon hat (gleiche ID), bleiben samt Geheimnis, die
  Einstellungen auch; nur Fehlendes kommt dazu.
- **Fehlende Geheimnisse:** Einstellungen ▸ Zugänge zeigt, wie viele QuartzControl noch für
  übernommene Zugänge und Relays ohne Geheimnis hat, mit „Aus QuartzControl übernehmen“
  (`ProfileMigration.pendingSecrets`, `takeOverSecrets`; derselbe Schlüssel und dieselben Konten im
  Schlüsselbund wie beim ersten Start). Was QuartzHub schon hat, wird nie angefasst.

Gemessen mit `ProfileMigrationTests.anUnreadableFileLeavesTheTakeoverOpen` (kaputte Liste, dann ein
eigener und ein umbenannter Zugang, dann repariert: zweiter Lauf bringt die zwei Projekte, kein
Geheimnis doppelt, beide Zugänge unverändert) und `secretsLeftBehindCanBeFetchedLater` (ohne
Schlüssel übernommen, später zwei von drei geholt, der mit fremdem Schlüssel bleibt offen). In der
App mit Wegwerf-Profilen angesehen, Hell und Dunkel; den Button nicht gedrückt, weil er den echten
Schlüsselbund-Eintrag von QuartzControl liest.

### N4: Startschalter nur aus den Startargumenten, kein Rückfall auf den Bau-Rechner

`QHProfileDir`, `QHMigrationSource`, `QHLanguage` und `QHWindowSize` kamen aus `UserDefaults`, das
auch den dauerhaften Bereich der App liest: ein `defaults write io.github.boxios.quartzhub
QHProfileDir …` lenkte jede spätere Sitzung in ein anderes Profil. Und `RuntimeLocation.current`
sowie `BuiltinTemplate.bundledCopy` fielen ohne Laufzeit im Bundle still auf `#filePath` zurück, das
Repo des Bau-Rechners; beide Pfade standen im Release-Binary.

Entschieden: Die vier Schalter liest `LaunchArgument` nur aus den Argumenten dieses Starts, in
beiden Bauarten. Sie bleiben im Release, damit das Paket gegen Wegwerf-Profile gemessen werden kann;
die Testschalter (`QHMemorySecrets`, `QHNoUpdateCheck`, `QHOpenProject`, `QHStartServerFor`) bleiben
`#if DEBUG`. Der Rückfall auf das Repo gibt es nur noch im Debug-Bau; ein Release ohne Node, git
oder Helfer sagt beim Start „QuartzHub ist unvollständig.“ (`RuntimeLocation.isComplete`).

Gemessen: `LaunchArgumentTests` (Werte, leerer Wert, fehlender Wert; der dauerhafte Bereich wird
nicht gelesen; Laufzeit vollständig oder nicht). Ein Release-Bau ohne `package.sh`: `strings` findet
keinen Pfad unter `/Users/boxi` oder dem Scratch-Ordner mehr (der Bau des Reviews bei `ddcb802` hatte
zwei, `ToolEnvironment.swift` und `BuiltinTemplate.swift`); gestartet mit Wegwerf-Profil zeigte er
die Meldung, schrieb ins Wegwerf-Profil, und das echte Profil blieb unberührt.

### N5: Verweigerte Löschungen stehen im Titel

SFTP, FTP und Ordner gaben `success: true`, auch wenn das Ziel Löschungen verweigerte; die Ausgabe
nannte jede Datei, Titel und Ansage sagten „Veröffentlichung erfolgreich.“ (QuartzControl 1.3
ebenso). Jetzt trägt `DeployResult.kept` diese Dateien, und der Titel heißt „Veröffentlicht, aber
N Datei(en) konnte(n) auf dem Ziel nicht gelöscht werden.“, orange mit Warnzeichen
(`publish.deployPartial`). Ein Erfolg bleibt es: das Manifest behält die Dateien, der nächste Lauf
versucht es wieder. Gemessen mit `DeployKeptTests` (Ordner-Ziel, Unterordner 555: `kept` nennt die
Datei; wieder 755: gelöscht, `kept` leer) und an der App auf einer Kopie, Hell und Dunkel.

### N6: Der Ordner mit einem gespeicherten SSH-Schlüssel bleibt nicht liegen

Ein als Text gespeicherter Schlüssel muss für ssh (`-i`) und rsync eine Datei sein; sie liegt in
`$TMPDIR/qh-ssh-XXXXXX/key` (0600 in 0700) und ging nur über `cleanup()` am Ende des Laufs. Ein
Beenden mitten im Lauf oder ein Absturz ließ sie liegen; für `qh-ssh-*` gab es keinen Kehraus wie
für die Relay-Ordner. Neu gegenüber QuartzControl (ssh2 hielt den Schlüssel im Speicher).

Jetzt merkt sich `SSHLogin` die offenen Ordner, `applicationWillTerminate` räumt sie weg, und der
Start räumt `qh-ssh-*` älter als eine Stunde weg (dieselbe Regel wie `FormsRelay.sweepTempDirs`, jetzt
eine Funktion `FormsRelay.sweep(prefix:)`). Der Weg über einen eigenen kurzlebigen ssh-agent (gar
keine Datei) wäre gründlicher, ändert aber jeden Login-Weg samt den Messungen gegen debian-vm; er ist
nicht umgesetzt. Gemessen mit `SSHLoginTests.aStoredKeyGoesAtQuitAndAfterACrash` (Schlüsseldatei da,
nach dem Beenden weg; alte `qh-ssh-*` und `qh-ssh-probe-*` weg, ein junger und ein fremder Ordner
bleiben). Im echten `$TMPDIR` lagen drei solche Ordner aus Testläufen (nur `known_hosts`); einen
davon hatte die Gegenprobe zu N1 hinterlassen. Ein erster Testlauf mit dem globalen Aufräumen im
Test brach einen parallel laufenden rsync-Test ab; der Test räumt deshalb nur seinen eigenen Ordner
(`removeOpenTempDirs(only:)`).

## Review 2026-11-11: die Nebenbei-Punkte

Der Nutzer wählte nach den Befunden auch die elf Nebenbei-Punkte des Berichts aus. Je Punkt ein
Commit oder, wo nichts zu ändern war, die Begründung hier.

### 1. Manifeste, Marker und Snapshot-Einstellungen atomar

`DeployManifests.write`, die beiden Marker von 1.1.1, das Manifest eines Dokument-Ziels in
`Deploy` und `snapshot-settings.json` schrieben an Ort und Stelle (`O_TRUNC`, dann schreiben),
wie QuartzControl. Ein Absturz dazwischen lässt ein halbes Manifest, das als „alles neu
hochladen“ gelesen wird und vergisst, was noch zu löschen war. Jetzt über
`JSONStore.writeAtomic` (Temp-Datei, `fsync`, `rename`); das Format bleibt QuartzControls.
Gemessen mit einem zweiten harten Link auf das Manifest (`aManifestIsReplacedNotRewritten`): der
alte Schreiber ändert den Link mit (Test rot), der neue ersetzt die Datei, und keine `.tmp-`-Datei
bleibt liegen. Das Absturzfenster selbst ist nicht nachgestellt.

### 2. Ein Snapshot, den git nicht speichern konnte, ist ein Fehler

`createUnlocked` prüfte das Ergebnis von `commit-tree` und `update-ref` nicht (wie QuartzControl):
scheiterte eines, bekam der Schreiber eine Snapshot-Kennung, die keinen Eintrag hat, und schrieb
weiter. Jetzt scheitert der Snapshot mit „Der Snapshot konnte nicht gespeichert werden:“ und gits
Ausgabe, und der Schreiber hält vor dem Schreiben an (so wie schon bei `write-tree` und `git add`).
Gemessen mit `aSnapshotGitCouldNotStoreIsAFailure`: Ref-Ordner schreibgeschützt (scheitert
`update-ref`), dann Objekt-Ordner schreibgeschützt bei gleichem Baum (scheitert `commit-tree`).
Der alte Code warf in beiden Fällen nichts (zwei rote Erwartungen), der neue wirft beide Male, und
die Liste bleibt bei einem Snapshot.

### 3. Eine kaputte `relay-secrets.json` verdeckt die Altlasten nicht mehr

`ProfileMigration.plan` kehrte bei einer `relay-secrets.json`, die kein Objekt ist, sofort zurück;
`deploy-secrets.json` und `legacy-publish-targets.json` fehlten dann in der Liste der Altlasten.
Jetzt zählt sie wie jede unlesbare Datei, und der Plan liest weiter
(`relaySecretsThatAreNoObjectStillListTheLeftovers`: alter Code rot, ohne
`legacy-publish-targets.json`; neuer Code grün). Seit N3 lässt eine unlesbare Datei die Übernahme
ohnehin offen.

### 4. „QuartzControl bleibt unverändert“ stimmt nur für die Dateien

Der Übernahme-Dialog versprach „QuartzControl bleibt dabei unverändert“. Klickt der Nutzer im
Systemdialog „Immer erlauben“, nimmt macOS QuartzHub in die Zugriffsliste des Eintrags
„QuartzControl Safe Storage“ auf; das ist eine Änderung an QuartzControls Eintrag, wenn auch eine
harmlose. Der Satz sagt jetzt „Die Dateien von QuartzControl bleiben dabei unverändert“, und der
Hinweis zu den Geheimnissen (im Dialog und unter Einstellungen ▸ Zugänge) sagt, dass „Erlauben“
genügt. Nicht gemessen: Den Systemdialog am echten Eintrag klickt nur der Nutzer, und dass „Immer
erlauben“ die Zugriffsliste ändert, ist macOS' bekanntes Verhalten, nicht hier beobachtet.
Angesehen mit einem Schein-Profil (ein Projekt, ein Zugang mit Geheimnis), Dunkel/Deutsch und
Hell/Englisch, ohne „Übernehmen“ zu drücken.

### 5. Fristen für das Branch-Ziel und den Snapshot-Store

`git fetch` und `git push` des Branch-Ziels liefen ohne Frist, ebenso jeder git-Aufruf des
Snapshot-Stores (wie in QuartzControl); ein hängender Push ließ die Seite dauerhaft „läuft“, ein
hängendes `git add` hielte die Sperre des Projekts und jeden Schreiber dahinter. Jetzt
`GitBranchAdapter.Deadlines` (Fetch 10 min und Push 30 min wie Git-Sync, lokale Schritte 10 min)
und `SnapshotStore.gitDeadline` (10 min); das `npm install` nach einem Restore bekommt die
Netzfrist der Plugins (20 min). Ein Fetch, der an der Frist endet, bricht den Lauf ab, statt
danach zu pushen.

Gemessen ohne Netz: Als „Server“ dient ein `core.sshCommand`, das 30 s schläft
(`aRemoteThatNeverAnswersEndsAtTheDeadline`, mit 1 s Frist). Hängt der Fetch, endet der Lauf nach
gut 1 s mit „Zeitüberschreitung nach 1000 ms: git fetch“, und `git-receive-pack` wird nie
aufgerufen; hängt nur der Push, endet er mit „… git push“. Der alte Code brauchte 90 s (30 s Fetch,
dann Push trotzdem, dann 30 s im zweiten Fall), fünf rote Erwartungen. Der erste Testentwurf ohne
Commit im Projekt erreichte den Push nie (`worktree add` scheitert ohne HEAD); die Gegenprobe zeigte
das. Im Store: ein Clean-Filter, der schläft (`aHungGitCallEndsAtTheDeadline`). Mit Frist scheitert
der Snapshot nach 1 s, und der nächste gelingt wieder; ohne Frist hing er 30 s und speicherte die
Notiz leer.

Nicht umgesetzt: ein Abbrechen-Knopf für einen laufenden Deploy. Die Veröffentlichen-Seite hat
keinen für die Adapter, nur für den Export; das ist eine eigene Änderung an der Seite.

### 6. Ein gescheiterter Helferbau sagt beim Paketbau, warum

`package.sh` rief `build-helpers.sh 2>/dev/null`, weil der Helferbau seine Dateiliste auf stderr
schreibt; damit verschwand auch der Grund, wenn er scheiterte. Gemessen mit einem Syntaxfehler in
`Helpers/src/sass-check.ts`: vorher Exit 1 ohne ein Wort, jetzt Exit 1 mit esbuilds Meldung
(`Unexpected "="`, Datei und Zeile) und „Helferbau gescheitert: scripts/build-helpers.sh“. Ein
intakter Bau bleibt still wie bisher.

### 7. Der Branch-Deploy lässt keine Hooks des Projekts laufen

`QH_GIT_TOKEN` stand in der Umgebung von `git fetch` und `git push` des Branch-Ziels und damit auch
in der eines `pre-push`- oder `reference-transaction`-Hooks des Projekts (wie `QC_GIT_TOKEN` in
QuartzControl). Den Token aus der Umgebung in eine Datei zu legen hilft nicht: Ein Hook sieht
`GIT_ASKPASS` und kann den Helfer selbst fragen. Deshalb laufen beim Branch-Deploy gar keine Hooks
(`core.hooksPath=/dev/null` über `GIT_CONFIG_COUNT`, damit argv mit dem Unterbefehl beginnt, den eine
Fristmeldung nennt); der Branch trägt nur erzeugte Ausgabe, kein Hook der Quellen ist für ihn
gedacht. Damit weicht QuartzHub bewusst von QuartzControl ab. Git-Sync behält die Hooks: Dort sind
sie der Arbeitsablauf des Nutzers, und `quartz sync` ist Quartz' eigener Befehl.

Gemessen mit Hooks in `.git/hooks` und in `.husky` (`core.hooksPath` im Repo, wie husky es setzt),
zwei Deploys an ein lokales Bare-Repo (`theProjectsHooksDoNotSeeTheDeploy`). Vorher liefen
`pre-push` und `reference-transaction` bei beiden Läufen, jetzt keiner, und der Branch hält den
zweiten Build. Ein erster Entwurf schaltete die Hooks nur für Fetch und Push ab; der Test zeigte,
dass `reference-transaction` auch bei `worktree add` und den anderen lokalen Schritten läuft.

### 8. Die Webhook-Schwärzung findet den Token in jeder Schreibweise

`WebhookAdapter.redact` suchte die Teile der URL nur so, wie die URL sie hält (Pfad kodiert,
Query-Werte dekodiert); ein Anbieter, der den Token anders zurückgibt, wurde nicht geschwärzt. Jetzt
sucht sie jeden Teil wie gehalten, dekodiert und neu kodiert (`encodeURIComponent`, Escapes groß
und klein), die längste Schreibweise zuerst. Gemessen mit einem Token mit „/“ und „ä“ und einem
Query-Wert mit „+“ und „=“ (`aTokenEchoedInAnotherSpellingIsRedacted`): Der alte Code ließ den
dekodierten Pfad, die kleinen Escapes und den kodierten Query-Wert stehen, der neue keinen. Die 17
Fälle gegen QuartzControls `webhook.ts` bleiben gleich; ein kurzes Wort des Pfads („build“) bleibt
stehen.

### 9. Ein Link im Build ist mit und ohne Dokumente derselbe

Mit Dokumenten im Gepäck spiegelt `DeployStaging.mirror` den Build und ließ Links weg; ohne sie
folgt `DeployManifests.walk` ihnen und lädt das Ziel hoch (wie QuartzControl). Zwei Läufe desselben
Ziels sahen damit verschiedene Builds. Quartz schreibt keine Links, ein Nutzer kann sie aber in
`public/` legen. Jetzt nimmt die Spiegelung einen Link wie der Walk: Ein Link auf eine Datei wird
zur Datei mit deren Inhalt, ein Link auf einen Ordner oder ins Leere scheitert, wie das Hashen
daran scheitert. Gemessen mit `aLinkInTheBuildIsTheSameWithAndWithoutDocuments`: Der alte Code
fehlte `linked.html` in der Spiegelung (ENOENT beim Hashen), der neue liefert dieselbe Liste und
dieselben Hashes, und ein Ordner-Link scheitert in beiden Wegen.

### 10. Das Umbiegen der Frame-Pfade bleibt ohne Snapshot

Das bloße Öffnen einer kopierten `gui-test` schreibt `quartz.config.yaml` und `quartz.lock.json`
(fünf Frame-Pfade auf den neuen Ort) ohne `configChange`-Snapshot. Nicht geändert: Das ist
`repointAuthoredFrames`, eine Reparatur wie in QuartzControl („No snapshot: this is a repair“ im
Code). Ein frisch dupliziertes Projekt hat noch keinen Store, in den ein Snapshot ginge, und ein
Snapshot des alten Stands hielte nur Pfade auf einen Ordner, der nicht mehr gemeint ist. Wer eine
Kopie mit dem Original vergleicht, sieht diese fünf Zeilen.

### 11. Test- und Messstarts lassen die Fensterrahmen des Nutzers da

`-QHWindowSize` löschte alle `NSWindow Frame …` im Defaults-Bereich `io.github.boxios.quartzhub`,
den auch der Debug-Bau teilt, mit dem der Nutzer arbeitet; jeder Start mit Scratch-Profil schrieb
danach seine eigenen Rahmen darüber. Jetzt (`WindowFrames`) legt der erste Start mit
`-QHProfileDir` oder `-QHWindowSize` die Rahmen des Nutzers unter `QHUserWindowFrames` beiseite,
`-QHWindowSize` löscht wie bisher, und der nächste Start ohne beide Schalter legt die Rahmen
zurück, gleich was die Starts dazwischen gespeichert haben. Ein Schlüssel statt eines Schritts
beim Beenden, weil XCUITest die App ohne Beenden schließt; alle UI-Tests geben ein Scratch-Profil
mit. Gemessen mit `aTestLaunchLeavesTheUsersFramesForTheNextStart` (eigene Defaults-Suite: zwei
Testläufe mit Größe, einer ohne, dann der eigene Start; der alte Weg verlor die Rahmen, Test rot)
und an der App: Nach einem Scratch-Start mit `-QHWindowSize 1300x800` standen die drei Rahmen des
Nutzers unverändert unter `QHUserWindowFrames`. Den eigenen Start mit dem echten Profil habe ich
nicht gemacht (Regel: nur Scratch-Profile); den deckt der Test.

## Quartz 5.1 (2026-11-11)

Quartz 5.1.0 ist am 2026-11-09 erschienen, und QuartzHub klont beim Anlegen den Standard-Branch:
Jedes neue Projekt ist ein 5.1-Projekt. (Seit 2026-11-22 das neueste Release statt des Branch-Stands,
„Quartz 5.2“ unten.) Gemessen an einer entschärften Kopie von gui-test, die der
Nutzer über die Seite Updates auf 5.1 gehoben hat (5.0.0 9be7a33 → 7cfb079, 157 Commits), und an
einem lokalen Klon davon auf 5.0.0. Entscheidung des Nutzers: alle Punkte vor dem Release, und das
Umstellen der alten Plugin-Einträge wird angeboten, nicht automatisch gemacht (Quartz selbst warnt
nach `npx quartz upgrade` nur).

- **Was ein Projekt kann, liest QuartzHub aus dem Projekt** (`QuartzFeatures`): die eingebaute
  Verarbeitung an `quartz/plugins/builtins/index.ts`, `prefetch`, `publishAssets`, `sidebars` und
  die neuen Statistik-Felder an ihren Deklarationen in `quartz/cfg.ts`. Ein Checkout des
  v5-Branchs zwischen zwei Releases hat den neuen Code unter der alten Versionsnummer.
- **Eingebaute Verarbeitung** (`BuiltinProcessing`, Port von `planBuiltins` und
  `findBuiltinMigrations`): crawl-links, remove-draft und content-index sind Teil von Quartz
  (`configuration.links`/`drafts`/`contentIndex`, dazu `frontmatter`). Ein alter Eintrag wirkt
  weiter, ein ausgeschalteter schaltet die Verarbeitung ab. Ohne Eintrag lässt 5.1 Entwürfe
  weg, 5.0 nicht: `FormUsages` fragt deshalb den Plan (vorher galt eine Entwurfsseite ohne
  remove-draft als veröffentlicht).
- **„Konfiguration umstellen“** ist Quartz' `plugin doctor --fix` mit Snapshot davor. An der
  Kopie: drei Einträge entfernt, ihre Optionen in `configuration.*`, Kommentare erhalten, danach
  2 statt 5 Warnungen im Build, gleiche 479 Dateien, `contentIndex.json`, Sitemap und RSS da.
- **Quartz' eigene Prüfung auf der Plugin-Seite** (`plugin doctor` ohne --fix, 0,7 s,
  `PluginDoctorReport`): veraltete Plugins (hard-line-breaks), `quartzVersion`, fehlende Pakete,
  abgelehnte Optionen. QuartzHub baut die semver-Bereiche nicht nach, es fragt das Programm des
  Projekts. „configured twice“ bei quartz-layout-box und quartz-navigations bleibt sichtbar,
  gekennzeichnet als „gewollt“ (grau statt rot, mit Hinweis; nach einem Core-Update eine Notiz unter
  der Ausgabe). Ein Eintrag hat in 5.1 genau eine `layout.position`, eine Box im Header und eine im
  Footer brauchen also zwei Einträge; der Build rendert einmal je Eintrag und warnt nur, Quartz'
  eigener Test (`duplicate entries warn`) legt das fest. Forms kommt mit einem Eintrag aus, weil nur
  `layoutForm` ins Layout geht. Verworfen (Nutzer, 2026-11-11): Boxen je Stelle bündeln (Example
  von 7 auf 4 layout-box-Einträge, nicht auf 1) und umbenannte Kopien über `--as`/`name:` (lädt
  den Code wirklich mehrfach). Stattdessen bei jedem Quartz-Update prüfen (plan.md, Phase 5).
- **Eigene Frames brauchen ein Einstiegsmodul.** 5.0 schluckte den gescheiterten Import still, 5.1
  meldete je Frame und Build „failed to load its entry module“ (5 Fehler an gui-test). Jetzt
  `quartz.category: "component"` und ein leeres `dist/index.js`: 0 Fehler, die Startseite rendert
  weiter mit „editorial“. QuartzControl schreibt beides nicht; die Golden-Tests nehmen die zwei
  Zusätze heraus (`LayoutFramesTests.quartzControlsForm`).
- **GitHub- vor Obsidian-Markdown.** 5.1 verlangt GFM zuerst (30, dann 40); 5.0, QuartzControls
  Grundvorlage und gui-test hatten es umgekehrt, und weder das Kern-Update noch doctor sagt es.
  Die Plugin-Seite warnt und tauscht.
- **Konfiguration:** „Seiten vorab laden“, „Dateien veröffentlichen“, Abschnitt „Verarbeitung“
  (Links, Entwürfe, Inhaltsindex, Frontmatter), umamis `script` und PostHogs neue Felder.
- **Layout:** `layout.sidebars` und `byPageType.<typ>.sidebars`. Der Schreiber (`yaml-edit`)
  kannte unter `layout:` nur `groups` und `byPageType`, und `PageTypeOverride.customizes` ließ
  einen Seitentyp, der nur `sidebars` setzt, beim nächsten Schreiben fallen; beides weicht jetzt
  bewusst von QuartzControl ab. Quartz setzt die Modi nur im Standard-Frame um (`data-sidebar-mode`
  im DefaultFrame): An gui-test, wo jeder Seitentyp einen eigenen Frame hat, trug keine Seite das
  Attribut, mit Standard-Frame für Tags schon. Das Frame-Modul bleibt die Abschrift; die Bühne sagt,
  wann die Einstellung nicht wirkt.
- **Updates:** Versionen statt nur Hashes, „Neu in Quartz …“ aus dem CHANGELOG.md des Projekts
  (Port von `changelogSections`), nach einem Lauf die Notes und doctor; `quartz info` im
  Inspektor. Der Teil nach einem Lauf ist an der App nicht gemessen (der Lauf ist Sache des
  Nutzers), seine Teile an der 5.1-Kopie schon.
- **Anlegen:** Vorlage `docs` (beide Seitenleisten `static`), mit QuartzHubs Argumenten gemessen.
- **Ohne Änderung:** `contentIndex.json` hat dasselbe Format (Export an der Kopie: PDF, ePub mit 139
  Kapiteln, HTML); das Options-Schema der 5.1-Plugins liest QuartzHub ganz (339 Optionen, 0
  unsichtbar; 5.0: 340); `defaultDateType` ist aus `configuration` verschwunden, QuartzHub nutzte es
  nie; GitHub Pages lädt die fertige Ausgabe hoch, die strengere CI-Regel trifft es nicht.
- **Entschieden (Nutzer, 2026-11-11): QuartzControl wird eingestellt**, statt die Lücken in 1.3
  nachzuziehen (Frames ohne Einstiegsmodul, Entwürfe in FormUsages, `layout.sidebars`). Es hat
  keine Nutzer; der einzige echte Fehler trifft eigene Frames, und lokal baut Quartz trotzdem.
  Gemessen dazu: QuartzControl überschreibt beim Speichern eines Frames `package.json`, lässt aber
  `dist/index.js` liegen, und damit allein ist `plugin doctor` zufrieden. Ein Projekt, das
  QuartzHub angefasst hat, bricht in QuartzControl also nicht. Die READMEs dort sagen es.
  **Korrigiert (zweites Review, M1):** doctor ist zufrieden, der Build nicht. Mit `index.js` und
  QuartzControls `package.json` überspringt Quartz jeden eigenen Frame („its category could not
  be determined“ auf 5.1, ohne Meldung auf 5.0), und die Website kommt im Standard-Frame.
  Entschieden (Nutzer, 2026-11-11): Ein Projekt mit eigenen Frames wird nach QuartzHub nicht mehr
  mit QuartzControl gebaut; das Koexistenz-Band sagt es, solange QuartzControl läuft.
- **Die Grundvorlage qc-basic für 5.1** (`scripts/template-quartz51.mjs`, einmal gelaufen): ohne
  crawl-links, remove-draft, content-index (ihre Optionen waren 5.1s Vorgaben) und das
  abgeschaltete hard-line-breaks; GFM 30 vor OFM 40; OFM ohne `parseArrows`, das 2.x nicht kennt;
  note-properties ohne `delimiters`/`language` (Vorgaben). 45 Einträge, 31 aktiv. Dazu die 22
  Beispielseiten: Sie waren bei etwa 100 Zeichen hart umbrochen, und 5.1 macht wie Obsidian aus
  jedem einfachen Umbruch ein `<br>`. Die Startseite allein hatte so fünf Brüche mitten im Satz
  (Gegenprobe mit der alten Datei); 20 Seiten sind jetzt je Absatz eine Zeile, das Skript prüft,
  dass sich kein Wort ändert. Gemessen an einem in der App angelegten Projekt (offline, also mit
  dieser Kopie): `plugin doctor` meldet nur die gewollte zweite layout-box, der Build hat eine
  Warnung (dieselbe), kein `<br>` in den 34 Seiten. QuartzControls eigener ZIP-Leser liest die
  Datei. Für 5.0-Projekte bleibt sie brauchbar: Ein Import ergänzt und ersetzt Einträge, er
  entfernt keine, ein crawl-links des Projekts bleibt also. Der Golden-Test der Importschritte
  liest jetzt eine feste Kopie der 1.3.0-Datei (`Fixtures/templates/qc-basic-1.3.0.qtpl`), denn
  seine Aufnahme gehört zu ihr.
- **Entschieden (Nutzer, 2026-11-11): Die Grundvorlage kommt nur noch online.** QuartzControl
  lieferte eine Kopie mit, „für den Zug und den ersten Start“. Beim Anlegen trägt das nicht, denn
  `ProjectCreator` klont Quartz von GitHub und ruft `npm install`; ohne Netz scheitert das Anlegen
  vor der Vorlage. Übrig blieben Randfälle (Import auf der Vorlagen-Seite ohne Netz, nur
  `raw.githubusercontent.com` gestört), und dafür hätte jede Änderung der Vorlage ein Release
  gebraucht. Jetzt: `package.sh` packt keine Kopie, `BuiltinTemplate` nimmt eine nur, wo eine
  übergeben wird (Tests; Debug-Bau mit `-QHNoUpdateCheck` die des Repos, `developmentCopy`).
  Kommt nichts, sagt der Anlege-Dialog „Basis-Template konnte nicht geladen werden“ mit
  „Erneut versuchen“; gemessen in der App mit versteckter Repo-Kopie, danach zurückgelegt und neu
  versucht: die beiden Schalter wie zuvor. Der Cache von einem Tag bleibt. Damit weicht QuartzHub
  bewusst von QuartzControls `builtinTemplateService.ts` ab; dessen 25 aufgezeichnete Fälle laufen
  weiter, mit der Kopie als übergebenem Pfad.

## Die letzten gebaut-Zeilen (2026-11-11)

Die 25 Zeilen von `docs/gleichstand.md`, die gebaut, aber an der App nicht gemessen waren. Gemessen
an der 5.1-Kopie von gui-test (`q51/proj`, ohne Ziele und ohne `origin`), Wegwerf-Profil.

- **Öffnen mit `-QHOpenLog <datei>`.** Sieben Zeilen blieben offen, weil ein Klick den Browser
  oder ein anderes Programm geöffnet hätte. Alles, was QuartzHub nach außen gibt, läuft jetzt über
  `ExternalOpen` (`NSWorkspace.open`, `activateFileViewerSelecting`, SwiftUIs `openURL` und `Link`
  über die Umgebung jedes Fensters). Im Debug-Bau schreibt der Schalter je Aufruf eine Zeile
  `open …` oder `reveal …` und öffnet nichts. Gemessen: die drei Web-Links im Hilfe-Menü (wie
  QuartzControls `menu.ts`), Datenordner und Lizenzen, die Adresse des laufenden Dev-Servers,
  „Repository auf GitHub öffnen“ im Inspektor und im Kontextmenü, „Extern öffnen“ in Eigenes CSS.
  QuartzHub blieb jedes Mal vorn.
- **Entfernen, vierte Fassung.** Am Relay-Klon mit laufendem Dev-Server und Relay-Geheimnissen
  fragt „Aus der Liste entfernen…“ mit `home.confirmRemoveRunningRelay`. Danach war Port 8080 frei,
  die Projekt-ID nicht mehr in `relay-secrets.json` (nur gezählt, nicht gelesen), der Ordner da.
- **Werkzeug-Band.** Eine Kopie des Debug-Baus mit einer kaputten Node in `Contents/Resources`
  (ein Skript mit Exit 134; `RuntimeLocation` nimmt das Paket, sobald es vollständig ist) zeigt
  „node — gefunden, lässt sich aber nicht ausführen“, ebenso npm. Nach dem Reparieren nimmt
  „Erneut prüfen“ das Band ohne Neustart weg. „fehlt“ und „inkompatibel“ sind hier nicht
  herstellbar: Homebrews node und npm und `/usr/bin/git` liegen auf dem PATH.
- **Ersatzsatz für Video und Leinwand.** Am Relay-Klon `content/qh-probe/` mit `![[clip.mp4]]` und
  einer `.canvas` (canvas-page), danach wieder entfernt. Export „CDN-Probe“ ohne Netz: 4 statt 2
  Ersetzungen; das Video nennt seine Quelle, die Leinwand ihre Seite, wie `pageScripts.ts`.
- **Formular-Texte, ältere Fassung.** quartz-forms 0.5.8 per `git archive` aus dem Repo (nur
  gelesen) in die Forms-Kopie, danach zurück auf 0.6.0: der Hinweis „ab quartz-forms 0.5.9;
  installiert ist 0.5.8“ und darunter die rohe Option `texts`.
- **„nicht auflösbar (nur in einem Selektor gesetzt)“** verlangt eine Variable ohne Wert in beiden
  Modi. Eine Variable nur unter `:root[saved-theme="dark"]` zeigt ihren Wert auch hell, in beiden
  Apps (`info[mode] ?? info.light ?? info.dark`; der Kern gibt an der Kopie dasselbe wie
  QuartzControls `variableGraphService`); eine nur in `.klasse` gesetzte liest kein Graph. Jede
  Hauptvariable hat einen Vorgabewert aus Palette oder Schrift: an einem echten Projekt nicht
  herstellbar. Neue Namen kommen aus dem letzten Build; die Probe erschien erst nach „Jetzt bauen“.
- **Nicht auslösbar, deshalb `anders`:** „Während ein Plugin entfernt wird …“ (alles hängt an
  `busy`, auch „Nach oben/unten“ im Menü) und „Zweiter Lauf“ beim Core-Update (das Projektmodell
  hält `coreBusy` über das Verlassen der Seite hinweg). QuartzControl ließ beides zu und wies es im
  Hauptprozess ab; die Abweisungen bleiben hier als Sicherung.
- **Kein Fall auf macOS:** die fehlende verschlüsselte Ablage beim Relay (`storageAvailable: true`).
- **Nebenbefund, behoben:** `SiteFonts` suchte die Schriftregeln des Builds in `public/index.css`.
  Quartz schreibt `index-<hash>.css`, sobald es seine Dateien hasht (`componentResources.ts`,
  `cssSlug`; an der 5.1-Kopie `index-935eccdc.css`, in gui-tests 5.0-Build schon
  `index-a4eb4042.css`), sonst `index.css`. QuartzControls `styleService.ts` hatte denselben
  Fehler, die Golden-Files halten ihn fest (`readPreviewFonts` sagte für gui-test „nicht
  gebaut“). Jetzt zählt `index.css`, wo sie da ist, sonst die neueste `index-<hex>.css`;
  `SiteFontsTests` hält die Abweichung vom Golden ausdrücklich fest, `theHashedMainStylesheetIsTheBuilds`
  prüft den Namen (Gegenprobe: mit dem alten Code scheitern beide). Sichtbar wird das nur, wenn das
  Fonts-Plugin beim Build selbst ausliefert („noch nicht gebaut“ statt „Der letzte Build enthält …“);
  an der App nicht gesehen, der Klon ließ sich nicht in diesen Zustand bringen.
- **Ohne Netz (`-QHOffline`).** Das WLAN auszuschalten ging nicht: Die messende Sitzung läuft
  über dasselbe Netz. Der Schalter lässt im Debug-Bau jede URLSession mit
  `notConnectedToInternet` scheitern (Loopback bleibt), npm bekommt `npm_config_offline`.
  **Nur diese beiden** (zweites Review, nebenbei 3): git, WebKit (der Export lädt KaTeX von
  jsdelivr), `npx quartz` mit seinen Plugin-Klonen und `git clone` beim Anlegen gehen weiter ins
  Netz. Die damit gemessenen Zeilen (Marktplatz, Themes, Schriften, Relay-Prüfung, Vorlage) laufen
  alle über URLSession oder npm search; eine Messung von git oder dem Export „ohne Netz“ braucht
  einen anderen Weg.
  - **Befund, behoben:** Der Marktplatz ohne Katalog ließ das ganze Projektfenster leer, nur die
    Titelzeile blieb; die Bedienungshilfe fand `sidebar.overview` bei y = −707. Ursache: der
    Hinweis „nicht erreichbar“ mit `fixedSize(horizontal: false, vertical: true)` im Kopf der
    Seite, außerhalb der Scrollansicht der Liste (die Regel in `conventions.md`, „Ein
    `@SceneStorage`-Schlüssel hat einen Typ“). Ohne `fixedSize` bricht der Satz um, und das
    Fenster steht; geprüft hell, die Theme-Seite dunkel.
  - Marktplatz: Hinweis mit explorer als Platzhalter, die README „nicht geliefert“, „Katalog neu
    laden“ zeigt den Hinweis wieder. Themes: der Hinweis und die sieben Platzhalter erst mit leerem
    npm-Cache; mit gefülltem antwortet `npm search` auch offline mit der ganzen Liste.
- **Mit Netz (Freigabe 2026-11-11, nur lesen und holen):** „Archiviert“ an `quartz-community/v5`;
  „Repository öffnen“ im Marktplatz; „5 ungenutzte Schriftdateien sind aus dem Projekt entfernt.“,
  erst mit einer statischen Schrift (Old Standard TT): bei einer variablen wie Noto Sans ist es eine
  Datei für alle Schnitte, da fällt beim Wechsel der Überschrift nichts weg.
- **Serversuche ohne ps oder lsof (`-QHScanFails ps|lsof`, Debug).** Der Schalter lässt das
  genannte Programm im `ServerScan.System.live` fehlen (`couldNotStart(.notFound)`), sonst läuft
  alles echt. Ohne ps: „nicht möglich“. Ohne lsof bleibt QuartzHubs eigener Server gefunden, weil
  er seine Ports in den Flags trägt; „unvollständig“ kam erst mit einem fremden Server ohne Flags.
- **ePub in Apple Books.** Der Export „CDN-Probe“ unter neuem Namen in Books (das Buch bleibt in
  der Bibliothek des Nutzers, mit seiner Zustimmung): Inhaltsverzeichnis mit zwei Ebenen und
  Seitenzahlen, Sprung zum Kapitel, Fußnote als Einblendung mit Rücksprüngen. Nebenbei gesehen,
  geerbt (das ePub ist Byte für Byte QuartzControls, Phase 3, 9a): der Kapiteltitel steht über
  der eigenen H1 der Seite ein zweites Mal, und zwei Fußnoten-Verweise direkt hintereinander lesen
  sich als eine Zahl („23“ für 2 und 3).
- **GitHub-Token.** Gezählt am anonymen Kontingent (`/rate_limit`, zählt selbst nicht): ohne
  Token kostet jedes Laden des Katalogs eine Anfrage, mit Token (der Nutzer trug ihn im
  Wegwerf-Profil ein, `-QHMemorySecrets`) weder Katalog noch README.
- **FTPS mit TLS** gegen all-inkl, Zugang „qh-test (FTP)“ (FTPS an), ein zweites Ziel nach
  `/qhp5-ftps` ohne Löschen: 364 Dateien in 11,4 s, Stichproben über HTTPS sha-256-gleich. Der
  erste Versuch mit dem alten Benutzer: „FTPError: 530 Login incorrect.“, roh wie QuartzControl.
  Den Benutzernamen im Zugang zu ändern und mit „unverändert lassen“ zu speichern behielt das
  eingetragene Passwort.

## Zweites Review (2026-11-11): was dabei entschieden wurde

Chronik und Commits in `docs/reviews.md`, „Zweite Runde“; hier nur, was von QuartzControl abweicht
oder eine Entscheidung ist.

- **M1, entschieden statt umgebaut.** QuartzControl 1.3 schreibt vor jedem Build die
  `package.json` eines Frames ohne `quartz.category` neu und lässt QuartzHubs `dist/index.js`
  liegen; Quartz überspringt dann jeden eigenen Frame (5.1: „was skipped“, 5.0: ohne Meldung).
  Verworfen: das Einstiegsmodul unter einem anderen Namen mit `exports` (fände QuartzControls Form
  kein Modul mehr). Der Nutzer entschied, solche Projekte nach QuartzHub nicht mehr mit
  QuartzControl zu bauen; das Band sagt es. Die Aussage weiter oben („bricht in QuartzControl also
  nicht“) ist korrigiert.
- **Adressen nach außen nur als http(s)** (M2), wie QuartzControls `setWindowOpenHandler`. Gemessen
  vorher: `smb://` und `x-apple.systempreferences:` aus der Vorschau erreichten `NSWorkspace`;
  `file://` sperrte WebKit schon selbst.
- **Eine Vorlage führt das Layout zusammen** (N1), statt es zu ersetzen: Was das Paket nennt,
  ersetzt, was es nicht nennt (`sidebars`), bleibt. Abweichung von QuartzControls `applyLayout`,
  das nur `groups` und `byPageType` kannte; die aufgezeichneten Schritte bleiben gleich.
- **Speichern behält unveränderte Knoten** (nebenbei 1): `syncMapping` geht Schlüssel für
  Schlüssel und lässt Gleiches stehen; unterhalb von `configuration` gilt die Reihenfolge des neuen
  Werts wie beim Ersetzen. Drei Config-Goldens weichen damit bewusst ab (ein Kommentar in `theme`,
  Flow-Listen und Anker bleiben), die gelesenen Werte sind QuartzControls
  (`ConfigFileTests.keepsWhatQuartzControlRewrote`).
- **Steuerzeichen in Passwörtern** (N4): nur CR, LF und NUL, was basic-ftp und askpass nicht
  tragen. Die Übernahme legt Geheimnisse so ab wie das Speichern (nebenbei 8).
- **Branch-Deploy und `CNAME`** (N3, nebenbei 11): übernommen nur, wenn GitHubs Pages-Einstellungen
  dieselbe Domain nennen; ohne Antwort wie bisher, weil Weglassen eine laufende Domain abschaltet.
- **Bekannt und gelassen:** QuartzControl 1.3 kann die `sidebars` eines Seitentyps löschen
  (nebenbei 2); zwei Apps, die gleichzeitig Snapshots nehmen, können sich die Index-Kopie
  verschränken (17); `lsof` maskiert Steuerzeichen im Pfad (18).

## PDF-Export: Bilder außerhalb des Fensters (2026-11-13)

Beim ersten Buch des Handbuchs fehlten im PDF alle Aufnahmen; an ihrer Stelle stand eine Lücke von
rund 70 px, im ePub waren sie da. `imagesSettled` meldete alle geladen, `findDocumentProblems` kein
kaputtes Bild. Ursache: Quartz' `base.scss` gibt jedem `img` `content-visibility: auto`, und der
Druck von WebKit zeichnet ein solches Element nicht, wenn es außerhalb des Fensters liegt. Chrome
(QuartzControl) druckt es. Gegenprobe in einem eigenen WebKit-Druck: hinter 5000 px Abstand fehlt
das Bild mit `auto`, das mit `visible` erscheint.

Das Druck-Stylesheet setzt deshalb `body.pdf * { content-visibility: visible !important; }`
(`DocumentHTML.webKitPrintRules`), die einzige Regel über QuartzControls hinaus;
`DocumentHTMLTests` fügt sie in dessen Goldens ein. Danach: 20 statt 17 Seiten, alle sechs
Aufnahmen im PDF.

## Zitatprüfung des Handbuchs (2026-11-13)

QuartzControls `check:handbook` prüfte Blockzitate. Im QuartzHub-Handbuch sind alle Blockzitate
Callouts, also eigener Text; zitiert wird inline: „…“ (Deutsch), “…” (Englisch) und fett als Name
eines Knopfs oder als Menüpfad mit ▸. `qh-check handbook` (`HandbookQuoteCheck`) prüft deshalb:

- **Zitate und jeden Schritt eines Menüpfads** gegen den Katalog der Sprache der Seite: ganzer Text,
  ein Satz daraus, der Text vor einer Klammer („Nie veröffentlichen“ für „Nie veröffentlichen (ein
  Pfad pro Zeile)“), ein Platzhalter mit Beispielwert, eine Lücke „…“ oder `<…>` im Zitat, ab 25 Zeichen
  auch ein Stück aus der Mitte. Normalisiert wie bei QuartzControl.
- **Anderes Fett** ist so oft Hervorhebung wie Knopfname. Gemeldet wird es nur als Beinahe-Treffer
  (Levenshtein-Ähnlichkeit ab 0,85 zu einem Katalogtext, nicht gleich): Das ist, was ein umbenannter
  Knopf hinterlässt. Am Prototyp: bei 0,75 37 Meldungen, fast alle Hervorhebungen; bei 0,85 vier.
- **Ausnahmen** (macOS-Texte, Quartz, Beispielwerte, im Code zusammengesetzte Zeilen) stehen mit Grund
  in `<vault>/private/zitat-ausnahmen.txt`, außerhalb der Website. Eine Ausnahme, die nichts mehr
  trifft, ist selbst ein Befund.

Der erste Lauf meldete nur sechs Zitate: Katalogtexte, die nur aus einem Platzhalter bestehen
(`{{name}}`), wurden zum Muster „passt auf alles“. Muster brauchen jetzt mindestens vier feste
Zeichen; `HandbookQuoteCheckTests.aPlaceholderAloneMatchesNothing` hält das (ohne die Regel drei rote
Tests). Danach: 67 Zitate, 6 Pfade, 4 Beinahe-Treffer. Echt falsch waren zwei englische Zitate (4.6
“Only applies to the variant …”, die App sagt “with the variant”; 5.7 “further variables”, die App
sagt “other”) und in 1.1 „Verknüpfung“, wo die Wahl „Verknüpfen“ heißt; der Rest kam in die
Ausnahmen. Stand: 236 Zitate, 151 Menüpfade, 1914 fette Namen, keine Befunde.

Nebenbei gesehen: `FrameEditing.swift` hängt an ein dupliziertes Frame fest „-kopie“, auch in der
englischen Oberfläche.

## Die Bücher des Handbuchs (2026-11-13)

Gemacht wie ein Nutzer: im Projekt QuartzHub-Web (Wegwerf-Profil, `-QHOpenProject`) über **Dokumente**
zwei Bücher, Sprache Deutsch und Englisch, Ordner leer (die Sprache wählt die Seiten: je 60), Autor
leer, Deckblatt das Projektbild; über **Veröffentlichen** je ein Ziel „Dokument“ mit PDF und ePub in
einen Ordner neben dem Projekt. Ergebnis: Deutsch PDF 141 Seiten (8,7 MB), ePub 60 Kapitel und 33
Bilder (8,2 MB); Englisch PDF 136 Seiten. Export je Buch rund 40 s; Stylesheets und Schriften kamen
von cdn.jsdelivr.net.

Geprüft mit QuartzControls `check:export -- --files … --book <id>`: Seiten, Lesezeichen
9/51/223/1, Titel, Sprache (de-DE, en-US), 314 interne Verweise, ePub-Aufbau, keine fremden
Ressourcen, epubcheck 5.4.0 auf debian-vm 0 Fehler und 0 Warnungen; einziger Befund „nicht getaggt“
(darauf verzichtet, siehe Plan). Persönliches: keins in Metadaten (Creator „QuartzHub“, kein Autor)
und Text; `localhost` und `boxi-os` stehen im Handbuchtext selbst.

Was dabei auffiel, steht als M5 (ff-Ligatur im PDF ohne Text), N14 (Name eines neuen Buchs) und
N15 (Format-Schalter für die Bedienungshilfen ein Element) in `docs/REVIEW-2026-11-13-handbuch.md`.
Die Dateinamen der Bücher sind von Hand umbenannt (N14).

Nachtrag M5 (gleicher Tag): Die Ligatur „ff“ der Noto Sans hat im latin-Subset keinen Codepunkt in
der cmap, und WebKits PDF gibt einer Glyphe ihren Text über die cmap; „ff“ und „ffi“ waren im PDF
deshalb kein Text. Das Druckdokument setzt jetzt `font-variant-ligatures: no-common-ligatures`
(nur `body.pdf`; ePub und HTML behalten ihre Ligaturen). `qh-check export-book --pdf` am Handbuch:
200 unlesbare Wörter vorher, keins nachher; die Bücher sind damit neu exportiert.

## Die App verweist aufs Handbuch (2026-11-13)

Die vier letzten `fehlt`-Zeilen der Gleichstand-Liste (Plan, Handbuch 7).

- **Wohin:** `Handbook.pages` im Kern, ein Schlüssel je Ort (Seite, auf Seiten mit Reitern
  „Seite/Reiter“, dazu „projects“ und „settings“) mit dem deutschen und dem englischen Pfad, wie
  QuartzControls `handbookPages.ts`. Ein Reiter ohne eigene Zeile nimmt die seiner Seite. Die
  Sprache der App wählt den Pfad. `qh-check handbook` meldet jede Seite der Tabelle, die der Vault
  nicht hat (52 Dateien, beide Sprachen; Test `theAppsLinksMustExist`). Die Adressen antworten erst,
  wenn das Handbuch online ist; gefragt wird vorher nicht, wie in QuartzControl.
- **Wo:** Hilfe ▸ Handbuch (Startseite) und neu „Diese Seite im Handbuch“: Seite und Reiter des
  vorderen Projektfensters, aus dem Verlauf des Fensters (`WindowNavigation.handbookPlace`); ohne
  Projektfenster aus. Im Inspektor „Im Handbuch nachlesen“ unter dem Kontext der Seite, also nur,
  wenn nichts gewählt ist: Die Regel „rechts nur der Inspektor“ lässt keinen Kopf je Seite wie in
  QuartzControl. Auf Dokumente und Veröffentlichen ist meist etwas gewählt; dort führt das Menü
  hin. Im Fenster „Projekte“ „Handbuch zu QuartzHub“ neben Quartz-Dokumentation und Plugin-Katalog.
- **Neuere Fassung:** `AppUpdateCheck` fragt GitHubs `releases/latest` von `boxi-os/QuartzHub` statt
  einer `latest.json` wie QuartzControl: eine Datei weniger, die bei jedem Release nachzuziehen
  wäre, und Entwürfe und Vorabversionen bleiben ohnehin draußen. Höchstens alle sechs Stunden, 8 s
  Frist, alles Unlesbare ist „unbekannt“ und zeigt nichts; die Seite des Release nur, wenn sie in
  diesem Repo liegt. Heute ist das Repo privat, GitHub antwortet 404 (gemessen), es erscheint kein
  Band. Zum Ansehen und für den UI-Test spielt `-QHAppUpdateLatest <version>` (nur Debug) GitHubs
  Antwort durch dieselbe Auswertung; `-QHNoUpdateCheck` fragt nicht.
- **Gemessen:** an der App über `-QHOpenLog`, de und en: Plugins ▸ Formulare → `4-einrichtung/09-formulare`,
  Konfiguration ▸ Übersetzungen (en) → `en/4-setup/04-translations`, Inspektor auf Snapshots (en) →
  `en/7-maintenance/02-snapshots`, Variablen → `5-gestaltung/07-variablen`; der Inspektor-Verweis
  ist auf 10 der 12 Seiten zu sehen (nicht auf Dokumente und Veröffentlichen mit Auswahl). UI-Test
  `testHandbookLinksAndNewerVersionBand`; Gegenprobe: zeigte „Diese Seite im Handbuch“ auf die
  Startseite, schlug er fehl.

## Snapshots vor einem Kern-Update und die Update-Quelle (2026-11-13)

Zwei Punkte aus der Nebenbei-Liste der Handbuch-Review, vom Nutzer entschieden.

**Der Snapshot „Vor Kern-Update“ bleibt.** QuartzControls Ausdünnen behielt je Tag (Woche, Monat) einen
automatischen Snapshot gleich welcher Art, den jüngsten. Ein Kern-Update um 10 Uhr und eine
Konfigurationsänderung um 16 Uhr ließen am nächsten Tag nur den von 16 Uhr übrig, der das Update schon
enthält; der Stand davor war weg. Jetzt gilt für `coreUpdate` dasselbe wie für eigene Snapshots: nie
ausgedünnt und nie übersprungen, auch wenn sich seit dem letzten nichts geändert hat (sonst läge der Stand
nur in einem Snapshot, den das Ausdünnen nimmt). Er löst das Ausdünnen der anderen weiter aus
(`SnapshotStore.keptAutomaticKinds`). Gemessen mit `theSnapshotBeforeACoreUpdateIsKept`, Gegenprobe ohne
die Art: der Test scheitert. Der Abgleich mit QuartzControls Schritten bleibt grün, weil dessen
Kern-Update-Snapshot dort allein in seinem Monat liegt; er unterscheidet die Regeln nicht. Beide Apps
teilen den Speicher: QuartzControl dünnt diese Snapshots weiter aus, QuartzHub behält nur mehr.

**Die Update-Quelle bleibt, wie sie ist, mit Hinweis.** Der Status fragt `ProjectCreator.templateRepository`
(jackyzha0/quartz), der Lauf holt vom Remote `quartz-upstream` des Projekts, den QuartzHub beim ersten
Update mit derselben Adresse anlegt. Zeigt er woandershin (eine eigene Kopie), sagt die Updates-Seite das
(`CoreUpdate.divergingUpstream`, nur `git remote get-url`, kein Netz). Den Status gegen diesen Remote zu
prüfen, hätte beim Öffnen der Seite eine Adresse aus der git-Konfiguration eines fremden Projektordners
angesprochen; den Lauf fest auf jackyzha0 umzustellen, hätte eine eingerichtete Kopie still übergangen.
Test: `aDivergingUpstreamIsNamed` (ohne Remote nichts, dieselbe Adresse anders geschrieben nichts, eine
andere wird genannt), Gegenprobe scheitert; an der App gesehen auf einer Kopie mit Fork-Remote.

## QuartzControl verschwindet (2026-11-14)

Entschieden (Nutzer, 2026-11-14, nach dem Release von 1.0.0): QuartzControl hatte keine Nutzer, also
kommt es überall heraus. Drei Fragen, drei Antworten:

- **Die App:** Die Übernahme aus QuartzControl (Dialog beim ersten Start, „Aus QuartzControl
  übernehmen“ unter Zugänge, `ProfileMigration`, `ChromiumSafeStorage`) und das Band neben einem
  laufenden QuartzControl (`Coexistence`, `CoexistenceBand`) sind entfernt, ebenso der Startschalter
  `-QHMigrationSource`, ihre 28 Texte und Tests. Die Umstellungen alter Formate bleiben, ihre Hinweise
  sagen „eine ältere Fassung“. Die Übernahme des Nutzers war am 2026-11-11 gelaufen; sein Profil hat
  keine Zugänge mit `encryptedSecret` mehr, die Abfrage dafür fehlt also niemandem.
- **Das Dateiformat bleibt:** die Marker `QuartzControl:managed/variables/syntax`,
  `_quartzcontrol.scss`, `.quartz-gui/`, Stash-Name und Merge-Betreff des Kern-Updates (die beiden
  nur bis 2026-11-22, siehe „Merge-Betreff“ unter Quartz 5.2), `createdBy.app` alter Pakete und die Adresse `quartzcontrol-templates`. Sie stehen in den Projekten;
  umbenennen hieße alle umstellen, ohne Nutzen für den Leser.
- **Im Netz:** QuartzControls Repo wird privat (damit sind Releases und Website weg), `latest.json`
  im Vorlagen-Repo wird gelöscht.

QuartzControls Code bleibt hier die Spezifikation, aus dem lokalen Klon; die Golden-Tests gegen ihn
bleiben. Handbuch, READMEs und Example nennen QuartzControl nicht mehr.

`ps -p <pid> -o command=` lebte in `Coexistence` und wird von `ServerScan.isQuartzServer` gebraucht;
es steht jetzt dort. `Keychain` zog von `Migration/` nach `Publishing/`.

Nachgezogen am selben Tag: quartz-forms 0.6.1 nennt QuartzHub statt QuartzControl (Kommentare und der
Kopf der erzeugten `relay-config.php`), QuartzHub 1.0.2 nimmt 0.6.1 als gleichen Code (`FormsOptions.sameCode`,
der Formulare-Reiter fragt es wie die drei anderen). An einer Kopie von gui-test gemessen: 0.6.1 ohne
Hinweis, 0.6.2 mit „Dieser Editor kennt quartz-forms 0.6.0, installiert ist 0.6.2“. Die Fassung liest
`PluginSchemaReader` aus `quartz.version` des Pakets, nicht aus dem `version` oben.

## Quartz 5.2 (2026-11-22)

Quartz 5.2.0 ist am 2026-11-22 erschienen (Tag `v5.2.0`, annotiert, Commit 5680044, an dem Tag
zugleich der Kopf von `v5`). Die Projekte stehen auf 7cfb079, einem Commit nach v5.1.0, weil
QuartzHub bisher dem Branch folgte. Plan mit allen Punkten: Entscheidungen des Nutzers vom selben
Tag (Kern nur aus Releases; neue Schriftfelder unter Stile ▸ Basis; quartz-multilanguage anpassen,
quartz-betterbases bleibt eingefroren; alles in 1.1.0).

Gemessen vorher an einer Kopie von gui-test (7cfb079 und lokaler Stand, v5.2.0 hineingemerged,
`npm install`, `quartz build`):

- Nach `git fetch <url> refs/tags/v5.2.0` ist `FETCH_HEAD` das Tag-Objekt (e9eae45), der Commit
  erst `FETCH_HEAD^{commit}` (5680044).
- quartz-fonts-Eintrag mit `enabled: false` und `theme.fontOrigin: local`: keine Datei in `public/`
  nennt fonts.googleapis.com; Quartz warnt, `configuration.fonts` sei damit aus.
- `plugin doctor --fix` entfernt den Eintrag und schreibt `configuration.fonts: {enabled: false}`.
- Ohne Eintrag und ohne `configuration.fonts` (so legt 5.2 Projekte an) bei `theme.fontOrigin:
  local`: 148 Dateien mit `<link href="https://fonts.googleapis.com/css2?family=Noto Sans…">`. Die
  eingebaute Schrift liest `theme.fontOrigin` nicht, ihr Standard ist `googleFonts`.
- Mit `configuration.fonts: {fontOrigin: local, h1: Lora, interface: Inter}`: keine Datei, und das
  CSS setzt `--h1-font: Lora`, `--font-interface: Inter` und weiter `--bodyFont` usw.
- Ein Callout ist `<div class="callout note" data-callout="note">`, sein Titel
  `<div class="callout-title-inner">Ein Titel</div>` ohne `<p>`, eine Transklusion
  `<div class="transclude internal-embed markdown-embed">`.

### Kern aus Releases

**Entschieden (Nutzer, 2026-11-22): Kern-Updates und neue Projekte gehen nur noch auf ein Release.**
QuartzControl fragte `ls-remote HEAD` und merged den Kopf des Standard-Branches (`updateService.ts`,
„branch naming isn't guaranteed stable“); so kam jeder einzelne Commit zwischen zwei Releases in die
Projekte. Jetzt:

- **Welches Release:** die Tags `vX.Y.Z` aus `git ls-remote -- <url> 'refs/tags/v*'`, ohne
  Vorabversion, das höchste derselben Hauptversion wie `package.json` des Projekts
  (`CoreUpdate.releases`, `newest`). Annotierte Tags nennen auf der `^{}`-Zeile den Commit, die
  gewinnt. Kein Aufruf der GitHub-API: git fragt ohnehin, und die API hätte ein Ratenlimit.
- **Eine neue Hauptversion** wird auf der Updates-Seite genannt (`Status.newerMajor`), nicht als
  Update angeboten: Ein Wechsel auf Quartz 6 ist kein Merge, den man nebenbei macht.
- **Status:** Ist der Release-Commit schon in der Geschichte, gilt „Aktuell“. Ein Projekt, das vom
  Branch kam und neuer ist als das letzte Release, wird so nie zurückgestuft.
- **Lauf:** `git fetch --no-tags quartz-upstream refs/tags/<tag>`, dann `FETCH_HEAD^{commit}`, und
  gemerged wird diese SHA. Mit `FETCH_HEAD` legt git für ein annotiertes Tag immer einen
  Merge-Commit an (Gegenprobe: `statusAndRunGoToTheNewestReleaseOfTheMajorVersion` wird rot, kein
  Fast-Forward). Ohne Release (kein Netz) bricht der Lauf ab, bevor ein Snapshot entsteht. Fehlt das
  Tag in einem abweichenden `quartz-upstream` (eigene Kopie ohne Tags), sagt die Meldung das.
- **Anlegen:** voll klonen wie bisher, dann das höchste Release aus dem Klon selbst lesen
  (`ls-remote` auf den eigenen Ordner, kein zweiter Netzzugriff) und den Standard-Branch mit
  `reset --hard` darauf setzen: ein Branch, kein losgelöster HEAD, weil Git-Sync und Branch-Ziele
  ihn pushen. Ohne Release scheitert das Anlegen mit einem eigenen Satz.
- **Was gleich bleibt:** die Notiz und der ganze Ablauf nach dem Merge (Stash-Name und Merge-Betreff
  seit dem Nachtrag unten, „Merge-Betreff“). Der
  Weg über den Branch bleibt als `CoreUpdate.Target.branchHead` und ist der des Abgleichs mit
  QuartzControls 85 Schritten (`replaysQuartzControlsSteps`, unverändert grün).

Was das nicht leistet: Auch ein Release kann QuartzHub brechen (5.2 baut die Callouts um), und
Plugins hängen weiter an ihren eigenen Commits (`quartz.lock.json`). Der Gewinn ist, dass ein
Kernstand erst in ein Projekt kommt, wenn Quartz ihn freigibt, und dass man vorher messen kann.

Tests: `releasesAreTheVersionTagsWithTheirCommits`, `statusAndRunGoToTheNewestReleaseOfTheMajorVersion`,
`aProjectNewerThanTheReleaseIsNotTakenBack`, `withoutAReleaseTheStateIsUnknownAndTheRunStopsFirst`,
`aForkWithoutTheTagIsNamed`; beim Anlegen `theWholeWayWithEveryAnswerGiven` (HEAD = Commit von
v5.1.0 auf Branch `v5`, obwohl danach noch ein Commit mit Vorabversion kommt) und
`anUpstreamWithoutAReleaseIsRefused`.

**An der App gemessen (2026-11-22, Demo-Projekt der Handbuch-Aufnahmen, mit Netz):** Vorher
„Installiert: Quartz 5.1.0 (7cfb079) · Neuestes Release: Quartz 5.2.0 (5680044) · 43 Commits
fehlen“, „Update verfügbar“. Die Frage sagt „Dabei wird das neueste Release von jackyzha0/quartz
geholt …“. Der Lauf endet mit einem Merge-Commit, dessen zweiter Elternteil 5680044 ist (nicht das
Tag-Objekt), Branch `v5`, „Das Kern-Update ist abgeschlossen.“, danach „Aktuell“ mit „Installiert:
Quartz 5.2.0 (5680044) · Neuestes Release: Quartz 5.2.0 (5680044)“. Quartz' Prüfung danach meldet
den quartz-fonts-Eintrag; „Konfiguration umstellen“ schrieb `fonts: {enabled: false}` (dazu
„Schriften eingebaut“, „Auch wenn die Config anders kam“).

### Merge-Betreff

**Entschieden (Nutzer, 2026-11-22, nach der Messung oben):** Der Merge-Commit hieß in jedem Projekt
„Merge quartz-upstream (via QuartzControl)“, auch nach dem Kern-Update in QuartzHub, und der
Stash-Eintrag für die npm-Dateien „QuartzControl: core update <sha>“. Beides war ein Format beider
Apps (Nutzer, 2026-11-06); seit QuartzControl eingestellt ist und aus allem heraus kam, liest es nur
noch QuartzHub. Jetzt:

- **Betreff mit Release:** „Merge Quartz 5.2.0 (via QuartzHub)“ (`CoreUpdate.mergeMessage(release)`).
  Die Historie eines Projekts sagt damit, welches Release wann kam.
- **Stash:** „QuartzHub: core update <sha>“.
- **Das Alte wird weiter erkannt** (`isOwnMergeSubject`, `isOwnStash`): Projekte tragen die
  Merge-Commits von 1.0 und vielleicht noch einen Stash-Eintrag eines abgebrochenen Laufs. Ein Lauf,
  der einen offenen Lauf von 1.0 zu Ende bringt, darf dessen Merge-Commit weiter ergänzen (`--amend`),
  und ein alter Eintrag wird beim Abbrechen zurückgelegt wie ein neuer.
- **`.branchHead` schreibt QuartzControls Namen:** Der Weg über den Branch ist der des Abgleichs mit
  QuartzControls 85 Schritten, und die Goldens tragen dessen Wortlaut (`replaysQuartzControlsSteps`,
  unverändert grün).

Tests: `namesAreQuartzHubsAndQuartzControlsAreKnown` und
`aReleaseIsMergedUnderItsNameAndBothStashNamesAreKnown` (Merge ohne Fast-Forward auf 5.1.0, ein
Stash-Eintrag von QuartzControl gilt als eigener, einer des Nutzers nicht). Gegenprobe: Betreff ohne
Release und Erkennung nur des neuen Namens machen beide rot (sechs Befunde).

### Schriften eingebaut

5.2 baut quartz-fonts als fünften Teil der Verarbeitung ein (`configuration.fonts`, Emitter mit
Order 60, nimmt die Einträge `quartz-fonts` und `fonts` auf). Ob ein Projekt ihn hat, liest
`QuartzFeatures.fontsBuiltin` an `quartz/plugins/builtins/fonts.ts`; ein 5.1-Projekt sieht keinen
fünften Teil und hält seinen Eintrag nicht für aufgenommen.

- **Konfiguration ▸ Website ▸ Verarbeitung ▸ Schriften:** Ein/Aus und „Schriften des Themes
  verwenden“. Die Herkunft steht dort nur zum Lesen, eingestellt wird sie weiter unter Stile ▸ Basis
  („eine Stelle je Einstellung“; im Plan stand ein Auswahlfeld, das wäre eine zweite Stelle gewesen).
- **Lokal bleibt lokal:** Wo QuartzHub „lokal“ schreibt, schreibt es auch
  `configuration.fonts.fontOrigin: local`, sonst lädt der eingebaute Teil von Google (Messung oben:
  148 Dateien). Zurück auf Google geht nur ein `local`, das QuartzHub gesetzt haben kann.
- **Auch wenn die Config anders kam** (gefunden beim Kern-Update des Demo-Projekts in der App,
  2026-11-22): Ein Projekt, das vor 1.1 „lokal“ gespeichert hat, kommt ohne den Schlüssel auf 5.2,
  und `plugin doctor --fix` schreibt aus dem ausgeschalteten quartz-fonts-Eintrag nur
  `fonts: {enabled: false}`. Schaltete man die Schriften danach unter Verarbeitung ein, verlinkte der
  eingebaute Teil Google, während Stile „lokal“ zeigte. Regel jetzt: `theme.fontOrigin: local` auf
  5.2 heißt auch `configuration.fonts.fontOrigin: local`, wo der Schlüssel fehlt
  (`FontDelivery.withLocalBuiltinOrigin`). Sie gilt beim Speichern der Konfiguration und als fünfter
  Schritt vor jedem Build (`FontService.keepBuiltinFontsLocal`, sagt es einmal in der Konsole; ohne
  lesbare Config schweigt er, das sagt schon der Frames-Schritt). Eine Herkunft, die jemand
  geschrieben hat, bleibt. Am Demo-Projekt: Einschalten und Speichern schrieb `enabled: true,
  fontOrigin: local`, der Build danach verlinkt Google nirgends. Tests:
  `aLocalProjectKeepsTheBuiltInLocalWhereverItsConfigCameFrom`, `theBuildDoorKeepsQuartz52sFontsLocal`
  (Gegenprobe: ohne die Regel beide rot).
- **Oberflächenschrift und Schrift je Überschrift** (Stile ▸ Basis, nur mit 5.2 und eingeschaltetem
  Teil): geschrieben unter `configuration.fonts.interface` und `.h1`–`.h6`. Quartz setzt dafür nur
  Variablen und Regeln, lädt aber keine dieser Familien: `googleFontHref` fragt Google nach Titel,
  Überschriften, Text und Code (gelesen in `quartz/plugins/builtins/fonts.ts` von v5.2.0). Liefert
  QuartzHub die Schriften lokal aus, holt es diese Familien mit (`FontDelivery.fetchedTypography`,
  Gewichte wie Quartz' Prüfung: eine Überschrift wie die Überschriften, die Oberfläche wie der Text
  ohne Kursiv); mit Google sagt ein Hinweis, dass sie nur wirken, wenn die Schrift auf dem Gerät ist.
  Ein Theme kann die Oberflächenschrift überdecken (sie ist nur eine Variable in Quartz' Ebene),
  eine Überschrift nicht (Quartz schreibt sie ohne Ebene). Tests:
  `theBuiltInsOwnFieldsAreFetchedWithTheTypography`, `aFamilyOfTheBuiltInsFieldsIsMissingUntilFetched`,
  `theBuiltInsFieldsAreWrittenUnderConfigurationFonts`, `theBuildDoorFetchesQuartz52sOwnFields`
  (Gegenprobe: ohne die Felder in `fetchedTypography` bzw. am Build-Tor rot).
- **Basis-URL** (gemessen 2026-11-22 an der 5.2-Kopie von gui-test, Build mit `--config` auf eine
  Kopie ohne `baseUrl`): Ohne Basis-URL bricht nur der Kern ab, in `componentResources.ts` („baseUrl
  must be defined when using Google Fonts without cfg.theme.cdnCaching“), bei `theme.fontOrigin:
  googleFonts` mit `cdnCaching: false`; dieselbe Prüfung steht seit 2025 im Kern, also auch in 5.0 und
  5.1. Mit `cdnCaching: true` (Gegenprobe) und mit `local` baut es, der eingebaute Teil braucht sie in
  keiner Herkunft (`selfHosted` holte die Dateien ohne Fehler). Auch quartz-fonts braucht sie seit
  1.0.1 nicht mehr (sein CHANGELOG; 5.1 sperrt 1.0.2). Die Texte unter „Basis-URL“ und in der
  Übersicht nannten noch das Plugin „Fonts“ als Grund, aus QuartzControl übernommen; sie nennen jetzt
  Google-Schriften, die Quartz beim Build selbst holt. Fehlt `cdnCaching`, bricht es ebenso ab (Quartz liest ihn
  als falsch), fehlt `fontOrigin`, baut es. Die rote Warnung auf Stile ▸ Basis hing am Plugin mit
  `selfHosted` und folgt jetzt dieser Regel (`FontDelivery.coreDownloadsGoogleFonts`), gefragt an der
  Config auf der Platte (`StylesModel.configOnDisk`) und am Entwurf, wie Speichern ihn schreibt: Der
  Entwurf schreibt „lokal ausliefern“ als Google mit `cdnCaching: false`, `persist` macht daraus
  `local`. An der Kopie: QuartzControls Stand (Google, `cdnCaching: false`, keine Basis-URL) zeigt
  sie, nach „Jetzt ins Projekt holen“ ist sie weg. Test `onlyCoresOwnDownloadNeedsTheBaseUrl`
  (Gegenproben: nur `cdnCaching: false` statt „nicht wahr“, `fontOrigin` „nicht local“ statt
  „googleFonts“, beide rot).
- **Ein fehlendes `cdnCaching`** heißt für Quartz „herunterladen“, nicht „verlinken“ (`Head.tsx`
  verlinkt Google nur bei einem wahren Wert, `componentResources.ts` lädt bei einem falschen; der
  Build ohne Basis-URL oben warf genau dort). QuartzControl las den fehlenden Schlüssel als Link und
  zeigte „Google, direkt verlinkt“ in Orange; seine Goldens halten das 642-mal fest und bleiben so.
  QuartzHub liest die Config jetzt beim Laden von Stile wie Quartz
  (`FontDelivery.themeFontsAsQuartzReadsIt`: bei `fontOrigin: googleFonts` ein Wert, der kein
  Boolean ist, nach seiner Wahrheit) und zeigt den Stand wie QuartzControls Selbst-Hosten: Schalter
  an, „Quartz lädt diese Schriften erst beim Build …“, Speichern holt sie ins Projekt. An der Kopie
  angesehen. Test `aMissingCdnCachingIsQuartzDownloading` (Gegenprobe: fehlend als wahr gelesen, rot
  mit 7 Befunden).
- **Ein fehlendes `fontOrigin`** heißt für Quartz `local`: `Head.tsx` verlinkt und
  `componentResources.ts` lädt nur bei `"googleFonts"`, der eingebaute Teil ebenso, und keine Stelle
  setzt einen Standard. Build der Kopie ohne den Schlüssel (`cdnCaching: true`): keine Seite und kein
  Stylesheet nennt Google, mit `googleFonts` 148 (Gegenprobe). QuartzControl las auch diesen
  fehlenden Schlüssel als Google; `themeFontsAsQuartzReadsIt` liest ihn jetzt als `local`, mit
  QuartzHubs Block also als „von QuartzHub ausgeliefert“ statt „Quartz lädt erst beim Build“ (an der
  Kopie angesehen). Test `aMissingFontOriginIsLocal` (Gegenprobe: Schlüssel liegen lassen, rot mit
  3 Befunden).
- **Umstellen schaltet die Schriften ein, wo nur der alte Eintrag sie ausschaltete** (gefunden am
  00_test des Nutzers, 2026-11-22): QuartzControls Vorlage lieferte quartz-fonts ausgeschaltet, wegen
  seines Google-Aufrufs, nicht um Schriften abzuschalten. `plugin doctor --fix` übernimmt das als
  `fonts.enabled: false`, und Oberflächenschrift und Schrift je Überschrift verschwanden ohne Wort.
  Der Nutzer: Plugin und eingebaute Schriften sind eine Einstellung, Umstellen soll beides umstellen.
  Vorher gemessen, an einer Kopie von 00_test, je ein Build aus und an (lokal und Google, ohne Theme,
  mit Theme ohne und mit eigenen Schriften): Eingeschaltet setzt Quartz ohne Oberflächenschrift
  Obsidians Systemschrift statt `var(--bodyFont)` (acht Stellen der Vorlage), und h1–h6 bekommen die
  Überschriftenschrift ohne Ebene, was Regeln der Vorlage für Überschriften mit anderer Schrift schlägt
  (sichtbar nur, wenn Überschriften- und Textschrift verschieden sind). Mit einem Theme, das eigene
  Schriften mitbringt, nur die vier Grundvariablen, gleiche Werte. Google: kein zusätzlicher Aufruf.
  Regel jetzt (`FontDelivery.fontsOffOnlyByOldEntry`, `withFontsOnAsBefore`): Sind die Schriften nur
  wegen eines ausgeschalteten alten Eintrags aus, schreibt „Konfiguration umstellen“ nach Quartz'
  Lauf `enabled: true` und, ohne Theme mit eigenen Schriften, die Textschrift als Oberflächenschrift;
  der Dialog und die Ausgabe sagen es, Quartz' Snapshot davor hält beides. Dasselbe beim Anwenden des
  Teils „Aussehen“ einer 5.2-Vorlage auf ein Projekt mit dem alten Eintrag. Der Rest bei den
  Überschriften bleibt in Kauf genommen. An der Kopie in der App: Dialog mit dem Satz, danach
  `enabled: true, interface: Noto Sans`, Build mit `--font-interface: Noto Sans` und ohne Google.
  Tests `fontsOffByAnOldEntryOnlyAreTurnedOnAsTheSiteWas` (Gegenprobe: ohne Theme-Bedingung und ohne
  die Prüfung auf den alten Eintrag rot), `onQuartz52TheBasicPackageKeepsTheFontsLocal` (Gegenprobe:
  ohne die Regel beim Anwenden rot).

### Callouts und Transklusionen als `<div>` im Export

5.2 schreibt Callouts als `<div class="callout …">` und Transklusionen als
`<div class="transclude …">`, vorher `<blockquote>`. Das PDF nimmt die Stylesheets der Website und
war davon nicht betroffen. ePub und Offline-HTML stylen mit eigenem CSS über `blockquote`, dort
hätten Callouts ihren Hintergrund und Transklusionen ihre Linie verloren. Die Regeln nennen jetzt
beide Formen als einfache Selektorliste (`EpubPack.quartz52Selectors`; kein `:is()`, das ältere
Lesesysteme nicht kennen); im PDF bleibt ein `div.callout` wie ein `blockquote.callout` auf einer
Seite. Der Abgleich mit QuartzControls Golden wendet dieselbe Änderung auf dessen Ausgabe an, und
`calloutsAndTransclusionsAsDivsAreStyled` verlangt die Selektoren selbst (Gegenprobe: ohne sie rot).
Gemessen an der 5.2-Kopie von gui-test: `qh-check export-book … --offline --pdf` und QuartzControls
`check:export` ohne Befund außer „nicht getaggt“, epubcheck 0 Fehler, Callout und Transklusion im
PDF wie auf der Website.

### `quartz build --config`

5.2 kann eine andere Config bauen (`--config`/`-C`, gesetzt als `QUARTZ_CONFIG_PATH`, gelesen in
`config-loader.ts`, `install-plugins.ts`, `plugin-data.js`). QuartzHub kennt je Projekt eine Config
und bietet das nicht an. Damit eine Variable aus der Umgebung des Nutzers keinen Build auf eine
andere Datei lenkt, gibt `ToolEnvironment` sie keinem Kindprozess weiter, ebenso
`QUARTZ_CONFIG_QUIET`, das Quartz' Warnungen zur Config verschluckt
(`quartzsConfigVariablesStayBehind`, Gegenprobe rot).

### quartz-multilanguage 0.3.1

Der Übersetzungshinweis des Plugins ist jetzt ein `<div class="callout multilanguage-notice">` statt
eines `<blockquote>`, wie Quartz 5.2 Callouts schreibt. Gemessen an der 5.2-Kopie von gui-test in
Chrome, beide Formen auf derselben Seite, die Stile des Plugins dort, wo Quartz sie einsetzt
(unlayered nach `index.css`): Ohne Community-Theme kein Unterschied, mit und ohne Vorlagenstile, hell
und dunkel; die Blockquote-Regel von Quartz verliert gegen die eigenen Regeln des Plugins (der Plan
hatte das als Grund angenommen, es stimmte nicht). Mit Theme („minimal“, „its-theme“) und den
Stilen der Vorlage bekam der Hinweis als `blockquote` die Zeilenhöhe des Themes für Zitate (24 px),
die echten Callouts daneben 25,6 px; als `div` gleich. Unter 5.1 kehrt sich dieser Fall um, deshalb
steht es im CHANGELOG; `quartzVersion` bleibt `>=5.0.0`. QuartzHubs Export entfernt den Hinweis über
seine Klasse (`Helpers/src/export/pageScripts.ts`), egal welches Element er ist. quartz-betterbases
bleibt eingefroren (Nutzer, 2026-11-22).

### bases-page `propertyLabels`

Die neue Option von bases-page (ob eine Spalte den Namen oder den Titel der Eigenschaft zeigt) kommt
über das Options-Schema ohne eigene Arbeit an: `qh-check option-schema <Demo> --plugin bases-page
--dump` liest sie als Auswahl `name`/`title`, Standard `name`, Herkunft `schema` (2026-11-22).

### Vorlage qc-basic für 5.2

`scripts/template-quartz52.mjs`, gemessen an der 5.2-Kopie von gui-test (dieselben Stylesheets wie
die Vorlage), je Variante gebaut und in Chrome verglichen (berechnete Schrift je Elementart auf fünf
Seiten; Kasten und Titellage eines Callouts):

- **Der quartz-fonts-Eintrag (aus) geht.** Er hält den eingebauten Teil aus, und Quartz warnt bei
  jedem Build, man solle `plugin doctor --fix` laufen lassen.
- **Nur `fontOrigin: local` reichte nicht.** Der eingeschaltete Teil setzt `--font-interface` auf
  Obsidians Systemstapel, die Stylesheets der Vorlage hatten `var(--bodyFont)`: Suchknopf,
  Schlagwort-Links und einige Absätze wechselten von Noto Sans zur Systemschrift (7 Elementarten).
  Mit `interface: Noto Sans` dazu: 0. Was bleibt, ist der Ersatz-Stapel hinter „Noto Sans“, den der
  eingebaute Teil nicht schreibt; die Dateien liegen lokal, die Schrift fehlt also nie. Die
  Oberflächenschrift steht damit sichtbar unter Stile ▸ Basis, statt still dem Text zu folgen.
- **Callouts verloren 8 px Innenabstand oben und unten.** Ein 5.1-Callout war ein `blockquote` und
  bekam ihn von `article blockquote` in `content.scss`. Die Regel nimmt `:where(div.callout)` dazu
  (Gewicht 0, `.callout` setzt weiter Rand, Außenabstand und Hintergrund): 0 Unterschiede gegen ein
  `blockquote`-Callout im selben Build, vorher 3. Transklusionen waren schon gleich.

Projekte, die vor 5.2 aus der Vorlage entstanden sind, behalten ihre Dateien. Wer sie auf 5.2 hebt,
bekommt Quartz' Warnung zum Eintrag und Callouts ohne diesen Abstand, bis er beides wie oben ändert.

## Quartz 5.2.1 (2026-11-22)

5.2.1 erschien am Abend nach 5.2.0 (Release `v5.2.1`, acht Dateien). Drei Teile treffen QuartzHub:
Schriften, das Raster auf Handy und Tablet und `@quartz-themes/core` 3.1. Die Themes sind ein eigenes
Vorhaben (Community-Themes, `ThemeMarketplace`) und hier nicht behandelt.

### Schriften

- **Oberflächenschrift und Schrift je Überschrift lädt Quartz jetzt selbst** (`googleFontHref` im
  eingebauten Teil nimmt `interface` und `h1`–`h6` dazu, ebenso `selfHosted`). QuartzHub liest das
  aus dem Projekt: `QuartzFeatures.fontsLoadsAll`, wenn `type FontRole` in
  `quartz/plugins/builtins/fonts.ts` `"interface"` nennt (5.2.0: nicht). Damit fällt unter Stile ▸
  Basis der Hinweis „…lädt Quartz nicht von Google…“ weg, und die Liste der geltenden Schriften
  (Eigenes CSS, Inspektor) sagt für diese Felder, woher sie kommen, statt „keine @font-face-Regel“.
  Angesehen an einer Kopie des Demo-Projekts mit „direkt von Google“, `interface: Inter`, `h1: Lora`:
  mit 5.2.1s `fonts.ts` kein Hinweis, „lädt beim Seitenaufruf von Google“; mit 5.2.0s der Hinweis
  wieder da.
- **Eine Stärke allein wird angefragt.** Quartz' `<Head>` (`quartz/util/theme.ts`, unverändert) und
  QuartzControl schreiben `wght@` nur für mehr als eine Stärke; `weights: [700]` holte so 400.
  Kursiv mit einer Stärke wurde `Name:ital`, und das beantwortet Google mit HTTP 400 (curl,
  2026-11-22: `Roboto:ital` 400, `Roboto:ital@0;1` 200 normal und kursiv, `Roboto:wght@700` 200 nur
  700). Der eingebaute Teil von 5.2.1 schreibt es neu (`formatMerged`); QuartzHubs eigenes Holen
  ins Projekt (`GoogleFontRequest.familyParameter`) übernimmt diese Schreibweise, unabhängig von der
  Quartz-Fassung, weil es nur bestimmt, welche Dateien im Projekt liegen. Zwei der neun Fälle aus
  QuartzControls Golden File weichen damit bewusst ab und stehen im Test. Ein Projekt mit einer
  einzelnen Stärke holt beim nächsten Speichern oder Build neu, weil sich die gespeicherte Anfrage ändert.
  Doppelte Familien (dieselbe Schrift für Überschrift und Text) nimmt Google ohne Zusammenführen an
  (35 Regeln für `Inter:wght@400;700` und `Inter:ital,wght@…`).
- **Ausdrücklich gesetzte Schriften gelten mit einem Obsidian-Theme** (`--font-*-override` auf
  `html body`). QuartzHub schreibt eine Oberflächenschrift nur ohne Theme mit eigenen Schriften
  (`withFontsOnAsBefore`), daran ändert sich nichts.

### Raster auf Handy und Tablet

Quartz' Inhaltsspalte ist `minmax(0, 1fr)` statt `auto`, damit ein breites Element im Kopf die
Seite nicht verbreitert. QuartzHubs eigene Frames setzen das äußere Raster selbst auf `auto`
(`GridFrameCss.outerGridOverride`). Gemessen in WebKit bei 390 px am Build des Demo-Projekts (Frames
editorial, index, focus), `auto` gegen `minmax(0, 1fr)`:

- langer Titel, langes Wort ohne Umbruch im Kopf, 1000 px breiter Block im Kopfbereich: Spalte in
  beiden Fällen 358 px. Einziges Kind von `#quartz-body` ist `.qgframe-grid`, und dessen Bereiche
  (`min-width: 0`, `fr`-Spuren) halten den Inhalt;
- Gegenprobe, ein 1000 px breites Element direkt im äußeren Raster: `auto` 1000 px, `minmax` 358 px.
  Die Messung sieht die Verbreiterung also;
- ein Frame, dessen eigene Spalten breiter sind als der Bildschirm (`repeat(12, 40px)`): mit `auto`
  wächst die Spalte auf 696 px, mit `minmax` läuft das Raster über; die Seite ist in beiden Fällen
  712 px breit.

`GridFrameCss` bleibt deshalb bei `auto`: kein Fall, in dem `minmax(0, 1fr)` etwas sichtbar ändert,
und jede Änderung hieße, alle Frames neu zu bauen.

### themes-core 3: Messung vor dem Bau

Gemessen 2026-11-22 an einer Wegwerf-Kopie des Demo-Projekts (Quartz 5.2.0, altes Paket
`@quartz-themes/minimal` ^1.0.1, core-Eintrag aus mit `themeFonts: false`), aktualisiert mit
QuartzHubs eigenem Kern-Update auf 5.2.1, dann `npx quartz build` je Theme. Fassung `@quartz-themes/core`
3.1.0, auch um 23 Uhr noch die neueste. Plan: [`plan-themes-core-3.md`](../plan-themes-core-3.md).

- **Kern-Update ohne npm-Konflikt.** Die alten Theme-Pakete haben keine Peer-Abhängigkeit auf core
  (`npm view`: 1.0.1 ohne `peerDependencies`). Nach dem Update steht `@quartz-themes/core` ^3.1.0
  und daneben unverändert `@quartz-themes/minimal` ^1.0.1 in `package.json`; `npm install` lief
  durch, `plugin doctor` sagt nichts dazu. Aufräumen gehört deshalb auf die Theme-Seite, nicht in den
  Update-Lauf.
- **Theme-Angaben** (je etwa 15 s Build, das Umwandeln 50–150 ms):
  - Name (`Tokyo Night`, `Minimal`, `Void`), alte ID (`tokyo-night`, `minimal`), alte ID mit Variante
    (`catppuccin.frappe`: „12 Style Settings applied“), Repo (`kepano/obsidian-minimal`), lokaler
    Ordner (`./themes/Mein Theme` mit `theme.css`) und lokale Datei: gebaut.
  - **`default` scheitert:** „theme "default" is not in Obsidian's community theme registry (it was
    "Default", …)“. QuartzHubs bisherige Rückfallwahl darf nicht mehr vorkommen.
  - **Eine Adresse, die auf `.css` endet, liest core als lokalen Pfad** („theme file not found:
    …/demo/https:/raw.githubusercontent.com/…“): die Prüfung auf `.css` steht vor der auf `https://`.
    Mit einer Abfrage dahinter (`…/theme.css?x=1`) baut sie. Das gehört core (kein Issue); im Plan hängt QuartzHub bei einer
    Adresse auf `.css` selbst eine Abfrage an.
  - Tippfehler (`Minmal`): core schlägt drei Namen vor („Did you mean: "Minimal", "Mia", "Mimir"?“).
  - **Scheitert das Theme, scheitert der Build nicht:** Exit 0, das Plugin wird übersprungen
    („✗ … was skipped: it failed to initialise“, am Ende „✗ 1 error — the build continued“), die
    Website hat dann kein Theme. QuartzHub muss das aus dem Log melden.
- **Ohne Netz** (Node 24 mit `NODE_USE_ENV_PROXY=1` und einem Proxy auf einen geschlossenen Port):
  `Minimal` mit `cacheHours: 0` baut aus dem Cache; `Nord` ohne Cache scheitert („could not download
  theme "Nord" from github.com/lucas-haux/Nord (offline and not cached?)“), mit Netz baut es. Der
  Cache liegt unter `.quartz-cache/quartz-themes/` (Liste, `<owner>_<repo>@<version>.theme.css`,
  `@HEAD.manifest.json`, `url-…`, `fonts/`); Quartz' `.gitignore` nimmt `.quartz-cache` schon aus.
- **Ein Theme mit einem Modus** (`Void`, nur dunkel) mit `mode: light`: „only supports dark mode;
  using it“.
- **Wo das Theme im Build steht:** nicht in `index-<hash>.css` und nicht in der Seite, sondern in
  `static/resource-style-<hash>.css` (Quartz zieht jede `inline`-CSS eines Plugins in eine solche Datei,
  `componentResources.ts`, auch schon in 5.2.0), erkennbar an `@layer obsidian`. Darin auch die
  `@font-face` des Themes (Catppuccin: 60), deren Dateien unter `static/plugins/quartz-themes/fonts/`
  (18 Dateien). `SiteFonts` liest bisher nur `index-<hash>.css` und sieht sie nicht.
- **Schriften** (Catppuccin, Theme-Schrift Vollkorn; Demo: `typography` Noto Sans, `fonts.fontOrigin:
  local`), berechnet in WebKit:
  - `themeFonts` an: Absatz und Überschriften Vollkorn, der Seitentitel bleibt Noto Sans. Was
    Stile ▸ Basis für Text, Überschriften und Code in `theme.typography` schreibt, gilt bei einem
    aktiven Theme nicht als ausdrücklich gesetzt (`isExplicit` in `fonts.ts` sieht nur
    `configuration.fonts`).
  - Gegenprobe mit `configuration.fonts.body: Noto Sans` und `h2: Noto Sans Mono`: Absatz Noto Sans,
    h2 Noto Sans Mono.
  - `themeFonts: false`: Absatz Noto Sans.
  - Das `"??"` vor der Schrift ist Obsidians eigener Platzhalter aus `app.css`, kein Fehler.
- **Style Settings** mit QuartzHubs Schlüsseln (`<block>@@<setting>`): Klassenwahl
  (`catppuccin-theme-dark: ctp-macchiato`) wirkt (Hintergrund dunkel 30,30,46 → 36,39,58),
  Variablenwahl (`ctp-h1`, `ctp-h2: var(--ctp-pink)`) setzt `--h2-color` am h2 auf Rosa; ein falscher
  Schlüssel steht im Log („unknown Style Settings keys (ignored)“). **Die Farbe kommt trotzdem nicht
  an:** Die Regeln der Vorlage qc-basic (`h2,h3,…{color:var(--dark)}`) stehen ohne Ebene und
  schlagen `@layer obsidian`. Das ist nicht neu, core 2.0.1 legte das Theme ebenfalls in Ebenen
  (`obsidian-theme`), und gehört zur Vorlage, nicht zu core 3.

**Nachtrag 2026-11-23: core 3.1.1 und Quartz 5.2.2.** Beide erschienen am 22.11. nach der Messung
(core 22:40, Quartz 22:48). Quartz 5.2.2 ändert nur das Lockfile auf core 3.1.1, der Pin bleibt
`^3.1.0`. core 3.1.1 ändert zwei Stellen (`npm diff` gegen 3.1.0): `default`, `obsidian` und
`Obsidian default` (ohne Rücksicht auf Groß- und Kleinschreibung) sind Obsidians eingebautes Theme,
ohne Community-Theme und mit beiden Modi (Quelle `built-in`); ein `@font-face`, das schon ohne `src`
kam, wird nicht mehr als „nicht auflösbar“ entfernt. Die Prüfung auf `.css` steht weiter vor der auf
`https://`. Gemessen an derselben Wegwerf-Kopie:

- **`npm install` in einem Projekt auf 5.2.1 bleibt bei core 3.1.0**, das Lockfile hält die Fassung.
  Erst das Kern-Update auf 5.2.2 (Merge des Tags, dann `npm install`, von Hand in denselben Schritten
  wie `CoreUpdate`) bringt 3.1.1.
- **Mit 3.1.1 bauen alle drei Schreibweisen** (Exit 0, „Obsidian default: 0 rules converted“). Die
  Website bekommt Obsidians Grund-CSS in `@layer obsidian` (`resource-style-<hash>.css`, 315 KB).
  Gegenprobe mit ausgeschaltetem Eintrag: keine Datei mit `@layer obsidian`. `default` ist also eine
  eigene Wahl (Obsidians Aussehen), nicht dasselbe wie „kein Theme“.
- Damit gilt „`default` scheitert“ oben nur noch für core 3.0.0 bis 3.1.0, also Projekte auf Quartz
  5.2.0 und 5.2.1.

**Der Helfer `theme-fetch` (Schritt 1, 2026-11-23).** Er lädt das core des Projekts und ruft
`resolveTheme` so, wie `QuartzTheme` in 3.1.1 es tut (`theme` mit Vorgabe „Tokyo Night“, `variation`
angehängt, `cacheDir`, `cacheHours`, `version`), im Projektordner wie der Build. Von Hand gegen die
Wegwerf-Kopie (core 3.1.1), je Aufruf rund 60 ms aus dem Cache:

- `Minimal`, `catppuccin` mit `variation: frappe` (dazu das Preset mit 22 Style Settings),
  `default`, ein lokaler Ordner und der leere Eintrag („Tokyo Night“) laden; `Minmal` kommt mit
  cores drei Vorschlägen zurück; ein Ordner ohne core ist „missing“.
- Offline (ein `fetch`, das scheitert): `Nord` aus dem Cache geladen, `Things` ohne Cache mit
  cores Satz „offline and not cached?“.
- **Vorab laden trägt den Build:** `Things` online geladen (0,7 s), dann mit `theme: Things` und
  gesperrtem Netz (Proxy auf einen geschlossenen Port, wie oben) gebaut: „Things 2.2.6: 178 rules
  converted“, Exit 0.
- `QuartzFeatures.themesCore3` liest `declare function resolveTheme(` aus `dist/index.d.ts`; die
  Klammer gehört dazu, denn core 2.0.1 deklariert `resolveThemeId(` (aus dem Paket gelesen).
- Offen: Der Helfer läuft mit QuartzHubs Node und ohne die Umgebung der App. Ein Proxy über
  `NODE_USE_ENV_PROXY` erreicht deshalb den Build, nicht den Helfer. Gemessen ist das nicht.

**Der Katalog `ThemeCatalog` (Schritt 2, 2026-11-23).** Obsidians Liste statt `npm search`; heute
1061 Einträge, 186 KB, jeder mit `name`, `author`, `repo`, `screenshot`, `modes`, 15 mit `legacy`.
Gelesen aus der Liste selbst und aus core 3.1.1 (`getRegistry`, `resolveTheme`):

- **Wo die Liste liegt:** dieselbe Datei wie bisher, `theme-docs/community-css-themes.json` im Profil.
  Eine Kopie jünger als 24 h (nach mtime) antwortet ohne Abruf, wie core seine eigene Kopie hält.
  QuartzControl las sie nur ohne Netz; das ist die Abweichung, sie ändert keine Datei. Ohne Netz
  antwortet eine ältere Kopie als „nicht aktuell“, nach 15 Minuten wird wieder gefragt. „Neu laden“ und
  „Cache leeren“ fragen zuerst das Netz. `StyleSettingsSchema` liest dieselbe Liste über den Katalog;
  sein Golden-Lauf gegen QuartzControls Dienst bleibt unverändert grün.
- **Suchen wie core:** `owner/repo` nach Repo, dann der Name wie geschrieben, ohne Groß/klein, über den
  Slug (cores `slugify`, NFD, von Hand gegen dessen Zeile verglichen). `default`, Pfade und Adressen
  nimmt core vor der Liste, also treffen sie keinen Eintrag. Die Tabelle der 2.x-IDs ist cores: Welches
  Theme `catppuccin.frappe` meint, sagt `theme-fetch`.
- **Screenshots:** `raw.githubusercontent.com/<repo>/HEAD/<datei>` wie in Obsidian, je Segment kodiert.
  Zwei Einträge enden auf ein Leerzeichen (`"screenshot.png "`); die Datei liegt ohne es da (200 gegen
  404), wie ein Browser die Adresse kürzt. Zwei Einträge nennen keinen Screenshot. Ein Name mit `..`
  zählt als keiner.
- Die Liste lädt QuartzHub weiter von `…/master/…`, core von `…/HEAD/…`; beide zeigen auf denselben
  Branch. Der Golden-Lauf hält `master`.

**Style Settings aus core (Schritt 3, 2026-11-23).** Welche `@settings`-Blöcke ein Theme hat, liest
jetzt core selbst: `theme-fetch` ruft nach `resolveTheme` cores `parseStyleSettings` über denselben
Text, den `convertTheme` beim Build liest (Theme und `snippets`, mit Zeilenumbruch verbunden). Die
Funktion ist seit 3.0.0 exportiert und in 3.0.0, 3.1.0 und 3.1.1 wortgleich (aus den Paketen gelesen).
Die `snippets` holt der Helfer wie `QuartzTheme` über `resolveSnippet` mit denselben Optionen; einer,
der fehlt, lässt das Theme scheitern wie im Build. Gemessen an der Wegwerf-Kopie (core 3.1.1, aus dem
Cache, ohne Netz), gegen QuartzControls Regel (eigener Ausdruck, `yaml`, `id` oder `name`):

| Theme | core 3 | QuartzControls Regel |
|---|---|---|
| Minimal 9.1.4 | 3 Blöcke, 266 Einstellungen | keiner (Tabs im YAML) |
| Tokyo Night 1.1.8 | 2 Blöcke, 184 | 1 Block, 37 (der zweite mit Tabs) |
| Things 2.2.6 | 1 Block, 72 | keiner |
| Catppuccin 0.4.52 (2,3 MB) | 9 Blöcke, 38 | dieselben 9 |
| Nord, Obsidian default | keiner | keiner |

Ein Aufruf des Helfers samt Einlesen dauert 50–80 ms, auch für Catppuccin. Ein eigener Cache im Profil
lohnt dafür nicht: Das `theme.css` hält cores Cache im Projekt schon nach Quelle und Version
(`<owner>_<repo>@<version>.theme.css`). Das weicht vom Plan ab („`theme-docs/` nach Quelle und
Version“).

`StyleSettingsSchema.schema(of:)` macht aus cores Blöcken das Schema, das die Form schon kennt (`ids`,
`themeName`, `author`, `fields`). Es zählt Blöcke wie core: `id` wahr und `settings` nicht leer, eine Zahl
als ID wird zum Text. Das Preset einer alten ID (`catppuccin.frappe`) legt core unter die eigenen Werte des
Eintrags. In der Form erscheint es deshalb als Vorgabe des Felds; eine Themenfarbe ohne `@@light`/`@@dark`
gilt dabei wie in core als dunkel.

**Farben schreibt QuartzHub, wie core 3 sie liest.** core 3 nimmt je Feld und Modus einen Schlüssel mit
der Farbe (`#rrggbb`, `rgb(…)`, `hsl(…)`) und rechnet sie selbst ins Format des Themes um, `hsl-split`
zu `-h`/`-s`/`-l`, `rgb-values` zu `r,g,b` (`resolveStyleSettings`, `colorEntries` in core 3.1.1).
QuartzControl schrieb für core 2 das Format selbst, bei `hsl-split` drei Schlüssel; core 3 meldet die als
„unknown Style Settings keys (ignored)“, die Farbe kam nicht an (an core gemessen: `t@@acc-h`, `-s`,
`-l` unbekannt, `t@@acc: #ff0000` ergibt `--acc-h: 0; --acc-s: 100%; --acc-l: 50%`). Seit Schritt 3
schreibt `StyleSettingsValues` den Hex-Wert; über alle 38 Farbfelder der Fixtures (Ultra Lobster,
Tokyo Night, ausgedachte, alle acht Formate) nimmt core alle 42 Schlüssel an, keiner unbekannt.
Sechs Ziffern ohne `#` bekommen es, denn core liest Hex nur mit. Gelesen wird zuerst der eine
Schlüssel, dann QuartzControls drei Teile; eine neu gesetzte Farbe entfernt die Teile ihres Modus,
„Zurücksetzen“ alle. Damit weicht das Schreiben von QuartzControl ab; der Golden-Lauf prüft Schlüssel,
Lesen und Gruppen weiter gegen QuartzControl, das Schreiben gegen die neue Regel.

Die Theme-Seite nutzt das bei core 3 (`QuartzFeatures.themesCore3`): Sie fragt `theme-fetch` mit den
Optionen des Eintrags, neu bei jeder Änderung außer an den Werten und am Modus. Jede Klasse, die das
Schema nennt, gilt als vorhanden, denn core wandelt das ganze CSS um; der Autor kommt aus dem Katalog,
fehlt er (Repo, Adresse, Datei), steht die Zeile ohne ihn. Lädt das Theme nicht, steht cores Satz da,
nicht „bietet keine Farbeinstellungen an“. Angesehen an einer Kopie des Demo-Projekts mit core 3.1.1:
Catppuccin mit 9 Blöcken und 36 Optionen, Autor „catppuccin“, die Werte des Eintrags gesetzt; `Minmal`
mit cores drei Vorschlägen. Das Preset einer alten ID ist nur in den Tests gesehen, nicht in der App.

**Schriften und Variablen aus dem Build (Schritt 4, 2026-11-23).** Mit core 3 gibt es kein
`node_modules/@quartz-themes/<id>/theme.json` mehr, aus dem `SiteFonts` und `VariableGraph` die Schriften
und die Variablentabelle des Themes lasen. Beide lesen jetzt das Blatt des Themes aus dem letzten Build:
`static/resource-style-<hash>.css` mit `@layer obsidian` (Quartz' `componentResources.ts` schreibt jede
`inline`-CSS eines Plugins in eine solche Datei, immer mit Hash). Gemessen an einer Kopie des
Demo-Projekts (Quartz 5.2.2, core 3.1.1, `theme: Catppuccin`, Theme-Schriften an, Build aus dem Cache
ohne Netz):

- **Schriften:** 61 `@font-face` im Blatt, davon 60 von Vollkorn mit Datei unter
  `static/plugins/quartz-themes/fonts/` (18 Dateien; die Adresse steht relativ zu `static/`) und Obsidians
  Platzhalter `font-family:"??"` ohne `src`. Der Platzhalter ist keine Schrift der Website und fällt weg;
  `SiteFonts.faces` meldet 60 Flächen mit Herkunft „theme“, die Vorschau bekommt ihre Dateien (1,6 MB,
  40 ms). Nur ein eingeschaltetes Theme mit Schriften zählt: Ein Blatt aus einem früheren Build ist nicht
  die Schrift der Website. Ein Name in der Adresse, der aus dem Schriftordner führt, wird nicht gelesen.
- Die Golden-Fälle aus QuartzControl mit `theme.json` (`site-fonts-golden.mjs`: das Theme minimal, eine
  kaputte und eine erfundene Datei) sind gestrichen, die übrigen unverändert neu erzeugt. Damit weicht
  QuartzHub hier bewusst von QuartzControl 1.3 ab, das core 3 nicht kennt.
- **Variablen:** Die Tabelle eines core-3-Themes ist nicht eine `:root`-Regel wie in core 2s `theme.json`.
  core behält die Spezifität des Obsidian-Themes und setzt die Werte auf `body`: `:where(body)` (0,0,0),
  `body` (0,0,1), `:where(body):is([saved-theme=dark] *)` (0,1,0), mit `:not(.qt-0)` als Polster.
  `VariableGraph` liest deshalb die Regeln in `@layer obsidian` mit einem kleinen Selektor-Abgleich
  (`ThemeSelector`: nur `html` mit `saved-theme` und `body` als sein Kind, ohne Klassen; was er nicht
  kennt, zählt nicht) und nimmt je Name und Modus die spezifischste, bei Gleichstand die letzte Regel.
  Was `body` selbst bekommt, gilt auf der Seite gegen jedes `:root`, auch ungeschichtet: Vererbung, nicht
  Kaskade. Am Catppuccin-Build: 1.124 Variablen vom Theme; jeder Wert ohne `var()` gegen WebKits Wert am
  `body` verglichen, je Modus: 936 gleich, 63 `inherit`/`initial` (der Graph zeigt den Text, WebKit den
  geerbten oder leeren Wert), 10 `env(…)` (WebKit löst sie auf), 2 eine Regel in `@supports`, die der
  Graph wie bisher als Ausnahme übergeht. Keine echte Abweichung. Der Graph braucht im Debug-Bau 325 statt
  185 ms.
- **Eine Anweisung endet am `;`.** Der Regelleser (aus QuartzControl) hielt `@charset "UTF-8";body{…}` für
  eine At-Regel und übersprang 473 Deklarationen des Themes. Dieselbe Lücke verlor in `custom.scss` die
  erste Regel nach `@use "./quartzcontrol";`. Jetzt endet eine Anweisung auf oberster Ebene am `;`; im
  Golden-Fall „edges“ steht deshalb `--tpl-own` aus `custom.scss`, den QuartzControl nicht sah.
- Die Golden-Fälle mit `theme.json` (`variable-graph-golden.mjs`) sind gestrichen; das Skript kann mit
  `--keep-real` neu erzeugen, ohne `real/` aus dem inzwischen geänderten gui-test neu zu kopieren. Die
  Graphen, die `VariableResolve` und `CssColor` als Eingabe nehmen (auch die mit dem Theme minimal),
  liegen als QuartzControls Ergebnis in `Fixtures/variable-resolve/graphs.json`.
- **Gefunden dabei:** Weil das Theme auf `body` setzt, kommt ein Wert, den Stile ▸ Variablen auf `:root`
  schreibt, mit core 3 nicht an (WebKit: `:root{--light:red}` gibt `html` Rot, `body` behält Catppuccins
  Wert). Mit `:root body` im selben Block kommt er in beiden Modi an. Entschieden vom Nutzer, umgesetzt im
  nächsten Abschnitt.
- **Wer die Schriften lädt** (`FontDelivery.loaders`): Mit core 3 ist der Lader des Themes `local`, nicht
  mehr `cdn` (unpkg); Stile ▸ Basis sagt unter „Schriften des Themes“, dass nichts von außen geladen wird.
  Ein Projekt mit core 2 behält die alten Sätze. Die drei Felder Überschriften, Fließtext und Code heißen
  „Wird vom aktiven Theme überschrieben“, sobald der Graph `--headerFont`, `--bodyFont`, `--codeFont` dem
  Theme zuschreibt: Mit Theme-Schriften setzt das Blatt sie auf `:where(body)`, ohne nicht (beide Builds
  gelesen). Die Oberflächenschrift aus `configuration.fonts` gewinnt dagegen: Quartz schreibt sie in
  `html body { --font-interface-override }`, und das Theme baut `--font-interface` daraus (WebKit am
  Build mit `interface: Noto Sans Mono`: `--font-interface` am `body` beginnt mit Noto Sans Mono). Ihr Feld
  heißt mit core 3 deshalb nur „überschrieben“, solange es leer ist. Angesehen in der App an beiden Kopien
  (Theme-Schriften an, Oberflächenschrift leer und gesetzt).

**Variablen gegen ein core-3-Theme (2026-11-23).** Entscheidung des Nutzers: Der Block `css-vars` bekommt
je Regel eine `body`-Hälfte, `:root,\n:root body { … }`, ebenso für Dunkel (`:root[saved-theme="dark"]`)
und „nur Hell“ (`:root:not([saved-theme="dark"])`). Damit weicht QuartzHub vom Format 1.3 ab; QuartzControl
1.3 liest die neue Form als „keine Variablen“ (eingestellt seit 2026-11-11).

- **Gemessen in WebKit** am Catppuccin-Build (`s4/demo`, `--light`, `--secondary` dunkel und nur hell, als
  ungeschichtetes `<style>` wie das kompilierte `custom.scss`): ohne Block `body` Catppuccin (hell
  `rgb(239, 241, 245)`, dunkel `rgb(36, 39, 58)`); alte Form: `html` die eigenen Werte, `body` weiter
  Catppuccin, Hintergrund unverändert; neue Form: `body` die eigenen Werte in beiden Modi, Hintergrund rot,
  `--secondary` hell grün, dunkel blau. Ungeschichtet schlägt die `body`-Hälfte die Regel des Themes in
  `@layer obsidian` unabhängig von dessen Spezifität.
- **Lesen** nimmt beide Formen (eine Regel wie bisher oder die Liste mit ihrer `body`-Hälfte); eine Regel nur
  für `:root body` ist keine des Blocks.
- **Vor jedem Build** (`StyleSheets.migrateVariableSelectors`, Schritt 3 der Build-Tür) bekommt ein Block in
  alter Form seine `body`-Hälften, in beiden Dateien, und die Konsole sagt es einmal
  (`main.variableSelectorsMigrated`). Nur die Köpfe werden ersetzt; Kommentare und Regeln, die jemand von
  Hand in den Block geschrieben hat, bleiben. Ohne diesen Schritt verlören Werte von vor heute gegen ein Theme,
  bis jemand Stile ▸ Variablen wieder speichert.
- **Kollisionen** (`variableCollisions`): Gegen die neue Form erreicht ein eigenes `:root { --x }` in
  `custom.scss` nur noch `html`; die Website zeigt darunter den Wert der Seite. Gezählt wird gegen die
  neue Form nur eine eigene Regel mit `body`-Hälfte, gegen die alte wie bisher. Im Golden-Fall
  „gui-test-moved“ meldet QuartzHub deshalb `[]` statt `["new-one"]`.
- **Golden Files**: QuartzControls Ausgabe bleibt die Quelle; die Tests bringen QuartzHubs Datei vor dem
  Vergleich in 1.3s Form (`cssVarsAsQuartzControl`, nur die Köpfe im Block) und prüfen die `body`-Hälfte
  für sich. Gegenproben: alte Form beim Schreiben, keine Umstellung, Kollisionen immer nach alter Form,
  Lesen ohne Liste, Build-Tür ohne den Schritt: jede rot.
- Die Hinweise „Deine Werte hier gewinnen gegen das Theme …“ (`styles.variables.themeNote`) und „… im
  Variablen-Tab gezielt überschreiben“ (`themeEditor.overrideStillEditable`) stimmen damit wieder.

**Aufräumen und Vorlagen (Schritt 5, 2026-11-23).**

- **`ThemeLegacy`** findet, was core 2 hinterließ und core 3 nicht nutzt: Pakete `@quartz-themes/<id>` in
  `package.json` (außer `core`; im Demo-Projekt auf 5.2.2 liegt `@quartz-themes/minimal`), die Optionen, die
  core 3.1.1 übergeht (`DEPRECATED` in seinem `transformer.ts`: `aspects`, `include`, `calloutStyle`,
  `fonts`, je mit einer Zeile im Log), und `hsl-split`-Farben in QuartzControls drei Schlüsseln. Die Farben
  nur mit dem Schema des Themes: Ohne es ist ein Schlüssel auf `-h` nicht sicher ein Teil. Aus den drei Teilen
  wird der eine Schlüssel mit der Farbe, wie Stile ▸ Community-Themes sie seit Schritt 3 schreibt; Teile neben
  einer eigenen Farbe und Teile, die keine Farbe ergeben, gehen ersatzlos. Die Theme-ID bleibt, auch eine alte.
  Entfernen nimmt einen Snapshot (`pluginChange`, „Altes Theme-Zubehör entfernt“), schreibt dann die Config
  und ruft zuletzt `npm uninstall`: die Config braucht kein Netz und ist, was core bei jedem Build liest.
  Die Seite bekommt den Kasten „Aufräumen“ in Schritt 6.
- **Der Vorlagen-Teil „Theme“ installiert nichts mehr.** QuartzControl installierte `@quartz-themes/core` und
  `@quartz-themes/<id>`; mit core 3 ist der Teil nur noch der Eintrag. In ein Projekt ohne core 3 (core 2.x
  oder keins) wird er nicht übernommen: Die Teile-Wahl sagt „Wird nicht übernommen: Community-Themes brauchen
  … erst ein Kern-Update“, der Import warnt (`themeNeedsCore3`). Die Warnung „Das Theme-Paket ließ sich nicht
  installieren“ ist weg. Eine alte ID oder Option aus einer Vorlage bleibt, wie sie kam; core 3 kennt die ID,
  den Rest räumt `ThemeLegacy` ab. Abweichung von QuartzControl: Das Golden-Replay (`templates-golden.mjs`)
  bekommt in jedem Projekt ein core 3 als Stellvertreter (`resolveTheme` in `index.d.ts`) und streicht aus
  QuartzControls Erwartung jedes `@quartz-themes/…` in `requires`, `missingPackages` und `npm install` (das
  Manifest einer Vorlage, die QuartzControl schrieb, bleibt, wie es ist); alles andere vergleicht es weiter.
  Gegenproben: Plan oder Import ohne die Prüfung auf core 3, ein `npm install` im Import: je rot.

**Seite Community-Themes (Schritt 6, 2026-11-24).**

- **Aufbau, vom Nutzer gewählt:** Der Reiter ist eine Liste wie der Marktplatz, kein Formular mehr. Oben
  „Im Projekt“ das Theme des Projekts (aus dem Katalog, Obsidians eingebautes oder eines aus anderer Quelle),
  darunter „Obsidian (eingebaut)“ und Obsidians Liste nach Namen sortiert (die Datei hält die Reihenfolge, in
  der Themes dazukamen), je Zeile Bild, Name, Autor, Modi. Ein anderes Theme zeigt im Inspektor Bild, Repo,
  Modi und **Verwenden**; das Theme des Projekts zeigt dort, ob core es lädt („Geladen, Version 0.4.52“ oder
  cores Satz mit den drei Vorschlägen), die Quelle (Katalog, GitHub-Repo, Adresse, Datei im Projekt),
  `version`, den Modus (bei einem Theme mit einem Modus fest, mit Satz), `snippets`, Style Settings, Presets
  und, wenn `ThemeLegacy` etwas findet, „Aufräumen“. Wechselt das Theme des Projekts, wandert die Auswahl mit,
  damit der Inspektor bei den Einstellungen bleibt. Ohne core 3 steht im Reiter nur der Weg zu Updates.
- **`ThemeSource`** liest einen `theme:`-Wert in cores Reihenfolge (`resolveTheme` 3.1.1: eingebaut, Pfad,
  Adresse, `owner/repo`, Name) und schreibt so, dass core ihn wie gemeint liest: eine Adresse auf `.css` mit
  `?quartzhub` (sonst ein Pfad), einen Pfad im Projekt mit `./`. `version` nur für Katalog und Repo, wie core
  es nur in `fetchCommunityTheme` liest. Ein neues Theme nimmt `version` und `variation` des alten nicht mit;
  Style Settings und Snippets bleiben.
- **Vorschaubilder** (`ThemeScreenshots`): gemessen an 250 der 1064 Themes (Kopf-Anfragen, 2026-11-24): Median
  0,13 MB, das größte 44,9 MB, dann 3,6 MB; 981 PNG, 72 JPEG, 6 WebP, ein GIF, ein SVG. Geladen erst beim
  Erscheinen der Zeile, auf 800 px verkleinert und als JPEG im Profil (`theme-docs/screenshots/`) eine Woche
  gehalten; Obergrenzen 64 MB und 16 384 px je Seite aus dem Kopf der Datei. Ohne Netz antwortet die Kopie.
- **Aufräumen mit echtem npm** an einer Kopie des Demo-Projekts: Snapshot „Altes Theme-Zubehör entfernt“,
  `@quartz-themes/minimal` aus `package.json` und `node_modules`, der Kasten verschwindet.
- **Ein übersprungenes Theme meldet Vorschau & Build** (`ThemeBuildLog`): Quartz 5.2.2 mit `theme: Minmal`
  schreibt „✗ @quartz-themes/core@3.1.1 was skipped: it failed to initialise: theme "Minmal" is not in …“ und
  endet mit Exit 0. Gelesen wird der neueste Lauf einer Konsole (ab Quartz' Kopfzeile), aus den Stücken, wie
  der Prozess sie schrieb (eine Zeile kann zwischen zwei Stücken liegen; die erste Fassung las Stücke als
  Zeilen und fand in der App nichts). Der Hinweis nennt cores Satz und führt zu Community-Themes.
- **Gemessen und behoben:** Mit einem Namen, den core nicht kennt, hing der Reiter rund zehn Sekunden
  (`sample` der App: der Hauptthread in `ThemeCatalog.find`). Die Liste fragte je Zeile nach dem Theme des
  Projekts, und für einen unbekannten Namen vergleicht `find` jeden Slug: 1064 × 1064 Regex-Läufe. Jetzt
  einmal je Aufbau.
- **Weg:** `ThemeMarketplace` (npm-Suche, Sterne, `theme.json`, `npm install`) und die `theme.json`-Leser in
  `PluginSchemaReader`. Abweichung von QuartzControl: Das Golden-Replay der Themes überspringt die Schritte
  des Marktplatzes; Presets und Style Settings vergleicht es weiter mit QuartzControls Ausgabe. Presets
  wenden ihre Optionen ohne Installation an und lassen `calloutStyle`, `fonts`, `aspects`, `include` weg.

**Abweichung von QuartzControl, Texte und Gleichstand (Schritt 7, 2026-11-24).**

- **Was anders ist als in QuartzControl 1.3:** Dort war ein Community-Theme ein npm-Paket
  `@quartz-themes/<id>` neben core 2; der Katalog kam aus `npm search`, die Details (Varianten, Farben,
  Schriften) aus dessen `theme.json`, „Installieren & aktivieren“ rief `npm install`, die Beschreibungen der
  Style Settings lagen als Doku-Cache im Profil. Mit core 3 lädt Quartz jedes Theme aus Obsidians Liste
  selbst: Der Katalog ist diese Liste, **Verwenden** schreibt nur `theme:`, das Schema liest core aus dem
  `theme.css` des Builds, Presets wenden ihre Optionen ohne Installation an. Dazu kommt, was es in
  QuartzControl nicht gab: Quellen außerhalb der Liste, `version`, `snippets`, „Aufräumen“, die Meldung in
  Vorschau & Build. Die Dateien bleiben in QuartzControls Form (`theme-presets.json`, der Eintrag in der
  Config); was core 3 übergeht, räumt `ThemeLegacy` ab.
- **Gleichstand:** Von den 13 Zeilen der Community-Themes stehen sechs jetzt auf `anders` (Katalog,
  Details, Katalog nicht ladbar, Installieren, Doku neu laden, Preset anwenden). Die übrigen sieben sind an
  der neuen Seite nachgemessen (Kopie des Demo-Projekts, Quartz 5.2.2, core 3.1.1, Catppuccin): Deaktivieren
  und Wieder aktivieren ändern nach ⌘S nur `enabled`; die Suche „italic“ lässt eine Option; „Zurücksetzen“
  nimmt genau einen Schlüssel aus `styleSettings`; Atom (kein `@settings`) zeigt „Das Theme Atom bietet keine
  eigenen Farbeinstellungen an.“; „Als Preset speichern“ schreibt den Eintrag mit `baseThemeId: Catppuccin`;
  Löschen fragt und nimmt nur den einen Eintrag. Bei den Kanälen sind fünf `themeMarketplace:*` jetzt
  `anders`.
- **Texte:** 27 Schlüssel der alten Seite sind aus dem Katalog (`strings.mjs remove`, neu; welche, sagt
  `qh-check i18n --unused`: die, die vor Schritt 1 ein Aufruf nannte und jetzt keiner). Die Zeile zu den
  dreiteiligen Farben im Kasten „Aufräumen“ sagt „einer älteren Fassung“ statt „QuartzControls“, wie seit
  „QuartzControl verschwindet“ jeder Hinweis auf ein altes Format.

## Quartz 5.3 (2026-11-28)

Quartz 5.3.0 und 5.3.1 erschienen am 2026-11-27 (Tags `v5.3.0` 92fa358, `v5.3.1` 5a740b3; seit 5.3
leichte Tags, die das Kern-Update schon kannte: ohne `^{}`-Zeile gilt die Zeile des Tags selbst). Damit
kam Quartz in vier Wochen fünfmal heraus (5.1.0, 5.2.0–5.2.2, 5.3.0–5.3.1). Entscheidung des Nutzers vom
selben Tag: nicht mehr jedes Release nachziehen, sondern lesen, was das Projekt über sich sagt, den Export
gegen neues Markup unempfindlich machen und auf der Seite Updates sagen, was nicht geprüft ist (Plan „Quartz-Updates ohne
ständiges Nachziehen“).

**Gemessen** an einer Wegwerf-Kopie von gui-test, von 5.2.2 auf 5.3.1 gemergt wie das Kern-Update
(`package.json` und `package-lock.json` von Quartz, eigene Pakete wieder eingetragen, `npm install`):
Build Exit 0 (480 → 586 Dateien, 18 `component-*.css` → eine, `index-*.css` bleibt, also bleibt
`SiteFonts`); `plugin doctor` meldet mehrere layout-box- und navigations-Einträge als „configured twice“,
das tat schon 5.2.2. Was 5.3 an QuartzHub brach:

- **Kaputte Links:** `links.disableBrokenWikilinks` ist jetzt standardmäßig an; Konfiguration zeigte ohne
  Eintrag „aus“ (`BuiltinProcessing.defaults`).
- **Layout-Bedingungen:** neu `is-index`, `is-folder-index` und `not-<jede>`; QuartzHub bot vier feste an.
- **Export:** rehype-obsidian setzt Obsidians Faltpfeile (`span.heading-collapse-indicator` mit SVG) vor
  jede Überschrift. Die Website blendet sie per `base.scss` aus, das ePub (eigenes Stylesheet) zeigte sie:
  14 auf den zehn Seiten des Buchs von gui-test, in Chrome gerendert gesehen.
- **Neu, ohne Feld in QuartzHub:** `slugs.stripDiacritics`.

**Aus dem Projekt lesen.** Der Helfer `quartz-facts` liest mit TypeScripts Parser `BUILTINS` aus
`quartz/plugins/builtins/index.ts` (je Eintrag `configKey`, `order`, `absorbs`, die Standardwerte, durch
den Import bis zum Objekt-Literal verfolgt) und `builtinConditions` aus `loader/conditions.ts`, dazu, ob
`getCondition` `not-` abschneidet. Nichts wird ausgeführt. `QuartzFacts` fragt einmal je Stand dieser
Dateien (Name, Größe, Änderungszeit) und fällt für eine fehlende Datei, einen Wert, der kein Literal ist,
oder einen Helfer, der nicht antwortet, auf QuartzHubs Konstanten zurück; was nicht gelesen wurde, steht
in `problems`, `qh-check quartz-facts` endet dann mit 3. Gegenprobe an Quartz' eigenen Dateien
(`Fixtures/quartz-facts/`): auf 5.2.2 sagt Quartz genau die Konstanten, auf 5.3.1 die Änderungen. Der
Helfer kostet rund 10 MB in der App (er bündelt TypeScript wie `dts-schema` und `locale-edit`), im DMG
1,2 bis 1,7 MB (xz, gzip).

- **Konfiguration** nimmt Standardwerte, Reihenfolge und die Werte eines übernommenen Plugin-Eintrags aus
  `QuartzFacts`: An einer 5.3.1-Kopie stand „Links auf fehlende Notizen markieren“ ohne Eintrag auf an.
  `FormUsages` und `FontDelivery` behalten vorerst die Konstanten (Entwürfe und Schriften änderte 5.3 nicht).
- **Layout** bietet die Bedingungen des Projekts an und, wo Quartz `not-` kennt, den Schalter
  „Umkehren“ statt einer doppelt so langen Liste; `not-index` bleibt eine eigene Bedingung. Eine umgekehrte
  heißt in Übersicht, Bühne und für VoiceOver „Umgekehrt: …“. Grenze: Ein von Hand geschriebenes
  `not-has-tags` auf einem Quartz vor 5.3 heißt dort auch so, obwohl Quartz es nicht kennt.
- **Weitere Einstellungen** unter Konfiguration ▸ Website: was Quartz' eigenes Schema
  (`quartz/plugins/quartz-plugins.schema.json`) unter `configuration` beschreibt und keine Sektion darüber
  bearbeitet, mit der Options-Form der Plugins und Quartz' englischen Beschreibungen
  (`QuartzConfigSchema`). Auf 5.3.1 ist das `slugs.stripDiacritics`; Speichern schrieb genau diesen Schlüssel.
  Auf 5.2.2 erscheint die Sektion nicht. Was neue Unteroptionen der eingebauten Verarbeitung angeht
  (`links.*` usw.), hilft das noch nicht: die Sektionen dort sind von Hand gebaut.

**Export: was die Website ausblendet, bleibt draußen.** Ein eigener Schritt vor `extractArticle`
(`markHiddenBySite`, `Helpers/src/export/hiddenBySite.ts`) setzt `hidden` an jedes Element des Artikels mit
berechnetem `display: none`, nie in einem SVG (Mermaids `<style>` ist `display: none` und zeichnet das
Diagramm); `extractArticle` entfernt `[hidden]` schon, die Abschrift aus QuartzControl bleibt wortgleich
(`PageScriptsTests`). Vorher gemessen in Chrome bei 658 px auf jeder Seite von gui-test (5.2.2, 5.3.1) und
Example (5.2.0): Außer den Faltpfeilen trugen nur Dinge Text, die `extractArticle` ohnehin entfernt
(inaktive Bases-Ansichten, Sprachhinweis, Formulare, Skripte); eingeklappte Callouts sind nicht
`display: none`. Danach: Example (137 Seiten, 15 Diagramme, 10 Formeln) und gui-test 5.2.2 ergeben
byte-gleiche ePubs und Bilder wie vorher, auf 5.3.1 sind die Faltpfeile weg bei gleichem Text;
`export-pages-golden.mjs` macht denselben Schritt in Chrome, WebKit gleich Chrome auf beiden Builds.

**Hinweis statt Sperre.** `CoreUpdate.testedQuartz` nennt das neueste Release, an dem QuartzHub gemessen
ist. Ist das neueste Release neuer, sagt die Seite Updates „noch nicht mit QuartzHub geprüft“,
die Frage vor dem Update nennt es zuerst, das Update bleibt möglich. Heben steht in `docs/release.md`.
Gehoben von 5.2.2 auf 5.3.1 am 2026-11-28: Kern-Update des Handbuch-Demos über die Seite Updates (Merge
ohne Konflikt, Build danach sauber, Quartz' Prüfung meldet nur `hard-line-breaks` als veraltet und die
gewollten Doppeleinträge), `qh-check quartz-facts` dort ohne Befund (Exit 0), `export-book` und
`export-pages` an der 5.3.1-Kopie von gui-test wie oben, Rauchtest grün.

**Offen aus 5.3:** `extends` (experimentell; eine Config damit enthält nur die Abweichungen, QuartzHub
sähe unvollständige Plugin-Listen), `before:`/`after:` an Plugin-Einträgen (ein Widerspruch zu `order`
stoppt den Build; Umsortieren in QuartzHub kann ihn erzeugen), der neue Kopf einer Transklusion
(`div.markdown-embed-title` statt `h1`, im ePub ohne eigene Form). Die Sprache fällt seit 5.3.1 zurück,
statt den Build abstürzen zu lassen: nichts zu tun.

## Updates bis zur geprüften Fassung (2026-12-01)

Anlass: Quartz 5.4.0 bis 5.4.2 in zwei Tagen, drei Stellen in QuartzHub dadurch falsch (Analyse in
`docs/plan-weniger-nachziehen.md`). Entscheidung des Nutzers: Kern-Updates und neue Projekte gehen nur bis
`CoreUpdate.testedQuartz`, auch keine Patches darüber; damit endet „Hinweis statt Sperre“ vom 2026-11-28.

- `CoreUpdate.choose` nimmt das neueste Release der Hauptversion bis zur Grenze; `ceiling` gilt nur in der
  Hauptversion von `testedQuartz`, eine nie geprüfte Hauptversion hat keine. `ProjectCreator` startet bei
  `newestTested`.
- Der Status nennt `untestedRelease` (neuer als die Grenze und neuer als das Projekt) und `aboveTested` (das
  Projekt selbst ist neuer). Updates zeigt beides als Hinweis und „Trotzdem auf … aktualisieren“ mit eigener Frage
  (`run(project:beyondTested:)`); die Übersicht nennt ein Projekt über der Grenze in einer Zeile, ein ungeprüftes
  Release dagegen nicht (es ist kein Update).
- Gemessen: Kerntest `theUpdateStopsAtTheCheckedReleaseUnlessAskedBeyond` (Grenze 5.0.0, Upstream mit 5.1.0: Lauf
  bleibt, Lauf mit `beyondTested` geht auf 5.1.0, danach `aboveTested`), `TestedQuartzTests` mit Gegenprobe. In der
  App an einer Kopie von gui-test (5.3.1, Quartz' neuestes 5.4.2): „Aktuell“, Hinweis auf 5.4.2, „Update
  durchführen“ aus, „Trotzdem auf 5.4.2 aktualisieren“ mit Frage, abgebrochen; die Zeile hieß zuerst noch
  „Neuestes Release: 5.3.1“ und sagt jetzt „Neuestes geprüftes Release“.

## Quartz 5.4 (2026-12-01)

Quartz 5.4.0 (2026-11-30), 5.4.1 und 5.4.2 (2026-12-01) gegen QuartzHub gelesen, zuerst mit `testedQuartz` 5.3.1
(Updates boten sie nur mit „Trotzdem auf …“ an, siehe oben). Was QuartzHub betraf, ist im Plan „Weniger nachziehen“
als A1 umgesetzt: QuartzHub fragt Quartz' eigene Funktionen (Helfer `quartz-call`, decisions/quartz-fragen.md, mit
den Messungen je Schritt).

- **npm-Plugins außerhalb von `package.json`** (5.4.0) liegen in `.quartz/plugins/@scope/name` und stehen mit
  `version` und Paketadresse, ohne `commit`, in `quartz.lock.json`. Optionen, Seitentyp-Frames, Plugin-Variablen und
  Fähigkeiten fanden sie nicht; Updates zeigte sie als „unbekannt“. Jetzt aus `resolvePluginDir`, `isNpmLockEntry`,
  `latestNpmVersionAsync`. Noch nach der alten Regel (A2): `TemplatePackage`, `StyleFiles.references`,
  `ProjectDependencies`.
- **Schriften** (5.4.2): Das eingebaute Fonts lädt allein, sein ungesetztes `fontOrigin` folgt `theme`
  (`fontOriginOf`, Abschrift `FontDelivery.builtinOrigin`, geprüft von `qh-check quartz-facts`).
- **Ohne Folgen für QuartzHub:** `extends` stabil (bleibt offen, Plan A3); Lockfile neben der Config (QuartzHubs
  Projekte haben die Config in Quartz' Ordner, `QUARTZ_CONFIG_PATH` erben die Kindprozesse nicht); Links wie in
  Obsidian (Pfade vor Permalinks und Aliassen; der Export nimmt die gebauten Seiten); Schema für `null` mit `extends`
  und `configuration.fonts` („Weitere Einstellungen“ unverändert); `--baseDir` unter `--serve`; og-image 1.2.0;
  Popover mit quartz-themes.

**Gemessen** an einer Wegwerf-Kopie von gui-test, über die Seite Updates mit „Trotzdem auf 5.4.2 aktualisieren“
von 5.3.1 gehoben (Merge „Merge Quartz 5.4.2 (via QuartzHub)“, Konflikte in `package.json` und `package-lock.json`
löste das Kern-Update wie vorgesehen, die eigenen Änderungen der Kopie kamen aus dem Stash zurück, `npm install`):
`npx quartz build` Exit 0, 586 Dateien wie unter 5.3.1, keine Google-Fonts-Adresse (`theme` und `fonts` lokal);
`qh-check quartz-facts` Exit 0, `fontOriginOf` in 36 Fällen wie die Abschrift; `qh-check option-schema` gleich
wie gui-test auf 5.3.1 (58 Plugins, 329 Optionen, 0 unsichtbar); `qh-check export-book --pdf` gegen den Export des
5.3.1-Builds: `content.json` bis auf `refused` gleich (der alte Build war unter dem Dev-Server entstanden, sein
WebSocket wurde gesperrt), `book.html` byteweise gleich, PDF 17 Seiten.

`plugin doctor` meldet nach dem Update neu `@quartz-community/hard-line-breaks` als veraltet (ObsidianFlavoredMarkdown
2.0 bricht Zeilen selbst um); die doppelten layout-box- und navigations-Einträge meldete schon 5.2.2. Aufgefallen
beim Ansehen: Über der geprüften Fassung nannte die Seite Updates den Commit der geprüften als den installierten
(„Quartz 5.4.2 (5a740b3)“), behoben in `updates.core.versionsAbove`.

Danach `CoreUpdate.testedQuartz` auf 5.4.2.

## ePub: `src` und `alt` an Quartz' Bild-Hülle (2026-12-02)

Beim Export des Handbuchs (QuartzHub-Web, Quartz 5.3.1) meldete epubcheck 5.4.0 in beiden Büchern zwei Fehler (RSC-005):
Quartz legt um ein eingebettetes Bild jetzt Obsidians `<span class="internal-embed media-embed image-embed is-loaded"
src="…" alt="…">` um das `<img>`, und die Seitenskripte (QuartzControls, wortgleich) übernehmen die Hülle samt Attributen.
Am 2026-11-28 stand dort nur das `<img>` (ePub auf `gh-pages` 3677132). `BookContentPrep.schemaAttributes` nimmt `src` und
`alt` an jedem Element heraus, das sie im Schema nicht hat; die Abschrift bleibt unverändert. Kerntest
`srcAndAltOnlyWhereTheSchemaHasThem` (Gegenprobe ohne Bereinigung: rot). Neu exportiert: epubcheck 0 Fehler, 0 Warnungen in
beiden Büchern.

## Ausgabeordner nach einem Build des Vorschau-Servers (2026-12-03)

Vom Nutzer gemeldet: „In diesem Ordner liegen 173 Dateien, die nicht nach einem Build aussehen“ blieb auf Vorschau & Build stehen,
nachdem die Vorschau gebaut hatte, bis man die Seite wechselte. Die Seite las den Ordner nur nach einem einmaligen Build neu
(`activity.kind == .build`), nicht nach denen des Servers; „Zuletzt gebaut“ und die Dateizahl waren ebenso alt, auf der Übersicht auch.
Jetzt liest sie ihn, sobald im Projekt nichts mehr baut, und der Hinweis schweigt, solange gebaut wird (ein halber Build hat noch
keine `index.html`). Gemessen an einer Kopie des Example-Projekts mit 173 fremden Dateien in `public/`: 1.3.1 zeigte sie noch 18 s nach dem
Ende des Builds (734 Dateien), jetzt sind sie mit dem Start weg, auch wenn man die Seite mitten im Build öffnet.

## Git-Sync hält die Vorschau an (2026-12-03)

`quartz sync` kopiert `content/` in den Cache, löscht es und legt es nach dem Pull zurück (`stashContentFolder`, `popContentFolder`), auch
ohne Commit. Ein laufender Vorschau-Server hält das für gelöschte und neue Notizen. In gui-test (Quartz 5.4.2) baute er danach 36 von 127
Notizen neu, `public/index.html` fehlte, und `/` antwortete mit 404 bis zum nächsten Start. Das hängt am Zeitpunkt: In einer Kopie mit
lokalem `origin` baute er mit 1.3.1 ebenfalls mitten hinein, erwischte aber alle 127.

`BuildService.pausingServer` hält den Server vor dem Sync an und startet ihn danach mit seinen Optionen wieder; bis dahin ist er ein
wartender Start, den „Stoppen“ absagt, und ein Start, den jemand währenddessen verlangt, wartet ebenso. Die Ausgabe von Git-Sync sagt es in
ihrer ersten Zeile. Gemessen an derselben Kopie: kein Server während des Syncs, danach derselbe Port, 146 Seiten, `/` 200. Kerntests
`aSyncPausesTheServerAndStartsItAgain`, `aStartDuringASyncWaitsForIt`. Nicht abgedeckt: ein einmaliger Build neben dem Sync und ein Server,
den QuartzHub nicht gestartet hat.

## Quartz 5.5 (2026-12-06)

Quartz 5.5.0 (2026-12-05, 24 Commits nach 5.4.2) gegen QuartzHub gelesen, mit `testedQuartz` 5.4.2 (Updates bot es nur mit
„Trotzdem auf …“ an).

- **`quartz sync` lässt `content/` stehen** (fdc0d08): Beiseite gelegt wird der Ordner nur noch, wenn er ein Link ist (ein
  Vault); ein echter Ordner bleibt, und `git pull --autostash` behält ungespeicherte Änderungen. Der Grund für die Pause der
  Vorschau (oben, „Git-Sync hält die Vorschau an“) entfällt damit für echte Ordner. `Sync.movesContent` fragt das Projekt:
  ein Link, oder ein `handlers.js` ohne `await isSymlink(contentFolder)` (`QuartzFeatures.syncKeepsContent`), heißt
  weiter pausieren; sonst läuft der Server durch und baut, was der Pull ändert, wie jede andere Änderung.
- **Neues Plugin short-permalinks** in der Standard-Config und allen Vorlagen von `quartz create` (`optIn: true`, Layout
  `beforeBody`, Priorität 25): nur Notizen mit `shortlink: true` bekommen eine kurze Adresse. Bestehende Projekte bekommen
  es mit dem Kern-Update nicht (die Config gehört dem Projekt). Beschreibung unter Plugins neu (`pluginDescriptions.short-permalinks`).
  Sein `optionSchema` führt die alten Namen `hashLength` und `frontmatterKey` neben `idLength` und `property` und dazu
  `showUrl`, das die `.d.ts` nicht kennen; die Options-Form zeigt alle sieben. Das ist das Schema des Plugins, nicht QuartzHubs.
- **Eingeklappte Callouts** (abe1887): Ränder aus `custom.scss` hielten sie offen; Quartz' eigene Regel setzt sie jetzt mit
  `!important` in seiner Schicht. QuartzHub Basis lässt das Einklappen bei Quartz.
- **obsidian-flavored-markdown 2.5.5** bindet SVG-Dateien als `<img>` ein statt als `<object>`; damit fällt dessen Stylesheet
  weg (gui-test: eine Datei weniger). Der Export behandelt `<object>` nicht eigens.
- **Ohne Folgen für QuartzHub:** RSS sortiert Seiten ohne eigenes Datum nach hinten (`rssLimit` liest `QuartzFacts`); die
  Meldung über Links ohne Seite nennt Index-Seiten nicht mehr (QuartzHub wertet sie nicht aus); `@quartz-themes/core` 3.3.0
  (Bildgrößen mit Theme, Themes aus Obsidians Archiv); Plugin-Updates mit neuen Optionen, die das Options-Schema von selbst zeigt.

**Gemessen** an einer Wegwerf-Kopie von gui-test (ohne Ziele und `origin`, Frames und quartz-forms auf Kopien), über die Seite
Updates mit „Trotzdem auf 5.5.0 aktualisieren“ von 5.4.2 gehoben (Merge „Merge Quartz 5.5.0 (via QuartzHub)“, Konflikte in
`package.json` und `package-lock.json` wie vorgesehen gelöst, `npm install`): `npx quartz build` Exit 0, 585 Dateien statt
586 (das `<object>`-Stylesheet), dieselben 146 Seiten; `qh-check quartz-facts` Exit 0, ohne Unterschied zu 5.4.2;
`qh-check option-schema` 58 Plugins, 333 statt 329 Optionen, 0 unsichtbar (og-image `imageFormat`, comments `optIn` und
`property`, note-properties `maxValueHeight`); `qh-check export-book --offline --pdf` gegen den Export des 5.4.2-Builds:
`book.html` byteweise gleich, PDF 17 Seiten. `plugin doctor` meldet dasselbe wie unter 5.4.2.

Git-Sync an derselben Kopie mit einem lokalen bare-Repo als `origin` und einer Notiz, die ein zweiter Klon dorthin gepusht hatte,
bei laufender Vorschau: „Pull“ ohne Pause, derselbe Serverprozess, `/` durchgehend 200, die neue Notiz nach rund 2 s unter
ihrer Adresse, danach 147 Seiten (146 und die neue). Die Notiz blieb im Ordner (vor 5.5 löschte der zweite Rechner sie wieder).
Der Weg mit Pause (Link oder älteres Quartz) ist der vom 2026-12-03; die Entscheidung dazwischen prüft
`SyncTests.whetherTheSyncTakesTheNotesAway` mit den Zeilen aus 5.4.2 und 5.5.0. Nicht an der App gemessen: ein Sync mit Vault-Link.

short-permalinks in der Kopie eingetragen wie in Quartz' Standard-Config: Plugins ▸ Installiert unter „Vor dem Inhalt“, Priorität 25,
die Optionen im Inspektor.

Danach `CoreUpdate.testedQuartz` auf 5.5.0.

## Quartz 5.6: Code-Farben mit Opal (2026-12-19)

Quartz 5.6.0 ist noch nicht erschienen (Release-PR #2768 offen); gelesen auf dem Branch `v5`. `syntax-highlighting` 2.0 färbt
Code mit Opal statt mit Shiki: Prisms Tokens (`<span class="token keyword">`), gefärbt über Obsidians `--code-*`, deren
Standardwerte das Plugin in `@layer quartz-base` auf `:where(:root)` setzt. `theme` und `keepBackground` gelten nur noch mit
`engine: shiki`; eine Config, die nur `theme: github-light/github-dark` nennt, bekommt Opal. qc-basics Korrekturen
(`pre span[style*="--shiki-light:#…"]`) treffen dann nichts mehr.

**Wann es ankommt:** mit dem Kern-Update, nicht mit einem Plugin-Update. Das Plugin steht in der `package.json` des Kerns
(5.5.0 `^1.0.5`, `v5` `^2.1.0`) und nicht im Lockfile; `npx quartz plugin install --latest syntax-highlighting` antwortet unter
5.4.2 „syntax-highlighting is not installed“, `--latest --dry-run` führt es nicht auf.

**Gemessen** an einer Wegwerf-Kopie von gui-test (Quartz 5.4.2, Frames und quartz-forms auf Kopien), `syntax-highlighting` 2.1.2
mit npm hineingelegt, in Chrome, 30 Seiten mit 165 Codeblöcken (Messgeschirr in [`code-farben-harness/`](code-farben-harness/)).
Textstücke im Code unter 4,5:1:

| Bau | hell | dunkel |
|---|---|---|
| 1.0.5 (Shiki), wie heute | 0 von 6463 | 0 von 6463 |
| 2.1.2 (Opal), Config unverändert | 2302 von 7684 | 337 von 7684 |
| 2.1.2, dazu die zehn `--code-*` aus QuartzHub Basis auf `:root` | 0 | 0 |
| 2.1.2 mit `engine: shiki` | 0 von 6463 | 0 von 6463 |

Hell am schlechtesten: function `#e0ac00` 1,83, property `#00bfbc` 2,01, string `#08b94e` 2,28, dann operator und tag 3,68,
keyword 3,88, value 4,34, alle auf `#f0f0ee`. Dunkel nur operator und tag, `#fb464c` auf `#2e2e2e`, 3,93.

Die Testnotiz mit zwölf Sprachen zeigte dazu, was schon mit Shiki darunter liegt und hier nicht behandelt ist: das Schlüsselwort
in einer hervorgehobenen Zeile (hell 4,05, dunkel 4,04) und farbiger Inline-Code (`{:js}`, hell 3,37).

**Grenzen:** gemessen auf dem Kern 5.4.2; zwischen 5.4.2 und `v5` ändern sich in `quartz/styles` nur eingeklappte Callouts und
die Breakpoints. Ein Projekt mit QuartzHub Basis als Theme ist nicht am Bau gemessen, ebenso wenig der Export mit Opal.

**Entscheidung des Nutzers (2026-12-19):** QuartzHub ergänzt die zehn Farben auf Knopfdruck, nicht ungefragt beim Update.
`engine: shiki` einzutragen wäre kleiner, der Code folgte dann aber keinem Obsidian-Theme.

**Umgesetzt** (`CodeBlockColors` im Kern, `CodeColorsNotice` auf Updates und unter Stile ▸ Variablen): angeboten nur, wenn das
installierte Plugin Opal als Standard nennt (`quartz.defaultOptions.engine` in seiner `package.json`, nicht die Version), die
Config nicht `engine: shiki` sagt, kein Theme aktiv ist, eine Shiki-Korrektur im Projekt steht und keine der zehn Variablen
gesetzt ist. Der Knopf nimmt einen Snapshot und schreibt die Werte aus `theme-basis/basis.css` in den Block `css-vars`; die
Shiki-Korrektur bleibt, sie gilt wieder mit `engine: shiki`. „Auf eigenes Theme umstellen“ nimmt die Farben mit. Ist das Paket
nicht lesbar, gibt es kein Angebot, und die App sagt auch nicht, dass alles gut sei.

An der App gemessen (dieselbe Kopie): Hinweis auf beiden Seiten, hell und dunkel, Deutsch und Englisch; nach dem Knopf zehn
Farben in beiden Modi unter Stile ▸ Variablen, `custom.scss` unverändert, ein Snapshot „Code-Farben“; der Bau danach
0 von 7684 in beiden Modi.

**Offen bis 5.6.0:** dasselbe nach einem echten Kern-Update auf 5.6.0, Example (QuartzHub Basis) am Bau, Codeblöcke im PDF und
ePub, das Handbuch (Updates), dann `testedQuartz`.

Nachgetragen am 2026-12-21: Die Messung oben lief mit `syntax-highlighting` 2.1.2. Seit 2.2.0 (Opal 1.1.0, auf `v5` in `81521d36`)
färbt Opal mit `tokens: "rich"` als Standard in JS, TS, Python, Swift und weiteren Sprachen auch Typen, Property-Keys, Parameter
und Aufrufe, mit denselben `--code-*`-Variablen. Beim Kern-Update auf 5.6.0 deshalb mit dem Messgeschirr in `code-farben-harness/`
erneut zählen, mit dem Plugin, das 5.6.0 mitbringt, und vor allem `--code-function` und `--code-property` von QuartzHub Basis
ansehen. Ist dann PR #2818 in Quartz (Codeblöcke lesen `--code-background`, `--code-radius`, `--code-size`), an Example prüfen,
ob Basis' `--code-size: 0.9em` und `--code-background` die Codeblöcke sichtbar ändern.

Nachgetragen am 2026-12-22: **Opal ist auf `v5` wieder weg.** `syntax-highlighting` 3.0.0 (`70e40ea`, PR #2821) färbt mit Fire Opal:
Shikis Grammatiken und Theme-Farben (Standard github-light/github-dark), `--code-*` nur, wo sie gesetzt sind
(`var(--code-<art>, var(--shiki-light))`). `engine` und `tokens` sind entfernt, eine Config damit baut mit Warnung. PR #2818 ist
gemergt (`4f2e222`). Folgen, im Quelltext des Pakets gelesen, **nicht am Bau gemessen**:

- `CodeBlockColors.usesOpal` fragt nach `quartz.defaultOptions.engine`. Das gibt es in 3.0 nicht, der Hinweis erscheint also nie.
- Fire Opal schreibt Farben klein (`--shiki-light:#d73a49`), Shiki groß. Die Korrekturen `pre span[style*="--shiki-light:#D73A49"]`
  treffen deshalb nichts; ohne Theme wären die fünf korrigierten Farben wieder unter 4,5:1 (2,74 bis 4,19).
- Mit QuartzHub Basis als Theme sollte nichts fehlen, es setzt die `--code-*` selbst.

**Vorgesehen, mit dem Kern-Update auf 5.6.0:** die Selektoren der Vorlage unabhängig von der Schreibweise (`[style*="…" i]`, passt
für Shiki und Fire Opal), für bestehende Projekte den Knopf an der alten Korrektur im Stylesheet statt an `engine` erkennen lassen,
dann mit `code-farben-harness/` zählen: ohne Theme, nach dem Knopf und Example mit Basis. Der Nachtrag vom 2026-12-21 zu
`tokens: "rich"` ist damit überholt, die Prüfung von `--code-size` und `--code-background` bleibt. **Bis dahin kein Release mit dem
jetzigen Knopf** (`8936237` steckt in keinem).

## Quartz 5.6.0 (2026-12-22): gemessen, nicht freigegeben

Quartz 5.6.0 (2026-12-22, `c133b795`) an Wegwerf-Kopien von gui-test (ohne eigenes Theme) und Example (QuartzHub Basis), beide von
5.4.2 über die Seite Updates mit „Trotzdem auf 5.6.0 aktualisieren“ gehoben. **`testedQuartz` bleibt 5.5.0:** Unter macOS stürzt die
Vorschau ab.

**Die Vorschau.** `quartz build --serve` endet kurz nach „Started a Quartz server“ mit `EMFILE: too many open files, watch`.
`handlers.js` überwacht `**/*.ts` samt `node_modules`, und 5.6.0 bringt als Entwicklungs-Abhängigkeit `@capsizecss/metrics` 4.5.0 mit
(133 MB, 10.008 `.ts`-Dateien): 11.994 überwachte Dateien statt 2.008. Gemessen mit Node 24.22.2 auf macOS 27:

| Projekt | Starts | Ergebnis |
|---|---|---|
| gui-test, 5.4.2 | 2 | läuft, Änderung nach 0,4 s auf der Seite |
| gui-test, 5.6.0 | 3 | EMFILE |
| Example, 5.6.0 | 1 | EMFILE |
| Quartz 5.6.0 ohne QuartzHub (Tag, Standard-Config, eine Notiz, `node_modules` der gui-test-Kopie) | 2 | EMFILE |
| gui-test, 5.6.0, `node_modules/@capsizecss` beiseitegelegt | 2 | läuft, 0,4 s |

`quartz build` ohne `--serve` ist nicht betroffen. Keine Umgehung in QuartzHub: Dateien aus `node_modules` zu nehmen, stellt das
nächste `npm install` zurück. Gewartet wird auf ein Quartz, das die Vorschau startet; dann zuerst diese Messung wiederholen.
Der Speicher der laufenden Vorschau steigt dabei (Summe der RSS, geteilter Speicher doppelt gezählt): 765 und 935 MB unter 5.4.2,
1654 und 1637 MB unter 5.6.0 ohne das Paket, weil auch kleine Websites jetzt mit bis zu 8 Threads lesen.

**Code-Farben.** Die Vorhersage vom selben Tag stimmt. Textstücke unter 4,5:1 (`code-farben-harness/`):

| Bau | hell | dunkel |
|---|---|---|
| gui-test, 5.4.2 | 0 von 6463 | 0 von 6463 |
| gui-test, 5.6.0 | 970 von 7775 | 96 von 7775 |
| … dazu die zehn `--code-*` aus QuartzHub Basis | 35 | 0 |
| … dazu elf, mit `--code-normal` | 0 | 0 |
| … stattdessen die alte Korrektur mit `[style*="…" i]` | 0 | 0 |
| Example mit QuartzHub Basis, 5.4.2 | 38 von 3956 | 16 von 3956 |
| Example mit QuartzHub Basis, 5.6.0 | 16 von 4448 | 16 von 4448 |

Was bei Example bleibt, ist das Schlüsselwort in hervorgehobenen Zeilen (oben schon genannt). `--code-size` und `--code-background`
ändern an den Codeblöcken von Example nichts (Schrift, Fläche, Rahmen, Radius, Innenabstand und Höhe gleich).

**Entscheidung des Nutzers (2026-12-22):** Der Knopf repariert die alte Korrektur, statt Variablen zu ergänzen; das ersetzt die
Entscheidung vom 2026-12-19, die von Opal ausging. Die Farben von vor dem Update bleiben, auch selbst geänderte, und ein
Obsidian-Theme hat weiter Vorrang. **Umgesetzt** (`CodeBlockColors`, `CodeColorsNotice` auf Updates und jetzt unter Stile ▸ Eigenes
CSS): angeboten, wenn das installierte Plugin Fire Opal mitbringt (`dependencies` seiner `package.json`), die Config github-light
oder github-dark nutzt, kein Theme aktiv ist und ein geladenes Stylesheet eine solche Regel ohne `i` hat. Nach einem Snapshot ändern
sich nur die Selektoren. „Auf eigenes Theme umstellen“ erkennt eine so reparierte Datei weiter als die der Vorlage. QuartzHub Basis und
die Grundvorlage tragen die Selektoren schon mit `i`. An der App gemessen: Hinweis auf beiden Seiten bei gui-test, auf Updates keiner bei
Example, fünf geänderte Zeilen, ein Snapshot „Code-Farben“, der Bau danach 0 von 7775 in beiden Modi.

**Sonst unauffällig:** Merge ohne offenen Konflikt, Build beider Kopien Exit 0 mit denselben Seiten (147 und 348) und je einer Datei
mehr (`static/icons-….svg`); `qh-check quartz-facts` Exit 0, `option-schema` 58 Plugins, 334 Optionen, 0 unsichtbar; der Export von
gui-test ist bis auf die Farb-Spans gleich (PDF 20 Seiten); die Bereiche der eingebauten Frames (`PageFrame.slots`) sind die, die
QuartzHub kennt; ein neues Projekt ließ sich auf 5.6.0 anlegen (`realQuartzFromGitHub`). Warnungen von Plugins stehen im Log jetzt je
Thread einmal, bei gui-test also mehrfach.

**Quartz' Upgrade-Seite (5.5 auf 5.6) abgeglichen** mit Code, Grundvorlage und acht Projekten: keine weitere Änderung nötig. `right: []` steht
in den Projekten nicht unter `folder` oder `tag`, keines nutzt `engine`, `tokens` oder `extends`, und kein Stylesheet der Vorlage
greift in die Icons hinein. Die Frames zählen genau 1200 px als Tablet wie Quartz jetzt auch (gelesen, an der Grenze nicht gemessen).

**Offen bis zur Freigabe:** die Vorschau (oben), Rauchtest, Aufnahme der Seite Updates im Handbuch (7.1). Dazu die Grundvorlage auf
`order: 60` für `syntax-highlighting` (heute 20; laut Quartz rund 12 % weniger CPU bei viel Code), **erst mit der Freigabe** (Nutzer,
2026-12-22) und erst nach einer Messung: ein Projekt mit den eigenen Plugins (layout-box, navigations, multilanguage, forms) mit 20 und
mit 60 bauen und die Seiten vergleichen. Bestehende Projekte behalten ihre Reihenfolge.
