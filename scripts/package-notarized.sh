#!/bin/bash
set -euo pipefail
[[ $# == 1 && -d "$1" ]] || { echo 'Kullanım: bash scripts/package-notarized.sh "MacScore Neo.app"' >&2; exit 64; }
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/MacScore-package.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
archive=MacScore-Neo.zip
ditto -c -k --norsrc --keepParent "$1" "$work/$archive"
ditto -x -k --norsrc "$work/$archive" "$work/unpacked"
app="$work/unpacked/MacScore Neo.app"
for field in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion; do
    expected=$(plutil -extract "$field" raw -o - "$root/Portable/Info.plist")
    actual=$(plutil -extract "$field" raw -o - "$app/Contents/Info.plist")
    [[ "$actual" == "$expected" ]] || { echo "Paket bilgisi eşleşmedi · $field" >&2; exit 1; }
done
for arch in arm64 x86_64; do
    xcrun lipo "$app/Contents/MacOS/MacScoreNeo" -verify_arch "$arch"
done
codesign --verify --strict --all-architectures "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=2 "$app"
if command -v syspolicy_check >/dev/null; then syspolicy_check distribution "$app"; fi

version=$(plutil -extract CFBundleShortVersionString raw -o - "$app/Contents/Info.plist")
output="$root/dist/release/$version"
(cd "$work" && shasum -a 256 "$archive" >SHA256SUMS.txt)
mkdir -p "$output"
mv "$work/$archive" "$work/SHA256SUMS.txt" "$output/"
echo "Doğrulanmış dağıtım paketi hazır · dist/release/$version/$archive"
