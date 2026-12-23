# LEO Doppler Lab — Static Educational Website (Group 4B)

## Contents

- `index.html` — full self-contained single-page educational website with embedded HTML, CSS, and JavaScript. No CDN, backend, MATLAB installation, or Python runtime is needed for viewing.
- `assets/metrics_60_cases.csv` — case-level experimental metrics aggregated from four provided Team 4A/4B evaluation packages. The same 60 rows are embedded in `index.html`, so the dashboard still works when opened locally without a web server.
- `docs/DATA_GENERATOR.md` — MATLAB generator explanation.
- `docs/ALGORITHM.md` — two-stage Python algorithm explanation.
- `docs/BASELINE_AGREEMENT_SUMMARY_VI.md` — explanatory baseline agreement summary.
- `docs/RELEASE_CHECKLIST.md` — repository release checklist.

## Open and publish

1. Open `index.html` in Chrome, Safari, Edge or Firefox — it works offline.
2. For a GitHub repository, **copy `index.html` into the repository root**, preserving the `docs/` and `assets/` paths. Merge `docs/` with any existing documentation carefully; the two technical files here are the current revised versions.
3. To use GitHub Pages, select the `main` branch and `/ (root)` as the Pages source in Repository Settings → Pages. Do not overwrite user-provided previous work without a backup.
4. Since this is a site-only deliverable, no Python or MATLAB scripts are packaged here. The source code should remain in the repository `src/` as previously committed.

## Source provenance and cautions

- 60 metrics rows: 15 per algorithm/dataset combination (4A×4A, 4A×4B, 4B×4A, 4B×4B). Dashboard values are recalculated from the supplied metric records. Private truth datasets are not included.
- Interactive physics widgets (Doppler frequency, simple I/Q chirp and straight-line 2D position explorer) are **educational models**, not the actual challenge generator/solver.
- No official position-error acceptance threshold is embedded; `success` is not an accuracy pass.
- Runtime measurements may not be fully comparable across groups because of hardware and measurement methods. Team 4B's cross/self submissions were externally timed Phase 1 + Phase 2.
- The actual MATLAB evaluator script discussed in the project evaluates the 4A-algorithm-on-4B-data directory and must be pointed to other data locations for other cases. The source `estimate_position.py` reports Phase 2-only elapsed time by itself.
- The proposed consistency explanation for Group 4B I/Q phase vs published Doppler truth is a *supported hypothesis/identified modeling mismatch*, not an experimentally isolated proof of causality for all position error.

Updated 23 December 2026. Public project showcase; do not add private `/truth/` case files or unreleased challenge parameters without authorization.
