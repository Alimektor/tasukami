#!/usr/bin/env bash
# Redraws application icons from the cat in lib/cat.dart. Needs macOS.
set -euo pipefail
cd "$(dirname "$0")/.."

ICON_DIR="$(mktemp -d)"
export ICON_DIR
trap 'rm -rf "${ICON_DIR}"' EXIT
flutter test tool/render_icon.dart

# Every existing icon is replaced with one of the same size.
replace() {
    local source="$1" file size
    shift
    for file in "$@"; do
        size="$(sips -g pixelWidth "${file}" | awk '/pixelWidth/ { print $2 }')"
        sips -z "${size}" "${size}" "${source}" --out "${file}" >/dev/null
    done
}

replace "${ICON_DIR}/rounded.png" macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png
replace "${ICON_DIR}/square.png" ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png
replace "${ICON_DIR}/square.png" android/app/src/main/res/mipmap-*/ic_launcher.png
