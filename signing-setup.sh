#!/bin/bash
# One-time setup: a self-signed code-signing identity in its own keychain, so builds sign without prompts
# and macOS keeps ClaudeShot's permissions across rebuilds. Uses only tools that ship with macOS.
set -euo pipefail

KEYCHAIN="$HOME/Library/Keychains/claudeshot-signing.keychain-db"
PASSWORD_FILE="$HOME/Library/Application Support/ClaudeShot/signing-keychain-password"
NAME="ClaudeShot Code Signing"

if [[ -f "$KEYCHAIN" ]]; then
  echo "Signing keychain already exists: $KEYCHAIN"
  exit 0
fi

umask 077
mkdir -p "$(dirname "$PASSWORD_FILE")"
/usr/bin/openssl rand -hex 24 > "$PASSWORD_FILE"
PASSWORD="$(cat "$PASSWORD_FILE")"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cat > "$WORK/cert.cnf" <<EOF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
EOF

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$WORK/cert.cnf" \
  -keyout "$WORK/key.pem" -out "$WORK/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$WORK/key.pem" -in "$WORK/cert.pem" -name "$NAME" \
  -out "$WORK/identity.p12" -passout "pass:$PASSWORD"

security create-keychain -p "$PASSWORD" "$KEYCHAIN"
security set-keychain-settings "$KEYCHAIN"
security import "$WORK/identity.p12" -k "$KEYCHAIN" -P "$PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$PASSWORD" "$KEYCHAIN" >/dev/null

# codesign only looks for identities in keychains on the search list; keep the existing ones.
EXISTING=()
while IFS= read -r line; do EXISTING+=("$(sed -E 's/^[[:space:]]*"//; s/"[[:space:]]*$//' <<< "$line")"); done < <(security list-keychains -d user)
security list-keychains -d user -s "${EXISTING[@]}" "$KEYCHAIN"

echo "Created $NAME in $KEYCHAIN"
