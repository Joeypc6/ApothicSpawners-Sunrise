#!/bin/bash
# Save/reload: PHASE=set makes a zombie spawner with Sugar (MinSpawnDelay 190) and Ignore Players (nether star, a
# stat in the mod's attachment); quit and restart the same world; PHASE=check reads them back: the mob, the delay,
# and the spawner still active with the player 40 blocks off (Ignore Players survived the save).
. "$(dirname "$0")/ctl.sh"
export MSYS_NO_PATHCONV=1
P="90 100 -26"
get() { c command "data get block $P $1" | python -c "import json,sys; t=json.load(sys.stdin)['chat'][0]; print(t.split('data: ',1)[-1])"; }
far_active() { c command "data merge block $P {Delay:400s}" >/dev/null; c command "tp @s 90 101 -66" >/dev/null; c wait 40 >/dev/null; local d=$(get Delay); c command "tp @s 90 101 -30" >/dev/null; c wait 3 >/dev/null; [[ "$d" =~ ^[0-9]+s$ && "$d" != 400s ]]; }
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fi; }
if [ "$PHASE" = set ]; then
  c command "gamemode survival" >/dev/null; c command "difficulty peaceful" >/dev/null; c command "time set day" >/dev/null
  c command "effect give @s minecraft:resistance infinite 4 true" >/dev/null
  c fill 80 99 -40 100 99 -20 minecraft:stone >/dev/null; c fill 80 100 -40 100 110 -20 minecraft:air >/dev/null
  c command "tp @s 90 100 -28" >/dev/null; c wait 20 >/dev/null
  c setblock $P minecraft:spawner >/dev/null
  c wait 40 >/dev/null
  for it in zombie_spawn_egg sugar nether_star; do c command "clear @s" >/dev/null; c give minecraft:$it 1 >/dev/null; c select minecraft:$it >/dev/null; c interact $P >/dev/null; c wait 3 >/dev/null; done
  check "set: mob" '[[ "$(get SpawnData)" == *zombie* ]]'
  check "set: min delay 190" '[[ "$(get MinSpawnDelay)" == 190s ]]'
  check "set: ignore players (active far away)" 'far_active'
  c command "save-all flush" >/dev/null; c wait 20 >/dev/null
else
  c command "tp @s 90 100 -28" >/dev/null; c wait 40 >/dev/null
  echo "block: $(c block $P)"
  check "reload: mob kept" '[[ "$(get SpawnData)" == *zombie* ]]'
  check "reload: min delay 190 kept" '[[ "$(get MinSpawnDelay)" == 190s ]]'
  check "reload: ignore players kept (active far away)" 'far_active'
fi
