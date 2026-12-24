# Mac_Setup

macOS user-level preference scripts for bootstrapping a new laptop or new user account.

This repo is part of a three-repo setup:
- **`Mac_Setup`** *(this repo, public)* — macOS user preferences (keyboard, trackpad, Finder, menu bar, hot corners). No SSH keys needed to clone on a fresh Mac.
- **`Brew_Setup`** *(public)* — One-time host/admin setup that creates a non-admin `brewadmin` account owning `/opt/homebrew`, installs Homebrew + CLI formulae, and schedules daily `cron` updates.
- **`dotfiles`** *(private)* — Cross-platform personal dotfiles (`.bashrc`, `.bash_profile`, `.Xresources`, `.emacs.d/`) for macOS and Linux.

## Prerequisites (Vanilla macOS Bootstrap)

Everything here intentionally relies on tools built into macOS so bootstrapping stays minimal:

### Required
1. **Internet access** — to clone this repo (and `Brew_Setup` / Homebrew formulae).
2. **Xcode Command Line Tools** *(for `git` — full Xcode is **not** required)*:
   ```sh
   xcode-select --install
   ```
   - *Only if full Xcode.app is installed instead of just Command Line Tools*: accept the Xcode license once before `git` will run:
     ```sh
     sudo xcodebuild -license accept
     ```

### Already Built Into macOS (no install needed)
- `bash`, `defaults`, `hidutil`, `ioreg`, `sysadminctl`, `awk`, `grep`, `killall`, and `/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings`.

### Optional / Conditional
- **Admin privileges (`sudo`)** — only needed by `scripts/50-menu-bar.sh` if `MultipleSessionEnabled` (Fast User Switching) isn't already enabled system-wide on the host. All other scripts run as the regular user.
- **Account password prompt** — `scripts/60-hot-corners.sh` prompts via `sysadminctl` only if immediate screen lock isn't already enabled.
- **GitHub auth (`gh auth login` or SSH key)** — only needed to clone the **private** `dotfiles` repo (or to push changes to this repo).

## Vanilla Mac Bootstrap Order

```sh
# 1. Prerequisites
xcode-select --install

# 2. (Admin, once per host) Install Homebrew & CLI tools under /opt/homebrew
git clone https://github.com/jwelcher/Brew_Setup.git
cd Brew_Setup && sudo ./setup.sh && cd ..

# 3. Apply personal macOS preferences (no SSH keys required)
git clone https://github.com/jwelcher/Mac_Setup.git
cd Mac_Setup
./setup.sh --dry-run   # preview changes
./setup.sh             # apply settings

# 4. (Optional, requires auth) Clone & link cross-platform dotfiles
git clone https://github.com/jwelcher/dotfiles.git
cd dotfiles && ./install.sh
```

After running `Mac_Setup`, **log out and back in** (or restart) so macOS reloads keyboard modifier mappings and trackpad settings everywhere.

## Usage

Preview changes without modifying anything:

```sh
./setup.sh --dry-run
```

Apply all setup scripts:

```sh
./setup.sh
```

Run a single script (by filename or substring):

```sh
./setup.sh 10-keyboard.sh
./setup.sh trackpad
```

## Structure

- `setup.sh` — Orchestrator that runs executable `scripts/[0-9][0-9]-*.sh` files in sorted order.
- `lib/common.sh` — Shared helpers (`log`, `run` with `--dry-run` support, `apply_system_settings`).
- `scripts/10-keyboard.sh` — Permanently maps **Caps Lock → Control** via `defaults -currentHost` (`com.apple.keyboard.modifiermapping.*`), the same native preference store used by *System Settings → Keyboard → Keyboard Shortcuts → Modifier Keys* (no LaunchAgent), and sets **key repeat rate** to fastest (`KeyRepeat -int 2`).
- `scripts/20-trackpad.sh` — Turns **off** natural scrolling and sets **secondary click to lower-right corner** (built-in and Bluetooth/Magic Trackpads).
- `scripts/30-finder.sh` — Shows **hard disks on the Desktop** in Finder and restarts Finder to apply immediately.
- `scripts/50-menu-bar.sh` — Shows **Fast User Switching** as an icon in the menu bar (`com.apple.controlcenter` `UserSwitcher` and `userMenuExtraStyle`; runs `sudo` only if `MultipleSessionEnabled` is not already enabled system-wide).
- `scripts/60-hot-corners.sh` — Sets the **upper-left hot corner** to **Put Display to Sleep** (blank screen) and ensures `sysadminctl -screenLock immediate` is active so the screen locks instantly.

## Extending the Framework

Add a new numbered script under `scripts/` (e.g. `scripts/70-dock.sh`), source `lib/common.sh`, and mark it executable:

```sh
chmod +x scripts/70-dock.sh
```

`setup.sh` will automatically pick it up in numeric order.

## Notes on Caps Lock → Control

`scripts/10-keyboard.sh` writes `HIDKeyboardModifierMappingSrc` (`30064771129`, Caps Lock) → `HIDKeyboardModifierMappingDst` (`30064771296`, Left Control) to `com.apple.keyboard.modifiermapping.<id>` in your host-specific global preferences (`~/Library/Preferences/ByHost/.GlobalPreferences.<UUID>.plist`).

It discovers keyboard IDs from:
1. `0-0-0` (global fallback, also used by Apple Silicon built-in keyboards reporting `0x0`/`0x0`),
2. `hidutil list` for attached keyboards (`UsagePage=1, Usage=6`),
3. `ioreg -n IOHIDKeyboard -r` as a fallback, and
4. any existing `com.apple.keyboard.modifiermapping.*` keys already in `defaults -currentHost read -g` (such as `alt_handler_id-*`).

If you connect a new external keyboard later, re-run `./setup.sh 10-keyboard.sh` while it is connected.
Note that `-array` replaces the full modifier mapping list for each keyboard ID; if you later want additional remaps (e.g. swapping Option/Command), add another `<dict>` entry to the array in `scripts/10-keyboard.sh`.

## Verifying Current Settings

```sh
# Keyboard modifier mappings & key repeat rate (2 = fastest GUI setting)
defaults -currentHost read -g | grep -A 8 modifiermapping
defaults read -g KeyRepeat

# Natural scrolling (0 = off)
defaults read -g com.apple.swipescrolldirection

# Trackpad secondary click
defaults read com.apple.AppleMultitouchTrackpad TrackpadCornerSecondaryClick
defaults read com.apple.AppleMultitouchTrackpad TrackpadRightClick
defaults -currentHost read -g com.apple.trackpad.trackpadCornerClickBehavior

# Finder desktop hard disks (1 = on)
defaults read com.apple.finder ShowHardDrivesOnDesktop

# Fast User Switching (MultipleSessionEnabled = 1, UserSwitcher = 2, style = 2)
defaults read /Library/Preferences/.GlobalPreferences MultipleSessionEnabled
defaults -currentHost read com.apple.controlcenter UserSwitcher
defaults read -g userMenuExtraStyle

# Hot corners (tl-corner = 10 for Put Display to Sleep, modifier = 0) and lock delay
defaults read com.apple.dock wvous-tl-corner
defaults read com.apple.dock wvous-tl-modifier
sysadminctl -screenLock status
```
