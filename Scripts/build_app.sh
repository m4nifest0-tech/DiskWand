#!/bin/bash
# Compila DiskWand e lo impacchetta in un vero bundle .app (senza Xcode).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

CONFIG="release"
APP_NAME="DiskWand"
# Resta quello di quando l'app si chiamava PuliziaMac: cambiandolo, macOS la tratterebbe come
# un'app nuova e si perderebbero impostazioni, statistiche e registro di Ripristina.
BUNDLE_ID="it.rpm2000.PuliziaMac"
# publish_release.sh usa una cartella diversa per ogni SDK: i file compilati non si mescolano.
SCRATCH_DIR="${SCRATCH_DIR:-$ROOT_DIR/.build}"
BUILD_DIR="$SCRATCH_DIR/$CONFIG"
APP_BUNDLE="$ROOT_DIR/dist/$APP_NAME.app"
# "-" è la firma ad hoc, che cambia a ogni build: a ogni versione macOS vede un'app nuova e
# azzera Accesso completo al disco. Per le Release publish_release.sh passa un certificato fisso.
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

# Chiave pubblica con cui l'app verifica gli aggiornamenti (vedi publish_release.sh). Senza,
# l'app funziona ma non si aggiorna da sola.
PUBLIC_KEY_FILE="$ROOT_DIR/Scripts/update_public_key.txt"
UPDATE_KEYS=""
if [ -s "$PUBLIC_KEY_FILE" ]; then
  PUBLIC_KEY="$(tr -d '[:space:]' < "$PUBLIC_KEY_FILE")"
  if ! [[ "$PUBLIC_KEY" =~ ^[A-Za-z0-9+/]{43}=$ ]]; then
    echo "Errore: $PUBLIC_KEY_FILE non contiene una chiave pubblica EdDSA valida" >&2
    exit 1
  fi
  UPDATE_KEYS="<key>SUPublicEDKey</key>
    <string>$PUBLIC_KEY</string>"
else
  echo "Attenzione: manca $PUBLIC_KEY_FILE, l'app non potrà aggiornarsi da sola" >&2
fi

# La versione del bundle è quella dell'ultima release nel CHANGELOG ("## [X.Y.Z] - data"):
# la sezione "Non rilasciato" viene saltata.
VERSION="$(sed -n '/^## \[[0-9]/{s/^## \[\([^]]*\)\].*/\1/p;q;}' "$ROOT_DIR/CHANGELOG.md")"
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Errore: nessuna versione X.Y.Z valida in cima al CHANGELOG.md (trovato: '$VERSION')" >&2
  exit 1
fi
echo "==> Versione $VERSION"

echo "==> swift build -c $CONFIG"
swift build -c "$CONFIG" --scratch-path "$SCRATCH_DIR"

echo "==> Assemblo $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

FRAMEWORK="$APP_BUNDLE/Contents/Frameworks/Sparkle.framework"
mkdir -p "$APP_BUNDLE/Contents/Frameworks"
ditto "$BUILD_DIR/Sparkle.framework" "$FRAMEWORK"
# La licenza MIT di Sparkle chiede di distribuirne il testo.
cp "$SCRATCH_DIR/artifacts/sparkle/Sparkle/LICENSE" "$APP_BUNDLE/Contents/Resources/Sparkle-LICENSE.txt"

# macOS sceglie aspetto e comportamenti dell'app dalla versione dell'SDK scritta
# nell'eseguibile. Swift 6.4 con SDKROOT vi scrive invece la versione minima di macOS (14.0):
# qui si riporta quella dell'SDK usato davvero. Va fatto prima della firma.
BINARY="$APP_BUNDLE/Contents/MacOS/$APP_NAME"
SDK_PATH="${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}"
SDK_VERSION="$(xcrun --sdk "$SDK_PATH" --show-sdk-version)"
LINKED="$(otool -l "$BINARY" | awk '$1 == "minos" {m=$2} $1 == "sdk" {print m, $2; exit}')"
MIN_VERSION="${LINKED% *}"
echo "==> SDK $SDK_VERSION (scritto dal linker: ${LINKED#* }), macOS minimo $MIN_VERSION"
vtool -set-build-version macos "$MIN_VERSION" "$SDK_VERSION" -replace -output "$BINARY.nuovo" "$BINARY"
cat "$BINARY.nuovo" > "$BINARY"
rm "$BINARY.nuovo"

