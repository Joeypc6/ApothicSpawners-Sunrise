#!/bin/bash
# Performance budget sample (0.1 ms/frame, 0.1 ms/tick): ten pig spawners around the player (modified by items when
# the mod is on), peaceful, then `bench 8` into $1. Run once with the mod on and once off, same world.
. "$(dirname "$0")/ctl.sh"
OUT=$1
c command "gamemode creative" >/dev/null; c command "difficulty peaceful" >/dev/null; c command "time set day" >/dev/null
c command "gamerule advance_time false" >/dev/null; c command "tp @s 90 101 -30" >/dev/null; c wait 20 >/dev/null
c command "kill @e[type=!player]" >/dev/null
for i in 0 1 2 3 4 5 6 7 8 9; do
  x=$((84+i)); c setblock $x 100 -24 minecraft:air >/dev/null
  c setblock $x 100 -24 minecraft:spawner >/dev/null
  c command "data merge block $x 100 -24 {SpawnData:{entity:{id:\"minecraft:pig\"}},MaxNearbyEntities:6s}" >/dev/null
  if [ -n "$MODIFY" ]; then
    c command "tp @s $x 101 -26" >/dev/null; c wait 2 >/dev/null
    for it in sugar chorus_fruit; do c command "clear @s" >/dev/null; c give minecraft:$it 1 >/dev/null; c select minecraft:$it >/dev/null; c interact $x 100 -24 >/dev/null; done
  fi
done
c command "tp @s 89 101 -30" >/dev/null; c look 0 30 >/dev/null 2>&1; c wait 200 >/dev/null
c bench 8 > "$OUT"
c command "kill @e[type=!player]" >/dev/null
python -c "
import json,sys; s=open(sys.argv[1]).read(); d=json.loads(s)
print('cpu avg %.3f p99 %.3f max %.3f | tick avg %.3f slow %.3f | frame max %.2f' % (d['cpu']['avg_ms'],d['cpu']['p99_ms'],d['cpu']['max_ms'],d['phases_avg_ms']['tick'],d['slow_phases_avg_ms']['tick'],d['max_ms']))
" "$(cygpath -w "$OUT")"
