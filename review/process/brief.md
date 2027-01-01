# Review brief: Modular Vanilla

You review one slice of mod_modular_vanilla (MV), a mod for the game Battle Brothers, written in Squirrel. Your prompt names the files you own. Your job is to find real problems in them and to prove them from the source.

**What MV is for:** it breaks vanilla functions into modular ones, so that modders have more flexibility while their mods stay compatible with each other. It also fixes vanilla bugs and adds features of its own. Where it claims vanilla behavior, any difference from vanilla is a problem. The user prefers hooks that wrap vanilla over functions that are replaced as a whole, wherever that is possible.

## Where to look

`<review>` is `D:/Modding/BattleBrothers/reviews/mod_modular_vanilla`.

- `<review>/src/mod_modular_vanilla`, called `<mod>`: the mod under review.
- `<review>/src/mod_msu` (MSU) and `<review>/src/mod_modern_hooks`: the mods it requires. MSU keeps its hooks in `mod_msu/msu/hooks/`, mirroring vanilla paths.
- `<review>/src/mod_reforged` and `<review>/src/mod_hardened`: mods that use MV. Look here for how MV's functions are used and what depends on them. They are not under review.
- `D:/Modding/BattleBrothers/vanilla_battle_brothers`: the decompiled game, version 1.5.2, the reference for vanilla behavior.
- `<review>/leads/`: output of scripts. Leads, not findings; a clean row is no proof of correct code.
  - `hook_map.txt`: what MV hooks and how (adds, wraps, replaces), and functions that other mods hook too
  - `vanilla_diff.md`: normalized diff of the 32 substantial replacements against vanilla
  - `cost_conversion.md`: the 81 mechanical replacements in actives, with both bodies in full
  - `api_use.txt`: every use of MV in Reforged and Hardened
- Nothing else. Always pass an absolute `path` to `Grep` and `Glob`.

A hook at `mod_modular_vanilla/hooks/<x>.nut` changes the vanilla class `scripts/<x>.nut`.

## What to look for

- **Copies of vanilla:** each function that MV replaces, compared with vanilla line by line. Something left out, changed without a comment, or taken from an older version of the game. Follow code that was moved into `MV_` functions: same conditions, same order, same number and order of random rolls, same rounding, same objects (current, base or temporary properties).
- **Replacements that a wrapper could do instead:** a hook with `__original`, hooks on functions that vanilla calls inside, or a temporary swap. Name the way and why it behaves the same. If you own a replacement that really has to be one, say in a few words why.
- **Hooks:** the target class and function exist; `__original` gets the right arguments and its return value is passed on; the hook works on classes that override the function; MV's version isn't replaced or wrapped by MSU in a way that disables or doubles it; other mods' hooks on the same function still run.
- **Load order:** MV hooks early (see below), but some parts very late. Is the bucket right for what the hook does? Does it work with and without the other mods?
- **Modular functions:** can they be called on their own, as the README promises? Default parameters, missing properties, null targets, targets that are not on the map, calls from tooltips and AI.
- **Lifetime:** dead, dying or removed actors, null tiles and containers, weak references, callbacks that run after a death, a removed skill or the end of combat.
- **State:** tables or arrays shared between instances by mistake, values not reset between turns or combats, changes in `onUpdate`/`onAfterUpdate` that add up, temporary swaps that aren't undone when something returns early or throws.
- **Saves:** write and read order match; saves without MV or from older versions still load.
- **MV's fixes of vanilla bugs:** is the bug real, does the fix work in every case of that bug, does it change anything else? Don't look for further vanilla bugs that MV could fix.
- **AI use:** the code also works when an NPC is the one acting, not only for the player.
- **Performance:** expensive work in skill updates, `getHitchance`, AI scoring or per-frame code; lists that only grow.
- **Text:** `ReadMe.md` and comments that don't match the code.
- **Logic:** wrong operators or conditions, wrong variable, stray `;`, missing calls, copy-paste mistakes, unreachable cases.
- **Code quality:** duplication, dead code, needless complexity. Separate list, see the report format.

