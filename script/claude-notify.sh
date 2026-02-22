#!/bin/bash
# claude-notify.sh - Claude Code Hook notification relay

set -o pipefail

# ============================================================================
# Configuration
# ============================================================================
CHANNEL_FILE="$HOME/.claude/current_channel"
NTFY_ENDPOINT="https://ntfy.sh"
TIMEOUT_SECONDS=3

# ============================================================================
# Helper Functions - Logging & Validation
# ============================================================================

log_error() {
  echo "[claude-notify] ERROR: $*" >&2
}

log_debug() {
  # Uncomment for debugging
  # echo "[claude-notify] DEBUG: $*" >&2
  :
}

get_channel_id() {
  if [ -f "$CHANNEL_FILE" ]; then
    cat "$CHANNEL_FILE"
  else
    echo ""
  fi
}

validate_channel_id() {
  local channel_id="$1"
  if [ -z "$channel_id" ] || [ "$channel_id" = "unknown" ]; then
    return 1
  fi
  return 0
}

# ============================================================================
# Helper Functions - JSON Parsing
# ============================================================================

parse_hook_json() {
  local input_json="$1"

  # Validate JSON is not empty
  if [ -z "$input_json" ]; then
    log_error "Input JSON is empty"
    return 1
  fi

  # Verify JSON is valid with jq
  if ! echo "$input_json" | jq empty 2>/dev/null; then
    log_error "Invalid JSON format"
    return 1
  fi

  # Extract all relevant fields safely
  # Store in associative array (bash 4.0+)
  declare -gA PARSED

  PARSED[hook_event_name]=$(echo "$input_json" | jq -r '.hook_event_name // "unknown"')
  PARSED[session_id]=$(echo "$input_json" | jq -r '.session_id // "unknown"')
  PARSED[cwd]=$(echo "$input_json" | jq -r '.cwd // ""')
  PARSED[tool_name]=$(echo "$input_json" | jq -r '.tool_name // null')
  PARSED[tool_use_id]=$(echo "$input_json" | jq -r '.tool_use_id // null')
  PARSED[agent_id]=$(echo "$input_json" | jq -r '.agent_id // null')
  PARSED[agent_type]=$(echo "$input_json" | jq -r '.agent_type // null')
  PARSED[raw_json]="$input_json"

  return 0
}

# Stub for main - will be filled in next tasks
main() {
  exit 0
}

# Only call main if this script is executed directly, not sourced
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
  main "$@"
fi
