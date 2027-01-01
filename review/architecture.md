# Architecture verdict: Modular Vanilla

Reviewed at `e817d78`, 2026-12-31. Three independent reviews (`reports/B1.md`, `reports/B2.md`, `reports/B3-agy.md`), their central claims checked in the source and partly in the game (block 3). Code in this file is a sketch, except where it says "tested".

Paths: `mod_modular_vanilla/...`, `mod_msu/...`, `mod_reforged/...` and `mod_hardened/...` are the mods, `scripts/...` is vanilla 1.5.2. IDs such as A1-3 are findings in `findings.md`.

## Answer

**No. An entirely new architecture isn't significantly superior.** One subsystem should be replaced: the 81 cost conversions in actives. Everything else gets better by adding missing steps to today's structure.

- **The basic idea is right.** An MV step is a function on `skill` or `actor`. A mod can hook it for all skills, for one skill, or for a whole branch with `hookTree`, and hooks of several mods stack. An attack object or a registry of phases would have to rebuild that.
- **What is missing are steps, not a framework.** Nearly all workarounds in Reforged and Hardened exist because a value is rolled, limited or used inside a larger function.
- **The structural defects have five causes,** and each can be removed in place:
  1. Steps that calculate, roll, limit and act at once (A1-3, A1-4, A1-5, A1-6).
  2. State that lives longer than the call it belongs to: attack list, tail flag, preview fields (G1-1, A1-7, A2-1, A2-5, A3-2).
  3. Rules kept in two places (G2-1, G2-2, A2-7).
  4. Delayed work in the game's shared event queue (G5-3, A5-6).
  5. Copies that are repeated by hand, or differ from vanilla without a mark (A4-1, A4-3, A4-4, A5-3, G4-6).

**How the reviewers voted.** All three want the actives replaced. The two Claude reviewers want everything else improved in place. agy says "replace" for attack, damage, morale, preview, base items and the organization of the fixes too. The difference is mostly the label: agy also keeps functions on `skill` and `actor`, and most of its steps are the same as those of the other two. Its reasons why each of these can't be done in place didn't hold up (see "Claims that were wrong").

## Verdict per subsystem

