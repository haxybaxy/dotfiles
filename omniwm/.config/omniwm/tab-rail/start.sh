#!/bin/sh
# Builds watch-option.swift when it has changed, then runs it.
dir=$(cd "$(dirname "$0")" && pwd -P)
bin="$HOME/.cache/omniwm/watch-option"
if [ ! -x "$bin" ] || [ "$dir/watch-option.swift" -nt "$bin" ]; then
    mkdir -p "$(dirname "$bin")"
    /usr/bin/swiftc -O "$dir/watch-option.swift" -o "$bin" || exit 1
fi
exec "$bin" "$dir/mode.luau"
