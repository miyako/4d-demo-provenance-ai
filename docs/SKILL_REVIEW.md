# Skill review: 4D skills applied to this project (2026-12-26)

Skills read: create-new-application-from-brief, 4dform, 4dmethods, 4dstartup, 4dorda, 4dcompile-errors, 4dlsp (from `/Users/miyako/skills-repo/4d-skills/skills/`). Checks run: `4dform/scripts/check_object_methods.py`, `check_documented_rules.py`, `form_audit.py` (per form); headless acceptance and reopen suites; whole-project compile with tool4d.

## Applied

| Skill | Finding | Change | Evidence |
|---|---|---|---|
| 4dmethods | `TEST_Check` and `TEST_Scenarios` take required `#DECLARE` parameters (subroutines) but were visible in Run > Method. | Added `//%attributes = {"invisible":true}` as the first line. | Compile clean. |
| 4dform (menu bar) | The Shell has enterable inputs (search, product search) but no associated menu bar, so Copy/Paste/Undo would fail. | Added `Project/Sources/menus.json` (File > Quit, Edit > Undo/Cut/Copy/Paste/Clear/Select All, Mode > Design) with bar "Menu Bar #1", associated it to every form, and restored `SET MENU BAR(1)` in `APP_Start` (it failed before only because no bar existed). | `form_audit.py`: 0 findings on every form. |
| 4dform (list boxes) | Five list boxes had column widths that filled the list width, so each showed a permanent horizontal scroll bar. | `build_forms.py` scales columns to the 15px scroll-bar reserve. | `form_audit.py`: 0 findings. |
| 4dorda (save/reload) | `FoodFacts` changed a product and saved it without reloading first, which can fail with a stamp conflict. | Added `$product.reload()` before the change. | Acceptance 51/51. |
| 4dform / GUI | Input-dependent selections read the list box's current row, which the list resets when its collection is reloaded. This left "Select an order first." after a click on the selected order. | The selected order and document are stored as IDs (`selectedOrderID`, `selectedDocID`) and used by every action. | GUI capture `attempt-3-runtime-action-orders-allocate-refused-light.png` shows the refusal message. |
| 4dform / GUI | Dark theme did not cover list boxes (white list bodies). | `applyTheme` handles `lb_` objects. | `attempt-4-runtime-p1-overview-dark.png`. Column header text remains unreadable (see Open). |
| create-new-application-from-brief (evidence naming) | Captures were named without the `runtime-` prefix; earlier attempts were overwritten. | New captures use `runtime-` names; earlier runs renamed `attempt-N-`. | `Evidence/gui/README.md`. |

## Confirmed as followed (no change)

- 4dstartup: `APP_Start` creates the window before a blocking `DIALOG`, then closes it. Matches the documented pattern.
- 4dform: the form method (`Shell/method.4dm`) has no `#DECLARE`; every object has `top` and `left`; `pages[0]` is the always-visible chrome; `check_object_methods.py` passes.
- 4dorda: optional relations are the only nullable keys; required text and date fields are `never_null`; save statuses are read only on failure paths; reloads precede the saves that change allocations and orders.
- 4dmethods: `Scripts/` and generated `.4dm` files contain one method per file; startup and menu methods stay visible.
- Compile: tool4d whole-project compile reports 0 errors.

## Rejected

| Skill | Suggestion | Decision and reason |
|---|---|---|
| 4dmethods / 4dlsp | Run `tool4d-lsp-stdio validate` on every changed `.4dm`. | Not run. The validator is not provisioned here (`tools/4dlsp` missing), and provisioning means downloading a binary, which needs your approval. tool4d compilation is the gate used instead. Open item. |
| 4dcompile-errors | Do not use `Variant` to hide type conflicts. | The Shell declares many untyped `Variant` properties. No compiler diagnostic arises from them, so this is a readability refactor. Deferred, not applied. |
| 4dproject / 4dlocalise | Menu titles should use `:xliff:` references. | The project has no localisation resource; English is the first language by the brief skill's scope. Plain titles used. |
| 4dform (print forms) | Print forms need an associated menu bar. | Applied anyway (`menuBar` on all forms) because it costs nothing and removes the audit finding. Print forms have no edit actions in use. |

## Open

- List-box column header text is nearly invisible in dark mode. Header styling is not reachable through the object name used by `applyTheme`.
- The GUI driver's final attempts (after the list-box fix) did not capture the Shell window: the app opened design-process windows and the 1280-wide window never appeared, so no complete run exists for the current code. The most recent complete capture set is `attempt-3-*` (before the list-box theme fix); the list-box dark fix is visible only in `attempt-4-runtime-p1-overview-dark.png`.
- Clicks, hit-testing and keyboard focus are not verified (accessibility not granted).

## Second review: polish-ui-pass, 4dcss, 4dform (layout), 4dcli (shared desktop), 4dstartup

Run:
- Shared desktop (4dcli `references/shared-desktop.md`): applied. The driver launches with `open -g`, records the PID of the instance it started, selects windows by `kCGWindowOwnerPID` (`Scripts/gui_window_ids.py <pid>`), and stops only that PID. The earlier driver selected by owner name and used `pkill -f`, which the skill forbids. Fixed.
- Capture: 28 of 28 captures written in the latest run (`runtime-*`, all pages light and dark, actions, walkthrough steps). Byte sizes are logged per capture, and missing captures are logged as `NOT CAPTURED`.
- Fitted list boxes (polish-ui-pass, 8; 4dform listbox): applied through the column-scaling helper; `form_audit.py` reports 0 findings.
- Verify step 5 (interactive path per changed form): run through the test-mode handlers (`clicked`, `go`, `tour`, `runTourStep`) rather than clicks. This proves wiring of the handler, not hit-testing.
- Verify step 1 (form layout checks): `form_audit.py` and `check_object_methods.py` pass. The capture of the Exchange page (`runtime-action-exchange-search-light.png`) shows the lists fitted with no horizontal scroll bar.

Not run (with reason):
- 4dcss `styleSheets.css` split and `prefers-color-scheme` pairs: not done. Colours are set in code (`applyTheme`), so dark mode uses code, not CSS. Moving them to CSS is a larger refactor and is not needed for the tested behaviour.
- polish-ui-pass step 2 (localise first) and the Japanese label-fit check: not done. No localisation resources exist; English only.
- polish-ui-pass step 2a: no fake buttons in the Shell; `fontFamily` not set on any object. Nothing to change.
- polish-ui-pass step 4 (brand header band): not done. No band; the Shell uses a sidebar.
- polish-ui-pass step 6 (control heights ≥27 px for Liquid Glass / Fluent UI): buttons are 28 px in the form JSON. Not verified on any form theme; Windows and Fluent UI not tested.
- technote-localise-screenshots: not applied. It only applies to repositories that contain `technote.json`; this repository does not. Its capture approach points to 4dcli shared-desktop, which is applied above.
- 4dstartup: the walkthrough runs by handler calls. The blocking `DIALOG` pattern is unchanged and was already compliant.
- Visual header-text issue in dark list boxes (open, see above).
