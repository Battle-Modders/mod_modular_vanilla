## Findings

### A1-1 [major] [confirmed] `attackEntity` double-clamps `toHit` on diverted ranged attacks, capping them at 80% instead of 95%
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:528-534`
- Category: copy
- Scenario: A ranged projectile skill (`IsRanged = true`, `IsShowingProjectile = true`) diverts onto another actor — either going astray onto a blocking actor (`skill.nut:480-493`) or missing and diverting via `divertAttack` (`scripts/skills/skill.nut:1706`) — so `_allowDiversion` is `false`. If the raw unclamped `toHit` against the diverted target exceeds 95 (e.g. 95 RangedSkill + 15 Crossbow/Aimed Shot + 10 height advantage − 10 target RDef = 110), `MV_getHitchance` clamps it to 95 first (`skill.nut:259`), and `attackEntity` then adds `MV_DiversionHitChanceAdd` (`-15`) and clamps again (`skill.nut:532`), yielding 80% instead of vanilla's `clamp(110 - 15) = 95%`. Every diverted shot with raw `toHit > 95` loses up to 15 percentage points of hit chance.
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1394-1403` applies `properties.HitChanceOnDiversion` (`-15`) before clamping to `[5, 95]`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:259` clamps inside `MV_getHitchance` to `[MV_HitChanceMin, MV_HitChanceMax]`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:528-534` calls `MV_getHitchance`, then applies `::Const.Combat.MV_DiversionHitChanceAdd` (`mod_modular_vanilla/hooks/config/character.nut:16`, `-15`) to the already-clamped result and clamps again.
- Refutation tried: Checked `MV_getHitchance` (`skill.nut:209-260`) for any parameter disabling clamping — none exists. Checked Hardened/Reforged hooks on `MV_getHitchance` and `attackEntity` — none undo the double clamp.
- Reproduce: Fire a Crossbow or Aimed Shot with a high-RangedSkill bro (>95 raw hit chance against a nearby bystander with low/negative RDef) so the shot diverts onto that bystander; combat log shows `Chance: 80` instead of up to `95`.
- Cause: structure (`MV_getHitchance` always returns a clamped value, so `attackEntity` cannot apply post-calculation modifiers before clamping).

### A1-2 [major] [confirmed] `attackEntity` ignores vanilla 1.5.2 `CharacterProperties.HitChanceOnDiversion` and `DamageTotalOnDiversionMult`
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:530-534`
- Category: copy
- Scenario: Vanilla 1.5.2 defines per-actor/per-skill `HitChanceOnDiversion = -15` and `DamageTotalOnDiversionMult = 0.75` on `Const.CharacterProperties` and reads them from `properties` in `skill.attackEntity`. MV's replacement of `attackEntity` instead uses global constants `::Const.Combat.MV_DiversionHitChanceAdd` and `::Const.Combat.MV_DiversionDamageMult`. Any skill, perk, or mod modifying `_properties.HitChanceOnDiversion` or `_properties.DamageTotalOnDiversionMult` in `onUpdate` or `onAnySkillUsed` is silently ignored.
- Evidence:
  - Vanilla `scripts/config/character.nut:861, 876` defines `HitChanceOnDiversion` and `DamageTotalOnDiversionMult`.
  - Vanilla `scripts/skills/skill.nut:1394-1398` uses `properties.HitChanceOnDiversion` and `properties.DamageTotalOnDiversionMult`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:532-533` and `mod_modular_vanilla/hooks/config/character.nut:16-17` hardcode `::Const.Combat.MV_DiversionHitChanceAdd` and `::Const.Combat.MV_DiversionDamageMult`.
