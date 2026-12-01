#!/usr/bin/env bash
# Fixture tests for the Type the board reads off an issue's label, and for
# the event that carries it there. No network.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TYPE="$ROOT/.github/scripts/issue-type.sh"
WORKFLOW="$ROOT/.github/workflows/project.yml"
fails=0

report() {
  local name="$1" expected="$2" got="$3"
  if [ "$got" = "$expected" ]; then
    printf 'ok   %s → %s\n' "$name" "${got:-<nothing>}"
  else
    printf 'FAIL %s: expected %s, got %s\n' \
      "$name" "${expected:-<nothing>}" "${got:-<nothing>}"
    fails=$((fails + 1))
  fi
}

# check <name> <expected type> <labels, one per line>
check() {
  local got
  got="$(LABELS="$3" "$TYPE")"
  report "$1" "$2" "$got"
}

# ── Each template's own label ────────────────────────────────────────────
check "a bug report" "Bug" "bug"
check "a feature request" "Feature" "enhancement"
check "a tool request" "Tool" "tool request"
check "a documentation issue" "Documentation" "documentation"

# ── Labels that do not set a type ────────────────────────────────────────
check "an unrecognised label" "" "needs triage"
check "no labels at all" "" ""

# ── Several labels on one issue ──────────────────────────────────────────
# needs triage is added by issue-opened alongside the template's own label,
# so the type label winning regardless of order is what keeps this working.
check "the type label after an unrelated one" "Bug" "$(printf 'needs triage\nbug')"
check "the type label before an unrelated one" "Bug" "$(printf 'bug\nneeds triage')"

# ── The event that carries it to the board ───────────────────────────────
if grep -q 'Read type from its label' "$WORKFLOW"; then
  printf 'ok   issue-opened reads the type\n'
else
  printf 'FAIL project.yml has no step reading the type from its label\n'
  fails=$((fails + 1))
fi

if grep -q -- '--type' "$WORKFLOW"; then
  printf 'ok   the board sync writes Type\n'
else
  printf 'FAIL project.yml never passes --type to project-sync.sh\n'
  fails=$((fails + 1))
fi

# Guarded like Priority and Size: a maintainer's correction on the board must
# survive a re-run, so this has to ride the same --only-if-empty sync call.
if awk '/Add to the board/,/--only-if-empty/' "$WORKFLOW" | grep -q -- '--type'; then
  printf 'ok   Type is written only-if-empty, alongside Priority and Size\n'
else
  printf 'FAIL --type is not part of the --only-if-empty sync call\n'
  fails=$((fails + 1))
fi

echo
if [ "$fails" -gt 0 ]; then
  printf 'issue-type: %d check(s) failed\n' "$fails"
  exit 1
fi
printf 'issue-type: all checks passed\n'
