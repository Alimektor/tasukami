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

# One file for Windows has all sizes.
windows_images=()
for size in 16 24 32 48 64 128 256; do
    sips -z "${size}" "${size}" "${ICON_DIR}/rounded.png" \
        --out "${ICON_DIR}/${size}.png" >/dev/null
    windows_images+=("${ICON_DIR}/${size}.png")
done
dart run tool/make_ico.dart windows/runner/resources/app_icon.ico "${windows_images[@]}"
