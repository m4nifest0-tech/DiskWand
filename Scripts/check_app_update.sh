#!/bin/bash
# Prova in CI aggiornamenti veri di dist/DiskWand.app, con una chiave usa e getta e un server
# locale: con un clic, automatico alla chiusura, e con uno zip manomesso che va rifiutato.
#
# Chiude DiskWand e ne azzera le preferenze: gira solo sulle macchine di GitHub.
set -euo pipefail
[ "${GITHUB_ACTIONS:-}" = true ] || { echo "Solo in CI: azzera le preferenze di DiskWand" >&2; exit 1; }
cd "$(dirname "${BASH_SOURCE[0]}")/.."

ID="it.rpm2000.PuliziaMac"
PORT=8765
# Lo stesso certificato temporaneo usato dalla CI per compilare l'app.
IDENTITY="$(security find-identity -p codesigning | awk '/DiskWand Code Signing/ {print $2; exit}')"
[ -n "$IDENTITY" ] || { echo "Manca il certificato di prova" >&2; exit 1; }
SIGN="$(find .build -path '*/artifacts/*/bin/sign_update' -not -path '*old_dsa*' | head -n 1)"
WORK="$(mktemp -d)"
mkdir -p "$WORK/feed" "$WORK/new" screenshot

cat > "$WORK/key.swift" <<'SWIFT'
import CryptoKit
import Foundation
let key = Curve25519.Signing.PrivateKey()
print(key.rawRepresentation.base64EncodedString(), key.publicKey.rawRepresentation.base64EncodedString())
SWIFT
read -r PRIVATE PUBLIC <<< "$(swift "$WORK/key.swift")"
printf '%s' "$PRIVATE" > "$WORK/key"

# <app> <versione>
prepare() {
  local plist="$1/Contents/Info.plist"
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
running() { pgrep -x DiskWand > /dev/null; }
stopped() { ! running; }
downloaded() { grep -q 'GET /DiskWand.app.zip' "$WORK/server.log"; }
prepared() { pgrep -x Autoupdate > /dev/null; }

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

fail() {
  echo "::error::$1"
  echo "Versione installata: $(version)"
  cat "$WORK/server.log"
  buttons dump 2>&1 | head -n 80 || true
  screencapture -x screenshot/aggiornamento.png || true
  log show --last 3m --style compact --predicate 'process == "DiskWand" OR process == "Autoupdate" OR process == "Updater"' \
    | grep -i 'sparkle\|aggiornament' | tail -n 60 || true
  exit 1
}

# <installazione automatica>: riparte dalla versione vecchia, in una cartella nuova e senza preferenze.
start_old() {
  pkill -x DiskWand || true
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
Scripts/make_appcast.sh "$ZIP" 99.0.0 "http://localhost:$PORT/DiskWand.app.zip" "$WORK/feed/appcast.xml" "$SIGN" --ed-key-file "$WORK/key"

touch "$WORK/server.log"
python3 -u -m http.server "$PORT" --bind 127.0.0.1 --directory "$WORK/feed" >> "$WORK/server.log" 2>&1 &
SERVER=$!
trap 'kill $SERVER; pkill -x DiskWand || true; defaults delete "$ID" 2>/dev/null || true' EXIT

echo "== Con un clic"
start_old false
wait_for 40 clicked || fail "Il pulsante di aggiornamento non è comparso"
wait_for 60 updated || fail "L'app non è stata sostituita"
wait_for 30 running || fail "L'app non è ripartita"
codesign --verify --deep --strict "$APP"
# macOS lega i permessi a questo requisito: se la nuova versione lo rispetta, restano validi.
codesign --verify -R "$WORK/old.req" "$APP" || fail "Per macOS la nuova versione è un'altra app"

echo "== Automatico, alla chiusura"
start_old true
wait_for 40 downloaded || fail "Lo zip non è stato scaricato"
wait_for 40 prepared || fail "L'installazione non è stata preparata"
sleep 10
running || fail "L'app si è chiusa da sola"
if updated; then fail "L'app è stata sostituita prima della chiusura"; fi
osascript -e "tell application id \"$ID\" to quit"
wait_for 30 stopped || fail "L'app non si è chiusa"
wait_for 60 updated || fail "L'app non è stata sostituita alla chiusura"

echo "== Zip manomesso"
printf 'X' | dd of="$ZIP" bs=1 seek=2000 conv=notrunc 2>/dev/null
start_old false
wait_for 40 clicked || fail "Il pulsante di aggiornamento non è comparso"
wait_for 40 downloaded || fail "Lo zip non è stato scaricato"
sleep 20
[ "$(version)" = 0.0.1 ] || fail "Lo zip manomesso è stato installato"
running || fail "L'app si è chiusa"

echo "Aggiornamenti corretti"
