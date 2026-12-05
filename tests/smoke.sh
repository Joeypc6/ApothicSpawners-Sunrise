#!/bin/bash
# In-game test of apothicspawners-fork, offscreen, on its own instance, socket and game folder.
# Usage: bash smoke.sh   (after Z:\AE2Converter-build\fork\build_apothic.sh). Prints PASS/FAIL lines.
. "$(dirname "$0")/ctl.sh"
. "$(dirname "$0")/reset.sh"
export APOTHIC_DEBUG=1
S=(90 100 -27)          # the spawner
P="${S[0]} ${S[1]} ${S[2]}"
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
# Active (counts its Delay down) with the player 40 blocks off, out of any vanilla range: the spawner_active hook.
ticking() { c command "data merge block $P {Delay:400s}" >/dev/null; c command "tp @s 90 100 -66" >/dev/null; c wait 40 >/dev/null; local d=$(get Delay); c command "tp @s 90 100 -30" >/dev/null; c wait 3 >/dev/null; [[ "$d" != 400s ]]; }
get() { c command "data get block $P $1" | python -c "import json,sys; t=json.load(sys.stdin)['chat'][0]; print(t.split('data: ',1)[-1])"; }

ensure_game
reset_area
c command "difficulty easy" >/dev/null
c command "effect give @s minecraft:resistance infinite 4 true" >/dev/null
c command "time set noon" >/dev/null
c command "gamemode survival" >/dev/null
c fill 80 99 -40 100 99 -20 minecraft:stone >/dev/null
c fill 80 100 -40 100 110 -20 minecraft:air >/dev/null
c command "kill @e[type=!player]" >/dev/null
c respawn >/dev/null 2>&1; c wait 10 >/dev/null
c command "setworldspawn 90 100 -30" >/dev/null
c command "tp @s 90 100 -30" >/dev/null; c wait 20 >/dev/null
c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
c setblock $P minecraft:spawner >/dev/null
c command "clear @s" >/dev/null

# Spawn egg: one potential, the Java ext's setEntityId.
c give minecraft:zombie_spawn_egg 1 >/dev/null; c select minecraft:zombie_spawn_egg >/dev/null
c interact $P >/dev/null; c wait 3 >/dev/null
check "egg sets the mob" '[[ "$(get SpawnData)" == *zombie* ]]'
check "egg makes it the only potential" '[[ "$(get SpawnPotentials)" == *zombie* ]]'

# Banned egg (the Warden is in the blacklist tag): refused.
c give minecraft:warden_spawn_egg 1 >/dev/null; c select minecraft:warden_spawn_egg >/dev/null
c interact $P >/dev/null; c wait 3 >/dev/null
check "banned egg refused" '[[ "$(get SpawnData)" != *warden* ]]'

# Sugar: min delay 200 -> 190, one sugar used.
c give minecraft:sugar 2 >/dev/null; c select minecraft:sugar >/dev/null
c interact $P >/dev/null; c wait 3 >/dev/null
check "sugar lowers min delay" '[[ "$(get MinSpawnDelay)" == 190s ]]'
check "sugar used up" '[[ "$(c inventory | grep -o "\"minecraft:sugar\":[0-9]*")" == *":1" ]]'

# Inverse with quartz in the off hand: min delay back up; quartz kept (consumes_offhand false).
c command "item replace entity @s weapon.offhand with minecraft:quartz" >/dev/null
c select minecraft:sugar >/dev/null; c interact $P >/dev/null; c wait 3 >/dev/null
check "inverse raises min delay" '[[ "$(get MinSpawnDelay)" == 200s ]]'
check "off-hand quartz kept" '[[ "$(c inventory | grep -o "\"offhand\":{[^}]*}")" == *quartz* ]]'
c command "item replace entity @s weapon.offhand with minecraft:air" >/dev/null

# Ignore players (nether star): vanilla range -1; Redstone control (comparator): range 0 without a signal.
c give minecraft:nether_star 1 >/dev/null; c select minecraft:nether_star >/dev/null; c interact $P >/dev/null; c wait 3 >/dev/null
check "ignore players -> active at any distance" 'ticking'
check "advancement Factory-Ready" '[[ "$(c command "advancement revoke @s only apothic_spawners:players")" == *Revoked* ]]'
c give minecraft:comparator 1 >/dev/null; c select minecraft:comparator >/dev/null; c interact $P >/dev/null; c wait 3 >/dev/null
check "redstone control, no signal -> off" '! ticking'
c setblock 91 100 -27 minecraft:redstone_block >/dev/null; c wait 3 >/dev/null
check "redstone control, powered -> on" 'ticking'

# Silk touch: the spawner drops with its data; the pickaxe takes 100.
c command "clear @s" >/dev/null; c command "kill @e[type=!player]" >/dev/null
c command 'give @s minecraft:diamond_pickaxe[enchantments={"minecraft:silk_touch":1}]' >/dev/null; c select minecraft:diamond_pickaxe >/dev/null
out=$(c break $P)
check "silk touch drops the spawner" '[[ "$out" == *'"'"'"drops":{"minecraft:spawner":1}'"'"'* ]]'
check "silk touch costs the tool 100" '[[ "$out" == *'"'"'"damage":100'"'"'* ]]'
c wait 15 >/dev/null; c command "tp @s 90 100 -27" >/dev/null; c wait 30 >/dev/null
c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
check "spawner picked up" '[[ "$(c inventory)" == *minecraft:spawner* ]]'
c select minecraft:spawner >/dev/null; c place 90 100 -26 >/dev/null; c wait 5 >/dev/null
P="90 100 -26"
check "placed spawner keeps its mob" '[[ "$(get SpawnData)" == *zombie* ]]'
check "placed spawner keeps Redstone Control (unpowered: idle)" '! ticking'
c setblock 91 100 -26 minecraft:redstone_block >/dev/null; c wait 3 >/dev/null
check "placed spawner keeps Ignore Players (powered: active far away)" 'ticking'
check "placed spawner keeps its min delay" '[[ "$(get MinSpawnDelay)" == 200s ]]'
c setblock $P minecraft:air >/dev/null

echo "passed $pass, failed $fail"
