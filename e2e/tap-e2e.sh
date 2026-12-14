#!/usr/bin/env bash
# End-to-end test for the tap: validates the real repository contents (not
# fixtures) and, when Homebrew is available, exercises the tap as a user
# would: tap the checkout, audit every formula and cask.
#
# Without Homebrew the tap-as-a-user part is skipped, so the script stays
# runnable on a plain developer machine with nothing but Bash and Ruby.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0

step() { printf '\n== %s ==\n' "$1"; }

step "Repository layout"
for dir in Formula Casks scripts; do
    if [ -d "$REPO_ROOT/$dir" ]; then
        echo "  ok: $dir/"
    else
        echo "  FAIL: missing $dir/" >&2
        fail=1
    fi
done
formula_count="$(find "$REPO_ROOT/Formula" -name '*.rb' -type f 2>/dev/null | wc -l | tr -d ' ')"
cask_count="$(find "$REPO_ROOT/Casks" -name '*.rb' -type f 2>/dev/null | wc -l | tr -d ' ')"
if [ "$formula_count" -gt 0 ] && [ "$cask_count" -gt 0 ]; then
    echo "  ok: $formula_count formulae, $cask_count casks"
else
    echo "  FAIL: expected at least one formula and one cask, got $formula_count/$cask_count" >&2
    fail=1
fi

step "Run validate-tap.sh against the real tap"
out="$(cd "$REPO_ROOT" && bash scripts/validate-tap.sh 2>&1)" && code=0 || code=$?
echo "$out"
if [ "$code" -ne 0 ]; then
    echo "  FAIL: validate-tap.sh exited $code" >&2
    fail=1
fi

if command -v brew >/dev/null 2>&1; then
    step "Tap this checkout as Homebrew would"
    # Isolated HOMEBREW_PREFIX? Not portable here; instead use the tap-in-place
    # path so audit runs against these exact files, same as CI does.
    brew tap tuna-os/tap "$REPO_ROOT"
    trap 'brew untap tuna-os/tap >/dev/null 2>&1 || true' EXIT
    for file in "$REPO_ROOT"/Formula/*.rb; do
        name="$(basename "$file" .rb)"
        if brew audit --strict "$name"; then
            echo "  ok: brew audit --strict $name"
        else
            echo "  FAIL: brew audit --strict $name" >&2
            fail=1
        fi
    done
    for file in "$REPO_ROOT"/Casks/*.rb; do
        name="$(basename "$file" .rb)"
        if brew audit --cask --strict "$name"; then
            echo "  ok: brew audit --cask --strict $name"
        else
            echo "  FAIL: brew audit --cask --strict $name" >&2
            fail=1
        fi
    done
else
    step "Homebrew not present; skipping tap/audit section"
fi

echo
if [ "$fail" -eq 0 ]; then
    echo "E2E passed."
else
    echo "E2E failed." >&2
fi
exit "$fail"
