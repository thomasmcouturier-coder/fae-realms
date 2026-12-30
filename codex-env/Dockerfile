FROM node:22-bookworm-slim

# Install essential CLI tools for Codex
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ca-certificates \
    curl \
    ripgrep \
    && rm -rf /var/lib/apt/lists/*

# Install OpenAI Codex CLI globally
RUN npm install -g @openai/codex

# Switch to non-root user and prepare workspace + config directories
USER node
RUN mkdir -p /home/node/.codex /home/node/workspace
WORKDIR /home/node/workspace

ENTRYPOINT ["codex"]
