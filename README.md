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

Access your instance at `https://YOUR_APP_NAME.fly.dev/`.

### Configure your agent via SSH

Once deployed, SSH into your running machine to set up the OpenClaw config file:

```bash
fly ssh console -a YOUR_APP_NAME
```

This drops you into a root shell inside the container. From there, create the config file using `cat`:

```bash
cat > /data/openclaw.json << 'EOF'
{
  "agents": {
    "defaults": {
      "primaryModel": "anthropic/claude-sonnet-4-6"
    }
  }
}
EOF
```

You can verify it was written correctly:

```bash
cat /data/openclaw.json
```

Then exit the SSH session and restart the app to pick up the new config:

```bash
exit
fly apps restart YOUR_APP_NAME
```

#### Full config example

For a more complete setup with Discord and a custom system prompt:

```bash
cat > /data/openclaw.json << 'EOF'
{
  "agents": {
    "defaults": {
      "primaryModel": "anthropic/claude-sonnet-4-6",
      "fallbackModels": ["openai/gpt-4o"],
      "systemPrompt": "You are a helpful assistant."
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

#### Editing an existing config

The container has no text editor installed. To edit an existing config, you can copy it out, edit locally, then copy it back:

```bash
# Copy config from the machine to your local directory
fly ssh sftp get /data/openclaw.json -a YOUR_APP_NAME

# Edit openclaw.json locally with your preferred editor, then upload
fly ssh sftp shell -a YOUR_APP_NAME
> put openclaw.json /data/openclaw.json
```

After any config change, restart the app:

```bash
fly apps restart YOUR_APP_NAME
```

### Useful commands

| Command | Description |
|---------|-------------|
| `fly logs -a APP` | View live logs |
| `fly ssh console -a APP` | SSH into the machine |
| `fly open -a APP` | Open web UI in browser |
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
