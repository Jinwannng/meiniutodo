#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"

swift build -c release
bin_path="$(swift build -c release --show-bin-path)"
binary_path="$bin_path/MeiniuTodo"
app_path="${MEINIUTODO_APP_PATH:-$project_root/.build/MeiniuTodo_exp.app}"

mkdir -p "$app_path/Contents/MacOS" "$app_path/Contents/Resources"
cp "$binary_path" "$app_path/Contents/MacOS/MeiniuTodo"
cp Resources/Info.plist "$app_path/Contents/Info.plist"
cp Resources/Icons/MeiniuTodo-AppIcon-1024.png \
    "$app_path/Contents/Resources/MeiniuTodo-AppIcon-1024.png"
cp Resources/Icons/MeiniuTodo-MenuBarIcon.png \
    "$app_path/Contents/Resources/MeiniuTodo-MenuBarIcon.png"
rm -rf "$app_path/Contents/Resources/ThinkingOrbsDemo"
cp -R Sources/MeiniuTodo/Resources/ThinkingOrbsDemo \
    "$app_path/Contents/Resources/ThinkingOrbsDemo"
rm -rf "$app_path/BorderBeamKit_BorderBeamKit.bundle"
rm -rf "$app_path/Contents/Resources/BorderBeamKit_BorderBeamKit.bundle"
cp -R "$bin_path/BorderBeamKit_BorderBeamKit.bundle" \
    "$app_path/Contents/Resources/BorderBeamKit_BorderBeamKit.bundle"

codesign \
    --force \
    --sign - \
    --entitlements Resources/MeiniuTodo.entitlements \
    "$app_path"

printf 'Built %s\n' "$app_path"
