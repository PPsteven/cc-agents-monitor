# Server-Side Notifier Implementation Design
**Date**: 2026-02-22
**Phase**: Phase 1 (Core Events)
**Component**: Remote notification script (`claude-notify.sh`)

---

## Overview

This design document covers the implementation of the server-side shell script for the Claude Code Remote Notifier system. The script acts as a bridge between Claude Code Hook events and ntfy.sh, enabling real-time notifications on remote development servers.

---

## Architecture

### Data Flow

```
Claude Code Hook Event (stdin)
    ↓
claude-notify.sh
    ↓
Parse JSON + extract hook_event_name, session_id, cwd
    ↓
Build payload with metadata (hostname, timestamp, source_app)
    ↓
POST to https://ntfy.sh/${CHANNEL_ID}
    ↓ (non-blocking background subprocess)
Return immediately to Claude Code
```

### Core Principles

1. **Non-blocking execution**: Background subprocess (`&`) ensures Claude Code never waits
2. **Graceful failure**: Silent exit if channel unconfigured; never interrupts main process
3. **Zero dependencies**: Uses only `bash`, `jq`, `curl` (standard on most Linux servers)
4. **Timeout protection**: 3-second curl timeout prevents hanging connections
5. **Fire-and-forget**: Send payload and immediately return; don't wait for ntfy.sh response

---

## Scope: Phase 1 - Core Events

### Supported Hook Events

| Event | Priority | Purpose |
|-------|----------|---------|
| `PreToolUse` | 🔴 High | Capture tool invocation intent (command, file operation, etc.) |
| `PostToolUse` | 🔴 High | Record tool execution results |
| `SubagentStart` | 🔴 High | Track sub-agent creation |
| `SubagentStop` | 🔴 High | Track sub-agent completion |

**Note**: Additional events (SessionStart, Notification, etc.) deferred to Phase 2.

---

## Configuration

### Hook Registration in Claude Code

File: `~/.claude/settings.json`

```json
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
```

### Dynamic Channel Configuration

File: `~/.claude/current_channel`

```
my-unique-channel-id
```

Users configure via shell function:
```bash
claude-link my-unique-channel-id
```

---

## Script Structure

### Section 1: Setup & Configuration
- Constants (CHANNEL_FILE, NTFY_ENDPOINT, TIMEOUT_SECONDS)
- Error handling (pipefail, stderr redirects)
- Path initialization

### Section 2: Helper Functions
- `log_error()` - Debug logging to stderr
- `get_channel_id()` - Read from `~/.claude/current_channel`
- `validate_channel_id()` - Sanity check on Channel ID
- `parse_hook_json()` - Extract fields from stdin using jq
- `build_payload()` - Construct complete JSON payload
- `send_to_ntfy()` - POST to ntfy.sh in background

### Section 3: Main Execution Flow
1. Read full JSON from stdin
2. Validate input is not empty
3. Get and validate Channel ID
4. Parse hook JSON to extract key fields
5. Build complete payload with metadata
6. Send to ntfy.sh (non-blocking)
7. Exit immediately

---

## Payload Format

The script sends this JSON structure to ntfy.sh:

```json
{
  "hook_event_name": "PreToolUse|PostToolUse|SubagentStart|SubagentStop",
  "session_id": "abc123def456",
  "cwd": "/path/to/project",
  "hostname": "dev-server-01",
  "timestamp": 1715000000,
  "source_app": "claude-code",

  "tool_name": "Bash|Edit|Write|Read|Glob|Grep|Task|...",
  "tool_input": { /* tool-specific parameters */ },
  "tool_response": { /* tool result */ },
  "tool_use_id": "toolu_01ABC123...",

  "agent_id": "agent-abc123",
  "agent_type": "Explore|Plan|Bash|...",
  "agent_transcript_path": "/path/to/transcript.jsonl",
  "last_assistant_message": "Sub-agent final output"
}
```

All fields are optional except `hook_event_name`, `session_id`, `hostname`, `timestamp`, `source_app`.

---

## Error Handling

| Scenario | Behavior | Rationale |
|----------|----------|-----------|
| Missing/empty Channel ID | Log warning, exit 0 | Don't block Claude Code |
| Network error (curl fails) | Silent failure, exit 0 | Notification loss is acceptable |
| Invalid JSON input | Exit silently | Invalid input shouldn't crash |
| jq parsing error | Use safe defaults | Graceful degradation |
| stdin is empty | Exit 0 immediately | No data to send |

---

## Testing Strategy

### Unit Testing
- Mock Hook JSON payloads for each event type
- Verify jq parsing extracts correct fields
- Verify payload structure matches spec

### Integration Testing
- Configure hooks in actual Claude Code settings
- Execute commands that trigger PreToolUse/PostToolUse
- Launch sub-agents to trigger SubagentStart/SubagentStop
- Verify messages arrive at ntfy.sh
- Validate no Claude Code blocking occurs

### Deployment Testing
- Run install.sh to deploy script
- Verify file permissions and locations
- Test claude-link command
- Verify ntfy.sh endpoint is reachable

---

## Dependencies

- `bash` ≥ 4.0
- `jq` (JSON parser)
- `curl` (HTTP client)
- `hostname` command

All are standard on modern Linux systems.

---

## Installation

```bash
# 1. Create hooks directory
mkdir -p ~/.claude/hooks

# 2. Copy script (after implementation)
cp claude-notify.sh ~/.claude/hooks/claude-notify.sh
chmod +x ~/.claude/hooks/claude-notify.sh

# 3. Add shell function to ~/.zshrc or ~/.bashrc
claude-link() {
    if [ -z "$1" ]; then
        echo "Usage: claude-link <channel-id>"
        return 1
    fi
    mkdir -p ~/.claude
    echo "$1" > ~/.claude/current_channel
    echo "✓ Linked to channel: $1"
}

# 4. Configure Claude Code hooks (update ~/.claude/settings.json)
# (See Configuration section above)

# 5. Source shell rc and set channel
source ~/.zshrc
claude-link my-unique-channel-id
```

---

## Performance Requirements

- ✅ Non-blocking: Returns to Claude Code immediately
- ✅ Timeout: Maximum 3 seconds for curl operation
- ✅ Background execution: Subprocess runs in background (`&`)
- ✅ Low memory: Single pass through JSON, no intermediate storage
- ✅ No side effects: Only reads config, doesn't modify filesystem

---

## Success Criteria

- [x] Design approved
- [ ] Script implemented with all helper functions
- [ ] Handles all 4 core hook events (PreToolUse, PostToolUse, SubagentStart, SubagentStop)
- [ ] Non-blocking execution confirmed (Claude Code never waits)
- [ ] Graceful failure on missing Channel ID or network errors
- [ ] Test payloads successfully sent to ntfy.sh
- [ ] Integration tested with Claude Code hooks

---

## Future Extensions (Phase 2+)

- Additional hook events (SessionStart, Notification, SessionEnd, etc.)
- Payload filtering/transformation based on event type
- Local logging for debugging
- Metrics/telemetry collection
- Custom payload builders per event type
