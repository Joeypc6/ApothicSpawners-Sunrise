"""Writes Apothic Spawners' assets/ and data/ for the fork build (apothicspawners-fork/), from the NeoForge jar, with
the W guide's pages in assets/apothic_spawners/ae2guide (GuideME, ../guide-fork, reads them).

What differs from the upstream content mod (apothicspawners-horizon/tools/make_content.py):

- the advancements keep the Java mod's own criterion `apothic_spawners:spawner_modifier`: the fork fires mod
  triggers (`PlayerRef::trigger_criterion`) and tests their conditions in the mod, as ModifierTrigger does, so no
  `minecraft:impossible` stand-in and no `hz/modifier_advancements.json` copy;
- Capturing's advancement: the jar's item sub-predicate `apothic_spawners:spawn_egg` ("any SpawnEggItem") becomes
  the list of the game's spawn eggs, read from the fork's prepared registries (the fork has no mod item
  sub-predicates; an unread one would match every item);
- `neoforge:conditions` dropped; no `horizon-mod.toml` inside (the mod's own manifest is the only one).

Usage: python make_fork_content.py [jar]
"""

import glob
import json
import os
import shutil
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ID = "apothic_spawners"
JAR = os.path.join(ROOT, "..", "ApothicSpawners-26.1.2-2.0.1.jar")
REGISTRIES = "Z:/AE2Converter-build/fork-home/versions/nightly-2026-11-11-514ecf9/.local/horizon-client/26.3/registries.json"


def spawn_eggs():
    for path in [REGISTRIES] + sorted(glob.glob("Z:/AE2Converter-build/fork-home/versions/*/.local/horizon-client/26.3/registries.json")):
        try:
            items = json.load(open(path, encoding="utf-8"))["minecraft:item"]["entries"]
        except (OSError, ValueError, KeyError):
            continue
        return sorted(k for k in items if k.endswith("_spawn_egg"))
    return []


# The W guide, read by GuideME (../guide-fork) from assets/<ns>/ae2guide: pages with front matter, a scene, and
# guide.json. The modifiers themselves are JEI's Spawner Modification category (src/jei.rs).
PAGES = {
    "index.md": """---
navigation:
  title: Apothic Spawners
  icon: minecraft:spawner
item_ids:
- minecraft:spawner
---

# Spawners

Hold an item and right-click a spawner to change it. Each **spawner modifier** names the item for the main hand, and
some an item for the off hand too (the inverses take quartz there, and keep it). The main hand's item is used up;
creative players keep theirs. A modifier only works when it changes something. Press U over a spawner in JEI for
every modifier (**Spawner Modification**), and see [Spawner Stats](stats.md) for what each stat does.

<GameScene zoom="3" interactive={true}>
  <ImportStructure src="scenes/spawner.snbt" />
</GameScene>

A spawner can be picked up with **Silk Touch** (level 1 by default). It keeps its mob and every stat, and its
tooltip shows them while Shift is held. Picking one up costs the tool 100 durability.

A spawner caught in an explosion becomes **unstable**: three seconds later it bursts with an explosion of its own,
twelve of its mob and a pile of iron chains.

**Capturing** (up to level III, on weapons) gives a mob a 0.5% chance a level to drop its spawn egg. Bosses and a
few others can't be captured, and their spawn eggs can't be used on spawners.

Mobs from a spawner don't despawn for their first 30 seconds.
""",
    "stats.md": """---
navigation:
  title: Spawner Stats
  parent: index.md
  icon: minecraft:sugar
---

# Spawner Stats

**Min Delay** and **Max Delay**: the ticks between spawns are picked between the two (the min when the max is not
above it). **Spawn Count**: mobs tried per spawn. **Max Entities**: the spawner waits while this many of its mob are
near. **Activation Range**: how close a player must be. **Spawn Range**: how far out mobs appear.

**Initial Health**: spawned mobs start with this share of their health. **Ignores Players**: works with no player
near. **Ignores Conditions**: mobs spawn whatever their spawn rules say (light, ground, biome). **Ignores Light**:
light doesn't matter, the other rules still do. **Redstone Control**: works only while powered by redstone.

**No AI**: spawned mobs don't move or think. **Silent**: they make no sound. **Youthful**: they are babies.
**Burning**: they are on fire, unless they can't burn. **Echoing**: each level drops the mob's loot and experience
once more when it dies.
""",
}


def main(jar):
    source = zipfile.ZipFile(jar)
    files = {}
    eggs = spawn_eggs()
    for name in source.namelist():
        if name.endswith("/") or not name.startswith(("assets/", "data/")):
            continue
        data = source.read(name)
        if name.endswith(".json") and name.startswith("data/"):
            doc = json.loads(data.decode("utf-8-sig"))
            if isinstance(doc, dict):
                doc.pop("neoforge:conditions", None)
                for key, c in doc.get("criteria", {}).items():
                    if c.get("trigger") != "minecraft:inventory_changed":
                        continue
                    for pred in c.get("conditions", {}).get("items", []):
                        subs = pred.get("predicates", {}) if isinstance(pred, dict) else {}
                        if "apothic_spawners:spawn_egg" in subs:
                            del subs["apothic_spawners:spawn_egg"]
                            if not subs:
                                pred.pop("predicates", None)
                            pred["items"] = eggs
            data = json.dumps(doc, indent=2).encode()
        # A translation file without its extension in the jar (ko_kr): kept under its proper name.
        if name.startswith("assets/") and "/lang/" in name and not name.endswith(".json"):
            name += ".json"
        files[name] = data
    # The guide (GuideME): its pages, a scene of two spawners (one on redstone), its title.
    for name, text in PAGES.items():
        files[f"assets/{ID}/ae2guide/{name}"] = text.encode()
    files[f"assets/{ID}/ae2guide/scenes/spawner.json"] = json.dumps({"blocks": [
        [0, 0, 0, "minecraft:spawner"], [0, -1, 0, "minecraft:redstone_block"], [2, 0, 0, "minecraft:spawner"],
        [2, 1, 0, "minecraft:lever", {"face": "floor", "facing": "north"}]]}).encode()
    files[f"assets/{ID}/ae2guide/guide.json"] = json.dumps({"title": f"{ID}.guide.title", "start": "index.md"}).encode()
    lang = json.loads(files[f"assets/{ID}/lang/en_us.json"].decode("utf-8-sig"))
    lang[f"{ID}.guide.title"] = "Apothic Spawners"
    files[f"assets/{ID}/lang/en_us.json"] = json.dumps(lang, indent=2, ensure_ascii=False).encode()
    for tree in ("assets", "data"):
        shutil.rmtree(os.path.join(ROOT, tree), ignore_errors=True)
    for name, data in files.items():
        path = os.path.join(ROOT, *name.split("/"))
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)
    print(len(files), "files written under", ROOT, "-", len(eggs), "spawn eggs")


def commands_menu():
    """The `/apothic_spawners` commands menu's pages (`../../tools/commands-menu/apothic_spawners.json`), written into assets/ after the wipe."""
    import importlib.util
    path = os.path.join(ROOT, "..", "tools", "commands-menu", "pages.py")
    spec = importlib.util.spec_from_file_location("commands_menu_pages", path)
    pages = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pages)
    pages.install(ROOT, "apothic_spawners")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else JAR)
    commands_menu()
