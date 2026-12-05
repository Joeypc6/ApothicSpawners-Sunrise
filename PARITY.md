# Parity with the Java mod

Audited 2026-12-05 against Apothic Spawners 2.0.1 for Java (26.1.2, Shadows_of_Fire). The published v2.0.1 release
runs on Sunrise Dev `ba1f24e`. The development build runs on Sunrise Dev `814d486`.

Statuses come from the code and from in-game tests: the mod's test scripts on Sunrise main and on `ba1f24e`, and
Linux runs on the `814d486` development build. A fix that exists only in the development build still counts as
Differs here, because the published release does not have it yet.

**Parity: 82% (37 of 45 rows are Same).**

| # | Feature | Status | Evidence or difference |
| --- | --- | --- | --- |
| 1 | Spawner block keeps modifier stats | Same | smoke and mobs tests |
| 2 | Silk Touch picks up a spawner with its mob and stats | Same | Silk Touch tests: mob and modifiers kept through pickup, save, reload and placement |
| 3 | Silk Touch costs the tool extra durability | Same | smoke test, Linux Silk Touch run |
| 4 | Spawner item tooltip lists its stats (hold Shift) | Same | in-game screenshot |
| 5 | Spawner item name coloured by the mob's category | Same | in-game check |
| 6 | Placing a picked-up spawner restores its stats | Same | Linux placement run |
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
| 17 | No AI | Differs | Mobs whose AI is a brain (piglins, villagers, axolotls...) stay where they are. In Java, water and knockback still move them. |
| 18 | Silent | Same | mobs test |
| 19 | Youthful | Same | mobs test |
| 20 | Burning | Same | mobs test |
| 21 | Initial Health | Same | mobs test |
| 22 | Ignore Light | Engine-blocked | Only lifts the light rule for animals standing on their spawn block; Java retries the full spawn rule at every light level. [sunrise#7203](https://github.com/sunrise-org/sunrise/issues/7203), [PR #7861](https://github.com/sunrise-org/sunrise/pull/7861) |
| 23 | Ignore Conditions | Differs | v2.0.1 also skips the mob's obstruction check (an ocelot spawns on stone, a mob inside another entity). The development build keeps the check. That build has no engine query for it, so a modded mob's own obstruction rule is not used. |
| 24 | Echoing (loot and experience rolled again) | Same | extra test |
| 25 | Modifier recipes, with inverses from the off hand | Same | all 32 recipes match the Java data |
| 26 | Stat limits (minimum and maximum per stat) | Same | recipe data matches |
| 27 | The server checks every modifier use | Same | code; a client never decides a stat |
| 28 | Unstable spawner after an explosion, then a burst of mobs and loot | Same | mobs test, three Linux runs |
| 29 | Capturing enchantment drops spawn eggs | Same | extra test, Linux rate run |
| 30 | Capturing offered by the enchanting table | Untested | On Dev `ba1f24e` the tag entry is optional; not checked in game |
| 31 | Spawned mobs do not despawn for a while (Entity Despawn Delay) | Same | mobs test |
| 32 | A slime's split children keep its stats | Same | extra test, Linux run |
| 33 | A spawner uses only its own modifiers | Differs | In v2.0.1, an unmodified spawner next to a modified one can borrow its Ignore Light or Ignore Conditions. Fixed in the development build. |
| 34 | A spawner set to the Ender Dragon | Engine-blocked | Sunrise spawns nothing. [sunrise#6599](https://github.com/sunrise-org/sunrise/issues/6599), [sunrise#7306](https://github.com/sunrise-org/sunrise/issues/7306) |
| 35 | 15 advancements and the modifier trigger | Same | smoke test |
| 36 | Config: Spawner Silk Level | Same | Linux Silk Touch run |
| 37 | Config: Spawner Silk Damage | Same | Linux Silk Touch run |
| 38 | Config: Spawners Drop Empty | Untested | code only |
| 39 | Config: Entity Despawn Delay | Same | mobs test |
| 40 | Config synced to clients | Same | the JEI information card reports the server's setting |
| 41 | Datapack modifier recipes, server-side and sent to guests | Same | two-process Linux run |
| 42 | Translations | Same | the original's language files |
| 43 | JEI: spawner modifier category | Same | all 32 cards shown in game |
| 44 | JEI: information card for spawners | Differs | JEI's own "How to get" card still says spawners can't be collected; the JEI API has no override for it |
| 45 | Jade: spawner stats (hold Ctrl) | Same | Linux Jade run |

The port also adds a GuideME guide (press W over a spawner). The Java mod has no guide, so it is not counted.
