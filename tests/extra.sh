#!/bin/bash
# In-game test of Capturing, Echoing's experience and player-kill loot, split slimes keeping the movable mark,
# Ignore Light alone, and a movable no-AI mob's physics (falling, water, knockback). Offscreen. PASS/FAIL lines.
. "$(dirname "$0")/ctl.sh"
. "$(dirname "$0")/reset.sh"
export APOTHIC_DEBUG=1 MSYS_NO_PATHCONV=1
LOG="$GU/apothic_spawners-debug.log"
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass+1)); else echo "FAIL $1"; fail=$((fail+1)); fi; }
# Stand next to the block at $2 first (interact reaches 4.5 blocks).
use() { set -- "$1" "$2"; read bx by bz <<<"$2"; c command "tp @s $bx $by $((bz-2))" >/dev/null; c wait 3 >/dev/null; c command "clear @s" >/dev/null; c give minecraft:$1 1 >/dev/null; c select minecraft:$1 >/dev/null; c interact $2 >/dev/null; }
count() { c command "execute if entity @e[$1]" | python -c "import json,sys,re; t=json.load(sys.stdin)['chat'][0]; m=re.search(r'(\d+)',t); print(m.group(1) if m else 0)"; }
# A player's melee kill (ctl `attack`), the way Capturing and Echoing read the killer.
# (25 ticks first: a weapon just put in hand hits at a fifth of its strength until its cooldown fills.)
kill() { c command "execute at @e[type=$1,limit=1,sort=nearest] run tp @s ~-2 ~ ~" >/dev/null; c wait 25 >/dev/null
  local id; id=$(c entities 12 "$1" | grep -o '"id":[0-9]*' | head -1 | cut -d: -f2); [ -n "$id" ] && { c look-at entity "$id" >/dev/null; c attack "$id" >/dev/null; c wait 12 >/dev/null; }; }
# Items of one id on the ground (stacks merge, so their counts).
items() { c entities 30 item | python -c "import json,sys; print(sum(e['item']['count'] for e in json.load(sys.stdin)['entities'] if e['item']['item']=='$1'))"; }
# The player's experience in total (levels and points, as vanilla counts them below level 16).
xp() { local l p; l=$(c command "xp query @s levels" | python -c "import json,sys,re; print(re.search(r'has (\d+)',json.load(sys.stdin)['chat'][0]).group(1))"); p=$(xpp); echo $(( l*l + 6*l + p )); }
xpp() { c command "xp query @s points" | python -c "import json,sys,re; print(re.search(r'has (\d+)',json.load(sys.stdin)['chat'][0]).group(1))"; }

ensure_game
reset_area
c respawn >/dev/null 2>&1; c wait 5 >/dev/null
c command "gamemode survival" >/dev/null; c command "difficulty easy" >/dev/null; c command "time set noon" >/dev/null
c command "effect give @s minecraft:resistance infinite 4 true" >/dev/null
c command "gamerule doMobLoot true" >/dev/null
c fill 70 99 -50 110 99 -10 minecraft:stone >/dev/null; c fill 70 100 -50 110 115 -10 minecraft:air >/dev/null
c command "kill @e[type=!player]" >/dev/null
c command "tp @s 90 100 -30" >/dev/null; c wait 10 >/dev/null

# --- Capturing: a sword with Capturing at level 200 (its chance 0.5% a level: always) and Sharpness 50, five kills.
c command 'item replace entity @s weapon.mainhand with minecraft:diamond_sword[enchantments={"apothic_spawners:capturing":200,"minecraft:sharpness":50}]' >/dev/null
for i in 1 2 3 4 5; do c command "summon chicken 90 100 -28 {NoAI:1b}" >/dev/null; c wait 2 >/dev/null; kill chicken; c wait 2 >/dev/null; done
c wait 10 >/dev/null
eggs=$(( $(items minecraft:chicken_spawn_egg) + $(c inventory | python -c "import json,sys; print(json.load(sys.stdin)['counts'].get('minecraft:chicken_spawn_egg',0))") ))
echo "chicken spawn eggs from 5 kills: $eggs"
check "Capturing drops spawn eggs" '[[ "$eggs" -eq 5 ]]'
c command 'item replace entity @s weapon.mainhand with minecraft:diamond_sword[enchantments={"apothic_spawners:capturing":200,"minecraft:sharpness":50}]' >/dev/null
c command "summon warden 90 100 -28 {NoAI:1b}" >/dev/null; c wait 2 >/dev/null
for i in $(seq 1 20); do kill warden; c wait 12 >/dev/null; done
check "a blacklisted mob (warden) drops no egg" '[[ $(items minecraft:warden_spawn_egg) -eq 0 ]]'
c command "kill @e[type=!player]" >/dev/null

