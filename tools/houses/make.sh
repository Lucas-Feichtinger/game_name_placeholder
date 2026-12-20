#!/bin/bash
# Bakes the houses (all, or the ones named) and packs them into assets/models. GODOT: the Godot program.
#   ./make.sh            all four          ./make.sh h3           one
#   ./h3 preview out     pictures of it as the game's camera sees it, from four sides: out_0.ppm to out_3.ppm
set -e; cd "$(dirname "$0")"; mkdir -p build; GODOT=${GODOT:-godot}
python3 ramps.py
for h in "${@:-h1 h2 h3 h4}"; do for n in $h; do
  g++ -O3 -march=native -ffast-math -fopenmp -std=c++17 -w -o "$n" "$n.cpp"
  python3 bake.py "$n"
  "$GODOT" --headless --path ../.. --script tools/houses/pack.gd -- "$PWD/build/$n.bin" "$PWD/build/ramps.png" "res://assets/models/house1_$((${n#h} - 1)).res"
done; done
