# Parity with the Java mod

Audited 2026-12-05 against Apothic Spawners 2.0.1 for Java (26.1.2, Shadows_of_Fire). The audit covers the next
version, 2.0.2, built for Sunrise Dev `814d486` (development commit `363859f47d5ece9ba58c707dc05ab34983009eac`). The
published v2.0.1 runs on Dev `ba1f24e`. The differences only v2.0.1 has are listed at the end.

Evidence comes from scripted in-game tests on a Windows PC: the `814d486` build `native-814d486-f66a0e399e36` and the
same code in `native-814d486-6867d4a65df5`, offscreen and muted in a scratch world. Rows marked "smoke", "mobs" or
"extra" come from the mod's test scripts on the same PC on Sunrise main and on `ba1f24e`; that code is unchanged in
2.0.2. Runs on a Linux VM do not count as evidence.

That PC build leaves out JEI. Launcher 1.3.11 cannot build a mod that uses Sunrise's built-in JEI
([sunrise-launcher#729](https://github.com/sunrise-org/sunrise-launcher/issues/729)), and an optional dependency on a
built-in library never gets its feature switched on, so the JEI code is compiled out
([sunrise#8081](https://github.com/sunrise-org/sunrise/issues/8081)).

**Parity: 87% (39 of 45 rows are Same).**

| # | Feature | Status | Evidence or difference |
| --- | --- | --- | --- |
| 1 | Spawner block keeps modifier stats | Same | smoke and mobs tests |
| 2 | Silk Touch picks up a spawner with its mob and stats | Same | PC `814d486`: the dropped spawner keeps its cow, Min Delay 77, Max Delay 333 and Spawn Count 6 |
| 3 | Silk Touch costs the tool extra durability | Same | PC `814d486`: the pickaxe took 100 damage |
| 4 | Spawner item tooltip lists its stats (hold Shift) | Same | in-game screenshot |
| 5 | Spawner item name coloured by the mob's category | Same | in-game check |
| 6 | Placing a picked-up spawner restores its stats | Same | PC `814d486`: picked up in survival and placed again, the mob and stats are back |
| 7 | Spawn egg on a spawner sets the mob, makes it the only potential, starts a fresh delay | Same | smoke test |
| 8 | Blacklisted mobs (bosses, the Warden) refused from spawn eggs | Same | smoke test |
| 9 | Min Delay modifier (sugar) | Same | smoke test, recipe data matches |
| 10 | Max Delay modifier (clock) | Same | recipe data matches |
| 11 | Spawn Count modifier (fermented spider eye) | Same | recipe data matches |
| 12 | Max Nearby Entities modifier | Same | recipe data matches |
| 13 | Player Range modifier | Same | recipe data matches |
| 14 | Spawn Range modifier (piston) | Same | recipe data matches |
| 15 | Ignore Players (Nether Star) | Same | five live checks and two reload checks |
| 16 | Redstone Control (comparator) | Same | five live checks and two reload checks |
| 17 | No AI | Same | PC `814d486`: a No AI spawner's villager and goat take knockback (4.0 and 2.7 blocks); a plain NoAI villager and goat stay put |
| 18 | Silent | Same | mobs test |
| 19 | Youthful | Same | mobs test |
| 20 | Burning | Same | mobs test |
| 21 | Initial Health | Same | mobs test |
| 22 | Ignore Light | Engine-blocked | PC `814d486`: a pig spawns in the dark from the spawner that has the modifier. But only the light rule is lifted, for animals standing on their spawn block; Java retries the full spawn rule at every light level. [sunrise#7203](https://github.com/sunrise-org/sunrise/issues/7203), [PR #7861](https://github.com/sunrise-org/sunrise/pull/7861) |
| 23 | Ignore Conditions | Same | PC `814d486`, 11/11 spawn checks: an ocelot is refused on stone and spawns on grass, a spot an armor stand blocks is refused, a pig is refused in water. A modded mob's own obstruction rule is not used yet ([sunrise#8075](https://github.com/sunrise-org/sunrise/issues/8075)); vanilla mobs match. |
| 24 | Echoing (loot and experience rolled again) | Same | extra test |
| 25 | Modifier recipes, with inverses from the off hand | Same | all 32 recipes match the Java data |
| 26 | Stat limits (minimum and maximum per stat) | Same | recipe data matches |
| 27 | The server checks every modifier use | Same | code; a client never decides a stat |
| 28 | Unstable spawner after an explosion, then a burst of mobs and loot | Same | mobs test |
| 29 | Capturing enchantment drops spawn eggs | Same | extra test |
| 30 | Capturing offered by the enchanting table | Same | PC `814d486`: a real table with bookshelves gave Capturing on 12 of 60 swords at the 30-level offer (Sharpness on 19) |
| 31 | Spawned mobs do not despawn for a while (Entity Despawn Delay) | Same | mobs test |
| 32 | A slime's split children keep its stats | Same | extra test |
| 33 | A spawner uses only its own modifiers | Same | PC `814d486`: Ignore Light on a neighbouring spawner does not let the plain spawner spawn in the dark |
| 34 | A spawner set to the Ender Dragon | Engine-blocked | Sunrise spawns nothing. [sunrise#7306](https://github.com/sunrise-org/sunrise/issues/7306) |
| 35 | 15 advancements and the modifier trigger | Same | smoke test |
| 36 | Config: Spawner Silk Level | Same | PC `814d486`, level 1: a plain pickaxe drops no spawner, Silk Touch I does |
| 37 | Config: Spawner Silk Damage | Same | PC `814d486`, 100: the pickaxe took 100 damage |
| 38 | Config: Spawners Drop Empty | Same | PC `814d486`, set to true: a Silk Touch spawner drops without its mob |
| 39 | Config: Entity Despawn Delay | Same | mobs test |
| 40 | Config synced to clients | Untested | waiting for a PC LAN run (host and guest); earlier evidence was from a Linux VM |
| 41 | Datapack modifier recipes, server-side and sent to guests | Untested | waiting for a PC LAN run (host and guest); earlier evidence was from a Linux VM |
| 42 | Translations | Same | the original's language files |
| 43 | JEI: spawner modifier category | Engine-blocked | cannot be built with JEI on `814d486` yet: [sunrise-launcher#729](https://github.com/sunrise-org/sunrise-launcher/issues/729), [sunrise#8081](https://github.com/sunrise-org/sunrise/issues/8081) |
| 44 | JEI: information cards for spawners and spawn eggs | Engine-blocked | as row 43 |
| 45 | Jade: spawner stats (hold Ctrl) | Same | PC `814d486` with Jade 26.3.17-alpha.2: "Hold Ctrl for Stats", then every stat while Ctrl is held (screenshots) |

The port also adds a GuideME guide (press W over a spawner). The Java mod has no guide, so it is not counted.

## Only in v2.0.1

- Ignore Conditions also skips the mob's obstruction check, so an ocelot can spawn on stone or a mob inside another
  entity.
- An unmodified spawner next to a modified one can borrow its Ignore Light or Ignore Conditions.
- No AI: mobs whose AI is a brain (piglins, villagers, axolotls...) do not take knockback.
- JEI's own "How to get" card says spawners can't be collected.
