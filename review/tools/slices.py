"""Assigns every tracked .nut/.js/.css file of the frozen MV to one slice, checks the coverage, writes file lists and prompts.

Run from the review folder: python -I -X utf8 tools/slices.py   (overwrites slices/*). Exit 1 if a file has no owner.
"""
import re
import subprocess
import sys
from pathlib import Path

REVIEW = Path(__file__).resolve().parent.parent
MOD = REVIEW / 'src' / 'mod_modular_vanilla'
H = 'mod_modular_vanilla/hooks/'
files = [f for f in subprocess.run(['git', '-C', str(MOD), 'ls-files', '-z'], capture_output=True, text=True, encoding='utf-8',
                                   check=True).stdout.split('\0') if re.search(r'\.(nut|js|css)$', f)]
owner = {}


def take(name, *prefixes):
    for f in files:
        if f not in owner and f.startswith(prefixes):
            owner[f] = name


take('EXCLUDED', 'tests/')
take('A4', H + 'skills/actives/')
take('A1', H + 'skills/skill.nut', H + 'config/tactical.nut', H + 'ai/')
take('A3', H + 'skills/skill_container.nut', H + 'ui/screens/tactical/', H + 'states/tactical_state.nut')
take('A2', H + 'entity/tactical/actor.nut', H + 'entity/tactical/enemies/lindwurm_tail.nut', H + 'config/character.nut',
     H + 'config/character_injuries.nut', H + 'skills/', H + 'scenarios/world/anatomists_scenario.nut')
take('A5', H, 'mod_modular_vanilla/', 'scripts/', 'ui/')

