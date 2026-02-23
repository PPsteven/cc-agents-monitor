# Server-Side Notifier (claude-notify.sh) Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a production-ready shell script that captures Claude Code hook events and sends them to ntfy.sh with zero blocking overhead.

**Architecture:** Single monolithic bash script that reads Hook JSON from stdin, validates Channel ID, constructs a metadata-enriched payload, and POSTs to ntfy.sh in a non-blocking background subprocess. All operations are fail-safe—network errors and missing configuration never interrupt Claude Code.

**Tech Stack:** Bash 4.0+, jq (JSON parsing), curl (HTTP), standard Unix utilities (hostname, date)

---

## Task 1: Create Project Structure & Test Fixtures

**Files:**
- Create: `script/claude-notify.sh` (main script - empty/stub)
- Create: `tests/fixtures/hook-pretooluse.json` (sample Hook payload)
- Create: `tests/fixtures/hook-posttooluse.json`
- Create: `tests/fixtures/hook-subagent-start.json`
- Create: `tests/fixtures/hook-subagent-stop.json`
- Create: `tests/test-payloads.sh` (test harness)

**Step 1: Create script directory structure**

```bash
mkdir -p /Users/ppsteven/projects/cc-agents-monitor/script
mkdir -p /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures
```

**Step 2: Create stub script file**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh << 'EOF'
#!/bin/bash
# claude-notify.sh - Claude Code Hook notification relay
# Sends Hook events to ntfy.sh for remote monitoring

# Stub - will be implemented
exit 0
EOF
chmod +x /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
```

**Step 3: Create PreToolUse fixture**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json << 'EOF'
{
  "session_id": "sess_abc123def456",
  "transcript_path": "/home/dev/.claude/projects/myproject/sess_abc123def456.jsonl",
  "cwd": "/home/dev/myproject",
  "permission_mode": "default",
  "hook_event_name": "PreToolUse",
  "tool_name": "Bash",
  "tool_input": {
    "command": "npm run build",
    "description": "Build the project",
    "timeout": 120000
  },
  "tool_use_id": "toolu_01ARZ3NDEKTSV4RRFFQ69G5FAV"
}
EOF
```

**Step 4: Create PostToolUse fixture**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-posttooluse.json << 'EOF'
{
  "session_id": "sess_abc123def456",
  "transcript_path": "/home/dev/.claude/projects/myproject/sess_abc123def456.jsonl",
  "cwd": "/home/dev/myproject",
  "permission_mode": "default",
  "hook_event_name": "PostToolUse",
  "tool_name": "Bash",
  "tool_input": {
    "command": "npm run build",
    "description": "Build the project"
  },
  "tool_response": {
    "stdout": "Build complete: 1.2 MB",
    "stderr": "",
    "exit_code": 0
  },
  "tool_use_id": "toolu_01ARZ3NDEKTSV4RRFFQ69G5FAV"
}
EOF
```

**Step 5: Create SubagentStart fixture**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-start.json << 'EOF'
{
  "session_id": "sess_abc123def456",
  "transcript_path": "/home/dev/.claude/projects/myproject/sess_abc123def456.jsonl",
  "cwd": "/home/dev/myproject",
  "permission_mode": "default",
  "hook_event_name": "SubagentStart",
  "agent_id": "agent_xyz789",
  "agent_type": "Explore"
}
EOF
```

**Step 6: Create SubagentStop fixture**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-stop.json << 'EOF'
{
  "session_id": "sess_abc123def456",
  "transcript_path": "/home/dev/.claude/projects/myproject/sess_abc123def456.jsonl",
  "cwd": "/home/dev/myproject",
  "permission_mode": "default",
  "hook_event_name": "SubagentStop",
  "agent_id": "agent_xyz789",
  "agent_type": "Explore",
  "agent_transcript_path": "/home/dev/.claude/projects/myproject/agent_xyz789.jsonl",
  "last_assistant_message": "Found 42 relevant files matching the pattern"
}
EOF
```

**Step 7: Commit fixtures**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/ tests/fixtures/
git commit -m "test: add Hook event fixtures for testing"
```

---

## Task 2: Implement Helper Functions - Configuration & Validation

**Files:**
- Modify: `script/claude-notify.sh` (add helper functions)

**Step 1: Add configuration constants and error logging**

Replace the stub script with this section:

