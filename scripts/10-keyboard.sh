#!/usr/bin/env bash
# Permanently remap Caps Lock -> Control using the same ByHost preference keys
# written by System Settings -> Keyboard -> Keyboard Shortcuts -> Modifier Keys.
# No LaunchAgent or login script is required.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${REPO_DIR:-$(cd "$SCRIPT_DIR/.." && pwd)}"
# shellcheck source=../lib/common.sh
source "$REPO_DIR/lib/common.sh"

# HID Usage Codes (decimal):
#   Caps Lock:     0x700000039 = 30064771129
#   Left Control:  0x7000000E0 = 30064771296
#   Right Control: 0x7000000E4 = 30064771300
CAPS_LOCK_CODE=30064771129
CONTROL_CODE=30064771296

MAPPING_XML="<dict><key>HIDKeyboardModifierMappingSrc</key><integer>${CAPS_LOCK_CODE}</integer><key>HIDKeyboardModifierMappingDst</key><integer>${CONTROL_CODE}</integer></dict>"

# Collect unique modifier-mapping target IDs.
KEYBOARD_IDS=()

add_id() {
    local id="$1"
    [[ -n "$id" ]] || return 0
    local existing
    for existing in "${KEYBOARD_IDS[@]:-}"; do
        if [[ "$existing" == "$id" ]]; then
            return 0
        fi
    done
    KEYBOARD_IDS+=("$id")
}

# 1. Global fallback ID (also matches built-in Apple Silicon keyboards that
#    report VendorID=0x0, ProductID=0x0).
add_id "0-0-0"

# 2. Currently attached keyboards from hidutil (works on Apple Silicon & Intel).
if command -v hidutil >/dev/null 2>&1; then
    while read -r vid pid; do
        [[ "$vid" == 0x* && "$pid" == 0x* ]] || continue
        add_id "$((vid))-$((pid))-0"
    done < <(hidutil list -m '{"PrimaryUsagePage":1,"PrimaryUsage":6}' 2>/dev/null | awk 'NR > 2 { print $1, $2 }')
fi

# 3. Fallback: IOHIDKeyboard entries from ioreg (parses each device block separately).
if command -v ioreg >/dev/null 2>&1; then
    while IFS= read -r id; do
        add_id "$id"
    done < <(
        ioreg -n IOHIDKeyboard -r 2>/dev/null | awk '
            function flush() {
                if (vid != "" && pid != "") {
                    print vid "-" pid "-0"
                }
                vid = ""; pid = ""
            }
            /\+-o / { flush() }
            /"VendorID"[[:space:]]*=/ {
                for (i = 1; i <= NF; i++) if ($i == "=") { vid = $(i + 1); break }
            }
            /"ProductID"[[:space:]]*=/ {
                for (i = 1; i <= NF; i++) if ($i == "=") { pid = $(i + 1); break }
            }
            END { flush() }
        '
    )
fi

# 4. Any keyboard IDs already registered in ByHost GlobalPreferences
#    (e.g., previously connected keyboards or alt_handler_id-* entries).
while IFS= read -r existing_key; do
    id="${existing_key#com.apple.keyboard.modifiermapping.}"
    add_id "$id"
done < <(
    defaults -currentHost read -g 2>/dev/null \
        | grep -oE 'com\.apple\.keyboard\.modifiermapping\.[A-Za-z0-9_-]+' \
        | sort -u || true
)

log "Mapping Caps Lock ($CAPS_LOCK_CODE) -> Control ($CONTROL_CODE) for keyboard ID(s): ${KEYBOARD_IDS[*]}"

# Note: "-array" replaces the full modifier mapping list for each keyboard ID.
# To add more remaps for a keyboard later, pass additional <dict> elements.
for id in "${KEYBOARD_IDS[@]}"; do
    run defaults -currentHost write -g "com.apple.keyboard.modifiermapping.${id}" -array "$MAPPING_XML"
done

apply_system_settings

log "Setting key repeat rate to fastest (KeyRepeat=2)..."
# 2 is the fastest setting exposed in System Settings -> Keyboard (15 ms is 1,
# which goes faster than the GUI slider allows).
run defaults write -g KeyRepeat -int 2

log "Keyboard configuration complete. Note: an external keyboard paired later"
log "can be picked up by re-running ./setup.sh 10-keyboard.sh while it is connected."
