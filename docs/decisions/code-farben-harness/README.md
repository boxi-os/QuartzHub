# Messgeschirr zu den Code-Farben ab Quartz 5.6

Gemessen am 2026-12-19, Ergebnisse in [`../phase-5-gleichstand.md`](../phase-5-gleichstand.md), „Quartz 5.6: Code-Farben mit Opal“
und, am 2026-12-22 mit Fire Opal, „Quartz 5.6.0“.

- `measure.mjs <name>=<build> …` — jede Seite mit Codeblock, hell und dunkel: Kontrast jedes Textstücks im Code (berechnete
  Farbe samt Deckkraft gegen den zusammengesetzten Hintergrund), gruppiert nach Token, Farben und Zeile; gezählt wird unter
  4,5:1. `MODE=light|dark` misst nur einen Modus, `SKIP=<seite>.html` lässt eine Seite aus, `OUT=<datei>` schreibt alles als
  JSON. `Runtime/node/bin/node` und Google Chrome reichen; fremde Hosts sind gesperrt, sonst wartet jede Seite auf das CDN.
  Eine Seite, die nicht antwortet, steht als `NOT MEASURED` da. Die Bauten nacheinander messen: Nebeneinander brachen
  Chrome-Instanzen weg. Bricht eine weg, startet das Skript sie neu.
- `testnotiz.md` — zwölf Sprachen, eine hervorgehobene Zeile, Inline-Code mit `{:js}`. Gehört in den Inhalt einer
  Wegwerf-Kopie; bei den Zahlen über die echten Notizen ausgelassen.