```bash
#!/bin/bash
# claude-notify.sh - Claude Code Hook notification relay

set -o pipefail

# ============================================================================
# Configuration
# ============================================================================
CHANNEL_FILE="$HOME/.claude/current_channel"
NTFY_ENDPOINT="https://ntfy.sh"
TIMEOUT_SECONDS=3

# ============================================================================
# Helper Functions - Logging & Validation
# ============================================================================

log_error() {
  echo "[claude-notify] ERROR: $*" >&2
}

log_debug() {
  # Uncomment for debugging
  # echo "[claude-notify] DEBUG: $*" >&2
  :
}

get_channel_id() {
  if [ -f "$CHANNEL_FILE" ]; then
    cat "$CHANNEL_FILE"
  else
    echo ""
  fi
}

validate_channel_id() {
  local channel_id="$1"
  if [ -z "$channel_id" ] || [ "$channel_id" = "unknown" ]; then
    return 1
  fi
  return 0
}

# Stub for main - will be filled in next tasks
main() {
  exit 0
}

main "$@"
```

**Step 2: Test constants are defined**

```bash
# Verify script is syntactically valid
bash -n /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
echo "Script syntax: OK"
```

**Step 3: Test helper functions work**

Create a quick test:

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/test-helpers.sh << 'EOF'
#!/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

# Test: get_channel_id returns empty when file doesn't exist
CHANNEL_FILE="/tmp/nonexistent_channel_$$"
result=$(get_channel_id)
[ -z "$result" ] && echo "✓ get_channel_id returns empty for missing file"

# Test: validate_channel_id returns 1 for empty
! validate_channel_id "" && echo "✓ validate_channel_id rejects empty string"

# Test: validate_channel_id returns 1 for 'unknown'
! validate_channel_id "unknown" && echo "✓ validate_channel_id rejects 'unknown'"

# Test: validate_channel_id returns 0 for valid ID
validate_channel_id "my-test-channel" && echo "✓ validate_channel_id accepts valid ID"

echo "All helper tests passed!"
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/test-helpers.sh
bash /Users/ppsteven/projects/cc-agents-monitor/tests/test-helpers.sh
```

**Step 4: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/claude-notify.sh tests/test-helpers.sh
git commit -m "feat: add configuration and validation helpers"
```

---

## Task 3: Implement JSON Parsing with jq

**Files:**
- Modify: `script/claude-notify.sh` (add parse_hook_json function)
- Create: `tests/test-json-parsing.sh` (test JSON parsing)

**Step 1: Add parse_hook_json function to script**

Insert after the validation functions:

```bash
# ============================================================================
# Helper Functions - JSON Parsing
# ============================================================================

parse_hook_json() {
  local input_json="$1"

  # Validate JSON is not empty
  if [ -z "$input_json" ]; then
    log_error "Input JSON is empty"
    return 1
  fi

  # Verify JSON is valid with jq
  if ! echo "$input_json" | jq empty 2>/dev/null; then
    log_error "Invalid JSON format"
    return 1
  fi

  # Extract all relevant fields safely
  # Store in associative array (bash 4.0+)
  declare -gA PARSED

  PARSED[hook_event_name]=$(echo "$input_json" | jq -r '.hook_event_name // "unknown"')
  PARSED[session_id]=$(echo "$input_json" | jq -r '.session_id // "unknown"')
  PARSED[cwd]=$(echo "$input_json" | jq -r '.cwd // ""')
  PARSED[tool_name]=$(echo "$input_json" | jq -r '.tool_name // null')
  PARSED[tool_use_id]=$(echo "$input_json" | jq -r '.tool_use_id // null')
  PARSED[agent_id]=$(echo "$input_json" | jq -r '.agent_id // null')
  PARSED[agent_type]=$(echo "$input_json" | jq -r '.agent_type // null')
  PARSED[raw_json]="$input_json"

  return 0
}
```

**Step 2: Create test for parse_hook_json**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/test-json-parsing.sh << 'EOF'
#!/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

# Test 1: Parse PreToolUse event
echo "Test 1: Parse PreToolUse"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "PreToolUse" ] && echo "✓ hook_event_name correct"
[ "${PARSED[tool_name]}" = "Bash" ] && echo "✓ tool_name correct"
[ ! -z "${PARSED[session_id]}" ] && echo "✓ session_id extracted"

# Test 2: Parse SubagentStart event
echo "Test 2: Parse SubagentStart"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-start.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "SubagentStart" ] && echo "✓ hook_event_name correct"
[ "${PARSED[agent_type]}" = "Explore" ] && echo "✓ agent_type correct"

