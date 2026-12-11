#!/bin/sh
# Builds a universal (arm64 + x86_64) binary and packs it into dist/.
set -eu
cd "$(dirname "$0")/.."

version=$(sed -n 's/^public let dictVersion = "\(.*\)"$/\1/p' Sources/DictCore/Version.swift)
[ -n "$version" ] || { echo "cannot read version" >&2; exit 1; }
name="jtdict-$version-macos-universal"

swift build -c release --arch arm64 --arch x86_64
bin=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/jtdict
lipo "$bin" -verify_arch arm64 x86_64

rm -rf "dist/$name" "dist/$name.tar.gz" "dist/$name.tar.gz.sha256"
mkdir -p "dist/$name/docs"
cp "$bin" README.md LICENSE CHANGELOG.md "dist/$name/"
cp docs/SOP.md docs/PUBLISHING.md "dist/$name/docs/"
strip "dist/$name/jtdict"
# Stripping invalidates the signature; Apple Silicon needs at least an ad-hoc one.
codesign --force --sign - "dist/$name/jtdict"

COPYFILE_DISABLE=1 tar -czf "dist/$name.tar.gz" -C dist "$name"
(cd dist && shasum -a 256 "$name.tar.gz" > "$name.tar.gz.sha256")
rm -rf "dist/$name"
echo "dist/$name.tar.gz"
