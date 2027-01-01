# Drafts for vanilla bug reports

Nothing here has been posted.

## Lindwurm tail takes headshot damage (A2-3)

**Title:** Lindwurm's tail takes extra damage from headshots

**Text:**

Hits on a Lindwurm's tail that roll the head deal 1.5 times the hitpoint damage, although the tail has no head and the hit is shown as a hit to the body.

The tail is meant to be immune to this: `lindwurm_tail.onInit` sets `IsImmuneToHeadshots = true`. The flag has no effect, for two reasons:

1. `lindwurm_tail.onDamageReceived` is its own copy of the function in `actor`. It sets `_hitInfo.BodyPart` to Body, but lacks the check that resets `_hitInfo.BodyDamageMult` to 1.0 for units with `IsImmuneToHeadshots`.
2. The flag is set on the tail's own base properties, while `getCurrentProperties()` of the tail returns those of the body, which doesn't have the flag.

All other units without a head take normal body damage from such hits, e.g. Ifrits, small Schrats, Kraken tentacles and headless Fallen Heroes.

**How to reproduce:** attack the tail with a skill that always hits the head, e.g. Lash with a flail, and compare the damage with normal hits. In a test, the same hit of 100 damage that ignores armor took 100 hitpoints when it rolled the body and 150 when it rolled the head.

**Possible fix:** set `_hitInfo.BodyDamageMult = 1.0;` next to `_hitInfo.BodyPart = this.Const.BodyPart.Body;` in `lindwurm_tail.onDamageReceived`, as `zombie_knight` does for headless ones.

## Comment for MV

For `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut`, above the line that sets `BodyDamageMult`, with the link to the report once it is posted:

```squirrel
// VanillaFix: <link to the report>
// Vanilla changes the BodyPart to Body but keeps the damage multiplier of the head, although the tail has no head.
// Its IsImmuneToHeadshots never has an effect, because getCurrentProperties() returns the properties of the Body.
_hitInfo.BodyDamageMult = 1.0;
```

The wiki page `Vanilla-Fixes.md` needs an entry as well.

---

## Combat log says "hits" although the Lucky trait turned the hit into a miss

Found by reading the code, not yet reproduced in the game. Reproduce it before posting.

**Title:** Combat log shows a hit when the Lucky trait makes the attack miss

**Text:**

When an attack against a character with the Lucky trait hits at first, and the trait then forces a second roll that misses, the combat log still says that the attack hits. The attack does no damage, and nothing in the log explains why.

The reason is the order in `skill.attackEntity`: the line with "hits" or "misses" is written first, and only afterwards the second roll for `RerollDefenseChance` changes `isHit`. The log is never corrected.

**How to reproduce:** give a brother the Lucky trait, raise `RerollDefenseChance` to 100 to see it more often, and let enemies with a medium hit chance attack him. Some attacks are logged as hits with a roll below the chance, but are missed.

**Possible fix:** move the block with the second roll above the block that writes the log. The log then shows the final result with the final roll.

### Comment for MV

For `mod_modular_vanilla/hooks/skills/skill.nut`, `attackEntity`, where the reroll moves above `MV_printAttackToLog`:

```squirrel
// VanillaFix: <link to the report>
// Vanilla writes the combat log before the reroll from RerollDefenseChance (e.g. Lucky trait),
// so an attack that misses because of the reroll is logged as a hit. We do the reroll first.
```

---

## AI estimates damage without Nimble, Battle Forged and resistances

Found by reading the code, not yet reproduced in the game. Reproduce it before posting.

**Title:** AI ignores Nimble, Battle Forged and damage resistances when it estimates damage

**Text:**

`skill.getExpectedDamage` estimates the damage of an attack for the AI, e.g. in `behavior.queryTargetValue` when it chooses a target. It gets the target's properties from `buildPropertiesForDefense`, which runs `onBeingAttacked`. But everything that reduces damage works in `onBeforeDamageReceived`, which only runs in `buildPropertiesForBeingHit` during a real hit. So the estimate leaves out:

- Nimble and Battle Forged
- the resistances of skeletons, Ifrits, Schrats, Alps and serpents
- armor attachments such as Additional Padding or Bone Plating

It also ignores `DamageMinimum`, `DamageRegularReduction`, `DamageArmorReduction` and `DamageAdditionalWithEachTile`, which the real damage takes into account.

Example: an attack with 45 average damage on a character without armor, with Nimble at 40%. The estimate is 45 hitpoint damage, the real average is 18. The AI sees this target as much easier to hurt than it is.

**How to reproduce:** call `getExpectedDamage` for the same attack on a target without armor, once with and once without Nimble. Both calls return the same values, while the real damage differs.

**Possible fix:** use `buildPropertiesForBeingHit` with a hit info for the head and one for the body, and weight the results with the chance to hit the head. Some effects change their own state in `onBeforeDamageReceived` (Bone Plating marks itself as used, the Ifrit potion counts the damage), so they need to know that it is only an estimate.

### Comment for MV

```squirrel
// VanillaFix: <link to the report>
// Vanilla's estimate for the AI ignores everything that changes damage in onBeforeDamageReceived,
// e.g. Nimble, Battle Forged and resistances. We calculate it with the same functions as a real hit.
```

The wiki page `Vanilla-Fixes.md` needs an entry for both.
