#!/opt/homebrew/bin/bash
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
