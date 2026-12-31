#!/bin/bash
# Crea, una volta sola, la chiave con cui si firmano gli aggiornamenti di DiskWand.
#
# La chiave privata resta nel Portachiavi di questo Mac e non viene mai mostrata. Qui si scrive
# solo quella pubblica, da salvare nel repository. Rilanciarlo non cambia una chiave esistente.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

FILE="Scripts/update_public_key.txt"
swift package resolve >&2
TOOL=".build/artifacts/sparkle/Sparkle/bin/generate_keys"

if ! KEY="$("$TOOL" --account DiskWand -p 2>/dev/null)"; then
  # Con una chiave già pubblicata, una nuova bloccherebbe gli aggiornamenti delle app installate.
  if [ -s "$FILE" ]; then
    echo "Errore: $FILE esiste, ma la chiave privata non è in questo Portachiavi. Importa la copia di riserva: $TOOL --account DiskWand -f <file>" >&2
    exit 1
  fi
  "$TOOL" --account DiskWand > /dev/null
  KEY="$("$TOOL" --account DiskWand -p)"
fi
if [ -s "$FILE" ] && [ "$KEY" != "$(tr -d '[:space:]' < "$FILE")" ]; then
  echo "Errore: la chiave nel Portachiavi non corrisponde a $FILE" >&2
  exit 1
fi
printf '%s\n' "$KEY" > "$FILE"
echo "Chiave pubblica (si può condividere): $KEY"
