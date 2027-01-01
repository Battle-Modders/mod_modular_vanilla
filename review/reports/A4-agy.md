### A4-1 [major] [confirmed] `footwork` and `rotation` reduce AP cost by 2 instead of 1 with Goblin Grunt Potion (and nest the check under `IsFleetfooted`)
- Where: `mod_modular_vanilla/hooks/skills/actives/footwork.nut:5-13`, `mod_modular_vanilla/hooks/skills/actives/rotation.nut:5-13`
- Category: copy
- Scenario: A brother with the Reactive Leg Muscles mutation (`effects.goblin_grunt_potion`) and Footwork or Rotation has `ActionPointCost` reduced from 3 to 1 instead of 2. Additionally, if another mod sets `_properties.IsFleetfooted = false` while `effects.goblin_grunt_potion` is present, MV skips the AP cost reduction altogether whereas vanilla still applies it.
- Evidence:
  - Vanilla base AP cost is 3 for both skills (`scripts/skills/actives/footwork.nut:25`, `scripts/skills/actives/rotation.nut:23`).
  - Vanilla `onAfterUpdate` sets `this.m.ActionPointCost = 2` (a -1 reduction) unconditionally when `effects.goblin_grunt_potion` is present, outside the `IsFleetfooted` check (`scripts/skills/actives/footwork.nut:126-134`, `scripts/skills/actives/rotation.nut:68-76`), matching the effect tooltip (`scripts/skills/effects/goblin_grunt_potion_effect.nut:39`).
  - MV nests the potion check inside `if (_properties.IsFleetfooted)` and computes `::Math.min(this.m.ActionPointCost, ::Math.max(1, this.m.ActionPointCost - 2))` (`footwork.nut:9-12`, `rotation.nut:9-12`), turning base AP 3 into `Math.min(3, Math.max(1, 3 - 2)) == 1`.
- Refutation tried: Checked vanilla, MSU, MV, Reforged, and Hardened for any change raising base `ActionPointCost` of `footwork` or `rotation` from 3 to 4; none exists. Checked `goblin_grunt_potion_effect.nut:59`: it sets `_properties.IsFleetfooted = true`, so the nesting bug only triggers if another skill overrides `IsFleetfooted = false`, whereas the `- 2` bug occurs in normal vanilla + MV play.
- Reproduce: Start Anatomists campaign, give a brother the Goblin Grunt Potion (`misc.goblin_grunt_potion`) and the Footwork or Rotation perk; inspect the skill's AP cost (shows 1 AP instead of 2 AP).
- Cause: slip (author wrote `- 2` mistaking the target value `2` for the delta `-1`, and misplaced the closing brace of `if (_properties.IsFleetfooted)`).

### A4-2 [minor] [confirmed] All five `throw_*` `onUse` replacements omit `return true;`
- Where: `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:14-37`, `throw_daze_bomb_skill.nut:14-35`, `throw_fire_bomb_skill.nut:14-36`, `throw_holy_water.nut:14-37`, `throw_smoke_bomb_skill.nut:14-36`
- Category: copy
- Scenario: Calling `skill.use(_targetTile)` or wrapping `onUse` on any of the five thrown flask/bomb skills receives `null` (falsy) instead of `true`, causing callers that check whether the skill executed to treat it as failed.
- Evidence:
  - Vanilla returns `true` at the end of `onUse` in all five skills (`scripts/skills/actives/throw_acid_flask.nut:130`, `throw_daze_bomb_skill.nut:120`, `throw_fire_bomb_skill.nut:127`, `throw_holy_water.nut:129`, `throw_smoke_bomb_skill.nut:132`).
  - `skill.use` returns `this.onUse(user, _targetTile)` (`scripts/skills/skill.nut:725`, propagated by `mod_msu/msu/hooks/skills/skill.nut:361-365`).
  - MV replaces all five `onUse` functions with `@()` and omits `return true;`.
