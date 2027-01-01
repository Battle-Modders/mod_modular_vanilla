# Findings: review of mod_modular_vanilla

Sections by severity, entries numbered, referred to by ID. Status of each: **reproduced** (in the game), **confirmed in source** or **plausible**. Cause: slip, or structure (it follows from how MV is built).

## Baseline

Frozen on 2026-12-31, fixed for the whole review.

| Repo | Commit | Branch | Folder |
|---|---|---|---|
| mod_modular_vanilla | `e817d78` | `review/2027-01`, from `development` | `src\mod_modular_vanilla` |
| mod_msu | `22679bd0` | development | `src\mod_msu` |
| mod_modern_hooks | `4557ad8` | main | `src\mod_modern_hooks` |
| mod_reforged (uses MV) | `628b255b8` | development | `src\mod_reforged` |
| mod_hardened (uses MV) | `156e0698` | origin/develop | `src\mod_hardened` |
| vanilla_battle_brothers | `0e5279e7` | main | read in place |

## How to read the IDs

`A1-` to `A5-`: found by the Claude reviewer of that slice. `G1-` to `G5-`: found only by the agy reviewer (Gemini 4 Neon, high) of slice A1 to A5. `S3-`: found by the main session in session 3. "Both" means that both found it independently. The IDs of agy's own reports differ: see "agy's IDs" in `status.md`.

## Coverage

| Slice | Files | Claude | agy | Status |
|---|---|---|---|---|
| A1 Attack | 4 | 10 candidates | 12 | verified |
| A2 Damage, injuries, morale, movement | 14 | 8 candidates | 9 | verified |
| A3 Affordability preview and turn bar | 3, parts of 2 | 5 candidates | 7 | verified |
| A4 Actives | 87 | 4 candidates | 7 | verified |
| A5 Items, world, framework | 26 | 8 candidates | 12 | verified |

**51 findings: 1 critical, 8 major, 42 minor.** Of these, 30 come from session 1 (A1, A2, A4: 5 major, 25 minor), 20 from session 2 (A3, A5: 1 critical, 2 major, 17 minor) and 1 from session 3 (S3-1, major, found while checking the architecture reviews). Game runs: blocks 1 to 3, outputs in `runs/`, tests in `tests/`.

## What is the same as vanilla

Measured with the same random seeds, with MV and without it, both with MSU and Modern Hooks (`runs/b1-facts-mv-2.txt`, `runs/b1-facts-vanilla-1.txt`, compared with `tools/compare_facts.py`):
- **Melee attacks:** 600 attacks with 6 weapons against a shield: same hits, hitpoint and armor damage, fatigue, morale and injuries.
- **Damage received:** 600 hits with random values, half of them with damage reductions: same results.
- **Morale checks:** 1,200 checks (-2, -1, 0, +1, with and without a reroll): same results.
- **Ranged attacks:** same hits as long as the chance stays below the limit (see A1-4).
- **Costs, ranges and direct damage of all skills of all weapons, shields and tools**, with and without masteries: 2,272 of 2,274 lines are the same, the other two are A4-1. Five converted skills weren't measured: the three ghost skills and the two reload skills.

Costs in the game (ms, three rounds, MV / vanilla): skills update 0.27 / 0.28, `getHitchance` 0.052 / 0.050, `attackEntity` 15.3 / 14.8. The differences are within the noise.

## Critical

### G5-3 The game crashes when an origin uses the tile of an entity that died right after it was spawned
- Status: **reproduced**. agy; Claude notes the missing check as a structural problem. Cause: structure
- Where: `mod_modular_vanilla/hooks/native/World.nut:1-4`, `:12-15`
- MV calls `MV_onWorldEntitySpawned` 1 ms after the spawn and doesn't check whether the entity is still alive. Reading the tile of a dead entity is a critical exception: the game closes, and no script can catch it.
- Vanilla kills new entities at once in normal play: `settlement.buildAttachedLocation` spawns a harbor, and calls `die()` if `onBuild` fails (`scripts/entity/world/settlement.nut:1105-1122`), once per tile it tries. Parties can die at once too (`scripts/factions/faction.nut:668`).
- Measured with MV alone: 1 of 7 new campaigns (seed RV6271) handed over 333 dead harbors, the other 6 none.
- Affected mod: Reforged's Old Swordmaster uses the tile of every location that isn't unique (`mod_reforged/scripts/scenarios/world/rf_old_swordmaster_scenario.nut:218-221`). Reproduced with Reforged by spawning a harbor and killing it at once: crash in line 221 of that file, called from `mod_modular_vanilla/hooks/native/World.nut:3`. A living harbor in the same campaign is fine.
- Not shown: a crash while a campaign with Reforged is created. 8 seeds started without one; these runs didn't count dead harbors, and Reforged creates other maps.
- Since when: in 0.9.4 the event was delayed only while a campaign is created, since `41c4280` always. Reforged's origin uses the tile since `61587a37c`, which no release tag contains.
- **Fixed** on `development` in `e8ed0bf` (not in the frozen baseline): the callback returns if `!_entity.isAlive()`. Tested with Reforged's Old Swordmaster, no crash (`runs/fix-g5-3.txt`).

## Major

