#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${BUILD_NUMBER:?Missing Codemagic build number}"
[[ "$BUILD_NUMBER" =~ ^[0-9]+$ ]]
# Read-only preflight in Codemagic. Do not override the automatic build number.
app_id=$(app-store-connect apps list --bundle-id-identifier com.mcosoft.bbvoid --json |
    python3 -c 'import json,sys
apps = [a["id"] for a in json.load(sys.stdin) if a["attributes"]["bundleId"] == "com.mcosoft.bbvoid"]
if len(apps) != 1: sys.exit("Cannot identify BBVOID in App Store Connect")
print(apps[0])')
previous=$(app-store-connect get-latest-app-store-build-number "$app_id" --platform IOS --all-versions)
[[ "$previous" =~ ^[0-9]+$ ]] || { echo "Cannot verify the previous App Store build"; exit 1; }
(( 10#$BUILD_NUMBER > 10#$previous )) || { echo "Build $BUILD_NUMBER must exceed $previous"; exit 1; }
echo "BBVOID build $BUILD_NUMBER exceeds App Store build $previous"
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
opening=cinematics/opening
cat "$opening/source/opening.part00" "$opening/source/opening.part01" > "$opening/opening.ogv"
echo "d3b38bed9999b65bc40bd20e42bfe71990af07f4510bfbbdfdfbcb12fd8bdb5e  $opening/opening.ogv" | shasum -a 256 -c -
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
include_filter="cinematics/opening/fonts/*-OFL.txt,cinematics/opening/subtitles/*.json"
exclude_filter=""
export_path="../ios/BBVOID.ipa"
[preset.1.options]
custom_template/debug="$templates/ios.zip"
custom_template/release="$templates/ios.zip"
application/app_store_team_id="$team"
application/bundle_identifier="com.mcosoft.bbvoid"
application/short_version="1.2"
application/version="$BUILD_NUMBER"
application/export_project_only=true
entitlements/game_center=true
plugins/BBVoidGameKit=true
icons/icon_1024x1024="res://art/ios_icon.png"
PRESET
# Preserve the smooth ring edge and export an opaque App Store icon.
cat > "$work/icon.gd" <<'GDSCRIPT'
extends SceneTree
func _initialize():
    var image = Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
    image.fill(Color.BLACK)
    var logo = Image.load_from_file("res://art/logo_square_main.png")
    logo.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
    logo.convert(Image.FORMAT_RGBA8)
    image.blend_rect(logo, Rect2i(0, 0, 1024, 1024), Vector2i.ZERO)
    image.convert(Image.FORMAT_RGB8)
    quit(image.save_png("res://art/ios_icon.png"))
GDSCRIPT
"$godot" --headless --script "$work/icon.gd"
"$godot" --headless --import
"$godot" --headless --export-release iOS "$work/ios/BBVOID.ipa"
grep -q BBVoidGameKit "$work/ios/BBVOID.xcodeproj/project.pbxproj"
grep -q com.apple.developer.game-center "$work/ios/BBVOID/BBVOID.entitlements"
cp ios/source/Commerce.swift "$work/ios/Commerce.swift"
if ! ruby -rxcodeproj -e 'exit 0' 2>/dev/null; then
    gem install --user-install xcodeproj -v 1.27.0 --no-document
fi
ruby ios/source/commerce.rb "$work/ios"
/usr/libexec/PlistBuddy -c "Add :GADApplicationIdentifier string ca-app-pub-3559284909002201~7419656446" "$work/ios/BBVOID/BBVOID-Info.plist"
plist="$work/ios/BBVOID/BBVOID-Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 1.2" "$plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$plist"
mkdir -p "$CM_BUILD_DIR/build"
mv "$work/ios" "$CM_BUILD_DIR/build/ios"
