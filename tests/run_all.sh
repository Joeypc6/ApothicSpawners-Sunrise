#!/bin/bash
# Every test script back to back in one game session, as a release check: 0 FAIL expected.
cd "$(dirname "$0")"
. "$(dirname "$0")/ctl.sh"; . ./reset.sh
ensure_game
for t in smoke mobs extra ui; do echo "== $t"; timeout 2400 bash $t.sh 2>&1 | grep -E "FAIL|passed|screenshots"; done
# The shared world back as the session rules want it for the next session: peaceful, day, no daylight cycle, healed,
# the test area's mobs and items gone, creative.
c command "kill @e[type=!player]" >/dev/null
c command "difficulty peaceful" >/dev/null; c command "time set day" >/dev/null; c command "gamerule advance_time false" >/dev/null
c command "effect give @s minecraft:instant_health 1 10 true" >/dev/null; c command "gamemode creative" >/dev/null
echo "world restored: peaceful, day, no cycle, healed"
