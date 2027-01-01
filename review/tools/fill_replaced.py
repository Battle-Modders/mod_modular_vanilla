"""Fills the result columns of leads/replaced.tsv for the slices of batch 1 (A1, A2, A4). The rows of A3 and A5 stay empty.

Run: python -I -X utf8 fill_replaced.py
"""
import os

REVIEW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(REVIEW, 'leads', 'replaced.tsv')
NEEDS, WRAP = 'needs replacing: ', 'could be a wrapper: '
CLOCK = WRAP + 'swap TimeUnit.Real for TimeUnit.Virtual while __original runs (see "TimeUnit" in status.md)'

ROWS = {
    'scripts/entity/tactical/actor :: onDamageReceived': ('same rolls, order and rounding; getters and extracted functions on purpose', NEEDS + 'the extracted parts are in the middle'),
    'scripts/entity/tactical/actor :: onMovementFinish': ('changed on purpose: new morale check type MV_Surround', NEEDS + 'the morale part is in the middle'),
    'scripts/entity/tactical/actor :: setMoraleState': ('changed on purpose: forbidden states, effects removed by their own event', NEEDS + 'vanilla removes the effects by ID'),
    'scripts/entity/tactical/actor :: checkMorale': ('A2-4, A2-6', NEEDS + 'threat, support and callbacks are in the middle'),
    'scripts/entity/tactical/enemies/lindwurm_tail :: getSkills': ('A2-1, A2-5', WRAP + "return the body's skills while the flag is set, else __original()"),
    'scripts/entity/tactical/enemies/lindwurm_tail :: onDamageReceived': ('A2-3, A2-5', NEEDS + 'redirects to the shared version'),
    'scripts/entity/tactical/player :: setMoraleState': ('A2-6', NEEDS + "vanilla's hard-coded guards would block mods that lift a ban"),
    'scripts/skills/injury/dislocated_shoulder_injury :: onUpdate': ('changed on purpose: moves the clamp of the action points', WRAP + 'save the action points, call __original, restore them'),
    'scripts/skills/skill :: getFatigueCost': ('changed on purpose: rounds before ceil', NEEDS + "the value inside the ceil can't be reached"),
    'scripts/skills/skill :: getHitchance': ('changed on purpose: redirects to MV_getHitchance', NEEDS + 'redirect'),
    'scripts/skills/skill :: attackEntity': ('A1-1, A1-4, A1-5, A1-6, A1-9', NEEDS + 'split in the middle'),
    'scripts/skills/skill :: onScheduledTargetHit': ('A1-8', NEEDS + 'the damage calculation is in the middle'),
    'scripts/skills/actives/footwork :: onAfterUpdate': ('A4-1', NEEDS + 'vanilla assigns absolute values'),
    'scripts/skills/actives/rotation :: onAfterUpdate': ('A4-1', NEEDS + 'vanilla assigns absolute values'),
    'scripts/skills/actives/cascade_skill :: onUse': ('changed on purpose: checks for user and container', NEEDS + "the checks are missing inside vanilla's closures"),
    'scripts/skills/actives/hail_skill :: onUse': ('changed on purpose: checks for user and container', NEEDS + "the checks are missing inside vanilla's closures"),
    'scripts/skills/actives/voice_of_davkul_skill :: onUse': ('A4-4', 'not needed: vanilla has the fix'),
}
for name in ('throw_acid_flask', 'throw_daze_bomb_skill', 'throw_fire_bomb_skill', 'throw_holy_water', 'throw_smoke_bomb_skill'):
    ROWS['scripts/skills/actives/%s :: onUse' % name] = ('A4-3; clock and delay changed on purpose', NEEDS + "the delay comes from the projectile's return value, which vanilla drops")
for name in ('corpse_explosion_skill :: onUse', 'fire_mortar_skill :: onUse', 'fire_mortar_skill :: updateImpact', 'geomancy_once_skill :: updateTiles',
             'lightning_storm_skill :: updateImpact', 'lightning_storm_skill :: onImpact'):
    ROWS['scripts/skills/actives/' + name] = ('changed on purpose: only the clock', CLOCK)

raw = open(PATH, encoding='utf-8', newline='').read()
nl = '\r\n' if '\r\n' in raw else '\n'
lines = raw.split(nl)
out, used, empty = [lines[0]], set(), []
for line in lines[1:]:
    if not line:
        out.append(line)
        continue
    cols = (line.split('\t') + ['', '', ''])[:5]
    name = cols[0]
    if name in ROWS:
        cols[3], cols[4] = ROWS[name]
        used.add(name)
    elif name.startswith('scripts/skills/actives/') and name.endswith(':: onAfterUpdate'):
        cols[3], cols[4] = 'same costs as vanilla', NEEDS + 'vanilla assigns absolute values'
    elif not cols[3]:
        empty.append(name)
    out.append('\t'.join(cols))
open(PATH, 'w', encoding='utf-8', newline='').write(nl.join(out))
print('unknown names:', sorted(set(ROWS) - used))
print('still empty (%d):' % len(empty))
print('\n'.join('  ' + e for e in empty))
