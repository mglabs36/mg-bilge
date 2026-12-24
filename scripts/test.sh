#!/usr/bin/env bash
# Çekirdek, birim ve arayüz testlerini çalıştırır. Kullanım: scripts/test.sh [derle|cekirdek|birim|arayuz] (boşsa hepsi)
set -euo pipefail
cd "$(dirname "$0")/.."
WHAT="${1:-hepsi}"
mkdir -p build

show() { grep -E "error:|Test Case.*(passed|failed)|Executed|Fatal|crashed" "$1" | sort -u | tail -80 || true; }

if [[ "$WHAT" =~ ^(hepsi|cekirdek)$ ]]; then
  swift test --package-path Packages/BilgeCore > build/cekirdek.log 2>&1 || { show build/cekirdek.log; exit 1; }
  show build/cekirdek.log
fi
[[ "$WHAT" == cekirdek ]] && exit 0

if [[ "$WHAT" == derle ]]; then # derlenmeyen kod için simülatör beklenmesin
  swift build --build-tests --package-path Packages/BilgeCore > build/derle.log 2>&1 || { show build/derle.log; exit 1; }
fi
command -v xcodegen > /dev/null || brew install xcodegen
xcodegen generate --quiet
if [[ "$WHAT" == derle ]]; then
  xcodebuild build-for-testing -project Bilge.xcodeproj -scheme Bilge -derivedDataPath build/dd -destination "generic/platform=iOS Simulator" ONLY_ACTIVE_ARCH=YES \
    ARCHS="$(uname -m)" > build/derle.log 2>&1 || { show build/derle.log; exit 1; }
  exit 0
fi
SIM="${SIM:-$(xcrun simctl list devices available -j | python3 -c "
import json, re, sys
found = [(tuple(map(int, re.findall(r'\d+', k.split('iOS')[-1]))), d['name'], d['udid'])
         for k, ds in json.load(sys.stdin)['devices'].items() if 'iOS' in k for d in ds if re.fullmatch(r'iPhone \d+', d['name'])]
print(max(found)[2])")}"

xcrun simctl bootstatus "$SIM" -b > /dev/null # simülatör açılmadan test başlamasın

run() { # günlük adı, test hedefleri (virgülle)
  local only=(); for t in ${2//,/ }; do only+=("-only-testing:$t"); done
  rm -rf "build/$1.xcresult"
  xcodebuild test -project Bilge.xcodeproj -scheme Bilge -derivedDataPath build/dd -destination "id=$SIM" \
    -retry-tests-on-failure -test-iterations 2 "${only[@]}" -resultBundlePath "build/$1.xcresult" > "build/$1.log" 2>&1 || { show "build/$1.log"; return 1; }
  show "build/$1.log"
}
CODE=0
if [[ "$WHAT" =~ ^(hepsi|birim)$ ]]; then run birim BilgeTests || CODE=1; fi
if [[ "$WHAT" =~ ^(hepsi|arayuz)$ ]]; then run arayuz "$([[ -n "${YALNIZ:-}" ]] && sed "s#[^,]*#BilgeUITests/BilgeUITests/&#g" <<< "$YALNIZ" || echo BilgeUITests)" || CODE=1; fi
exit $CODE
