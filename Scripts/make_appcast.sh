#!/bin/bash
# Firma uno zip di DiskWand e scrive l'elenco delle versioni letto dall'app, firmato anch'esso.
#
#   Scripts/make_appcast.sh <zip> <versione> <indirizzo dello zip> <appcast.xml> <sign_update> [opzioni della chiave]
set -euo pipefail

ZIP="$1" VERSION="$2" URL="$3" OUT="$4" SIGN="$5"
shift 5

SIGNATURE="$("$SIGN" "$@" -p "$ZIP")"
[[ "$SIGNATURE" =~ ^[A-Za-z0-9+/]{86}==$ ]] || { echo "Errore: lo zip non è stato firmato: $SIGNATURE" >&2; exit 1; }
LENGTH="$(wc -c < "$ZIP" | tr -d ' ')"

cat > "$OUT" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
    <channel>
        <title>DiskWand</title>
        <sparkle:bundleIdentifier>${BUNDLE_ID:-it.rpm2000.PuliziaMac}</sparkle:bundleIdentifier>
        <item>
            <title>DiskWand $VERSION</title>
            <sparkle:version>$VERSION</sparkle:version>
            <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
            <sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
            <sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
            <enclosure url="$URL" length="$LENGTH" type="application/octet-stream" sparkle:edSignature="$SIGNATURE" />
        </item>
    </channel>
</rss>
XML
"$SIGN" "$@" "$OUT"
"$SIGN" "$@" --verify "$OUT"
"$SIGN" "$@" --verify "$ZIP" "$SIGNATURE"
