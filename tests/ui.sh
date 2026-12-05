#!/bin/bash
# The client side, offscreen: a picked-up spawner's tooltip (name, Hold Shift, the stats with Shift), the W guide,
# JEI's Spawner Modification category, Jade's line, Capturing on a sword, the banned egg's line. Screenshots go to the game folder;
# look at them (tip.png, tip_shift.png, guide.png, jei.png, jade.png, jade_ctrl.png).
. "$(dirname "$0")/ctl.sh"
. "$(dirname "$0")/reset.sh"
ensure_game
reset_area
c respawn >/dev/null 2>&1; c command "gamemode survival" >/dev/null
c command "clear @s" >/dev/null
c command "time set noon" >/dev/null; c command "difficulty easy" >/dev/null
c command "effect give @s minecraft:resistance infinite 4 true" >/dev/null
c fill 80 99 -40 100 99 -20 minecraft:stone >/dev/null; c fill 80 100 -40 100 110 -20 minecraft:air >/dev/null
c command "kill @e[type=!player]" >/dev/null
# A silk-touched spawner, made the way the drop makes it (break a modified spawner with Silk Touch).
c command "tp @s 90 100 -30" >/dev/null; c wait 10 >/dev/null
c setblock 90 100 -27 minecraft:spawner >/dev/null
for it in zombie_spawn_egg chorus_fruit echo_shard sugar; do c give minecraft:$it 1 >/dev/null; c select minecraft:$it >/dev/null; c interact 90 100 -27 >/dev/null; done
c command 'give @s minecraft:diamond_pickaxe[enchantments={"minecraft:silk_touch":1}]' >/dev/null; c select minecraft:diamond_pickaxe >/dev/null
c break 90 100 -27 >/dev/null; c wait 15 >/dev/null; c command "tp @s 90 100 -27" >/dev/null; c wait 30 >/dev/null
c command "clear @s minecraft:diamond_pickaxe" >/dev/null
c command 'give @s minecraft:diamond_sword[enchantments={"apothic_spawners:capturing":3}]' | grep -o '"chat":\[[^]]*\]'
c open-inventory >/dev/null
slot=$(c screen | python -c "import json,sys; print([s['slot'] for s in json.load(sys.stdin)['slots'] if s.get('item')=='minecraft:spawner'][0])")
read x y <<<"$(c ui | python -c "import json,sys; w=[w for w in json.load(sys.stdin)['widgets'] if w['id']=='slot-$slot'][0]['bounds']; print(int(w[0]+8), int(w[1]+8))")"
c drag-at $((x+18)) $y $((x+9)) $y $x $y >/dev/null; c wait 3 >/dev/null
c screenshot "$G\\tip.png" >/dev/null
c key shift down >/dev/null; c wait 3 >/dev/null; c screenshot "$G\\tip_shift.png" >/dev/null; c key shift up >/dev/null
c key w tap >/dev/null; c wait 5 >/dev/null; c screenshot "$G\guide.png" >/dev/null
c key escape tap >/dev/null; c wait 2 >/dev/null
# JEI: the spawner's uses are the Spawner Modification category (as U over it; ctl's key reaches the slot only
# with a real pointer, so the command JEI's own test uses).
export MSYS_NO_PATHCONV=1
c close >/dev/null; c chat "/jei uses minecraft:spawner" >/dev/null; c wait 5 >/dev/null
c open-inventory >/dev/null; c wait 10 >/dev/null; c screenshot "$G\jei.png" >/dev/null
# The card's own tooltips (jei-fork's RecipeDef::hover): over the first stat line, and over the main hand's "?".
read gw gh <<<"$(c ui | python -c "import json,sys; g=json.load(sys.stdin)['gui_size']; print(int(g[0]), int(g[1]))")"
echo "gui $gw x $gh"
c drag-at $((gw*1250/2000)) $((gh*480/1125)) $((gw*1255/2000)) $((gh*480/1125)) >/dev/null; c wait 3 >/dev/null; c screenshot "$G\jei_hover_stat.png" >/dev/null
c drag-at $((gw*620/2000)) $((gh*418/1125)) $((gw*623/2000)) $((gh*418/1125)) >/dev/null; c wait 3 >/dev/null; c screenshot "$G\jei_hover_hand.png" >/dev/null
c key escape tap >/dev/null; c wait 5 >/dev/null; c close >/dev/null 2>&1; c resume >/dev/null 2>&1
# Jade: a spawner under the crosshair, without and with Ctrl.
c setblock 90 100 -27 minecraft:spawner >/dev/null; c command "tp @s 90 100 -30" >/dev/null; c wait 5 >/dev/null
c look-at-block 90 100 -27 >/dev/null; c wait 10 >/dev/null; c screenshot "$G\jade.png" >/dev/null
c key ctrl down >/dev/null; c wait 20 >/dev/null; c screenshot "$G\jade_ctrl.png" >/dev/null; c key ctrl up >/dev/null
echo "screenshots in $G"
