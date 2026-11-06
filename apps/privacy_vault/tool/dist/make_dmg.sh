#!/usr/bin/env bash
# Builds a distributable DMG for direct (website) download.
#
#   tool/dist/make_dmg.sh            # ad-hoc signed (no Apple Developer ID yet)
#   SIGN_ID="Developer ID Application: NAME (TEAMID)" NOTARY_PROFILE=pv \
#     tool/dist/make_dmg.sh          # signed + notarized (once enrolled)
#
# Output: build/dist/PrivacyVault-<version>.dmg and .sha256
set -euo pipefail
cd "$(dirname "$0")/../.."

APP_NAME="Privacy Vault"
VERSION=$(grep '^version:' pubspec.yaml | sed -E 's/version: *([^+]+).*/\1/')
OUT=build/dist
DMG="$OUT/PrivacyVault-$VERSION.dmg"
APP="build/macos/Build/Products/Release/$APP_NAME.app"

if [[ "${SKIP_BUILD:-0}" != 1 ]]; then
  RUBYOPT=-rlogger flutter build macos --release
fi

if [[ -n "${SIGN_ID:-}" ]]; then
  echo "Signing with Developer ID + hardened runtime"
  codesign --force --deep --options runtime --timestamp \
    --entitlements macos/Runner/Release.entitlements --sign "$SIGN_ID" "$APP"
else
  echo "No SIGN_ID: keeping Flutter's ad-hoc signature (users must allow the app in"
  echo "System Settings > Privacy & Security on first launch)."
fi
codesign --verify --deep --strict "$APP"

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
cp tool/dist/INSTALL.txt "$STAGE/How to install (Huong dan cai dat).txt"

mkdir -p "$OUT"
rm -f "$DMG"
hdiutil create -volname "$APP_NAME $VERSION" -srcfolder "$STAGE" -fs HFS+ \
  -format UDZO -imagekey zlib-level=9 -ov "$DMG" >/dev/null

if [[ -n "${SIGN_ID:-}" ]]; then
  codesign --sign "$SIGN_ID" --timestamp "$DMG"
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
  fi
fi

(cd "$OUT" && shasum -a 256 "$(basename "$DMG")" > "$(basename "$DMG").sha256")
echo "Created $DMG"
cat "$DMG.sha256"
