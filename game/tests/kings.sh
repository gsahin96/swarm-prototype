#!/bin/sh
# The king's fight in a real room: everybody starts at the king, as separate programs over a poor line.
# Must say "repairs 0" and "somebody idle 0".
# Usage, from game/: sh tests/kings.sh [map 0-8] [seconds] [players] [level]   PORT=<n> for several at once
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
M=${1:-0}; S=${2:-60}; N=${3:-5}; LV=${4:-45}; L=$((S + 40))
SHOW="^room|^frames|SCRIPT ERROR|at: _|at: res"
GEMS=; [ -n "$STONES" ] && GEMS="stones=$STONES"          # STONES=1-3: everybody brings six stones of this tier
( timeout $L "$G" --headless --path . -- bot $GEMS boss=$LV map=$M host=$N port=${PORT:-24680} secret=77 norouter name=Ev seed=4 hero=bard lag=60 jitter=15 loss=3 quit=$((S + 12)) 2>&1 | grep -E "$SHOW" ) &
sleep 2
i=1
while [ $i -lt $N ]; do
	h=$(echo "${HEROES:-paladin monk necromancer archer}" | cut -d' ' -f$i)
	( timeout $L "$G" --headless --path . -- bot $GEMS boss=$LV join=127.0.0.1:${PORT:-24680}:77 name=Dost$i hero=$h wise=$i think=$((i / 2)).$((i * 3 % 10)) lag=60 jitter=15 loss=3 quit=$S 2>&1 | grep -E "$SHOW" ) &
	i=$((i + 1))
done
wait
