#!/bin/bash
# Compile only the bridge with the matching engine flags and generated headers.
set -euo pipefail
cd "$(dirname "$0")"
: "${GODOT_SRC:?Set GODOT_SRC to an unpacked Godot 4.7.2 source tree}"
out=../plugins
mkdir -p "$out"
cp BBVoidGameKit.mm "$GODOT_SRC/"
cat "$GODOT_SRC/SConstruct" > "$GODOT_SRC/SConstruct.bbvoid"
cat >> "$GODOT_SRC/SConstruct.bbvoid" <<'SCONS'

bridge = env.Clone()
bridge.Append(CCFLAGS=["-fobjc-arc", "-fblocks"])
obj = bridge.Object("BBVoidGameKit.mm")
bridge.Alias("bbvoid_bridge", bridge.InstallAs("bbvoid_bridge.o", obj))
SCONS
for target in debug release; do
    (cd "$GODOT_SRC" && scons -f SConstruct.bbvoid platform=ios arch=arm64 target="template_$target" bbvoid_bridge -j4)
    xcrun libtool -static -o "$out/BBVoidGameKit.$target.a" "$GODOT_SRC/bbvoid_bridge.o"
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
