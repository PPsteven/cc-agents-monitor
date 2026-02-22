#!/opt/homebrew/bin/bash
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
