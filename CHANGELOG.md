# Changelog

## 2.0.2-alpha.1

For Sunrise Dev `814d486`.

- A spawner uses only its own modifiers. Before, an unmodified spawner next to a modified one could borrow its Ignore
  Light or Ignore Conditions.
- Ignore Conditions keeps the mob's obstruction check, as in Java: no ocelot on stone, no mob inside another entity
  or in water.
- No AI: brain mobs (villagers, piglins, axolotls, goats...) now take knockback and are pushed by water, as in Java.
- JEI: the Spawner Modification category and the spawner and spawn egg information pages use Sunrise's built-in JEI.
  The information pages show the server's Silk Touch setting and Capturing rate.
- Jade: works with Jade 26.3.17-alpha.2.
- Capturing is offered by the enchanting table (tag entry made required).
- The in-game test scripts are included in `tests/`.
- `PARITY.md`: the audit against the Java mod, with in-game evidence for each row.

## 2.0.1

For Sunrise Dev `ba1f24e`. First release.
