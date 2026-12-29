#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo 'macOS ve Xcode gerekli.' >&2; exit 69; }
# Desktop and other synced folders can attach Finder metadata while signing.
# Stage only the new bundle in the current user's private temporary directory.
work=$(mktemp -d "${TMPDIR:-/tmp}/MacScore-build.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
name="MacScore Neo"
executable=MacScoreNeo
archive=MacScore-Neo.zip
output=dist
distribution=${MACSCORE_DISTRIBUTION_SIGN:-0}
if [[ "$distribution" == 1 ]]; then
    [[ "${MACSCORE_LOCAL_SIGN:-0}" != 1 ]] || { echo 'İki imza modu aynı anda seçilemez.' >&2; exit 64; }
    output=dist/notary-input
fi
sources=(Desktop/*.swift Neo/*.swift)
bundle="$work/$name.app"
app="$bundle/Contents"
mkdir -p "$output" "$app/MacOS" "$app/Resources"
for src in Sources/macscore/*.swift; do
    if [[ $src != */main.swift ]]; then sources+=("$src"); fi
done
xcrun swiftc Sources/macscore/Localization.swift scripts/catalogs.swift -o "$work/catalogs"
"$work/catalogs" "$app/Resources"
for arch in arm64 x86_64; do
    xcrun swiftc -O -D MACSCORE_APP -swift-version 5 -parse-as-library -target "$arch-apple-macos13.0" \
        -sdk "$(xcrun --sdk macosx --show-sdk-path)" "${sources[@]}" -o "$work/$arch"
done
xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$app/MacOS/$executable"
cp -X Portable/Info.plist "$app/Info.plist"
cp -X Artwork/Hardware.png Artwork/Dusk.png Artwork/Neo.icns LICENSE NOTICE-MIT "$app/Resources/"
xcrun swiftc Sources/macscore/{Assessment,ScoreV2,Catalog,Model,Diagnostics,Localization}.swift Portable/main.swift -o "$work/render"
"$work/render" > "$app/Resources/MacScore-Dogrula.html"
plutil -lint -- "$app/Info.plist"
sign=(--sign -)
if [[ "${MACSCORE_LOCAL_SIGN:-0}" == 1 || "$distribution" == 1 ]]; then
    identity=$(security find-identity -v -p codesigning | awk '/"Developer ID Application: / {key=$2; n++} END {if (n==1) print key}')
    if [[ -z "$identity" ]]; then
        echo 'İmza için anahtarlıkta tek bir geçerli Developer ID Application sertifikası gerekiyor.' >&2
        exit 64
    fi
    timestamp=--timestamp=none
    if [[ "$distribution" == 1 ]]; then timestamp=--timestamp; fi
    sign=(--sign "$identity" --options runtime "$timestamp")
fi
codesign "${sign[@]}" --force --entitlements Desktop/MacScore.entitlements "$bundle"
codesign --verify --strict --all-architectures "$bundle"
for arch in arm64 x86_64; do
    xcrun lipo "$app/MacOS/$executable" -verify_arch "$arch"
    if [[ "$distribution" == 1 ]]; then
        details=$(codesign -dvv --arch "$arch" "$bundle" 2>&1)
        grep -q '^Timestamp=' <<<"$details" || { echo "$arch için güvenli zaman damgası eksik." >&2; exit 1; }
    fi
done
ditto -c -k --norsrc --keepParent "$bundle" "$work/$archive"
if [[ ${1:-} == test-neo ]]; then
    ditto -x -k --norsrc "$work/$archive" "$work/check"
    check="$work/check/MacScore Neo.app"
    codesign --verify --strict --all-architectures "$check"
    [[ $(plutil -extract CFBundleIdentifier raw -o - "$check/Contents/Info.plist") == com.aliozzkkan.macscore.neo ]]
    test -x "$check/Contents/MacOS/MacScoreNeo"
    for resource in Locales/tr.json en.lproj/InfoPlist.strings Hardware.png Dusk.png Neo.icns MacScore-Dogrula.html LICENSE NOTICE-MIT; do
        test -s "$check/Contents/Resources/$resource"
    done
    tests=(scripts/test-cards.swift)
    for src in "${sources[@]}"; do
        if [[ "$src" != */MacScoreDesktop.swift ]]; then tests+=("$src"); fi
    done
    xcrun swiftc -swift-version 5 -parse-as-library -target "$(uname -m)-apple-macos13.0" \
        "${tests[@]}" -o "$work/tests"
    "$work/tests"
fi
mv "$work/$archive" "$output/$archive"
if [[ "$distribution" == 1 ]]; then
    echo "Apple noter denetimine hazır · $output/$archive"
else
    echo "Yerel test paketi hazır · $output/$archive"
fi
