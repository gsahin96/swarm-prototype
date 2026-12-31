#!/bin/sh
# One room, two runs, as separate programs: the friends find the room by themselves (no code), everybody loses the first run,
# reads, buys an upgrade and gets ready, and the second run starts in the same room with what was bought.
# Must say the same "might of all" everywhere, the host's (the first) above 1: he only buys after the first run, so the
# second one has begun. Also "repairs 0" and "somebody idle 0".
# Usage, from game/: sh tests/rounds.sh [players] [seconds]      GAME=build/SwarmPrototype.exe tries the finished game instead
G="C:/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
run() { if [ -n "$GAME" ]; then timeout $L "$GAME" --headless "$@"; else timeout $L "$G" --headless --path . "$@"; fi; }
N=${1:-3}; S=${2:-55}; L=$((S + 30))
SHOW="^room|sees the room|round|SCRIPT ERROR|at: _|at: res"
( run -- bot idle share host=$N rounds=2 norouter name=Ev seed=4 level=2 map=3 hero=mage lag=40 jitter=10 loss=2 quit=$((S + 3)) 2>&1 | grep -E "$SHOW" ) &
sleep 2
i=1
while [ $i -lt $N ]; do
	h=$(echo "archer warrior priest rogue" | cut -d' ' -f$i)
	( run -- bot idle join=find rounds=2 name=Dost$i hero=$h lag=40 jitter=10 loss=2 quit=$S 2>&1 | grep -E "$SHOW" ) &
	i=$((i + 1))
done
wait
