#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title Grab Tab into Memoria
# @raycast.mode silent
# @raycast.icon 🔮
# @raycast.packageName Memoria
# @raycast.argument1 { "type": "text", "placeholder": "folder", "optional": true }
# @raycast.argument2 { "type": "text", "placeholder": "tag", "optional": true }

# Calls the shell-agnostic `m` executable directly — no fish required.
DIR=$(cd "$(dirname "$0")" && pwd)
M="$DIR/../bin/m"
if [ ! -x "$M" ]; then
    M=$(command -v m 2>/dev/null)
fi
if [ -z "$M" ] || [ ! -x "$M" ]; then
    echo "memoria 'm' executable not found (expected at $DIR/../bin/m or on PATH)"
    exit 1
fi

args=()
[ -n "$1" ] && args+=(-f "$1")
[ -n "$2" ] && args+=(-g "$2")

"$M" grab "${args[@]}" 2>&1 | sed -E $'s/\x1b\\[[0-9;]*m|\x1b\\(B//g'
exit "${PIPESTATUS[0]}"
