#!/bin/bash
# Films one page of the demo on the Mac, after mp_run_mac.sh has built it: pictures (gmmediapipe_show_<page>/00000.png...) in the
# runner's save folder, one for each 1/60 s of the page's own time. Nothing is played.
#     bash tools/mac/show_mac.sh fire|fruit|robot|reef|things|dragon [first second] [seconds] [work folder]
D="${4:-/tmp/gmx_gmmediapipe}/bin/game.ios"; P="${1:-fire}"; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/gmmediapipe_show_$P"; L=/tmp/gmmediapipe_show.log; rm -f $L
open -n -a "$RT/mac/YoYo Runner.app" --env GMMEDIAPIPE_SHOW=$P --env GMMEDIAPIPE_FROM=${2:-0} --env GMMEDIAPIPE_LONG=${3:-10} --stdout $L --stderr $L --args -game "$D"
for i in $(seq 60); do pgrep -f "game $D" >/dev/null && break; sleep 1; done; sleep 2; for i in $(seq 1500); do pgrep -f "game $D" >/dev/null || break; sleep 1; done
pkill -f "game $D"; grep -A6 "ERROR" $L | head -20; grep "failed" $L | head; ls "$S" | wc -l; echo "film done"