| Subsystem | Verdict | Main reason |
|---|---|---|
| Attack | improve in place | Needs an outcome step, a hit chance without the limit, one diversion formula, and a correct "current attack" |
| Damage and injuries | improve in place | The roll has to become a parameter, and injuries need a damage value of their own |
| Morale | improve in place | Needs chance, roll and bans as separate steps, and one place for bans |
| Movement | improve in place | One more extracted function solves it |
| Cost preview | improve in place, the largest rework | Snapshot instead of a second update (tested), one preview object, no `JSHandle` swap (its entry point isn't tested yet) |
| Cost conversion of actives | **replace** | One wrapper and a table replace 80 functions. Tested: same costs as vanilla |
| Base items for named items | improve in place | Keep the principle, use the base item's own `addSkill` (S3-1) |
| Events for skills and origins | improve in place | Own list for spawned entities, tree hook for locations, new interruption event |
| Vanilla fixes | improve in place | One ID per fix, a switch, a check for outdated copies |
| Load order and packaging | keep, with small changes | The buckets are right, except that `Late` never runs (A5-7) |

## Replace: cost conversion of actives

**Target.** Vanilla's `onAfterUpdate` runs again. MV takes back only the cost fields that vanilla sets to fixed values, and then applies the mastery as a change. What a mastery does stands in one function and one table.

```squirrel
::ModularVanilla.Masteries <- {
	slash = { Property = "IsSpecializedInSwords" },
	hook = { Property = "IsSpecializedInPolearms", ActionPointCost = -1, ActionPointCostMin = 5 },
	aimed_shot = { Property = "IsSpecializedInBows", MaxRange = 1 },
	// one row per skill
};

// scripts/skills/skill: hook this to change a mastery for all skills, or for one
q.MV_applyMastery <- function( _mastery )
{
	this.m.FatigueCostMult *= "FatigueCostMult" in _mastery ? _mastery.FatigueCostMult : ::Const.Combat.WeaponSpecFatigueMult;
	if ("ActionPointCost" in _mastery)
		this.m.ActionPointCost = ::Math.min(this.m.ActionPointCost, ::Math.max(_mastery.ActionPointCostMin, this.m.ActionPointCost + _mastery.ActionPointCost));
	if ("MaxRange" in _mastery)
		this.m.MaxRange += _mastery.MaxRange;
}

// Only for vanilla's 80 functions. Not in the foreach itself, because closures in its body share the loop variable
local function convert( _src, _mastery )
{
	::ModularVanilla.MH.hook(_src, function(q) {
		q.MV_getMastery = @() function() { return _mastery; };	// simplified: some skills need a condition, see below
		q.onAfterUpdate = @(__original) function( _properties )
		{
			local ap = this.m.ActionPointCost, mult = this.m.FatigueCostMult, range = this.m.MaxRange;
			__original(_properties);	// vanilla's other lines stay, e.g. IsShieldRelevant in Hail
			this.m.ActionPointCost = ap;
			this.m.FatigueCostMult = mult;
			this.m.MaxRange = range;
			local mastery = this.MV_getMastery();
			if (mastery != null && _properties[mastery.Property])
				this.MV_applyMastery(mastery);
		};
	});
}
```

**Skills of other mods** don't go through `convert`: it throws away every change that their `onAfterUpdate` makes to these fields. They override `MV_getMastery`, and a function `MV_updateMastery( _properties )`, called from their own `onAfterUpdate`, applies it.

**Tested** with a prototype (`tests/proto`, built by `tools/make_proto.py`, runs `b3-proto-costs-2.txt` and `b3-proto-bench-1.txt`):

| | Result |
|---|---|
| Functions removed | 80 of 81, by one file of 152 lines |
| Costs, ranges and direct damage against vanilla | 2,274 of 2,274 lines equal. MV today: 2,272, the other two are A4-1 |
| Skills update with 12 converted actives | 0.455 to 0.463 ms, today 0.447 to 0.454 ms |
| The same with all masteries | 0.482 to 0.488 ms, today 0.451 to 0.460 ms: about 0.03 ms more |

- One start of the prototype ended before the main menu, without an error in the log. The same command worked the second time. The cause is unknown, so watch for it.
- Not measured: the three ghost skills and the two reload skills, as in block 1.
- The test compares values. Whether hooks of other mods still add up was only checked by reading: MV hooks in VeryEarly, so they sit outside the wrapper.

**Why improving in place can't bring the same.** A shared function called from today's 81 files would also let a mod change a mastery in one place. But each file would still replace vanilla and repeat its condition, and that is where A4-1 and G4-6 come from. The smaller step is valid if you'd rather keep the files: only the 81 copies remain.

**What stays by hand**
- `smite_skill` stays a replacement: vanilla declares a second `onAfterUpdate` inside the first one, which replaces the wrapper on the object at the first update (`scripts/skills/actives/smite_skill.nut:96`).
- The `onItemSet` hooks for ranges and Split Shield, and `DirectDamageMult` in Shoot Bolt and Shoot Stake, which the wrapper of these two also has to restore.
- Rows with a condition instead of one property: Decapitate (2), Strike, Split Shield and Shieldwall. The prototype has them. The Goblin Grunt potion is a line of its own, independent of the perk.

**Risks**
- If a patch changes the value of a mastery in vanilla, MV no longer notices. The comparison of all costs (`tests/review_facts.nut`, `tools/compare_facts.py`) finds it.
- The prototype uses a minimum of 1 Action Point for all skills, so a polearm skill with base cost 5 would cost 4 in it. The real table needs a minimum per row: 5 for polearms, as decided below. Vanilla's own skills cost the same either way.

**Steps:** (1) add the two functions and the table, (2) move the skills that only change fatigue, (3) those with Action Points or range, (4) the special cases, (5) delete the files. Run the comparison after each step.

**What Reforged and Hardened could drop, for information:** Reforged's six overwrites that only remove the polearm discount (e.g. `mod_reforged/mod_reforged/hooks/skills/actives/hook.nut:5`), and the overwrites that swap the mastery (e.g. Perforate to swords) become an override of `MV_getMastery`. Hardened drops its counter-change for daggers (`mod_hardened/mod_hardened/hooks/skills/actives/stab.nut:38`) and the removal of MV's handgonne hook (`mod_hardened/mod_hardened/hooks_last/snipe_hooks.nut:17`).

## Improve in place

### Attack
1. **Split the hit chance:** `MV_getHitchanceRaw` (no limit), then a function that limits it. The limits come from character properties instead of global constants (#41), with vanilla's exception for -100. `attackEntity` takes the raw chance, adds the diversion malus, then limits. Fixes A1-4 and A1-5, and Hardened's swaps of the global maximum go away (`mod_hardened/mod_hardened/api/hooks/skills/skill.nut:35`). Don't return the limits as a table: this is a hot path.
2. **One formula for diversion:** `MV_getDiversionTarget` uses `MV_getDiversionChance` and stores chance and roll in the attack info (A1-3). Keep the difference between display and attack: the display only counts visible blockers. Hardened's three mocks for its cover log become a read.
3. **An outcome step:**
   ```squirrel
   this.MV_determineOutcome(attackInfo);	// Outcome = "Hit" or "Miss"; a graze mod wraps this and sets its own
   this.MV_printAttackToLog(attackInfo);	// after the reroll (decided, a vanilla bug)
   this.MV_resolveOutcome(attackInfo);		// calls the handler, sets IsSuccess
   return attackInfo.IsSuccess;
   ```
   Two mods with outcomes of their own both wrap it with `__original`. Where their ranges overlap, load order decides. The hit sound also goes into the attack info, so that a graze doesn't have to swap `m.SoundOnHit` (`mod_modular_vanilla/hooks/skills/skill.nut:293`).
4. **Current attack and hit as a stack:** push and pop in `attackEntity`, and again around the delayed `onScheduledTargetHit` and `onShieldHit`, with the attack info in the scheduled table (G1-1, A1-7). The hit info has to stay until after `onTargetHit` and `onDamageDealt`, because Hardened reads it there (`mod_hardened/mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut:50`); `onDamageReceived` pushes it only when it is called directly, e.g. for bleeding. All current users in Reforged and Hardened read both during these calls. An error in between leaves an entry until the battle ends; the state is new for each battle.
5. Split `MV_onAttackEntityMissed` where its TODO comments say so. Keep the distance in the attack info (A1-8). Apply the diversion's damage malus also to skills without a hit chance (A1-6), and use vanilla's two properties (A1-1).

### Damage and injuries
1. **The roll as a parameter** of `MV_getDamageRegular` and `MV_getDamageArmor`, with its own function `MV_rollDamage`. Hardened's mock of `rand` becomes "use the same roll".
2. **One function builds the hit info,** for real hits and for estimates. `MV_calc*` only change the hit info, not the actor, so they can be used as they are.
3. **`getExpectedDamage` uses the same functions,** also for the AI (decided, a vanilla bug). Measure AI scoring with Reforged before and after: it builds the target's properties up to twice per call.
4. **Estimates need a mark on the hit info,** e.g. `MV_IsEstimate`. Handlers of `onBeforeDamageReceived` have real side effects, in vanilla (`scripts/items/armor_upgrades/bone_platings_upgrade.nut:63`, `scripts/skills/effects/ifrit_potion_effect.nut:86`) and in both mods (e.g. `mod_hardened/mod_hardened/hooks/skills/traits/lucky_trait.nut:28`). Every such handler has to respect the mark; no design avoids that. A mark covers items as well, a separate skill event wouldn't. `onBeforeTargetHit` has side effects too (`scripts/skills/perks/perk_coup_de_grace.nut:33`), so estimates skip it or its handlers respect the mark.
5. **Injury damage as its own value** in the hit info, and one function with the whole condition, asked before the early return for hits that only damage armor (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:431`). Bone Breaker becomes one line.
6. **Tail of the Lindwurm:** `actor.MV_getHitSkills()` returns `getSkills()`, and the body's container for the tail. Only the hit functions use it, and the flag in `getSkills` goes (A2-1, A2-5).

### Morale
1. **A table for the check** with chance, roll and result: one function calculates the chance, one rolls, one empty event follows for logs. Better Combat Log then no longer has to overwrite `checkMorale`.
2. **Bans and permissions as two values,** where a permission always wins. That makes the order of skills irrelevant. Two integers with one bit per state also save the two array copies in each `getClone`.
3. **Ask the origin directly** when a ban is needed, instead of writing to base properties. Fixes G2-2 and A2-7. Applying it during the skills update, as two reviewers suggest, wouldn't: on load the last update runs before the origin is there.
4. **Replace `player.checkMorale` too.** Its first four conditions are fixed bans (`scripts/entity/tactical/player.nut:1245`) that no wrapper can lift (G2-1).
5. Put vanilla's line for the zone of control back (A2-4), and return false when a ban kept the state (G2-4).

### Movement
Extract the check at the map edge into `MV_isAtMapEdge( _tile )` and `MV_checkMoraleAtMapEdge( _tile )`. Hardened hooks the first one and drops its mock (`mod_hardened/mod_hardened/api/hooks/entity/tactical/actor.nut:81`). Extract the terrain effect, sound and tile effect the same way.

### Cost preview
1. **Snapshot instead of a second update.** Copy the `m` tables of all skills at every level of their parents, run one update, call the function, write everything back. Tested:

   | | MV alone | with Reforged |
   |---|---|---|
   | Second update, today | 0.19 ms | 0.40 ms |
   | Snapshot and restore | 0.09 ms | 0.17 ms |
   | Melee defense after the preview (G3-4) | unchanged | stays 20 with the snapshot, 4 today |
   | A skill that removes itself (G3-3) | stays; gone today | stays; gone today |

   Arrays and tables inside `m` are shared, not copied. A copy of MSU's five reset fields alone isn't enough: other fields that skills set in `onUpdate` would keep previewed values.
2. **No `JSHandle` swap.** MSU calls the UI at the end of its own hook, so the previewed state only has to be there at that moment. MSU calls `skill_container.onAffordablePreview` right before it, after vanilla has filled the table with the costs (`mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:60`). MV hooks that function: first `onCostsPreview` with the real costs, as today, then limits and preview values, then the snapshot and the update. MV's hook on `setActiveEntityCostsPreview` restores the state after `__original`.
   - Tested: MSU's and vanilla's function run inside the previewed state make one call to the UI, and its query sees the previewed cost, as today.
   - Not tested: the entry point in `onAffordablePreview`. The listeners in Reforged and Hardened change the filled table (e.g. `mod_reforged/scripts/skills/perks/perk_rf_fresh_and_furious.nut:115`), so the order matters. Test it first.
3. **One object** for the preview: skill, target tile, movement with start and clicked destination, costs. A counter for nested calls (G3-7).
4. **Two questions instead of one:** `isPreviewing()` is true only inside the previewed state, `MV_getPreview()` returns the selected preview. Normal updates then never calculate with previewed values, and the early reset isn't needed (A3-2).
5. **An event for the end** that gets the object, after the original reset (#98). For #118, wrap `tactical_state.computeEntityPath`.
6. **Costs per target (#95):** set the target tile on the skill while `use` and `isUsableOn` run, and let `getActionPointCost` and `getFatigueCost` add to it. The hook on `use` has to sit outside MSU's (VeryLate), so that `onBeforeAnySkillExecuted` sees the same costs, and restores the outer target afterwards. Refresh the preview when the hovered tile changes (`scripts/states/tactical_state.nut:1905`), also back to the normal costs. Skills that are used for free must stay free. AI code that only asks `isAffordable()` still sees the base cost.

### Base items
1. **S3-1, reproduced:** the base item's own `addSkill` is skipped. Use it during the call, and keep `this` the named item. If the base item has a parent class of its own, bind `addSkill` of that temporary parent to the named item too, as MV does with `onEquip` (`mod_modular_vanilla/hooks/items/item.nut:122`). Test that combination.
2. Replace the swap of the parent's `onEquip` by a flag. Its hook has to sit outside the hooks of other mods, so VeryLate.
3. **What stays:** if the base item has a parent class of its own, the named item still gets that parent as a temporary slot. The alternative is a base item that equips itself and hands its skills over. It needs no such slots, but it has to copy the whole state of the named item first: with today's list of fields, an unloaded named crossbow would get no reload skill (`IsLoaded`, shown in the game). Hooks of other mods on `weapon.onEquip` would run twice, and whatever the base item stores in itself would be lost. So I'd fix S3-1 in today's way first.
4. One tree hook names all named items (A5-3). Rebuild the category text only with a base item (G5-11).

### Events
1. **Spawned entities** go into a list of MV's own, worked off in `world_state.onUpdate`, which also runs while the game is paused. Skip dead ones (G5-3, A5-6).
2. **Entering a location:** a tree hook on `onEnter` that fires after the original, whatever it returns (A5-2, G5-2).
3. **Interruption (#4, #9):** wrap the places where vanilla removes Shieldwall, Spearwall and Riposte: 5 effects, 15 actives, and fleeing. During such a call, `removeByID` with one of the three effects, Return Favor or Indomitable becomes one single event with a reason, and each effect decides for itself (Disarmed keeps Shieldwall, only fleeing ends Indomitable). This is also a state that holds while vanilla runs, with the same kind of risk: an unrelated removal inside such a call would count as an interruption. The alternative is a copy of 20 functions. Decide that when the work starts. Other IDs pass through, e.g. Possessed Undead in `scripts/skills/effects/stunned_effect.nut:81`. Only inside the listed places: Reforged also removes Riposte alone on purpose (`mod_reforged/scripts/skills/effects/rf_hooked_shield_effect.nut:66`).
4. **Turn bar:** always clear the remembered entity in `initNextRound` (A3-1).

### Fixes, load order, packaging
1. Register each fix with an ID, in a folder of its own, with a switch that is read when the function runs. Fixes inside replaced functions need a condition there.
2. **Notice outdated copies:** a list with a hash of each replaced vanilla function, checked by a script against the decompiled game (`tools/vanilla_diff.py` does most of it), and one log line when the game is newer than the last tested version. Scripts can't read function bodies at runtime.
3. Mark every intended difference from vanilla inside a copy.
4. Run or delete the bucket `Late` (A5-7). Delete the empty files.

## Test cases

| # | Test case | Today | Improved in place | Replaced |
|---|---|---|---|---|
| 1 | Third attack outcome, and another mod's hit chance | partly: the log says "misses", and `attackEntity` returns false | solved | |
| 2 | Costs that depend on the target | no | solved for player, `use` and `isUsableOn`; AI partly | |
| 3 | Expected damage from the real code | no, the functions roll | solved, if handlers respect the mark | |
| 4 | Armor damage counts for injuries | only with a mock that can stay active | solved, one line | |
| 5 | Two mods on one morale check | no; allow against forbid depends on the order | solved | |
| 6 | Skip one consequence of a move | only with a mock | solved | |
| 7 | Own effect in the preview | adding works, the rest doesn't | solved | |
| 8 | Base item with another parent and its own `addSkill` | the parent works, `addSkill` is skipped (S3-1) | solved, but a temporary slot for the other parent stays | |
| 9 | Change a weapon mastery | no, one overwrite per skill | solved, but 81 copies stay | solved, 1 copy stays |
| 10 | Interrupt an actor | only for fleeing | solved with wrappers | |
| 11 | A patch changes a copied function; switch off a fix | not noticed; no | noticed by a script; yes, except inside copies | 80 copies fewer |

## Replacements that can become wrappers

Of the 32 substantial replacements, **3 should become wrappers, 3 can go, 26 stay.** This follows the user's decision of 2026-12-31: a copy of a vanilla function is fine, and better than a wrapper that swaps global values while vanilla runs. Everything that vanilla triggers inside the call sees the swapped value too.

**Wrappers without such a swap**

| Function | How |
|---|---|
| `named_estoc.onEquip`, `named_poleaxe.onEquip` | one tree hook that adds the missing name afterwards (A5-3) |
| `dislocated_shoulder_injury.onUpdate` | restore the Action Points after `__original`, drop `onAfterUpdate` (G2-8) |

**Delete:** `voice_of_davkul_skill.onUse` (A4-4), `item.clearSkills` (MSU has it), `lindwurm_tail.getSkills` (with `MV_getHitSkills`).

**Stay copies**
- **The 11 functions with the clock fix:** the 5 throw skills (decided by the user, with MV's exact flight time), and by the same reasoning Corpse Explosion, Mortar (2), Geomancy and Lightning Storm (2). A wrapper would have to point `::TimeUnit.Real` to `Virtual` while `__original` runs. Example: a throw skill unequips the item inside the call, so hooks and skills of other mods run there, and their timers would change clocks as well. The copies of the throw skills need vanilla's `return true` back (A4-3).
- `skill.getFatigueCost`: round to 4 decimals instead of 1 (G1-2).
- `actor.setMoraleState`: a wrapper would have to suppress vanilla's removals and its skills update.
- `onScheduledTargetHit`, `onMovementFinish`, `setStartValuesEx` and `tactical_entity_manager.update`: a wrapper is possible, but harder to follow than the copy. For `onMovementFinish` it also couldn't add an edge check on other tiles, which Hardened needs.
- `attackEntity`, `getHitchance`, `onDamageReceived` of `actor` and the tail, `checkMorale`, `player.setMoraleState`, `updateStrength`, and the `onUse` of Cascade and Hail: no reasonable wrapper exists.

With the actives, MV would replace 28 vanilla functions instead of 113: these 26, `player.checkMorale` (new, G2-1) and `smite_skill.onAfterUpdate`.

**Why the wrapper in the actives is different:** it swaps nothing global. It saves fields of the skill itself, and vanilla's 80 functions only set fields of that skill and trigger nothing else.

## Candidates for MSU

Checked against MSU's source. None of them is needed for the verdicts above.

| Candidate | State | How, without breaking anything | Test |
|---|---|---|---|
| Stand-in for `JSHandle` passes itself instead of the real handle (`mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:12`) | ready, a bug fix | insert `this.__JSHandle` | another UI call during the swap |
| An event call that keeps the busy state and can collect results | ready | a new function next to `callSkillsFunction`, which sets `BusyStack` to 0 (`mod_msu/msu/hooks/skills/skill_container.nut:36`). Don't change the old one | an event while a projectile flies |
| Cost preview with snapshot and object | not yet | next to `onAffordablePreview`, `modifyPreviewField` and `modifyPreviewProperty`, which get deprecated and keep working. Neither Reforged nor Hardened uses them; `mod_ptr` does | an old mod, a new mod, both on one skill |
| Base items | not yet, S3-1 has to be fixed first | move the functions, same field names | saves, named items of other mods |
| Masteries as a table, interruption | not yet | new functions only | |

## Rejected directions

- **Attack or hit as a script class with steps.** A change for one skill would need a condition in a global hook. Today it is a hook on that skill. The info tables are the right amount of object: data without behavior.
- **A registry for attack outcomes** (agy). It gives an explicit order between outcomes, but every mod has to pick its number against unknown others. The outcome step does the rest with one function.
- **Ordered phases with handlers.** Skill events with `Order` and hooks with buckets already do that. A third order would interact with both.
- **Separate mods for fixes, core and features.** Many fixes sit inside functions that the core replaces. IDs and switches give the same choice.
- **Guessing the mastery from the weapon type** for skills of other mods (agy). Skills that handle it themselves would get it twice.
- **One tree hook that turns every `onAfterUpdate` into changes without a table.** It can't know what belongs to the mastery.
- **The preview on a copy of the actor.** Skills read their real container and actor.

## Debate with agy

Two rounds in a session of its own (`b6feb24d-debate-1`, Gemini 4 Neon, high). **Result: agy agrees**, also that attack, damage and morale should be improved in place, against its own earlier review.

- **Changed by the debate:** the entry point of the preview, the wrapper in actives only for vanilla's functions, the order of events in `setMoraleState`, the lifetime of the hit info, details of costs per target, `getFatigueCost` without a container, and `addSkill` of a base item's own parent.
- **Left open, labels:** agy would call the cost preview "replace", because its mechanism is exchanged. I call it "improve in place", because mods keep the same functions. The design is the same.
- **Left open, base items:** whether the temporary slot for another parent class is acceptable. See "Base items", point 3.

## Claims that were wrong

Of the reviewers' central claims, 11 didn't hold up: 4 only by agy (B3), 3 only by B2, 2 by B2 and agy, 2 only by B1. They are listed with the evidence in `rejected.md`.

## Decisions by the user

Decided on 2026-12-31. **General rule:** MV keeps vanilla's correct, intended behavior and only modularizes it or adds options for modders. Misleading or buggy vanilla behavior is not protected by that: it gets reported, fixed in MV and marked as a `VanillaFix`.

1. **Expected damage for the AI:** vanilla's wrong estimate is a vanilla bug. Report it, and correct `getExpectedDamage` itself in MV, so the AI uses the right values too. Draft: `vanilla-bug-reports.md`.
2. **Log and reroll:** a vanilla bug as well. Report it, and let MV log the result after the reroll. Draft: `vanilla-bug-reports.md`.
3. **Polearm skills with a base cost of 5** get no discount, as in vanilla. The table gets a minimum per row.
4. **A permission lifts the ban of an origin too.**

5. **Thrown flasks and bombs** keep their copies, with the exact flight time of the projectile.
6. **Copies are fine.** MV is a modularization of vanilla code, so overwriting a vanilla function for a fix is no problem. A wrapper that swaps global values for a moment is the riskier choice, because of the side effects that vanilla triggers inside the call.

## Suggested order of work

1. The small fixes of the critical and major findings. G5-3 is done on `development`.
2. Actives: table and wrapper, with the cost comparison as a safety net.
3. Cost preview: it has the most defects per line, and the snapshot is tested.
4. Attack and damage steps. They change MV's functions, so together with Reforged and Hardened.
5. Morale and interruption.
6. The three wrappers, and the script that notices outdated copies. It matters more now that 26 copies stay.
