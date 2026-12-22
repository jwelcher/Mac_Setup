#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_DIR
export DRY_RUN="${DRY_RUN:-0}"

usage() {
    cat <<'EOF'
Usage: ./setup.sh [options] [script ...]

Runs executable setup scripts in scripts/ in sorted order.

Options:
  -n, --dry-run   Print commands that would run without making changes.
  -h, --help      Show this help message.

Arguments:
  script ...      Optional script filenames or substrings to run
                  (e.g., ./setup.sh 10-keyboard.sh or ./setup.sh trackpad).
EOF
}

FILTERS=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            export DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            FILTERS+=("$@")
            break
            ;;
        -*)
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
            exit 1
            ;;
        *)
            FILTERS+=("$1")
            shift
            ;;
    esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
    printf 'Error: setup.sh is intended for macOS (detected %s).\n' "$(uname -s)" >&2
    exit 1
fi

matches_filter() {
    local name="$1"
    if [[ ${#FILTERS[@]} -eq 0 ]]; then
        return 0
    fi
    local filter
    for filter in "${FILTERS[@]}"; do
        if [[ "$name" == "$filter" || "$name" == *"$filter"* ]]; then
            return 0
        fi
    done
    return 1
}

ran=0
for script in "$REPO_DIR"/scripts/[0-9][0-9]-*.sh; do
    [[ -f "$script" ]] || continue
    name="$(basename "$script")"
    if ! matches_filter "$name"; then
        continue
    fi
    if [[ ! -x "$script" ]]; then
        printf 'Skipping non-executable script: %s\n' "$name"
        continue
    fi
    printf '\n==> Running %s\n' "$name"
    "$script"
    ran=$((ran + 1))
done

if [[ "$ran" -eq 0 ]]; then
    printf 'No matching scripts ran.\n' >&2
    exit 1
fi

printf '\nDone (%d script(s)).\n' "$ran"
if [[ "$DRY_RUN" == "1" ]]; then
    printf 'Dry run only: no settings were modified.\n'
else
    printf 'Note: Log out and back in (or restart) for keyboard and trackpad changes to fully take effect.\n'
fi
