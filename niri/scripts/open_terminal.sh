#!/usr/bin/env bash

REAL_KITTY="/usr/bin/kitty"

# If not running under Niri, pass directly to real kitty
if [ -z "$NIRI_SOCKET" ] || [ ! -S "$NIRI_SOCKET" ]; then
    exec "$REAL_KITTY" "$@"
fi

# Do not intercept special kitty commands, flags, or explicit app-id/class
for arg in "$@"; do
    case "$arg" in
        --app-id*|--class*|+kitten*|@*|--version|-v|--help|-h)
            exec "$REAL_KITTY" "$@"
            ;;
    esac
done

# If the focused workspace is empty (no active window), open enlarged (kitty-max)
if niri msg -j workspaces 2>/dev/null | jq -e '.[] | select(.is_focused == true) | .active_window_id == null' >/dev/null 2>&1; then
    exec "$REAL_KITTY" --app-id kitty-max "$@"
fi

exec "$REAL_KITTY" "$@"
