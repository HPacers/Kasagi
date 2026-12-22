#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git clone --depth 1 --filter=blob:none --sparse https://github.com/tilakpatell/tilakverse-assets.git "$TMP/assets"
git -C "$TMP/assets" sparse-checkout set "quaternius/downtown-city-megakit/Exports/glTF (Godot)"

SRC="$TMP/assets/quaternius/downtown-city-megakit/Exports/glTF (Godot)"
DST="$ROOT/assets/quaternius_downtown"
mkdir -p "$DST"

for model in Building_Small_1.gltf Building_Medium_2_001.gltf Building_Large_2.gltf; do
  cp "$SRC/$model" "$DST/"
done
find "$SRC" -maxdepth 1 -type f \( -name '*.bin' -o -name '*.png' \) -exec cp {} "$DST/" \;
curl -fsSL "https://raw.githubusercontent.com/tilakpatell/tilakverse-assets/main/quaternius/downtown-city-megakit/License_Standard.txt" -o "$DST/LICENSE.txt"

CHAR_DIR="$ROOT/assets/characters"
mkdir -p "$CHAR_DIR"
curl -fsSL "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb" -o "$CHAR_DIR/CesiumMan.glb"
curl -fsSL "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/LICENSES/CC-BY-4.0.txt" -o "$CHAR_DIR/GLTF-Sample-Assets-LICENSE.txt"

echo "Imported Quaternius city buildings and the attributed animated CesiumMan character."
du -sh "$DST" "$CHAR_DIR"
