#!/bin/sh
# Whole runs for 2 to 5 players, two of each, all at once. Usage: sh tests/party.sh [first seed] [assist]
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
A=${1:-1}; ASSIST=${2:-0.65}
for n in 2 3 4 5; do for s in $A $((A + 1)); do
	( r=$(timeout 200 "$G" --headless --path . --script res://tests/balance.gd -- players=$n seed=$s skill=2 assist=$ASSIST hero=$((s % 3)) 2>&1 \
		| grep -oE "(WON|LOST) at [0-9:]+, level [0-9]+, kills [0-9]+, downs [0-9]+, boss [^,]*|tick avg.*|SCRIPT ERROR.*" | tr '\n' ' ')
	echo "$n players seed $s: $r" ) &
done; done | sort
wait