if [ -f "$ROOT_DIR/Sources/DiskWand/Resources/AppIcon.icns" ]; then
  cp "$ROOT_DIR/Sources/DiskWand/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

# Logo per l'intestazione del PDF esportato (opzionale: l'export funziona anche senza).
if [ -f "$ROOT_DIR/Sources/DiskWand/Resources/Logo.jpeg" ]; then
  cp "$ROOT_DIR/Sources/DiskWand/Resources/Logo.jpeg" "$APP_BUNDLE/Contents/Resources/Logo.jpeg"
fi

# JetBrains Mono (SIL OFL 1.1): la licenza va distribuita insieme ai font.
cp -R "$ROOT_DIR/Sources/DiskWand/Resources/Fonts" "$APP_BUNDLE/Contents/Resources/Fonts"

# Colore di selezione e focus dell'app, per chi in macOS ha l'accento "Multicolore". Si
# rigenera da Assets.xcassets con actool, che è solo in Xcode: per questo è nel repository.
cp "$ROOT_DIR/Sources/DiskWand/Resources/Assets.car" "$APP_BUNDLE/Contents/Resources/Assets.car"

cat > "$APP_BUNDLE/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>ATSApplicationFontsPath</key>
    <string>Fonts</string>
    <key>NSAccentColorName</key>
    <string>AccentColor</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <!-- Mantiene l'aspetto di macOS 15. Vale solo compilando con l'SDK 26: dal 27 è ignorata. -->
    <key>UIDesignRequiresCompatibility</key>
    <true/>
    <!-- Motivo mostrato da macOS quando chiede l'accesso a queste cartelle. -->
    <key>NSDesktopFolderUsageDescription</key>
    <string>DiskWand scans this folder to find files you can clean up. Nothing is removed without your confirmation.</string>
    <key>NSDocumentsFolderUsageDescription</key>
    <string>DiskWand scans this folder to find files you can clean up. Nothing is removed without your confirmation.</string>
    <key>NSDownloadsFolderUsageDescription</key>
    <string>DiskWand scans this folder to find installers and other files you can clean up. Nothing is removed without your confirmation.</string>
    <key>NSRemovableVolumesUsageDescription</key>
    <string>DiskWand scans this disk to find files you can clean up. Nothing is removed without your confirmation.</string>
    <key>NSNetworkVolumesUsageDescription</key>
    <string>DiskWand scans this disk to find files you can clean up. Nothing is removed without your confirmation.</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <!-- Aggiornamenti: elenco delle versioni e zip devono avere la firma EdDSA di chi pubblica,
         controllata prima di aprire lo zip. -->
    <key>SUFeedURL</key>
    <string>https://github.com/m4nifest0-tech/DiskWand/releases/latest/download/appcast.xml</string>
    <key>SUEnableAutomaticChecks</key>
    <true/>
    <key>SUVerifyUpdateBeforeExtraction</key>
    <true/>
    <key>SURequireSignedFeed</key>
    <true/>
    <key>SURequireFeedBundleIdentifier</key>
    <true/>
    <key>SUAllowsPackageUpdates</key>
    <false/>
    $UPDATE_KEYS
</dict>
</plist>
PLIST

echo "==> Firma ($([ "$SIGN_IDENTITY" = - ] && echo "ad hoc" || echo "certificato $SIGN_IDENTITY"))"
# Dall'interno verso l'esterno: la firma dell'app copre quella del framework.
for item in "$FRAMEWORK"/Versions/B/XPCServices/*.xpc "$FRAMEWORK/Versions/B/Autoupdate" \
  "$FRAMEWORK/Versions/B/Updater.app" "$FRAMEWORK" "$APP_BUNDLE"; do
  codesign --force --sign "$SIGN_IDENTITY" "$item"
done

echo "==> Comprimo per la release"
ZIP_PATH="$ROOT_DIR/dist/$APP_NAME.app.zip"
rm -f "$ZIP_PATH"
(cd "$ROOT_DIR/dist" && ditto -c -k --sequesterRsrc --keepParent "$APP_NAME.app" "$APP_NAME.app.zip")

echo "==> Fatto: $APP_BUNDLE"
echo "Avvia con: open \"$APP_BUNDLE\""
echo "Asset per la release: $ZIP_PATH"
