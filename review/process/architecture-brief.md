# Architecture brief: Modular Vanilla

## The question

Would an entirely different architecture of mod_modular_vanilla (MV) be significantly superior to today's, and if so, for which parts? Judge it per subsystem, not all or nothing. "Keep today's structure" is a valid answer.

**What MV is for:** it breaks vanilla functions into modular ones, so that modders have more flexibility while their mods stay compatible with each other. It also fixes vanilla bugs, and may add features of its own.

`brief.md` names the folders you can read and the facts about the code base. Its sections "What to look for", "Not a finding" and "Report" are for the defect review and don't apply to you. The code is on `<review>/src/mod_modular_vanilla`.

## Limits set by the user

- MV's own API may break freely. Migration effort is mentioned, but doesn't count against a proposal.
- Everything must work inside the MV repo, with MSU and Modern Hooks as they are today.
- **Wrap before replacing.** For every function that MV replaces today or a proposal would replace, first look for a way with hooks around vanilla: `__original` with changed arguments or results, hooks on the functions that vanilla calls inside, temporarily swapped functions or values, `hookTree`. Replacing the whole function is the last resort and needs a reason why no wrapper works, e.g. a decision in the middle of a long function that calls nothing hookable.
- A wrapper isn't automatically better: a fragile chain of temporary swaps has to be weighed against a clean replacement.
- Only mod_reforged and mod_hardened count as mods that use MV.
- No try/catch to hide errors: broken code should fail visibly.
- Performance in skill updates, `getHitchance` and AI scoring matters.

## Subsystems

Attack; damage and injuries; morale; movement; cost preview; the cost conversion of actives; base items for named items; events for skills and origins; vanilla fixes; load order and packaging.

## Directions to consider

Not a closed list, look for ideas of your own:
- an attack or a hit as an object with named steps that can be hooked separately
- ordered phases in which mods register handlers instead of hooking functions
- data tables or one tree hook instead of 81 separate conversions in actives
- separate modules for vanilla fixes, the modular core, and features, each of which can be switched off
- the damage calculation as pure functions that both real hits and tooltips use

## Test cases

Work each one out in code, short but real: for **today's MV**, for **MV improved in place**, and for **your proposal**, if you have one for that subsystem.

| # | Subsystem | Test case |
|---|---|---|
| 1 | Attack | Two independent mods on one attack. One adds a third outcome between hit and miss (a graze: half damage, own log line, own sound), the other changes the hit chance of some attacks. Neither knows the other |
| 2 | Attack, preview | Action point and fatigue costs of a skill that depend on the target, e.g. 2 more against a Lindwurm. The displayed preview, the check whether the skill is affordable and the real costs must agree |
| 3 | Damage | Expected damage for tooltips and AI from the same code as real damage, without side effects such as random rolls, sounds, or events that change stacks. Vanilla's `getExpectedDamage` uses the wrong properties (`buildPropertiesForDefense` instead of `buildPropertiesForBeingHit`) and ignores `DamageMinimum` and `DamageRegularReduction` |
| 4 | Damage, injuries | Change one step of a hit for one skill: count armor damage towards the injury threshold. Today Hardened mocks `MV_applyInjury` on the target and calls it again later (`mod_hardened/mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut`) |
| 5 | Morale | Two mods on one morale check: one logs and changes the chance and the roll without overwriting `checkMorale` (the reason for the conflict with Better Combat Log in `mod_conflicts.nut`), the other allows a morale state that a third one forbids, whatever their load order |
| 6 | Movement | A mod changes or skips one consequence of a finished move, e.g. the morale check at the edge of the map, without copying `onMovementFinish`. Today Hardened mocks `checkMorale` during the function (`mod_hardened/mod_hardened/api/hooks/entity/tactical/actor.nut:73`) |
| 7 | Cost preview | Another mod adds its own effect to the preview without relying on MV's private fields, the hook order, or the copy of MSU's `JSHandle` swap, and learns which preview ended when it is reset |
| 8 | Base items | A named item whose base item has another parent class and its own `addSkill`, without changing parent tables at runtime |
| 9 | Actives | Change what a weapon mastery does for all its skills, also those that other mods add |
| 10 | Events | Interrupt an actor: remove effects such as Shieldwall, Spearwall and Riposte for a common reason (stunned, disarmed, fleeing), with an actor that can be immune to it, and effects of other mods taking part |
| 11 | Fixes, all replacements | A game patch changes `attackEntity` or `onDamageReceived`: how is it noticed that MV's copy is outdated, how much has to be redone, and can a single vanilla fix be switched off? |

