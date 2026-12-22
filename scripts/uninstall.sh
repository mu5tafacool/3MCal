#!/bin/bash
# Quits the app and moves it to the Trash.
set -euo pipefail

NAME="ThreeMonthCalendar"
APP_NAME="3MCal"
APP="/Applications/$APP_NAME.app"

if [[ ! -d "$APP" ]]; then
  echo "$APP is not installed."
  exit 0
fi

for pid in $(pgrep -f "^$APP/Contents/MacOS/" || true); do
  kill "$pid" 2>/dev/null || true
done
mv "$APP" "$HOME/.Trash/$APP_NAME $(date +%Y-%m-%d-%H%M%S).app"
echo "Moved $APP_NAME to the Trash."
