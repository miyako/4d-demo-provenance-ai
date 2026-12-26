# GUI evidence (macOS, 4D 21.3 LTS, fresh data file)

Captured with `screencapture -l <window id>`; window ids from `Scripts/gui_window_ids.py`.

| File | What it shows |
|---|---|
| `01-syntax-error-dialog.png` | Before the fix: "APP_Start" stopped at line 8 with "この番号のメニューバーがありません" (no menu bar 1) on `SET MENU BAR(1)`. The headless tests never run APP_Start, so this was not caught by them. Fixed by removing the call. |
| `02-explorer-window.png` | The project Explorer window in design mode (opened by the launch). |
| `05-shell-overview.png` | After the fix: the Shell window at startup. Sidebar with seven pages; Overview shows 4 tiles (7 open orders, 6,070 kg allocated, 41730 kg free stock, 2 exceptions), the 12 seeded orders with status and kg, and the empty exchange/weather panel. |

What was NOT captured or checked: any page other than Overview, any button click, the guided walkthrough, the Refresh feeds action, PDF export from the UI, and light/dark appearance. macOS accessibility is not granted, so automated clicks are not possible.

## Full GUI pass attempt (started 12:23:57 UTC, stopped 12:29 UTC)

- macOS accessibility is still not granted. `System Events` reports `UI elements enabled = false`. No clicks were made, and no page was switched by clicks.
- Attempt to show each page without clicks: the app's landing-page preference. The preference file is read from `~/Library/Application Support/4D/Provenance/preferences.json` (not `~/Library/Preferences`). Even with `landingPage` set, the window that was captured stayed on Overview, and a later capture was blank. This was not resolved. The blank and misleading captures were deleted, and the test preference folder was removed.
- Not checked in this pass: Exchange, Suppliers, Seasons, Orders, Documents and Settings pages; the walkthrough and "Do it for me" in the running app; PDF export from the UI; light and dark appearance in the running app.

## Scripted GUI pass (test mode in the Shell; 12:23:57–12:43 UTC)

Method: the Shell runs a command list (`Scripts/gui_script.json`, written to `Evidence/gui/script.json` by `Scripts/gui_run.sh` and deleted afterwards). Each command calls the same function that a button or page click calls (`go`, `clicked`, `tour`, `runTourStep`, `selectOrderNumber`, `exportSelectedDocument`). `shot:<name>` pauses the app while `screencapture -l` captures the 1280-wide Provenance window. These are programmatic runs of the handlers, not mouse or keyboard input. They do not check hit-testing, keyboard focus, tab order, or whether a control is visually reachable.

Captured (light and dark for each page): `p1-overview`, `p2-exchange`, `p3-suppliers`, `p4-seasons`, `p5-orders`, `p6-documents`, `p7-settings` (`-light.png`, `-dark.png`).
Action states (light unless noted): `action-exchange-search`, `action-suppliers-compare`, `action-seasons`, `action-orders-allocate-refused`, `action-documents-pdf`, `action-settings-save-dark`.
Walkthrough: `walk0.png` to `walk7.png`, each after the step's "Do it for me" handler.
PDFs written by the app's export handler: `pdf/DOC-2026-0010.pdf` (order confirmation issued in the walkthrough) and `pdf/DOC-2026-0011.pdf` (traceability certificate, exported through the Documents action). Text checked with `pdftotext`.

Defect found and fixed in this pass: `Shell.reloadProducts` concatenated an integer with text, which raised a runtime error on every Exchange search. Headless tests did not call that path. The first GUI run stopped on that error dialog; the error screenshot was not kept. Fixed, then the full run completed.

Open discrepancy (not resolved): `action-orders-allocate-refused-light.png` shows the order plan with the 8,500 kg shortfall (correct), but the action message reads "Select an order first." instead of the refusal text. The headless walkthrough test for the same step gets the refusal message. The cause is not yet identified, so the message display on this path is unverified.

Not verified: any real mouse or keyboard interaction; hit-testing of buttons; focus order; the dark rendering of every control (only the captures are visual evidence, reviewed for the pages listed above); the walkthrough's visual step highlights (none exist in the app).


## Attempt index (after the skill review)

- `runtime-*` names are used for captures from the running app.
- Most recent complete set: `attempt-3-runtime-*` (28 files: all seven pages light and dark, six actions, eight walkthrough steps). It was taken before the list-box dark-theme fix. It contains the corrected Orders refusal message.
- `attempt-4-runtime-p1-overview-dark.png`: the dark theme with the list-box fix. List bodies are dark; column header text is nearly invisible (open).
- Attempts 4 and 5 for the remaining pages did not capture the Shell window (see `docs/SKILL_REVIEW.md`, Open). No complete set exists for the current code.
