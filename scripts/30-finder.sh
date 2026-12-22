#!/usr/bin/env bash
# Configure Finder preferences:
#   - Show hard disks on Desktop
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${REPO_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"

log "Enabling hard disks on Desktop in Finder..."
run defaults write com.apple.finder ShowHardDrivesOnDesktop -bool true

if is_dry_run; then
    run killall Finder
else
    killall Finder >/dev/null 2>&1 || true
fi
