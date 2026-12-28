#!/bin/bash
# Attach the Apple ticket to a copy, then verify the actual contents before publishing.
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw -o - Portable/Info.plist)
output="dist/release/$version"
work=$(mktemp -d "${TMPDIR:-/tmp}/MacScore-ticket.XXXXXXXX")
volume="$work/volume"
mounted=false
cleanup() {
    if $mounted; then hdiutil detach "$volume" || return 1; fi
    rm -rf "$work"
}
trap cleanup EXIT
image=MacScore-Neo.dmg
cp -X "dist/notary-input/$image" "$work/$image"
xcrun stapler staple "$work/$image"
xcrun stapler validate "$work/$image"
codesign --verify --strict "$work/$image"
spctl --assess --type open --context context:primary-signature "$work/$image"
hdiutil verify "$work/$image" >/dev/null
mkdir "$volume"
hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$volume" "$work/$image" >/dev/null
mounted=true
[[ $(readlink "$volume/Applications") == /Applications ]]
[[ -s "$volume/.DS_Store" && -s "$volume/.background.tiff" ]]
app="$volume/MacScore Neo.app"
codesign --verify --strict --all-architectures "$app"
xcrun stapler validate "$app"
spctl --assess --type execute "$app"
ditto -x -k --norsrc "$output/MacScore-Neo.zip" "$work/zip"
diff -qr "$work/zip/MacScore Neo.app" "$app"
hdiutil detach "$volume"
mounted=false
mv "$work/$image" "$output/$image"
(cd "$output" && shasum -a 256 MacScore-Neo.zip "$image" >SHA256SUMS.txt && shasum -a 256 -c SHA256SUMS.txt)
