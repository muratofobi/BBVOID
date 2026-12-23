#!/bin/bash
# Run on macOS with the generated headers of Godot 4.7.2.
set -eu
cd "$(dirname "$0")"
: "${GODOT_SRC:?Set GODOT_SRC to the Godot 4.7.2 source directory}"
sdk=$(xcrun --sdk iphoneos --show-sdk-path)
out=../plugins
mkdir -p "$out"
for target in debug release; do
    flags=(-DNDEBUG -O2)
    if [[ "$target" = debug ]]; then flags=(-DDEBUG_ENABLED -DDEBUG_MEMORY_ALLOC -g); fi
    xcrun --sdk iphoneos clang++ -arch arm64 -isysroot "$sdk" -miphoneos-version-min=14.0 \
      -std=gnu++20 -fobjc-arc -fblocks -fno-exceptions -fvisibility=hidden \
      -DUNIX_ENABLED -DIOS_ENABLED -DPTRCALL_ENABLED -DNEED_LONG_INT -DCOREAUDIO_ENABLED \
      -I"$GODOT_SRC" -I"$GODOT_SRC/platform/ios" "${flags[@]}" -c BBVoidGameKit.mm -o "$out/GameKit.$target.o"
    xcrun libtool -static -o "$out/BBVoidGameKit.$target.a" "$out/GameKit.$target.o"
done
cat > "$out/BBVoidGameKit.gdip" <<'CONFIG'
[config]
name="BBVoidGameKit"
binary="BBVoidGameKit.a"
initialization="bbvoid_gamekit_init"
deinitialization="bbvoid_gamekit_deinit"

[dependencies]
linked=[]
embedded=[]
system=["GameKit.framework","UIKit.framework"]
capabilities=[]
files=[]

[plist]
CONFIG
