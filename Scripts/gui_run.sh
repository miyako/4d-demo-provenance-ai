#!/bin/sh
# Runs the Shell's GUI test mode: starts 4D with the project on a fresh copy of the demo data, captures the
# window each time the app asks for a screenshot, then stops the app. Not a mouse or keyboard test.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
G="$ROOT/Evidence/gui"
APP="/Applications/4D 21.3 LTS (100719)/4D.app"
mkdir -p "$G/markers" "$G/pdf"
rm -f "$G"/markers/*.ready "$G/script.done"
rm -rf "$HOME/Library/Application Support/4D/Provenance"
rm -rf "$ROOT/Data/gui" && mkdir -p "$ROOT/Data/gui"
python3 "$ROOT/Scripts/gui_script.py" >/dev/null
cp "$ROOT/Scripts/gui_script.json" "$G/script.json"
open -n -a "$APP" --args --project "$ROOT/Project/Provenance.4DProject" --data "$ROOT/Data/gui/gui.4DD" --create-data --skip-onstartup --startup-method=APP_Start
i=0
while [ $i -lt 600 ]; do
  sleep 1; i=$((i+1))
  for m in "$G"/markers/*.ready; do
    [ -e "$m" ] || continue
    name=$(basename "$m" .ready)
    W=$(python3 "$ROOT/Scripts/gui_window_ids.py" | awk '$2=="Provenance" && $3==1280 {print $1; exit}')
    sleep 1
    [ -n "$W" ] && screencapture -x -o -l "$W" "$G/$name.png"
    echo "captured $name window=$W"
    rm -f "$m"
  done
  [ -f "$G/script.done" ] && break
done
sleep 2
pkill -f "Provenance.4DProject"
rm -f "$G/script.json" "$G"/markers/*.ready
rm -rf "$HOME/Library/Application Support/4D/Provenance"
cat "$G/script.done" 2>/dev/null || echo "script did not finish"
