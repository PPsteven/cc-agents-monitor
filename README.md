# Claude Code Remote Notifier

Real-time notifications for Claude Code running on remote servers. Capture Hook events and send them to your local machine via ntfy.sh.

## Features

- ✅ **Real-time monitoring**: Capture Claude Code Hook events as they happen
- ✅ **Zero blocking**: Non-blocking background execution—never interrupts Claude Code
- ✅ **Easy setup**: Single shell script + one-line configuration
- ✅ **Dynamic channels**: Instantly switch notification destinations
- ✅ **Graceful failure**: Network errors never break Claude Code
- ✅ **Auto-backup**: Automatic backup before overwriting files (safe upgrades)
- ✅ **Phase 1 ready**: Supports core events (PreToolUse, PostToolUse, SubagentStart, SubagentStop)

## Quick Start

### 1. Install

```bash
./install.sh
source ~/.zshrc
```

> **Note**: 
> - The install script **automatically generates** a unique channel ID for you
> - It backs up `settings.json` before modification
> - See [Installation Guide](INSTALLATION.md) for details

### 2. Subscribe

After installation, the script displays your channel URL:
```
📱 Notification Channel Configuration:
  Channel ID: claude-username-abc12345
  Subscribe at: https://ntfy.sh/claude-username-abc12345
```

Visit the URL to subscribe to your notifications.

### 3. Use Claude Code

Start running Claude Code on your remote server. Events will appear in real-time on your ntfy.sh channel.

### 4. (Optional) Change Channel

```bash
claude-link my-custom-channel-id
```

## Architecture

```
Claude Code Hook Event (stdin)
    ↓
~/.claude/hooks/claude-notify.sh
    ↓
Parse JSON + enrich with metadata (hostname, timestamp)
    ↓
POST to https://ntfy.sh/${CHANNEL_ID}
    ↓ (non-blocking background)
Notification appears on your device
```

## Supported Events

**Phase 1 (Core - ✅ Implemented):**
- PreToolUse, PostToolUse, SubagentStart, SubagentStop

**Phase 2 (Extended - ✅ Implemented):**
- SessionStart, UserPromptSubmit, PostToolUseFailure
- PermissionRequest, Notification, Stop
- TeammateIdle, TaskCompleted, ConfigChange
- WorktreeCreate, WorktreeRemove, PreCompact, SessionEnd

**Total: 17/17 Claude Code Hook events supported**

## Files

- `script/claude-notify.sh` - Main notification script
- `install.sh` - Deployment script
- `tests/` - Comprehensive test suite
- `docs/plans/` - Architecture and design docs

## Testing

```bash
# Run all tests
bash tests/run-all-tests.sh

# Run specific test
bash tests/test-end-to-end.sh
```

## Documentation

- [Installation Guide](INSTALLATION.md) - Detailed setup instructions
- [Testing Guide](TESTING.md) - How to test the system
- [Design Document](docs/plans/2026-02-22-server-notifier-design.md) - Architecture details
- [Original Spec](doc/DESIGN.md) - Full system specification

## Phase 1 Deliverables

✅ Server-side shell script (`claude-notify.sh`)
✅ Hook configuration for Claude Code
✅ Dynamic Channel ID management (`claude-link`)
✅ Complete test suite
✅ Installation automation
✅ Documentation

## Phase 2+ (Future)

- macOS client application (SwiftUI)
- Additional Hook events (SessionStart, Notification, SessionEnd, etc.)
- Message filtering and customization
- End-to-end encryption
- Webhook integrations (Slack, Discord, etc.)

## License

TBD

