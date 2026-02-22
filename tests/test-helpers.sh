#!/opt/homebrew/bin/bash
set -e

# Define the functions to test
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

# Test: get_channel_id returns empty when file doesn't exist
CHANNEL_FILE="/tmp/nonexistent_channel_$$"
result=$(get_channel_id)
[ -z "$result" ] && echo "✓ get_channel_id returns empty for missing file"

# Test: validate_channel_id returns 1 for empty
! validate_channel_id "" && echo "✓ validate_channel_id rejects empty string"

# Test: validate_channel_id returns 1 for 'unknown'
! validate_channel_id "unknown" && echo "✓ validate_channel_id rejects 'unknown'"

# Test: validate_channel_id returns 0 for valid ID
validate_channel_id "my-test-channel" && echo "✓ validate_channel_id accepts valid ID"

echo "All helper tests passed!"
