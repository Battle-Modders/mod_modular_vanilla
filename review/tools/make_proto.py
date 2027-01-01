"""Builds the prototype for "one wrapper and a table instead of 80 replaced onAfterUpdate functions" (game block 3).

Copies src/mod_modular_vanilla to tests/proto/mod_modular_vanilla (throwaway, same zip name), removes the replaced
onAfterUpdate of every converted active except smite_skill, and adds the table and the wrapper as one file.
Run: python -I -X utf8 tools/make_proto.py
"""
import os
import re
import shutil

REVIEW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(REVIEW, 'src', 'mod_modular_vanilla')
DST = os.path.join(REVIEW, 'tests', 'proto', 'mod_modular_vanilla')
shutil.rmtree(os.path.dirname(DST), ignore_errors=True)
shutil.copytree(SRC, DST, ignore=shutil.ignore_patterns('.git', '.github', 'hash.json', 'tests'))

actives = os.path.join(DST, 'mod_modular_vanilla', 'hooks', 'skills', 'actives')
block = re.compile(r'\tq\.onAfterUpdate = @\(\) \{ function onAfterUpdate\( _properties \)\r?\n.*?\r?\n\t\}\}\.onAfterUpdate;\r?\n', re.S)
rows = []
for name in sorted(os.listdir(actives)):
    path = os.path.join(actives, name)
    text = open(path, encoding='utf-8', newline='').read()
    m = block.search(text)
    if not m or name == 'smite_skill.nut':
        print('kept: ' + name)
        continue
    body = m.group(0)
    row = {'Property': sorted(set(re.findall(r'_properties\.(Is\w+)', body)))}
    if 'ActionPointCost - 3' in body:
        row['ActionPointCost'] = -3
    elif 'ActionPointCost -= 1' in body and name != 'rupture.nut':
        row['ActionPointCost'] = -1
    if 'MaxRange += 1' in body:
        row['MaxRange'] = 1
    if 'DirectDamageMult += 0.2' in body:
        row['DirectDamageMult'] = 0.2
    rows.append((name[:-4], row))
    open(path, 'w', encoding='utf-8', newline='').write(text[:m.start()] + text[m.end():])

special = {
    'decapitate': '@(_s) _s.m.ApplySwordMastery ? "IsSpecializedInSwords" : "IsSpecializedInCleavers"',
    'exesword_decapitate': '@(_s) _s.m.ApplySwordMastery ? "IsSpecializedInSwords" : "IsSpecializedInCleavers"',
    'split_shield': '@(_s) _s.isAxeMasteryApplied() ? "IsSpecializedInAxes" : null',
}
out = ['::ModularVanilla.Masteries <- {']
for name, row in rows:
    if name in ('strike_skill', 'footwork', 'rotation', 'shieldwall'):
        continue
    parts = []
    if name in special:
        parts.append('getProperty = ' + special[name])
    else:
        assert len(row['Property']) == 1, (name, row)
        parts.append('Property = "%s"' % row['Property'][0])
    for k in ('ActionPointCost', 'MaxRange', 'DirectDamageMult'):
        if k in row:
            parts.append('%s = %s' % (k, row[k]))
    out.append('\t%s = { %s },' % (name, ', '.join(parts)))
out.append('''\tshieldwall = { isActive = @(_s, _p) _p.IsProficientWithShieldWall || _p.IsProficientWithShieldSkills },
\tfootwork = { Property = "IsFleetfooted", FatigueCostMult = 0.5 },
\trotation = { Property = "IsFleetfooted", FatigueCostMult = 0.5 },
};

::ModularVanilla.MH.hook("scripts/skills/skill", function(q) {
\tq.MV_getMastery <- { function MV_getMastery() { return null; } }.MV_getMastery;
\t// The one place that says what a mastery does
\tq.MV_applyMastery <- { function MV_applyMastery( _mastery )
\t{
\t\tthis.m.FatigueCostMult *= "FatigueCostMult" in _mastery ? _mastery.FatigueCostMult : ::Const.Combat.WeaponSpecFatigueMult;
\t\tif ("ActionPointCost" in _mastery)
\t\t\tthis.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost + _mastery.ActionPointCost));
\t\tif ("MaxRange" in _mastery)
\t\t\tthis.m.MaxRange += _mastery.MaxRange;
\t\tif ("DirectDamageMult" in _mastery)
\t\t\tthis.m.DirectDamageMult += _mastery.DirectDamageMult;
\t}}.MV_applyMastery;
});

// A function of its own, because closures in a foreach body share the loop variable
::ModularVanilla.addMastery <- function( _src, _mastery )
{
\t::ModularVanilla.MH.hook(_src, function(q) {
\t\tq.MV_getMastery = @() { function MV_getMastery() { return _mastery; } }.MV_getMastery;
\t\tq.onAfterUpdate = @(__original) { function onAfterUpdate( _properties )
\t\t{
\t\t\tlocal ap = this.m.ActionPointCost, mult = this.m.FatigueCostMult, range = this.m.MaxRange, direct = this.m.DirectDamageMult;
\t\t\t__original(_properties);
\t\t\tthis.m.ActionPointCost = ap;
\t\t\tthis.m.FatigueCostMult = mult;
\t\t\tthis.m.MaxRange = range;
\t\t\tthis.m.DirectDamageMult = direct;
\t\t\tlocal mastery = this.MV_getMastery();
\t\t\tif (mastery == null)
\t\t\t\treturn;
\t\t\tlocal active;
\t\t\tif ("isActive" in mastery)
\t\t\t\tactive = mastery.isActive(this, _properties);
\t\t\telse
\t\t\t{
\t\t\t\tlocal property = "Property" in mastery ? mastery.Property : mastery.getProperty(this);
\t\t\t\tactive = property != null && _properties[property];
\t\t\t}
\t\t\tif (active)
\t\t\t\tthis.MV_applyMastery(mastery);
\t\t}}.onAfterUpdate;
\t});
}

foreach (name, mastery in ::ModularVanilla.Masteries)
{
\t::ModularVanilla.addMastery("scripts/skills/actives/" + name, mastery);
}

// Two masteries with different effects
local strikeAxe = { Property = "IsSpecializedInAxes" };
local strikePolearm = { Property = "IsSpecializedInPolearms", ActionPointCost = -1 };
::ModularVanilla.addMastery("scripts/skills/actives/strike_skill", strikePolearm);
::ModularVanilla.MH.hook("scripts/skills/actives/strike_skill", function(q) {
\tq.MV_getMastery = @() { function MV_getMastery() { return this.m.ApplyAxeMastery ? strikeAxe : strikePolearm; } }.MV_getMastery;
});

// The potion is independent of the perk, as in vanilla
foreach (name in ["footwork", "rotation"])
{
\t::ModularVanilla.MH.hook("scripts/skills/actives/" + name, function(q) {
\t\tq.onAfterUpdate = @(__original) { function onAfterUpdate( _properties )
\t\t{
\t\t\t__original(_properties);
\t\t\tif (this.getContainer().hasSkill("effects.goblin_grunt_potion"))
\t\t\t\tthis.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost - 1));
\t\t}}.onAfterUpdate;
\t});
}
''')
text = '\n'.join(out)
with open(os.path.join(DST, 'mod_modular_vanilla', 'hooks', 'skills', 'masteries.nut'), 'w', encoding='utf-8', newline='') as f:
    f.write(text)
os.makedirs(os.path.join(DST, 'tests'), exist_ok=True)
print('%d functions replaced by the table, %d lines' % (len(rows), text.count('\n')))
