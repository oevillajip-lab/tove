#!/usr/bin/env bash
# Exporta en una copia temporal para que los presets de distribución queden intactos.
set -euo pipefail
cd "$(dirname "$0")/.."
repo="$PWD"
out="$PWD/build/cinematico"
mkdir -p "$out/web"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git ls-files -z --cached -- ':!fuentes' ':!herramientas' | tar --null -T - -cf - | tar -xf - -C "$tmp"
cd "$tmp"
sed -i 's/com.ozz.tove"/com.ozz.tove.cinematico"/;s/package\/name="Tové"/package\/name="Tové Cine"/' export_presets.cfg
grep -qx 'package/unique_name="com.ozz.tove.cinematico"' export_presets.cfg
godot --headless --import
godot --headless --export-release Web "$out/web/index.html"
godot --headless --export-debug Android "$out/tove-cine.apk"
python3 "$repo/herramientas/web_portatil.py"
