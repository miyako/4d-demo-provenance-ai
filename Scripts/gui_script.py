#!/usr/bin/env python3
"""Writes the GUI test-mode command list read by the Shell (Evidence/gui/script.json).

Each command runs the same handler a button or page click runs. "shot:<name>" pauses the app until the
driver (Scripts/gui_run.sh) has captured the window to Evidence/gui/<name>.png.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PAGES = ["overview", "exchange", "suppliers", "seasons", "orders", "documents", "settings"]
cmds = []
# every page, light and dark, with the same state
for n, name in enumerate(PAGES, 1):
    cmds += [f"theme:light", f"page:{n}", f"shot:runtime-p{n}-{name}-light"]
    cmds += ["theme:dark", f"shot:runtime-p{n}-{name}-dark"]
    cmds += ["theme:light"]
# page actions through the same handlers the buttons use
cmds += ["page:2", "product:passata", "shot:runtime-action-exchange-search-light"]
cmds += ["click:btn_compare", "click:btn_recompare", "shot:runtime-action-suppliers-compare-light"]
cmds += ["page:4", "click:btn_search", "shot:runtime-action-seasons-light"]
cmds += ["page:5", "select:ORD-2026-0004", "click:btn_allocate", "shot:runtime-action-orders-allocate-refused-light"]
cmds += ["select:ORD-2026-0002", "click:btn_doctrace", "docfirst", "click:btn_pdf", "page:6", "shot:runtime-action-documents-pdf-light"]
cmds += ["page:7", "theme:dark", "click:btn_savesettings", "shot:runtime-action-settings-save-dark", "theme:light"]
# guided walkthrough: each step opened and run with the Do it for me button handler
for i in range(0, 8):
    cmds += [f"tour:{i}"]
    if i > 0:
        cmds += ["click:btn_tourdo"]
    cmds += [f"shot:runtime-walk{i}"]
(ROOT / "Scripts/gui_script.json").write_text(json.dumps(cmds, indent=1, ensure_ascii=False) + "\n")
print(len(cmds), "commands")
