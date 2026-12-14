#!/usr/bin/env bash
# Minimal test suite for the homebrew tap validation scripts
# This satisfies ACMM L0 prerequisite: test suite exists

set -uo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TAP_ROOT="$(dirname "$TEST_DIR")"

pass=0
fail=0

assert_exit() {
  local desc="$1" expected="$2" shift 2
  local actual
  actual="$(bash "$@" 2>&1)" || true
  if [ "$?" -ne "$expected" ]; then
    echo "FAIL: $desc — expected exit $expected, got $?"
    fail=$((fail + 1))
  else
    echo "PASS: $desc"
    pass=$((pass + 1))
  fi
}

assert_contains() {
  local desc="$1" needle="$2" haystack="$3"
  if echo "$haystack" | grep -qF "$needle"; then
    echo "PASS: $desc"
    pass=$((pass + 1))
  else
    echo "FAIL: $desc — expected to find '$needle'"
    fail=$((fail + 1))
  fi
}

# Test 1: validate-tap.sh exists and is executable
echo "=== Test 1: validate-tap.sh exists ==="
if [ -x "$TAP_ROOT/scripts/validate-tap.sh" ]; then
  echo "PASS: validate-tap.sh exists and is executable"
  pass=$((pass + 1))
else
  echo "FAIL: validate-tap.sh missing or not executable"
  fail=$((fail + 1))
fi

# Test 2: test-validate-tap.sh exists and is executable
echo "=== Test 2: test-validate-tap.sh exists ==="
if [ -x "$TAP_ROOT/scripts/test-validate-tap.sh" ]; then
  echo "PASS: test-validate-tap.sh exists and is executable"
  pass=$((pass + 1))
else
  echo "FAIL: test-validate-tap.sh missing or not executable"
  fail=$((fail + 1))
fi

# Test 3: All .rb files under Formula/ and Casks/ have valid syntax (ruby -c)
echo "=== Test 3: Ruby syntax check ==="
if command -v ruby >/dev/null 2>&1; then
  valid=0
  while IFS= read -r -d '' file; do
    if ! ruby -c "$file" >/dev/null 2>&1; then
      valid=1
      break
    fi
  done < <(find "$TAP_ROOT/Formula" "$TAP_ROOT/Casks" -name "*.rb" -type f -print0 2>/dev/null)
  if [ "$valid" -eq 0 ]; then
    echo "PASS: All .rb files pass ruby -c"
    pass=$((pass + 1))
  else
    echo "FAIL: Some .rb files fail ruby -c"
    fail=$((fail + 1))
  fi
else
  echo "WARN: ruby not on PATH, skipping ruby -c check"
fi

echo ""
echo "=== Results: $pass passed, $fail failed ==="
[ "$fail" -eq 0 ]
