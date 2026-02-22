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

# Stub for main - will be filled in next tasks
main() {
  exit 0
}

main "$@"
