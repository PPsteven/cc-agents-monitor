#!/bin/bash
# test-install.sh - Test install.sh merge functionality

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_DIR="$SCRIPT_DIR/tmp-install-test"
SETTINGS_FILE="$TEST_DIR/.claude/settings.json"

echo "======================================"
echo "Testing install.sh merge functionality"
echo "======================================"
echo ""

# Setup test environment
setup_test_env() {
  echo "🔧 Setting up test environment..."
  rm -rf "$TEST_DIR"
  mkdir -p "$TEST_DIR/.claude/hooks"
  mkdir -p "$PROJECT_ROOT/script"
  
  # Create a dummy claude-notify.sh if it doesn't exist
  if [ ! -f "$PROJECT_ROOT/script/claude-notify.sh" ]; then
    echo "#!/bin/bash" > "$PROJECT_ROOT/script/claude-notify.sh"
    echo "echo 'Notification sent'" >> "$PROJECT_ROOT/script/claude-notify.sh"
    chmod +x "$PROJECT_ROOT/script/claude-notify.sh"
  fi
  
  # Mock HOME to test directory
  export HOME="$TEST_DIR"
  echo "  ✓ Test environment ready at: $TEST_DIR"
  echo ""
}

# Test Case 1: Fresh install (no settings.json exists)
test_fresh_install() {
  echo "📋 Test 1: Fresh install (no existing settings.json)"
  echo "─────────────────────────────────────────────────"
  
  rm -f "$SETTINGS_FILE"
  
  bash "$PROJECT_ROOT/install.sh" > /dev/null 2>&1
  
  if [ ! -f "$SETTINGS_FILE" ]; then
    echo "  ✗ FAILED: settings.json not created"
    return 1
  fi
  
  if ! jq -e '.hooks.PreToolUse' "$SETTINGS_FILE" > /dev/null; then
    echo "  ✗ FAILED: PreToolUse hook not found"
    return 1
  fi
  
  hook_count=$(jq '.hooks | keys | length' "$SETTINGS_FILE")
  if [ "$hook_count" != "4" ]; then
    echo "  ✗ FAILED: Expected 4 hooks, got $hook_count"
    return 1
  fi
  
  echo "  ✓ PASSED: Fresh settings.json created with 4 hooks"
  echo ""
  return 0
}

# Test Case 2: Merge with existing configuration
test_merge_existing_config() {
  echo "📋 Test 2: Merge with existing configuration"
  echo "─────────────────────────────────────────────────"
  
  # Create existing settings with other config
  cat > "$SETTINGS_FILE" << 'EOF'
{
  "env": {
    "ANTHROPIC_BASE_URL": "https://example.com",
    "ANTHROPIC_MODEL": "test-model"
  },
  "enabledPlugins": {
    "test-plugin": true
  },
  "alwaysThinkingEnabled": true,
  "hooks": {
    "PermissionRequest": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "echo 'existing hook'"
          }
        ]
      }
    ]
  }
}
EOF
  
  bash "$PROJECT_ROOT/install.sh" > /dev/null 2>&1
  
  # Check if existing config is preserved
  if ! jq -e '.env.ANTHROPIC_BASE_URL' "$SETTINGS_FILE" | grep -q "example.com"; then
    echo "  ✗ FAILED: env config was lost"
    return 1
  fi
  
  if ! jq -e '.enabledPlugins."test-plugin"' "$SETTINGS_FILE" | grep -q "true"; then
    echo "  ✗ FAILED: enabledPlugins config was lost"
    return 1
  fi
  
  if ! jq -e '.hooks.PermissionRequest' "$SETTINGS_FILE" > /dev/null; then
    echo "  ✗ FAILED: Existing hook was lost"
    return 1
  fi
  
  if ! jq -e '.hooks.PreToolUse' "$SETTINGS_FILE" > /dev/null; then
    echo "  ✗ FAILED: New PreToolUse hook not added"
    return 1
  fi
  
  hook_count=$(jq '.hooks | keys | length' "$SETTINGS_FILE")
  if [ "$hook_count" != "5" ]; then
    echo "  ✗ FAILED: Expected 5 hooks (1 existing + 4 new), got $hook_count"
    return 1
  fi
  
  echo "  ✓ PASSED: All existing config preserved + new hooks added"
  echo "  ✓ Verified: env, enabledPlugins, existing hooks intact"
  echo "  ✓ Verified: 5 total hooks (1 original + 4 new)"
  echo ""
  return 0
}