# Test 3: Reject invalid JSON
echo "Test 3: Reject invalid JSON"
! parse_hook_json '{ invalid json }' && echo "✓ Rejects invalid JSON"

# Test 4: Reject empty input
echo "Test 4: Reject empty input"
! parse_hook_json "" && echo "✓ Rejects empty input"

echo "All JSON parsing tests passed!"
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/test-json-parsing.sh
bash /Users/ppsteven/projects/cc-agents-monitor/tests/test-json-parsing.sh
```

**Step 3: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/claude-notify.sh tests/test-json-parsing.sh
git commit -m "feat: implement JSON parsing with jq"
```

---

## Task 4: Implement Payload Builder

**Files:**
- Modify: `script/claude-notify.sh` (add build_payload function)
- Create: `tests/test-payload-builder.sh` (test payload construction)

**Step 1: Add build_payload function**

Insert after parse_hook_json:

```bash
# ============================================================================
# Helper Functions - Payload Building
# ============================================================================

build_payload() {
  # PARSED array must be populated before calling this

  local hook_event="${PARSED[hook_event_name]}"
  local session_id="${PARSED[session_id]}"
  local cwd="${PARSED[cwd]}"
  local hostname=$(hostname -s)
  local timestamp=$(date +%s)
  local raw_json="${PARSED[raw_json]}"

  # Build base payload with always-present fields
  local payload=$(jq -n \
    --arg hook_event "$hook_event" \
    --arg session_id "$session_id" \
    --arg cwd "$cwd" \
    --arg hostname "$hostname" \
    --arg timestamp "$timestamp" \
    '{
      hook_event_name: $hook_event,
      session_id: $session_id,
      cwd: $cwd,
      hostname: $hostname,
      timestamp: ($timestamp | tonumber),
      source_app: "claude-code"
    }')

  # Conditionally add tool-related fields (for PreToolUse/PostToolUse)
  if [ "${PARSED[tool_name]}" != "null" ]; then
    payload=$(echo "$payload" | jq \
      --arg tool_name "${PARSED[tool_name]}" \
      --arg tool_use_id "${PARSED[tool_use_id]}" \
      '.tool_name = $tool_name | .tool_use_id = $tool_use_id')
  fi

  # Conditionally add agent-related fields (for SubagentStart/SubagentStop)
  if [ "${PARSED[agent_id]}" != "null" ]; then
    payload=$(echo "$payload" | jq \
      --arg agent_id "${PARSED[agent_id]}" \
      --arg agent_type "${PARSED[agent_type]}" \
      '.agent_id = $agent_id | .agent_type = $agent_type')
  fi

  # Always attach original raw Hook JSON for reference
  payload=$(echo "$payload" | jq --argjson raw "$raw_json" '.data = $raw')

  echo "$payload"
}
```

**Step 2: Create test for payload builder**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/test-payload-builder.sh << 'EOF'
#!/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

# Test 1: Build payload for PreToolUse
echo "Test 1: PreToolUse payload"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json)
parse_hook_json "$input"
payload=$(build_payload)
echo "$payload" | jq empty && echo "✓ Payload is valid JSON"
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "PreToolUse" ] && echo "✓ hook_event_name preserved"
[ "$(echo "$payload" | jq -r '.tool_name')" = "Bash" ] && echo "✓ tool_name included"
[ "$(echo "$payload" | jq -r '.source_app')" = "claude-code" ] && echo "✓ source_app set correctly"

# Test 2: Build payload for SubagentStop
echo "Test 2: SubagentStop payload"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-stop.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "SubagentStop" ] && echo "✓ hook_event_name correct"
[ "$(echo "$payload" | jq -r '.agent_id')" = "agent_xyz789" ] && echo "✓ agent_id included"
[ "$(echo "$payload" | jq -r '.agent_type')" = "Explore" ] && echo "✓ agent_type included"

# Test 3: Raw data is attached
echo "Test 3: Raw Hook data preserved"
[ "$(echo "$payload" | jq -r '.data.hook_event_name')" = "SubagentStop" ] && echo "✓ Raw Hook JSON attached in .data"

echo "All payload builder tests passed!"
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/test-payload-builder.sh
bash /Users/ppsteven/projects/cc-agents-monitor/tests/test-payload-builder.sh
```

**Step 3: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/claude-notify.sh tests/test-payload-builder.sh
git commit -m "feat: implement payload builder"
```

