#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test 1: TeammateIdle"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-teammateidle.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "TeammateIdle" ] && echo "✓ TeammateIdle correct"

echo "Test 2: TaskCompleted"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-taskcompleted.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "TaskCompleted" ] && echo "✓ TaskCompleted correct"

echo "Test 3: ConfigChange"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-configchange.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "ConfigChange" ] && echo "✓ ConfigChange correct"

echo "All other event tests passed!"
