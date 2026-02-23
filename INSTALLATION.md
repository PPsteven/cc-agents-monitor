# Claude Code Remote Notifier - Installation Guide

## Prerequisites

- Linux/macOS server with Claude Code installed
- `bash` 4.0+
- `jq` (JSON processor)
- `curl` (HTTP client)
- Internet access to `https://ntfy.sh`

## Installation

### Option 1: Automated Installation (Recommended)

```bash
# Clone repository
git clone <repo-url> claude-notifier
cd claude-notifier

# Run install script
chmod +x install.sh
./install.sh

# Reload shell configuration
source ~/.zshrc
```

**What happens during installation:**

1. ✅ Creates `~/.claude/hooks/` directory
2. ✅ Installs `claude-notify.sh` hook script
3. ✅ Adds `claude-link` function to your shell rc files
4. ✅ Configures Claude Code hooks in `settings.json`
5. ✅ **Automatically generates a unique channel ID** (format: `claude-username-xxxxxxxx`)
6. ✅ Saves channel ID to `~/.claude/current_channel`

**Installation output example:**
```
📱 Notification Channel Configuration:
─────────────────────────────────────────────────────
  Channel ID: claude-ppsteven-k8n2f9a1
  Subscribe at: https://ntfy.sh/claude-ppsteven-k8n2f9a1

💡 To change channel later, run: claude-link <new-channel-id>
```

**Note:** The install script automatically backs up `settings.json` before modification:
- `~/.claude/settings.json` → `settings.json.backup.YYYYMMDD_HHMMSS`
- `claude-notify.sh` is directly overwritten (no backup needed as it's managed by the repository)
- If channel already exists, it will be preserved

To restore settings.json from a backup:
```bash
# List available backups
ls -lt ~/.claude/settings.json.backup.*

# Restore a specific backup
cp ~/.claude/settings.json.backup.20260223_133000 ~/.claude/settings.json
```

### Option 2: Manual Installation

```bash
# Create hooks directory
mkdir -p ~/.claude/hooks

# Copy script
cp script/claude-notify.sh ~/.claude/hooks/claude-notify.sh
chmod +x ~/.claude/hooks/claude-notify.sh

# Add claude-link function to ~/.zshrc or ~/.bashrc
claude-link() {
    if [ -z "$1" ]; then
        echo "Usage: claude-link <channel-id>"
        return 1
    fi
    mkdir -p ~/.claude
    echo "$1" > ~/.claude/current_channel
    echo "✓ Linked to channel: $1"
}

# Source and configure
source ~/.zshrc
claude-link my-unique-channel-id

# Update ~/.claude/settings.json with hook configuration
# (See DESIGN.md section 4.1.1 for complete settings.json)
```

## Verification

### Test Installation

```bash
# Run test suite
bash tests/run-all-tests.sh

# Manual verification
cat tests/fixtures/hook-pretooluse.json | ~/.claude/hooks/claude-notify.sh
echo "Check https://ntfy.sh/my-unique-channel-id for message"
```

### Troubleshooting

**Problem: "Channel not configured"**
```bash
# Verify channel file exists
cat ~/.claude/current_channel

# Reconfigure if needed
claude-link new-channel-id
```

**Problem: Need to restore settings.json**
```bash
# Find the backup you want to restore
ls -lt ~/.claude/settings.json.backup.*

# Restore it (replace the timestamp with your backup)
cp ~/.claude/settings.json.backup.20260223_133000 ~/.claude/settings.json
```

**Problem: "Permission denied"**
```bash
# Fix script permissions
chmod +x ~/.claude/hooks/claude-notify.sh
```

**Problem: "jq: command not found"**
```bash
# Install jq
# Ubuntu/Debian
sudo apt-get install jq

# macOS
brew install jq
```

## Usage

Once installed, Claude Code Hook events are automatically captured and sent to ntfy.sh.

### Subscribe to Notifications

Visit your channel URL:
```
https://ntfy.sh/my-unique-channel-id
```

### Switch Channels

To receive notifications on a different channel:
```bash
claude-link another-channel-id
```

All Hook events will now route to the new channel.

## Security Notes

- Channel ID acts as authentication—use a UUID or sufficiently random string
- Messages are retained on ntfy.sh for 12 hours before auto-deletion
- All communication uses HTTPS
- No sensitive data (code, keys, secrets) should be transmitted

