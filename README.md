# Apothic Spawners for Sunrise

<p align="center"><img src="docs/images/icon.png" alt="Apothic Spawners icon" width="128"></p>

![A picked-up spawner's tooltip with its stats (hold Shift)](docs/images/1-tooltip.jpg)
![Jade showing a spawner's stats (hold Ctrl)](docs/images/2-jade.jpg)
![The W guide's Spawners page](docs/images/3-guide.jpg)

Apothic Spawners 2.0.1 (Shadows_of_Fire, MIT) as a native Sunrise mod: Hooks and Parts only, no mixins and no
`[[inject]]`. Its logic was checked against the original 2.0.1 release. The recipes, advancements, loot table, tags, textures and language files are the original mod's.

Pinned to Sunrise Dev 2026-12-02, commit `814d486a73389a36d02a4e5b1e04e43edd13a439` (`sunrise-mod.toml`).
Optional dependencies: GuideME (`^0.1`, the W guide), Sunrise's built-in JEI (`^26.3`, the Spawner Modification
category and the information cards) and Jade (`^26.3.17-alpha.2`, the spawner's stats); the launcher turns on the
Cargo feature named after each one when it is installed.

## Layout

- `sunrise-mod.toml`, `Cargo.toml`, `src/`: the mod.
  - `lib.rs`: the hooks, the spawner block's and item's Parts, the shared state, the Jade stats channel.
  - `stats.rs`: the spawner's stats. The six vanilla ones are the vanilla spawner's own fields; the ten of Apothic's
    own, `modified`, the instability countdown and the captured spawn data are an attachment on its block entity
    (`apothic_spawners:spawner`), saved with it.
  - `modifiers.rs`: the modifier recipes (recipe type `apothic_spawners:spawner_modifier`, read from the game's
    recipe table, so data packs can change them), applying one, `ModifierTrigger`, the stat lines.
  - `spawner.rs`: activation (Ignore Players, Redstone Control), instability, the spawn checks, spawn eggs, Silk Touch.
  - `mobs.rs`: what a spawned mob takes, its movable and Echoing marks (attachments on the mob), the despawn delay,
    Echoing, Capturing, no teleporting for movable mobs.
  - `items.rs`: the spawner item's data (`minecraft:block_entity_data`, as the Java item) and tooltips.
  - `jei.rs`: JEI's Spawner Modification category and the information cards (built-in JEI's `JeiPlugin`).
    `info.rs`: the server's Silk Touch setting and Capturing rate, sent to each client for those cards. `jade.rs`: Jade's spawner line
    (`jade::register_client`). `config.rs`: `config/apotheosis/apothic_spawners.cfg` (`ASConfig`).
  - `commands_menu.rs`: `/apothic_spawners`, the commands menu GuideME draws (`assets/apothic_spawners/commands`).
- `assets/`, `data/`: extracted from the original jar, with the W guide's pages in
  `assets/apothic_spawners/ae2guide` (read by GuideME; no guide code here).
- `tests/`: the in-game test scripts (`sunrise-ctl`, on a game started with Agent Control). `PARITY.md`: the
  audit against the Java mod, with the evidence for each row.

## Build and run

`cargo sunrise-mod check` and `cargo sunrise-mod build` give `target/sunrise-mod/apothic_spawners.smod`. It is
pinned to Sunrise Dev `814d486`; install it with GuideME and Jade (both optional) from the Sunrise launcher. JEI is
built into that Dev release.

## How it maps onto the Sunrise API

| Java | Sunrise API |
|---|---|
| `ApothSpawnerBlock.useItemOn` (modifiers) | `BlockPart::use_item_on` on `minecraft:spawner`; hands through `LivingRef::hand_item`/`set_hand_item` |
| `ModifierTrigger` | `PlayerRef::trigger_criterion("apothic_spawners:spawner_modifier", test)`; the advancements keep the Java criterion |
| `ApothSpawnerTile` stats | `AttachmentType` on the block entity; the vanilla fields through `BlockEntityRef::data`/`merge_data` |
| `isActivated` | the vanilla `RequiredPlayerRange`: -1 for Ignore Players, 0 without a redstone signal or while unstable (level tick, attachment query) |
| `checkSpawnRules` / `checkSpawnPositionSpawner` | `mob_spawn_placement_check` / `mob_spawn_position_check` with `Spawner::Block` |
| the spawn loop's per-mob stats | `finalize_spawn` tags the mob with its spawner; `entity_join_level` applies the stats through `MobRef`/`LivingRef`/`EntityRef` (passengers too) |
| `onBlockExploded`, `detonateUnstable` | `explosion_detonate` (spares the spawner), level tick countdown, `LevelRef::explode`, `spawn_mob`, `roll_loot`, `spawn_item_with_motion`, `send_particles` |
| `getDrops`, `playerDestroy` | `break_block` + `loot_drops`; `LivingRef::hurt_and_break` for the silk wear |
| `setPlacedBy` | `ItemPart::use_on` + `entity_place`, the data merged at the level tick |
| `ASEvents.handleCapturing`, `handleEchoing`, `handleEchoingXp` | `living_drops` (`ItemResource::has_enchantment_effect`, `LevelRef::roll_loot`), `living_experience_drop` |
| `onDespawn` | `mob_despawn` |
| `dumbMobsCantTeleport` | `ender_entity_teleport` (cancel) |
| `split` | `mob_split` + `entity_join_level` |
| `handleUseItem`, `handleTooltips`, the item's name and stats | `right_click_block`, `item_tooltip` |
| JEI's Spawner Modification category and `addIngredientInfo` | built-in JEI's `JeiPlugin` (`RegisterJeiPluginsEvent`), `RecipeCategory` and `add_recipe_with_id`: one card per modifier on the Java texture, and the information pages |
| Jade's `SpawnerHwylaPlugin` | `jade::register_client` (Ctrl read on the client) + the mod's `apothic_spawners:stats` channel (`net_send_to_server` / `net_from_client`, answered within 8 blocks) |
| The W guide | GuideME pages (`assets/apothic_spawners/ae2guide`) |

## What the Sunrise API can't do yet (workarounds kept)

- **Movable no-AI mobs** (`tickDumbMobs`: `travel` with No AI lifted for the call). The mob's AI step is paused
  (`MobRef::set_ai_paused`) while its physics runs, so it neither thinks, looks nor paths, and still falls, swims, is
  pushed and takes knockback, as in Java. This works for brain mobs (piglins, villagers, axolotls, goats...) and goal
  mobs alike. Movable endermen and shulkers can't teleport (`ender_entity_teleport`), and a split slime's children are
  made movable the same way.
- **Ignore Light alone.** Java retries the spawn predicate at every light level through a lying level. Sunrise's
  `mob_spawn_placement_check` only gets the predicate's answer at the real light, so a failed answer is turned only
  where light alone can have failed it: a monster's spawner rules never ask for light, and an animal passes on
  `#animals_spawnable_on`; other kinds with a light rule in their predicate keep vanilla's answer.
  `mob_spawn_position_check` answers obstruction and rules together, so for Ignore Conditions the mod runs Java's
  `checkSpawnObstruction` itself: no liquid in the mob's box and no other entity that blocks building there, with
  vanilla's exceptions (water mobs, the ravager, the ocelot's grass or leaves). A modded mob's own obstruction rule
  is not used yet ([sunrise#8075](https://github.com/sunrise-org/sunrise/issues/8075)).
- **Activation** is the vanilla range field (above), since the spawner's own tick can't be hooked; the player's range
  is kept in the attachment and shown and dropped as Java's. (A base with `spawner_active`, built with `--cfg sunrise_next`,
  answers `isNearPlayer` itself and keeps the real range in the field.)
- **The spawned mob's stats** reach the mob after it joins the level (a tag set at `finalize_spawn`), since the
  unspawned mob's editor has no no-AI, silent, baby, health or fire setters. (Spawners whose spawn data carries its
  own entity data post `finalize_spawn` too, so their mobs get the stats as Java's.)
- **Mob categories** (the item name's colour, the peaceful rule of the despawn delay): the API has a category only
  for a live entity, so the vanilla kinds are listed. (`--cfg sunrise_next` reads the type's own category.)
- **Spawn hooks run inside the spawner's tick**, when its block entity and attachment are out of the level: the
  stats are read from a copy kept per dimension and position (refreshed from an attachment query each level tick).
- **The item's tooltip.** Sunrise's client never receives `minecraft:block_entity_data` on a stack, so the spawner
  item also carries a copy of its data in `custom_data` (`apothic_spawners:spawner_data`) for the tooltip; placing
  reads the real `block_entity_data` on the server.
- **JEI cards.** Built-in JEI's information category draws one line without wrapping, so the spawner's and spawn
  eggs' information pages are a category of the mod's own with wrapped text, as Java's `addIngredientInfo` pages
  show. They rebuild when the server's values change.
- **Jade** server text: the stats travel as numbers on the mod's own channel and are worded on the client, so they
  follow the player's language (Jade's `Request.details` is Shift, while the Java line wants Ctrl).
- **Config file.** The Java `.cfg` format, keys and path (`config/apotheosis/apothic_spawners.cfg`), read once at the
  first use. No config screen, as in Java.

