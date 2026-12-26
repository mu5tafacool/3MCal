#!/bin/bash
# Builds 3MCal and its widget from source and installs them in /Applications.
# Needs only Apple's Command Line Tools, not Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="3MCal"
WIDGET_NAME="ThreeMonthCalendarWidget"
APP_ID="com.mu5tafacool.ThreeMonthCalendar"
INSTALLED_APP="/Applications/$APP_NAME.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if ! xcode-select -p >/dev/null 2>&1; then
  xcode-select --install || true
  echo "Apple's Command Line Tools are needed. Finish their installation, then run this again." >&2
  exit 1
fi

# Two copies with the same identifier would compete for the widget.
OLD_APP="/Applications/ThreeMonthCalendar.app"
if [[ -d "$OLD_APP" ]]; then
  echo "The app is now called $APP_NAME. Move $OLD_APP to the Trash, then run this again." >&2
  exit 1
fi

# Built outside the project, so no second copy of the widget stays behind.
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
app="$build/$APP_NAME.app"
widget="$app/Contents/PlugIns/$WIDGET_NAME.appex"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$widget/Contents/MacOS" "$widget/Contents/Resources"

# macOS hands Edit Widget choices only to widgets signed with a Team ID. A free Apple ID in
# Xcode is enough to get one. Without it the app still works, with the default settings.
# The first valid certificate, by fingerprint: there can be several, and expired ones too.
identity=$(security find-identity -v -p codesigning | awk '/"Apple Development/ && !n++ {print $2}')
if [[ -n "$identity" ]]; then
  echo "==> Signing with your Apple Development certificate"
else
  echo "==> No Apple Development certificate: Edit Widget choices will not take effect"
  identity="-"
fi

echo "==> Building"
compile() { # module, output, other options and files
  xcrun swiftc -O -swift-version 6 -parse-as-library -target "$(uname -m)-apple-macos14.0" \
    -module-name "$1" -o "$2" "${@:3}"
}
shared=(Shared/*/*.swift)
compile ThreeMonthCalendar "$app/Contents/MacOS/$APP_NAME" App/*.swift "${shared[@]}" &
app_build=$!
compile "$WIDGET_NAME" "$widget/Contents/MacOS/$WIDGET_NAME" -application-extension \
  -Xlinker -e -Xlinker _NSExtensionMain Widget/*.swift "${shared[@]}" &
widget_build=$!
failed=0
wait "$app_build" || failed=1
wait "$widget_build" || failed=1
[[ $failed -eq 0 ]] || { echo "Build failed." >&2; exit 1; }

# The description of the Edit Widget options. Only Xcode can create it; scripts/test.sh does.
cp -R Prebuilt/Metadata.appintents "$widget/Contents/Resources/"

# Translations, in the format apps read.
python3 - "$app/Contents/Resources" "$widget/Contents/Resources" <<'PYTHON'
import json, os, plistlib, sys
strings = json.load(open("Shared/Resources/Localizable.xcstrings", encoding="utf-8"))["strings"]
tables = {}
for key, entry in strings.items():
    for language, value in entry.get("localizations", {}).items():
        tables.setdefault(language, {})[key] = value["stringUnit"]["value"]
for folder in sys.argv[1:]:
    for language, table in tables.items():
        os.makedirs(f"{folder}/{language}.lproj")
        with open(f"{folder}/{language}.lproj/Localizable.strings", "wb") as file:
            plistlib.dump(table, file)
PYTHON

icons=App/Assets.xcassets/AppIcon.appiconset
mkdir "$build/AppIcon.iconset"
for size in 16 32 128 256 512; do
  cp "$icons/icon_$size@1x.png" "$build/AppIcon.iconset/icon_${size}x$size.png"
  cp "$icons/icon_$size@2x.png" "$build/AppIcon.iconset/icon_${size}x$size@2x.png"
done
iconutil --convert icns --output "$app/Contents/Resources/AppIcon.icns" "$build/AppIcon.iconset"

# macOS asks for the widget names once per build number, and an old widget process that is still
# running can answer with old names. So each build gets a new number, and the process is stopped.
build_number="$(date +%Y.%-m%d).$((10#$(date +%H%M%S)))" # 10# drops leading zeros
version=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)

write_plist() { # file, executable, identifier, package type, other keys
  cat >"$1" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleExecutable</key><string>$2</string>
  <key>CFBundleIdentifier</key><string>$3</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>$2</string>
  <key>CFBundlePackageType</key><string>$4</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
  <key>CFBundleVersion</key><string>$build_number</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  $5
</dict>
</plist>
PLIST
}
write_plist "$app/Contents/Info.plist" "$APP_NAME" "$APP_ID" "APPL" \
  "<key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>CFBundleURLTypes</key><array><dict>
    <key>CFBundleURLName</key><string>$APP_ID</string>
    <key>CFBundleURLSchemes</key><array><string>threemonthcalendar</string></array>
  </dict></array>"
write_plist "$widget/Contents/Info.plist" "$WIDGET_NAME" "$APP_ID.Widget" "XPC!" \
  "<key>NSExtension</key><dict>
    <key>NSExtensionPointIdentifier</key><string>com.apple.widgetkit-extension</string>
  </dict>"

# macOS runs widgets only in the sandbox.
cat >"$build/sandbox.entitlements" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/></dict></plist>
PLIST
for bundle in "$widget" "$app"; do
  codesign --force --sign "$identity" --entitlements "$build/sandbox.entitlements" "$bundle" 2>"$build/sign.log" \
    || { cat "$build/sign.log" >&2; exit 1; }
done
codesign --verify --deep --strict "$app"

# Stops the processes whose command matches, and waits up to 5 seconds until they are gone.
stop_processes() {
  pkill -f "$1" || return 0
  for _ in {1..50}; do
    pgrep -f "$1" >/dev/null || return 0
    sleep 0.1
  done
}

echo "==> Installing to $INSTALLED_APP"
# The app has nothing to save, so it can simply be stopped.
stop_processes "^$INSTALLED_APP/Contents/MacOS/"
rm -rf "$INSTALLED_APP"
stop_processes "/$WIDGET_NAME.appex/Contents/MacOS/"
ditto "$app" "$INSTALLED_APP"
"$LSREGISTER" -f "$INSTALLED_APP"
open "$INSTALLED_APP"

echo "==> Checking widget registration"
for _ in {1..15}; do
  if pluginkit -m -v -i "$APP_ID.Widget" | grep "$INSTALLED_APP"; then
    echo "Done. Right-click the desktop > Edit Widgets, then search for $APP_NAME."
    exit 0
  fi
  sleep 1
done
echo "The widget is not registered yet. Check with: pluginkit -m -v | grep $WIDGET_NAME" >&2
exit 1
