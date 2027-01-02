#!/bin/sh
# Every page of the lobby and the run, shared between six programs: sh tests/test_layout.sh
# A part that is cut off or dies says so itself: silence is no success.
G="${GODOT:-C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
N=6
for i in $(seq $N); do
	( out=$(timeout 280 "$G" --headless --path . --script res://tests/test_layout.gd -- part=$i/$N 2>&1); code=$?
	echo "$out" | grep -E "FAIL|SCRIPT ERROR|Parse|checks,"
	echo "$out" | grep -q "checks," || echo "FAIL  part $i/$N ended without a result, exit code $code" ) &
done
wait
