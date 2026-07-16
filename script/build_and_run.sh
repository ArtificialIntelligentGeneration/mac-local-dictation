#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="MacLocalDictation"
BUNDLE_ID="com.hs.maclocaldictation"
MIN_SYSTEM_VERSION="15.0"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
APP_BINARY="$APP_MACOS/$APP_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"
INSTALL_BUNDLE="$HOME/Applications/$APP_NAME.app"

pkill -x "$APP_NAME" >/dev/null 2>&1 || true

cd "$ROOT_DIR"
swift build -c release --product "$APP_NAME"
BUILD_BINARY="$(swift build -c release --show-bin-path)/$APP_NAME"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_MACOS" "$APP_RESOURCES"
cp "$BUILD_BINARY" "$APP_BINARY"
# ресурсы SwiftPM (спрайты пэтов); -X — без xattrs, иначе codesign
# отклоняет бандл из-за com.apple.provenance на PNG
SPM_BUNDLE="$(dirname "$BUILD_BINARY")/${APP_NAME}_${APP_NAME}.bundle"
if [ -d "$SPM_BUNDLE" ]; then
  cp -RX "$SPM_BUNDLE" "$APP_RESOURCES/"
  xattr -cr "$APP_RESOURCES/${APP_NAME}_${APP_NAME}.bundle" 2>/dev/null || true
fi
cp "$ROOT_DIR/DictationApp.py" "$APP_RESOURCES/DictationApp.py"
cp "$ROOT_DIR/ConfiguredDictationApp.py" "$APP_RESOURCES/ConfiguredDictationApp.py"
cp "$ROOT_DIR/paste_helper.swift" "$APP_RESOURCES/paste_helper.swift"
swiftc -O "$ROOT_DIR/paste_helper.swift" -o "$APP_RESOURCES/paste_helper_type"
chmod +x "$APP_BINARY" "$APP_RESOURCES/paste_helper_type"

python3 "$ROOT_DIR/script/make_icon.py" "$DIST_DIR/AppIcon.icns"
iconutil -c icns "$DIST_DIR/AppIcon.iconset" -o "$APP_RESOURCES/AppIcon.icns"
rm -rf "$DIST_DIR/AppIcon.iconset"

shasum -a 256 "$ROOT_DIR/DictationApp.py" >"$APP_RESOURCES/core.sha256"

cat >"$INFO_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>
  <string>Mac Local Dictation</string>
  <key>CFBundleDisplayName</key>
  <string>Mac Local Dictation</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_SYSTEM_VERSION</string>
  <key>LSApplicationCategoryType</key>
  <string>public.app-category.utilities</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
  <key>NSMicrophoneUsageDescription</key>
  <string>Нужно для локальной записи речи перед распознаванием.</string>
  <key>NSAccessibilityUsageDescription</key>
  <string>Нужно для запуска диктовки кнопкой и ввода распознанного текста.</string>
</dict>
</plist>
PLIST

xattr -cr "$APP_BUNDLE"
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

open_bundle() {
  /usr/bin/open -n "$1"
}

case "$MODE" in
  run)
    open_bundle "$APP_BUNDLE"
    ;;
  --install|install)
    mkdir -p "$(dirname "$INSTALL_BUNDLE")"
    rm -rf "$INSTALL_BUNDLE"
    ditto --norsrc "$APP_BUNDLE" "$INSTALL_BUNDLE"
    xattr -cr "$INSTALL_BUNDLE"
    codesign --force --deep --sign - "$INSTALL_BUNDLE"
    codesign --verify --deep --strict "$INSTALL_BUNDLE"
    open_bundle "$INSTALL_BUNDLE"
    ;;
  --debug|debug)
    lldb -- "$APP_BINARY"
    ;;
  --logs|logs)
    open_bundle "$APP_BUNDLE"
    /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
    ;;
  --telemetry|telemetry)
    open_bundle "$APP_BUNDLE"
    /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
    ;;
  --verify|verify)
    open_bundle "$APP_BUNDLE"
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  *)
    echo "usage: $0 [run|--install|--debug|--logs|--telemetry|--verify]" >&2
    exit 2
    ;;
esac
