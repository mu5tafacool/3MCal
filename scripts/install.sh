#!/bin/bash
# Generates the project, runs the tests, builds the app and installs it in /Applications.
# Usage: scripts/install.sh [--build-only]
set -euo pipefail

cd "$(dirname "$0")/.."

NAME="ThreeMonthCalendar"
APP_NAME="3MCal"
WIDGET_ID="com.mu5tafacool.ThreeMonthCalendar.Widget"
BUILD_DIR="$PWD/build"
BUILT_APP="$BUILD_DIR/app/Build/Products/Release/$APP_NAME.app"
INSTALLED_APP="/Applications/$APP_NAME.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if ! command -v xcodegen >/dev/null; then
  echo "XcodeGen is missing. Install it with: brew install xcodegen" >&2
  exit 1
fi

# Two copies with the same identifier would compete for the widget.
OLD_APP="/Applications/ThreeMonthCalendar.app"
if [[ "${1:-}" != "--build-only" && -d "$OLD_APP" ]]; then
  echo "The app is now called $APP_NAME. Move $OLD_APP to the Trash, then run this again." >&2
  exit 1
fi

run_xcodebuild() {
  xcodebuild -project "$NAME.xcodeproj" -scheme "$NAME" \
    -destination "platform=macOS,arch=$(uname -m)" "$@"
}

show_errors() {
  { grep -E "error:|errSec" "$2" | sort -u || true; echo "$1 failed. Full log: $2"; } >&2
}

# macOS hands Edit Widget choices only to widgets signed with a Team ID. A free Apple ID in
# Xcode is enough to get one. Without it the app still works, with the default settings.
signing=()
# The first valid certificate, by fingerprint: there can be several, and expired ones too.
identity=$(security find-identity -v -p codesigning | awk '/"Apple Development/ && !n++ {print $2}')
if [[ -n "$identity" ]]; then
  team=$(security find-certificate -a -c "Apple Development" -Z -p \
    | awk -v id="$identity" '/^SHA-1 hash:/ {found = ($3 == id)} found' \
    | openssl x509 -noout -subject -nameopt multiline \
    | awk '/organizationalUnitName/ {print $NF}')
  signing=(CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=$identity" "DEVELOPMENT_TEAM=$team")
  echo "==> Signing with Apple Development certificate (team $team)"
else
  echo "==> No Apple Development certificate: Edit Widget choices will not take effect"
fi

# macOS asks for the widget names once per build number, and an old widget process that is still
# running can answer with old names. So each build gets a new number, and the process is stopped.
build_number="$(date +%Y.%-m%d).$((10#$(date +%H%M%S)))" # 10# drops leading zeros

# Stops the processes whose command matches, and waits up to 5 seconds until they are gone.
stop_processes() {
  pkill -f "$1" || return 0
  for _ in {1..50}; do
    pgrep -f "$1" >/dev/null || return 0
    sleep 0.1
  done
}
WIDGET_PROCESS="/ThreeMonthCalendarWidget.appex/Contents/MacOS/"

echo "==> Generating project"
xcodegen generate --quiet

stop_processes "$WIDGET_PROCESS"
mkdir -p "$BUILD_DIR"
# Separate build folders let the two run at the same time. Separate logs keep errors readable.
echo "==> Running tests and building"
run_xcodebuild -derivedDataPath "$BUILD_DIR/tests" test >"$BUILD_DIR/tests.log" 2>&1 &
tests=$!
run_xcodebuild -derivedDataPath "$BUILD_DIR/app" -configuration Release CURRENT_PROJECT_VERSION="$build_number" ${signing[@]+"${signing[@]}"} build >"$BUILD_DIR/app.log" 2>&1 &
build=$!
failed=0
wait "$tests" || { show_errors "Tests" "$BUILD_DIR/tests.log"; failed=1; }
wait "$build" || { show_errors "Build" "$BUILD_DIR/app.log"; failed=1; }
[[ $failed -eq 0 ]] || exit 1
codesign --verify --deep --strict "$BUILT_APP"

if [[ "${1:-}" == "--build-only" ]]; then
  echo "Built: $BUILT_APP"
  exit 0
fi

echo "==> Installing to $INSTALLED_APP"
# The app has nothing to save, so it can simply be stopped.
stop_processes "^$INSTALLED_APP/Contents/MacOS/"
rm -rf "$INSTALLED_APP"
stop_processes "$WIDGET_PROCESS"
ditto "$BUILT_APP" "$INSTALLED_APP"

# Forget the copy in the build folder. Otherwise the widget can show up twice.
"$LSREGISTER" -u "$BUILT_APP" >/dev/null 2>&1 || true
rm -rf "$BUILT_APP"

"$LSREGISTER" -f "$INSTALLED_APP"
open "$INSTALLED_APP"

echo "==> Checking widget registration"
for _ in {1..15}; do
  if pluginkit -m -v -i "$WIDGET_ID" | grep "$INSTALLED_APP"; then
    echo "Done. Right-click the desktop > Edit Widgets, then search for $APP_NAME."
    exit 0
  fi
  sleep 1
done
echo "The widget is not registered yet. Check with: pluginkit -m -v | grep $NAME" >&2
exit 1