### A4-1 Footwork and Rotation cost 1 Action Point instead of 2 with the Goblin Grunt potion
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/actives/footwork.nut:11`, `mod_modular_vanilla/hooks/skills/actives/rotation.nut:11`
- Vanilla sets the cost to 2 (`scripts/skills/actives/footwork.nut:132`), the base cost is 3. MV subtracts 2 from 3. It should subtract 1. Measured: 1 with MV, 2 in vanilla, for both skills.
- The check also sits inside `if (IsFleetfooted)`, unlike in vanilla. That only matters if a mod switches the property off.

### G2-2 Anatomists start the first battle after loading a save Confident
- Status: **reproduced**. agy; A2-7 has the same cause. Cause: structure
- Where: `mod_modular_vanilla/hooks/scenarios/world/anatomists_scenario.nut:3`
- The origin forbids Confident. MV stores that in the bros' **base** properties in `onInit`, but doesn't update their skills. On load, `onInit` runs after the bros' last update, so their current properties don't have the ban. At the start of a battle, `onCombatStarted` runs before the next update (`scripts/entity/tactical/player.nut:764`), so mood, Determined and similar make them Confident.
- Measured after saving and loading, with good mood and Determined: 3 of 3 bros Confident with MV, 0 of 3 in vanilla; forbidden states: 2 entries in the base properties, 0 in the current ones.
- A new campaign has the same order (`scripts/states/world_state.nut:1109`), not tested. Anything that updates a bro's skills before the battle hides the bug, e.g. changing its equipment.

### G2-1 A lifted ban on a morale state still blocks a bro's morale checks
- Status: **reproduced**. agy. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/player.nut:113`, missing hook on `checkMorale`
- MV turned vanilla's four fixed rules (Insecure, Anatomists, Ancient Priest potion, Oath of Valor) into `MV_ForbiddenMoraleStates`, so that mods can lift them. But `player.checkMorale` still has the same four rules (`scripts/entity/tactical/player.nut:1245-1263`), so a check can never reach the state.
- Real case: Reforged's Banshee potion "counters all effects that prevent reaching Confident" (`mod_reforged/scripts/skills/effects/rf_banshee_potion_effect.nut:47`). It is an Anatomists potion, and with that origin it doesn't work for morale checks.
- Measured with an Insecure bro and the ban lifted: 0 of 30 checks made him Confident, while `setMoraleState` did.

### A5-1 Armor, helmets and dogs can't be changed in the battle preparation of scenarios
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/ui/screens/character/character_screen.nut:4`
- Scenarios from the main menu with an open stash (16 files, e.g. Line Battle) show the character screen before the battle, so that the player can equip the bros. MV only checks that the tactical state exists, which is already true then. Vanilla checks for the mode `Ground` (`scripts/ui/screens/character/character_screen.nut:2158`), and the preparation has a mode of its own (`scripts/states/tactical_state.nut:733-736`).
- Measured in that mode: a hood is refused with MV and allowed in vanilla; a sword is allowed in both. Campaigns don't use this mode.
- Fix: check `this.m.InventoryMode == ::Const.CharacterScreen.InventoryMode.Ground`.

### A5-2 `MV_onLocationEntered` isn't called on the first visit to locations with an event
- Status: **reproduced**. Claude; agy found the same cause for settlements. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/world/location.nut:8`
- MV calls the event only if `onEnter` returns true. Vanilla returns false when it opens the location's own event, or runs the callback of a contract (`scripts/entity/world/location.nut:319-337`). The location is entered all the same. 20 location files have such an event, e.g. the Black Monolith. The Stone Pillars (Kraken) never trigger MV's event, because they count as unvisited each time (`scripts/entity/world/locations/legendary/kraken_cult_location.nut:23`).
- Measured: 0 calls on the first visit, 1 on the second, 0 with a contract callback. The ReadMe promises a call "whenever the player enters a location". Reforged and Hardened don't use the event yet.

### S3-1 Named items skip the `addSkill` of their base item
- Status: **reproduced** with Reforged (`runs/b3-reforged-1.txt`). Main session. Cause: structure
- Where: `mod_modular_vanilla/hooks/items/item.nut:145`
- MV runs the base item's `onEquip` with the named item as `this`, so `this.addSkill` is the named item's. Whatever the base item does in its own `addSkill` is lost, without an error.
- Real case: Reforged's heavy crossbow makes reloading 1 Action Point more expensive there (`mod_reforged/mod_reforged/hooks/items/weapons/heavy_crossbow.nut:21-29`), and its named crossbow has the heavy crossbow as base item. Measured: reloading costs 5 Action Points with the heavy crossbow, 4 with the named one.
- The slice reviews found no wrong result for base items, because they only compared which skills are added.
- Fix: use the base item's `addSkill` during the call, see "Base items" in `architecture.md`.

### A1-1 `attackEntity` ignores vanilla's `HitChanceOnDiversion` and `DamageTotalOnDiversionMult`
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:530-534`
- Vanilla has both as character properties (`scripts/config/character.nut:861`, `:876`) and uses them in the attack (`scripts/skills/skill.nut:1396-1397`). MV uses its own global constants (`mod_modular_vanilla/hooks/config/character.nut:16-17`), so a mod that changes the properties has no effect, without an error.
- Measured with +40 instead of -15: chance 33 with MV, 88 in vanilla. Reforged and Hardened don't change these properties.

### A1-3 Hooking `MV_getDiversionChance` changes the displayed chance, but not the attack
- Status: **reproduced**. Claude; agy names it as a structural problem. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:101`, `:125-136`
- The comment calls it part of the modularization of `attackEntity`, but only `MV_getHitchance` uses it. The real roll is in `MV_getDiversionTarget`, with its own copy of the formula.
- Measured with a hook that returns 0: the shown chance rises from 8 to 35, and 139 of 200 shots still go astray.
- To keep when fixing it: the display counts only visible blockers, the attack counts all, as in vanilla.