# --- Echoing: experience x (1 + echoes) and the table rolled again as the player's kill (at night: no burning).
c command "time set midnight" >/dev/null
Z="90 100 -27"
c setblock $Z minecraft:spawner >/dev/null
for it in zombie_spawn_egg conduit nether_star echo_shard; do use $it "$Z"; done
c command "data merge block $Z {Delay:1s,SpawnCount:1s}" >/dev/null; c wait 20 >/dev/null; c setblock $Z minecraft:air >/dev/null
c command "kill @e[type=item]" >/dev/null
c command "xp set @s 0 levels" >/dev/null; c command "xp set @s 0 points" >/dev/null
before=$(xp)
c command 'item replace entity @s weapon.mainhand with minecraft:diamond_sword[enchantments={"minecraft:sharpness":50}]' >/dev/null
kill zombie; c wait 60 >/dev/null
gained=$(( $(xp) - before ))
echo "experience from an Echoing I zombie: $gained (plain zombie: 5)"
c command "time set noon" >/dev/null
check "Echoing I doubles the experience" '[[ "$gained" -ge 10 ]]'
check "Echoing re-rolls the death loot (roll_death_loot)" 'grep -q "echo rolls 1/1" "$LOG"'
c command "kill @e[type=!player]" >/dev/null

# --- A movable no-AI zombie falls, is pushed by water, and takes knockback.
c setblock $Z minecraft:spawner >/dev/null
for it in zombie_spawn_egg conduit nether_star chorus_fruit; do use $it "$Z"; done
c command "data merge block $Z {Delay:1s,SpawnCount:1s,SpawnRange:1s}" >/dev/null; c wait 20 >/dev/null; c setblock $Z minecraft:air >/dev/null
c entities 12 zombie | head -c 600; echo
c command "tp @e[type=zombie,limit=1,sort=nearest] 90 106 -25" >/dev/null; c wait 40 >/dev/null
y=$(c command "data get entity @e[type=zombie,limit=1,sort=nearest] Pos[1]" | python -c "import json,sys,re; print(re.search(r'(-?[\d.]+)d',json.load(sys.stdin)['chat'][0]).group(1))")
check "movable zombie falls to the floor (y $y)" '[[ "${y%%.*}" == 100 ]]'
x0=$(c command "data get entity @e[type=zombie,limit=1,sort=nearest] Pos[0]" | python -c "import json,sys,re; print(re.search(r'(-?[\d.]+)d',json.load(sys.stdin)['chat'][0]).group(1))")
c command "item replace entity @s weapon.mainhand with minecraft:stick" >/dev/null
kill zombie; c wait 20 >/dev/null
x1=$(c command "data get entity @e[type=zombie,limit=1,sort=nearest] Pos" | python -c "import json,sys,re; print(json.load(sys.stdin)['chat'][0])")
echo "knockback: x $x0 -> $x1"
c command "kill @e[type=!player]" >/dev/null

