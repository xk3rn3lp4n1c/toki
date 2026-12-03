#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

APP_DIR="dist/toki.app"
DMG_PATH="dist/toki.dmg"
RW_DMG="build/toki-rw.dmg"
STAGING_DIR="build/dmg-staging"
VOLUME_NAME="toki"
BACKGROUND="Assets/dmg-background.png"
WINDOW_W=520
WINDOW_H=520

BUILD_APP=1
OPEN_DMG=0
for arg in "$@"; do
    case "${arg}" in
        --no-build) BUILD_APP=0 ;;
        --open) OPEN_DMG=1 ;;
    esac
done

if [[ "${BUILD_APP}" == "1" ]]; then
    echo "▸ Building the app…"
    ./build.sh
fi

if [[ ! -d "${APP_DIR}" ]]; then
    echo "❌ Missing ${APP_DIR} — run ./build.sh first." >&2
    exit 1
fi

if [[ ! -f "${BACKGROUND}" ]]; then
    echo "❌ Missing ${BACKGROUND}" >&2
    exit 1
fi

echo "▸ Preparing disk image…"
# Clear any stale build volumes that would force Finder to mount as "toki 2", etc.
for volume in /Volumes/toki /Volumes/toki\ *; do
    if [[ -d "${volume}" ]]; then
        hdiutil detach "${volume}" -force >/dev/null 2>&1 || true
    fi
done

rm -rf "${STAGING_DIR}"
mkdir -p "${STAGING_DIR}/.background"
cp -R "${APP_DIR}" "${STAGING_DIR}/"
ln -s /Applications "${STAGING_DIR}/Applications"
cp "${BACKGROUND}" "${STAGING_DIR}/.background/background.png"
if [[ -f "Assets/volume-icon.icns" ]]; then
    cp "Assets/volume-icon.icns" "${STAGING_DIR}/.VolumeIcon.icns"
fi

rm -f "${RW_DMG}" "${DMG_PATH}"

hdiutil create \
    -volname "${VOLUME_NAME}" \
    -srcfolder "${STAGING_DIR}" \
    -fs HFS+ \
    -format UDRW \
    -ov \
    "${RW_DMG}" >/dev/null 2>&1

if [[ -d "/Volumes/${VOLUME_NAME}" ]]; then
    hdiutil detach "/Volumes/${VOLUME_NAME}" >/dev/null 2>&1 || true
fi

ATTACH_OUTPUT="$(hdiutil attach -readwrite -noverify -noautoopen "${RW_DMG}" 2>&1)"
MOUNT="$(printf '%s\n' "${ATTACH_OUTPUT}" | awk -F '\t' '/\/Volumes\// { print $NF; exit }')"
if [[ -z "${MOUNT}" || ! -d "${MOUNT}" ]]; then
    echo "❌ Could not mount the disk image." >&2
    printf '%s\n' "${ATTACH_OUTPUT}" >&2
    exit 1
fi
ACTUAL_VOLUME_NAME="$(basename "${MOUNT}")"

if [[ -f "${MOUNT}/.VolumeIcon.icns" ]] && command -v SetFile >/dev/null 2>&1; then
    SetFile -a C "${MOUNT}" >/dev/null 2>&1 || true
fi

# Lay out the Finder window, center it on the current display, and set the
# background picture. This writes the .DS_Store that ships inside the DMG.
osascript <<APPLESCRIPT
tell application "Finder"
    set screenBounds to bounds of window of desktop
    set screenW to item 3 of screenBounds
    set screenH to item 4 of screenBounds
    set winW to ${WINDOW_W}
    set winH to ${WINDOW_H}
    set winX to ((screenW - winW) / 2) as integer
    set winY to ((screenH - winH) / 2) as integer

    tell disk "${ACTUAL_VOLUME_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {winX, winY, winX + winW, winY + winH}

        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 88
        set text size of viewOptions to 11
        set background picture of viewOptions to file ".background:background.png"

        set position of item "toki.app" of container window to {185, 245}
        set position of item "Applications" of container window to {335, 245}

        -- Set the window bounds last so Finder saves the centered position.
        set the bounds of container window to {winX, winY, winX + winW, winY + winH}
        delay 0.5
        close
    end tell
end tell
APPLESCRIPT

sync
rm -rf "${MOUNT}/.fseventsd" >/dev/null 2>&1 || true
hdiutil detach "${MOUNT}" >/dev/null 2>&1 || hdiutil detach "${MOUNT}" -force >/dev/null 2>&1

echo "▸ Compressing…"
hdiutil convert "${RW_DMG}" -format UDZO -imagekey zlib-level=9 -ov -o "${DMG_PATH}" >/dev/null 2>&1
rm -f "${RW_DMG}"
rm -rf "${STAGING_DIR}"

echo "▸ Applying disk image icon…"
swift - "${DMG_PATH}" "Assets/volume-icon.icns" <<'SWIFT' || true
import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count >= 3,
      let image = NSImage(contentsOfFile: args[2]) else {
    exit(1)
}
let path = URL(fileURLWithPath: args[1]).path
_ = NSWorkspace.shared.setIcon(image, forFile: path, options: [])
SWIFT

echo ""
echo "✅ Built ${DMG_PATH}"
echo "   Mount it with: open \"${DMG_PATH}\""
echo "   Drag toki to Applications to install."

if [[ "${OPEN_DMG}" == "1" ]]; then
    open "${DMG_PATH}"
fi
