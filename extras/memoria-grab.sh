#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title Grab Tab into Memoria
# @raycast.mode silent
# @raycast.icon 🔮
# @raycast.packageName Memoria
# @raycast.argument1 { "type": "text", "placeholder": "folder", "optional": true }
# @raycast.argument2 { "type": "text", "placeholder": "tag", "optional": true }

FISH="$(command -v fish)"
if [ -z "$FISH" ]; then
    for p in /opt/homebrew/bin/fish /usr/local/bin/fish; do
        if [ -x "$p" ]; then
            FISH="$p"
            break
        fi
    done
fi
if [ -z "$FISH" ]; then
    echo "fish not found"
    exit 1
fi

"$FISH" -c '
set -l args
test -n "$argv[1]"; and set -a args -f $argv[1]
test -n "$argv[2]"; and set -a args -g $argv[2]
m grab $args
' "$1" "$2" 2>&1 | sed -E $'s/\x1b\\[[0-9;]*m|\x1b\\(B//g'
exit "${PIPESTATUS[0]}"
