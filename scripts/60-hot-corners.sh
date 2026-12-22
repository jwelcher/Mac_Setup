#!/usr/bin/env bash
# Configure Hot Corners:
#   - Upper-left corner: Put Display to Sleep (blank screen immediately)
#   - Require password immediately when the display sleeps (instant screen lock)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${REPO_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"

log "Setting upper-left hot corner to Put Display to Sleep (blank screen)..."
# Hot corner action values (wvous-{tl,tr,bl,br}-corner):
#    0 = Disabled
#    5 = Start Screen Saver
#   10 = Put Display to Sleep (blanks screen; locks immediately with screenLock immediate)
#   13 = Lock Screen (shows the lock screen UI instead of a blank screen)
run defaults write com.apple.dock wvous-tl-corner -int 10
run defaults write com.apple.dock wvous-tl-modifier -int 0

log "Ensuring screen lock triggers immediately when display sleeps..."
lock_status="$(sysadminctl -screenLock status 2>&1 || true)"
if [[ "$lock_status" == *"screenLock delay is immediate"* ]]; then
    log "Immediate screen lock is already enabled."
else
    log "Enabling immediate screen lock (you will be prompted for your account password)..."
    if ! run sysadminctl -screenLock immediate -password -; then
        warn "Could not set immediate screen lock automatically."
        warn "Configure it in System Settings -> Lock Screen -> Require password after screen saver begins or display is turned off -> Immediately."
    fi
fi

if is_dry_run; then
    run killall Dock
else
    killall Dock >/dev/null 2>&1 || true
fi
