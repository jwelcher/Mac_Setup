#!/usr/bin/env bash
# Configure trackpad preferences:
#   - Natural scrolling: OFF
#   - Secondary click: lower-right corner
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${REPO_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"

log "Turning off natural scrolling..."
run defaults write -g com.apple.swipescrolldirection -bool false

log "Setting trackpad secondary click to lower-right corner..."
# Note the different numbering across macOS trackpad domains:
#   TrackpadCornerSecondaryClick:                0 = off, 1 = bottom-left, 2 = bottom-right
#   com.apple.trackpad.trackpadCornerClickBehavior: 0 = off, 1 = bottom-right, 2 = bottom-left

# Built-in trackpad
run defaults write com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick -int 2
run defaults write com.apple.AppleMultitouchTrackpad TrackpadRightClick -bool false

# External Bluetooth / Magic Trackpad
run defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadCornerSecondaryClick -int 2
run defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadRightClick -bool false

# Host-level global trackpad preferences
run defaults -currentHost write -g com.apple.trackpad.enableSecondaryClick -bool true
run defaults -currentHost write -g com.apple.trackpad.trackpadCornerClickBehavior -int 1

apply_system_settings
