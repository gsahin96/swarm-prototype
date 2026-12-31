#!/bin/sh
# A real room on this computer: one host and four friends as separate programs, over a poor line.
# Everybody bought a different amount of experience and thinks for a different time, as people do.
# Must say "repairs 0" and "somebody idle 0".
# Usage: sh tests/room.sh [seconds] [players] [lag ms] [loss %]
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
S=${1:-30}; N=${2:-5}; LAG=${3:-60}; LOSS=${4:-3}
L=$((S + 40))
( timeout $L "$G" --headless --path . -- bot host=$N secret=77 norouter name=Ev seed=4 hero=mage lag=$LAG jitter=15 loss=$LOSS quit=$((S + 4)) 2>&1 | grep -E "^room|frames|SCRIPT ERROR|at: _|at: res" ) &
sleep 2
i=1
while [ $i -lt $N ]; do
	h=$(echo "${HEROES:-necromancer shaman druid barbarian}" | cut -d' ' -f$i)
	( timeout $L "$G" --headless --path . -- bot join=127.0.0.1:24680:77 name=Dost$i hero=$h wise=$i think=$((i / 2)).$((i * 3 % 10)) lag=$LAG jitter=15 loss=$LOSS quit=$S 2>&1 | grep -E "^room|SCRIPT ERROR|at: _|at: res" ) &
	i=$((i + 1))
done
wait
