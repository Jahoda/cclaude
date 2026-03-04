# cclaude

Run [Claude Code](https://github.com/anthropics/claude-code) in an isolated [Apple Container](https://github.com/apple/container) — Claude can only access the current project directory, not the rest of your filesystem.

## Why

By default, Claude Code runs with full access to your filesystem. This wrapper confines it to the current project directory, so it cannot read your SSH keys, AWS credentials, other projects, or anything else outside.

Claude's configuration and login state are shared with your host installation — no separate setup or re-authentication needed.

## Requirements

- Mac with Apple Silicon
- macOS 26 or later
- [Claude Code](https://github.com/anthropics/claude-code) installed and authenticated on the host (`claude` works in your terminal)

## 1. Install Apple Container

1. Download the latest installer from [github.com/apple/container/releases](https://github.com/apple/container/releases)
2. Open the `.pkg` file and follow the prompts
3. Start the container service:

```bash
container system start
```

## 2. Install cclaude

```bash
curl -fsSL https://raw.githubusercontent.com/Jahoda/cclaude/main/install.sh | bash
```

Then make sure `~/.local/bin` is in your PATH:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

## Usage

```bash
# Interactive mode
cd your-project
cclaude

# Headless mode (single task)
cclaude "fix all TypeScript errors"
```

## How it works

- The current directory is mounted at the same path inside the container — Claude sees an identical path, so project-specific settings and trust carry over automatically.
- `~/.claude` and `~/.claude.json` are shared with the host, so your login, settings, and conversation history persist.
- The image auto-rebuilds every 7 days to pick up the latest Claude Code version.

## Security

What Claude **can** access:
- Current project directory (read/write)
- Claude configuration (`~/.claude`, `~/.claude.json`)

What Claude **cannot** access:
- `~/.ssh`, `~/.aws`, `~/.gnupg`
- Other directories on your filesystem
- Other projects

> **Note:** `--dangerously-skip-permissions` is used to suppress per-tool permission prompts. This is safe here because filesystem access is already restricted by the container. Claude still cannot access anything outside the mounted directories.

## Updating

The image is rebuilt automatically every 7 days. To force an update immediately:

```bash
rm ~/.local/share/cclaude/.last-build && cclaude
```

## Uninstall

```bash
rm ~/.local/bin/cclaude
rm -rf ~/.local/share/cclaude
container image rm claude-code:latest
```
