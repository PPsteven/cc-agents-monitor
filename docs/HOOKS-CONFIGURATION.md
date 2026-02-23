# Complete Hook Configuration for All 17 Claude Code Events

This document describes how to configure Claude Code to send all Hook events to the remote notifier.

## Supported Events

### Phase 1 Core Events (Already Configured)
- `PreToolUse` - Before tool execution
- `PostToolUse` - After successful tool execution
- `SubagentStart` - When sub-agent starts
- `SubagentStop` - When sub-agent completes

### Phase 2 Additional Events
- `SessionStart` - When Claude Code session starts
- `UserPromptSubmit` - When user submits a prompt
- `PostToolUseFailure` - When tool execution fails
- `PermissionRequest` - When permission dialog shown
- `Notification` - When system notification sent
- `Stop` - When main response ends
- `TeammateIdle` - When teammate agent idles
- `TaskCompleted` - When task marked complete
- `ConfigChange` - When config file changes
- `WorktreeCreate` - When git worktree created
- `WorktreeRemove` - When git worktree removed
- `PreCompact` - Before context compression
- `SessionEnd` - When Claude Code session ends

## Configuration

### Option 1: Full Configuration (All Events)

Copy the complete configuration from `docs/settings-all-events.json` to `~/.claude/settings.json`:

```bash
cp docs/settings-all-events.json ~/.claude/settings.json
```

### Option 2: Selective Events

Edit `~/.claude/settings.json` and add only the hook events you want to monitor. Each event follows this pattern:

```json
{
  "hooks": {
    "EventName": [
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
```

### Option 3: Merge with Existing Configuration

If you already have hooks configured, merge the events:

```bash
# Backup current settings
cp ~/.claude/settings.json ~/.claude/settings.json.bak

# Merge new hooks (install jq if not available)
jq '.hooks += input.hooks' ~/.claude/settings.json docs/settings-all-events.json > ~/.claude/settings.json.new
mv ~/.claude/settings.json.new ~/.claude/settings.json
```

## Testing Configuration

Verify your hooks are working:

```bash
# Run test suite
bash tests/run-all-tests.sh

# Manually test with fixture
cat tests/fixtures/hook-sessionstart.json | ~/.claude/hooks/claude-notify.sh
```

