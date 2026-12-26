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
open -g -n -a "$APP" --args --project "$ROOT/Project/Provenance.4DProject" --data "$ROOT/Data/gui/gui.4DD" --create-data --skip-onstartup --startup-method=APP_Start
sleep 3
PID=$(pgrep -n -f "$ROOT/Project/Provenance.4DProject")
echo "app pid $PID"
i=0
while [ $i -lt 600 ]; do
  sleep 1; i=$((i+1))
  for m in "$G"/markers/*.ready; do
    [ -e "$m" ] || continue
    name=$(basename "$m" .ready)
    W=""
    tries=0
    while [ -z "$W" ] && [ $tries -lt 30 ]; do
      W=$(python3 "$ROOT/Scripts/gui_window_ids.py" "$PID" | awk '$2=="Provenance" && $3==1280 {print $1; exit}')
      [ -n "$W" ] || sleep 1
      tries=$((tries+1))
    done
    sleep 1
    if [ -n "$W" ]; then screencapture -x -o -l "$W" "$G/$name.png" 2>>"$G/capture-errors.txt"; fi
    if [ -s "$G/$name.png" ]; then echo "captured $name window=$W bytes=$(wc -c < "$G/$name.png")"; else echo "NOT CAPTURED $name window=$W"; fi
    rm -f "$m"
  done
  [ -f "$G/script.done" ] && break
done
sleep 2
kill "$PID" 2>/dev/null
rm -f "$G/script.json" "$G"/markers/*.ready
rm -rf "$HOME/Library/Application Support/4D/Provenance"
cat "$G/script.done" 2>/dev/null || echo "script did not finish"