# Test Case 3: Re-running install (idempotency)
test_idempotency() {
  echo "📋 Test 3: Re-running install (idempotency)"
  echo "─────────────────────────────────────────────────"
  
  # Run install twice
  bash "$PROJECT_ROOT/install.sh" > /dev/null 2>&1
  cp "$SETTINGS_FILE" "$TEST_DIR/first_run.json"
  
  bash "$PROJECT_ROOT/install.sh" > /dev/null 2>&1
  cp "$SETTINGS_FILE" "$TEST_DIR/second_run.json"
  
  if ! diff "$TEST_DIR/first_run.json" "$TEST_DIR/second_run.json" > /dev/null; then
    echo "  ✗ FAILED: Running install twice produces different results"
    return 1
  fi
  
  echo "  ✓ PASSED: Running install multiple times is idempotent"
  echo ""
  return 0
}

# Test Case 4: JSON validity
test_json_validity() {
  echo "📋 Test 4: JSON validity check"
  echo "─────────────────────────────────────────────────"
  
  if ! jq empty "$SETTINGS_FILE" 2>/dev/null; then
    echo "  ✗ FAILED: Generated JSON is invalid"
    return 1
  fi
  
  echo "  ✓ PASSED: Generated JSON is valid"
  echo ""
  return 0
}

# Test Case 5: Backup creation
test_backup_creation() {
  echo "📋 Test 5: Backup file creation"
  echo "─────────────────────────────────────────────────"
  
  # Fresh start for this test
  rm -rf "$TEST_DIR/.claude"
  mkdir -p "$TEST_DIR/.claude"
  
  # Create initial file
  echo '{"test": "data"}' > "$SETTINGS_FILE"
  
  # Count backups before
  backup_count_before=$(ls "$TEST_DIR/.claude/"settings.json.backup.* 2>/dev/null | wc -l | tr -d ' ')
  
  bash "$PROJECT_ROOT/install.sh" > /dev/null 2>&1
  
  # Count backups after
  backup_count_after=$(ls "$TEST_DIR/.claude/"settings.json.backup.* 2>/dev/null | wc -l | tr -d ' ')
  
  if [ "$backup_count_after" -le "$backup_count_before" ]; then
    echo "  ✗ FAILED: Backup file not created (before: $backup_count_before, after: $backup_count_after)"
    ls -la "$TEST_DIR/.claude/" 2>/dev/null || true
    return 1
  fi
  
  echo "  ✓ PASSED: Backup file created successfully"
  echo "  ✓ Backups: $backup_count_before → $backup_count_after"
  echo ""
  return 0
}

# Run all tests
run_all_tests() {
  setup_test_env
  
  failed_tests=0
  total_tests=5
  
  test_fresh_install || ((failed_tests++))
  test_merge_existing_config || ((failed_tests++))
  test_idempotency || ((failed_tests++))
  test_json_validity || ((failed_tests++))
  test_backup_creation || ((failed_tests++))
  
  echo "======================================"
  echo "Test Summary"
  echo "======================================"
  echo "Total tests: $total_tests"
  echo "Passed: $((total_tests - failed_tests))"
  echo "Failed: $failed_tests"
  echo ""
  
  if [ $failed_tests -eq 0 ]; then
    echo "✅ All tests passed!"
    echo ""
    echo "📁 Test output saved to: $TEST_DIR"
    echo "🔍 Final settings.json:"
    jq . "$SETTINGS_FILE"
    return 0
  else
    echo "❌ Some tests failed!"
    return 1
  fi
}

# Cleanup
cleanup() {
  echo ""
  read -p "Clean up test directory? [y/N] " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "$TEST_DIR"
    echo "✓ Test directory cleaned up"
  else
    echo "Test directory preserved at: $TEST_DIR"
  fi
}

# Main execution
trap cleanup EXIT
run_all_tests
