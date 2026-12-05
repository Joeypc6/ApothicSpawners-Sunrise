#!/bin/bash
# In-game test of spawners set to the boss mobs (Wither, Ender Dragon, Warden): the blacklist
# (`apothic_spawners:blacklisted_from_spawners`: warden, elder guardian, #c:bosses) refuses their spawn eggs on a
# spawner (Java's `ASEvents.handleUseItem`), a spawner given the boss by /data still spawns it as vanilla does,
# modifiers applied to it don't crash, the boss's own drops, and the game still answers afterwards. PASS/FAIL lines.
# Not yet run (added 2026-11-27 for the next round).
. "$(dirname "$0")/ctl.sh"
. "$(dirname "$0")/reset.sh"
export APOTHIC_DEBUG=1 MSYS_NO_PATHCONV=1
LOG="$GU/apothic_spawners-debug.log"
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
use() { read bx by bz <<<"$2"; c command "tp @s $bx $by $((bz-2))" >/dev/null; c wait 3 >/dev/null; c command "clear @s" >/dev/null; c give minecraft:$1 1 >/dev/null; c select minecraft:$1 >/dev/null; c interact $2 >/dev/null; }
count() { c command "execute if entity @e[$1]" | python -c "import json,sys,re; t=json.load(sys.stdin)['chat'][0]; m=re.search(r'(\d+)',t); print(m.group(1) if m else 0)"; }
items() { c entities 40 item | python -c "import json,sys; print(sum(e['item']['count'] for e in json.load(sys.stdin)['entities'] if e['item']['item']=='$1'))"; }
alive() { c wait-ready >/dev/null 2>&1 && c state | grep -q '"ticks"'; }

# The player's inventory is saved before the test clears it and given back at the end (ids and counts; item
# components such as enchantments aren't kept).
INV=$(mktemp)
restore_inv() {
  c command "clear @s" >/dev/null
  python -c "
import json,sys
d=json.load(open(sys.argv[1]))
for e in d.get('hotbar',[])+d.get('main',[]):
    if not e or not e.get('item'): continue
    s=e['slot']; where='hotbar.%d'%s if s<9 else 'inventory.%d'%(s-9)
    print('item replace entity @s %s with %s %d'%(where,e['item'],e['count']))
" "$(cygpath -w "$INV")" | tr -d '
' | while read -r cmd; do c command "$cmd" >/dev/null; done
}
ensure_game
c inventory > "$INV"
reset_area
c command "gamemode creative" >/dev/null; c command "difficulty easy" >/dev/null; c command "gamerule doMobLoot true" >/dev/null
c command "gamerule mobGriefing false" >/dev/null
S="90 100 -26"

for boss in ${BOSSES:-wither ender_dragon warden}; do
  c command "kill @e[type=!player]" >/dev/null; c setblock $S minecraft:air >/dev/null; c setblock $S minecraft:spawner >/dev/null
  # 1. Its spawn egg on a spawner is refused: the spawn data stays empty (no `id`).
  use ${boss}_spawn_egg "$S"; c wait 5 >/dev/null
  check "$boss: its spawn egg is refused on a spawner" '[[ "$(c command "data get block $S SpawnData")" != *$boss* ]]'
  # 2. Set by /data (as Java allows), with modifiers on it: Ignore Conditions (conduit), No AI (chorus fruit).
  c command "data merge block $S {SpawnData:{entity:{id:\"minecraft:$boss\"}},SpawnPotentials:[],Delay:1s,MinSpawnDelay:20s,MaxSpawnDelay:20s,SpawnCount:1s,MaxNearbyEntities:1s,RequiredPlayerRange:16s}" >/dev/null
  for it in conduit chorus_fruit; do use $it "$S"; done
  # Each pass restarts the delay (the modifiers write the stats' 200..800 back): up to 30 spawn attempts.
  for i in $(seq 1 30); do c command "data merge block $S {Delay:1s}" >/dev/null; c wait 6 >/dev/null; [[ $(count "type=$boss") -ge 1 ]] && break; done
  echo "$boss: attempts $i"
  n=$(count "type=$boss")
  echo "$boss spawned: $n"
  # MaxNearbyEntities counts only inside the spawner's box: a flying Wither that left it doesn't count (vanilla).
check "$boss: the spawner spawns it" '[[ "$n" -ge 1 ]]'
  check "$boss: no AI applied without a crash" 'alive'
  c setblock $S minecraft:air >/dev/null
  # 3. Its drops on death (the Wither's nether star, the Warden's sculk catalyst; the dragon drops no loot).
  c command "kill @e[type=$boss]" >/dev/null; c wait 60 >/dev/null
  case $boss in
    wither) check "wither: drops a nether star" '[[ $(items minecraft:nether_star) -ge 1 ]]' ;;
    warden) check "warden: drops a sculk catalyst" '[[ $(items minecraft:sculk_catalyst) -ge 1 ]]' ;;
    ender_dragon) check "ender dragon: dies without a softlock (no portal in the overworld)" 'alive && [[ $(count "type=ender_dragon") -eq 0 ]]' ;;
  esac
  check "$boss: the game still answers" 'alive'
done
# --- The unstable burst (mobs.sh's last check): TNT by a skeleton spawner spares it; three seconds later it bursts
# into twelve skeletons and iron chains. Counted right after the burst, wide, and the skeleton deaths logged.
if [ -z "$ONLY_BOSS" ]; then
  c command "kill @e[type=!player]" >/dev/null; c command "difficulty easy" >/dev/null
  c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
  c setblock $S minecraft:spawner >/dev/null; c command "data merge block $S {SpawnData:{entity:{id:\"minecraft:skeleton\"}},Delay:600s}" >/dev/null
  c command "tp @s 90 100 -45" >/dev/null; c wait 5 >/dev/null
  deaths0=$(grep -c "drops minecraft:skeleton" "$LOG")
  c command "summon tnt 90 100 -28 {fuse:1}" >/dev/null; c wait 10 >/dev/null
  check "burst: the spawner survives the blast" '[[ "$(c block $S)" == *spawner* ]]'
  for i in $(seq 1 12); do c wait 10 >/dev/null; [[ "$(c block $S)" != *spawner* ]] && break; done
  c wait 2 >/dev/null
  sk=$(count "type=skeleton"); deaths=$(( $(grep -c "drops minecraft:skeleton" "$LOG") - deaths0 ))
  echo "burst: skeletons alive $sk, skeleton deaths since the TNT $deaths"
  check "burst: the spawner went" '[[ "$(c block $S)" != *spawner* ]]'
  check "burst: left skeletons" '[[ "$sk" -ge 1 ]]'
fi
c command "kill @e[type=!player]" >/dev/null; c command "gamerule mobGriefing true" >/dev/null
# The burst blows a crater (Java's explosion of 8 with block interaction) in the floor: fill it back.
c command "fill 70 99 -50 110 99 -10 minecraft:stone replace minecraft:air" >/dev/null
restore_inv; rm -f "$INV"
c command "difficulty peaceful" >/dev/null; c command "time set day" >/dev/null; c command "gamerule advance_time false" >/dev/null
c command "effect give @s minecraft:instant_health 1 10 true" >/dev/null; c command "gamemode creative" >/dev/null
echo "passed $pass, failed $fail"
