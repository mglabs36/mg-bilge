#!/usr/bin/env bash
# Bilge'yi arşivler, Ad Hoc imzalar ve build/Bilge.ipa dosyasını üretir.
#
# Gerekli ortam değişkenleri: ASC_KEY_P8 (.p8 dosyasının içeriği), ASC_KEY_ID, ASC_ISSUER_ID, DEVICE_UDID
# İsteğe bağlı: BUILD_NUMBER (varsayılan 1)
# Kullanım: scripts/adhoc.sh
set -euo pipefail
cd "$(dirname "$0")/.."

BUNDLE_ID="com.mglabs.bilge"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
VERSION="$(sed -n 's/^ *MARKETING_VERSION: *"\([0-9]*\.[0-9]*\).*/\1/p' project.yml).$BUILD_NUMBER"
SECRETS_DIR="$(mktemp -d)"
trap 'rm -rf "$SECRETS_DIR"' EXIT # anahtar, betik nasıl biterse bitsin silinir
KEY="$SECRETS_DIR/asc.p8"

echo "== Apple hesabı"
TEAM_ID="$(python3 scripts/apple_hazirla.py "$KEY" "$BUNDLE_ID")"
[[ "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || { echo "Takım kimliği okunamadı"; exit 1; }

echo "== Proje"
command -v xcodegen > /dev/null || brew install xcodegen
xcodegen generate --quiet
rm -rf build/Bilge.xcarchive build/adhoc build/Bilge.ipa
mkdir -p build

echo "== Arşiv ($VERSION)"
# Arşiv imzasız alınır; dağıtım imzası dışa aktarmada atılır. Böylece geliştirme sertifikası gerekmez.
xcodebuild archive -project Bilge.xcodeproj -scheme Bilge -configuration Release \
  -destination 'generic/platform=iOS' -archivePath build/Bilge.xcarchive \
  MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO > build/archive.log 2>&1 \
  || { grep -E "error:|fatal" build/archive.log | sort -u | head -40; exit 1; }

echo "== Ad Hoc imza"
cp ExportOptions.plist "$SECRETS_DIR/export.plist"
/usr/libexec/PlistBuddy -c "Add :teamID string $TEAM_ID" "$SECRETS_DIR/export.plist"
# -allowProvisioningUpdates: sertifikayı ve kayıtlı bütün telefonları içeren Ad Hoc profilini Xcode kendisi oluşturur.
xcodebuild -exportArchive -archivePath build/Bilge.xcarchive -exportPath build/adhoc \
  -exportOptionsPlist "$SECRETS_DIR/export.plist" -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY" \
  -authenticationKeyID "$(printf %s "$ASC_KEY_ID" | tr -d '[:space:]')" \
  -authenticationKeyIssuerID "$(printf %s "$ASC_ISSUER_ID" | tr -d '[:space:]')" > build/export.log 2>&1 \
  || { grep -iE "error|fail" build/export.log | sort -u | head -20; exit 1; }
mv build/adhoc/*.ipa build/Bilge.ipa

echo "== Denetim"
python3 scripts/imza_denetle.py build/Bilge.ipa "$BUNDLE_ID"
ls -lh build/Bilge.ipa
