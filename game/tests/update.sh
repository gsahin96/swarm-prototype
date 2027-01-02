#!/bin/sh
# A real game brings itself up to date: a copy of <old exe> starts, finds the release in <folder> (filled by
# tools/make_release.gd), fetches what is new, puts itself in place and starts again. No window, nobody's save is touched.
# "bot join=-" keeps it in the lobby without asking the network for rooms: friends who play right now see nothing of it.
# Must say "same file: yes", "left over: 0" and "asked again: yes" (that is the new one, already started).
# Usage, from game/: sh tests/update.sh <old exe> <folder of the release>
OLD=$1; NEW=$2; PORT=24791
PLAY=$(mktemp -d); cp "$OLD" "$PLAY/Oyun deneme.exe"
python tests/update_server.py "$NEW" $PORT > "$PLAY/server.txt" 2>&1 & SERVER=$!
sleep 1
"$PLAY/Oyun deneme.exe" --headless -- update=http://127.0.0.1:$PORT progress=user://test_progress_update.cfg bot join=- > "$PLAY/game.txt" 2>&1 &
n=0; while [ $n -lt ${WAIT:-90} ] && [ "$(grep -c version.json "$PLAY/server.txt")" -lt 2 ]; do sleep 1; n=$((n + 1)); done
sleep 5
echo "after $n seconds, $(grep -c SwarmPrototype.exe "$PLAY/server.txt") parts: $(tail -1 "$PLAY/server.txt")"
[ "$(sha256sum < "$PLAY/Oyun deneme.exe")" = "$(sha256sum < "$NEW/SwarmPrototype.exe")" ] && echo "same file: yes" || echo "same file: NO"
echo "left over: $(ls "$PLAY" | grep -cE "\.(old|new)$")"
[ "$(grep -c version.json "$PLAY/server.txt")" -ge 2 ] && echo "asked again: yes" || echo "asked again: NO"
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='Oyun deneme.exe'\" | ForEach-Object { 'runs: ' + \$_.CommandLine; Stop-Process -Id \$_.ProcessId }"
kill $SERVER; grep -E "ERROR" "$PLAY/game.txt" | head -5
sleep 1; rm -rf "$PLAY"
