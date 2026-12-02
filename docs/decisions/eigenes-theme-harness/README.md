# Messgeschirr zu „Eigenes Theme“ (B3)

Gebaute Website gegen gebaute Website, in Chrome über QuartzControls `playwright-core` (`../QuartzControl/node_modules`
neben diesem Repo). Jedes Skript startet einen eigenen kleinen Server auf dem Ausgabeordner, `Runtime/node/bin/node` reicht.

- `metrics.mjs <build> <out.json> [shots]` — 20 Seiten der Example-Inhalte, hell und dunkel, 1400 × 1000: berechnete Stile
  von 44 Selektoren im Notizinhalt (36 Eigenschaften, Lage, Breite), dazu ganzseitige Aufnahmen.
- `diff.mjs <a.json> <b.json> [filter]` — je Selektor und Eigenschaft, in wie vielen Seiten/Modi zwei Messungen abweichen, mit Beispiel.
- `rules.mjs <build> <seite> <selektor> <eigenschaft>` — welche Regeln (mit Layer) eine Eigenschaft setzen, über CDP.
- `props.mjs <seite> <selektor> <eig,eig> <build>…` — ein Element in mehreren Bauten.
- `pxdiff.swift <dirA> <dirB>`, `sbs.swift <a> <b> <out> [höhe]`, `crop.swift <in> <out> <y> <h> [x] [w]` — Aufnahmen vergleichen
  (`swiftc -O -o … …`).
- `qc-basic-b3/` — `content.scss` und `callouts.scss` der Vorlage, auf die Website-Schicht gekürzt (was das Theme sagt, ist
  heraus); so gemessen, übernimmt sie B6 in die Vorlage.