- Refutation tried: Checked vanilla callers (`scripts/states/tactical_state.nut:1581`, `scripts/ai/tactical/behaviors/ai_throw_bomb.nut:108`): they ignore the return value of `use()`, so vanilla play does not crash; however, mods wrapping `onUse` (`if (!__original(...))`) or AI behaviors checking `if (this.m.Skill.use(...))` (standard pattern in vanilla `ai_explode_corpse.nut:87` and Reforged `ai_rf_command.nut:377`) break.
- Reproduce: Equip a Fire Pot, Acid Flask, Flash Pot, Smoke Pot, or Holy Water and call `skill.use(targetTile)`; observe return value is `null` instead of `true`.
- Cause: structure (wholesale `@()` replacements of `onUse` instead of wrapping `__original`; copy-pasted across all five files without the return statement).

### A4-3 [minor] [confirmed] `assault_skill.onUse` resets `Name` before the scheduled second attack runs
- Where: `mod_modular_vanilla/hooks/skills/actives/assault_skill.nut:19-25`
- Category: state
- Scenario: When a character uses Assault (Poleaxe) on a visible staggered target during their turn, the first strike logs as `"Impale"`, but the scheduled second strike 275ms later logs as `"Assault"` instead of `"Strike"`.
- Evidence:
  - Vanilla `scripts/skills/actives/assault_skill.nut:117-125` calls `this.setStrikeInfo()` (`this.m.Name = "Strike"`, `:194`), sets `this.m.IsSecondAttack = true`, schedules the second attack 275ms later (`:125-137`), and returns `true` (`:138`).
  - Inside the 275ms callback (`:133-134`), `_skill.attackEntity(_user, target)` logs `this.getName()` (`mod_modular_vanilla/hooks/skills/skill.nut:165-174`) and then calls `_skill.setImpaleInfo()` (which MV hooks at `assault_skill.nut:30-37` to reset `Name` after the second attack).
  - MV `assault_skill.nut:22-23` calls `this.resetField("Name")` unconditionally immediately after `__original` returns, resetting `m.Name` from `"Strike"` back to `"Assault"` 275ms before the second attack executes, contradicting MV's own comment (`:16-18`: "This is relevant when no second attack was performed").
- Refutation tried: Verified vanilla `assault_skill.nut:125-137` does not call `setStrikeInfo()` again inside the callback; verified `if (!this.m.IsSecondAttack)` would still reset `Name` in both the no-second-attack path and the synchronous `else` path (`:140-150`, where `IsSecondAttack` is already set back to `false` at `:148`).
- Reproduce: Equip a Poleaxe, stagger an enemy, use Assault on it during the actor's turn, and read the tactical combat log for the two hits.
- Cause: slip (missing `if (!this.m.IsSecondAttack)` guard around `this.resetField("Name")` at `assault_skill.nut:23`).

