#!/bin/sh
# Plays eight whole runs at once and prints one line each. Usage: sh tests/balance.sh  (ASSIST=0 for the bare bot)
# 0.65 stands in for a good human player, 0 is the bare bot.
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
for a in "1 1" "2 1" "3 1" "4 1" "1 2" "2 2" "3 2" "4 2"; do
	set -- $a
	( timeout 110 "$G" --headless --path . --script res://tests/balance.gd -- seed=$1 skill=$2 assist=${ASSIST:-0.65} 2>&1 | grep -E "seed|ERROR" || echo "seed $1 skill $2: no result" ) &
done
wait
