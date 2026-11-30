#!/bin/bash
# Rebuild the zombie meshes and skin textures into assets/zombies.
#   tools/zbuild/build_all.sh <makehuman data dir> <mpfb targets dir>
# (makehuman/data from github.com/makehumancommunity/makehuman, targets from
#  github.com/makehumancommunity/mpfb2 src/mpfb/data/targets; both CC0 assets)
# Needs: numpy, bpy (Blender as a Python module).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$HERE/../../assets/zombies
TMP=$(mktemp -d)
python3 "$HERE/mh_build.py" "$1" "$2" "$TMP" walker runner brute shade survivor
python3 "$HERE/bake.py" "$TMP/walker.obj" "$TMP/walker.json" "$TMP" 2048 skin
python3 "$HERE/bake.py" "$TMP/walker.obj" "$TMP/walker.json" "$TMP" 1024 cloth
python3 "$HERE/bake.py" "$TMP/walker.obj" "$TMP/walker.json" "$TMP" 2048 veins
python3 "$HERE/bake.py" "$TMP/survivor.obj" "$TMP/survivor.json" "$TMP" 2048 live
python3 "$HERE/patterns.py" "$TMP/walker.obj" "$TMP/walker.json" "$TMP/cloth_albedo.png" "$TMP" 2048
mkdir -p "$OUT"
cp "$TMP"/*.zmesh "$TMP"/*.json "$TMP"/skin_*.png "$TMP"/cloth_*.png "$TMP"/cloth_*.webp "$TMP"/veins_mask.png "$TMP"/live_*.png "$TMP"/eye_live.png "$OUT"/
# (then refresh the levels-of-detail cache:  GP_LODCACHE=1 godot --headless --path . --script tools/lodcache.gd)
# the first-person hands' own skin texture and UVs (needs survivor_hands.json in place)
python3 "$HERE/hand_texture.py"
# the players' smooth skin, from the body bake and the hands' own skin (needs both in place)
python3 "$HERE/live_texture.py"
# where the zombies' faces can be ruined (needs walker.zmesh in place)
python3 "$HERE/face_masks.py"
echo "wrote $OUT"
