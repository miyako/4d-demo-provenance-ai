#!/usr/bin/env python3
"""List the on-screen windows of one process: id, title, width, height, layer.

Usage: gui_window_ids.py <pid>. Windows are selected by kCGWindowOwnerPID, never by owner name, so other
4D instances on the same Mac are never captured (see 4dcli shared-desktop.md).
"""
import sys
import Quartz

pid = int(sys.argv[1])
for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionAll, Quartz.kCGNullWindowID):
    if w.get('kCGWindowOwnerPID') != pid:
        continue
    b = w.get('kCGWindowBounds', {})
    print(w.get('kCGWindowNumber'), w.get('kCGWindowName', ''), int(b.get('Width', 0)), int(b.get('Height', 0)), w.get('kCGWindowLayer'))
