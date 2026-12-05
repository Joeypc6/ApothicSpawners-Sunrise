# Waits for the game the user started.
ensure_game() {
  # Sunrise: the user starts the game and Agent Control (see STATUS.md); the scripts never launch or quit it.
  c wait-ready >/dev/null 2>&1 || { echo "FAIL no game answers: start it with Agent Control"; exit 1; }
}
# Sourced by every test script: the test area and the player as each script expects them, whatever ran before
# (a dark box, grass, mobs, items, the time, effects, the inventory, experience).
reset_area() {
  c respawn >/dev/null 2>&1; c close >/dev/null 2>&1; c resume >/dev/null 2>&1
  c command "gamemode survival" >/dev/null; c command "difficulty easy" >/dev/null; c command "time set noon" >/dev/null
  c command "weather clear" >/dev/null; c command "gamerule advance_time false" >/dev/null
  c fill 70 99 -50 110 99 -10 minecraft:stone >/dev/null; c fill 70 100 -50 110 115 -10 minecraft:air >/dev/null
  c command "kill @e[type=!player]" >/dev/null; c wait 25 >/dev/null; c command "kill @e[type=item]" >/dev/null
  c command "clear @s" >/dev/null; c command "item replace entity @s weapon.offhand with minecraft:air" >/dev/null
  c command "effect clear @s" >/dev/null; c command "effect give @s minecraft:resistance infinite 4 true" >/dev/null
  c command "effect give @s minecraft:instant_health 1 10 true" >/dev/null
  c command "xp set @s 0 levels" >/dev/null; c command "xp set @s 0 points" >/dev/null
  c command "tp @s 90 100 -30" >/dev/null; c wait 10 >/dev/null
}