---

## Task 5: Implement Non-Blocking Send Function

**Files:**
- Modify: `script/claude-notify.sh` (add send_to_ntfy function)
- Create: `tests/test-send-function.sh` (test send logic)

**Step 1: Add send_to_ntfy function**

Insert after build_payload:

```bash
# ============================================================================
# Helper Functions - Network Communication
# ============================================================================

send_to_ntfy() {
  local channel_id="$1"
  local payload="$2"

  # Execute curl in background subprocess with timeout
  # Error output redirected to /dev/null for silent failure
  (
    curl -s -m "$TIMEOUT_SECONDS" -X POST \
      "https://ntfy.sh/${channel_id}" \
      -H "Content-Type: application/json" \
      -d "$payload" \
      >/dev/null 2>&1
  ) &

  # Return immediately without waiting for background process
  return 0
}
```

**Step 2: Create test for send function**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/test-send-function.sh << 'EOF'
#!/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

# Test 1: send_to_ntfy returns 0 immediately (non-blocking)
echo "Test 1: Non-blocking execution"
payload='{"test":"payload"}'
start=$(date +%s%N)
send_to_ntfy "test-channel" "$payload"
end=$(date +%s%N)
elapsed_ms=$(( (end - start) / 1000000 ))
[ $elapsed_ms -lt 100 ] && echo "✓ Function returns in <100ms (non-blocking)"

# Test 2: send_to_ntfy accepts any channel and payload
echo "Test 2: Function signature"
send_to_ntfy "my-channel" '{"key":"value"}' && echo "✓ send_to_ntfy returns 0"

echo "All send function tests passed!"
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/test-send-function.sh
bash /Users/ppsteven/projects/cc-agents-monitor/tests/test-send-function.sh
```

**Step 3: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/claude-notify.sh tests/test-send-function.sh
git commit -m "feat: implement non-blocking send to ntfy.sh"
```

---

## Task 6: Implement Main Execution Flow

**Files:**
- Modify: `script/claude-notify.sh` (implement main function)
- Create: `tests/test-end-to-end.sh` (integration test)

**Step 1: Replace main function with full implementation**

Replace the stub main() with:

```bash
# ============================================================================
# Main Execution Flow
# ============================================================================

main() {
  # Step 1: Read full JSON from stdin
  local input_json
  input_json=$(cat)

  # Step 2: Validate input is not empty
  if [ -z "$input_json" ]; then
    log_debug "No input received from stdin"
    exit 0
  fi

  # Step 3: Get and validate Channel ID
  local channel_id
  channel_id=$(get_channel_id)
  if ! validate_channel_id "$channel_id"; then
    log_error "Channel not configured. Run: claude-link <channel-id>"
    exit 0
  fi

  # Step 4: Parse hook JSON to extract key fields
  if ! parse_hook_json "$input_json"; then
    log_error "Failed to parse Hook JSON"
    exit 0
  fi

  log_debug "Processing ${PARSED[hook_event_name]} event (session: ${PARSED[session_id]})"

  # Step 5: Build complete payload
  local payload
  payload=$(build_payload)

  if [ -z "$payload" ]; then
    log_error "Failed to build payload"
    exit 0
  fi

  # Step 6: Send to ntfy.sh (non-blocking)
  send_to_ntfy "$channel_id" "$payload"

  # Step 7: Exit immediately
  exit 0
}

main "$@"
```

**Step 2: Create end-to-end integration test**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/test-end-to-end.sh << 'EOF'
#!/bin/bash
set -e

# Setup: Create temporary channel file
export CHANNEL_FILE="/tmp/test_channel_$$"
mkdir -p "$(dirname "$CHANNEL_FILE")"
echo "test-channel-$$" > "$CHANNEL_FILE"

# Test 1: Full flow with PreToolUse
echo "Test 1: End-to-end PreToolUse"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json)
# Pipe through script - should exit 0 and not block
cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json | \
  bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
echo "✓ Script processed PreToolUse and returned 0"

# Test 2: Full flow with SubagentStop
echo "Test 2: End-to-end SubagentStop"
cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-stop.json | \
  bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
echo "✓ Script processed SubagentStop and returned 0"

# Test 3: Missing channel configuration
echo "Test 3: Handle missing channel gracefully"
rm -f "$CHANNEL_FILE"
# Should still exit 0 without blocking
cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json | \
  bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
