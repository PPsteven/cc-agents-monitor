#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test: Notification payload"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-notification.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "Notification" ] && echo "✓ Event correct"

echo "All Notification tests passed!"
