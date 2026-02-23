#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test 1: Parse SessionStart"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-sessionstart.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "SessionStart" ] && echo "✓ hook_event_name correct"
[ "${PARSED[source]}" = "startup" ] && echo "✓ source field extracted"

echo "Test 2: Build SessionStart payload"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "SessionStart" ] && echo "✓ Payload hook_event_name correct"
[ "$(echo "$payload" | jq -r '.source_app')" = "claude-code" ] && echo "✓ source_app set"

echo "All SessionStart tests passed!"
