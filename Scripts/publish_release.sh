#!/bin/bash
# Prova, compila e pubblica una release di DiskWand da questo Mac.
#
#   Scripts/publish_release.sh --prova   test e build, senza pubblicare nulla
#   Scripts/publish_release.sh           come sopra, poi chiede conferma e pubblica
#
# La versione è quella in cima al CHANGELOG. La Release esce come Latest, con il tag vX.Y.Z
# creato da GitHub sul commit compilato: non serve creare tag a mano.
#
# Zip ed elenco delle versioni (appcast.xml) vengono firmati con la chiave EdDSA nel Portachiavi
# di questo Mac: le app installate accettano solo aggiornamenti con quella firma. La chiave si
# crea una volta sola con Scripts/create_update_key.sh.
# Compatibile con la bash 3.2 di macOS.
set -euo pipefail

REPO="m4nifest0-tech/DiskWand"
# Con l'SDK 27 macOS ignora UIDesignRequiresCompatibility e l'app cambierebbe aspetto.
SDK_MAJOR=26
# Chiave EdDSA degli aggiornamenti nel Portachiavi.
KEY_ACCOUNT="DiskWand"
# Certificato creato da create_signing_identity.sh, con la chiave solo nel Portachiavi.
CERT_NAME="${CERT_NAME:-DiskWand Code Signing}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

fail() { echo "Errore: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

# Warning e dettagli vanno in un file: a schermo restano i passaggi e, se fallisce, gli errori.
quiet() {
  local log="$1"; shift
  if ! "$@" > "$log" 2>&1; then
    grep -E 'error:|✘|^Errore' "$log" | sort -u | head -n 30 >&2 || true
    echo "--- ultime righe" >&2
    tail -n 15 "$log" >&2
    fail "passaggio non riuscito. Output completo: $log"
  fi
}

PUBLISH=true
case "${1:-}" in
  "") ;;
  --prova) PUBLISH=false ;;
  *) echo "Uso: Scripts/publish_release.sh [--prova]" >&2; exit 2 ;;
esac

step "Controllo i prerequisiti"
[ "$(uname -s)-$(uname -m)" = Darwin-arm64 ] || fail "serve un Mac con Apple Silicon"
DEVELOPER="$(xcode-select -p 2>/dev/null)" || fail "mancano le Command Line Tools: xcode-select --install"

# L'SDK più recente della serie scelta: prima quelli degli strumenti attivi, poi le Command Line Tools.
SDK=""
for dir in "$DEVELOPER/SDKs" "$DEVELOPER/Platforms/MacOSX.platform/Developer/SDKs" /Library/Developer/CommandLineTools/SDKs; do
  SDK="$(ls -d "$dir/MacOSX$SDK_MAJOR".*.sdk 2>/dev/null | sort -V | tail -n 1 || true)"
  [ -z "$SDK" ] || break
done
[ -n "$SDK" ] || fail "manca l'SDK di macOS $SDK_MAJOR. Un aggiornamento delle Command Line Tools può averlo tolto:
scarica le Command Line Tools for Xcode $SDK_MAJOR da https://developer.apple.com/download/all/"
export SDKROOT="$SDK"
SCRATCH_DIR="$ROOT_DIR/.build/$(basename "$SDK" .sdk)"
export SCRATCH_DIR
echo "SDK: $SDK"
swift --version 2>&1 | sed -n 1p

# Con un certificato fisso macOS riconosce DiskWand da una versione all'altra e conserva
# Accesso completo al disco. Senza, ogni aggiornamento obbligherebbe a concederlo di nuovo.
HASHES="$(security find-identity -p codesigning | awk -v name="\"$CERT_NAME\"" 'index($0, name) {print $2}' | sort -u)"
case "$(grep -c . <<< "$HASHES" || true)" in
  1) SIGN_IDENTITY="$HASHES"; echo "Certificato: $CERT_NAME ($HASHES)" ;;
  0) $PUBLISH && fail "manca il certificato \"$CERT_NAME\": Scripts/create_signing_identity.sh, oppure ripristina la sua copia .p12"
     SIGN_IDENTITY="-"; echo "Certificato: assente, firma ad hoc (basta solo per --prova)" ;;
  *) fail "ci sono più certificati \"$CERT_NAME\" nel Portachiavi: tieni solo quello usato per le Release" ;;
