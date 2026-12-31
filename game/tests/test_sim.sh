#!/bin/sh
# All rule checks, shared between six programs: sh tests/test_sim.sh
G="${GODOT:-C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
for i in 1 2 3 4 5 6; do
	timeout 100 "$G" --headless --path . --script res://tests/test_sim.gd -- part=$i/6 2>&1 | grep -E "FAIL|ERROR|at: |checks,|^      " &
done
wait
