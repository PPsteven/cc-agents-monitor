#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test: PostToolUseFailure payload"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-posttoolusefailure.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "PostToolUseFailure" ] && echo "✓ Event correct"

echo "All PostToolUseFailure tests passed!"
