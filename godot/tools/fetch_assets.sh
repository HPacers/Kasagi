#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git clone --depth 1 --filter=blob:none --sparse https://github.com/tilakpatell/tilakverse-assets.git "$TMP/assets"
git -C "$TMP/assets" sparse-checkout set "quaternius/downtown-city-megakit/Exports/glTF (Godot)"

mkdir -p "$ROOT/assets/quaternius_downtown"
cp -a "$TMP/assets/quaternius/downtown-city-megakit/Exports/glTF (Godot)/." "$ROOT/assets/quaternius_downtown/"
curl -fsSL "https://raw.githubusercontent.com/tilakpatell/tilakverse-assets/main/quaternius/downtown-city-megakit/License_Standard.txt" -o "$ROOT/assets/quaternius_downtown/LICENSE.txt"

echo "Imported Quaternius Downtown City MegaKit glTF assets."
find "$ROOT/assets/quaternius_downtown" -maxdepth 1 -type f | wc -l
