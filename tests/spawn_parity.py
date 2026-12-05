"""Spawn parity: a spawner's modifiers never leak to a neighbour; Ignore Conditions keeps the obstruction check."""
# Linux: start a client with --control-socket tests/ctl.sock (see ../spawn-parity-qa/launch.sh on the VM), then python3 tests/spawn_parity.py.
import time
from control import call

SPAWNER = '90 181 -26'
NEIGHBOR = '94 181 -26'
FLOOR = '102 181 -26'
POS = '102.5d,182.0d,-25.5d'
SEL = 'x=102.5,y=182,z=-25.5,distance=..8'
results = []


def run(line, strict=True):
    reply = call(line, strict)
    print(line, str(reply)[:240], flush=True)
    return reply


def command(line, strict=True):
    return run('command ' + line, strict)


def check(ok, name):
    results.append((ok, name))
    print(('PASS ' if ok else 'FAIL ') + name, flush=True)


def setup_spawner(mob, custom=False):
    rules = ',custom_spawn_rules:{}' if custom else ''
    data = '{entity:{id:"minecraft:%s",Pos:[%s]}%s}' % (mob, POS, rules)
    command(f'data merge block {SPAWNER} {{SpawnData:{data},SpawnPotentials:[],Delay:30000s,MinSpawnDelay:30000s,'
            'MaxSpawnDelay:30001s,SpawnCount:1s,MaxNearbyEntities:10s,RequiredPlayerRange:16s,SpawnRange:14s}')


def count(mob):
    return call(f'command execute if entity @e[type=minecraft:{mob},{SEL}]', False).get('result') or 0


def clear(mob):
    # A refused round leaves the delay at 0 and the spawner retries every tick: park it before killing.
    command(f'data merge block {SPAWNER} {{Delay:30000s}}', False)
    command(f'kill @e[type=minecraft:{mob},{SEL}]', False)
    run('wait 22')


def attempts(mob, tries=5):
    for _ in range(tries):
        command(f'data merge block {SPAWNER} {{Delay:1s}}', False)
        run('wait 12')
        if count(mob):
            return True
    return False


def modifier(item, pos, player):
    command(f'tp @s {player}')
    command(f'item replace entity @s weapon.mainhand with minecraft:{item}')
    run('wait 8')
    run(f'interact {pos}')
    run('wait 10')


def fresh_spawner():
    command(f'setblock {SPAWNER} minecraft:air', False)
    run('wait 4')
    command(f'setblock {SPAWNER} minecraft:spawner')
    run('wait 4')


for _ in range(300):
    try:
        if call('command time query gametime', False).get('success'):
            break
    except OSError:
        pass
    time.sleep(1)
else:
    raise RuntimeError('World did not start')

try:
    command('tp @s 90.5 181 -29.5')
    run('wait 50')
    command('gamerule advance_time false')
    command('difficulty easy')
    command('fill 88 180 -38 112 180 -14 minecraft:stone')
    command('fill 95 181 -34 110 186 -18 minecraft:stone hollow')
    command(f'setblock {FLOOR} minecraft:grass_block')
    command('tp @s 90.5 181 -29.5')
    command('time set midnight')

    # Bug 2: Ignore Light must come from the spawner that is spawning, never a neighbour.
    fresh_spawner()
    setup_spawner('pig')
    check(not attempts('pig'), 'plain spawner refuses a pig over dark grass')
    command(f'setblock {NEIGHBOR} minecraft:spawner')
    command(f'data merge block {NEIGHBOR} {{Delay:30000s,SpawnRange:14s}}')
    modifier('soul_lantern', NEIGHBOR, '93.5 181 -29.5')
    check(not attempts('pig'), 'Ignore Light on the neighbour does not reach the plain spawner')
    command(f'setblock {NEIGHBOR} minecraft:air')
    clear('pig')
    modifier('soul_lantern', SPAWNER, '90.5 181 -29.5')
    check(attempts('pig'), 'Ignore Light on the spawner itself spawns a pig over dark grass')
    clear('pig')

    # Bug 1: Ignore Conditions skips the spawn rules, not the mob's own obstruction check.
    command('time set noon')
    fresh_spawner()
    command('tp @s 90.5 181 -29.5')
    command(f'setblock {FLOOR} minecraft:stone')
    setup_spawner('ocelot', True)
    check(not attempts('ocelot'), 'plain ocelot spawner (custom rules) refuses stone')
    command(f'setblock {FLOOR} minecraft:grass_block')
    check(attempts('ocelot'), 'plain ocelot spawner (custom rules) accepts grass')
    clear('ocelot')
    modifier('conduit', SPAWNER, '90.5 181 -29.5')
    command(f'setblock {FLOOR} minecraft:stone')
    check(not attempts('ocelot'), 'Ignore Conditions still refuses an ocelot on stone (Ocelot.checkSpawnObstruction)')
    command(f'setblock {FLOOR} minecraft:grass_block')
    check(attempts('ocelot'), 'Ignore Conditions spawns an ocelot on grass')
    clear('ocelot')
    command(f'summon minecraft:armor_stand 102.5 182 -25.5 {{NoGravity:1b,Tags:["blocker"]}}')
    check(not attempts('ocelot'), 'Ignore Conditions refuses a spot an armor stand blocks (isUnobstructed)')
    command('kill @e[tag=blocker]')
    run('wait 4')
    check(attempts('ocelot'), 'the same spot spawns once the armor stand is gone')
    clear('ocelot')
    command(f'setblock {FLOOR} minecraft:stone')
    command(f'setblock 102 182 -26 minecraft:water')
    setup_spawner('zombie', True)
    check(not attempts('zombie'), 'Ignore Conditions refuses a zombie standing in water (containsAnyLiquid)')
    command(f'setblock 102 182 -26 minecraft:air')
    check(attempts('zombie'), 'Ignore Conditions spawns a zombie on dry stone')
    clear('zombie')
finally:
    run('quit', False)

failed = [n for ok, n in results if not ok]
print(f'RESULT {len(results) - len(failed)}/{len(results)} passed', flush=True)
raise SystemExit(1 if failed else 0)
