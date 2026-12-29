#!/bin/bash
# Paints the icons into out/. All of them, or only the named sets:  ./make.sh  |  ./make.sh goods_raw t2_food
# Needs g++ and python3 with numpy, scipy and pillow.
cd "$(dirname "$0")" && mkdir -p buf out bin && python3 pal.py || exit 1
[ $# = 0 ] && set -- roads_harbour_wood quarry_temple_bread house_temple t2_food t2_stone t2_animals t2_town t2_cloth t2_jade_isles t3_town t3_army_and_isles bamboo_works jade_workplaces fields places goods_raw goods_pots goods_food goods_made goods_cloth goods_flat people soldiers gods ships signs signs_flat window
for s in "$@"; do
	if [ -f $s.cpp ]; then g++ -O3 -march=native -ffast-math -fopenmp -std=c++20 -w $s.cpp -o bin/$s && bin/$s || exit 1; fi
	python3 $s.py || exit 1
done
