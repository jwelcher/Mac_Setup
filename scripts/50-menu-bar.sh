#!/usr/bin/env bash
# Show Fast User Switching in the menu bar.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${REPO_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"

# Enable multiple simultaneous sessions globally (requires admin privileges
# only if it is not already enabled on this Mac).
if [[ "$(defaults read /Library/Preferences/.GlobalPreferences MultipleSessionEnabled 2>/dev/null || echo 0)" != "1" ]]; then
    log "Enabling Fast User Switching system-wide (requires sudo)..."
    if ! run sudo defaults write /Library/Preferences/.GlobalPreferences MultipleSessionEnabled -bool true; then
        warn "Could not enable MultipleSessionEnabled; an admin user may need to run:"
        warn "  sudo defaults write /Library/Preferences/.GlobalPreferences MultipleSessionEnabled -bool true"
    fi
else
    log "MultipleSessionEnabled is already enabled system-wide."
fi

log "Showing Fast User Switching icon in the menu bar..."
# UserSwitcher values:
#   1 = Control Center only
#   2 = Menu Bar
#   3 = Both Menu Bar and Control Center
#   8 = Hidden
run defaults -currentHost write com.apple.controlcenter UserSwitcher -int 2

# Menu bar display style:
#   0 = Full Name, 1 = Account Name, 2 = Icon
run defaults write -g userMenuExtraStyle -int 2

if is_dry_run; then
    run killall ControlCenter
else
    killall ControlCenter >/dev/null 2>&1 || true
fi
