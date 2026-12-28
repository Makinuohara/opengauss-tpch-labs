#!/bin/bash
cd "$(dirname "$0")/程序" || exit 1
export PATH="/Applications/Docker.app/Contents/Resources/bin:/opt/homebrew/opt/openjdk@21/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
export PYTHONUTF8=1
exec python3 -B 现场.py "$@"
