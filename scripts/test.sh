#!/bin/bash
# For development: runs the tests and refreshes Prebuilt/Metadata.appintents, the description of
# the Edit Widget options. Run it after every change to these options, and commit the result.
# Needs Xcode and XcodeGen (brew install xcodegen).
set -euo pipefail
cd "$(dirname "$0")/.."

NAME="ThreeMonthCalendar"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT

run() { # log name, other options
  xcodebuild -project "$NAME.xcodeproj" -scheme "$NAME" -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath "$build/$1" "${@:2}" >"$build/$1.log" 2>&1 \
    || { grep -E "error:" "$build/$1.log" | sort -u >&2; echo "$1 failed." >&2; return 1; }
}

xcodegen generate --quiet
run test test &
tests=$!
run build -configuration Release build &
app=$!
failed=0
wait "$tests" || failed=1
wait "$app" || failed=1
[[ $failed -eq 0 ]] || exit 1
grep -E "Executed [0-9]+ tests" "$build/test.log" | tail -1

built="$build/build/Build/Products/Release/3MCal.app"
rm -rf Prebuilt/Metadata.appintents
cp -R "$built/Contents/PlugIns/${NAME}Widget.appex/Contents/Resources/Metadata.appintents" Prebuilt/
# Forget this copy, so the widget does not show up twice.
"$LSREGISTER" -u "$built" >/dev/null 2>&1 || true
