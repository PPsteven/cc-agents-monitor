#!/opt/homebrew/bin/bash
set -e

# Create a test script wrapper that properly sets the CHANNEL_FILE
TEST_CHANNEL="/tmp/test_channel_$$"
mkdir -p "$(dirname "$TEST_CHANNEL")"
echo "test-channel-$$" > "$TEST_CHANNEL"

# Test 1: Full flow with PreToolUse
echo "Test 1: End-to-end PreToolUse"
(
  export CHANNEL_FILE="$TEST_CHANNEL"
  cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json | \
    bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
)
echo "✓ Script processed PreToolUse and returned 0"

# Test 2: Full flow with SubagentStop
echo "Test 2: End-to-end SubagentStop"
(
  export CHANNEL_FILE="$TEST_CHANNEL"
  cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-stop.json | \
    bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
)
echo "✓ Script processed SubagentStop and returned 0"

# Test 3: Missing channel configuration
echo "Test 3: Handle missing channel gracefully"
rm -f "$TEST_CHANNEL"
(
  export CHANNEL_FILE="$TEST_CHANNEL"
  cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json | \
    bash /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh
)
echo "✓ Script handled missing channel gracefully"

# Cleanup
rm -f "$TEST_CHANNEL"

echo "All end-to-end tests passed!"
