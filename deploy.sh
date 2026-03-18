#!/usr/bin/env bash
set -euo pipefail

echo "=== OpenClaw on Fly.io - One-Click Deploy ==="
echo ""

# Check for flyctl
if ! command -v fly &> /dev/null; then
    echo "Error: flyctl is not installed."
    echo "Install it with: curl -L https://fly.io/install.sh | sh"
    exit 1
fi

# Check auth
if ! fly auth whoami &> /dev/null; then
    echo "Not logged in to Fly.io. Launching login..."
    fly auth login
fi

# App name
DEFAULT_APP="openclaw-$(openssl rand -hex 4)"
read -rp "App name [${DEFAULT_APP}]: " APP_NAME
APP_NAME="${APP_NAME:-$DEFAULT_APP}"

# Region
read -rp "Region [iad]: " REGION
REGION="${REGION:-iad}"

# Generate fly.toml with chosen app name and region
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export APP_NAME REGION
awk -v app="$APP_NAME" -v region="$REGION" '
    /^app = /        { print "app = \"" app "\""; next }
    /^primary_region = / { print "primary_region = \"" region "\""; next }
    { print }
' "$SCRIPT_DIR/fly.toml" > "$SCRIPT_DIR/fly.toml.tmp" && mv "$SCRIPT_DIR/fly.toml.tmp" "$SCRIPT_DIR/fly.toml"

echo ""
echo "Creating Fly app: ${APP_NAME} in ${REGION}..."
fly apps create "${APP_NAME}" || true

echo "Creating persistent volume..."
fly volumes create openclaw_data --size 1 --region "${REGION}" --app "${APP_NAME}" --yes || true

# Secrets
echo ""
echo "=== Configure Secrets ==="
echo "Press Enter to skip any you don't need yet."
echo ""

read -rp "ANTHROPIC_API_KEY: " ANTHROPIC_KEY
read -rp "OPENAI_API_KEY: " OPENAI_KEY
read -rp "DISCORD_BOT_TOKEN: " DISCORD_TOKEN
read -rp "TELEGRAM_BOT_TOKEN: " TELEGRAM_TOKEN

GATEWAY_TOKEN=$(openssl rand -hex 32)

SECRETS_CMD="fly secrets set OPENCLAW_GATEWAY_TOKEN=${GATEWAY_TOKEN} --app ${APP_NAME}"
[ -n "${ANTHROPIC_KEY}" ] && SECRETS_CMD+=" ANTHROPIC_API_KEY=${ANTHROPIC_KEY}"
[ -n "${OPENAI_KEY}" ] && SECRETS_CMD+=" OPENAI_API_KEY=${OPENAI_KEY}"
[ -n "${DISCORD_TOKEN}" ] && SECRETS_CMD+=" DISCORD_BOT_TOKEN=${DISCORD_TOKEN}"
[ -n "${TELEGRAM_TOKEN}" ] && SECRETS_CMD+=" TELEGRAM_BOT_TOKEN=${TELEGRAM_TOKEN}"

eval "${SECRETS_CMD}"

echo ""
echo "Deploying OpenClaw..."
fly deploy --app "${APP_NAME}"

echo ""
echo "=== Deployment Complete ==="
echo ""
echo "Gateway URL: wss://${APP_NAME}.fly.dev"
echo "Gateway token: ${GATEWAY_TOKEN}"
echo ""
echo "Save these! You'll need them to connect."
echo ""
echo "=== Next Steps ==="
echo ""
echo "Option 1: Connect your local OpenClaw CLI"
echo "  openclaw config set gateway.mode remote"
echo "  openclaw config set gateway.remote.url wss://${APP_NAME}.fly.dev"
echo "  openclaw config set gateway.remote.token ${GATEWAY_TOKEN}"
echo "  openclaw health  # verify connection"
echo ""
echo "Option 2: Connect a messaging channel (Discord, Telegram, etc.)"
echo "  fly ssh console -a ${APP_NAME}"
echo "  # Edit /data/openclaw.json to add your channel config"
echo "  # See README.md for examples"
echo ""
echo "Useful commands:"
echo "  fly logs -a ${APP_NAME}        # View logs"
echo "  fly ssh console -a ${APP_NAME} # SSH into the machine"
echo "  fly apps restart ${APP_NAME}   # Restart after config changes"
echo ""