esac
export SIGN_IDENTITY
mkdir -p dist
# Subito, e non dopo minuti di test e build: se macOS non lascia usare la chiave si vede qui.
if [ "$SIGN_IDENTITY" != - ]; then
  cp /usr/bin/true dist/prova-firma
  if ! codesign --force --sign "$SIGN_IDENTITY" dist/prova-firma 2> dist/prova-firma.log; then
    cat dist/prova-firma.log >&2
    fail "macOS non lascia usare la chiave del certificato. Autorizza codesign, con la password del portachiavi:
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -l \"$CERT_NAME\" ~/Library/Keychains/login.keychain-db > /dev/null"
  fi
  rm -f dist/prova-firma dist/prova-firma.log
fi

VERSION="$(sed -n '/^## \[[0-9]/{s/^## \[\([^]]*\)\].*/\1/p;q;}' CHANGELOG.md)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "nessuna versione X.Y.Z in cima al CHANGELOG.md (trovato: '$VERSION')"
TAG="v$VERSION"
echo "Versione: $VERSION"

# Ripetuto subito prima di pubblicare: test e build durano minuti e main può cambiare.
check_publishable() {
  [ -z "$(git status --porcelain)" ] || fail "ci sono modifiche non salvate in un commit: vedi git status"
  local remote releases refs
  remote="$(git ls-remote "https://github.com/$REPO.git" refs/heads/main | cut -f 1)"
  [ -n "$remote" ] || fail "non riesco a leggere main da GitHub"
  [ "$(git rev-parse HEAD)" = "$remote" ] || fail "il commit locale non è l'ultimo di main: git switch main && git pull"
  releases="$(gh api --paginate "repos/$REPO/releases?per_page=100" --jq '.[] | .tag_name')" || fail "non riesco a leggere le Release da GitHub"
  if grep -qxF "$TAG" <<< "$releases"; then fail "$TAG è già su GitHub, pubblicata o in bozza: aggiungi una nuova versione al CHANGELOG"; fi
  refs="$(git ls-remote "https://github.com/$REPO.git" "refs/tags/$TAG")" || fail "non riesco a leggere i tag da GitHub"
  [ -z "$refs" ] || fail "il tag $TAG esiste già su GitHub"
}

NOTES="$(awk -v head="## [$VERSION]" 'index($0, head) == 1 {on=1; next} on && /^## \[/ {exit} on' CHANGELOG.md)"
if $PUBLISH; then
  command -v gh >/dev/null || fail "manca gh: brew install gh"
  gh auth status --hostname github.com >/dev/null 2>&1 || fail "gh non ha accesso a GitHub: gh auth login"
  grep -q '[^[:space:]]' <<< "$NOTES" || fail "nessuna nota nel CHANGELOG per la versione $VERSION"
  [ -s Scripts/update_public_key.txt ] || fail "manca la chiave per firmare gli aggiornamenti: Scripts/create_update_key.sh"
  check_publishable
fi

# RealTrashTests usa il Cestino vero, quindi qui non gira mai: lo prova la CI.
step "Test (la prima volta richiede qualche minuto)"
quiet "$ROOT_DIR/dist/test.log" env -u GITHUB_ACTIONS swift test --scratch-path "$SCRATCH_DIR" --skip RealTrashTests
grep -E 'Test run with' "$ROOT_DIR/dist/test.log" | tail -n 1 || true

step "Build"
quiet "$ROOT_DIR/dist/build.log" Scripts/build_app.sh
grep '^==> SDK' "$ROOT_DIR/dist/build.log" || true

