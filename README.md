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

### Connect via SSH to configure

```bash
fly ssh console -a YOUR_APP_NAME
```

Create `/data/openclaw.json` to customize your agent:

```json
{
  "agent": {
    "primaryModel": "anthropic/claude-sonnet-4-6"
  }
}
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
