#!/bin/bash
# install.sh - Deploy Claude Notifier server-side components

set -e

echo "Installing Claude Notifier..."

# 1. Create hooks directory
echo "Creating hooks directory..."
mkdir -p ~/.claude/hooks

# 2. Copy notification script (direct overwrite)
echo "Installing claude-notify.sh..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_SCRIPT="$HOME/.claude/hooks/claude-notify.sh"

cp "$SCRIPT_DIR/script/claude-notify.sh" "$TARGET_SCRIPT"
chmod +x "$TARGET_SCRIPT"
echo "  → Installed claude-notify.sh"

# 3. Add claude-link function to shell rc files
echo "Adding claude-link helper function..."

add_function_to_rc() {
  local rc_file="$1"

  if [ ! -f "$rc_file" ]; then
    touch "$rc_file"
  fi

  # Check if function already exists
  if grep -q "^claude-link()" "$rc_file" 2>/dev/null; then
    echo "  → $rc_file already has claude-link function"
    return 0
  fi

  cat >> "$rc_file" << 'FUNC'

# Claude Notifier: Quick channel configuration
claude-link() {
    if [ -z "$1" ]; then
        echo "Usage: claude-link <channel-id>"
        return 1
    fi
    mkdir -p ~/.claude
    echo "$1" > ~/.claude/current_channel
    echo "✓ Linked to channel: $1"
    echo "  Subscribe at: https://ntfy.sh/$1"
}
FUNC
  echo "  → Added to $rc_file"
}

add_function_to_rc ~/.bashrc
add_function_to_rc ~/.zshrc

# 4. Create Claude Code settings.json if it doesn't exist
echo "Configuring Claude Code hooks..."
SETTINGS_FILE="$HOME/.claude/settings.json"

# Backup existing settings.json if it exists
if [ -f "$SETTINGS_FILE" ]; then
  BACKUP_SETTINGS="$SETTINGS_FILE.backup.$(date +%Y%m%d_%H%M%S)"
  echo "  → Backing up existing settings to: $BACKUP_SETTINGS"
  cp "$SETTINGS_FILE" "$BACKUP_SETTINGS"
  echo "  → $SETTINGS_FILE already exists (skipping modification)"
  echo "  → To manually add hooks, see: docs/plans/2026-02-22-server-notifier-implementation.md"
elif [ ! -f "$SETTINGS_FILE" ]; then
  mkdir -p ~/.claude
  cat > "$SETTINGS_FILE" << 'JSON'
{
  "hooks": {
    "PreToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SubagentStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/claude-notify.sh"
          }
        ]
      }
    ]
  }
}
JSON
  echo "  → Created $SETTINGS_FILE"
fi

echo ""
echo "✓ Installation complete!"
echo ""
echo "Next steps:"
echo "1. Open a new terminal or run: source ~/.zshrc"
echo "2. Configure your channel: claude-link <your-channel-id>"
echo "3. Start using Claude Code - events will be sent to ntfy.sh!"
echo ""