# Controlla l'app estratta dallo zip, cioè ciò che viene davvero distribuito.
step "Verifico lo zip"
ZIP="$ROOT_DIR/dist/DiskWand.app.zip"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ditto -x -k "$ZIP" "$TMP"
APP="$TMP/DiskWand.app"
codesign --verify --deep --strict "$APP" || fail "firma non valida"
if [ "$SIGN_IDENTITY" != - ]; then
  REQUIREMENT="$(codesign --display -r - "$APP" 2>/dev/null)"
  if ! grep -q certificate <<< "$REQUIREMENT" || grep -q cdhash <<< "$REQUIREMENT"; then
    fail "la firma non è legata al certificato: $REQUIREMENT"
  fi
fi
[ "$(lipo -archs "$APP/Contents/MacOS/DiskWand")" = arm64 ] || fail "l'eseguibile non è arm64"
BUILT="$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
[ "$BUILT" = "$VERSION" ] || fail "il bundle dichiara la versione $BUILT invece di $VERSION"
BUILT_SDK="$(otool -l "$APP/Contents/MacOS/DiskWand" | awk '$1 == "sdk" {print $2; exit}')"
[ "${BUILT_SDK%%.*}" = "$SDK_MAJOR" ] || fail "l'app dichiara l'SDK '$BUILT_SDK' invece del $SDK_MAJOR"
[ "$(plutil -extract UIDesignRequiresCompatibility raw "$APP/Contents/Info.plist")" = true ] || fail "manca UIDesignRequiresCompatibility nell'Info.plist"
SHA="$(shasum -a 256 "$ZIP" | cut -d ' ' -f 1)"
echo "Firma, architettura, versione $BUILT e SDK $BUILT_SDK corretti"

# Prima della conferma: se manca la chiave, o è un'altra, le app installate rifiuterebbero tutto.
APPCAST="$TMP/appcast.xml"
if $PUBLISH; then
  step "Firmo l'aggiornamento (macOS può chiederti l'accesso al Portachiavi)"
  TOOLS="$SCRATCH_DIR/artifacts/sparkle/Sparkle/bin"
  KEY="$("$TOOLS/generate_keys" --account "$KEY_ACCOUNT" -p)" || fail "la chiave di firma non è nel Portachiavi di questo Mac"
  [ "$KEY" = "$(plutil -extract SUPublicEDKey raw "$APP/Contents/Info.plist")" ] || fail "la chiave nel Portachiavi non è quella dell'app"
  Scripts/make_appcast.sh "$ZIP" "$VERSION" "https://github.com/$REPO/releases/download/$TAG/DiskWand.app.zip" \
    "$APPCAST" "$TOOLS/sign_update" --account "$KEY_ACCOUNT"
fi

echo
echo "Per provare l'app, chiudi quella già aperta e poi: open \"$ROOT_DIR/dist/DiskWand.app\""
if ! $PUBLISH; then
  echo "Prova finita: non ho pubblicato nulla."
  exit 0
fi

echo
echo "Sto per pubblicare DiskWand $VERSION come Latest su $REPO, dal commit $(git rev-parse --short HEAD)."
printf 'Scrivi %s per confermare: ' "$VERSION"
read -r answer || answer=""
[ "$answer" = "$VERSION" ] || fail "pubblicazione annullata, non è cambiato nulla"
check_publishable
[ "$(shasum -a 256 "$ZIP" | cut -d ' ' -f 1)" = "$SHA" ] || fail "lo zip è cambiato dopo la verifica"

step "Pubblico $TAG"
printf '%s\n' "$NOTES" > "$TMP/note.md"
gh release create "$TAG" "$ZIP" "$APPCAST" --repo "$REPO" --target "$(git rev-parse HEAD)" --latest \
  --title "DiskWand $VERSION" --notes-file "$TMP/note.md"

LATEST="$(gh api "repos/$REPO/releases/latest" --jq .tag_name)"
[ "$LATEST" = "$TAG" ] || fail "la Release è stata creata, ma su GitHub la Latest risulta $LATEST: controlla la pagina delle Release"
echo "Pubblicata: https://github.com/$REPO/releases/tag/$TAG"
