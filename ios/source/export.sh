#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${BUILD_NUMBER:?Missing Codemagic build number}"
[[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]]
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
team=""
for dir in "$HOME/Library/MobileDevice/Provisioning Profiles" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"; do
    for profile in "$dir"/*.mobileprovision; do
        [[ -f "$profile" ]] || continue
        security cms -D -i "$profile" > "$work/profile.plist"
        ident=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:application-identifier' "$work/profile.plist")
        [[ "$ident" == *.com.mcosoft.bbvoid ]] || continue
        if [[ $(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.game-center' "$work/profile.plist" 2>/dev/null) == true ]]; then
            team=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$work/profile.plist")
            break 2
        fi
    done
done
[[ -n "$team" ]] || { echo "Missing com.mcosoft.bbvoid App Store profile with Game Center"; exit 1; }

version=4.7.2
release="https://github.com/godotengine/godot/releases/download/$version-stable"
download() { curl -fsSL --retry 3 "$1" -o "$work/$2"; }
download "$release/Godot_v$version-stable_macos.universal.zip" editor.zip
download "$release/Godot_v$version-stable_export_templates.tpz" templates.tpz
download "https://github.com/godotengine/godot/archive/refs/tags/$version-stable.tar.gz" source.tar.gz
ditto -x -k "$work/editor.zip" "$work"
godot="$work/Godot.app/Contents/MacOS/Godot"
templates="$HOME/Library/Application Support/Godot/export_templates/$version.stable"
mkdir -p "$templates" "$work/engine" "$work/game" "$work/ios"
unzip -jo "$work/templates.tpz" templates/ios.zip -d "$templates"
tar -xf "$work/source.tar.gz" -C "$work/engine" --strip-components=1
python3 -m venv "$work/venv"
"$work/venv/bin/pip" install 'scons>=4.8,<5'
export PATH="$work/venv/bin:$PATH"
git archive HEAD | tar -x -C "$work/game"
cd "$work/game"
GODOT_SRC="$work/engine" bash ios/source/build.sh
# Enable mobile texture import only in the disposable iOS checkout.
printf '\n[rendering]\ntextures/vram_compression/import_etc2_astc=true\n' >> project.godot
test -s "$templates/ios.zip"
cat >> export_presets.cfg <<PRESET

[preset.1]
name="iOS"
platform="iOS"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="../ios/BBVOID.ipa"
[preset.1.options]
custom_template/debug="$templates/ios.zip"
custom_template/release="$templates/ios.zip"
application/app_store_team_id="$team"
application/bundle_identifier="com.mcosoft.bbvoid"
application/short_version="1.0"
application/version="$BUILD_NUMBER"
application/export_project_only=true
entitlements/game_center=true
plugins/BBVoidGameKit=true
icons/icon_1024x1024="res://art/ios_icon.png"
PRESET
# Use the existing robot on opaque black for the internal test icon.
cat > "$work/icon.gd" <<'GDSCRIPT'
extends SceneTree
func _initialize():
    var image = Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    image.fill(Color.BLACK)
    var robot = Image.load_from_file("res://art/robot.png")
    robot.resize(470, 900, Image.INTERPOLATE_NEAREST)
    robot.convert(Image.FORMAT_RGBA8)
    image.blend_rect(robot, Rect2i(0, 0, 470, 900), Vector2i(277, 62))
    image.convert(Image.FORMAT_RGB8)
    quit(image.save_png("res://art/ios_icon.png"))
GDSCRIPT
"$godot" --headless --script "$work/icon.gd"
"$godot" --headless --import
"$godot" --headless --export-release iOS "$work/ios/BBVOID.ipa"
grep -q BBVoidGameKit "$work/ios/BBVOID.xcodeproj/project.pbxproj"
grep -q com.apple.developer.game-center "$work/ios/BBVOID/BBVOID.entitlements"
mkdir -p "$CM_BUILD_DIR/build"
mv "$work/ios" "$CM_BUILD_DIR/build/ios"
