#!/bin/bash
# Prova aggiornamenti veri di dist/DiskWand.app, creata prima da publish_release.sh --prova:
# con un clic, automatico alla chiusura, e con uno zip manomesso che va rifiutato.
#
# Non tocca la DiskWand installata: usa copie temporanee con un altro identificatore, quindi con
# impostazioni proprie, una chiave usa e getta e un server raggiungibile solo da questo Mac.
# Il pulsante lo premi tu quando lo script lo chiede; nella CI lo preme lo script.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

ID="it.rpm2000.DiskWandProva"
PORT=8765
CI_RUN="${GITHUB_ACTIONS:-false}"

# Una build vecchia, magari senza Sparkle, non mostrerebbe mai il pulsante.
VERSION="$(sed -n '/^## \[[0-9]/{s/^## \[\([^]]*\)\].*/\1/p;q;}' CHANGELOG.md)"
BUILT="$(plutil -extract CFBundleShortVersionString raw dist/DiskWand.app/Contents/Info.plist 2>/dev/null || true)"
if [ "$BUILT" != "$VERSION" ] || [ ! -d dist/DiskWand.app/Contents/Frameworks/Sparkle.framework ]; then
  echo "dist/DiskWand.app manca o non è la $VERSION: lancia prima Scripts/publish_release.sh --prova" >&2
  exit 1
fi
if pgrep -x DiskWand > /dev/null; then
  echo "DiskWand è aperta: chiudila, anche dalla barra dei menù, e rilancia la prova" >&2
  exit 1
fi

# Il certificato delle Release, se c'è: così si controlla anche che i permessi restino validi.
IDENTITY="$(security find-identity -p codesigning | awk '/DiskWand Code Signing/ && !n++ {print $2}')"
IDENTITY="${IDENTITY:--}"
SIGN="$(find .build -path '*/artifacts/*/bin/sign_update' -not -path '*old_dsa*' | head -n 1)"
WORK="$(mktemp -d)"
mkdir -p "$WORK/feed" "$WORK/new"

cat > "$WORK/key.swift" <<'SWIFT'
import CryptoKit
import Foundation
let key = Curve25519.Signing.PrivateKey()
print(key.rawRepresentation.base64EncodedString(), key.publicKey.rawRepresentation.base64EncodedString())
SWIFT
read -r PRIVATE PUBLIC <<< "$(env -u SDKROOT swift "$WORK/key.swift")"
printf '%s' "$PRIVATE" > "$WORK/key"

# <app> <versione>
prepare() {
  local plist="$1/Contents/Info.plist"
  plutil -replace CFBundleIdentifier -string "$ID" "$plist"
  plutil -replace CFBundleVersion -string "$2" "$plist"
  plutil -replace CFBundleShortVersionString -string "$2" "$plist"
  plutil -replace SUPublicEDKey -string "$PUBLIC" "$plist"
  plutil -replace SUFeedURL -string "http://localhost:$PORT/appcast.xml" "$plist"
  plutil -replace NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true}' "$plist"
  codesign --force --sign "$IDENTITY" "$1"
}

version() { plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist" 2>/dev/null || true; }

# <secondi> <comando...>
wait_for() {
  local tries="$1"; shift
  while ! "$@"; do
    tries=$((tries - 1))
    [ "$tries" -gt 0 ] || return 1
    sleep 1
  done
}
updated() { [ "$(version)" = 99.0.0 ]; }
running() { pgrep -f "$APP/Contents/MacOS/DiskWand" > /dev/null; }
quit_app() { pkill -f "$WORK/run.*/Contents/MacOS/DiskWand" || true; }
stopped() { ! running; }
downloaded() { grep -q 'GET /DiskWand.app.zip' "$WORK/server.log"; }
prepared() { pgrep -f "Autoupdate .*$ID" > /dev/null; }

# <click|dump>: preme il pulsante, oppure elenca i controlli della finestra.
buttons() {
  osascript - "$1" <<'APPLESCRIPT'
on run argv
  set output to ""
  tell application "System Events" to tell process "DiskWand"
    -- Prima in una variabile: altrimenti ogni passo del ciclo rilegge tutta la finestra.
    set elements to entire contents of window 1
    repeat with e in elements
      set identifier to ""
      try
        set identifier to value of attribute "AXIdentifier" of e as text
      end try
      if item 1 of argv is "dump" then
        try
          set output to output & (role of e) & " | " & (name of e as text) & " | " & (description of e as text) & " | " & identifier & linefeed
        end try
      else if identifier is "appupdate.install" then
        click e
        return "clicked"
      end if
    end repeat
  end tell
  return output
end run
APPLESCRIPT
}
clicked() { [ "$(buttons click 2>/dev/null)" = clicked ]; }

# Nella CI preme il pulsante; su un Mac aspetta che lo faccia la persona.
click_update() {
  if [ "$CI_RUN" = true ]; then
    wait_for 40 clicked || fail "Il pulsante di aggiornamento non è comparso"
  else
    echo ">>> Nella finestra di DiskWand appena aperta premi \"Update and relaunch\" (hai 2 minuti)"
  fi
  wait_for 120 downloaded || fail "Lo zip non è stato scaricato"
}

fail() {
  echo "Errore: $1"
  echo "Versione installata: $(version)"
  cat "$WORK/server.log"
  [ "$CI_RUN" != true ] || buttons dump 2>&1 | head -n 80 || true
  log show --last 3m --style compact --predicate 'process == "DiskWand" OR process == "Autoupdate" OR process == "Updater"' \
    | grep -i 'sparkle\|aggiornament' | tail -n 60 || true
  exit 1
}

# <installazione automatica>: riparte dalla versione vecchia, in una cartella nuova e senza preferenze.
start_old() {
  quit_app
  sleep 1
  defaults delete "$ID" 2>/dev/null || true
  defaults write "$ID" SUAutomaticallyUpdate -bool "$1"
  APP="$(mktemp -d "$WORK/run.XXXXXX")/DiskWand.app"
  ditto dist/DiskWand.app "$APP"
  prepare "$APP" 0.0.1
  codesign --display -r - "$APP" 2>/dev/null | sed -n 's/^.*designated => //p' > "$WORK/old.req"
  : > "$WORK/server.log"
  open "$APP"
}

ditto dist/DiskWand.app "$WORK/new/DiskWand.app"
prepare "$WORK/new/DiskWand.app" 99.0.0
ZIP="$WORK/feed/DiskWand.app.zip"
ditto -c -k --sequesterRsrc --keepParent "$WORK/new/DiskWand.app" "$ZIP"
BUNDLE_ID="$ID" Scripts/make_appcast.sh "$ZIP" 99.0.0 "http://localhost:$PORT/DiskWand.app.zip" "$WORK/feed/appcast.xml" "$SIGN" --ed-key-file "$WORK/key"

touch "$WORK/server.log"
python3 -u -m http.server "$PORT" --bind 127.0.0.1 --directory "$WORK/feed" >> "$WORK/server.log" 2>&1 &
SERVER=$!
trap 'kill $SERVER; quit_app; defaults delete "$ID" 2>/dev/null || true' EXIT

echo "== Con un clic"
start_old false
click_update
wait_for 60 updated || fail "L'app non è stata sostituita"
wait_for 30 running || fail "L'app non è ripartita"
codesign --verify --deep --strict "$APP"
# macOS lega i permessi a questo requisito: se la nuova versione lo rispetta, restano validi.
if [ "$IDENTITY" != - ]; then
  codesign --verify -R "$WORK/old.req" "$APP" || fail "Per macOS la nuova versione è un'altra app"
else
  echo "Certificato assente: non controllo che i permessi restino validi"
fi

echo "== Automatico, alla chiusura"
echo ">>> Non premere nulla, anche se compare il pulsante: lo script chiude l'app da solo"
start_old true
wait_for 40 downloaded || fail "Lo zip non è stato scaricato"
wait_for 40 prepared || fail "L'installazione non è stata preparata"
sleep 10
running || fail "L'app si è chiusa da sola"
if updated; then fail "L'app è stata sostituita prima della chiusura (se hai premuto il pulsante, ripeti la prova)"; fi
quit_app
wait_for 30 stopped || fail "L'app non si è chiusa"
wait_for 60 updated || fail "L'app non è stata sostituita alla chiusura"

echo "== Zip manomesso"
[ "$CI_RUN" = true ] || echo ">>> Questa volta, dopo il clic, DiskWand deve mostrare un errore"
printf 'X' | dd of="$ZIP" bs=1 seek=2000 conv=notrunc 2>/dev/null
start_old false
click_update
sleep 20
[ "$(version)" = 0.0.1 ] || fail "Lo zip manomesso è stato installato"
running || fail "L'app si è chiusa"

echo "Aggiornamenti corretti"
