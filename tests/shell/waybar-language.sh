#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
fails=0

report() {
  local ok="$1" name="$2" detail="$3"
  if [ "$ok" -eq 0 ]; then
    printf 'ok   %s\n' "$name"
  else
    printf 'FAIL %s: %s\n' "$name" "$detail"
    fails=$((fails + 1))
  fi
}

cd "$ROOT" || exit 1

build_script() {
  local out
  out=$(
    TEST_PREFERRED="$1" TEST_FALLBACK="$2" \
      nix build --no-link --print-out-paths --impure --expr '
        (import ./home/desktop/hyprland/waybar/modules/language.nix {
          pkgs = (builtins.getFlake (toString ./.)).nixosConfigurations.AnNIXion-ci.pkgs;
          preferred = builtins.getEnv "TEST_PREFERRED";
          fallback = builtins.getEnv "TEST_FALLBACK";
        }).script
      ' 2>/dev/null
  ) || return 1
  echo "$out/bin/annixion-waybar-language"
}

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

devices_both='{"keyboards":[
  {"name":"g213","active_keymap":"French","main":false},
  {"name":"laptop","active_keymap":"English (US)","main":true}
]}'

devices_fallback_only='{"keyboards":[
  {"name":"laptop","active_keymap":"English (US)","main":true}
]}'

devices_neither_configured='{"keyboards":[
  {"name":"some-other-device","active_keymap":"German","main":true}
]}'

run_against() {
  local script="$1" devices_json="$2"
  cat >"$WORK/hyprctl" <<EOF
#!/usr/bin/env bash
if [ "\$1" = devices ]; then
  printf '%s' '$devices_json'
else
  printf 'switched %s %s\n' "\$2" "\$3"
fi
EOF
  chmod +x "$WORK/hyprctl"
  HYPRCTL="$WORK/hyprctl" "$script"
}

# ── preferred present, picked over fallback ─────────────────────────────────
script=$(build_script "g213" "laptop")
out=$(run_against "$script" "$devices_both" 2>&1)
report "$([ "$out" = "FR" ] && echo 0 || echo 1)" \
  "preferred device is picked when present" "got '$out'"

# ── preferred missing, explicit fallback picked ─────────────────────────────
out=$(run_against "$script" "$devices_fallback_only" 2>&1)
report "$([ "$out" = "EN" ] && echo 0 || echo 1)" \
  "falls back to the configured fallback when preferred is absent" "got '$out'"

# ── no config at all — CI's real condition, since user/home.nix is never
# committed — still resolves, via Hyprland's own "main" flag ────────────────
script_unset=$(build_script "" "")
out=$(run_against "$script_unset" "$devices_neither_configured" 2>&1)
report "$([ "$out" = "German" ] && echo 0 || echo 1)" \
  "falls back to the main-flagged device with no config at all" "got '$out'"

# ── regression guard: no device name creeps back into the shared catalog as
# a live default — `example = "..."` in the option docs is fine, it's never
# evaluated ──────────────────────────────────────────────────────────────
if grep -rE 'at-translated-set-2-keyboard|logitech-gaming-keyboard' home/desktop/hyprland/waybar/ |
  grep -qv 'example ='; then
  report 1 "shared catalog has no hardcoded keyboard device name" \
    "a specific device name is baked into home/desktop/hyprland/waybar/"
else
  report 0 "shared catalog has no hardcoded keyboard device name" ""
fi

echo
if [ "$fails" -gt 0 ]; then
  printf 'waybar-language: %d check(s) failed\n' "$fails"
  exit 1
fi
printf 'waybar-language: all checks passed\n'
