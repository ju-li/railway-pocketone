#!/bin/sh
set -e

DATA_ROOT="${POCKETONE_DATA_ROOT:-/pb}"
mkdir -p "$DATA_ROOT/pb_data" "$DATA_ROOT/pb_public"

# Settings encryption is used only when a key is set (Railway's template generates one).
ENC_FLAG=""
if [ -n "$PB_ENCRYPTION_KEY" ]; then
  ENC_FLAG="--encryptionEnv=PB_ENCRYPTION_KEY"
fi

# Create or update the admin (superuser) from the template's variables on every start,
# so changing the variable in Railway and redeploying resets the password.
if [ -n "$SUPERUSER_EMAIL" ] && [ -n "$SUPERUSER_PASSWORD" ]; then
  pocketone superuser upsert "$SUPERUSER_EMAIL" "$SUPERUSER_PASSWORD" \
    --dir="$DATA_ROOT/pb_data" $ENC_FLAG
fi

# Railway terminates TLS at its edge, so PocketOne serves plain HTTP on $PORT.
exec pocketone serve \
  --http="0.0.0.0:${PORT:-8090}" \
  --dir="$DATA_ROOT/pb_data" \
  --publicDir="$DATA_ROOT/pb_public" \
  $ENC_FLAG \
  "$@"
