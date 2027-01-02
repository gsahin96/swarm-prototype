#!/bin/sh
# A real room on this computer: one host and his friends as separate programs, over a poor line.
# Everybody bought a different amount of experience and thinks for a different time, as people do.
# Must say "repairs 0" and "somebody idle 0".
# Usage: sh tests/room.sh [seconds] [players] [lag ms] [loss %]
# Also:  HEROES="mage priest ..." (the host first)  MAP=0-3  LEVEL=0-2  SEED=4  ROUNDS=<n> (again in the same room)
#        STONES=1-3 (everybody brings six stones of this tier)
#        PORT=<n> (several rooms at once need ports 10 apart)  SHOTS=<folder> (the host has a window and takes pictures, EVERY=15)
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
S=${1:-30}; N=${2:-5}; LAG=${3:-60}; LOSS=${4:-3}
L=$((S + 40)); PORT=${PORT:-24680}
SHOW="^room|^frames|^round trips|SCRIPT ERROR|SHADER ERROR|at: _|at: res"
ALL="bot map=${MAP:-0} level=${LEVEL:-0} lag=$LAG jitter=15 loss=$LOSS"
[ -n "$ROUNDS" ] && ALL="$ALL rounds=$ROUNDS"
[ -n "$STONES" ] && ALL="$ALL stones=$STONES"
HOW=--headless; PICS=
[ -n "$SHOTS" ] && { mkdir -p "$SHOTS"; HOW="--windowed --resolution 1600x900 --max-fps 60"; PICS="shots=$SHOTS every=${EVERY:-15}"; }
set -- ${HEROES:-mage necromancer shaman druid barbarian}
( timeout $L "$G" $HOW --path . -- $ALL $PICS host=$N port=$PORT secret=77 norouter name=Ev seed=${SEED:-4} hero=$1 quit=$((S + 4)) 2>&1 | grep -E "$SHOW" ) &
sleep 2
i=1
while [ $i -lt $N ]; do
	shift
	( timeout $L "$G" --headless --max-fps 60 --path . -- $ALL join=127.0.0.1:$PORT:77 name=Dost$i hero=$1 wise=$i think=$((i / 2)).$((i * 3 % 10)) quit=$S 2>&1 | grep -E "$SHOW" ) &
	i=$((i + 1))
done
wait
