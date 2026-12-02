#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="toki"
EXECUTABLE="Toki"
APP_DIR="dist/${APP_NAME}.app"
BUILD_DIR="build"
ICON_SOURCE="Assets/icon-transparent.png"
ICONSET="${BUILD_DIR}/AppIcon.iconset"

echo "▸ Building release binary…"
swift build -c release

if [[ -f "icon.png" ]] && command -v magick >/dev/null 2>&1; then
    # Keep the app-icon source in sync with the supplied artwork. The source
    # has a transparent background; pad it into a square with a small margin.
    ICON_SIZE="$(magick identify -format '%[fx:ceil(max(w,h))]' icon.png)"
    magick "icon.png" -background none -gravity center -extent "${ICON_SIZE}x${ICON_SIZE}" -bordercolor none -border 4% "${ICON_SOURCE}"
fi

if [[ ! -f "${ICON_SOURCE}" ]]; then
    echo "❌ Missing ${ICON_SOURCE}" >&2
    exit 1
fi

echo "▸ Generating app icon…"
rm -rf "${ICONSET}"
mkdir -p "${ICONSET}"

for spec in \
    "16 icon_16x16.png" \
    "32 icon_16x16@2x.png" \
    "32 icon_32x32.png" \
    "64 icon_32x32@2x.png" \
    "128 icon_128x128.png" \
    "256 icon_128x128@2x.png" \
    "256 icon_256x256.png" \
    "512 icon_256x256@2x.png" \
    "512 icon_512x512.png" \
    "1024 icon_512x512@2x.png"
do
    size="${spec%% *}"
    name="${spec#* }"
    sips -z "${size}" "${size}" "${ICON_SOURCE}" --out "${ICONSET}/${name}" >/dev/null
done

rm -f "${BUILD_DIR}/AppIcon.icns"
iconutil -c icns "${ICONSET}" -o "${BUILD_DIR}/AppIcon.icns"

echo "▸ Assembling ${APP_DIR}…"
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS" "${APP_DIR}/Contents/Resources"

cp ".build/release/${EXECUTABLE}" "${APP_DIR}/Contents/MacOS/${EXECUTABLE}"
cp "Info.plist" "${APP_DIR}/Contents/Info.plist"
cp "${BUILD_DIR}/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
if [[ -f "icon.png" ]]; then
    cp "icon.png" "${APP_DIR}/Contents/Resources/Frog.png"
fi
printf 'APPL????' > "${APP_DIR}/Contents/PkgInfo"

echo "▸ Signing (ad-hoc)…"
codesign --force --deep --sign - "${APP_DIR}" >/dev/null

echo ""
echo "✅ Built ${APP_DIR}"
echo "   Open it with: open \"${APP_DIR}\""

if [[ "${1:-}" == "--open" ]]; then
    open "${APP_DIR}"
fi
