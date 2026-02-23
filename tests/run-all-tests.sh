#!/opt/homebrew/bin/bash
# run-all-tests.sh - Execute all tests for claude-notify.sh

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PASSED=0
FAILED=0

run_test() {
  local test_file="$1"
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "Running: $(basename "$test_file")"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  if /opt/homebrew/bin/bash "$test_file"; then
    ((PASSED++))
  else
    ((FAILED++))
    echo "✗ FAILED: $test_file"
  fi
}

# Run all test files
run_test "$TEST_DIR/test-helpers.sh"
run_test "$TEST_DIR/test-json-parsing.sh"
run_test "$TEST_DIR/test-payload-builder.sh"
run_test "$TEST_DIR/test-send-function.sh"
run_test "$TEST_DIR/test-end-to-end.sh"
run_test "$TEST_DIR/test-sessionstart.sh"
run_test "$TEST_DIR/test-userpromptsubmit.sh"
run_test "$TEST_DIR/test-posttoolusefailure.sh"
run_test "$TEST_DIR/test-permissionrequest.sh"
run_test "$TEST_DIR/test-notification.sh"
run_test "$TEST_DIR/test-stop.sh"
run_test "$TEST_DIR/test-other-events.sh"
run_test "$TEST_DIR/test-worktree-events.sh"

# Summary
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $FAILED -eq 0 ]; then
  echo "✓ All tests passed!"
  exit 0
else
  echo "✗ Some tests failed"
  exit 1
fi
