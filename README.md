# OpenClaw on Fly.io

Deploy [OpenClaw](https://github.com/openclaw/openclaw) to [Fly.io](https://fly.io) with a single command.

## Prerequisites

- [flyctl](https://fly.io/docs/flyctl/install/) CLI installed
- A Fly.io account (free tier works)
- At least one LLM API key (Anthropic, OpenAI, etc.)
- Optional: Discord or Telegram bot token for channel access

## One-Click Deploy

```bash
git clone https://github.com/YOUR_USERNAME/openclaw-fly.git
cd openclaw-fly
bash deploy.sh
```

The script will:

1. Create a Fly app with a unique name
2. Provision a 1 GB persistent volume for state
3. Prompt you for API keys and channel tokens
4. Generate a secure gateway token
5. Build and deploy OpenClaw

## Manual Deploy

If you prefer step-by-step:

```bash
# 1. Create app and volume
fly apps create my-openclaw
fly volumes create openclaw_data --size 1 --region iad --app my-openclaw

# 2. Set secrets
fly secrets set \
  OPENCLAW_GATEWAY_TOKEN=$(openssl rand -hex 32) \
  ANTHROPIC_API_KEY=sk-ant-... \
  --app my-openclaw

# 3. Update fly.toml with your app name, then deploy
fly deploy --app my-openclaw
```

## After Deployment

The deploy script prints your **gateway URL** (`wss://YOUR_APP_NAME.fly.dev`) and **gateway token**. Save both — you need them to connect.

### Option 1: Connect your local OpenClaw CLI

If you have OpenClaw installed locally (`npm install -g openclaw@latest`), point it at your remote gateway:

```bash
openclaw config set gateway.mode remote
openclaw config set gateway.remote.url wss://YOUR_APP_NAME.fly.dev
openclaw config set gateway.remote.token YOUR_GATEWAY_TOKEN
```

Verify the connection:

```bash
openclaw health
```

Now you can use OpenClaw locally and it runs on your Fly.io machine.

### Option 2: Connect a messaging channel

SSH into the machine and update the config to enable Discord, Telegram, or other channels:

```bash
fly ssh console -a YOUR_APP_NAME
```

This drops you into a root shell. Edit the config:

```bash
cat > /data/openclaw.json << 'EOF'
{
  "agents": {
    "defaults": {
      "model": {
        "primary": "anthropic/claude-sonnet-4-6"
      }
    }
  },
  "channels": {
    "discord": {
      "enabled": true,
      "allowDMs": true
    }
  }
}
EOF
```

Then exit and restart:

```bash
exit
fly apps restart YOUR_APP_NAME
```

Your Discord/Telegram bot token must also be set as a secret (the deploy script prompts for this, or add it later):

```bash
fly secrets set DISCORD_BOT_TOKEN=your-token -a YOUR_APP_NAME
fly apps restart YOUR_APP_NAME
```

### Editing the config

The container has no text editor. To edit an existing config, copy it out, edit locally, then upload:

```bash
# Download
fly ssh sftp get /data/openclaw.json -a YOUR_APP_NAME

# Edit locally, then upload
fly ssh sftp shell -a YOUR_APP_NAME
> put openclaw.json /data/openclaw.json
```

After any config change:

```bash
fly apps restart YOUR_APP_NAME
```

### Useful commands

| Command | Description |
|---------|-------------|
| `fly logs -a APP` | View live logs |
| `fly ssh console -a APP` | SSH into the machine |
| `fly apps restart APP` | Restart after config changes |
| `fly scale memory 4096 -a APP` | Increase memory if needed |

## Configuration

### Environment Variables (set via `fly secrets set`)

| Variable | Required | Description |
|----------|----------|-------------|
| `OPENCLAW_GATEWAY_TOKEN` | Yes | Auth token for gateway access |
| `ANTHROPIC_API_KEY` | No* | Anthropic/Claude API key |
| `OPENAI_API_KEY` | No* | OpenAI API key |
| `DISCORD_BOT_TOKEN` | No | Discord bot token |
| `TELEGRAM_BOT_TOKEN` | No | Telegram bot token |

*At least one LLM API key is required.

### VM Sizing

The default configuration uses `shared-cpu-2x` with 2 GB RAM (~$10-15/month). Adjust in `fly.toml` if needed:

```toml
[[vm]]
  size = "shared-cpu-4x"    # more CPU
  memory = "4096mb"          # more RAM
```

## Troubleshooting

- **OOM / crashes**: Increase memory with `fly scale memory 4096 -a APP`
- **"App not listening"**: Ensure `--bind lan` is in the CMD (it is by default)
- **Lock errors on restart**: `fly ssh console` then `rm -f /data/gateway.*.lock`
- **Config not loading**: Verify `/data/openclaw.json` exists and restart with `fly apps restart APP`

## Cost

With defaults (shared-cpu-2x, 2 GB RAM, 1 GB volume): approximately **$10-15/month**. Fly.io's free allowance may cover part of this.

## License

MIT
