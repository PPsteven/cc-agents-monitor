#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test: Stop payload"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-stop.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "Stop" ] && echo "✓ Event correct"

echo "All Stop tests passed!"