## What counts as significantly superior

A proposal for a subsystem has to meet all of these:
- It solves the subsystem's test case, or removes a whole class of the defects below, where today's MV needs overwrites, mocks or private fields.
- **It brings a benefit that improving today's structure in place can't bring.** If a new function, property or event in today's structure does the same, that is the answer.
- It makes no other test case worse, and doesn't replace more vanilla code than today without a compelling reason.
- It has no clear performance cost in hot paths.
- It can be built with Squirrel, MSU and Modern Hooks as they are, shown with source references.

Otherwise the verdict is "keep" or "improve in place".

## What modders want

From MV's open pull requests and issues. This is what they want to be able to do, not how it should be built.

- Costs that depend on the target (#95), see test case 2. An interruption framework (#4, #9), see 10. Accurate expected damage (#42), see 3.
- Minimum and maximum hit chance per character and attack (#41).
- `ArmorMult` shouldn't also multiply incoming armor damage: large Ifrits take four times the armor damage (#16). No log line for 0 armor damage (#37).
- Control who gets a morale check, and how hard it is, when another actor dies or flees; fleeing actors may trigger checks for enemies (#31).
- Shields as their own step of an attack (the TODO in `MV_getShieldBonus`).
- Skills that change the AI agent's properties step by step, with an automatic reset before each update (#29).
- An event before a skill is added, which can change its parameters or prevent it, and one after (#61).
- An event for being pushed back in the turn order (#65).
- One event for the tooltip of an actor that is targeted by a skill (#108).
- Origins that change the shop list of settlements (#89). Difficulty scaling for the defenders of locations (#39).
- Backgrounds that count as another background in events (#46). Variants of an item that mods can add (#52).
- The skills that an item adds in a function of their own, separate from `onEquip`, e.g. for tooltips of weapons (issue #5).
- `isUsableOn` with its cheap checks before `onVerifyTarget` (issue #8).
- When the preview is reset, mods can't tell which preview was active, because MV clears the state before the original runs (issue #98). A preview of a movement that also knows its start and the clicked destination, also when no step is affordable (#118).

## Script output

In `<review>/leads/`: `hook_map.txt` (what MV hooks and how), `api_use.txt` (every use of MV in Reforged and Hardened, their hooks on replaced functions, their mocks and swaps, and what neither uses), `vanilla_diff.md`, `cost_conversion.md`.

## Verified defects

Checked in the source, most of them reproduced in the game. "Structure" means that the defect follows from how MV is built, "slip" that it is a single mistake. That label is the main session's judgment: check it.

| ID | Severity | Defect | Where | Cause |
|---|---|---|---|---|
| G5-3 | critical | `MV_onWorldEntitySpawned` runs 1 ms after the spawn without checking whether the entity is still alive. Using the tile of a dead one crashes the game, as Reforged's Old Swordmaster does. 1 of 7 new campaigns handed over dead harbors | `mod_modular_vanilla/hooks/native/World.nut:3` | structure |
| A4-1 | major | Footwork and Rotation cost 1 Action Point instead of 2 with the Goblin Grunt potion: 2 is subtracted instead of 1 | `mod_modular_vanilla/hooks/skills/actives/footwork.nut:11` | slip |
| G2-2 | major | Anatomists start the first battle after loading Confident. The ban is pushed into base properties in `onInit`, without a skills update | `mod_modular_vanilla/hooks/scenarios/world/anatomists_scenario.nut:3` | structure |
| G2-1 | major | A lifted ban on a morale state still blocks a bro's checks: vanilla's rules remain in `player.checkMorale` | `mod_modular_vanilla/hooks/entity/tactical/player.nut:113` | slip |
| A1-1 | major | `attackEntity` ignores vanilla's properties `HitChanceOnDiversion` and `DamageTotalOnDiversionMult`, and uses global constants | `mod_modular_vanilla/hooks/skills/skill.nut:530` | slip |
| A1-3 | major | Hooking `MV_getDiversionChance` changes the displayed chance, but not the attack: the formula exists twice | `mod_modular_vanilla/hooks/skills/skill.nut:101`, `:132` | structure |
| A5-1 | major | Armor and helmets can't be changed in the battle preparation of scenarios: the check asks for the tactical state instead of the mode of the screen | `mod_modular_vanilla/hooks/ui/screens/character/character_screen.nut:4` | slip |
| A5-2 | major | `MV_onLocationEntered` isn't called when a location opens its own event or runs a contract's callback, because MV relies on the return value of `onEnter` | `mod_modular_vanilla/hooks/entity/world/location.nut:8` | slip |
| A3-1 | minor | A bro who was alone in the turn order for a round gets no `onTurnStart` in the next one: the change of turn is inferred from `TurnPosition` | `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:69` | slip |
| A3-2 | minor | The preview is reset before vanilla decides whether the action starts, so it is lost after an invalid click or a camera drag | `mod_modular_vanilla/hooks/states/tactical_state.nut:42` | slip |
| G3-4 | minor | While a preview is shown, skills that read current properties leave partly previewed values in the real ones (Dodge: melee defense 19 instead of 34) | `mod_modular_vanilla/hooks/skills/skill_container.nut:10` | structure |
| G3-3 | minor | A skill that calls `removeSelf` during a preview update is removed for good | `mod_modular_vanilla/hooks/skills/skill_container.nut:99` | structure |
| G3-7 | minor | A nested `MV_runBetweenPreviewUpdates`, e.g. through `getCostString`, ends the outer preview | `mod_modular_vanilla/hooks/skills/skill_container.nut:34` | slip |
| G3-6 | minor | The stand-in for `JSHandle` passes itself to the native function: any call other than `updateCostsPreview` crashes the game. Copied from MSU | `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:14` | slip |
| A3-4 | minor | A selected action isn't canceled when its skill disappears while `ExpandedSkillTooltips` is off | `mod_modular_vanilla/hooks/skills/skill.nut:8` | slip |
| A3-5 | minor | A previewed value below 0 Action Points is shown as full Action Points | `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:137` | slip |
| A5-3 | minor | The fix for named items without a name is a copy per item and misses two of the four | `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5` | structure |
| A5-6 | minor | The delayed `MV_onWorldEntitySpawned` is lost for the battlefield spawned after a battle, because vanilla clears all events | `mod_modular_vanilla/hooks/native/World.nut:12` | structure |
| G5-2 | minor | `MV_onLocationEntered` runs before a settlement updates its situations, roster and shops | `mod_modular_vanilla/hooks/entity/world/location.nut:5` | slip |
| G5-4 | minor | The first call of `MV_getHireableCharacterBackgrounds` uses up random numbers of the campaign seed | `mod_modular_vanilla/hooks/config/character_backgrounds.nut:25` | structure |
| A5-4 | minor | `setStartValuesEx` throws if a trait wasn't added; vanilla checks for that | `mod_modular_vanilla/hooks/entity/tactical/player.nut:93` | slip |
| A5-5 | minor | MV's fix for allied wolfriders flips the wolf, but not the goblin and the wolf's wound | `mod_modular_vanilla/hooks/entity/tactical/enemies/goblin_wolfrider.nut:22` | slip |
| G5-11 | minor | The category text of named weapons is rebuilt also without a base item | `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:45` | slip |
| A5-7 | minor | `QueueBucket.Late` is declared, but never run | `scripts/!mods_preload/mod_modular_vanilla.nut:9` | slip |
| A1-4 | minor | Diverted shots are limited to 95 before the malus of 15, because `MV_getHitchance` only returns the limited value | `mod_modular_vanilla/hooks/skills/skill.nut:528` | structure |
| A1-5 | minor | No exception from the 5-95 limits for a skill or defense of -100 and below | `mod_modular_vanilla/hooks/skills/skill.nut:259` | slip |
| A1-6 | minor | The damage malus of a diversion is skipped for skills that don't use a hit chance | `mod_modular_vanilla/hooks/skills/skill.nut:518` | slip |
| A1-7 | minor | The attack info is missing when a projectile hits a shield | `mod_modular_vanilla/hooks/skills/skill.nut:358` | structure |
| G1-1 | minor | `MV_getCurrentAttackInfo` returns the newest living attack, which can be another one while two projectiles fly | `mod_modular_vanilla/hooks/states/tactical_state.nut:25` | structure |
| A1-8 | minor | Bonus damage per tile uses the distance at the time of the hit, and is lost if the skill has been removed | `mod_modular_vanilla/hooks/skills/skill.nut:70` | structure |
| A1-9 | minor | The attack move is played before `onAttacked` instead of after it, so hidden attackers don't play it | `mod_modular_vanilla/hooks/skills/skill.nut:548` | slip |
| A1-2 | minor | The fallback for missing properties in `MV_onAttackEntityHit` calls functions that actors don't have | `mod_modular_vanilla/hooks/skills/skill.nut:281` | slip |
| G1-2 | minor | The fix of the fatigue cost rounds to one decimal and loses real fractions | `mod_modular_vanilla/hooks/skills/skill.nut:49` | slip |
| G1-3 | minor | `onScheduledTargetHit` throws when it gets vanilla's table, without `DefenderProperties` | `mod_modular_vanilla/hooks/skills/skill.nut:620` | slip |
| A2-1 | minor | `MV_applyInjury` called for a Lindwurm's tail after the hit puts the injury into the tail's container instead of the body's | `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9` | structure |
| A2-5 | minor | A hit on the tail that changes morale runs the body's event twice and doesn't update the tail | `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9`, `mod_modular_vanilla/hooks/entity/tactical/actor.nut:721` | structure |
| A2-3 | minor | The fix for a vanilla bug (head hits on the tail, which has no head, deal extra damage) isn't marked as one. The behavior is wanted | `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:26` | slip |
| G2-7 | minor | Killing a dead tail again throws | `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:68` | slip |
| A2-4 | minor | An actor that starts to flee while it is pushed keeps its zone of control: a vanilla line was removed in the belief that the skills update does the same | `mod_modular_vanilla/hooks/entity/tactical/actor.nut:957` | slip |
| G2-4 | minor | `checkMorale` returns true although a ban kept the state | `mod_modular_vanilla/hooks/entity/tactical/actor.nut:922` | slip |
| A2-6 | minor | The Oath of Camaraderie counts fewer actors than in vanilla; not marked as a fix | `mod_modular_vanilla/hooks/entity/tactical/actor.nut:932` | slip |
| A2-7 | minor | The Anatomists' ban is added again on every `onInit` | `mod_modular_vanilla/hooks/scenarios/world/anatomists_scenario.nut:8` | slip |
| G2-8 | minor | The dislocated shoulder limits Action Points too early | `mod_modular_vanilla/hooks/skills/injury/dislocated_shoulder_injury.nut:18` | slip |
| A4-2 | minor | The second attack of Assault has the wrong name in the log | `mod_modular_vanilla/hooks/skills/actives/assault_skill.nut:23` | slip |
| A4-3 | minor | Five throw skills are replaced as a whole and lost their `return true` | `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:14` | structure |
| G4-6 | minor | Rupture got a reduction of Action Points that vanilla doesn't have | `mod_modular_vanilla/hooks/skills/actives/rupture.nut:8` | slip |
| A4-4 | minor | A whole function is replaced for a fix that vanilla now has | `mod_modular_vanilla/hooks/skills/actives/voice_of_davkul_skill.nut:4` | structure |
| A1-10, A2-8, A5-8 | minor | ReadMe and comments that don't match the code | `ReadMe.md:18`, `:40`, `:44`, `:75`, `:123`, `:222`, `:229` | slip |

**What is the same as vanilla**, compared in the game with the same random seeds: 600 melee attacks, 600 hits with random values, 1,200 morale checks, and the costs, ranges and direct damage of all skills that vanilla's weapons, shields and tools give, apart from the defects above.

**Measured costs**, MV alone and vanilla, in ms: skills update 0.27 and 0.28, `getHitchance` 0.052 and 0.050, `attackEntity` 15.3 and 14.8 (with its log lines, sounds and effects). The differences are within the noise. With Reforged, a skills update takes about 1 ms and `getHitchance` about 0.4 ms.

**Tested in the game:** `::TimeUnit.Real` can be set to `::TimeUnit.Virtual` and back at runtime, so a wrapper can change the clock of a vanilla function. `asyncCall` to the UI is finished when it returns, including queries that the UI sends back, so a temporary state around it reaches the UI.

## Structural observations

From the reviewers, merged, each checked in the source. They describe today's code, not what to do about it.

- **The hit chance has one function that always limits its result** (`mod_modular_vanilla/hooks/skills/skill.nut:259`). Later changes to the chance have to limit it again and lose what was cut off. Hardened swaps the global maximum around two functions to get a limit per character (`mod_hardened/mod_hardened/api/hooks/skills/skill.nut:35`, `:146`).
- **The `MV_getDamage*` functions roll the dice themselves** (`mod_modular_vanilla/hooks/skills/skill.nut:67-96`), so AI (`getExpectedDamage`) and tooltips can't use them and keep their own calculation. Hooks on them don't reach either. Hardened replaces `::Math.rand` for a moment to change the roll (`mod_hardened/mod_hardened/hooks/skills/skill.nut:119`).
- **Diversion has two functions with the same formula, and the part after a miss is one block** (`mod_modular_vanilla/hooks/skills/skill.nut:101-136`, `:321-416`). Hardened mocks `rand`, `ceil` and `getBlockedTiles` to see the roll for cover (`mod_hardened/mod_hardened/hooks/skills/skill.nut:194`).
- **Current attack and current hit are lists of weak references** (`mod_modular_vanilla/hooks/states/tactical_state.nut:5-35`). How long an entry lives depends on whether each delayed path holds a reference. Entries are never removed during a battle.
- **The Lindwurm's tail switches its skill container with a flag** for the whole duration of `onDamageReceived` (`mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9-12`, `:31-33`). Every function below it that uses `getSkills()` behaves differently inside and outside of a hit.
- **Rules for morale states live in two places:** MV's list of forbidden states, and vanilla's fixed rules in `player.checkMorale` (`scripts/entity/tactical/player.nut:1245`). `MV_isMoraleCheckValid` doesn't look at the list.
- **A rule of an origin is stored by changing the bros' base properties** in `onInit` and `onHired` (`mod_modular_vanilla/hooks/scenarios/world/anatomists_scenario.nut:3-16`), so every way in which bros are created, loaded or reset has to be covered.
- **`checkMorale` leaves things to the skills update that vanilla did directly** (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:932-938`, `:957-967`). That update does nothing while another one runs, and skips the zone of control while the actor moves.
- **The conversion of the actives is written by hand in each file**, with four different ways to keep a minimum (`mod_modular_vanilla/hooks/skills/actives/stab.nut:8`, `mod_modular_vanilla/hooks/skills/actives/hook.nut:8`, `mod_modular_vanilla/hooks/skills/actives/estoc_stab_skill.nut:8`, `mod_modular_vanilla/hooks/skills/actives/footwork.nut:11`). Whether the result equals vanilla depends on the base value in another file.
- **Whole functions are copied for small changes:** 11 functions in actives for the clock, 5 of them also for a delay. Changes from vanilla inside such copies aren't always marked, so an intended change and a copying mistake look the same.

- **The cost preview runs real skills updates on the real actor** (`mod_modular_vanilla/hooks/skills/skill_container.nut:10-41`) and blocks single side effects: setters of the actor (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:9-43`) and `collectGarbage`. `removeSelf`, `SkillsToAdd` and reads of the current properties aren't covered. If a skill throws during such an update, the setters stay blocked. Reforged has its own workarounds (`mod_reforged/mod_reforged/hitchance_overlay.nut:427-440`, `:606-608`).
- **MV's preview lies on top of MSU's own one:** both hook the same functions, both swap `JSHandle`, and MV resets MSU's flag (`mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:105-171`). Its state is a few public fields of the actor, which are cleared before the original reset runs.
- **Whether a turn has changed is inferred from `TurnPosition`** in three hooks (`mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:69-101`), because vanilla's functions return nothing. Hardened does the same (`mod_hardened/mod_hardened/api/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:20-43`).
- **The spawn event for origins is a delayed call in the game's shared event queue** (`mod_modular_vanilla/hooks/native/World.nut:12-15`). In that time the entity can die, and vanilla can empty the queue.
- **Base items work by swapping functions for a moment:** `randomizeValues` during `create`, `onEquip` of a parent class and `BaseItemScript` during `onEquip` (`mod_modular_vanilla/hooks/items/item.nut:58-153`). The review found no wrong result for weapons, armor, helmets and shields, also when loading, and in the game with a base item that has a parent class of its own. All items are randomized after `create`, so a hook on `create` can't set final values.
- **Fixes sit in the class where the bug was noticed, not at its cause:** the missing name of named items is fixed in two items, and two more have the same bug (`mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5`).

## Report

Hand back the complete report with `SubagentHandback`. No introduction, no praise.

1. **Answer** in a few sentences: is an entirely new architecture significantly superior? "Yes" needs "replace" at least for attack and damage.
2. **Verdict per subsystem:** a table with keep, improve in place, or replace, and the main reason.
3. **Test cases:** for each, today, improved in place, proposal, with code sketches and `path:line`. Say what works today without any change.
4. **Proposals:** for each "replace", the target design, a code sketch of its central part that respects how Modern Hooks and MSU work, why improving in place can't bring the same, how it behaves with several mods, performance, risks, and an order of steps. For each "improve in place", the concrete changes.
5. **Replacements that can become wrappers,** whatever the verdict: function, how, why it behaves the same.
6. **Candidates for MSU:** features of MV, today's or proposed, that fit better into MSU. MSU is widely used and sensitive: never a breaking change, but old functions can be deprecated if they keep working. For each: benefit, what MSU already has (e.g. its own preview, `callSkillsFunction`), how to add it without breaking anything, what would be deprecated, what could go wrong, and what to test. Mark features that aren't proven stable in MV yet as "not yet".
7. **Rejected ideas** and why.
8. **Open questions** that only the game or the user can settle.
9. **Bugs you came across by chance**, in MV, vanilla, MSU, Reforged or Hardened, unless they are listed under "Verified defects": one or two lines each with `path:line`, what goes wrong and when. Don't hunt for them.
10. **Coverage:** what you read in full, what you skimmed.