EXTRA = {
    'A1': ('Attack', '''- You are also responsible for the attack info in `mod_modular_vanilla/hooks/states/tactical_state.nut` (`__MV_CurrentAttackInfos`, `MV_getCurrentAttackInfo`): how `attackEntity` fills it, how long it lives, delayed and nested attacks.
- The parts of `skill.nut` that belong to the affordability preview (the tree hook on `onRemoved`, `getCostString`, `onCostsPreview`) are another slice's job.
- Compare the whole path of one attack with vanilla, melee and ranged: `attackEntity`, the `MV_` functions it calls, `divertAttack`, `onShieldHit`, `onScheduledTargetHit`. Read `actor.nut` for what happens to the hit afterwards.
- `getExpectedDamage` in vanilla and MSU still has its own damage calculation: check that MV's damage functions and it don't contradict each other in a way that matters.'''),
    'A2': ('Damage, injuries, morale, movement', '''- You are also responsible for `setMoraleState` in `mod_modular_vanilla/hooks/entity/tactical/player.nut` and for the hit info in `mod_modular_vanilla/hooks/states/tactical_state.nut` (`__MV_CurrentHitInfos`, `MV_getCurrentHitInfo`).
- The parts of `actor.nut` between "part of affordability preview system START" and "END" are another slice's job.
- `actor.onDamageReceived` serves the Lindwurm's tail too. Compare it with both vanilla versions, `actor.nut` and `lindwurm_tail.nut`, and with other vanilla classes that override it or call the parent's version.
- Check who sets `m.MoraleState` or calls `setMoraleState` in vanilla, and what of the old side effects is now in skills, for each of them.'''),
    'A3': ('Affordability preview and turn bar', '''- You are also responsible for the affordability preview in other files: in `mod_modular_vanilla/hooks/entity/tactical/actor.nut` the tree hook at the top, the part between "part of affordability preview system START" and "END", and `updateVisibility` at the end; in `mod_modular_vanilla/hooks/skills/skill.nut` the tree hook on `onRemoved`, `onCostsPreview` and `getCostString`.
- `__MV_CurrentAttackInfos` and `__MV_CurrentHitInfos` in `tactical_state.nut` are checked by other slices.
- Trace the preview from the click to the reset: vanilla `tactical_state` and `turn_sequence_bar`, MSU's own preview (Squirrel, and `ui/mods/msu` if it touches it), MV, and vanilla's JS (`ui/screens/tactical/modules/tactical_screen_turnsequencebar/turnsequencebar_module.js`). Both settings of MSU's `ExpandedSkillTooltips`.
- What can an `update()` in a preview state change for good? Skills' `onUpdate` and `onAfterUpdate` run in it. Vanilla has skills that change more than `_properties` there.
- Vanilla fixes for the turn order: check every way an entity enters the first slot, waits, dies in its turn, or is pushed back.'''),
    'A4': ('Actives', '''- 81 of your functions are mechanical conversions. Check them in `leads/cost_conversion.md`, which has both bodies in full; you don't have to open their files. Read the whole table: value, condition, and which fields are written. Vanilla sets a field absolutely, MV changes it step by step, which relies on MSU's `softReset`. Fields that MSU doesn't reset need a closer look.
- 23 files hook more than that. Open these and their vanilla classes: aimed_shot, assault_skill, cascade_skill, charm_skill, cleave, corpse_explosion_skill, fire_mortar_skill, gash_skill, geomancy_once_skill, hail_skill, lightning_storm_skill, quick_shot, shoot_bolt, shoot_stake, slash_lightning, split_shield, throw_acid_flask, throw_daze_bomb_skill, throw_fire_bomb_skill, throw_holy_water, throw_smoke_bomb_skill, voice_of_davkul_skill, whip_skill.
- Also check what the conversion leaves out: skills whose costs depend on the item, skills that inherit a converted `onAfterUpdate`, vanilla skills other than actives, and `leads/cost_conversion.md`, "Not converted".
- `Time.scheduleEvent` with `TimeUnit.Virtual` instead of `Real`: does each function that MV changed still work, also when the battle ends in between? Within these functions, did MV miss a call?'''),
    'A5': ('Items, world, framework', '''- `setMoraleState` in `player.nut` is checked by another slice.
- Base items for named items (`item.nut` and the `named_*` files): go through `create`, `setValuesBeforeRandomize`, `randomizeValues` and `onEquip` for a weapon, an armor, a helmet and a shield, with and without `BaseItemScript`, also when loading a save. See how Reforged and Hardened use it.
- The preload file, `mod_conflicts.nut` and `hooks_helper.nut`: is every bucket that is declared also run?
- World hooks: a new campaign, a loaded save, a scenario from the main menu.'''),
}
LEADS = {
    'A2': ['The linter: `lindwurm_tail.nut:15`, the wrapper of `MV_onInjuryReceived` never calls `__original`.'],
    'A4': ['The linter and `hook_map.txt`: `geomancy_once_skill.nut:5` takes `__original` and never calls it.',
           '`cost_conversion.md`, `rupture`: MV writes `ActionPointCost`, vanilla doesn\'t.',
           '`cost_conversion.md`, `split_shield`: vanilla writes `ActionPointCost` and reads the mainhand slot, MV doesn\'t there.',
           '`cost_conversion.md`, "Not converted": `gore_skill` sets `MaxRange` in `onUpdate`.'],
    'A5': ['`hook_map.txt`: MSU replaces `item.clearSkills` later than MV (`mod_msu/msu/hooks/items/item.nut:79`), so MV\'s version would never run.'],
}
REV = 'D:/Modding/BattleBrothers/reviews/mod_modular_vanilla'

print('%-9s %6s %6s' % ('slice', 'files', 'lines'))
for s in ('A1', 'A2', 'A3', 'A4', 'A5', 'EXCLUDED'):
    own = [f for f in files if owner.get(f) == s]
    n = sum((MOD / f).read_text(encoding='utf-8', errors='replace').count('\n') + 1 for f in own)
    print('%-9s %6d %6d' % (s, len(own), n))
    if s == 'EXCLUDED':
        continue
    (REVIEW / 'slices' / f'{s}.files.txt').write_text('\n'.join(own) + '\n', encoding='utf-8')
    title, extra = EXTRA[s]
    listed = (f'All {len(own)} files in `{H}skills/actives/`.' if s == 'A4' else '\n'.join(f'- `{f}`' for f in own))
    leads = '\n'.join('- ' + x for x in LEADS.get(s, ['none beyond the files in `leads/`']))
    (REVIEW / 'slices' / f'{s}.prompt.md').write_text(f'''Review slice {s} of Modular Vanilla: {title}.

Read `{REV}/brief.md` first and follow it. The mod's root (`<mod>`) is `{REV}/src/mod_modular_vanilla`.

## Files you own

{listed}

## Notes for this slice

{extra}

## Leads

Check each one and answer it in your report.

{leads}

Use `{s}` as the prefix of your finding IDs. Hand back the complete report in the format of the brief.
''', encoding='utf-8')

missing = [f for f in files if f not in owner]
print('without an owner:', missing or 'none', '| tracked:', len(files))
sys.exit(1 if missing else 0)