## Minor

Sorted by likely effect in the game, then by effect on other mods.

### A3-1 A bro who was alone in the turn order for a round gets no turn start in the next one
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:69-77`, `:40`
- MV forgets who is in the first slot only if `TurnPosition` has changed. It stays 0 when the first actor of a round is the only one left in it, e.g. after killing a large Ifrit: the small ones only join in the next round. If the same bro is first again, MV takes this for a second call and skips `onTurnStart`.
- Measured: no turn start and fatigue still 40 with MV; a turn start and fatigue 25 in vanilla. Effects that end or reset at the start of the turn stay, and a fleeing bro gets no check to rally.
- agy rated it major; minor because it takes a rare situation.
- Fix: always clear `__MV_FirstSlotEntityID` in `initNextRound`.

### A3-2 Moving the camera or clicking an invalid target ends the preview, while the skill stays selected
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/states/tactical_state.nut:42-54`
- MV resets the preview before vanilla decides whether the action starts at all (`scripts/states/tactical_state.nut:1521`, `:1559`, `:1595`). Measured after an invalid click with a skill for 4 of 9 Action Points: the preview says 9 left with MV, 5 in vanilla. The tooltips then show other skills as affordable that won't be.
- It also happens with MSU's setting `ExpandedSkillTooltips` off, where MV's preview isn't used at all.
- Pull request #118 fixes this for movement, but not for skills.

### G3-4 While a preview is shown, the real properties are partly calculated from the previewed ones
- Status: **reproduced**. agy. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22`, `:34-41`
- MV calculates the preview with one skills update and goes back with a second one. Skills that read the actor's current properties during that second update still see the previewed values, e.g. Dodge (`scripts/skills/effects/dodge_effect.nut:46`).
- Measured with Dodge and an effect that previews 100 less initiative: melee defense 34 before, 19 while the skill is selected, 34 after canceling. It needs a mod whose skill changes such a property in the preview. agy names Reforged's dislocated jaw together with Captain (by reading).
- agy rated it major; minor because the next normal update corrects it.

### G3-3 A skill that removes itself during a preview is gone for good
- Status: **reproduced**. agy; Claude names it as a structural problem. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22`, `:99-103`
- MV skips `collectGarbage` during a preview, but `removeSelf` still marks the skill, and the next normal update removes it. Measured with an effect that previews immunity to Daze: the bro is no longer dazed after selecting a skill and canceling.
- Reforged works around it: it remembers all skills that weren't garbage and restores them (`mod_reforged/mod_reforged/hitchance_overlay.nut:606-608`).

### G3-7 Nested previews end the outer one
- Status: **reproduced**. agy; Claude lists a part of it as code quality. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:17-19`, `:34-41`
- `MV_runBetweenPreviewUpdates` always goes back to the real state at its end, also inside another one. MV's own `getCostString` uses it. Measured inside such a function: the cost is 1 as previewed, and 4 after a call of `getCostString`.

### G3-6 The game crashes if another JS call runs while MV has swapped the `JSHandle`
- Status: **reproduced**. agy. Cause: slip, copied from MSU
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:14-22`
- The stand-in calls the native function with itself as the object instead of the real handle. Only `updateCostsPreview` is caught before that. Measured with `flashProgressbars`: critical exception. It needs a mod that calls another function of the turn bar during `setActiveEntityCostsPreview`. MSU has the same mistake.

### A3-4 The selected action isn't canceled if its skill disappears while `ExpandedSkillTooltips` is off
- Status: **reproduced**. Claude. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:8-15`
- MV's fix asks `isPreviewing()`, which is always false with the setting off, and also after A3-2. Measured after the weapon is gone: canceled with the setting on; with it off still selected, as in vanilla. Needs a mod that swaps items by hotkey.

### A3-5 A previewed value below 0 Action Points is shown as full Action Points
- Status: **reproduced**. Claude. Cause: slip
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:137-140`
- If a skill lowers the preview to -1 in `onCostsPreview`, MV shows 9 of 9. Previewed fatigue below 0 isn't limited at all. No skill in Reforged or Hardened goes below 0 today.

### A5-3 The fix for named weapons without a name misses the Executioner's Sword and the buckler
- Status: **reproduced**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5`, `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut:5`; the same vanilla bug is in `scripts/items/weapons/named/named_exesword.nut:42` and `scripts/items/shields/named/named_buckler_shield.nut:34`
- Measured with all 64 named weapons and shields on an enemy: these two have no name with MV; in vanilla the estoc and the poleaxe don't either. Champions can carry the sword. With Reforged, both get their name through the base item.

### A5-6 `MV_onWorldEntitySpawned` isn't called for the battlefield that vanilla spawns after a battle
- Status: **reproduced**, for the lost event. Claude. Cause: structure
- Where: `mod_modular_vanilla/hooks/native/World.nut:12-15`
- Vanilla spawns the battlefield in `onCombatFinished` (`scripts/states/world_state.nut:1563`), and the tactical state then clears all scheduled events (`scripts/states/tactical_state.nut:277`). Measured: an event scheduled at that moment never runs. Battlefields have no loot, so Reforged's origin isn't affected.

### G5-2 `MV_onLocationEntered` runs before a settlement is brought up to date
- Status: **reproduced**. agy. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/world/location.nut:5`
- The hook is only on `location`. `settlement.onEnter` calls that function first, and then updates situations, roster and shops (`scripts/entity/world/settlement.nut:1853-1862`). Measured order: event, `updateSituations`, `updateRoster`, `updateShop`. An origin sees old data, and its changes can be overwritten.

