#!/bin/bash
# In-game test of the spawned mobs' stats, Ignore Conditions, Echoing, the despawn hold, instability and movable
# no-AI endermen, offscreen. Usage: bash mobs.sh (after smoke.sh's world exists). Prints PASS/FAIL lines.
. "$(dirname "$0")/ctl.sh"
. "$(dirname "$0")/reset.sh"
LOG="$GU/apothic_spawners-debug.log"
export APOTHIC_DEBUG=1
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
ent() { c command "data get entity @e[type=$1,limit=1,sort=nearest,distance=..12] $2" | python -c "import json,sys; t=json.load(sys.stdin)['chat'][0]; print(t.split('data: ',1)[-1])"; }
use() { c command "clear @s" >/dev/null; c give minecraft:$1 1 >/dev/null; c select minecraft:$1 >/dev/null; c interact $2 >/dev/null; }

ensure_game
reset_area
c respawn >/dev/null 2>&1; c wait 5 >/dev/null
c command "gamemode creative" >/dev/null
c command "difficulty easy" >/dev/null
c command "time set noon" >/dev/null
c command "item replace entity @s weapon.offhand with minecraft:air" >/dev/null
c fill 80 99 -40 100 99 -20 minecraft:stone >/dev/null
c fill 80 100 -40 100 110 -20 minecraft:air >/dev/null
c command "kill @e[type=!player]" >/dev/null
c command "tp @s 90 100 -30" >/dev/null; c wait 10 >/dev/null

# A zombie spawner at noon with Ignore Conditions, No AI, Silent, Youthful, Burning, Echoing I, Initial Health -5%.
Z="90 100 -26"
c setblock $Z minecraft:spawner >/dev/null
for it in zombie_spawn_egg conduit chorus_fruit white_wool golden_dandelion campfire echo_shard pointed_dripstone; do use $it "$Z"; done
c command "data merge block $Z {Delay:1s}" >/dev/null; c wait 30 >/dev/null
check "zombie spawned at noon (ignore conditions)" '[[ -n "$(c entities 12 zombie | grep -o "\"id\":[0-9]*")" ]]'
# No AI: a goal mob loses every goal and keeps its physics (the fork can't travel a No AI mob: README); the log says so.
check "no AI (its AI step paused, physics on)" 'grep -q "movable .*: paused" "$GU/apothic_spawners-debug.log"'
check "silent" '[[ "$(ent zombie Silent)" == 1b ]]'
check "youthful" '[[ "$(ent zombie IsBaby)" == 1b ]]'
check "burning" '[[ "$(ent zombie Fire)" != 0s && "$(ent zombie Fire)" != -1s ]]'
h=$(ent zombie Health); echo "health $h"
check "initial health 95% (19, less what the fire took)" '[[ "$h" =~ ^1[0-9](\.[0-9]+)?f$ ]]'
# Despawn hold: still there after the spawner's mobs had their chance to despawn (creative, far player check).
c command "tp @s 90 100 -100" >/dev/null; c wait 60 >/dev/null; c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
check "despawn delay keeps the mob" '[[ -n "$(c entities 12 zombie | grep -o "\"id\":[0-9]*")" ]]'
# Echoing: a kill gives the loot table twice and double experience.
c command "kill @e[type=zombie,distance=..12]" >/dev/null; c wait 5 >/dev/null
c entities 12 | grep -o '"orbs":[0-9]*' ; c entities 12 item | grep -o '"item":"[a-z_:]*"' | sort | uniq -c
c setblock $Z minecraft:air >/dev/null; c command "kill @e[type=!player]" >/dev/null

# Movable no-AI enderman can't teleport.
E="90 100 -27"
c setblock $E minecraft:spawner >/dev/null
for it in enderman_spawn_egg conduit chorus_fruit; do use $it "$E"; done
c command "data merge block $E {Delay:1s}" >/dev/null; c wait 30 >/dev/null
c setblock $E minecraft:air >/dev/null
before=$(c entities 12 enderman | grep -o '"pos":\[[^]]*\]' | head -1)
c command "damage @e[type=enderman,limit=1,sort=nearest] 1 minecraft:arrow" >/dev/null; c wait 5 >/dev/null
after=$(c entities 12 enderman | grep -o '"pos":\[[^]]*\]' | head -1)
# A movable mob still gets pushed (by the others, by the hit): a teleport is a jump of several blocks.
moved=$(python -c "import json,sys; a=json.loads('{'+sys.argv[1]+'}')['pos']; b=json.loads('{'+sys.argv[2]+'}')['pos']; print(sum((x-y)**2 for x,y in zip(a,b))**0.5)" "$before" "$after" 2>/dev/null || echo 99)
check "movable enderman doesn't teleport when shot (moved ${moved})" '[[ -n "$before" ]] && python -c "import sys; sys.exit(0 if float(sys.argv[1]) < 2 else 1)" "$moved"'
c command "kill @e[type=!player]" >/dev/null; c wait 30 >/dev/null
# The control: a plain No AI enderman (not a spawner's) still teleports when shot, as in vanilla.
c command "summon enderman 93 100 -30 {NoAI:1b}" >/dev/null; c wait 5 >/dev/null
before=$(c entities 12 enderman | grep -o '"pos":\[[^]]*\]' | head -1)
c command "damage @e[type=enderman,limit=1,sort=nearest] 1 minecraft:arrow" >/dev/null; c wait 5 >/dev/null
after=$(c entities 64 enderman | grep -o '"pos":\[[^]]*\]' | head -1)
check "control: plain no-AI enderman teleports ($before -> $after)" '[[ -n "$before" && "$before" != "$after" ]]'
c command "kill @e[type=!player]" >/dev/null; c wait 30 >/dev/null

# Unstable: TNT next to a spawner spares it; it bursts three seconds later with its mob and iron chains.
U="90 100 -26"
c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
c setblock $U minecraft:spawner >/dev/null; use skeleton_spawn_egg "$U"
check "skeleton egg set" '[[ "$(c command "data get block $U SpawnData")" == *skeleton* ]]'
c command "tp @s 90 100 -45" >/dev/null; c wait 5 >/dev/null
d0=$(grep -c "drops minecraft:skeleton" "$LOG"); c command "summon tnt 90 100 -28 {fuse:1}" >/dev/null; c wait 10 >/dev/null
check "spawner survives the blast" '[[ "$(c block $U)" == *spawner* ]]'
# Unstable: idle (the spawner_active hook), so its Delay doesn't count down.
c command "data merge block $U {Delay:400s}" >/dev/null; c wait 20 >/dev/null
check "unstable spawner inactive" '[[ "$(c command "data get block $U Delay")" == *400s* ]]'
c wait 70 >/dev/null
check "unstable spawner burst" '[[ "$(c block $U)" != *spawner* ]]'
# At noon the burst's skeletons burn in the sun: alive now, or died since the blast (the debug log's drops).
check "burst left skeletons" '[[ -n "$(c entities 32 skeleton | grep -o "\"id\":[0-9]*")" || $(( $(grep -c "drops minecraft:skeleton" "$LOG") - d0 )) -ge 1 ]]'
check "burst left iron chains" '[[ "$(c entities 20 item)" == *iron_chain* ]]'

echo "passed $pass, failed $fail"
