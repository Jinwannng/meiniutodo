#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
web_root="$project_root/Experiments/ThinkingOrbsWeb"
resource_root="$project_root/Sources/MeiniuTodo/Resources/ThinkingOrbsDemo"

cp "$web_root/index.html" "$web_root/dist/index.html"
rm -rf "$resource_root"
mkdir -p "$resource_root"
cp -R "$web_root/dist/." "$resource_root/"
cp "$web_root/node_modules/thinking-orbs/LICENSE" \
    "$resource_root/THINKING-ORBS-LICENSE.txt"

printf 'Copied Thinking Orbs resources to %s\n' "$resource_root"
