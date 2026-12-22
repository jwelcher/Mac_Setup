#!/usr/bin/env bash
# Shared helper functions for Mac_Setup scripts.

DRY_RUN="${DRY_RUN:-0}"

log() {
    printf '%s\n' "$*"
}

warn() {
    printf 'WARNING: %s\n' "$*" >&2
}

is_dry_run() {
    [[ "$DRY_RUN" == "1" ]]
}

# Execute a command, or print it when --dry-run is enabled.
run() {
    if is_dry_run; then
        printf '[dry-run]'
        for arg in "$@"; do
            printf ' %q' "$arg"
        done
        printf '\n'
    else
        "$@"
    fi
}

# Ask macOS to apply updated preference settings without requiring a reboot
# where supported. Some settings (notably modifier key mappings) still require
# logging out and back in to take full effect.
apply_system_settings() {
    local activate="/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings"
    if [[ -x "$activate" ]]; then
        run "$activate" -u
    fi
}