- Refutation tried: Grepped `<mod>` for `HitChanceOnDiversion` and `DamageTotalOnDiversionMult` — neither is read anywhere in MV.
- Reproduce: In a skill's `onAnySkillUsed`, set `_properties.HitChanceOnDiversion = 0` and `_properties.DamageTotalOnDiversionMult = 1.0`, then trigger a diverted ranged shot; the attack still receives `-15` hit chance and `0.75x` damage.
- Cause: slip (copied from a pre-1.5.1/1.5.2 version of `attackEntity` and replaced hardcoded literals with `Const.Combat` globals instead of using vanilla's `CharacterProperties` fields).

### A1-3 [major] [confirmed] `MV_onAttackEntityHit` crashes if `PropertiesForUse` or `PropertiesForDefense` is `null`
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:281-282`
- Category: logic
- Scenario: A mod calls the modular function `skill.MV_onAttackEntityHit(attackInfo)` directly with a freshly cloned `::Const.Tactical.MV_AttackInfo` (`User` and `Target` set, `PropertiesForUse` or `PropertiesForDefense` left at its default `null`). The fallback branches call `_attackInfo.User.buildPropertiesForUse(...)` and `_attackInfo.Target.buildPropertiesForDefense(...)` directly on `actor` instances instead of on `.getSkills()`, throwing `the index 'buildPropertiesForUse' does not exist` (or `buildPropertiesForDefense`). Additionally, if `ChanceToHit` is left at its default `null` in Arena mode, line 310 (`_attackInfo.ChanceToHit <= 15`) throws a null/integer comparison error.
- Evidence:
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:281-282`: `_attackInfo.User.buildPropertiesForUse(this, _attackInfo.Target)` and `_attackInfo.Target.buildPropertiesForDefense(_attackInfo.User, this)`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:310`: `_attackInfo.ChanceToHit <= 15` (with default `ChanceToHit = null` in `mod_modular_vanilla/hooks/config/tactical.nut:6`).
  - Vanilla `scripts/skills/skill_container.nut:460, 475`: both methods exist on `skill_container`, not `actor`.
- Refutation tried: Grepped vanilla, MSU, MV, Reforged, and Hardened for `buildPropertiesForUse` and `buildPropertiesForDefense` — no class other than `skill_container` defines them. `attackEntity` (`skill.nut:476, 511, 542`) always fills all three fields, so vanilla `attackEntity` callers don't hit the fallback, only standalone callers of `MV_onAttackEntityHit` that rely on the fallback it explicitly provides.
- Reproduce: Clone `::Const.Tactical.MV_AttackInfo`, set `User` and `Target`, and call `skill.MV_onAttackEntityHit(info)`.
- Cause: slip (forgot `.getSkills()` on both `actor` references).

### A1-4 [major] [confirmed] `MV_getCurrentAttackInfo()` returns the wrong attack for overlapping delayed projectiles and leaks across unrelated events during projectile flight
- Where: `mod_modular_vanilla/hooks/states/tactical_state.nut:25-35` (with `mod_modular_vanilla/hooks/skills/skill.nut:284, 358-376, 470, 581`)
- Category: lifetime
- Scenario:
  1. **Overlapping projectiles:** A player archer fires Quick Shot #1 (hits Target A at distance 4; `attackInfo_1` pushed to `__MV_CurrentAttackInfos[0]` and kept alive via `info_1.MV_AttackInfo`), then before the first arrow lands, fires Quick Shot #2 (hits Target B at distance 7; `attackInfo_2` pushed to `__MV_CurrentAttackInfos[1]` and kept alive via `info_2.MV_AttackInfo`). `executeEntitySkill` does not block on `isBusy()`, so both arrows are in flight together. When Shot #1 arrives first and runs `onScheduledTargetHit(info_1)` (`onBeforeTargetHit`, `onDamageReceived`, `onTargetHit`), `MV_getCurrentAttackInfo()` scans `__MV_CurrentAttackInfos` backwards and returns `attackInfo_2` (Target B's `Target`, `ChanceToHit`, `Roll`, and properties) because `attackInfo_2` is still alive at a higher index.
  2. **Unrelated events during flight:** While any hitting projectile is mid-flight, its `attackInfo` stays live in `__MV_CurrentAttackInfos`. Any non-`attackEntity` damage or skill running before impact (e.g. Quick Hands to a bomb/flask, delayed mortar/lightning storm, burning tile, or Split Man's second hit) calls `MV_getCurrentAttackInfo()` and gets the in-flight ranged attack instead of `null`.
  3. **Inconsistent shield-hit lifetime:** `MV_onAttackEntityMissed` (`skill.nut:358-376`) does not attach `MV_AttackInfo = _attackInfo` to `info` when scheduling `onShieldHit`, so `MV_getCurrentAttackInfo()` is non-null during melee `onShieldHit` (synchronous) but `null` during ranged projectile `onShieldHit` (delayed).
- Evidence:
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:470`: pushes `attackInfo.weakref()` once at `attackEntity` entry; never pops it.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:284, 291`: stores strong reference `info.MV_AttackInfo = _attackInfo` across projectile flight.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:581-674`: `onScheduledTargetHit` never pushes `_info.MV_AttackInfo` to the top of `__MV_CurrentAttackInfos` for the callback's duration.
  - MV `mod_modular_vanilla/hooks/states/tactical_state.nut:25-35`: returns the highest-index non-null entry in launch order.
  - Vanilla `scripts/states/tactical_state.nut:1553-1581` and `scripts/entity/tactical/actor.nut:546`: `isBusy()` only prevents auto-end-turn, not executing a second skill while a projectile is flying.
  - Reforged `scripts/skills/effects/rf_whimpering_veil_effect.nut:54-56`, `rf_bearded_blade_effect.nut:64, 79`, `perk_rf_kingfisher.nut:38`: real callers relying on `MV_getCurrentAttackInfo()`.
- Refutation tried: Checked whether `getContainer().setBusy(true)` prevents firing a second Quick Shot — it does not (`tactical_state.nut:1553-1581`). Synchronous nested calls (`divertAttack`, synchronous melee skills) do release their inner `attackInfo` on return, so only delayed projectiles break the stack order and scope.
- Reproduce: With a bowman at 9 AP, fire Quick Shot at an enemy 3 tiles away and immediately fire a second Quick Shot at an enemy 7 tiles away (both hits). Log `::Tactical.State.MV_getCurrentAttackInfo().Target` inside `onBeforeTargetHit` or `onTargetHit` when the first arrow lands — it points to the second target.
- Cause: structure (relying on weakref lifetime in a launch-order array instead of explicitly pushing/popping the active `attackInfo` around `attackEntity` and `onScheduledTargetHit`/`onShieldHit`).

### A1-5 [major] [confirmed] `attackEntity` skips diverted damage reduction when `!isUsingHitchance()` (e.g. Throwing Spear diverting onto a shielded target)
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:518-535`
- Category: copy
- Scenario: An actor uses Throw Spear (`actives.throw_spear`) against an unshielded target at distance 3–4 and misses; `divertAttack` calls `attackEntity(_user, adjacentTarget, false)` where `adjacentTarget` holds a shield. `buildPropertiesForUse` runs `throw_spear_skill.onAnySkillUsed`, which sets `this.m.IsUsingHitchance = false` because `adjacentTarget` has a shield. In vanilla, the diversion block (`properties.DamageTotalMult *= properties.DamageTotalOnDiversionMult`) runs before `if (!this.isUsingHitchance())`, so the diverted spear deals 75% damage. In MV, the diversion block is inside the `else` branch of `if (!this.isUsingHitchance())`, so it is skipped and the shielded bystander takes 100% damage instead of 75% (same for any modded ranged projectile skill with `IsUsingHitchance = false`).
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1394-1398, 1431-1434`: diversion penalty runs unconditionally before `if (!this.isUsingHitchance())`.
  - Vanilla `scripts/skills/actives/throw_spear_skill.nut:44, 46, 149, 165-170`: `IsRanged = true`, `IsShowingProjectile = true`, `onUse` calls `attackEntity` when initial target has no shield, and `onAnySkillUsed` sets `IsUsingHitchance = false` when `_targetEntity` has a shield.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:518-535`: places `if (this.m.IsRanged && !_allowDiversion && this.m.IsShowingProjectile)` inside the `else` branch.
- Refutation tried: Checked `throw_spear_skill.nut:54-55` (`MinRange = 2, MaxRange = 4`), `skill.nut:350` (`distanceToTarget > 2`), and `skill.nut:1687` (`DiversionMinDist`), confirming `divertAttack` triggers at distance 3–4 and calls `attackEntity(_user, divertTile.getEntity(), false)`.
- Reproduce: Throw a Throwing Spear from 3–4 tiles away at an unshielded target next to a shielded actor, miss, and let `divertAttack` select the shielded actor; check `hitInfo.DamageRegular` — `DamageTotalMult` is not multiplied by `0.75`.
- Cause: slip (folded the diversion block into the `else` branch when restructuring the `toHit` `if/else`).

### A1-6 [minor] [confirmed] `attackEntity` runs `MV_doAttackShake` before `_targetEntity.onAttacked(_user)`, skipping the shake for attacks involving hidden actors
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:548-550`
- Category: copy
- Scenario: An enemy currently hidden to the player (in fog of war, night, forest, or a bush) attacks a player brother, or a player attacks an undiscovered enemy (e.g. via an astray shot). In vanilla, `_targetEntity.onAttacked(_user)` runs first and adds player-faction visibility to the hidden actor's tile, so the subsequent attack shake check sees both actors as visible and plays the lunge/recoil animation. In MV, `MV_doAttackShake` runs before `onAttacked`, sees `isHiddenToPlayer() == true` (`skill.nut:439`), and skips the attack animation.
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1405-1424`: calls `_targetEntity.onAttacked(_user)` at `:1405`, then checks `!_user.isHiddenToPlayer() && !_targetEntity.isHiddenToPlayer()` and shakes at `:1407-1424`.
  - Vanilla `scripts/entity/tactical/actor.nut:1391-1415`: `onAttacked` calls `setDiscovered(true)` and `getTile().addVisibilityForFaction(Const.Faction.Player)`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:439, 548-550`: calls `MV_doAttackShake(attackInfo)` at `:548` before `_targetEntity.onAttacked(_user)` at `:550`.
- Refutation tried: Checked if MV hooks `actor.onAttacked` (`leads/hook_map.txt`) — it does not. Checked `actor.isHiddenToPlayer()` — it reflects current tile visibility, which is updated inside `onAttacked`.
- Reproduce: At night or in a forest, let an undiscovered enemy shoot or strike a player brother from a hidden tile; the attacker is revealed by `onAttacked` and the combat log prints, but the attacker does not play the attack shake.
- Cause: slip (swapped the two lines when extracting `MV_doAttackShake`).

### A1-7 [minor] [confirmed] `MV_getDamageRegular` and `MV_getDamageArmor` ignore `_info.DistanceToTarget` and recompute distance at impact time
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:67-88, 624-625`
- Category: copy
- Scenario: A ranged projectile skill with non-zero `_properties.DamageAdditionalWithEachTile` hits a target. Although `MV_onAttackEntityHit` still snapshots `DistanceToTarget` into `info` (`skill.nut:283`), `onScheduledTargetHit` does not pass it to `MV_getDamageRegular`/`MV_getDamageArmor`, which instead recompute distance from `this.getContainer().getActor().getTile()` at impact time. If the skill was detached before impact (e.g. `throw_spear_skill.onUse` unequips the weapon immediately at `scripts/skills/actives/throw_spear_skill.nut:152`, or the player swaps weapons with Quick Hands while an arrow is flying) or the attacker moved/died during flight, `DamageAdditionalWithEachTile` is either dropped to `0` or computed from the wrong tile. Additionally, `::Math.max(0, ...)` is inside the `if` guard (`skill.nut:70-73, 83-86`), so when the guard is false (e.g. `_targetEntity == null` or detached skill) a negative base damage is not clamped to `0`.
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1358, 1507, 1774-1775`: uses snapshotted `_info.DistanceToTarget` and unconditionally clamps with `Math.max(0, ...)`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:70-73, 83-86, 283, 624-625`.
  - Vanilla `scripts/skills/actives/throw_spear_skill.nut:149-152`: unequips the spear right after `attackEntity`, making `this.getContainer()` null before `onScheduledTargetHit` runs.
- Refutation tried: Grepped vanilla, Reforged, and Hardened for `DamageAdditionalWithEachTile` — none currently set it to a non-zero value, so this affects mods using the vanilla property or standalone callers of `MV_getDamage*` with negative damage.
- Reproduce: Set `_properties.DamageAdditionalWithEachTile = 10` in a mod on `actives.throw_spear` (or on a bow while Quick-Hands swapping before arrow impact); the bonus distance damage is omitted on impact.
- Cause: slip (dropped the `_distance` parameter when extracting `MV_getDamageRegular`/`MV_getDamageArmor` and moved `Math.max(0, ...)` inside the null/map check).

### A1-8 [minor] [confirmed] `attackEntity` drops vanilla's `defense > -100 && skill > -100` clamp bypass
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:528, 536-539`
- Category: copy
- Scenario: In vanilla `attackEntity`, `toHit` is only clamped to `[5, 95]` when `defense > -100 && skill > -100`. A target with `defense <= -100` (e.g. Spider Eggs with `-50` base MeleeDefense surrounded by 5+ Backstabbers giving `-50` surround malus, or a modded skill setting `-100` skill/defense for guaranteed miss/hit) bypasses the `[5, 95]` cap in vanilla. MV commented out the check (`skill.nut:536-539`) and unconditionally clamps inside `MV_getHitchance` (`skill.nut:259`), capping such attacks to `[5, 95]`.
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1400-1403`: `if (defense > -100 && skill > -100) toHit = this.Math.max(5, this.Math.min(95, toHit));`.
  - Vanilla `scripts/config/faction_beasts.nut:134` (`SpiderEggs.MeleeDefense = -50`), `scripts/entity/tactical/enemies/spider_eggs.nut:52-80` (not `IsImmuneToSurrounding`), `scripts/entity/tactical/actor.nut:921-924, 961`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:259, 528, 536-539`.
- Refutation tried: Checked `spider_eggs.nut:52-80` to confirm `IsImmuneToSurrounding` is false. Vanilla `getHitchance` (`scripts/skills/skill.nut:1314`) already clamped unconditionally, so only `attackEntity` diverges here.
- Reproduce: Surround Spider Eggs with 6 brothers with Backstabber (`SurroundedBonus = 10`, `getSurroundedCount() = 5` -> `defense = -100`) and attack in melee; MV caps hit chance at 95% instead of allowing 100%.
- Cause: structure (delegating directly to the always-clamping `MV_getHitchance`).

### A1-9 [minor] [confirmed] `tactical_state.m.__MV_CurrentAttackInfos` grows without bound over a battle
- Where: `mod_modular_vanilla/hooks/states/tactical_state.nut:5, 25-35` (and `mod_modular_vanilla/hooks/skills/skill.nut:470`)
- Category: performance
- Scenario: Every call to `skill.attackEntity` pushes a weakref onto `::Tactical.State.m.__MV_CurrentAttackInfos`, and dead (`null`) entries are never removed. In long battles with hundreds of attacks, every call to `MV_getCurrentAttackInfo()` outside an active attack (such as Reforged's `rf_whimpering_veil_effect.onBeforeDamageReceived` on DoTs, tile damage, or Split Man's second hit) scans the entire accumulated array of `null` slots backwards from `len() - 1` to `0`.
- Evidence:
  - MV `mod_modular_vanilla/hooks/states/tactical_state.nut:5, 25-35` and `mod_modular_vanilla/hooks/skills/skill.nut:470`.
  - Grepped all of `<mod>` for `__MV_CurrentAttackInfos`: only declared, pushed to, and scanned — never popped, pruned, or cleared.
- Refutation tried: Checked `scripts/states/world_state.nut:1465, 1515` — `tactical_state` is instantiated fresh per combat, so it does not leak across battles, only within a single combat.
- Reproduce: Run a multi-round battle with many attacks and inspect `::Tactical.State.m.__MV_CurrentAttackInfos.len()`; it equals the total number of `attackEntity` calls in the battle.
- Cause: structure (weakref push-only log with no pop or pruning).

### A1-10 [minor] [confirmed] `getFatigueCost` rounds to 1 decimal place before `ceil` and moves `fatigueAdjust` inside `ceil`
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:49-50`
- Category: copy
- Scenario: To fix vanilla's floating-point `+1` fatigue bug, MV computes `::Math.ceil(::MSU.Math.roundToDec(fatigueCost, 1))` with `+ fatigueAdjust` moved inside `fatigueCost`.
  1. Rounding to only 1 decimal place discards genuine fractional parts in `(0, 0.05)` (not floating-point noise): e.g. `FatigueCost = 11` with `FatigueCostMult = 0.75 * 0.85 = 0.6375` gives `7.0125`, which rounds to `7.0` and ceils to `7` instead of vanilla's `8`.
  2. Moving `+ fatigueAdjust` inside `ceil` diverges from vanilla's `Math.round(Math.ceil(...) + fatigueAdjust)` whenever a mod uses a fractional `FatigueOnSkillUse` or `SkillCostAdjustments.FatigueAdjust` (e.g. `+0.4` rounds to `0` in vanilla but ceils to `+1` in MV).
- Evidence:
  - Vanilla `scripts/skills/skill.nut:396`: `Math.round(Math.ceil(m.FatigueCost * m.FatigueCostMult * containerProperties.FatigueEffectMult * fatigueMultAdjust) + fatigueAdjust)`.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:49-50` and MSU `msu/utils/math.nut:57-68` (`roundToDec(7.0125, 1)` = `Math.round(70.125) / 10` = `7.0`).
- Refutation tried: Checked vanilla `FatigueCostMult` (`0.75`) and `FatigueOnSkillUse`/`FatigueAdjust` (integers) — no pure vanilla combination produces a fractional part in `(0, 0.05)` or a fractional `fatigueAdjust`, so this only surfaces with modded multipliers or adjustments.
- Reproduce: Set a skill's `m.FatigueCost = 11`, `m.FatigueCostMult = 0.75 * 0.85` (or `FatigueOnSkillUse = 0.4` on a 10-fatigue skill) and compare `getFatigueCost()` against vanilla.
- Cause: slip (used 1 decimal place instead of ~4–5 for float epsilon, and folded `+ fatigueAdjust` into the `ceil` argument).

### A1-11 [minor] [confirmed] `onScheduledTargetHit` crashes if called directly with a vanilla-shaped `_info` table
- Where: `mod_modular_vanilla/hooks/skills/skill.nut:620`
- Category: hook
- Scenario: A mod calling `skill.onScheduledTargetHit(info)` directly with vanilla's `_info` table (`{ Skill, Container, User, TargetEntity, Properties, DistanceToTarget }`, without `DefenderProperties`) crashes with `the index 'DefenderProperties' does not exist` because line 620 accesses `_info.DefenderProperties` without checking `"DefenderProperties" in _info`.
- Evidence:
  - Vanilla `scripts/skills/skill.nut:1501-1508, 1747`: `_info` does not have a `DefenderProperties` key.
  - MV `mod_modular_vanilla/hooks/skills/skill.nut:620`: `hitInfo.MV_PropertiesForDefense = _info.DefenderProperties;`.
- Refutation tried: Grepped vanilla, MSU, Reforged, and Hardened for `onScheduledTargetHit` — none currently call it outside `skill.nut`. Only third-party mods invoking `onScheduledTargetHit` with vanilla's table layout are affected.
- Reproduce: Call `skill.onScheduledTargetHit` with the 6-field table from vanilla `scripts/skills/skill.nut:1501-1508`.
- Cause: slip (missing `"DefenderProperties" in _info` guard).

### A1-12 [minor] [confirmed] `ReadMe.md` documents non-existent `skill.MV_initHitInfo` and mislabels `MV_getCurrentAttackInfo`
- Where: `ReadMe.md:44, 52, 75`
- Category: text
- Scenario:
  - `ReadMe.md:44` claims `hitInfo.MV_PropertiesForUse` is added during `skill.MV_initHitInfo`, a function that does not exist anywhere in MV (it is set directly in `skill.onScheduledTargetHit` at `mod_modular_vanilla/hooks/skills/skill.nut:619`). Modders attempting to hook `MV_initHitInfo` will fail on load.
  - `ReadMe.md:75` titles the `MV_getCurrentAttackInfo` subsection `#### MV_getCurrentHitInfo`.
  - `ReadMe.md:52` misspells `buildPropertiesForBeingHit` as `builtPropertiesForBeingHit`.
- Evidence: `ReadMe.md:44, 52, 75`; `mod_modular_vanilla/hooks/skills/skill.nut:619`.
- Refutation tried: Grepped all of `<mod>` for `MV_initHitInfo` — only present in `ReadMe.md:44`.
- Reproduce: Read `ReadMe.md` lines 44, 52, and 75.
- Cause: slip (stale/copy-pasted documentation).

---

## Replaced functions

| Function | Status | Replacement vs wrapper |
| --- | --- | --- |
| `scripts/skills/skill :: getFatigueCost` (`mod_modular_vanilla/hooks/skills/skill.nut:24`) | Changed on purpose (VanillaFix: round float before `ceil`); see **A1-10** | Needs replacing — vanilla applies `Math.ceil` before returning an integer, so a wrapper cannot recover the un-ceiled float without recomputing the whole function. |
| `scripts/skills/skill :: getHitchance` (`mod_modular_vanilla/hooks/skills/skill.nut:264`) | Changed on purpose (redirects to `MV_getHitchance` for DRY hit-chance calculation and `MV_HitChanceMin`/`Max`) | Needs replacing — must delegate to `MV_getHitchance` so hooks on `MV_getHitchance`/`MV_getDiversionChance` and custom bounds apply consistently. |
| `scripts/skills/skill :: attackEntity` (`mod_modular_vanilla/hooks/skills/skill.nut:462`) | Changed on purpose (modularized with `MV_AttackInfo` and `MV_*` hooks; uses `defenderProperties.RerollDefenseChance`); see **A1-1**, **A1-2**, **A1-4**, **A1-5**, **A1-6**, **A1-8**, **A1-9** | Needs replacing — splits a 320-line monolithic function into modular hooks and threads `MV_AttackInfo` across intermediate steps. |
| `scripts/skills/skill :: onScheduledTargetHit` (`mod_modular_vanilla/hooks/skills/skill.nut:581`) | Changed on purpose (calls `MV_getDamageRegular`/`Armor`/`Direct`, populates `hitInfo.MV_PropertiesForUse`/`Defense`); see **A1-4**, **A1-7**, **A1-11** | Needs replacing — vanilla creates `hitInfo` locally and rolls damage inline before `onBeforeTargetHit`, so a wrapper cannot substitute the damage functions or inject properties before `onBeforeTargetHit`. |

---

## Structural observations

1. **Global `Const.Combat` bounds instead of `CharacterProperties` (`mod_modular_vanilla/hooks/config/character.nut:14-17`, `hooks/skills/skill.nut:259, 532-533`):** Storing `MV_HitChanceMin`, `MV_HitChanceMax`, `MV_DiversionHitChanceAdd`, and `MV_DiversionDamageMult` as globals prevents per-actor customization, broke vanilla 1.5.2's `HitChanceOnDiversion`/`DamageTotalOnDiversionMult`, and forces mods like Hardened to do global switcheroo hacks in wrappers around *both* `MV_getHitchance` and `attackEntity` (`mod_hardened/api/hooks/skills/skill.nut:35-44, 146-155`).
2. **Always-clamping `MV_getHitchance` blocks composition (`mod_modular_vanilla/hooks/skills/skill.nut:259, 528-539`):** Because `MV_getHitchance` has no unclamped mode, `attackEntity` double-clamps diverted shots and drops the `defense > -100 && skill > -100` check, and mods wanting raw hit chance (e.g. Hardened's uncapped tooltip at `mod_hardened/hooks/entity/tactical/actor.nut:47-50`) must temporarily overwrite the global cap.
3. **Weakref push-only stack for `MV_getCurrentAttackInfo` (`mod_modular_vanilla/hooks/states/tactical_state.nut:5, 25-35`, `hooks/skills/skill.nut:284, 470`):** Relying on weakref lifetime in a launch-order array instead of scoping active entries around `attackEntity` and delayed callbacks (`onScheduledTargetHit`, `onShieldHit`) leaks in-flight ranged attacks into unrelated events, breaks under overlapping projectiles, grows unboundedly, and forces consumers like Reforged (`rf_whimpering_veil_effect.nut:56`) to validate `User`/`Target` manually.
4. **`MV_getDamage*` cannot be shared with AI (`getExpectedDamage`) or tooltips (`getDefaultTooltip`) (`mod_modular_vanilla/hooks/skills/skill.nut:67-96`, vanilla `scripts/skills/skill.nut:461-466, 733-767`):** Base MV's `MV_getDamage*` formulas match vanilla `getExpectedDamage` and `getDefaultTooltip` (no contradiction in base MV), but because `MV_getDamageRegular`/`Armor` roll `Math.rand` inline, mods changing damage through those hooks will silently diverge from AI scoring and tooltips unless they also hook `getExpectedDamage` and `getDefaultTooltip`.
5. **Incomplete modularization of diversion and miss handling (`mod_modular_vanilla/hooks/skills/skill.nut:125-136, 321-416`):** `MV_getDiversionTarget` duplicates the diversion-chance formula instead of calling `MV_getDiversionChance` and rolls inline, while `MV_onAttackEntityMissed` keeps diversion, shield-hit, and full-miss logic in one 95-line block; downstream mods like Hardened resort to mocking `::Math.rand`, `::Math.ceil`, and `getBlockedTiles` (`mod_hardened/hooks/skills/skill.nut:194-221`) to observe cover rolls.

---

## Code quality

- `mod_modular_vanilla/hooks/skills/skill.nut:513-515`: dead locals `defense`, `levelDifference`, and `distanceToTarget` in `attackEntity`; also redundantly calls `_targetEntity.getDefense(...)` right before `MV_getHitchance` calls it again at `:230`.
- `mod_modular_vanilla/hooks/skills/skill.nut:252`: dead local `userTile` in `MV_getHitchance`.
- `mod_modular_vanilla/hooks/skills/skill.nut:479, 486`: dead local `astray` in `attackEntity` (assigned, never read; `attackInfo.IsAstray` is used instead).
- `mod_modular_vanilla/hooks/skills/skill.nut:536-539`: leftover commented-out vanilla code in `attackEntity`.
- `mod_modular_vanilla/hooks/skills/skill.nut:127-130`: `MV_getDiversionTarget` calls `buildPropertiesForUse` before checking whether `blockedTiles.len() != 0`, doing unnecessary work when called standalone on unblocked targets.
- `mod_modular_vanilla/hooks/skills/skill.nut:103, 189, 229, 235, 331, 350, 530`: accesses `this.m.IsRanged` directly while `:74, 87, 95, 480` use `this.isRanged()`.
- `mod_modular_vanilla/hooks/skills/skill.nut:678`: comment on `getQueryTargetValueMult` says `"Must return the new value"` when it returns a multiplier (default `1.0`).
- `mod_modular_vanilla/hooks/config/tactical.nut:11`: missing comma after `Target = null` in `MV_AttackInfo` (valid Squirrel, inconsistent with surrounding entries).

---

## Bugs elsewhere

- **A1-V1** [confirmed] Vanilla `scripts/skills/skill.nut:1626` (copied by MV in `mod_modular_vanilla/hooks/skills/skill.nut:408`): in Arena mode on a big miss (`toHit >= 90 || _targetEntity.getHitpointsPct() <= 0.1`), indexes `this.Const.Sound.ArenaMiss` using `this.Const.Sound.ArenaBigMiss.len() - 1` instead of indexing `ArenaBigMiss`, so big-miss crowd audio never plays.
- **A1-V2** [confirmed] Vanilla `scripts/skills/actives/assault_skill.nut:142`: in the non-delayed branch of `onUse` (e.g. off-screen or non-active-entity use against a staggered target), references `this._skill.getContainer()` instead of `this.getContainer()`, throwing a missing-index error.
- **A1-V3** [confirmed] Vanilla `scripts/ai/tactical/behavior.nut:295`: `TargetPriorityDebilitatedMult` checks `_entity.getSkills().hasSkill("effects.stunned") || _entity.getSkills().hasSkill("effects.sleeping")` on the acting `_entity` instead of `_target`.
- **A1-V4** [confirmed] Hardened `mod_hardened/api/hooks/skills/skill.nut:278-280`: `HD_isWeaponSkill()` takes no parameters but reads undefined `_skill.getItem()` instead of `this.getItem()`.

---

## Leads

- None beyond `leads/` (`hook_map.txt`, `vanilla_diff.md`, `api_use.txt`), all of which were checked against source.

---

## Coverage

- **Read in full (owned):**
  - `mod_modular_vanilla/hooks/ai/tactical/behavior.nut`
  - `mod_modular_vanilla/hooks/ai/tactical/behaviors/ai_attack_default.nut`
  - `mod_modular_vanilla/hooks/config/tactical.nut`
  - `mod_modular_vanilla/hooks/skills/skill.nut` (affordability preview parts at `:1-17`, `:684-686`, `:690-712` intentionally excluded per slice notes)
  - `mod_modular_vanilla/hooks/states/tactical_state.nut` (attack info parts `:1-36` reviewed; preview/onFinish parts out of scope)
  - `mod_modular_vanilla/ReadMe.md`
- **Read in full (reference/callers):**
  - Vanilla `scripts/skills/skill.nut`, `scripts/ai/tactical/behavior.nut`, `scripts/ai/tactical/behaviors/ai_attack_default.nut`, `scripts/skills/actives/assault_skill.nut`, `scripts/skills/actives/throw_spear_skill.nut`, `scripts/skills/actives/throw_javelin.nut`, `scripts/skills/actives/quick_shot.nut`, `scripts/skills/actives/shoot_bolt.nut`, `scripts/skills/actives/fire_handgonne_skill.nut`, `scripts/skills/actives/hail_skill.nut`, `scripts/skills/actives/split_man.nut`, `scripts/skills/effects/riposte_effect.nut`, `scripts/entity/tactical/enemies/spider_eggs.nut`
  - MSU `msu/hooks/skills/skill.nut`, `msu/utils/math.nut`, `msu/utils/skills.nut`
  - MV `hooks/skills/skill_container.nut`, `hooks/config/character.nut`
  - Hardened `api/hooks/skills/skill.nut`, `hooks/skills/skill.nut`, `api/hooks/ai/tactical/behavior.nut`, `hooks/ai/tactical/behavior.nut`
  - Reforged `scripts/ai/tactical/behaviors/ai_rf_attack_lunge.nut`, `ai_rf_attack_perforate.nut`, `scripts/skills/effects/rf_whimpering_veil_effect.nut`, `rf_bearded_blade_effect.nut`
  - Leads: `hook_map.txt`, `vanilla_diff.md`
- **Skimmed / targeted sections:**
  - Vanilla `scripts/config/tactical.nut`, `scripts/config/character.nut`, `scripts/config/sound.nut`, `scripts/config/faction_undead.nut`, `scripts/config/faction_southern.nut`, `scripts/config/faction_beasts.nut`, `scripts/contracts/contracts/arena_contract.nut`, `scripts/entity/tactical/actor.nut`, `scripts/states/tactical_state.nut`
  - MV `hooks/entity/tactical/actor.nut` (`onDamageReceived` and `MV_calc*` helpers)
  - Modern Hooks `modern_hooks/private_globals.nut`, `q_object.nut`, `squirrel_hooks.nut`
  - MSU `msu/utils/globals.nut`
  - Reforged `scripts/skills/perks/perk_rf_kingfisher.nut`; Hardened `hooks/entity/tactical/actor.nut`
  - Leads: `api_use.txt` (first 331 lines covering all A1 symbols)
- **Not covered:** Affordability preview hooks in `skill.nut` and `tactical_state.nut` (assigned to another slice).
