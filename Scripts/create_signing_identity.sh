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
if security find-certificate -a -c "$CERT_NAME" 2>/dev/null | grep -q .; then
  fail "nel Portachiavi c'è già un certificato \"$CERT_NAME\": usa quello, crearne un altro farebbe perdere i permessi"
fi

# KEYCHAIN serve alla CI, che usa un portachiavi temporaneo.
KEYCHAIN="${KEYCHAIN:-$(security default-keychain -d user | sed 's/^[[:space:]]*"//; s/"[[:space:]]*$//')}"
[ -f "$KEYCHAIN" ] || fail "portachiavi non trovato: $KEYCHAIN"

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

cat <<FINE
Creato "$CERT_NAME", valido 20 anni.

1. Alla prima firma macOS chiede di usare la chiave: scrivi la password del Mac e scegli "Consenti sempre".
2. Fanne subito una copia: Accesso Portachiavi, sezione "I miei certificati", "$CERT_NAME",
   tasto destro, Esporta, formato .p12 con una password robusta. Conservala fuori dal repository.
FINE
