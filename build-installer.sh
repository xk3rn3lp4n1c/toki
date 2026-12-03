#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_DIR="dist/toki.app"
INSTALLER_DIR="dist/Install toki.app"
BUILD_DIR="build"
BACKGROUND="Assets/dmg-background.png"

if [[ ! -d "${APP_DIR}" ]]; then
    echo "❌ Missing ${APP_DIR} — run ./build.sh first." >&2
    exit 1
fi

if [[ ! -f "${BACKGROUND}" ]]; then
    echo "❌ Missing ${BACKGROUND}" >&2
    exit 1
fi

echo "▸ Building the fixed-window installer…"
swift build -c release --product TokiInstaller

rm -rf "${INSTALLER_DIR}"
mkdir -p \
    "${INSTALLER_DIR}/Contents/MacOS" \
    "${INSTALLER_DIR}/Contents/Resources"

cp ".build/release/TokiInstaller" "${INSTALLER_DIR}/Contents/MacOS/TokiInstaller"
cp "InstallerInfo.plist" "${INSTALLER_DIR}/Contents/Info.plist"
printf 'APPL????' > "${INSTALLER_DIR}/Contents/PkgInfo"

# The installer carries the real app as a resource. This is what gets copied
# into /Applications by the Install button (or by dragging the app icon).
ditto "${APP_DIR}" "${INSTALLER_DIR}/Contents/Resources/toki.app"
cp "dist/toki.app/Contents/Resources/AppIcon.icns" "${INSTALLER_DIR}/Contents/Resources/AppIcon.icns"
cp "${BACKGROUND}" "${INSTALLER_DIR}/Contents/Resources/installer-background.png"
if [[ -f "icon.png" ]]; then
    cp "icon.png" "${INSTALLER_DIR}/Contents/Resources/Frog.png"
fi

echo "▸ Signing installer (ad-hoc)…"
codesign --force --deep --sign - "${INSTALLER_DIR}" >/dev/null

echo ""
echo "✅ Built ${INSTALLER_DIR}"
