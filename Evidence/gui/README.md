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

