#!/bin/bash
# install.sh - Deploy Claude Notifier server-side components

set -e

echo "Installing Claude Notifier..."

# 1. Create hooks directory
echo "Creating hooks directory..."
mkdir -p ~/.claude/hooks

# 2. Copy notification script (Direct overwrite)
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

# 4. Configure Claude Code hooks
echo "Configuring Claude Code hooks..."
SETTINGS_FILE="$HOME/.claude/settings.json"

# Check if jq is available
if ! command -v jq &> /dev/null; then
  echo "  ⚠️  Warning: jq is not installed. Cannot merge settings intelligently."
  echo "  → Please install jq: brew install jq"
  echo "  → Skipping hooks configuration."
else
  # Define new hooks to add (all 17 Claude Code Hook events)
  NEW_HOOKS='{
    "PreToolUse": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "PostToolUse": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "PostToolUseFailure": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "SubagentStart": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "SubagentStop": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "SessionStart": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "SessionEnd": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "UserPromptSubmit": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "PermissionRequest": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "Notification": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "Stop": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "TeammateIdle": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "TaskCompleted": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "ConfigChange": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "WorktreeCreate": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "WorktreeRemove": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}],
    "PreCompact": [{"hooks": [{"type": "command", "command": "~/.claude/hooks/claude-notify.sh"}]}]
  }'

  mkdir -p ~/.claude

  if [ -f "$SETTINGS_FILE" ]; then
    # Backup existing settings
    BACKUP_SETTINGS="$SETTINGS_FILE.backup.$(date +%Y%m%d_%H%M%S)"
    echo "  → Backing up existing settings to: $BACKUP_SETTINGS"
    cp "$SETTINGS_FILE" "$BACKUP_SETTINGS"

    # Merge new hooks into existing settings
    echo "  → Merging hooks into existing settings..."
    TEMP_FILE=$(mktemp)
    jq --argjson new_hooks "$NEW_HOOKS" '
      .hooks = (.hooks // {}) | 
      .hooks |= (. + $new_hooks)
    ' "$SETTINGS_FILE" > "$TEMP_FILE"
    
    mv "$TEMP_FILE" "$SETTINGS_FILE"
    echo "  → Updated $SETTINGS_FILE (existing config preserved)"
  else
    # Create new settings file with only hooks
    echo '{}' | jq --argjson new_hooks "$NEW_HOOKS" '.hooks = $new_hooks' > "$SETTINGS_FILE"
    echo "  → Created $SETTINGS_FILE"
  fi
fi

# 5. Auto-generate channel ID if not configured
echo "Configuring notification channel..."

CHANNEL_FILE="$HOME/.claude/current_channel"

if [ -f "$CHANNEL_FILE" ]; then
  EXISTING_CHANNEL=$(cat "$CHANNEL_FILE")
  echo "  → Channel already configured: $EXISTING_CHANNEL"
else
  # Generate a unique channel ID: claude-{username}-{random}
  USERNAME=$(whoami)
  RANDOM_SUFFIX=$(LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 8)
  AUTO_CHANNEL="claude-${USERNAME}-${RANDOM_SUFFIX}"
  
  mkdir -p ~/.claude
  echo "$AUTO_CHANNEL" > "$CHANNEL_FILE"
  
  echo "  → Auto-generated channel: $AUTO_CHANNEL"
  echo "  → Channel configured at: $CHANNEL_FILE"
fi

echo ""
echo "✓ Installation complete!"
echo ""
echo "📱 Notification Channel Configuration:"
echo "─────────────────────────────────────────────────────"
CURRENT_CHANNEL=$(cat "$CHANNEL_FILE")
echo "  Channel ID: $CURRENT_CHANNEL"
echo "  Subscribe at: https://ntfy.sh/$CURRENT_CHANNEL"
echo ""
echo "💡 To change channel later, run: claude-link <new-channel-id>"
echo ""
echo "Next steps:"
echo "1. Open a new terminal or run: source ~/.zshrc"
echo "2. Subscribe to your channel at the URL above"
echo "3. Start using Claude Code - events will be sent automatically!"
echo ""
