# Rejected candidates

One line each: ID, claim, why it is wrong. "agy" IDs are those of agy's own reports.

- **A2-2:** `setMoraleState` with a forbidden state should do nothing, as in vanilla. Rejected: choosing the nearest allowed state is on purpose (commit `10d9096`, #72). Its effect stays worth knowing: an Anatomists bro at Breaking becomes Steady through Inspiring Presence. The comment in `character.nut` that says otherwise is part of A2-8.
- **agy A4-4:** the early return in the delayed part of Cascade and Hail leaves `IsDoingAttackMove` false. Rejected: no way found to use the same skill instance again. Skills of a weapon are created anew when it is equipped, and a raised unit is a new entity. Vanilla would throw there.
- **agy A4-V1:** vanilla's Smite ignores masteries, because `onAfterUpdate` only declares a nested function. Rejected by measurement: the costs are the same with and without MV, and a mastery lowers them. The nested declaration replaces the function on the first update.
- **A3-3, agy A3-1** (agy: major, "confirmed"): the skill bar is dimmed by the normal costs, because `asyncCall` only reaches the UI after the preview has ended. Rejected by measurement: the UI's query runs inside `asyncCall` and sees the previewed cost, after a click in the UI as well as after a selection from Squirrel (`runs/b2c-mv-3.txt` to `b2c-mv-7.txt`).
- **agy A5-5, second part:** the base item's parent class stays bound to the named item, or lacks `onEquip`. Rejected by measurement with a base item that has a parent class of its own (Miasma Flail): right skills for the named item, and for a new plain one afterwards.
- **agy A3-V3** (vanilla): after a skill that gives Action Points back, tooltips use old preview values. Rejected: `setActionPoints` and `setFatigue` also set the preview values (`scripts/entity/tactical/actor.nut:178-182`, `:214-218`).
- **A5-V1** (vanilla), not settled: an endless loop in `scripts/factions/faction_action.nut:331`. Probably a mistake of the decompiler, which writes `continue` that way; the game would freeze otherwise.

## Claims of the architecture reviews (session 3)

B1 and B2 are the Claude architects, B3 is agy.

- **B3:** two mods that add attack outcomes overwrite each other if MV is improved in place. Wrong: both wrap the outcome function with `__original`, as B3's own sketch does.
- **B3:** a wrapper around vanilla's `onAfterUpdate` can't recover the earlier cost values. Wrong: MSU resets the fields before each update (`mod_msu/msu/hooks/skills/skill_container.nut:13`), so they can be saved before `__original` and restored after it. Tested: 2,274 of 2,274 values equal vanilla.
- **B3:** infer the mastery from the weapon type for skills of other mods. Skills that apply their mastery themselves would get it twice.
- **B3:** for the preview snapshot, MSU's soft reset fields are enough. Other fields that skills set in `onUpdate` would keep previewed values.
- **B2, B3:** let the base item equip itself and hand over its skills. The state of the named item is missing: `IsLoaded` isn't among the copied fields (shown in the game), so an unloaded named crossbow would get no reload skill.
- **B2, B3:** applying an origin's ban during the skills update fixes G2-2. On load, the bros' last update runs before the origin's `onInit`, and the next one after the start of the battle.
- **B1:** one wrapper fits all 81 conversions. `smite_skill` declares `onAfterUpdate` again inside itself and replaces the wrapper on the object (`scripts/skills/actives/smite_skill.nut:96`). B2 saw that.
- **B2:** every `removeByID` of Shieldwall, Spearwall or Riposte can become an interruption. Reforged removes only Riposte on purpose (`mod_reforged/scripts/skills/effects/rf_hooked_shield_effect.nut:66`), and would then remove all three.
- **B2:** with `onMovementFinish` as a wrapper, Hardened can use its own map shape. The wrapper can only prevent vanilla's check, not add one on other tiles.
- **B2:** 13 active skills remove the three effects. There are 15.
- **B1:** the index for the sounds of `ArenaMiss` can be out of range. Both lists have 3 entries.

## Moved or changed severity

Moved to "Code quality", correct but without a wrong result today: agy A1-9 (growing lists), agy A4-5 (`softReset` without a return value), agy A4-7 (unused `__original`).

Severity lowered from major to minor by the main session: A1-2, A2-1, and agy's A1-1, A1-3, A1-4, A1-5, A2-3, A2-4, A2-5, A2-6.

From session 2, also moved to "Code quality": agy A5-5 (first part) and agy A5-6 (`clearSkills` never runs). Lowered from major to minor: agy's A3-2, A3-3, A3-4, A5-4 and the part of its A5-2 that is now G5-2. Raised from major to critical: agy's A5-3 (now G5-3), because it crashes the game.
