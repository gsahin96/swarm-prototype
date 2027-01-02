#!/bin/sh
# All rule checks, shared between twelve programs: sh tests/test_sim.sh
# A part that is cut off or dies says so itself: silence is no success.
G="${GODOT:-C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
N=12
for i in $(seq $N); do
	( out=$(timeout 280 "$G" --headless --path . --script res://tests/test_sim.gd -- part=$i/$N 2>&1); code=$?
	echo "$out" | grep -E "FAIL|ERROR|at: |checks,|^      "
	echo "$out" | grep -q "checks," || echo "FAIL  part $i/$N ended without a result, exit code $code" ) &
done
wait