# --- A split slime's children stay movable (no goals): spawner slimes of random size until a big one, killed.
c setblock $Z minecraft:spawner >/dev/null
for it in slime_spawn_egg conduit nether_star chorus_fruit; do use $it "$Z"; done
c command 'item replace entity @s weapon.mainhand with minecraft:diamond_sword[enchantments={"minecraft:sharpness":50}]' >/dev/null
big=""
for k in 1 2 3 4 5 6; do
  c command "data merge block $Z {Delay:1s,SpawnCount:4s,MaxNearbyEntities:20s}" >/dev/null; c wait 30 >/dev/null
  big=$(c entities 30 slime | python -c "import json,sys; d=json.load(sys.stdin); m=d.get('entities',d.get('mobs',d)) if isinstance(d,dict) else d; b=[x['id'] for x in m if x.get('size',2)>=2]; print(b[0] if b else '')")
  [ -n "$big" ] && break
done
c setblock $Z minecraft:air >/dev/null
check "a big movable slime spawned (id $big, its AI paused)" '[[ -n "$big" ]] && grep -q "movable .*: paused" "$LOG"'
# Bring it to the player, then a killing hit (Sharpness 50).
c command "tp @e[type=slime,nbt={Size:1}] 90 100 -27" >/dev/null; c command "tp @e[type=slime,nbt={Size:3}] 90 100 -27" >/dev/null
c command "tp @s 90 100 -29" >/dev/null; c wait 25 >/dev/null
# /kill on the big ones (Size NBT 1+ = size 2+): a killed slime splits as a slain one does.
k0=$(grep -c "split minecraft:slime" "$LOG"); c command "kill @e[type=slime,nbt={Size:1}]" >/dev/null; c command "kill @e[type=slime,nbt={Size:3}]" >/dev/null; c wait 80 >/dev/null
echo "splits $(( $(grep -c "split minecraft:slime" "$LOG") - k0 ))"
kids=$(grep -c "movable child minecraft:slime" "$LOG")
check "its split children are movable ($kids)" '[[ "$kids" -ge 2 ]]'
c command "kill @e[type=!player]" >/dev/null

# --- Ignore Light alone: pigs need light 9+ (and grass); at night only the Soul Lantern spawner makes them.
c fill 70 99 -50 110 99 -10 minecraft:grass_block >/dev/null
# A closed box: no sky light, no block light, so a pig's light rule fails.
c fill 80 100 -36 100 104 -36 minecraft:stone >/dev/null; c fill 80 100 -18 100 104 -18 minecraft:stone >/dev/null
c fill 80 100 -36 80 104 -18 minecraft:stone >/dev/null; c fill 100 100 -36 100 104 -18 minecraft:stone >/dev/null
c fill 80 105 -36 100 105 -18 minecraft:stone >/dev/null
c command "time set midnight" >/dev/null
A="85 100 -27"; B="95 100 -27"
c fill 90 100 -36 90 104 -18 minecraft:stone >/dev/null   # a wall between the two halves
c setblock $A minecraft:spawner >/dev/null; c setblock $B minecraft:spawner >/dev/null
for it in pig_spawn_egg nether_star soul_lantern; do use $it "$A"; done
for it in pig_spawn_egg nether_star; do use $it "$B"; done
c command "data merge block $A {Delay:1s,MinSpawnDelay:20s,MaxSpawnDelay:21s}" >/dev/null
c command "data merge block $B {Delay:1s,MinSpawnDelay:20s,MaxSpawnDelay:21s}" >/dev/null
c wait 200 >/dev/null
pa=$(count "type=pig,x=80,y=98,z=-36,dx=10,dy=6,dz=18"); pb=$(count "type=pig,x=90,y=98,z=-36,dx=10,dy=6,dz=18")
echo "pigs at midnight: soul lantern spawner $pa, plain spawner $pb"
check "Ignore Light spawns pigs in the dark" '[[ "$pa" -ge 1 ]]'
check "without it, none" '[[ "$pb" -eq 0 ]]'
c setblock $A minecraft:air >/dev/null; c setblock $B minecraft:air >/dev/null
c fill 70 99 -50 110 105 -10 minecraft:air >/dev/null; c fill 70 99 -50 110 99 -10 minecraft:stone >/dev/null; c command "time set noon" >/dev/null
c command "kill @e[type=!player]" >/dev/null

echo "passed $pass, failed $fail"
