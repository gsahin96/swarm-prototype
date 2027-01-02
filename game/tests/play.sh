#!/bin/sh
# A run played by hand, one order at a time (see play.gd): for testers who think about what they do instead of bots.
# Start:  sh tests/play.sh <folder> start heroes=mage+priest seed=5 map=0 level=0 smith=1 assist=0.5 [boss=45] [nowindow]
# Then:   sh tests/play.sh <folder> "1 3; 1 go 10 -5; all brave; run 20"      (the cards of both, orders, how long)
#         sh tests/play.sh <folder> look 1        sh tests/play.sh <folder> quit
# Stones: stones=1-3 gives every stone of that tier, builds=ruby.onyx.-/opal.pearl.garnet+... says who carries which (E/R, hero by hero),
#         "stay; info" tells what they do and have given.
# Options of start: lag=0.35 (how late the small steps notice a warning), rites=hand (the king's demands are yours: "1 go 8 -3; 2 still; run 2").
# The window opens beyond the edge of the screen.
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
D=$1; shift
mkdir -p "$D"; D=$(cd "$D" && { pwd -W 2>/dev/null || pwd; })
if [ "$1" = start ]; then
	shift
	rm -f "$D/order.txt" "$D/answer.txt"
	HOW="--windowed --resolution 1600x900 --position 6000,200"
	case " $* " in *" nowindow "*) HOW=--headless;; esac
	timeout 7200 "$G" $HOW --path . --script res://tests/play.gd -- folder="$D" "$@" > "$D/log.txt" 2>&1 &
else
	rm -f "$D/answer.txt"
	printf '%s' "$*" > "$D/order.tmp" && mv "$D/order.tmp" "$D/order.txt"
fi
n=0
while [ ! -f "$D/answer.txt" ]; do
	sleep 0.1; n=$((n + 1))
	if [ $n -gt 1500 ]; then echo "no answer, the log says:"; tail -20 "$D/log.txt"; exit 1; fi
done
cat "$D/answer.txt"
grep -E "SCRIPT ERROR|SHADER ERROR" -A 3 "$D/log.txt" | tail -12
exit 0
