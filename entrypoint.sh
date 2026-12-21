#!/bin/sh
set -e

DATA_ROOT="${POCKETONE_DATA_ROOT:-/pb}"
PORT="${PORT:-8090}"
mkdir -p "$DATA_ROOT/pb_data" "$DATA_ROOT/pb_public"

# Settings encryption is used only when a key is set (the Railway template generates one).
ENC_FLAG=""
if [ -n "$PB_ENCRYPTION_KEY" ]; then
  ENC_FLAG="--encryptionEnv=PB_ENCRYPTION_KEY"
fi

# Create or update the admin (superuser) from the variables on every start,
# so changing SUPERUSER_PASSWORD in Railway and redeploying resets the password.
if [ -n "$SUPERUSER_EMAIL" ] && [ -n "$SUPERUSER_PASSWORD" ]; then
  pocketone superuser upsert "$SUPERUSER_EMAIL" "$SUPERUSER_PASSWORD" \
    --dir="$DATA_ROOT/pb_data" $ENC_FLAG
fi

# Some settings live in the database, not in flags, so PocketOne can't read them from the
# environment. Once the server is up, this applies the Railway variables through the admin API:
#   APP_URL                 -> Application URL (email links, SES/SNS endpoint, MCP, remotes)
#   X-Real-IP               -> trusted proxy header, so logs and rate limits see real client IPs
#   SMTP_* / SENDER_*       -> outgoing mail, when SMTP_HOST is set
# Left empty, a variable leaves the dashboard's value alone.
apply_settings() {
  [ -n "$SUPERUSER_EMAIL" ] && [ -n "$SUPERUSER_PASSWORD" ] || return 0
  base="http://127.0.0.1:${PORT}"

  i=0
  until curl -fsS "$base/api/health" >/dev/null 2>&1; do
    i=$((i + 1)); [ "$i" -ge 120 ] && { echo "settings: server not up, skipped" >&2; return 0; }
    sleep 1
  done

  token=$(jq -n --arg e "$SUPERUSER_EMAIL" --arg p "$SUPERUSER_PASSWORD" '{identity:$e,password:$p}' |
    curl -fsS -X POST "$base/api/collections/_superusers/auth-with-password" \
      -H 'Content-Type: application/json' --data-binary @- | jq -r '.token // empty') || true
  [ -n "$token" ] || { echo "settings: admin sign-in failed, skipped" >&2; return 0; }

  current=$(curl -fsS "$base/api/settings" -H "Authorization: $token") || return 0

  patch=$(jq -n \
    --argjson cur "$current" \
    --arg appURL "$APP_URL" \
    --arg appName "$APP_NAME" \
    --arg senderName "$SENDER_NAME" \
    --arg senderAddress "$SENDER_ADDRESS" \
    --arg smtpHost "$SMTP_HOST" \
    --arg smtpPort "${SMTP_PORT:-587}" \
    --arg smtpUser "$SMTP_USERNAME" \
    --arg smtpPass "$SMTP_PASSWORD" \
    --arg smtpTLS "${SMTP_TLS:-false}" '
    {}
    | if $appURL != "" then .meta.appURL = ($appURL | rtrimstr("/")) else . end
    | if $appName != "" then .meta.appName = $appName else . end
    | if $senderName != "" then .meta.senderName = $senderName else . end
    | if $senderAddress != "" then .meta.senderAddress = $senderAddress else . end
    | if (($cur.trustedProxy.headers // []) | length) == 0
        then .trustedProxy = {headers: ["X-Real-IP"], useLeftmostIP: false} else . end
    | if $smtpHost != "" then .smtp = {
        enabled: true, host: $smtpHost, port: ($smtpPort | tonumber),
        username: $smtpUser, password: $smtpPass, tls: ($smtpTLS == "true")
      } else . end')

  if [ "$patch" = "{}" ]; then return 0; fi
  if echo "$patch" | curl -fsS -X PATCH "$base/api/settings" -H "Authorization: $token" \
      -H 'Content-Type: application/json' --data-binary @- >/dev/null; then
    echo "settings: applied $(echo "$patch" | jq -r '[paths(scalars) | map(tostring) | join(".")] | map(select(test("password") | not)) | join(", ")')" >&2
  else
    echo "settings: update failed (check APP_URL, SENDER_ADDRESS and SMTP_* values)" >&2
  fi
}

apply_settings &

# Railway terminates TLS at its edge, so PocketOne serves plain HTTP on $PORT.
exec pocketone serve \
  --http="0.0.0.0:${PORT}" \
  --dir="$DATA_ROOT/pb_data" \
  --publicDir="$DATA_ROOT/pb_public" \
  $ENC_FLAG \
  "$@"