### G5-4 The first call of `MV_getHireableCharacterBackgrounds` changes the random numbers of the campaign seed
- Status: **reproduced**. agy. Cause: structure
- Where: `mod_modular_vanilla/hooks/config/character_backgrounds.nut:14-31`
- To build its list, the function creates every object under `scripts/entity/world`, and many of them roll random numbers. Measured after setting the same seed: another first roll when the list is built than when it exists already. So an origin that calls it in `onSpawnAssets`, as the ReadMe suggests, gets another start with the same seed in the second campaign of a session. Reforged's Random Solo and Random Trio do that (`mod_reforged/scripts/scenarios/world/rf_random_solo.nut:27`).

### A5-4 `setStartValuesEx` throws when a trait isn't added
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/player.nut:93-96`, `:52`
- Vanilla checks `getContainer() != null` before `addTitle()` (`scripts/entity/tactical/player.nut:1999`), and compares each roll with all traits chosen so far. MV does neither. Measured with one trait listed many times in `::Const.CharacterTraits`: an error after 5 bros, none in 40 in vanilla. Needs a mod that lists a trait twice or refuses one.

### A5-5 The goblin on an allied wolf and the wolf's wound aren't flipped
- Status: **reproduced**. Both. Cause: slip. **Decided by the user on 2026-12-31:** the whole character, goblin, wolf and wound, faces left when it isn't allied with the player and right when it is.
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/goblin_wolfrider.nut:22-24`
- MV flips only `wolf`, `wolf_head` and `wolf_armor`. Measured on an allied rider: the goblin faces left on a wolf that faces right, and the wound isn't flipped.
- Fix: flip these as well: `injury_body` (the wolf's wound), `body`, `armor`, `head`, `injury`, `helmet`, `helmet_damage`, `body_blood`. Wolfriders carry a spear or a falchion, so the `quiver` only matters for mods that give them a bow. Vanilla already turns the weapon, the shield and the status icons (`scripts/entity/tactical/actor.nut:2151-2162`). The fix isn't tested: check it with a screenshot, also the mirrored offsets.
- Picture: `runs/b2-wolfriders-mv-left-vanilla-right.png`, with MV on the left and vanilla on the right; the allied rider is the lower one.

### G5-11 Named weapons lose a category text of their own
- Status: **reproduced**. agy. Cause: slip
- Where: `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:45`
- MV rebuilds the text also when there is no base item. Measured: "Review Blade, One-Handed" becomes "Sword, One-Handed". Vanilla's texts stay the same; it affects named weapons of mods.
- Also, by reading: the flag `Named` is missing while hooks on `setValuesBeforeRandomize` of a subclass run, because it is restored afterwards (`mod_modular_vanilla/hooks/items/item.nut:82-87`).

### A5-7 The bucket `QueueBucket.Late` is never run
- Status: **confirmed in source**. Both. Cause: slip
- Where: `scripts/!mods_preload/mod_modular_vanilla.nut:9`. It is declared, but no `queue` runs it. Nothing uses it today; a hook pushed to it would never run, without an error.

### A5-8 More texts that don't match the code
- Status: **confirmed**. Both. Cause: slip
- `ReadMe.md:18`: `:Const` instead of `::Const`.
- `ReadMe.md:23`: entries must be added before `AfterHooks`; the comment in `mod_modular_vanilla/hooks/config/character_backgrounds.nut:4` says before `FirstWorldInit`. What counts is the first call of the getter.
- `ReadMe.md:222`: `named_helmet` is missing in the list of classes with `getBaseItemFields`.
- `ReadMe.md:229`: names strength events in `skill_container`, which don't exist.

### A1-4 Diverted shots of good archers lose up to 15 points of hit chance
- Status: **reproduced**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:528-532`. Vanilla subtracts 15 first and limits to 95 afterwards (`scripts/skills/skill.nut:1391-1403`), MV limits first. Measured with a very high skill: 80 with MV, 95 in vanilla. It affects every diverted or stray shot with more than 95 before the limit.

### A2-3 MV's fix for head hits on a Lindwurm's tail isn't marked as a vanilla fix
- Status: **reproduced**. Both. Cause: slip. **Decided by the user on 2026-12-31:** the tail has no head, so these hits are body hits. MV's behavior is right and stays; it has to be marked as a `VanillaFix`, and the vanilla bug has to be reported.
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:26`, no comment; missing in the wiki's list of vanilla fixes too.
- Vanilla changes the body part to Body, but keeps the multiplier of the head (`scripts/entity/tactical/enemies/lindwurm_tail.nut:194`, `:226`). Measured: 150 damage in vanilla, 100 with MV.
- Why it is a vanilla bug: all other units without a head get normal body damage. Ifrits (`scripts/entity/tactical/enemies/sand_golem.nut:80`, `:307`), small Schrats, Kraken tentacles, spider eggs, the phylactery, the donkey and the catapult change the part and have `IsImmuneToHeadshots`, which resets the multiplier in `scripts/entity/tactical/actor.nut:1489-1492`. Headless Fallen Heroes set both directly (`scripts/entity/tactical/enemies/zombie_knight.nut:21-22`). The tail has the same flag (`scripts/entity/tactical/enemies/lindwurm_tail.nut:502`), but its own `onDamageReceived` never checks it, and its properties come from the body, which doesn't have the flag.
- Drafts for the bug report and the comment: `vanilla-bug-reports.md`.

### A2-4 An enemy that starts to flee while it is pushed keeps its zone of control
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/actor.nut:957-967`. Vanilla removes the zone of control directly in `checkMorale` (`scripts/entity/tactical/actor.nut:3027-3029`). MV removed that line and relies on a skills update, which doesn't touch the zone while the actor is moving (`scripts/entity/tactical/actor.nut:1920`). Measured after a push: fleeing, zone of control still there with MV, gone in vanilla. Archers next to it stay blocked until its next update.

### A1-6 A thrown spear that is diverted to a shield bearer deals full damage instead of 75%
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:518-534`. The damage multiplier sits in the branch for skills that use a hit chance; against shields Throw Spear doesn't. Measured: 40 with MV, 30 in vanilla.

### A1-5 The exception for a skill or defense of -100 and below is gone
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:259`, `:536-539`. Vanilla then doesn't apply the 5-95 limits (`scripts/skills/skill.nut:1400`). Measured with a melee skill of -200: 51 of 1,000 attacks hit with MV, none in vanilla. The tutorial's first battle uses such values for both leaders (`scripts/contracts/contracts/tutorial_contract.nut:223`).

### A4-2 The second attack of Assault is logged as "Assault" instead of "Strike"
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/actives/assault_skill.nut:23`. MV resets the name right after `onUse`, before the delayed second attack. Reset it there only if `!this.m.IsSecondAttack`.

### A1-9 A hidden attacker no longer plays its attack move
- Status: **confirmed in source**, its open step settled in the game. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:548-550`. Vanilla calls `onAttacked` first, which reveals the attacker. Measured: the attacker is no longer hidden right after `onAttacked`, so the order matters. Visual only.

### A2-5 A hit on the tail that changes morale updates the body twice and the tail not at all
- Status: **reproduced**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9-12`, `mod_modular_vanilla/hooks/entity/tactical/actor.nut:721`. During the hit, the tail's `getSkills()` returns the body's container, also for the tail's own `setMoraleState`. Measured when the Lindwurm starts to flee: the tail keeps its zone of control with MV, not in vanilla. `MV_onMoraleStateChanged` runs twice for the body's skills (by reading).

### A2-1 `MV_applyInjury` on a Lindwurm's tail puts the injury into the wrong container
- Status: **reproduced**. Claude. Cause: structure
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:9-12`, `mod_modular_vanilla/hooks/entity/tactical/actor.nut:245`. Called after the hit, as Reforged's Mauler does (`mod_reforged/scripts/skills/perks/perk_rf_mauler.nut:59`), the tail's own container gets the injury instead of the body's.

### G1-1 `MV_getCurrentAttackInfo` can return the wrong attack while two projectiles fly
- Status: **reproduced**. agy; Claude names it as a structural problem. Cause: structure
- Where: `mod_modular_vanilla/hooks/states/tactical_state.nut:25`, `mod_modular_vanilla/hooks/skills/skill.nut:470`. It returns the newest attack that is still alive, not the one that is being handled. Measured with two arrows in the air: 4 of 13 hits saw the info of the other attack. Anything that happens during a flight gets the info of that attack too. Reforged already guards against it in one place (`mod_reforged/scripts/skills/effects/rf_whimpering_veil_effect.nut:53`).

### A1-7 The attack info is missing when a projectile hits a shield
- Status: **reproduced**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:358-363`. The table for the delayed `onShieldHit` doesn't hold the attack info, unlike the one for hits (`:284`). Measured: there for 5 of 5 melee hits on a shield, for 0 of 5 arrows.

### G2-4 `checkMorale` returns true although a ban kept the morale state
- Status: **reproduced**. agy; Claude mentions it. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/actor.nut:922-927`, `:728`. In vanilla, `true` after a check with -1 means that morale fell. Reforged's Wail and Terrifying Visage rely on that for a second effect (`mod_reforged/scripts/skills/actives/rf_wail_skill.nut:67`). Actors with a banned state also still make the rolls.

### G1-2 The fatigue fix also rounds away real fractions
- Status: **reproduced**. agy. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:49-50`. One decimal is too coarse: 11 x 0.6375 = 7.01 costs 7 with MV, 8 in vanilla. Of 234 combinations, 3 differ that way; a 4th (25 x 0.6) is the case the fix is for. Vanilla's own multipliers don't reach such values, combinations of several perks can. Three or four decimals would fix only the error that is meant.

### G2-8 The dislocated shoulder limits Action Points too early
- Status: **confirmed in source**. agy; Claude lists it as code quality. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/injury/dislocated_shoulder_injury.nut:18-22`. It ignores `ActionPointsMult` and immunity to injuries, and vanilla's container does the same limit correctly right afterwards (`scripts/skills/skill_container.nut:453`). Needs a mod that raises `ActionPointsMult`. The hook on `onAfterUpdate` can go.

### A1-8 The bonus damage per tile is lost when the skill is removed before the hit
- Status: **reproduced**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:70-73`, `:83-86`. Vanilla uses the distance at the time of the attack (`scripts/skills/skill.nut:1774`). Throw Spear unequips the spear at once. Measured with 50 per tile: 40 damage with MV, 190 in vanilla. Nothing in vanilla, Reforged or Hardened uses `DamageAdditionalWithEachTile`.

### A2-6 The Oath of Camaraderie only counts bros with the trait
- Status: **confirmed in source**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/actor.nut:932-938`, `mod_modular_vanilla/hooks/skills/traits/oath_of_camaraderie_trait.nut:2`. Vanilla also counts enemies and dogs that become Confident. MV's result is the sensible one, but the comment calls the vanilla part "unnecessary" instead of marking a fix.

### A2-7 The ban for Anatomists is added again on every `onInit`
- Status: **reproduced**. Both. Cause: slip, goes away with G2-2
- Where: `mod_modular_vanilla/hooks/scenarios/world/anatomists_scenario.nut:8`. `onInit` also runs on load and whenever a follower is hired (`scripts/states/world/asset_manager.nut:679`). A mod that removes one entry doesn't lift the ban.

### A4-3 Five throw skills no longer return `true` from `onUse`
- Status: **reproduced** (acid flask, daze bomb, smoke bomb). Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:14`, `mod_modular_vanilla/hooks/skills/actives/throw_daze_bomb_skill.nut:14`, `mod_modular_vanilla/hooks/skills/actives/throw_fire_bomb_skill.nut:14`, `mod_modular_vanilla/hooks/skills/actives/throw_holy_water.nut:14`, `mod_modular_vanilla/hooks/skills/actives/throw_smoke_bomb_skill.nut:14`. `skill.use` returns null instead of true. Nothing in vanilla, Reforged or Hardened reads it for these skills.

### A1-2 `MV_onAttackEntityHit` throws without properties and leaves the container busy
- Status: **reproduced**. Both. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:281-282`. The fallback calls `buildPropertiesForUse` on the actor instead of its skill container. Nothing uses the fallback today. Both reviewers rated it major; lowered because it fails loudly and nobody calls it.

### G1-3 `onScheduledTargetHit` throws with vanilla's table
- Status: **confirmed in source**. agy; Claude names it as a structural problem. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:620`. It needs `DefenderProperties`, which vanilla's table doesn't have. Only for mods that call this vanilla function themselves; none in the review does.

### G2-7 Killing a dead Lindwurm tail again throws
- Status: **reproduced**. agy; Claude lists it as code quality. Cause: slip
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:68`. Vanilla returns early for dead actors. No caller is known that does it.

### G4-6 Polearm Mastery lowers the Action Points of Rupture if its base cost is above 5
- Status: **confirmed in source**. agy. Cause: slip
- Where: `mod_modular_vanilla/hooks/skills/actives/rupture.nut:8`. Vanilla's mastery doesn't change them (`scripts/skills/actives/rupture.nut:102`). No effect with the base cost of 5. Reforged overwrites the function to get rid of it (`mod_reforged/mod_reforged/hooks/skills/actives/rupture.nut:17`).

### A4-4 The fix for Voice of Davkul is no longer needed
- Status: **confirmed in source**. Both. Cause: structure
- Where: `mod_modular_vanilla/hooks/skills/actives/voice_of_davkul_skill.nut:4`. Vanilla 1.5.2 has the missing check (`scripts/skills/actives/voice_of_davkul_skill.nut:62`). The file can go.

### A1-10 ReadMe: wrong names in the sections on hit and attack info
- Status: **confirmed**. Both. Cause: slip
- Where: `ReadMe.md:44` (`MV_initHitInfo` doesn't exist), `ReadMe.md:52` (`builtPropertiesForBeingHit`), `ReadMe.md:75` (the heading should be `MV_getCurrentAttackInfo`).

### A2-8 Texts that don't match the code
- Status: **confirmed**. Both, different places. Cause: slip
- `ReadMe.md:40`: `MV_ArmorRemaining` stays 0 for hits with full direct damage (bleeding, falls).
- `ReadMe.md:123`: `MV_calcHitpointsDamageReceived` also needs `MV_ArmorRemaining` and `DamageInflictedArmor`, or it treats the target as unarmored.
- `mod_modular_vanilla/hooks/entity/tactical/player.nut:125`: names `onSpawnPlayer`, the hook is on `onInit`.
- `mod_modular_vanilla/hooks/config/character.nut:48-49`: says a forbidden state "will not be set"; since #72 the nearest allowed state is set.

## Code quality

- `mod_modular_vanilla/hooks/states/tactical_state.nut:5`, `:11`: both lists grow with every attack and hit until the battle ends, and a call outside of an attack walks through all entries. Drop dead entries from the end before each push.
- `mod_modular_vanilla/hooks/skills/skill.nut:513-515`, `:479`, `:252`: unused locals; `getDefense` runs twice per attack because of one of them.
- `mod_modular_vanilla/hooks/skills/skill.nut:536-539`, `mod_modular_vanilla/hooks/entity/tactical/actor.nut:679-693`, `:833-861`, `:932-938`, `:957-988`, `mod_modular_vanilla/hooks/entity/tactical/player.nut:115-151`: about 100 lines of commented-out vanilla code, some with wrong comments (A2-4, A2-6).
- `mod_modular_vanilla/hooks/skills/skill.nut:327`, `:350`, `:355`: the same condition three times.
- `mod_modular_vanilla/hooks/skills/skill.nut:127`: builds the properties before it checks whether anything is in the way.
- `mod_modular_vanilla/hooks/skills/skill.nut:678`: the comment says "return the new value", it is a multiplier.
- `mod_modular_vanilla/hooks/entity/tactical/actor.nut:913`: `Ignore` and `COUNT` are in the list of morale states; only later limits make the result right.
- `mod_modular_vanilla/hooks/skills/actives/geomancy_once_skill.nut:5`, `mod_modular_vanilla/hooks/entity/tactical/enemies/lindwurm_tail.nut:15`: take `__original` without calling it. Use `@()`.
- `mod_modular_vanilla/hooks/skills/actives/shoot_bolt.nut:27`, `mod_modular_vanilla/hooks/skills/actives/shoot_stake.nut:17`: the `softReset` wrappers drop the return value.
- `mod_modular_vanilla/hooks/skills/actives/stab.nut:8` and `mod_modular_vanilla/hooks/skills/actives/estoc_stab_skill.nut:8`: dagger skills partly check for a minimum of 1 Action Point and partly don't.

- `mod_modular_vanilla/hooks/skills/actives/hail_skill.nut:29`, the same in `cascade_skill.nut`: while no entity is active, the three attacks happen at once instead of delayed as in vanilla (`scripts/skills/actives/hail_skill.nut:88`), and the comment doesn't mention it. No case is known where that happens.
- `mod_modular_vanilla/hooks/items/item.nut:36-52`: dead code. MSU replaces `clearSkills` later with the same fix (`mod_msu/msu/hooks/items/item.nut:79`).
- `mod_modular_vanilla/hooks/items/item.nut:125`: an item directly below `item` with a `BaseItemScript` throws "empty array" on `onEquip`. Such an item isn't a named item, so at most a clearer error.
- `mod_modular_vanilla/hooks/entity/tactical/actor.nut:71`: `resetPreview` runs a full skills update even if nothing is previewed, also at every turn end and wait of NPCs.
- `mod_modular_vanilla/hooks/config/character_backgrounds.nut:28`: creates everything under `scripts/entity/world`; `settlements` and `attached_location` would do.
- `mod_modular_vanilla/hooks/tools/weak_table_ref.nut`, `ui/mods/mod_modular_vanilla/css_hooks/ui/control/paperdoll_item.css`: empty files. `::ModularVanilla.HooksHelper` and `::ModularVanilla.Const` are empty tables that nothing uses.
- `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:16`: `StaminaModifier` is in the list twice.
- `mod_modular_vanilla/hooks/factions/actions/build_goblin_camp_action.nut:4`: vanilla skips three arguments, not two.
- `mod_modular_vanilla/hooks/entity/tactical/actor.nut:1044`, `:1046` and line 5 of the turn bar file: the function is called `onEntityEnteredFirstSlotFully`.

## Replacements that could be wrappers

All 113 replaced functions are in `leads/replaced.tsv`. Session 3 went through them again: the final list, with the 81 conversions, `getFatigueCost` and `setMoraleState`, is in `architecture.md`. **Decided by the user on 2026-12-31:** copies are fine, and no wrapper swaps global values such as `::TimeUnit`. So the first two points below are not to be done. From the slice reviews:
- **Clock only** (`corpse_explosion_skill.onUse`, `fire_mortar_skill.onUse` and `updateImpact`, `geomancy_once_skill.updateTiles`, `lightning_storm_skill.updateImpact` and `onImpact`): point `::TimeUnit.Real` to `::TimeUnit.Virtual` while `__original` runs. Tested: the table can be written to and restored.
- **The five `throw_*` skills:** the same, if the delay of 200 ms may stay. agy suggests swapping `spawnProjectileEffect` and `scheduleEvent` as well to keep MV's delay; not tested.
- **`lindwurm_tail.getSkills`:** return the body's skills while the flag is set, otherwise `__original()`. It doesn't solve A2-1 and A2-5.
- **`dislocated_shoulder_injury.onUpdate`:** save the Action Points, call `__original`, restore them.
- **`voice_of_davkul_skill.onUse`:** not needed at all (A4-4).

- **`named_estoc.onEquip`, `named_poleaxe.onEquip`:** call `this.named_weapon.onEquip()`, then `__original()` with `this.weapon.onEquip` switched off for a moment. One hook for all named items would also solve A5-3. Not tested.
- **`tactical_entity_manager.update`:** possible by moving `LastIdleSound` around `__original`, but harder to read than the copy.
- **`item.clearSkills`:** not needed at all, MSU has the fix.

## Bugs elsewhere (vanilla, MSU, Reforged, Hardened)

Found by chance, checked in the source unless marked. MV causes none of them.

**Vanilla**
- `scripts/skills/skill.nut:1626`: the arena never plays its "big miss" sounds. MV copies it (`mod_modular_vanilla/hooks/skills/skill.nut:408`).
- `scripts/skills/actives/assault_skill.nut:142`: `this._skill` doesn't exist. Assault on a staggered target throws if the attack isn't shown or it isn't the user's turn.
- `scripts/skills/actives/assault_skill.nut:113-137`, plausible: if the first hit kills the target, the skill never stops being busy. The second attack doesn't check whether the user is alive either.
- `scripts/skills/actives/corpse_explosion_skill.nut:129-138`, by reading: the log says "corpse" for a flesh cradle, because it is destroyed just before the check. MV copies it.
- `scripts/ai/tactical/behavior.nut:295`: looks for stunned and sleeping on the attacker instead of the target.
- `scripts/config/character_injuries.nut:290`: `BurningAndPiercingBody` contains the burning injuries twice.
- `scripts/entity/tactical/actor.nut:3006`: enemies count for the Oath of Camaraderie (MV fixes it, A2-6).
- `scripts/entity/tactical/enemies/lindwurm_tail.nut:502`: the tail's immunity to headshots never works, so head hits deal 1.5 times the damage. MV fixes it (A2-3). To be reported, draft in `vanilla-bug-reports.md`.
- `scripts/entity/tactical/actor.nut:1632`, by reading: hits that the Ifrit potion absorbs completely still run the effects of a real hit. MV avoids it.
- `scripts/entity/tactical/human.nut:651`: `onDamageReceived` of humans returns nothing, while `actor` returns the damage (seen in the game).
- `scripts/skills/actives/gore_skill.nut:105`: sets `MaxRange` outright in `onUpdate`, which undoes earlier changes.
- `scripts/skills/effects/stunned_effect.nut:64`, `scripts/skills/effects/dazed_effect.nut:82`: missing brackets around `?:`. A passed 50% roll to resist is replaced by a 33% roll, so about 17% instead of 50%.
- `scripts/skills/effects/horrified_effect.nut:33`: `this.actor` doesn't exist; throws when a visible actor resists.
- `scripts/entity/tactical/actor.nut:1131`: `this.isHiddenToPlayer` without the call brackets is always true, so all idle sounds play at a third of their volume.
- `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:622`: `findEntityById` reads `this._entityId`, which doesn't exist. Nothing calls it.
- `scripts/items/weapons/named/named_exesword.nut:42`, `scripts/items/shields/named/named_buckler_shield.nut:34`: no name on an enemy (A5-3).
- `scripts/skills/skill.nut:1452-1496`: the log shows the result before the reroll from `RerollDefenseChance` (the Lucky trait). If the reroll turns a hit into a miss, the log still says that the attack hits. MV copies it (`mod_modular_vanilla/hooks/skills/skill.nut:554`, `:562`). **Decided by the user:** report it and fix it in MV. Draft in `vanilla-bug-reports.md`. By reading.
- `scripts/skills/skill.nut:733-781`: `getExpectedDamage`, which the AI uses to choose targets, ignores everything that changes damage in `onBeforeDamageReceived`, e.g. Nimble, Battle Forged and the resistances of skeletons, and also `DamageMinimum` and the flat damage reductions. MV doesn't change it today. **Decided by the user:** report it and fix it in MV. Draft in `vanilla-bug-reports.md`. By reading.
- `scripts/skills/skill.nut:715`: `AdditionalActionPointCost` is paid twice, because `getActionPointCost` already contains it (`:327`). Goblin Wolfriders (`scripts/entity/tactical/enemies/goblin_wolfrider.nut:77`) pay 1 Action Point more per skill than the check assumes.
- `scripts/states/tactical_state.nut:1253`: renewing fire, smoke or miasma on a tile adds the current round twice. In round 5, renewed fire ends in round 12 instead of 7.
- `scripts/entity/tactical/enemies/lindwurm.nut:238`: `checkMorale` returns nothing.
- `scripts/items/shields/named/named_shield.nut:56`, `:111`: the same `onEquip` twice, harmless.
- `scripts/items/weapons/oriental/handgonne.nut:85`, `:101` and `scripts/items/weapons/heavy_crossbow.nut:67`, `:83`, also their named versions: `onCombatFinished` is there twice. The second one wins and doesn't update the image of the loaded weapon.

**MSU**
- `mod_msu/msu/hooks/skills/skill_container.nut:35`: every skill event clears the busy state, also the one right after `onUse`. Delayed attacks such as Cascade are therefore not protected by `setBusy(true)`.
- `mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:12`: the same mistake as G3-6.
- `mod_msu/msu/hooks/skills/skill.nut:503`, `:521`: the preview saves skill fields and character properties in one table. If a field and a property have the same name, the skill's field gets the property's value back. By reading.
- `mod_msu/msu/hooks/states/tactical_state.nut:2-12`: ends MSU's own preview also when the action doesn't start, like A3-2.

**Reforged**
- `mod_reforged/scripts/skills/perks/perk_rf_mauler.nut:78`: `!x != null` is always true. No effect with the default value.
- `mod_reforged/scripts/skills/effects/rf_banshee_potion_effect.nut:44`: adds a fixed 50 instead of `m.RerollMoraleChance`, which the tooltip shows. No effect with the default value.
- `mod_reforged/mod_reforged/inherit_helper.nut:54`: the slung bombs don't return `true` from `onUse`, like A4-3.
- `mod_reforged/scripts/scenarios/world/rf_old_swordmaster_scenario.nut:218`: uses the tile without checking whether the entity is alive, see G5-3. Best fixed in MV.

**Hardened**
- `mod_hardened/mod_hardened/api/hooks/skills/skill.nut:278`: `HD_isWeaponSkill` uses `_skill`, which doesn't exist there. Nothing calls it.
- `mod_hardened/mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut:27`, by reading: the mock of `MV_applyInjury` is only removed in `onTargetHit`. If the attacker dies during the hit, that event doesn't come, and the mock swallows the next injury (it ends after one call).
- `mod_hardened/mod_hardened/api/hooks/entity/tactical/actor.nut:36`, `:145`, by reading: `HD_onStartFleeing` runs twice after a failed morale check, because MV's `checkMorale` calls `setMoraleState` and both are hooked.
- `mod_hardened/mod_hardened/hooks/entity/tactical/actor.nut:137`, by reading: the wrapper of `onDamageReceived` doesn't return the damage for visible actors.
- `mod_hardened/mod_hardened/hooks/entity/tactical/actor.nut:427`: the wrapper of `MV_calcHitpointsDamageReceived` doesn't return the value.
- `mod_hardened/mod_hardened/hooks/skills/skill.nut:144`, by reading: reads `World.Assets`, which doesn't exist in scenarios from the main menu.
- `mod_hardened/mod_hardened/hooks/items/shields/named/named_shield.nut:11`, by reading: takes `onEquip` of the base item directly, so named shields on champions get no name.

Optional for consistency (setup session): `scripts/entity/tactical/enemies/grand_diviner.nut:97` uses `TimeUnit.Real` for a mechanic, with no known harm.
