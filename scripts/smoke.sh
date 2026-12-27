#!/bin/sh
set -eu
bin=$1
"$bin" --help | grep -q -- '--interactive'
"$bin" --demo --no-color | grep -q '92/100'
"$bin" --demo --html | grep -q 'ÖRNEK RAPOR'
"$bin" --demo --json | grep -q '"coverage" : 37'
printf 'h\ne\ne\ne\ne\n' | "$bin" --demo -i --json 2>/dev/null | grep -q '"score" : 80'
if "$bin" --json --html >/dev/null 2>&1; then exit 1; else test "$?" = 64; fi
if "$bin" --bad-flag >/dev/null 2>&1; then exit 1; else test "$?" = 64; fi
for bad in "--mode nope" "--disk-test" "--mode full --demo" "--mode quick --disk-test" "--mode"; do
    if "$bin" $bad >/dev/null 2>&1; then exit 1; else test "$?" = 64; fi
done
if [ "$(uname -s)" = Darwin ]; then
    "$bin" --json | grep -q '"demo" : false'
else
    if "$bin" >/dev/null 2>&1; then exit 1; else test "$?" = 69; fi
fi
echo "CLI tests passed"
