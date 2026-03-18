FROM node:22-bookworm

ARG OPENCLAW_VERSION=main

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install pnpm
RUN corepack enable && corepack prepare pnpm@latest --activate

WORKDIR /app

# Fetch OpenClaw source and build
RUN curl -fsSL "https://github.com/openclaw/openclaw/archive/${OPENCLAW_VERSION}.tar.gz" \
    | tar xz --strip-components=1 \
    && pnpm install --frozen-lockfile \
    && pnpm run build \
    && pnpm run ui:build \
    && pnpm prune --prod

# Create data directory for persistent state
RUN mkdir -p /data

ENV NODE_ENV=production
ENV OPENCLAW_STATE_DIR=/data

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3000

CMD ["/entrypoint.sh"]
