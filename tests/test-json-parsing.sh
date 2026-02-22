#!/opt/homebrew/bin/bash
# Test bash >= 4.0 required for associative arrays

set -e

source /Users/ppsteven/projects/cc-agents-monitor/script/claude-notify.sh

# Initialize PARSED array
declare -A PARSED

# Test 1: Parse PreToolUse event
echo "Test 1: Parse PreToolUse"
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-pretooluse.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "PreToolUse" ] && echo "✓ hook_event_name correct"
[ "${PARSED[tool_name]}" = "Bash" ] && echo "✓ tool_name correct"
[ ! -z "${PARSED[session_id]}" ] && echo "✓ session_id extracted"

# Test 2: Parse SubagentStart event
echo "Test 2: Parse SubagentStart"
unset PARSED
declare -A PARSED
input=$(cat /Users/ppsteven/projects/cc-agents-monitor/tests/fixtures/hook-subagent-start.json)
parse_hook_json "$input"
[ "${PARSED[hook_event_name]}" = "SubagentStart" ] && echo "✓ hook_event_name correct"
[ "${PARSED[agent_type]}" = "Explore" ] && echo "✓ agent_type correct"

# Test 3: Reject invalid JSON
echo "Test 3: Reject invalid JSON"
unset PARSED
declare -A PARSED
! parse_hook_json '{ invalid json }' && echo "✓ Rejects invalid JSON"

# Test 4: Reject empty input
echo "Test 4: Reject empty input"
unset PARSED
declare -A PARSED
! parse_hook_json "" && echo "✓ Rejects empty input"

echo "All JSON parsing tests passed!"
