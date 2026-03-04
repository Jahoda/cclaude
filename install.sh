#!/bin/bash
set -euo pipefail

# cclaude — Claude Code in Apple Container
# Installs cclaude, a wrapper that runs Claude Code in an isolated Apple Container.
# Claude can only access the current project directory — not the rest of your filesystem.
#
# Usage: curl -fsSL https://raw.githubusercontent.com/Jahoda/cclaude/main/install.sh | bash

SHARE_DIR="$HOME/.local/share/cclaude"
BIN_DIR="$HOME/.local/bin"

if ! command -v container &>/dev/null; then
  echo "Error: Apple Container CLI is not installed." >&2
  echo "Download it from: https://developer.apple.com/documentation/virtualization" >&2
  exit 1
fi

echo "Installing cclaude..."
mkdir -p "$SHARE_DIR" "$BIN_DIR"

cat > "$SHARE_DIR/Dockerfile" << 'EOF'
FROM node:20-slim

ARG CLAUDE_CODE_VERSION=latest

RUN apt-get update && apt-get install -y --no-install-recommends \
    git less procps \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN npm install -g @anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
USER node

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
EOF

cat > "$SHARE_DIR/entrypoint.sh" << 'EOF'
#!/bin/bash
exec claude --dangerously-skip-permissions "$@"
EOF
chmod +x "$SHARE_DIR/entrypoint.sh"

cat > "$BIN_DIR/cclaude" << 'EOF'
#!/bin/bash
set -euo pipefail

SHARE_DIR="$HOME/.local/share/cclaude"
LAST_BUILD="$SHARE_DIR/.last-build"

if ! command -v container &>/dev/null; then
  echo "Error: Apple Container CLI is not installed" >&2
  exit 1
fi

if [ ! -d "$SHARE_DIR" ]; then
  echo "Error: cclaude is not installed. Run install.sh first." >&2
  exit 1
fi

# Auto-rebuild image if older than 7 days
if [ ! -f "$LAST_BUILD" ] || [ -n "$(find "$LAST_BUILD" -mtime +7 2>/dev/null)" ]; then
  echo "Updating claude-code image..."
  container build -t claude-code:latest "$SHARE_DIR" && touch "$LAST_BUILD"
fi

# Ensure ~/.claude.json exists so the volume mount doesn't fail
touch "$HOME/.claude.json"

ARGS=(
  --rm
  --memory 4g --cpus 4
  --env NO_UPDATE_NOTIFIER=1
  --volume "$HOME/.claude:/home/node/.claude"
  --volume "$HOME/.claude.json:/home/node/.claude.json"
  --volume "$(pwd):$(pwd)"
  --workdir "$(pwd)"
)

if [ -n "${1:-}" ]; then
  container run "${ARGS[@]}" claude-code:latest -p "$*"
else
  container run --interactive --tty "${ARGS[@]}" claude-code:latest
fi
EOF
chmod +x "$BIN_DIR/cclaude"

echo "Building claude-code image (this takes a minute)..."
container build -t claude-code:latest "$SHARE_DIR" && touch "$SHARE_DIR/.last-build"

echo ""
echo "Done! Run: cclaude"
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
  echo "Note: add to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\""
fi
