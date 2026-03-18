FROM node:22-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    curl \
    && rm -rf /var/lib/apt/lists/*

RUN npm install -g openclaw@latest

# Create data directory for persistent state
RUN mkdir -p /data

ENV NODE_ENV=production
ENV OPENCLAW_STATE_DIR=/data
ENV NODE_OPTIONS="--max-old-space-size=1536"

EXPOSE 3000

CMD ["node", "/usr/local/lib/node_modules/openclaw/dist/index.js", "gateway", "--allow-unconfigured", "--port", "3000", "--bind", "lan"]
