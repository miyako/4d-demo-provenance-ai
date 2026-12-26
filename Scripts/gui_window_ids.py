import Quartz
for w in Quartz.CGWindowListCopyWindowInfo(Quartz.kCGWindowListOptionAll, Quartz.kCGNullWindowID):
    if w.get('kCGWindowOwnerName') == '4D':
        b = w.get('kCGWindowBounds', {})
        print(w.get('kCGWindowNumber'), w.get('kCGWindowName', ''), int(b.get('Width',0)), int(b.get('Height',0)), w.get('kCGWindowLayer'))