### A4-4 [minor] [confirmed] `cascade_skill` and `hail_skill` 200ms callback skips restoring `IsDoingAttackMove` (and `setBusy(false)`) on early return
- Where: `mod_modular_vanilla/hooks/skills/actives/cascade_skill.nut:35-47`, `mod_modular_vanilla/hooks/skills/actives/hail_skill.nut:40-52`
- Category: lifetime
- Scenario: During a visible on-turn Cascade or Hail attack, `this.m.IsDoingAttackMove` is set to `false` (`cascade_skill.nut:26`, `hail_skill.nut:31`). If `_user` dies during the second strike at 100ms (e.g. Riposte) and is later resurrected (undead), or if the skill is removed from its container before 200ms and later reused (the delayed-attack mod case cited in MV's comment at `:13-15`), the 200ms callback returns early at `:37-38` / `:42-43`, leaving `m.IsDoingAttackMove == false` permanently (it is not in `::MSU.Skills.SoftResetFields`, `mod_msu/msu/utils/skills.nut:7-13`). If `onUse` is invoked outside `skill.use` (or if MSU stops clearing `IsBusy` in `onAnySkillExecuted`), `_user.getSkills().setBusy(false)` is also skipped when the skill loses its container while `_user` lives.
- Evidence:
  - Vanilla restores `_skill.m.IsDoingAttackMove = true;` unconditionally in the 200ms callback (`scripts/skills/actives/cascade_skill.nut:93`, `scripts/skills/actives/hail_skill.nut:106`).
  - MV moves the guard `if (!_user.isAlive() || ::MSU.isNull(_skill.getContainer())) return;` above `_skill.m.IsDoingAttackMove = true;` and `_skill.getContainer().setBusy(false);` (`cascade_skill.nut:37-46`, `hail_skill.nut:42-51`).
- Refutation tried: Checked `mod_msu/msu/hooks/skills/skill_container.nut:35-36,141-147` and `mod_msu/msu/hooks/skills/skill.nut:363`: MSU's `onAnySkillExecuted` resets `IsBusy = false` right after `onUse` returns, which prevents an `IsBusy` softlock during normal `use()`, so the confirmed persistent effect in normal play is `m.IsDoingAttackMove` staying `false`.
- Reproduce: Have an enemy or bro with a Three-Headed Flail use Cascade/Hail into a Riposte that kills them on hit 2 (100ms), resurrect them (or remove and re-add the skill before 200ms), and use the skill again; the attack lunge animation no longer plays.
- Cause: slip (early `return` placed ahead of state cleanup).

### A4-5 [minor] [confirmed] `shoot_bolt` and `shoot_stake` `softReset` wrappers drop the boolean return value and log duplicate warnings if base values aren't saved
- Where: `mod_modular_vanilla/hooks/skills/actives/shoot_bolt.nut:27-31`, `mod_modular_vanilla/hooks/skills/actives/shoot_stake.nut:17-21`
- Category: hook
- Scenario: Calling `skill.softReset()` on `shoot_bolt` or `shoot_stake` returns `null` instead of `true`/`false`, and if called before `saveBaseValues()`, calls `this.resetField("DirectDamageMult")` after `__original()` already returned `false`, printing a second warning and stack trace.
- Evidence:
  - MSU's `softReset` returns `false` when `!this.m.IsBaseValuesSaved` and `true` on success (`mod_msu/msu/hooks/skills/skill.nut:169-184`).
  - MV's wrappers (`shoot_bolt.nut:27-31`, `shoot_stake.nut:17-21`) call `__original(); this.resetField("DirectDamageMult");` without checking or returning `__original()`'s result.
- Refutation tried: Checked all callers of `softReset` in MSU (`skill_container.nut:15,320`), MV, Reforged, and Hardened; none currently inspect the return value, so this only manifests for mod callers checking `if (skill.softReset())` or calling `softReset()` before `setContainer`.
- Reproduce: Instantiate `shoot_bolt`, attach it to a container, and check `skill.softReset() == true` (evaluates to `false` because it returns `null`).
- Cause: slip.

### A4-6 [minor] [confirmed] `rupture.onAfterUpdate` adds an AP cost reduction that vanilla does not have
- Where: `mod_modular_vanilla/hooks/skills/actives/rupture.nut:3-13`
- Category: copy
- Scenario: If another mod increases `rupture`'s base `ActionPointCost` above 5 (e.g. to 6) expecting vanilla's `rupture` behavior (no AP reduction from Polearm Mastery), MV silently reduces `ActionPointCost` by 1 when `_properties.IsSpecializedInPolearms` is true.
- Evidence:
  - Vanilla `scripts/skills/actives/rupture.nut:42` sets `ActionPointCost = 5`, and `scripts/skills/actives/rupture.nut:100-103` only modifies `FatigueCostMult` (never touches `ActionPointCost`).
  - MV `mod_modular_vanilla/hooks/skills/actives/rupture.nut:8-11` adds `if (this.getBaseValue("ActionPointCost") > 5) { this.m.ActionPointCost -= 1; }` under a comment claiming only to convert vanilla's field-setting to incremental changes (`:2`).
  - Reforged explicitly overwrites MV's `rupture.onAfterUpdate` to remove this added AP reduction (`mod_reforged/hooks/skills/actives/rupture.nut:17-26`).
- Refutation tried: With vanilla's base `ActionPointCost = 5`, `getBaseValue("ActionPointCost") > 5` is `false`, so vanilla + MV gameplay is unaffected; the divergence triggers only when a mod raises `rupture`'s base AP cost above 5.
- Reproduce: Hook `rupture.create` to set `this.m.ActionPointCost = 6`, give the actor `perk.mastery.polearm`, and inspect `rupture.getActionPointCost()` (5 with MV vs 6 in vanilla).
- Cause: slip (copy-pasted the polearm `onAfterUpdate` template from `impale`/`hook`/`repel` without noticing `rupture` lacks AP reduction in vanilla).

### A4-7 [minor] [confirmed] `geomancy_once_skill.updateTiles` declares `@(__original)` but never calls `__original`
- Where: `mod_modular_vanilla/hooks/skills/actives/geomancy_once_skill.nut:5-14`
- Category: hook
- Scenario: Any earlier hook on `geomancy_once_skill.updateTiles` is silently dropped, while the hook signature `@(__original)` falsely declares a wrapper and retains an unused closure reference to the previous implementation.
- Evidence:
  - `mod_modular_vanilla/hooks/skills/actives/geomancy_once_skill.nut:5`: `q.updateTiles = @(__original) { function updateTiles() { ... } }.updateTiles;`, with no call to `__original` in lines 6-14.
  - Modern Hooks passes `oldFunction` into the wrapper whenever the parameter list has length 2 (`mod_modern_hooks/modern_hooks/q_object.nut:282-285,302`).
- Refutation tried: Verified there is no call to `__original` anywhere in the file, and verified `updateTiles` could actually be a real wrapper by temporarily swapping `::Time.scheduleEvent` to redirect `TimeUnit.Real` -> `TimeUnit.Virtual` around `__original()`.
- Reproduce: Hook `scripts/skills/actives/geomancy_once_skill` `updateTiles` in a mod running before MV (or inspect `hook_map.txt:96`); the earlier hook never executes.
- Cause: slip (left `@(__original)` on an overwrite body).

## Replaced functions

| Function | Status | Replacement vs wrapper |
|---|---|---|
| `cascade_skill :: onUse` (`cascade_skill.nut:16`) | Changed on purpose (VanillaFix: `_user.isAlive()` and container null checks, `activeEntity != null`); see A4-4 | Needs replacing: fixes lie inside both inline scheduled closures, the `else` branch, and the `activeEntity` branch condition |
| `corpse_explosion_skill :: onUse` (`corpse_explosion_skill.nut:5`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`) | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original(_user, _targetTile)`, restore |
| `fire_mortar_skill :: onUse` (`fire_mortar_skill.nut:5`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`) | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original(_user, _targetTile)`, restore |
| `fire_mortar_skill :: updateImpact` (`fire_mortar_skill.nut:30`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`, `MSU.Array.rand`) | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original()`, restore |
| `geomancy_once_skill :: updateTiles` (`geomancy_once_skill.nut:5`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`, `MSU.Array.rand`); see A4-7 | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original()`, restore |
| `hail_skill :: onUse` (`hail_skill.nut:21`) | Changed on purpose (VanillaFix: `_user.isAlive()` and container null checks, `activeEntity != null`); see A4-4 | Needs replacing: fixes lie inside both inline scheduled closures, the `else` branch, and the `activeEntity` branch condition |
| `lightning_storm_skill :: updateImpact` (`lightning_storm_skill.nut:5`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`, `MSU.Array.rand`) | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original()`, restore |
| `lightning_storm_skill :: onImpact` (`lightning_storm_skill.nut:19`) | Changed on purpose (`TimeUnit.Real` -> `TimeUnit.Virtual`) | Could be a wrapper: temporarily swap `::Time.scheduleEvent` to force `::TimeUnit.Virtual`, call `__original(_tag)`, restore |
| `throw_acid_flask :: onUse` (`throw_acid_flask.nut:14`) | Changed on purpose (`TimeUnit.Virtual`, sync delay to projectile); see A4-2 | Could be a wrapper: temporarily swap `::Tactical.spawnProjectileEffect` (capture delay, default 1) and `::Time.scheduleEvent` (substitute `Virtual` + delay), call `__original` |
| `throw_daze_bomb_skill :: onUse` (`throw_daze_bomb_skill.nut:14`) | Changed on purpose (`TimeUnit.Virtual`, sync delay to projectile); see A4-2 | Could be a wrapper: same temporary swap of `spawnProjectileEffect` and `scheduleEvent` around `__original` |
| `throw_fire_bomb_skill :: onUse` (`throw_fire_bomb_skill.nut:14`) | Changed on purpose (`TimeUnit.Virtual`, sync delay to projectile); see A4-2 | Could be a wrapper: same temporary swap of `spawnProjectileEffect` and `scheduleEvent` around `__original` |
| `throw_holy_water :: onUse` (`throw_holy_water.nut:14`) | Changed on purpose (`TimeUnit.Virtual`, sync delay to projectile); see A4-2 | Could be a wrapper: same temporary swap of `spawnProjectileEffect` and `scheduleEvent` around `__original` |
| `throw_smoke_bomb_skill :: onUse` (`throw_smoke_bomb_skill.nut:14`) | Changed on purpose (`TimeUnit.Virtual`, sync delay to projectile); see A4-2 | Could be a wrapper: same temporary swap of `spawnProjectileEffect` and `scheduleEvent` around `__original` |
| `voice_of_davkul_skill :: onUse` (`voice_of_davkul_skill.nut:4`) | Same as vanilla 1.5.2 (vanilla `:62` already checks `a.getBackground() != null`) | Does not need hooking at all (obsolete fix) |
| `footwork :: onAfterUpdate` (`footwork.nut:3`) | A4-1 (subtracts 2 AP instead of 1; nested under `IsFleetfooted`) | Needs replacing: vanilla assigns `FatigueCostMult` and `ActionPointCost` absolutely |
| `rotation :: onAfterUpdate` (`rotation.nut:3`) | A4-1 (subtracts 2 AP instead of 1; nested under `IsFleetfooted`) | Needs replacing: vanilla assigns `FatigueCostMult` and `ActionPointCost` absolutely |
| `rupture :: onAfterUpdate` (`rupture.nut:3`) | A4-6 (adds AP reduction for base AP > 5 absent in vanilla) | Needs replacing: vanilla assigns `FatigueCostMult` absolutely |
| `smite_skill :: onAfterUpdate` (`smite_skill.nut:3`) | Undocumented vanilla bug fix (vanilla `smite_skill.nut:96-111` has a broken nested function making `onAfterUpdate` a no-op) | Needs replacing: vanilla body is broken and sets fields absolutely |
| `split_shield :: onAfterUpdate` (`split_shield.nut:3`) | Changed on purpose (2H AP=6 moved to `onItemSet` `:14-23`, reading `this.getItem()` instead of Mainhand each update) | Needs replacing: vanilla assigns `FatigueCostMult` and `ActionPointCost` absolutely |
| `aimed_shot :: onAfterUpdate`, `quick_shot :: onAfterUpdate` (`aimed_shot.nut:3`, `quick_shot.nut:3`) | Changed on purpose (base `MaxRange` moved to `onItemSet`, `+= 1` in `onAfterUpdate`; differs only if item `RangeMax` changes after equip) | Needs replacing: vanilla assigns `MaxRange` and `FatigueCostMult` absolutely |
| `assault_skill`, `hook`, `impale`, `reap_skill`, `repel`, `strike_skill` `:: onAfterUpdate` | Changed on purpose (`getBaseValue("ActionPointCost") > 5` -> `-= 1` instead of absolute `5 : 6`; differs for modded base AP != 6) | Needs replacing: vanilla assigns `FatigueCostMult` and `ActionPointCost` absolutely |
| `deathblow_skill`, `estoc_stab_skill`, `perforate_skill`, `puncture`, `skewer_skill`, `stab` `:: onAfterUpdate` | Changed on purpose (MSU `softReset` now resets AP/FatigueMult if Dagger Mastery is lost; vanilla lacked an `else` reset) | Needs replacing: vanilla assigns `FatigueCostMult` and `ActionPointCost` absolutely |

*(All other 61 mechanical `onAfterUpdate` conversions—including `shoot_bolt`, `shoot_stake`, `reload_handgonne_skill`, `hail_skill`, `lash_skill`, and the pure `FatigueCostMult` skills—are functionally equivalent to vanilla for vanilla weapons/skills and need replacing because vanilla sets fields absolutely. Note: `hail_skill.nut:8-13` and `lash_skill.nut:8-13` still set `IsShieldRelevant` absolutely because MSU does not soft-reset it; all 7 ranged skills `aimed_shot`, `quick_shot`, `shoot_bolt`, `shoot_stake`, `sling_stone_skill`, `throw_axe`, `throw_javelin` still set `AdditionalAccuracy = this.m.Item.getAdditionalAccuracy()` absolutely in `onAfterUpdate`; all 8 `golem_*_skill` subclasses inherit the hooked `onAfterUpdate` cleanly; no non-active vanilla skill modifies these 5 cost/range fields in `onUpdate`/`onAfterUpdate`.)*

## Structural observations

1. **Wholesale `@()` replacements for single-argument `TimeUnit.Real` -> `TimeUnit.Virtual` fixes**: 11 functions across 9 active files (`corpse_explosion_skill.nut`, `fire_mortar_skill.nut`, `geomancy_once_skill.nut`, `lightning_storm_skill.nut`, and all 5 `throw_*` skills) duplicate entire vanilla function bodies solely to switch `TimeUnit.Real` to `TimeUnit.Virtual` (and sync projectile delay in `throw_*`). This directly caused A4-2 (all 5 `throw_*` hooks dropped `return true;`), A4-7 (unused `__original`), and breaks compatibility with any earlier hook on those functions.
2. **Inconsistent AP-clamping across incremental `onAfterUpdate` conversions**: Dagger skills split between guarded `if (this.m.ActionPointCost > 1)` (`deathblow_skill.nut:8`, `puncture.nut:8`, `stab.nut:8`) and unguarded `this.m.ActionPointCost -= 1` (`estoc_stab_skill.nut:8`, `perforate_skill.nut:8`, `skewer_skill.nut:8`); polearm skills check `this.getBaseValue("ActionPointCost") > 5` (`impale.nut:8` etc.), which still lets another mod's AP reduction drop `ActionPointCost` to 0 or negative (`scripts/skills/skill.nut:325-348` does not floor AP cost); `reload_handgonne_skill.nut:8` and `footwork.nut:11`/`rotation.nut:11` use `Math.min(x, Math.max(1, x - k))`. A shared helper or uniform convention would avoid drift and bugs like A4-1.
3. **Non-`SoftResetFields` attributes handled inconsistently**: `shoot_bolt.nut:27-31` and `shoot_stake.nut:17-21` hook `softReset` to make `DirectDamageMult` incremental, whereas `hail_skill.nut:8-13` and `lash_skill.nut:8-13` still assign `IsShieldRelevant` absolutely in an `else` branch, and 7 ranged skills (`aimed_shot.nut:5`, `quick_shot.nut:5`, `shoot_bolt.nut:15`, `shoot_stake.nut:5`, `sling_stone_skill.nut:5`, `throw_axe.nut:5`, `throw_javelin.nut:5`) still assign `AdditionalAccuracy` absolutely in `onAfterUpdate` instead of using `onItemSet` + `softReset`.
4. **No automated check for obsolete vanilla fixes when bumping `vanilla >= 1.5.2-3`**: `voice_of_davkul_skill.nut:4-21` carries an entire `@()` overwrite for a null check that vanilla 1.5.2 already includes (`scripts/skills/actives/voice_of_davkul_skill.nut:62`).

## Code quality

- `mod_modular_vanilla/hooks/skills/actives/voice_of_davkul_skill.nut:1-22`: Entire file is obsolete under `vanilla >= 1.5.2-3` (`scripts/skills/actives/voice_of_davkul_skill.nut:62` already checks `a.getBackground() != null`) and needlessly overwrites `onUse`.
- `mod_modular_vanilla/hooks/skills/actives/split_shield.nut:18`: Allocates a throwaway `::new(::IO.scriptFilenameByHash(this.ClassNameHash))` instance on every equip of any 2H weapon with Split Shield just to read default `ActionPointCost`.
- `mod_modular_vanilla/hooks/skills/actives/smite_skill.nut:2`: Missing a `// VanillaFix:` comment explaining that replacing `onAfterUpdate` also fixes vanilla's broken nested function (`scripts/skills/actives/smite_skill.nut:96-111`).
- `mod_modular_vanilla/hooks/skills/actives/cascade_skill.nut:22-24`, `hail_skill.nut:27-29`: Can use `::Tactical.TurnSequenceBar.isActiveEntity(_user)` (already used in `slash_lightning.nut:29`) instead of manually checking `activeEntity != null && activeEntity.getID() == _user.getID()`.
- `mod_modular_vanilla/hooks/skills/actives/throw_acid_flask.nut:24-27`, `throw_holy_water.nut:24-27`: Still use `targetEntity.getTile()` / `targetEntity.getPos()` (unlike the other 3 bombs which use `_targetTile`), matching vanilla but needlessly dereferencing `targetEntity`.

## Bugs elsewhere

- `A4-V1` — Vanilla, `scripts/skills/actives/smite_skill.nut:96-111`: `onAfterUpdate` declares a nested `function onAfterUpdate( _properties )` and never calls it, so Hammer/Polearm Mastery never reduce Smite's AP or fatigue cost in vanilla (confirmed; MV replaces `onAfterUpdate` with a working body).
- `A4-V2` — Vanilla, `scripts/skills/actives/assault_skill.nut:142`: The synchronous `else` branch checks `this._skill.getContainer() != null` instead of `this.getContainer() != null`, throwing a missing-index error when Assault hits a staggered target off-turn or out of sight; also `:115-138` calls `setBusy(true)` and schedules the 275ms callback even if the target died on hit 1, never calling `setBusy(false)` inside the callback (confirmed).
- `A4-V3` — Vanilla (copied by MV), `scripts/skills/actives/corpse_explosion_skill.nut:129,138,149` (MV `corpse_explosion_skill.nut:12,22`): `onDestroyFleshCradle` and `onApply` are both scheduled at 250ms, so `onDestroyFleshCradle` sets `IsDestroyed = true` immediately before `onApply` checks `!getIsDestroyed()`, logging "causes a corpse to explode!" instead of "causes a flesh cradle to explode!" (confirmed).
- `A4-V4` — Reforged, `mod_reforged/inherit_helper.nut:54-73`: `slingItemSkill`'s `onUse` omits `return true;`, so all five slung flask/bomb skills return `null` from `onUse`/`use` (confirmed).
- `A4-V5` — MSU, `mod_msu/msu/hooks/skills/skill_container.nut:35-36,141-147` and `mod_msu/msu/hooks/skills/skill.nut:361-363`: `skill.use` runs `container.onAnySkillExecuted` right after `onUse` returns, which calls `callSkillsFunction` and unconditionally resets `this.m.IsBusy = false` and `this.m.BusyStack = 0`, immediately undoing `setBusy(true)` set by delayed skills in `onUse` (confirmed).

## Leads

- `geomancy_once_skill.nut:5` takes `__original` and never calls it: **Valid** — reported as **A4-7** (misleading wrapper signature that silently drops earlier hooks; `updateTiles` could be a real wrapper swapping `::Time.scheduleEvent`).
- `cost_conversion.md`, `rupture`: MV writes `ActionPointCost`, vanilla doesn't: **Valid** — reported as **A4-6** (no-op for vanilla's base AP 5, but changes behavior if a mod sets base AP > 5; Reforged had to overwrite it).
- `cost_conversion.md`, `split_shield`: vanilla writes `ActionPointCost` and reads mainhand, MV doesn't there: **Not a bug (intentional move)** — MV moves the 2H `ActionPointCost = 6` assignment to `onItemSet` (`split_shield.nut:14-23`, before MSU's `saveBaseValues`), checking `this.getItem().getBlockedSlotType() != null`; equivalent for all vanilla weapons, differing only if added without an item, from a non-mainhand item, or if `BlockedSlotType` changes post-equip (listed in Replaced functions).
- `cost_conversion.md`, "Not converted": `gore_skill` sets `MaxRange` in `onUpdate`: **Valid gap** — `scripts/skills/actives/gore_skill.nut:105-119` assigns `this.m.MaxRange = 10` (round 1) / `6` (other rounds) absolutely instead of `+= 4` on round 1, clobbering earlier `onUpdate` range modifiers (note `README.md:190` only promises `ActionPointCost` and `FatigueCostMult`, though MV did convert `MaxRange` on `aimed_shot`/`quick_shot`).

*(Regarding `Time.scheduleEvent` with `TimeUnit.Virtual`: checked all 9 active files MV converted—`corpse_explosion_skill`, `fire_mortar_skill`, `geomancy_once_skill`, `lightning_storm_skill`, and all 5 `throw_*` skills. MV did not miss any `Time.scheduleEvent` call inside those classes; switching from `Real` to `Virtual` matches the AI's `declareAction`/`declareEvaluationDelay` which use `Time.getVirtualTime()` (`scripts/ai/tactical/agent.nut:145-158`), pauses cleanly when combat is paused, and is cleared by `Time.clearEvents()` on immediate retreat (`tactical_state.nut:379,2781`) and `onFinish()` (`:277`), with no new failure mode when battle ends in between.)*

## Coverage

- **Read in full (all 87 owned files):** All 23 non-mechanical files in `mod_modular_vanilla/hooks/skills/actives/` (`aimed_shot`, `assault_skill`, `cascade_skill`, `charm_skill`, `cleave`, `corpse_explosion_skill`, `fire_mortar_skill`, `gash_skill`, `geomancy_once_skill`, `hail_skill`, `lightning_storm_skill`, `quick_shot`, `shoot_bolt`, `shoot_stake`, `slash_lightning`, `split_shield`, `throw_acid_flask`, `throw_daze_bomb_skill`, `throw_fire_bomb_skill`, `throw_holy_water`, `throw_smoke_bomb_skill`, `voice_of_davkul_skill`, `whip_skill`) read individually alongside their vanilla counterparts; all remaining 64 mechanical files read in full via `leads/cost_conversion.md` and direct full-line grep of `mod_modular_vanilla/hooks/skills/actives/`.
- **Additional files checked:** `README.md`, `scripts/!mods_preload/mod_modular_vanilla.nut`, `mod_modular_vanilla/hooks/native/World.nut`; vanilla `skill.nut`, `skill_container.nut`, `item.nut`, `actor.nut`, `player.nut`, `tactical_state.nut`, `goblin_grunt_potion_effect.nut`, `charmed_effect.nut`, `gore_skill.nut`, `smite_skill.nut`, `footwork.nut`, `rotation.nut`, `rupture.nut`, `deathblow_skill.nut`, `estoc_stab_skill.nut`, `perforate_skill.nut`, `puncture.nut`, `skewer_skill.nut`, `stab.nut`, `reload_handgonne_skill.nut`, all 8 `golem_*_skill.nut`, `envoy.nut`, `firstborn.nut`, `goblin_pike.nut`, `named_goblin_pike.nut`, `named_crossbow.nut`, `ai_charm.nut`, `ai_throw_bomb.nut`, `ai_mortar.nut`, `ai_lightning_storm.nut`, `ai_explode_corpse.nut`, `agent.nut`; MSU `skill.nut`, `skill_container.nut`, `utils/skills.nut`, `turn_sequence_bar.nut`, `msu.nut`; Modern Hooks `q_object.nut`; Reforged `rupture.nut`, `footwork.nut`, `rotation.nut`, `throw_acid_flask.nut`, `rf_sling_acid_flask_skill.nut`, `inherit_helper.nut`; Hardened `footwork.nut`, `slash_lightning.nut`, `throw_fire_bomb_skill.nut`, `throw_acid_flask.nut`, `main_hardened.nut`.
- **Not covered:** None within slice A4.
