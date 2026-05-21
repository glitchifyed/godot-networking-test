#!/bin/sh
printf '\033c\033]0;%s\a' roundslike
base_path="$(dirname "$(realpath "$0")")"
"$base_path/roundslike.x86_64" "$@"
