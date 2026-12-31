#!/bin/sh
# All network tests in three parts at once, about 20 s instead of 45. From game/: sh tests/test_net.sh
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
for i in 0 1 2; do
	( timeout 110 "$G" --headless --path . --script res://tests/test_net.gd -- part=$i 2>&1 | grep -vE "^$|Godot Engine|Unicode parsing" ) &
done
wait
