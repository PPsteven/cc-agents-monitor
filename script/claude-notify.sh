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

  # Extract all relevant fields safely using jq to parse and store in variables
  PARSED_HOOK_EVENT_NAME=$(echo "$input_json" | jq -r '.hook_event_name // "unknown"')
  PARSED_SESSION_ID=$(echo "$input_json" | jq -r '.session_id // "unknown"')
  PARSED_CWD=$(echo "$input_json" | jq -r '.cwd // ""')
  PARSED_TOOL_NAME=$(echo "$input_json" | jq -r '.tool_name // null')
  PARSED_TOOL_USE_ID=$(echo "$input_json" | jq -r '.tool_use_id // null')
  PARSED_AGENT_ID=$(echo "$input_json" | jq -r '.agent_id // null')
  PARSED_AGENT_TYPE=$(echo "$input_json" | jq -r '.agent_type // null')
  PARSED_RAW_JSON="$input_json"

  return 0
}

# ============================================================================
# Helper Functions - Payload Building
# ============================================================================

build_payload() {
  # PARSED_* variables must be populated before calling this

  local hook_event="$PARSED_HOOK_EVENT_NAME"
  local session_id="$PARSED_SESSION_ID"
  local cwd="$PARSED_CWD"
  local hostname=$(hostname -s)
  local timestamp=$(date +%s)
  local raw_json="$PARSED_RAW_JSON"

  # Build base payload with always-present fields
  local payload=$(jq -n \
    --arg hook_event "$hook_event" \
    --arg session_id "$session_id" \
    --arg cwd "$cwd" \
    --arg hostname "$hostname" \
    --arg timestamp "$timestamp" \
    '{
      hook_event_name: $hook_event,
      session_id: $session_id,
      cwd: $cwd,
      hostname: $hostname,
      timestamp: ($timestamp | tonumber),
      source_app: "claude-code"
    }')

  # Conditionally add tool-related fields (for PreToolUse/PostToolUse)
  if [ "$PARSED_TOOL_NAME" != "null" ]; then
    payload=$(echo "$payload" | jq \
      --arg tool_name "$PARSED_TOOL_NAME" \
      --arg tool_use_id "$PARSED_TOOL_USE_ID" \
      '.tool_name = $tool_name | .tool_use_id = $tool_use_id')
  fi

  # Conditionally add agent-related fields (for SubagentStart/SubagentStop)
  if [ "$PARSED_AGENT_ID" != "null" ]; then
    payload=$(echo "$payload" | jq \
      --arg agent_id "$PARSED_AGENT_ID" \
      --arg agent_type "$PARSED_AGENT_TYPE" \
      '.agent_id = $agent_id | .agent_type = $agent_type')
  fi

  # Always attach original raw Hook JSON for reference
  payload=$(echo "$payload" | jq --argjson raw "$raw_json" '.data = $raw')

  echo "$payload"
}


# ============================================================================
# Helper Functions - Network Communication
# ============================================================================

send_to_ntfy() {
  local channel_id="$1"
  local payload="$2"

  # Execute curl in background subprocess with timeout
  # Error output redirected to /dev/null for silent failure
  (
    curl -s -m "$TIMEOUT_SECONDS" -X POST       "https://ntfy.sh/${channel_id}"       -H "Content-Type: application/json"       -d "$payload"       >/dev/null 2>&1
  ) &

  # Return immediately without waiting for background process
  return 0
}

# ============================================================================
# Main Execution Flow
# ============================================================================

main() {
  # Step 1: Read full JSON from stdin
  local input_json
  input_json=$(cat)

  # Step 2: Validate input is not empty
  if [ -z "$input_json" ]; then
    log_debug "No input received from stdin"
    exit 0
  fi

  # Step 3: Get and validate Channel ID
  local channel_id
  channel_id=$(get_channel_id)
  if ! validate_channel_id "$channel_id"; then
    log_error "Channel not configured. Run: claude-link <channel-id>"
    exit 0
  fi

  # Step 4: Parse hook JSON to extract key fields
  if ! parse_hook_json "$input_json"; then
    log_error "Failed to parse Hook JSON"
    exit 0
  fi

  log_debug "Processing ${PARSED_HOOK_EVENT_NAME} event (session: ${PARSED_SESSION_ID})"

  # Step 5: Build complete payload
  local payload
  payload=$(build_payload)

  if [ -z "$payload" ]; then
    log_error "Failed to build payload"
    exit 0
  fi

  # Step 6: Send to ntfy.sh (non-blocking)
  send_to_ntfy "$channel_id" "$payload"

  # Step 7: Exit immediately
  exit 0
}

# Only call main if this script is executed directly, not sourced
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
  main "$@"
fi
