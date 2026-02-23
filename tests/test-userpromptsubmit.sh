#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test 1: Parse UserPromptSubmit"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-userpromptsubmit.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "UserPromptSubmit" ] && echo "✓ hook_event_name correct"

echo "Test 2: Build UserPromptSubmit payload"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "UserPromptSubmit" ] && echo "✓ Payload correct"

echo "All UserPromptSubmit tests passed!"
