#!/bin/sh

# Create default config on the persistent volume if it doesn't exist
if [ ! -f /data/openclaw.json ]; then
    cat > /data/openclaw.json << 'EOF'
{
  "agents": {
    "defaults": {
      "model": {
        "primary": "anthropic/claude-sonnet-4-6"
      }
    }
  },
  "gateway": {
    "controlUi": {
      "dangerouslyAllowHostHeaderOriginFallback": true
    }
  }
}
EOF
    echo "Created default /data/openclaw.json"
fi

exec node /usr/local/lib/node_modules/openclaw/dist/index.js gateway --allow-unconfigured --port 3000 --bind lan