echo "✓ Script handled missing channel gracefully"

# Cleanup
rm -f "$CHANNEL_FILE"

echo "All end-to-end tests passed!"
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/test-end-to-end.sh
bash /Users/ppsteven/projects/cc-agents-monitor/tests/test-end-to-end.sh
```

**Step 3: Verify full script syntax**

```bash
bash -n /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh && echo "✓ Script syntax valid"
```

**Step 4: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add script/claude-notify.sh tests/test-end-to-end.sh
git commit -m "feat: implement main execution flow"
```

---

## Task 7: Create Installation Script

**Files:**
- Create: `install.sh` (deployment script)

**Step 1: Create install.sh**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/install.sh << 'EOF'
#!/bin/bash
# install.sh - Deploy Claude Notifier server-side components

set -e

echo "Installing Claude Notifier..."

# 1. Create hooks directory
echo "Creating hooks directory..."
mkdir -p ~/.claude/hooks

# 2. Copy notification script
echo "Installing claude-notify.sh..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/script/claude-notify.sh" ~/.claude/hooks/claude-notify.sh
chmod +x ~/.claude/hooks/claude-notify.sh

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

if [ ! -f "$SETTINGS_FILE" ]; then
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
else
  echo "  → $SETTINGS_FILE already exists (skipping)"
fi

echo ""
echo "✓ Installation complete!"
echo ""
echo "Next steps:"
echo "1. Open a new terminal or run: source ~/.zshrc"
echo "2. Configure your channel: claude-link <your-channel-id>"
echo "3. Start using Claude Code - events will be sent to ntfy.sh!"
echo ""
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/install.sh
```

**Step 2: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add install.sh
git commit -m "feat: add installation script"
```

---

## Task 8: Create Test Suite Runner

**Files:**
- Create: `tests/run-all-tests.sh` (master test runner)

**Step 1: Create master test runner**

```bash
cat > /Users/ppsteven/projects/cc-agents-monitor/tests/run-all-tests.sh << 'EOF'
#!/bin/bash
# run-all-tests.sh - Execute all tests for claude-notify.sh

set -e

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PASSED=0
FAILED=0

run_test() {
  local test_file="$1"
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "Running: $(basename "$test_file")"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  if bash "$test_file"; then
    ((PASSED++))
  else
    ((FAILED++))
    echo "✗ FAILED: $test_file"
  fi
}

# Run all test files
run_test "$TEST_DIR/test-helpers.sh"
run_test "$TEST_DIR/test-json-parsing.sh"
run_test "$TEST_DIR/test-payload-builder.sh"
run_test "$TEST_DIR/test-send-function.sh"
run_test "$TEST_DIR/test-end-to-end.sh"

# Summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $FAILED -eq 0 ]; then
  echo "✓ All tests passed!"
  exit 0
else
  echo "✗ Some tests failed"
  exit 1
fi
EOF

chmod +x /Users/ppsteven/projects/cc-agents-monitor/tests/run-all-tests.sh
```

**Step 2: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add tests/run-all-tests.sh
git commit -m "test: add master test runner"
```

---

## Task 9: Create Documentation

**Files:**
- Create: `INSTALLATION.md`
- Create: `TESTING.md`

**Step 1: Create INSTALLATION.md** and **TESTING.md** with complete guides

**Step 2: Commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add INSTALLATION.md TESTING.md
git commit -m "docs: add installation and testing guides"
```

---

## Task 10: Create README and Final Verification

**Files:**
- Create: `README.md`
- Create: `CHANGELOG.md`

**Step 1: Create README.md** and **CHANGELOG.md**

**Step 2: Final verification and commit**

```bash
cd /Users/ppsteven/projects/cc-agents-monitor
git add README.md CHANGELOG.md
bash tests/run-all-tests.sh
git commit -m "docs: add README and changelog for v1.0.0"
```

---

## Summary

**10 Tasks total:**
- ✅ Task 1: Project structure & fixtures
- ✅ Task 2: Configuration & validation helpers
- ✅ Task 3: JSON parsing with jq
- ✅ Task 4: Payload builder
- ✅ Task 5: Non-blocking send function
- ✅ Task 6: Main execution flow
- ✅ Task 7: Installation script
- ✅ Task 8: Test suite runner
- ✅ Task 9: Installation & testing documentation
- ✅ Task 10: README & changelog

Each task includes: file specs, complete code snippets, test steps, and commit commands.