## Not a finding

- Balance: numbers or design you would have chosen differently.
- Incompatibility with the mods listed in `mod_modular_vanilla/mod_conflicts.nut`.
- These intentional choices of MV: `setMoraleState` takes the nearest allowed state when the wanted one is forbidden (#72); `RerollDefenseChance` comes from the properties for defense; `MV_Surround` is a morale check type of its own; hits on a Lindwurm's tail that roll the head count as body hits, a fix of a vanilla bug.
- Missing features, open TODO comments and "Documentation pending", unless the code does something wrong because of them.
- Bugs in vanilla, MSU, Reforged or Hardened that MV neither causes nor copies: these go in their own list, see "Bugs elsewhere" in the report format. If MV copies a vanilla bug into its own function, note it there as well and say that MV copies it.
- `m` tables that declare arrays or tables: Battle Brothers clones them per instance, so that alone doesn't share state.
- Suggestions to catch errors with try/catch: the user wants broken code to fail visibly.

## Facts about the code base

Check an entry in the source before you use it to drop a finding: a mistake here would hide bugs. MV itself is under review, so nothing about it is stated as fact, except how it is loaded.

**Load order**
- Buckets run in the order First, VeryEarly, Early, Normal, Late, VeryLate, Last, AfterHooks, FirstWorldInit (`mod_modern_hooks/modern_hooks/enums.nut:1`).
- MV loads its files in VeryEarly (`<mod>/scripts/!mods_preload/mod_modular_vanilla.nut:29`), so its normal hooks run before those of MSU, which hooks in Normal (`mod_msu/scripts/!mods_preload/msu.nut:5`). Parts pushed to `::ModularVanilla.QueueBucket.VeryLate` run in VeryLate, before MSU's own VeryLate part, but after the normal hooks of all mods.
- A later hook sits outside an earlier one. If a later hook replaces the function with `@()`, the earlier one never runs.
- `q.f = @(__original) { function f(...) {...} }.f` wraps a function. `q.f = @() {...}.f` replaces it. `q.f <- {...}.f` adds one. The form with the inner table only gives the function a name for the stack trace.
- `hookTree` runs after all normal hooks, whatever their bucket, once for every class that descends from the target (`mod_modern_hooks/modern_hooks/private_globals.nut:391`, second loop). The game builds a separate parent chain for each class, so a call to the parent (`this.skill.onUpdate()`) doesn't run the tree hook a second time. `q.contains("f")` is true only if the class itself defines `f`.

**What MSU does to skills**
- It saves base values when the skill gets its container (`mod_msu/msu/hooks/skills/skill.nut:132`, `:224`). Before every update, `ActionPointCost`, `FatigueCost`, `FatigueCostMult`, `MinRange` and `MaxRange` go back to them (`softReset`, `:169`; fields in `mod_msu/msu/utils/skills.nut:7`). So changing these five in `onUpdate`/`onAfterUpdate` doesn't add up. Other fields aren't reset, except some of the used skill in `buildPropertiesForUse` (`mod_msu/msu/hooks/skills/skill_container.nut:371`).
- It redirects vanilla's `SkillCostAdjustments` into the skills' fields after each `onUpdate` and `onAfterUpdate` (`mod_msu/msu/hooks/skills/skill.nut:20-36`, `:51`).
- `use` is wrapped in `onBeforeAnySkillExecuted` and `onAnySkillExecuted` (`:351`). `onAnySkillExecuted` comes when `onUse` returns, before delayed effects such as projectiles.
- Nearly all skill events run through `callSkillsFunction` (`mod_msu/msu/hooks/skills/skill_container.nut:28`): `IsUpdating` is true during the event, so an `update()` inside does nothing, and usually one `update()` follows (the `_update` argument). Garbage skills are skipped. MSU replaces most of vanilla's event functions in the container with this (`:366-534`).
- An exception inside such an event, or in `buildPropertiesForUse`, leaves `IsUpdating` true: the container then stops updating and collecting garbage, also in later battles (seen in the game).
- MSU has its own preview of action point and fatigue costs: `onAffordablePreview`, `modifyPreviewField` (`mod_msu/msu/hooks/skills/skill_container.nut:259`, `mod_msu/msu/hooks/skills/skill.nut:337`, `:493`) and hooks on `turn_sequence_bar` (`mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:33`) and `tactical_state` (`mod_msu/msu/hooks/states/tactical_state.nut:2`).

**Skill container in vanilla**
- `add` (`scripts/skills/skill_container.nut:37`): if a non-stacking skill with the same ID exists, only its `onRefresh` runs and the new one is dropped, without an `update()`. Otherwise `onAdded` runs. During an update or event the skill waits in `SkillsToAdd` until `collectGarbage` (`:173`). `removeSelf` only marks garbage; `onRemoved` runs in `collectGarbage`.
- `update` (`:412`) starts from a clone of the base properties each time, so changes to `_properties` don't add up. It runs `onUpdate` on all skills, then `onAfterUpdate`. It does nothing while `IsUpdating` is true.

**Squirrel and vanilla**
- Vanilla writes `this.` for globals, mods write `::`. `this.<parent class name>.method()` calls the parent's version.
- In a lambda passed to `filter` or `map`, `this` is not the enclosing object.
- An unknown name compiles and only throws when the line runs. Integer division truncates. `Math.floor` returns a float.
- Closures made in a `foreach` body share the loop variable: after the loop, all of them see its last value (seen in the game).
- `array.sort` isn't stable: a comparator that returns 0 for all entries still changes their order (seen in the game).
- `isKindOf(x, "name")` is false for a `WeakTableRef`, even when it holds such an object. `::MSU.isKindOf` handles weak references and null. `opponent.Actor` in AI code is always a `WeakTableRef`.
- A Squirrel `weakref()` becomes null as soon as nothing else holds the table.
- `disarmed_effect` removes itself as soon as the mainhand weapon changes.
- **Real or virtual time** (`Time.scheduleEvent`): virtual time stands still while the game is paused (`scripts/states/tactical_state.nut:130`) and runs faster with speed mods, real time does neither. The user's rule: UI uses `TimeUnit.Real`, effects and mechanics in the game use `TimeUnit.Virtual`. Three refinements: (1) game logic that has to run while the game is paused needs `Real`, e.g. `<mod>/mod_modular_vanilla/hooks/native/World.nut`, on purpose; (2) an event that waits for something else, or measures its own progress with `getRealTimeF`, has to use the same clock as that; (3) a mechanic on `Real` is only a finding if you can name what goes wrong at another speed or in a pause.
- A skill's own target requirements are in `onVerifyTarget(originTile, targetTile)`, not in `isUsable` or `isInRange`.
- `::TimeUnit.Real` can be set to another value and back at runtime (tested in the game), so a wrapper can change the clock of a vanilla function while `__original` runs.
- `asyncCall` on a `JSHandle` runs the JS function at once, including a query that JS sends back to Squirrel: both are finished when `asyncCall` returns (measured in the turn bar, also after a click in the UI).
- Reading the tile of a dead world entity is a critical exception that closes the game; script code can't catch it (seen in the game). Vanilla kills some entities right after spawning them, e.g. harbors in `scripts/entity/world/settlement.nut:1121`.
- Events scheduled during `world_state.onCombatFinished` never run, because the tactical state clears all events afterwards (measured).
- Turn bar: an entity that is spawned during a round only joins the order in the next round, unless it acts immediately (`scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:224`).
- A nested `function f() {...}` inside `f`, as in vanilla's `smite_skill.onAfterUpdate`, replaces `f` on the object when it runs first. From the second call on it works (measured): not a bug.
- `::Tactical.EventLog` is a `WeakTableRef`.
- `actor.onAttacked` reveals a hidden attacker at once: `isHiddenToPlayer()` is false right after it (tested).
- `getAllSkillsOfType` skips garbage and hidden skills. Backgrounds have type `Background | Trait`.
- For ranged attacks with a projectile, the hit is processed later, so user or target may be dead by then. The target may already be dead in `onTargetHit`.
- Measured cost with Reforged: a skills update about 1 ms per actor, `getHitchance` about 0.4 ms per call.
- `item_container.unequip` refuses items in the bag; `removeFromBag` is the function for them. MSU calls `skills.onUnequip` only for slots other than the bag.
- `actor.isPlayerControlled()` means player faction and `m.IsControlledByPlayer`. `actor.isHiddenToPlayer()` follows the current visibility of its tile.
- `::World.State` doesn't exist before the first campaign: code that also runs in scenarios from the main menu must check `"State" in ::World && ::World.State != null`. The same goes for `::World.Assets`.
- `tile.spawnObject` on a tile that already has an object does nothing and returns null.
- `::World.spawnLocation` returns before the location has loot: named items are added in `onSpawned`, which the caller runs afterwards.
- `World.FactionManager.createAlliances()` runs when a campaign starts and again when a civil war or holy war ends.
- `::MSU.Serialization.serialize(obj, _out)` and `deserialize(_in)` handle whole tables and arrays. MSU settings are saved globally and in each savegame.

## Proof

- Read every file you own in full. For folders of small files, a `Grep` that prints every line of them is fine too.
- Follow each candidate through every layer involved: MV, MSU, vanilla. Read the callers and the parent class; don't assume what a function does from its name.
- Describe a concrete scenario: the state, the action, the wrong result. A scenario that needs another mod is fine if the mod only does what MV offers; say so, and name Reforged or Hardened if they do it.
- Then try to refute it: is there a check in a caller, a reset, a later hook, or is the state impossible? Drop it if so.
- **Confirmed** means that you traced the whole path in the source. **Plausible** means that one named step couldn't be settled by reading.
- A few proven findings are worth more than many guesses. Finding nothing in a file is a valid result.

## Report

Hand back the complete report with `SubagentHandback`, not a summary of it: nothing else you write reaches the main session. No introduction, no praise.

**Findings**, most severe first, each as:

```
### <slice>-<number> [critical|major|minor] [confirmed|plausible] <one-line summary>
- Where: <path relative to the mod>:<line>
- Category: copy | hook | order | lifetime | state | save | AI | performance | text | ui | logic
- Scenario: <state, action, wrong result>
- Evidence: <path:line in each layer that proves it>
- Refutation tried: <what you checked>
- Reproduce: <shortest way in the game or in a test>
- Cause: slip | structure (it follows from how MV is built; say how)
```

- **critical:** crash, freeze or damaged save. **major:** wrong gameplay result in normal play, or a modular function that gives modders wrong results. **minor:** rare or small effect, or wrong text.

**Replaced functions:** a table with every vanilla function that MV replaces in the files you own: same as vanilla, changed on purpose (what), or the finding's ID; and "needs replacing" (why) or "could be a wrapper" (how, in one line). For the mechanical conversions in actives, list only those that aren't equivalent.

**Structural observations**, at most 5: problems that come from how MV is built, not from a single mistake, e.g. a pattern that makes a class of bugs likely, or a place where modders need workarounds. Two or three lines each, with `path:line`. No redesign: that is a later step.

**Code quality**, at most 10 entries, one line each with `path:line`: only what is worth changing.

**Bugs elsewhere:** bugs in vanilla, MSU, Reforged or Hardened that you come across by chance while you follow MV's code. Always report those, but don't hunt for them and don't spend extra reading on them: MV's own bugs come first. One or two lines each: ID `<slice>-V<number>`, where, `path:line`, what goes wrong and when, confirmed or plausible. Write "none" if you saw none.

**Leads**, if your prompt lists any: one line each, valid or not, and why.

**Coverage:** files read in full, files only skimmed, anything not covered and why.
