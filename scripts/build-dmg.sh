#!/bin/bash
# Build a signed disk image from the exact notarized ZIP published for this version.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v dmgbuild >/dev/null || { echo 'dmgbuild gerekli. Kurulum için AGENTS.md dosyasına bakın.' >&2; exit 69; }
version=$(plutil -extract CFBundleShortVersionString raw -o - Portable/Info.plist)
output=dist/notary-input
work=$(mktemp -d "${TMPDIR:-/tmp}/MacScore-dmg.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/MacScore Neo.app"
image="$work/MacScore-Neo.dmg"
ditto -x -k --norsrc "dist/release/$version/MacScore-Neo.zip" "$work"
codesign --verify --strict --all-architectures "$app"
xcrun stapler validate "$app"
for key in CFBundleIdentifier CFBundleVersion CFBundleShortVersionString; do
    [[ $(plutil -extract "$key" raw -o - "$app/Contents/Info.plist") == "$(plutil -extract "$key" raw -o - Portable/Info.plist)" ]] || exit 1
done
identity=$(security find-identity -v -p codesigning | awk '/"Developer ID Application: / {key=$2; n++} END {if (n==1) print key}')
[[ -n "$identity" ]] || { echo 'Tek bir Developer ID Application sertifikası gerekiyor.' >&2; exit 64; }
xcrun swift scripts/dmg-background.swift "$work"
dmgbuild -s scripts/dmg-settings.py -D "app=$app" "MacScore Neo" "$image"
codesign --sign "$identity" --timestamp --identifier com.aliozzkkan.macscore.neo.dmg "$image"
codesign --verify --strict "$image"
hdiutil verify "$image" >/dev/null
mkdir -p "$output"
mv "$image" "$output/MacScore-Neo.dmg"
echo "İmzalı DMG hazır. Yayınlamadan önce Apple noter denetimine gönderin."
