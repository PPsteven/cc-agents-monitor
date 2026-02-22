# Testing Guide - claude-notify.sh

## Quick Start

Run all tests:
```bash
bash tests/run-all-tests.sh
```

## Individual Test Suites

### Helper Functions (Logging, Validation)
```bash
bash tests/test-helpers.sh
```

Tests:
- Channel ID validation
- Error logging
- Configuration reading

### JSON Parsing
```bash
bash tests/test-json-parsing.sh
```

Tests:
- Parsing PreToolUse events
- Parsing SubagentStart/SubagentStop events
- Rejecting invalid JSON
- Rejecting empty input

### Payload Building
```bash
bash tests/test-payload-builder.sh
```

Tests:
- Building complete payloads
- Including tool-specific fields
- Including agent-specific fields
- Preserving raw Hook data

### Send Function
```bash
bash tests/test-send-function.sh
```

Tests:
- Non-blocking execution
- Correct function signature

### End-to-End Flow
```bash
bash tests/test-end-to-end.sh
```

Tests:
- Full processing pipeline
- Handling missing configuration
- Processing all event types

## Manual Testing

### Test with Real ntfy.sh

```bash
# Set a test channel
export CHANNEL_FILE="/tmp/test_channel"
echo "test-channel-123" > "$CHANNEL_FILE"

# Send a test payload
cat tests/fixtures/hook-pretooluse.json | \
  CHANNEL_FILE="/tmp/test_channel" \
  bash script/claude-notify.sh

# Check ntfy.sh
curl https://ntfy.sh/test-channel-123/json
```

### Test with Claude Code

1. Update `~/.claude/settings.json` with hook configuration
2. Run a Claude Code command that triggers PreToolUse (e.g., read a file)
3. Check your ntfy.sh channel for the event

```bash
# Monitor channel in real-time
watch -n 1 'curl -s https://ntfy.sh/my-channel-id/json | tail -1 | jq .'
```

## Debugging

### Enable Debug Output

Edit `script/claude-notify.sh` and uncomment the log_debug function:
```bash
log_debug() {
  echo "[claude-notify] DEBUG: $*" >&2
}
```

Then run script with stderr visible:
```bash
cat tests/fixtures/hook-pretooluse.json | \
  CHANNEL_FILE="/tmp/test_channel" \
  bash script/claude-notify.sh 2>&1
```

### Verify Script Syntax

```bash
bash -n script/claude-notify.sh
```

### Check Channel Configuration

```bash
echo "Channel ID: $(cat ~/.claude/current_channel)"
echo "Settings file:"
cat ~/.claude/settings.json | jq '.hooks'
```

