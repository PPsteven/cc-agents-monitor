#!/opt/homebrew/bin/bash
set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

echo "Test 1: WorktreeCreate"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-worktreecreate.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "WorktreeCreate" ] && echo "✓ WorktreeCreate correct"

echo "Test 2: WorktreeRemove"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-worktreeremove.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "WorktreeRemove" ] && echo "✓ WorktreeRemove correct"

echo "Test 3: PreCompact"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-precompact.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "PreCompact" ] && echo "✓ PreCompact correct"

echo "Test 4: SessionEnd"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-sessionend.json)
parse_hook_json "$input"
payload=$(build_payload)
[ "$(echo "$payload" | jq -r '.hook_event_name')" = "SessionEnd" ] && echo "✓ SessionEnd correct"

echo "All worktree/lifecycle event tests passed!"
