#!/bin/bash
# Crea, una volta sola, il certificato autofirmato con cui si firmano le Release di DiskWand.
#
# macOS lega Accesso completo al disco alla firma dell'app: finché le versioni sono firmate con
# lo stesso certificato, aggiornando il permesso resta. Se il certificato si perde o cambia,
# tutti dovranno concederlo di nuovo: conservane una copia, come indicato alla fine.
#
# Non sostituisce il Developer ID di Apple: l'avviso al primo avvio resta.
# La chiave privata resta nel Portachiavi e non va mai messa nel repository.
# Compatibile con la bash 3.2 di macOS.
set -euo pipefail

# Usa sempre LibreSSL di macOS: il Portachiavi non legge i .p12 di OpenSSL 3 con le opzioni predefinite.
OPENSSL=/usr/bin/openssl
CERT_NAME="${CERT_NAME:-DiskWand Code Signing}"

fail() { echo "Errore: $*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || fail "serve un Mac"
# KEYCHAIN serve alla CI, che usa un portachiavi temporaneo.
KEYCHAIN="${KEYCHAIN:-$(security default-keychain -d user | sed 's/^[[:space:]]*"//; s/"[[:space:]]*$//')}"
[ -f "$KEYCHAIN" ] || fail "portachiavi non trovato: $KEYCHAIN"

# Permette a codesign di usare la chiave: senza, "Consenti sempre" non basta e macOS chiede la
# password a ogni firma. La password la chiede il comando security, non passa da qui.
#
# security sceglie la chiave solo per nome, e importandola macOS non le dà quello del certificato
# (di solito "Imported Private Key"). Il nome si ricava dall'impronta della chiave pubblica e, se
# lo ha anche un'altra chiave, ci si ferma: si cambierebbero i permessi di entrambe.
authorize() {
  local id labels label
  id="$(security find-certificate -c "$CERT_NAME" -p "$KEYCHAIN" | "$OPENSSL" x509 -noout -pubkey \
    | "$OPENSSL" rsa -pubin -RSAPublicKey_out -outform DER 2>/dev/null | "$OPENSSL" dgst -sha1 | awk '{print toupper($NF)}')"
  # Una riga per chiave privata: impronta e nome.
  labels="$(security dump-keychain "$KEYCHAIN" | awk '
    function out() { if (key) print id "\t" label; key = 0 }
    /^keychain:/ { out() }
    /^class:/ { key = ($2 == "0x00000010"); id = label = "" }
    key && $1 == "0x00000001" { label = $0; sub(/^[^=]*="/, "", label); sub(/"[[:space:]]*$/, "", label) }
    key && $1 == "0x00000006" { id = $0; sub(/^[^=]*=0x/, "", id); sub(/[^0-9A-Fa-f].*$/, "", id); id = toupper(id) }
    END { out() }')"
  label="$(awk -F '\t' -v id="$id" '$1 == id {print $2}' <<< "$labels")"
  [ -n "$label" ] || fail "non trovo la chiave privata di \"$CERT_NAME\" in $KEYCHAIN"
  [ "$(cut -f 2 <<< "$labels" | grep -cxF "$label")" = 1 ] || fail "più chiavi si chiamano \"$label\".
In Accesso Portachiavi, \"I miei certificati\", apri \"$CERT_NAME\", fai doppio clic sulla chiave, cambiale nome
in \"$CERT_NAME\" e rilancia: Scripts/create_signing_identity.sh --autorizza"
  echo "Scrivi la password del portachiavi, di solito quella del Mac:"
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -l "$label" "$KEYCHAIN" > /dev/null \
    || fail "autorizzazione non riuscita. Per ripeterla: Scripts/create_signing_identity.sh --autorizza"
  echo "codesign può usare la chiave di \"$CERT_NAME\""
}

case "${1:-}" in
  "") ;;
  --autorizza) authorize; exit 0 ;;
  *) echo "Uso: Scripts/create_signing_identity.sh [--autorizza]" >&2; exit 2 ;;
esac

if security find-certificate -a -c "$CERT_NAME" 2>/dev/null | grep -q .; then
  fail "nel Portachiavi c'è già un certificato \"$CERT_NAME\": usa quello, crearne un altro farebbe perdere i permessi"
fi

umask 077
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/cert.conf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $CERT_NAME
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONF

"$OPENSSL" req -x509 -newkey rsa:3072 -sha256 -nodes -days 7300 -config "$TMP/cert.conf" \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
# Password usa e getta: protegge solo il file temporaneo, cancellato all'uscita.
P12_PASSWORD="$("$OPENSSL" rand -hex 24)"
export P12_PASSWORD
"$OPENSSL" pkcs12 -export -name "$CERT_NAME" -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
  -out "$TMP/identity.p12" -passout env:P12_PASSWORD
# Solo codesign può usare la chiave, dopo la conferma chiesta da macOS.
security import "$TMP/identity.p12" -k "$KEYCHAIN" -f pkcs12 -P "$P12_PASSWORD" -T /usr/bin/codesign > /dev/null

security find-identity -p codesigning "$KEYCHAIN" | grep -qF "\"$CERT_NAME\"" || fail "certificato importato ma non utilizzabile per firmare"

# La CI lo fa da sé, con la password del suo portachiavi temporaneo.
if [ -t 0 ]; then authorize; fi

cat <<FINE
Creato "$CERT_NAME", valido 20 anni.

Fanne subito una copia: Accesso Portachiavi, sezione "I miei certificati", "$CERT_NAME",
tasto destro, Esporta, formato .p12 con una password robusta. Conservala fuori dal repository.
FINE
