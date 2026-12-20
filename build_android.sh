#!/usr/bin/env bash
set -euo pipefail
# Requires Godot 4.3 export templates and Android SDK configured in Godot Editor Settings.
mkdir -p build
godot --headless --path . --export-debug "Android" build/CYBER_RUSH.apk
