#!/usr/bin/env bash
# Map an issue's labels to the project board's Type field.
#
# Each issue template applies exactly one of these labels at creation, so the
# template the reporter picked is what sets Type — no separate form field to
# keep in sync with it.
#
# Reads LABELS (one label name per line) from the environment and prints the
# board's Type value for the first one recognised, or nothing if none match.
set -euo pipefail

declare -A TYPES=(
  [bug]="Bug"
  [enhancement]="Feature"
  ["tool request"]="Tool"
  [documentation]="Documentation"
)

while IFS= read -r label; do
  [ -n "$label" ] || continue
  if [ -n "${TYPES[$label]:-}" ]; then
    printf '%s' "${TYPES[$label]}"
    exit 0
  fi
done <<< "${LABELS:-}"
