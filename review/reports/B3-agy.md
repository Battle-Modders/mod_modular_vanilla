### 1. Answer

**Yes — for 6 of the 10 subsystems (Attack, Damage & Injuries, Morale, Cost Preview, Cost Conversion of Actives, and Base Items), plus an organizational replacement of Vanilla Fixes; Movement, Events, and Load Order/Packaging should be improved in place.**

Today's MV mostly slices vanilla's monolithic functions into smaller methods while keeping vanilla's underlying control flow and state model: binary hit/miss branching, RNG-embedded damage helpers, live-actor `update()` mutation for previews, 81 hand-maintained active overrides, runtime parent-table mutation for base items, and unseparated inline vanilla fixes. That structure directly produces the majority of the verified structural defects (`A1-3`, `A1-4`, `A1-7`, `A1-8`, `G1-1`, `A2-1`, `A2-5`, `G2-2`, `G3-3`, `G3-4`, `A4-3`, `A4-4`, `A5-3`, `G5-3`, `A5-6`) and forces Reforged and Hardened into `::Math.rand` / `MV_applyInjury` / `checkMorale` mocks, global constant swaps (`MV_HitChanceMax`), `try/catch` preview restoration, `hooks_last` races, and hook-sniping. Replacing those six core abstractions (while keeping lightweight hookable methods on vanilla classes for hot-path performance and skill-level overrides) eliminates entire defect classes and modder workarounds that patching in place cannot fix.

---

### 2. Verdict per Subsystem

| Subsystem | Verdict | Main reason |
|---|---|---|
| Attack | **Replace** | Binary `isHit` control flow, hardcoded log/miss branches, clamped-only hit chance, and weakref list (`skill.nut:209,462`, `tactical_state.nut:5`) cannot support third outcomes (Test Case 1), cover-roll hooks, or concurrent projectiles cleanly without shifting to a staged Attack Context + Outcome Registry. |
| Damage and injuries | **Replace** | RNG is embedded inside `MV_getDamage*` (`skill.nut:67-96`), `onBeforeDamageReceived` mixes pure math with side effects, `getExpectedDamage`/`getDefaultTooltip` remain divergent, injury pre-checks are hardcoded (`actor.nut:479`), and `lindwurm_tail.getSkills` flag-hijacking breaks callers (`lindwurm_tail.nut:9`, `A2-1`/`A2-5`). Needs a pure damage core + simulation flag + explicit skill-container delegation. |
| Morale | **Replace** | `checkMorale` rolls inline with no `MoraleCheck` context (causing the Better Combat Log conflict), `MV_ForbiddenMoraleStates` is an order-dependent mutable array (`config/character.nut:50`), vanilla rules stay in `player.checkMorale` (`G2-1`), and Anatomists mutates `BaseProperties` (`G2-2`, `A2-7`). Needs a staged `MoraleCheck` context + order-independent Allow/Forbid rules + dynamic origin properties. |
| Movement | **Improve in place** | `actor.onMovementFinish` (`actor.nut:585`) is a short 46-line linear sequence; extracting its remaining consequences (especially map-edge flee check) into small hookable methods solves Test Case 6 with zero new abstractions. |
| Cost preview | **Replace** | Running a real `skill_container.update()` on the live actor and a second `update()` to "undo" it causes `G3-4` (Dodge corruption) and `G3-3` (permanent `removeSelf`), forces Reforged's 150-line snapshot hack (`hitchance_overlay.nut:568-715`) and Hardened's `hooks_last` workaround, and breaks target-dependent costs (Test Case 2) and reset introspection (Test Case 7 / #98). Needs snapshot-and-restore evaluation + a `PreviewState` lifecycle. |
| Cost conversion of actives | **Replace** | 81 hand-written `onAfterUpdate` files cause typos (`A4-1`, `G4-6`), inconsistent minimums, and force Reforged/Hardened to overwrite or snipe individual skills to change a weapon mastery (Test Case 9). Replace with a centralized Mastery Registry + single data table. |
| Base items for named items | **Replace** | `item.onEquip` mutates parent tables at runtime (`item.nut:118-152`) and executes `baseItem.onEquip.call(this)`, which skips `baseItem`'s own `addSkill` and fails if `baseItem` calls subclass helpers (Test Case 8). Replace with collector-based delegation running `baseItem.onEquip()` on `baseItem` itself (also solving issue #5). |
| Events for skills and origins | **Improve in place** | The vanilla-hook -> `skill_container`/`starting_scenario` dispatch model is sound; fix the structural spawn queue (`G5-3`, `A5-6`), `MV_onLocationEntered` (`A5-2`, `G5-2`), RNG consumption (`G5-4`), and add `MV_interrupt` (Test Case 10) plus requested events (#61, #65, #108, #29, #89). |
| Vanilla fixes | **Replace** | Fixes are intermixed with modularization hooks, untoggleable, unversioned (`A4-4`), copy whole functions where wrappers work (`A4-3`), or patch symptoms (`A5-3`). Replace with an isolated, toggleable `fixes/` registry (wrapper-first) plus vanilla-version drift detection (Test Case 11). |
| Load order and packaging | **Improve in place** | Drain `QueueBucket.Late` (`A5-7`), remove empty dead files (`weak_table_ref.nut`, `paperdoll_item.css`, `hooks_helper.nut`), drop dead `clearSkills` duplicate of MSU, and move preview observation out of `VeryLate` via explicit lifecycle events. |

---

### 3. Test Cases

#### TC1 — Attack: Independent Graze Mod (third outcome) + HitChance Mod

- **Today's MV**: **Cannot be done cleanly.** `attackEntity` (`mod_modular_vanilla/hooks/skills/skill.nut:557-577`) hardcodes `local isHit = attackInfo.Roll <= attackInfo.ChanceToHit`, logs *before* `RerollDefenseChance` (`:554` vs `:562`), and branches only to `MV_onAttackEntityHit` or `MV_onAttackEntityMissed`. Mod A must overwrite `attackEntity` (breaking compatibility) or abuse `MV_onAttackEntityMissed` after `"misses"` was already logged, plus overwrite `MV_printAttackToLog` (`:140`) and swap `this.m.SoundOnHit`. Meanwhile Mod B hooking `MV_getHitchance` (`:209`) receives an already-clamped value (`:259`), losing overflow on diversions (`A1-4`).
  ```squirrel
  // Today's MV: Mod A has to overwrite attackEntity or hijack Miss after wrong log
  q.MV_printAttackToLog = @() function( _a ) { /* full copy to add graze text */ };
  q.MV_onAttackEntityMissed = @(__original) function( _a ) {
      if (_a.Roll <= _a.ChanceToHit + 15) {
          _a.PropertiesForUse.DamageTotalMult *= 0.5;
          local old = this.m.SoundOnHit; this.m.SoundOnHit = ["sounds/graze.wav"];
          this.MV_onAttackEntityHit(_a);
          this.m.SoundOnHit = old;
          return;
      }
      __original(_a);
  }; // Still prints "misses" unless MV_printAttackToLog is overwritten, and runs after reroll only by luck
  ```
- **Improved in place**: Adding `MV_getHitchanceRaw` fixes Mod B, and adding `attackInfo.Outcome` + `MV_resolveOutcome` helps, *but* `MV_printAttackToLog` (`:140`) and `MV_onAttackEntityMissed` (`:321`) still use monolithic `if/else` chains; Mod A still has to hook 3–4 separate methods (`MV_resolveOutcome`, `MV_printAttackToLog`, `MV_onAttackEntityHit`/`Missed`, `SoundOnHit` swap) and coordinate them with any other outcome mod (e.g. ShieldHit).
  ```squirrel
  // Improved in place: Mod A hooks multiple separate methods and swaps SoundOnHit
  q.MV_resolveOutcome = @(__original) function( _a ) {
      local o = __original(_a);
      return (o == "Miss" && _a.Roll <= _a.ChanceToHit + 15) ? "Graze" : o;
  };
  q.MV_printAttackToLog = @(__original) function( _a ) {
      if (_a.Outcome == "Graze") { /* custom log */ return; }
      __original(_a);
  };
  q.MV_executeOutcome = @(__original) function( _a ) { /* still needs SoundOnHit swap */ };
  ```
- **Proposal (Staged Attack Context + Outcome Registry)**: Mod A registers one outcome handler `"Graze"` with priority between `"Hit"` and `"Divert"`/`"ShieldHit"`; Mod B wraps `MV_calcHitchanceRaw` (uncapped). Neither knows the other; `RerollDefenseChance` runs before outcome logging (or logs reroll cleanly), and `Hit` accepts `_damageMult` / `_sounds` from the Attack Context.
  ```squirrel
  // Mod A: registers Graze once — owns its predicate, log, sound, and execution
  ::ModularVanilla.Attack.registerOutcome("Graze", {
      Order = 15, // Hit=10, Graze=15, ShieldHit=20, Divert=30, Miss=100
      function matches( _skill, _ctx ) {
          return _skill.isUsingHitchance() && _ctx.Roll <= _ctx.ChanceToHit + 15;
      },
      function formatLog( _skill, _ctx ) {
          return ::Const.UI.getColorizedEntityName(_ctx.User) + " grazes " + ::Const.UI.getColorizedEntityName(_ctx.Target)
              + " (Chance: " + _ctx.ChanceToHit + ", Rolled: " + _ctx.Roll + ")";
      },
      function execute( _skill, _ctx ) {
          _ctx.PropertiesForUse.DamageTotalMult *= 0.5;
          _ctx.SoundOnHit = ["sounds/graze.wav"];
          _skill.MV_executeHit(_ctx);
          return true;
      }
  });
  // Mod B: purely modifies uncapped hit chance (used by both tooltip and attack)
  ::ModB.MH.hook("scripts/skills/skill", function(q) {
      q.MV_calcHitchanceRaw = @(__original) function( _target, _pUse, _pDef ) {
          return __original(_target, _pUse, _pDef) + (_target.getType() == ::Const.EntityType.Lindwurm ? -10 : 0);
      };
  });
  ```

---

#### TC2 — Attack & Preview: Target-Dependent AP/Fatigue Costs (+2 vs Lindwurm)

- **Today's MV**: **Cannot be done.** `getActionPointCost()` (`scripts/skills/skill.nut:323`), `getFatigueCost()` (`mod_modular_vanilla/hooks/skills/skill.nut:24`), and `isAffordable()` (`scripts/skills/skill.nut:541`) take no target parameter; `tactical_state` sets preview costs only on skill selection (`scripts/states/tactical_state.nut:1419`) and never updates them on hover (`:1783-1960`); `skill.use` (`scripts/skills/skill.nut:651,715-716`) checks and deducts costs without `_targetTile`.
  ```squirrel
  // Today's MV: impossible without overwriting skill.use, isUsableOn, and tactical_state.updateCursorAndTooltip
  ```
- **Improved in place**: Adding optional `_targetTile = null` to `getActionPointCost`, `getFatigueCost`, `isAffordable`, `isUsableOn`, `use`, and updating `tactical_state.updateCursorAndTooltip` works for affordability and deduction, **but** calling `setActiveEntityCostsPreview` on every hovered tile in today's preview runs two full live `skill_container.update()` calls per tile hover (exacerbating `G3-4` Dodge corruption and `G3-3` `removeSelf` deletion!).
- **Proposal (Target-aware cost API + Snapshot Preview)**: `skill` adds optional `_targetTile = null` to `getActionPointCost`, `getFatigueCost`, `isAffordable`, `isAffordableBasedOnAP`, `isAffordableBasedOnFatigue` (100% backward-compatible default `null`). `isUsableOn(_targetTile)` and `use(_targetTile)` pass `_targetTile`; `tactical_state.updateCursorAndTooltip` updates the active `PreviewState.TargetTile` when hovering a new tile while `SkillSelected` (recomputing preview costs via Snapshot Preview without double-updating live properties).
  ```squirrel
  // Mod code (same formula governs preview, affordability check, cursor, and real deduction):
  ::Mod.MH.hook("scripts/skills/actives/slash", function(q) {
      q.getActionPointCost = @(__original) function( _targetTile = null ) {
          local cost = __original(_targetTile);
          if (_targetTile != null && _targetTile.IsOccupiedByActor && _targetTile.getEntity().getType() == ::Const.EntityType.Lindwurm)
              cost += 2;
          return cost;
      };
      q.getFatigueCost = @(__original) function( _targetTile = null ) {
          local cost = __original(_targetTile);
          if (_targetTile != null && _targetTile.IsOccupiedByActor && _targetTile.getEntity().getType() == ::Const.EntityType.Lindwurm)
              cost += 2;
          return cost;
      };
  });
  ```

---

#### TC3 — Damage: Shared Pure Calculation for Real Hits, Tooltips, and AI (`getExpectedDamage`)

- **Today's MV**: **Broken by design.** `MV_getDamageRegular` / `MV_getDamageArmor` roll `::Math.rand` internally (`mod_modular_vanilla/hooks/skills/skill.nut:69,82`). `getExpectedDamage` (`scripts/skills/skill.nut:733-767`) is untouched: it calls `buildPropertiesForDefense` instead of `buildPropertiesForBeingHit`, averages head/body armor instead of computing head and body separately, and ignores `DamageMinimum`, `DamageRegularReduction`, `DamageArmorReduction`, and `ArmorMult`. Calling `buildPropertiesForBeingHit` directly triggers real side effects: vanilla `bone_platings_upgrade.nut:63` sets `m.IsUsed = true`, Reforged `rf_bone_platings_effect.nut:19-21` logs/plays sound/calls `removeSelf()`, Hardened `perk_rf_feral_rage.nut:31` adds rage stacks, and `lucky_trait.nut:28-36` rolls RNG and logs.
  ```squirrel
  // Today's MV: AI/tooltip cannot call MV_getDamage* (rolls Math.rand) or buildPropertiesForBeingHit (consumes Bone Plating!)
  ```
- **Improved in place**: Adding an optional `_roll = null` parameter to `MV_getDamage*` helps tooltips, **but** without separating simulation from side effects in `buildPropertiesForBeingHit` (and making `MV_calcArmorDamageReceived` / `MV_calcHitpointsDamageReceived` pure / non-mutating of real actor state), `getExpectedDamage` STILL either uses wrong `buildPropertiesForDefense` or consumes Bone Plating / triggers Feral Rage / rolls Lucky!
- **Proposal (Pure Damage Core + `IsSimulation`)**:
  1. Split outgoing damage into `MV_rollBaseDamage(_props)` (impure RNG, called only on real hits — also lets Hardened share one roll without mocking `::Math.rand`!) and pure `MV_calcOutgoingDamage(_props, _rawRegular, _rawArmor, _distance)` (used by real hits with rolled values, tooltips with min/max, AI with average `(min + max) * 0.5`).
  2. Pure incoming math `MV_calcIncomingDamage(_skill, _hitInfo, _beingHitProps)` computes `{ ArmorDamage, ArmorRemaining, DirectDamage, HitpointDamage, TotalDamage }` without touching actor HP/armor/sounds/logs.
  3. Add `IsSimulation = false` to `HitInfo` (and patch vanilla `bone_platings_upgrade.nut:63` so `if (!_hitInfo.IsSimulation) this.m.IsUsed = true;`; mods with side-effecting `onBeforeDamageReceived` check `_hitInfo.IsSimulation` or move side effects to `MV_onBeforeDamageApplied`). `getExpectedDamage(_target)` evaluates Body and Head separately via `buildPropertiesForBeingHit` with `IsSimulation = true` and weights them by `p.getHitchance(Head)` / `p.getHitchance(Body)`.
  ```squirrel
  // Real hit (onScheduledTargetHit + actor.onDamageReceived):
  local rolls = this.MV_rollBaseDamage(_info.Properties);
  local out = this.MV_calcOutgoingDamage(_info.Properties, rolls.Regular, rolls.Armor, _info.DistanceToTarget);
  // ... populate hitInfo (IsSimulation = false) ...
  local p = target.MV_getDamageSkillContainer().buildPropertiesForBeingHit(_attacker, _skill, hitInfo);
  target.getItems().onBeforeDamageReceived(_attacker, _skill, hitInfo, p);
  local res = target.MV_calcIncomingDamage(_skill, hitInfo, p);

  // Expected damage (AI & tooltips) — exact same pure functions, zero side effects:
  function getExpectedDamage( _target ) {
      local actor = this.m.Container.getActor();
      local pUse = this.m.Container.buildPropertiesForUse(this, _target);
      local dist = actor.isPlacedOnMap() && _target.isPlacedOnMap() ? actor.getTile().getDistanceTo(_target.getTile()) : 1;
      local avg = (pUse.DamageRegularMin + pUse.DamageRegularMax) * 0.5;
      local out = this.MV_calcOutgoingDamage(pUse, avg, avg, dist);
      local headChance = pUse.getHitchance(::Const.BodyPart.Head) / 100.0;
      local bodyRes = this.MV_simulateBodyPart(_target, pUse, out, ::Const.BodyPart.Body);
      local headRes = headChance > 0 ? this.MV_simulateBodyPart(_target, pUse, out, ::Const.BodyPart.Head) : bodyRes;
      // weighted sum of bodyRes (1 - headChance) and headRes (headChance) -> same { ArmorDamage, DirectDamage, HitpointDamage, TotalDamage }
  }
  ```

---

#### TC4 — Damage & Injuries: Count Armor Damage Toward Injury Threshold for One Skill (`perk_rf_bone_breaker`)

- **Today's MV**: **Requires mocking.** `actor.onDamageReceived` (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:479`) hardcodes `damage >= ::Const.Combat.InjuryMinDamage` BEFORE calling `MV_applyInjury`, and `MV_selectInjury` (`:216`) hardcodes `_hitInfo.DamageInflictedHitpoints / (this.getHitpointsMax() * 1.0)`. Hardened therefore mocks `MV_applyInjury` on `_targetEntity` in `onBeforeTargetHit`, duplicates the 6-clause pre-check in `onTargetHit`, temporarily mutates `hitinfo.DamageInflictedHitpoints += hitinfo.DamageInflictedArmor`, and re-calls `MV_applyInjury` (`mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut:27-72` — which also leaks the mock permanently if the attacker dies before `onTargetHit`!).
  ```squirrel
  // Today's MV (Hardened perk_rf_bone_breaker.nut:27-60): mocks MV_applyInjury + duplicates guard
  this.m.Temp_InjuryMockObject = ::Hardened.mockFunction(_targetEntity, "MV_applyInjury", @(_s, _h) { done = true, value = null });
  // ... later in onTargetHit: cleanup, mutate DamageInflictedHitpoints, re-check 6 conditions, call MV_applyInjury
  ```
- **Improved in place**: Move the injury pre-check into `MV_tryApplyInjury(_skill, _hitInfo)` and add a helper `MV_getInjuryDamage(_skill, _hitInfo)` (default `_hitInfo.DamageInflictedHitpoints`) + `HitInfo.MV_InjuryDamageAdd` or attacker event `MV_onBeforeInjuryCheck(_skill, _target, _hitInfo)`. **Wait**: this works cleanly even in place, and becomes even cleaner inside the proposed Staged Hit Resolution where `_hitInfo.InjuryDamage` is a first-class field populated between damage calculation and `MV_tryApplyInjury` (with `MV_getDamageSkillContainer()` also fixing `lindwurm_tail` `A2-1`!).
  ```squirrel
  // Proposal (and improved-in-place equivalent): 5 lines in perk_rf_bone_breaker, zero mocks, Lindwurm-safe
  function MV_onBeforeInjuryCheck( _skill, _target, _hitInfo ) {
      if (this.isSkillValid(_skill) && _hitInfo.DamageInflictedArmor > 0) {
          _hitInfo.InjuryDamage += _hitInfo.DamageInflictedArmor;
      }
  }
  ```

---

#### TC5 — Morale: Two Mods on One Check (Logger/Modifier + Load-Order-Independent Allow vs Forbid)

- **Today's MV**: **Impossible without overwriting `checkMorale` and racing skill order.**
  1. `actor.checkMorale` (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:867-902`) keeps `chance` as a local variable and calls `this.Math.rand(1, 100)` inline across 6 branches without storing the roll or calling any hook — which is why Better Combat Log had to overwrite `checkMorale` and is blacklisted in `mod_conflicts.nut:10`.
  2. `MV_ForbiddenMoraleStates` (`config/character.nut:50`) is a flat array; Reforged's `rf_banshee_potion_effect.nut:49-54` loops to remove `Confident`, which silently fails if a forbidding skill has a higher `Order` and runs after it! Furthermore, vanilla's hardcoded rules still live in `player.checkMorale` (`scripts/entity/tactical/player.nut:1245-1263`, defect `G2-1`).
  ```squirrel
  // Today's MV: Mod 1 must overwrite actor.checkMorale; Mod 2's array.remove fails if Mod 3 runs later in onUpdate
  ```
- **Improved in place**: Splitting `checkMorale` to pass a `MoraleCheckInfo` table fixes Mod 1, *but* keeping `MV_ForbiddenMoraleStates` as a single mutable array still fails Mod 2 vs Mod 3 whenever skill/load order changes.
- **Proposal (`MoraleCheck` Context + Declarative Allow/Forbid Policy)**:
  - `CharacterProperties` replaces the flat `MV_ForbiddenMoraleStates` array with declarative policy arrays/bitmasks `MV_MoraleStateForbid` and `MV_MoraleStateAllow` (or priority map `{ State -> Priority }`, where higher priority or explicit `Allow` beats `Forbid` regardless of evaluation order; checked in BOTH `MV_isMoraleCheckValid` and `setMoraleState`, and `player.checkMorale` drops its 4 hardcoded guards, fixing `G2-1` and `G2-4`).
  - `checkMorale` builds a `MoraleCheckInfo` (`Change`, `Difficulty`, `Type`, `Chance`, `Roll`, `RerollRoll`, `Rerolled`, `Passed`) and runs `MV_calcMoraleChance(info)` -> `MV_rollMoraleCheck(info)` -> `MV_onMoraleCheckRolled(info)` -> `MV_applyMoraleChange(info)`.
  ```squirrel
  // Mod 1 (combat log + roll/chance modifier): zero overwrites, compatible with MV
  ::Mod1.MH.hook("scripts/entity/tactical/actor", function(q) {
      q.MV_calcMoraleChance = @(__original) function( _info ) {
          __original(_info);
          _info.Chance = ::Math.minf(95, _info.Chance + 5);
      };
      q.MV_onMoraleCheckRolled = @(__original) function( _info ) {
          __original(_info);
          ::Tactical.EventLog.log("Morale check: chance " + _info.Chance + ", rolled " + _info.Roll);
      };
  });
  // Mod 2 (forbids Confident) & Mod 3 (allows Confident) — works in ANY load order or skill Order!
  // Mod 2 skill.onUpdate: _properties.MV_forbidMoraleState(::Const.MoraleState.Confident);
  // Mod 3 skill.onUpdate: _properties.MV_allowMoraleState(::Const.MoraleState.Confident);
  // Resolution: isMoraleStateAllowed(s) => (s in Allow) || !(s in Forbid)
  ```

---

#### TC6 — Movement: Skip or Change Map-Edge Morale Check Without Copying `onMovementFinish`

- **Today's MV**: **Requires mocking.** `actor.onMovementFinish` (`mod_modular_vanilla/hooks/entity/tactical/actor.nut:621-625`) only extracted surround morale (`MV_checkMoraleOnMovementFinish`); map-edge morale is inline, forcing Hardened to mock `this.checkMorale` checking `if (_difficulty == -1000)` (`mod_hardened/api/hooks/entity/tactical/actor.nut:81-96`).
- **Improved in place** *(this IS the recommendation — no replacement needed)*: Extract `MV_isMapEdgeFleeTile(_tile)` and `MV_checkMapEdgeMoraleOnMovementFinish(_tile)` (plus `MV_applyTerrainEffectsOnMovementFinish`, `MV_playMovementSound`, `MV_applyTileEffectOnMovementFinish`) inside `actor.onMovementFinish`.
  ```squirrel
  // Improved in place: Hardened replaces 25 lines of mockFunction with 3 lines
  ::Hardened.HooksMod.hook("scripts/entity/tactical/actor", function(q) {
      q.MV_isMapEdgeFleeTile = @(__original) function( _tile ) {
          return ::Tactical.State.m.HD_IsUsingHexagonLayout
              ? ::Hardened.Tactical.MapInfo.isFleeTile(_tile)
              : __original(_tile);
      };
  });
  ```

---

#### TC7 — Cost Preview: Mod Adds Preview Effect Without Private Fields / Hook Order / `JSHandle` Swap, and Learns Which Preview Ended

- **Today's MV**: **Fails all four requirements.**
  - `turn_sequence_bar.setActiveEntityCostsPreview` runs in `VeryLate` (`mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:1,105`), forcing Hardened into `hooks_last/turn_sequence_bar.nut:1-4`.
  - Reforged directly reads/writes private `m.MV_IsDoingPreviewUpdate` and `m.MV_IsPreviewing` (`mod_reforged/hitchance_overlay.nut:429,436-437`, `hooks/skills/skill_container.nut:30`).
  - `resetActiveEntityCostsPreview` (`turn_sequence_bar.nut:168-170`) calls `activeEntity.resetPreview()` *before* `__original()`, so hooks after `__original()` see `null` (Issue #98).
  - Both MSU (`msu/hooks/.../turn_sequence_bar.nut:5-16`) and MV (`turn_sequence_bar.nut:12-23`) swap `JSHandle` with a broken proxy (`G3-6`).
- **Improved in place**: Moving `resetPreview()` after `__original()` fixes #98 and fixing `vargv.insert(0, this.__JSHandle)` fixes `G3-6`, **but** mods still have to race `VeryLate` hook order, still corrupt Dodge (`G3-4`), and still risk `removeSelf()` (`G3-3`) whenever preview runs.
- **Proposal (Snapshot Preview + Formal Lifecycle Events)**:
  - `turn_sequence_bar` exposes `MV_onPreviewBuild(_actor, _state)`, `MV_onPreviewApplied(_actor, _state)`, and `MV_onPreviewEnded(_actor, _endedState)` (plus `skill_container.onCostsPreview(_costsPreview, _state)`).
  - Normal-bucket hooks work with zero `VeryLate`/`Last` races; `_endedState` still carries `Type`, `Skill`, `TargetTile`, `Movement` (with `Start`, `Destination`, `End`, `Tiles` — also solving #118!).
  ```squirrel
  // Mod in Normal bucket — no private fields, no JSHandle swap, no hooks_last:
  ::Mod.MH.hook("scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar", function(q) {
      q.MV_onPreviewApplied = @(__original) function( _actor, _state ) {
          __original(_actor, _state);
          if (_state.Type == "movement") this.showZoCOverlay(_actor, _state.Movement);
      };
      q.MV_onPreviewEnded = @(__original) function( _actor, _endedState ) {
          __original(_actor, _endedState);
          if (_endedState.Type == "movement") this.clearZoCOverlay(_actor);
      };
  });
  ```

---

#### TC8 — Base Items: Base Item with Another Parent Class and Its Own `addSkill`, Without Mutating Parent Tables

- **Today's MV**: **Fails.** `mod_modular_vanilla/hooks/items/item.nut:118-152` mutates `this[p] <- baseItem[p]`, rebinds `this[p].onEquip`, swaps `this[topParent].onEquip = @() null`, and runs `baseItem.onEquip.call(this)`. Because `this` is the named item (not `baseItem`), calls to `this.addSkill(...)` inside `baseItem.onEquip` invoke the *named item's* `addSkill` instead of `baseItem`'s overridden `addSkill` — and any call to a helper method defined on `baseItem` or its custom parent throws `"index does not exist"`.
  ```squirrel
  // Today's MV: baseItem.addSkill is NEVER called, and parent tables are mutated at runtime
  ```
- **Improved in place**: Also copying `baseItem.addSkill` onto `this` would just deepen the fragile runtime table-patching hack and still break if `baseItem.onEquip` calls other methods on `baseItem` or its parent.
- **Proposal (Collector-Based Delegation — zero parent-table mutation)**: Run `baseItem.onEquip()` on **`baseItem` itself** with a lightweight skill-collector flag on `baseItem` (`m.__MV_SkillCollector = collected`) and a tiny dummy container forwarding `getActor()` to `this.getContainer().getActor()`. `baseItem`'s own parent chain, custom `addSkill`, and helper methods all run natively; `item.addSkill` pushes the finalized skill into `collected`; then the named item attaches each collected skill to itself via `this.addSkill(s)` (re-binding `s.setItem(this)`).
  ```squirrel
  // In item.nut (base hook):
  q.m.__MV_SkillCollector <- null;
  q.addSkill = @(__original) function( _skill ) {
      if (this.m.__MV_SkillCollector != null) {
          _skill.setItem(this);
          this.m.__MV_SkillCollector.push(_skill);
          return;
      }
      return __original(_skill);
  };
  // Collector method (also solves Issue #5 for weapon tooltips!):
  q.MV_collectSkills <- function( _actor = null ) {
      local collected = [];
      local oldContainer = this.m.Container;
      local oldAddGeneric = "AddGenericSkill" in this.m ? this.m.AddGenericSkill : false;
      local oldShowIcon = "ShowArmamentIcon" in this.m ? this.m.ShowArmamentIcon : false;
      local oldCond = this.m.Condition;
      this.m.__MV_SkillCollector = collected;
      this.m.Container = {
          getActor = @() _actor,
          getAppearance = @() { Weapon = "", Shield = "", TwoHanded = false, LowerWeapon = false },
          updateAppearance = @() null
      };
      if ("AddGenericSkill" in this.m) this.m.AddGenericSkill = false;
      if ("ShowArmamentIcon" in this.m) this.m.ShowArmamentIcon = false;
      this.m.Condition = this.m.ConditionMax - 1; // skip weapon.onEquip NPC random condition roll
      this.onEquip();
      this.m.__MV_SkillCollector = null;
      this.m.Container = oldContainer;
      if ("AddGenericSkill" in this.m) this.m.AddGenericSkill = oldAddGeneric;
      if ("ShowArmamentIcon" in this.m) this.m.ShowArmamentIcon = oldShowIcon;
      this.m.Condition = oldCond;
      return collected;
  };
  // In named item onEquip (hookTree):
  // 1) Run named item's own parent onEquip (e.g. named_weapon.onEquip -> weapon.onEquip -> item.onEquip + random name)
  // 2) local baseItem = ::new(this.m.BaseItemScript);
  //    foreach (s in baseItem.MV_collectSkills(this.getContainer().getActor())) this.addSkill(s);
  ```

---

#### TC9 — Actives: Change a Weapon Mastery for All Its Skills, Including Mod-Added Ones

- **Today's MV**: **Cannot be done.** Each of the 81 vanilla active files hardcodes `if (_properties.IsSpecializedInPolearms) { ... }` in its own `onAfterUpdate` (`leads/cost_conversion.md`). To change Polearm Mastery, Reforged had to overwrite 6 vanilla polearm skills (`leads/api_use.txt:322-335`) AND put new logic in `perk_mastery_polearm.nut:17-31`; Hardened had to snipe MV's hook on `reload_handgonne_skill` (`hooks_last/snipe_hooks.nut:17`). Neither affects modded polearm skills that follow vanilla's pattern, and putting logic in `perk_mastery_*` misses 300+ vanilla enemy definitions that set `b.IsSpecializedIn* = true` without owning the perk (`scripts/entity/tactical/enemies/bandit_leader.nut:39-48`).
- **Improved in place**: Fixing `A4-1` and `G4-6` in the 81 files still leaves mastery logic duplicated 81 times and cannot intercept modded skills.
- **Proposal (Centralized Mastery Registry + Data Table)**: Define `::ModularVanilla.WeaponMasteries` keyed by mastery name (`Polearms`, `Daggers`, `Crossbows`, `Swords`, etc.), each with `isActive(_properties, _skill)` and `apply(_skill, _properties)`. A single data table maps the 81 vanilla actives to their mastery key (plus any non-mastery `onAfterUpdate` logic); `skill.MV_getMastery()` returns `this.m.MV_Mastery` or infers from `this.getItem().getWeaponType()` for modded weapon skills!
  ```squirrel
  // Mod changing Polearm Mastery for ALL vanilla + modded skills AND enemies with IsSpecializedInPolearms:
  local origApply = ::ModularVanilla.WeaponMasteries.Polearms.apply;
  ::ModularVanilla.WeaponMasteries.Polearms.apply = function( _skill, _properties ) {
      _skill.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
      // Custom rule: no AP reduction, instead +10% armor damage via skill flag/property
  };
  // Mod B adds a custom polearm skill with zero mastery boilerplate (or sets this.m.MV_Mastery = "Polearms"):
  // Automatically gets Mod A's Polearm Mastery!
  ```

---

#### TC10 — Events: Interrupt an Actor (Common Reason, Actor Immunity, Modded Effects Participating)

- **Today's MV**: **Only covers Fleeing.** `mod_modular_vanilla/hooks/entity/tactical/actor.nut:721` calls `MV_onMoraleStateChanged`, which only 4 effects hook for `Fleeing` (`shieldwall_effect.nut`, `spearwall_effect.nut`, `riposte_effect.nut`, `indomitable_effect.nut`). Vanilla still hardcodes `removeByID` in **20+ other places** (`stunned_effect.nut:77-81`, `disarmed_effect.nut:75-77`, `horrified_effect.nut:40-44`, `nightmare_effect.nut:78-81`, `sleeping_effect.nut:89-92`, and 15 knockback/pull/charge skills). No immunity hook exists.
- **Improved in place** *(this IS the recommendation)*: Add `::Const.MV.InterruptReason`, `actor.MV_interrupt(_reason, _source = null)`, `actor.MV_isImmuneToInterrupt(_reason, _source)`, and `skill_container.MV_onInterrupted(_reason, _source)` -> `skill.MV_onInterrupted(_reason, _source)`. Wire `setMoraleState` (Fleeing) and wrap vanilla's 5 status effects + knockback skills (suppressing hardcoded `removeByID` for the 6 vanilla stance IDs during `__original`, then calling `MV_interrupt` if applied).
  ```squirrel
  // Actor immunity (via property or hook):
  // _properties.MV_ImmuneToInterruptReasons.push(::Const.MV.InterruptReason.Disarmed);
  // Modded stance effect participating:
  function MV_onInterrupted( _reason, _source ) {
      if (_reason == ::Const.MV.InterruptReason.Stunned || _reason == ::Const.MV.InterruptReason.Fleeing)
          this.removeSelf();
  }
  ```

---

#### TC11 — Fixes & All Replacements: Game Patch Changes `attackEntity` or `onDamageReceived`

- **Today's MV**: **Silent drift, high redo cost, no per-fix toggle.**
  - `mod_modular_vanilla.nut:18` only requires `"vanilla >= 1.5.2-3"` — no upper version warning exists, so a vanilla patch updating `attackEntity` or `onDamageReceived` is silently overwritten by MV's stale copy (exactly as happened with `voice_of_davkul_skill.nut`, `A4-4`).
  - 32 substantial + 81 active replacements must be audited; vanilla fixes are mixed into the same files as modularization (`skill.nut`, `actor.nut`, `turn_sequence_bar.nut`, `shoot_bolt.nut`) and cannot be switched off individually.
- **Improved in place**: Adding a version warning and moving fixes to separate files reduces clutter, **but** still leaves 15+ vanilla fixes as full-function copies and 81 active copies.
- **Proposal (Isolated Toggleable Fix Registry + Wrapper-First + Drift Guard)**:
  1. Convert 15+ vanilla-fix replacements to wrappers/deletions (Section 5) and 81 active copies to 1 table, shrinking substantial vanilla copies from **32 down to 12** (only the truly monolithic functions being modularized).
  2. Put all vanilla fixes in `mod_modular_vanilla/fixes/` registered via `::ModularVanilla.registerFix(id, { VanillaFixUntil = ..., Apply = fn })`, each toggleable via MSU ModSettings (or config table before hooks run).
  3. Add a runtime version check (`::Hooks.getMod("vanilla").getVersion() > ::ModularVanilla.TestedVanillaVersion` -> `::logWarning(...)` listing replaced functions) AND a CI/dev script (like `vanilla_diff.md` checksums) checking the 12 replaced vanilla functions against vanilla's source on every game update.
  ```squirrel
  // Switching off a single vanilla fix via MSU setting or pre-hook config:
  ::ModularVanilla.registerFix("goblin_wolfrider_flip", {
      Name = "Fix allied Goblin Wolfrider sprite flip",
      apply = function() {
          ::ModularVanilla.MH.hook("scripts/entity/tactical/enemies/goblin_wolfrider", function(q) { /* wrapper */ });
      }
  });
  ```

---

### 4. Proposals

#### 4.1 Attack — **Replace**
- **Target design**: Keep hookable step methods on `scripts/skills/skill` (so individual skills can still override steps and `getHitchance` stays allocation-free), backed by a structured `AttackContext` table and a central `::ModularVanilla.Attack` Outcome Registry.
  - **Hit chance split**: `MV_calcHitchanceRaw(_target, _pUse, _pDef)` (uncapped float/int, shared by tooltips, uncapped-hitchance display, and `attackEntity`), `MV_getHitchanceLimits(_target, _pUse, _pDef)` (reads per-actor `CharacterProperties.MV_HitChanceMin` / `MV_HitChanceMax` + handles the `-100` exception `A1-5`, removing Hardened's global constant swap!), `MV_getDiversionChance(_target, _pUse, _pDef)` (single source of truth, fixing `A1-3`), and `MV_getHitchance(_target, _considerDiversion, _pUse, _pDef)` composing them.
  - **Diversion split**: `MV_rollDiversion(_ctx)` stores `DiversionBlockedTiles`, `DiversionChance`, `DiversionRoll`, `IsAstray` on `_ctx`, eliminating Hardened's 3 mocks (`mod_hardened/hooks/skills/skill.nut:194-216`).
  - **Diversion penalties**: Apply `properties.HitChanceOnDiversion` / `properties.DamageTotalOnDiversionMult` (`A1-1`) BEFORE clamping (`A1-4`) and also for non-hitchance skills' damage (`A1-6`).
  - **Outcome pipeline**: `_targetEntity.onAttacked(_user)` runs *before* `MV_doAttackShake(_ctx)` (`A1-9`). `MV_rollAttack(_ctx)` -> `MV_applyDefenseReroll(_ctx)` -> `MV_resolveOutcome(_ctx)` (evaluates registered outcomes in `Order`: `Hit=10`, `ShieldHit=20`, `Divert=30`, `Miss=100`) -> `MV_printAttackToLog(_ctx)` (delegates to outcome's `formatLog`) -> `MV_executeOutcome(_ctx)` (delegates to outcome's `execute`).
  - **Context lifetime**: Store `DistanceToTarget` on `_ctx` (`A1-8`); pass `_ctx` into `onScheduledTargetHit` AND `onShieldHit` (`A1-7`). Replace `m.__MV_CurrentAttackInfos` weakref scan (`G1-1`) with a push/pop stack `m.__MV_AttackStack` scoped to synchronous `attackEntity`, `onScheduledTargetHit`, and `onShieldHit` (re-pushing `_info.MV_AttackInfo` during delayed execution, always popping on exit).
- **Central code sketch**:
  ```squirrel
  ::ModularVanilla.Attack <- {
      Outcomes = [],
      function registerOutcome( _id, _def ) {
          _def.ID <- _id;
          this.Outcomes.push(_def);
          this.Outcomes.sort(@(_a, _b) _a.Order <=> _b.Order);
      }
  };
  // Inside skill.attackEntity:
  local ctx = this.MV_createAttackContext(_user, _targetEntity, _allowDiversion);
  ::Tactical.State.MV_pushAttackContext(ctx);
  // 1. Diversion check (MV_rollDiversion)
  // 2. Attackable check
  // 3. Hitchance (MV_calcHitchanceRaw -> diversion adjustment -> MV_clampHitchance)
  // 4. _targetEntity.onAttacked(_user); this.MV_doAttackShake(ctx);
  // 5. Roll & Reroll (MV_rollAttack -> MV_onAttackRolled -> MV_applyDefenseReroll)
  // 6. Outcome resolution:
  foreach (o in ::ModularVanilla.Attack.Outcomes) {
      if (o.matches(this, ctx)) { ctx.Outcome = o; break; }
  }
  if (!ctx.User.isHiddenToPlayer() && !ctx.Target.isHiddenToPlayer())
      this.MV_printAttackToLog(ctx);
  local ret = ctx.Outcome.execute(this, ctx);
  ::Tactical.State.MV_popAttackContext();
  return ret;
  ```
- **Why improving in place can't bring the same**: Today's binary `if (isHit)` + hardcoded `MV_printAttackToLog` + 100-line `MV_onAttackEntityMissed` cannot let two unknown mods add independent outcomes (e.g., Graze + Glance/Parry) without overwriting each other.
- **Multi-mod behavior**: Mods modifying hit chance wrap `MV_calcHitchanceRaw`; mods modifying caps set `MV_HitChanceMin`/`Max` on `CharacterProperties`; mods adding outcomes register into `Outcomes` with explicit `Order`.
- **Performance**: `getHitchance` does zero object allocations (pure arithmetic + one `MV_getDiversionChance` call). `attackEntity` runs once per swing (~15 ms with animations); iterating 4–6 outcomes adds <0.01 ms.
- **Risks**: Vanilla prints combat log *before* `RerollDefenseChance` (`scripts/skills/skill.nut:1452-1496`), intentionally hiding Lucky's reroll from the log! To preserve vanilla's hidden-reroll semantics when no mod asks to log rerolls, `MV_resolveOutcome` can run twice (pre-reroll for log if vanilla-style, post-reroll for execution) OR `MV_applyDefenseReroll` can update `ctx.Outcome` after logging — flag as an explicit compatibility choice (Section 8). Also note: per user limit "no try/catch to hide errors", if an exception occurs mid-attack, `MV_popAttackContext()` won't run, so clear `m.__MV_AttackStack` in `tactical_state.onFinish` and on turn start as a safety net without catching errors.
- **Order of steps**: (1) Split `MV_calcHitchanceRaw` / limits / diversion (`A1-1,3,4,5,6`); (2) Add `AttackContext` + scoped stack (`A1-7,8,9`, `G1-1`, `A1-2`, `G1-3`); (3) Extract `Outcomes` registry (`Hit`, `ShieldHit`, `Divert`, `Miss`).

#### 4.2 Damage and Injuries — **Replace**
- **Target design**:
  - **Pure Outgoing Damage**: `skill.MV_rollBaseDamage(_props)` returns `{ Regular = Math.rand(...), Armor = Math.rand(...) }`. `skill.MV_calcOutgoingDamage(_props, _rawRegular, _rawArmor, _distance)` is pure and returns `{ DamageRegular, DamageArmor, DamageDirect }`.
  - **Pure Incoming Damage**: `actor.MV_calcIncomingDamage(_skill, _hitInfo, _beingHitProps)` is pure (does NOT mutate `_hitInfo` or actor state) and returns `{ DamageRegular, DamageArmor, DamageInflictedArmor, ArmorRemaining, DamageDirectPart, DamageInflictedHitpoints }`. Real `onDamageReceived` writes those results onto `_hitInfo`, applies `ArmorMult` correctly without quadrupling natural armor damage (#16), skips logging 0 armor damage (#37), and runs side effects.
  - **Simulation-safe `buildPropertiesForBeingHit`**: Add `IsSimulation = false` to `::Const.Tactical.HitInfo`. Hook vanilla `bone_platings_upgrade.nut:54` so `m.IsUsed = true` only runs when `!_hitInfo.IsSimulation`. Add `skill_container.MV_onBeforeDamageApplied(_attacker, _skill, _hitInfo, _properties)` for real-hit-only side effects (consuming charges, adding rage stacks, lucky rolls) so Reforged/Hardened skills can keep `onBeforeDamageReceived` 100% pure. Rewrite `skill.getExpectedDamage` and `skill.getDefaultTooltip` to call `MV_calcOutgoingDamage` + `MV_calcIncomingDamage` (with `IsSimulation = true` for `getExpectedDamage`).
  - **Staged Injuries**: Add `HitInfo.InjuryDamage` (default `DamageInflictedHitpoints`), fire attacker's `MV_onBeforeInjuryCheck(_skill, _target, _hitInfo)`, then call `actor.MV_tryApplyInjury(_skill, _hitInfo)` which owns the 6-clause eligibility check (using `_hitInfo.InjuryDamage >= InjuryMinDamage`) and delegates to `MV_selectInjury` -> `MV_applyInjury` -> `MV_onInjuryReceived`.
  - **Clean Lindwurm Tail Delegation**: Delete `lindwurm_tail.getSkills()` flag-hijack (`lindwurm_tail.nut:9-12`)! Add `actor.MV_getDamageSkillContainer()` (returns `this.getSkills()`; overridden on `lindwurm_tail` to return `this.getBody().getSkills()` when body is alive). Use `MV_getDamageSkillContainer()` in `onDamageReceived`, `MV_selectInjury`, `MV_applyInjury`, `MV_onBeforeDeathConfirmed`. Fixes `A2-1` and `A2-5` permanently! Also guard `lindwurm_tail.kill` against `this.m.Body == null` (`G2-7`) and comment the intentional headshot-on-tail fix (`A2-3`).
- **Central code sketch**:
  ```squirrel
  // Pure incoming calculation on actor (no mutation of actor or _hitInfo):
  q.MV_calcIncomingDamage <- function( _skill, _hitInfo, _p ) {
      local dmgMult = _p.DamageReceivedTotalMult * (_skill != null ? (_skill.isRanged() ? _p.DamageReceivedRangedMult : _p.DamageReceivedMeleeMult) : 1.0);
      local dmgArmor = (_hitInfo.DamageArmor - _p.DamageArmorReduction) * _p.DamageReceivedArmorMult * dmgMult;
      local dmgRegular = (_hitInfo.DamageRegular - _p.DamageRegularReduction) * _p.DamageReceivedRegularMult * dmgMult;
      local armorRem = 0.0, armorInflicted = 0.0;
      if (_hitInfo.DamageDirect < 1.0) {
          armorRem = _p.Armor[_hitInfo.BodyPart] * _p.ArmorMult[_hitInfo.BodyPart];
          armorInflicted = ::Math.max(0, ::Math.min(armorRem, dmgArmor));
          armorRem -= armorInflicted;
      }
      local direct = ::Math.maxf(0.0, dmgRegular * _hitInfo.DamageDirect * _p.DamageReceivedDirectMult - armorRem * ::Const.Combat.ArmorDirectDamageMitigationMult);
      local hpDmg = direct;
      if (armorRem <= 0 || _hitInfo.DamageDirect >= 1.0)
          hpDmg += ::Math.max(0, dmgRegular * ::Math.maxf(0.0, 1.0 - _hitInfo.DamageDirect * _p.DamageReceivedDirectMult) - armorInflicted);
      hpDmg *= _hitInfo.BodyDamageMult;
      hpDmg = ::Math.max(0, ::Math.max(::Math.round(hpDmg), ::Math.min(::Math.round(_hitInfo.DamageMinimum), ::Math.round(_hitInfo.DamageMinimum * _p.DamageReceivedTotalMult))));
      return { DamageRegular = dmgRegular, DamageArmor = dmgArmor, DamageInflictedArmor = armorInflicted, ArmorRemaining = armorRem, DamageDirectPart = direct, DamageInflictedHitpoints = hpDmg };
  };
  ```
- **Why improving in place can't bring the same**: Today's `MV_getDamage*` conflate RNG with formula, `MV_calc*` mutate `_hitInfo` sequentially, and `onBeforeDamageReceived` conflates pure query with stateful consumption. Tooltips and AI cannot share the pipeline without separating RNG and simulation from mutation.
- **Multi-mod behavior**: Modders hooking `MV_calcOutgoingDamage` or `MV_calcIncomingDamage` automatically update real hits, tooltips, AND AI `getExpectedDamage` simultaneously.
- **Performance**: `getExpectedDamage` is called in AI scoring (`behavior.nut` / `ai_attack_default`). Calling `buildPropertiesForBeingHit` twice (Body + Head) is ~2x `buildPropertiesForDefense` (which vanilla already calls once). Optimize by skipping the Head pass when `headChance == 0` or `target.getCurrentProperties().IsImmuneToHeadshots && headArmor == bodyArmor`, and returning early when `DamageRegularMax == 0`.
- **Risks**: Third-party mods (or Reforged/Hardened until migrated) that put side effects in `onBeforeDamageReceived` without checking `IsSimulation` would fire during AI `getExpectedDamage`. Mitigation: coordinate migration for Reforged (`rf_bone_platings_effect.nut`) and Hardened (`perk_rf_feral_rage.nut`, `lucky_trait.nut`) — both are the only two consumer mods per brief limits (`architecture-brief.md:17`).
- **Order of steps**: (1) Add `IsSimulation`, hook vanilla `bone_platings_upgrade`, add pure `MV_calcOutgoingDamage`/`MV_calcIncomingDamage`; (2) Wire `onScheduledTargetHit`, `onDamageReceived`, `getExpectedDamage`, `getDefaultTooltip`; (3) Add `MV_getDamageSkillContainer()` and remove `lindwurm_tail.getSkills` hijack; (4) Add `InjuryDamage` + `MV_tryApplyInjury` + `MV_onBeforeInjuryCheck`.

#### 4.3 Morale — **Replace**
- **Target design**:
  - **Order-independent state policy**: Replace mutable `MV_ForbiddenMoraleStates = []` with `MV_MoraleStateForbid = {}` and `MV_MoraleStateAllow = {}` (or helper methods `MV_forbidMoraleState(state, priority = 0)` / `MV_allowMoraleState(state, priority = 1)` on `CharacterProperties`, cloned cleanly in `getClone()`, queried via `isMoraleStateAllowed(state)`). Explicit allow overrides forbid regardless of skill `Order` or mod load order.
  - **Dynamic origin rules (fixes `G2-2`, `A2-7`)**: Instead of pushing into `bro.getBaseProperties()` in `anatomists_scenario.onInit`/`onHired`, add `starting_scenario.MV_onUpdateBroProperties(_bro, _properties)` called during `skill_container.update()` for player bros (or attach an invisible non-serialized origin effect skill) so Anatomists' Confident ban is always live on every load/hire/reset without mutating `BaseProperties`!
  - **Unify `player` and `actor` morale (fixes `G2-1`, `G2-4`)**: Remove the 4 hardcoded checks from `player.checkMorale` (`scripts/entity/tactical/player.nut:1245-1263`) as well as `player.setMoraleState`, and check `isMoraleStateAllowed` for the target state inside `MV_isMoraleCheckValid` (so banned checks don't even roll, and `checkMorale` returns `false` when no state change occurs, fixing `G2-4`).
  - **Staged `MoraleCheck` context**: `checkMorale` creates `local info = { Actor = this, Change = _change, Difficulty = _difficulty, Type = _type, ShowIcon = _showIconBeforeMoraleIcon, NoNewLine = _noNewLine, Bravery = 0, Chance = 0, Roll = null, RerollRoll = null, Passed = false, OldState = ..., NewState = ... }` and executes `MV_isMoraleCheckValid(info)` -> `MV_calcMoraleChance(info)` -> `MV_rollMoraleCheck(info)` -> `MV_onMoraleCheckRolled(info)` -> `MV_resolveNewMoraleState(info)` -> `MV_applyMoraleCheckResult(info)`.
  - **Restore vanilla ZoC & Oathtakers fixes**: Keep explicit `setZoneOfControl(getTile(), hasZoneOfControl())` on fleeing in `checkMorale` (`A2-4`, since `onSkillsUpdated` skips while `IsMoving`), and keep the Oathtakers ambition counter for all eligible bros (`A2-6`). Also extract `MV_getActorsForFleeingMoraleCheck()` and `MV_getMoraleCheckDifficultyOnDeath/Flee()` to satisfy request #31.
- **Why improving in place can't bring the same**: Flat array mutation (`push`/`remove`) in `MV_ForbiddenMoraleStates` is mathematically order-dependent; `BaseProperties` injection in `onInit` is structurally prone to load/duplicate bugs (`G2-2`, `A2-7`); inline rolling in `checkMorale` forces combat-log mods to overwrite `checkMorale`.
- **Multi-mod behavior**: Combat-log mods hook `MV_onMoraleCheckRolled` (removing `mod_better_combat_log` from `mod_conflicts.nut` once updated); trait/effect mods call `MV_forbidMoraleState`/`MV_allowMoraleState` in `onUpdate` without order conflicts.
- **Performance**: `MoraleCheck` only runs on morale events (infrequent); using bitmasks (`MV_MoraleStateForbidMask`, `MV_MoraleStateAllowMask` integers!) on `CharacterProperties` makes cloning `getClone()` zero-allocation (even faster than cloning `MV_ForbiddenMoraleStates = []` today!).
- **Risks**: Low; bitmasks handle up to 31 morale states (vanilla has 6).
- **Order of steps**: (1) Bitmask/priority Allow/Forbid on `CharacterProperties` + `player.checkMorale` cleanup (`G2-1`, `G2-4`); (2) Dynamic origin property hook for Anatomists (`G2-2`, `A2-7`); (3) Staged `MoraleCheck` context + `A2-4`/`A2-6` fixes + #31 extraction.

#### 4.4 Cost Preview — **Replace**
- **Target design**:
  - **Snapshot-and-Restore Evaluation (eliminates `G3-3`, `G3-4`, `G3-7`)**:
    - Never run a second `skill_container.update()` to "undo" a preview update!
    - Maintain a reference-counted depth `actor.m.__MV_PreviewEvalDepth <- 0`. On `0 -> 1`: snapshot `actor.m.CurrentProperties` (single table ref), snapshot `SoftResetFields` (plus any registered preview-dirty fields) of all skills, and guard `skill.removeSelf` and `skill_container.add` (plus the 6 actor setters & `collectGarbage`) as no-ops while `__MV_PreviewEvalDepth > 0`.
    - Run ONE `skill_container.update()` to compute preview properties, execute the synchronous callback (UI `asyncCall("updateCostsPreview", ...)` or `getCostString()` or Reforged's overlay), and on `1 -> 0` **restore `actor.m.CurrentProperties = savedProps` and restore saved skill fields directly** — zero second `update()`, zero Dodge corruption (`G3-4`), zero permanent `removeSelf()` (`G3-3`), safe nesting (`G3-7`).
  - **Unified `PreviewState` + Lifecycle Events (eliminates `A3-2`, `A3-4`, `A3-5`, `G3-6`, #98, #118, Test Cases 2 & 7)**:
    - Single object `actor.m.MV_PreviewState`: `{ Type = "skill" | "movement", Skill, TargetTile, Movement = { Start, Destination, End, Tiles, ... }, CostsPreview }`.
    - In `turn_sequence_bar`: fix `JSHandle` proxy (`vargv.insert(0, this.__JSHandle)`, fixing `G3-6`); clamp `actionPointsPreview = Math.max(0, ...)` (`A3-5`); expose `MV_onPreviewBuild(_actor, _state)` (before UI update), `MV_onPreviewApplied(_actor, _state)` (after UI update, so Hardened/Reforged hook in `Normal` instead of `Last`), and `MV_onPreviewEnded(_actor, _endedState)` (runs *before* clearing `MV_PreviewState`, fixing #98!).
    - Reset preview in `tactical_state` ONLY when travel/skill actually executes (inside `executeEntityTravel` when `movementCosts.Tiles != 0` and inside `executeEntitySkill` when `isUsableOn(_targetTile)` succeeds, fixing `A3-2`), and cancel selected action on `skill.onRemoved` regardless of `ExpandedSkillTooltips` (`A3-4`).
    - Populate `Movement = { Start = _activeEntity.getTile(), Destination = this.m.LastTileSelected, ... }` in `computeEntityPath` even when `Tiles == 0` (#118).
    - Wire target-dependent costs (Test Case 2): optional `_targetTile = null` on `getActionPointCost`/`getFatigueCost`/`isAffordable`, refreshed in `tactical_state.updateCursorAndTooltip` when hovered tile changes during `SkillSelected`.
- **Central code sketch**:
  ```squirrel
  q.MV_withPreviewState <- function( _fn, _env, ... ) {
      local actor = this.getActor();
      local entering = (++actor.m.__MV_PreviewEvalDepth == 1);
      local savedProps, savedSkillFields;
      if (entering) {
          savedProps = actor.m.CurrentProperties;
          savedSkillFields = this.m.Skills.map(function(_s) {
              local snap = {};
              foreach (f in ::MSU.Skills.SoftResetFields) snap[f] <- _s.m[f];
              return snap;
          });
          this.update(); // runs once; removeSelf/add/setters guarded by __MV_PreviewEvalDepth > 0
      }
      vargv.insert(0, _env);
      local ret = _fn.acall(vargv);
      if (--actor.m.__MV_PreviewEvalDepth == 0) {
          actor.m.CurrentProperties = savedProps;
          foreach (i, s in this.m.Skills)
              foreach (f, v in savedSkillFields[i]) s.m[f] = v;
      }
      return ret;
  };
  ```
- **Why improving in place can't bring the same**: Today's two-update design is fundamentally incompatible with skills that read `getCurrentProperties()` during `onUpdate` (`G3-4`). Only snapshot-and-restore eliminates the restore-update feedback loop.
- **Multi-mod behavior**: Eliminates Reforged's `NonGarbageSkills` / `try/catch` wrapper (`hitchance_overlay.nut:427-440,606-608`) and Hardened's `hooks_last/turn_sequence_bar.nut`; mods hook `MV_onPreviewBuild` / `MV_onPreviewApplied` / `MV_onPreviewEnded` in `Normal`.
- **Performance**: **Faster than today** — cuts preview `skill_container.update()` calls in half (1 instead of 2; ~1 ms saved per preview in Reforged!).
- **Risks**: Any skill mutating a custom non-`SoftResetFields` field inside `onUpdate` during preview would keep that mutation if it didn't check `actor.isPreviewing()`. Mitigation: expose `::ModularVanilla.Preview.registerSnapshotField(_field)` (mirroring `::MSU.Skills.addToSoftReset`) and document that `onUpdate` must remain idempotent during preview.
- **Order of steps**: (1) Snapshot-and-restore `MV_withPreviewState` + `removeSelf`/`add` guard; (2) `PreviewState` + lifecycle events + `JSHandle` fix (`G3-6`) + `A3-2`/`A3-4`/`A3-5` fixes; (3) Target-aware costs (Test Case 2) and movement preview with `Start`/`Destination` (#118).

#### 4.5 Cost Conversion of Actives — **Replace**
- **Target design**: Replace all 81 files in `mod_modular_vanilla/hooks/skills/actives/` (the pure `onAfterUpdate` conversions) with:
  1. `::ModularVanilla.WeaponMasteries`: registry mapping mastery keys (`Axes`, `Bows`, `Cleavers`, `Crossbows`, `Daggers`, `Flails`, `Hammers`, `Maces`, `Polearms`, `Shields`, `Spears`, `Swords`, `Throwing`, `Fleetfooted`) to `{ isActive(_p, _skill), apply(_skill, _p) }`.
  2. `skill.m.MV_Mastery <- null` + `skill.MV_getMastery()` (returns `m.MV_Mastery` if set, else infers from `this.getItem().getWeaponType()` for weapon skills so modded skills automatically participate in Test Case 9!) + `skill.MV_applyMastery(_properties)`.
  3. One compact data table `::ModularVanilla.VanillaActiveConversions` (~100 lines) listing the 81 vanilla active scripts with their mastery key (or dynamic selector for `decapitate`/`exesword_decapitate`/`smite_skill`/`split_shield`/`strike_skill`), AP-discount eligibility flag (explicitly `false` on `rupture` fixing `G4-6`; `-1` on `footwork`/`rotation` fixing `A4-1`), `CopyItemAccuracy` flag, `SoftResetFields` (`DirectDamageMult` on `shoot_bolt`/`shoot_stake`), and `onItemSet` range/AP setup (`aimed_shot`, `quick_shot`, `split_shield`). A single loop in `VeryEarly` installs all 81 hooks from the table.
- **Why improving in place can't bring the same**: 81 hand-copied files cannot allow a mod to redefine a weapon mastery in one place for vanilla + modded skills (Test Case 9) and keep breeding copy-paste bugs (`A4-1`, `G4-6`).
- **Multi-mod behavior**: Reforged and Hardened delete all 8 active `onAfterUpdate` overwrites + the `reload_handgonne_skill` hook-snipe and hook `::ModularVanilla.WeaponMasteries.<Key>.apply` once; new skills from other mods inherit the change automatically.
- **Performance**: Identical or slightly faster (one table lookup per active skill in `onAfterUpdate`, zero allocations).
- **Risks**: Skills with dual weapon types (e.g., poleaxe with Axe + Polearm) need explicit `m.MV_Mastery` (or skill-side override of `MV_getMastery()`), which the data table already handles for vanilla (`strike_skill`, `smite_skill`, `decapitate`).
- **Order of steps**: (1) Add `WeaponMasteries` registry + `MV_getMastery`/`MV_applyMastery` on `skill`; (2) Build data table covering all 81 vanilla actives (fixing `A4-1` and `G4-6`) and verify cost parity against vanilla; (3) Delete the 81 mechanical files (keeping only non-mastery fixes in `fixes/`).

#### 4.6 Base Items for Named Items — **Replace**
- **Target design**:
  - Replace the runtime parent-table mutation in `mod_modular_vanilla/hooks/items/item.nut:91-153` with `item.MV_collectSkills(_actor = null)` (sketch in TC8 above) so `baseItem.onEquip()` runs natively on `baseItem` itself, respecting `baseItem`'s own parent class, custom `addSkill`, and helper methods.
  - Guard `named_weapon.setValuesBeforeRandomize` (`named_weapon.nut:45`) with `if (_baseItem != null)` (fixes `G5-11`) and remove duplicate `"StaminaModifier"` (`named_weapon.nut:9,16`).
  - Only defer `randomizeValues()` in `item.create` when `this.isItemType(::Const.Items.ItemType.Named)` (or `BaseItemScript != null`), avoiding extra calls on every non-named item instantiation, and expose `MV_onAfterRandomize()` so mods can set final values cleanly after randomization.
- **Why improving in place can't bring the same**: `baseItem.onEquip.call(this)` is structurally incompatible with `baseItem` overriding `addSkill` or calling subclass methods (Test Case 8), and mutating `this[p]` violates encapsulation.
- **Multi-mod behavior**: Removes Hardened's `this.onEquip = ::new(this.m.BaseItemScript).onEquip` hack (`mod_hardened/hooks/items/shields/named/named_shield.nut:11`) and enables Issue #5 (weapon tooltips inspecting `item.MV_collectSkills()`).
- **Performance**: Identical during `onEquip` (1 `::new` of base item, same as today); faster during `create` for non-named items.
- **Risks**: If a base item's `onEquip()` performs side effects other than `addSkill` (e.g. modifying `actor.getFlags()` or spawning particles), `MV_collectSkills` runs them on the temporary `baseItem`; optional `MV_createSkills()` override on items lets modded items bypass `onEquip` capture completely.
- **Order of steps**: (1) Add `m.__MV_SkillCollector` + `MV_collectSkills`; (2) Replace `item.onEquip` tree hook to call `this[this.SuperName].onEquip()` + `baseItem.MV_collectSkills()`; (3) Fix `G5-11` and restrict `create` deferral to named items.

#### 4.7 Vanilla Fixes — **Replace (Organization & Mechanism)**
- **Target design**: Separate repository into `mod_modular_vanilla/core/`, `mod_modular_vanilla/fixes/`, and `mod_modular_vanilla/features/`. Register every vanilla fix through `::ModularVanilla.registerFix(id, def)` backed by MSU settings (or pre-hook config) so any fix or the entire fix module can be toggled off. Convert all wrapper-capable fixes (Section 5) to wrappers, delete obsolete/duplicate fixes (`voice_of_davkul_skill`, `item.clearSkills`), fix remaining bugs (`A5-1` check `this.m.InventoryMode == ::Const.CharacterScreen.InventoryMode.Ground`, `A5-3` tree hook on `named_weapon`/`named_shield`, `A5-5` flip goblin + wolf wound sprites, `A4-2` reset Assault name only after second attack/cancel, `A3-1` track turn changes via `onTurnEnd`/`onRoundStart`/`m.IsLocked` instead of `TurnPosition`), and add runtime `vanilla` version check + CI snapshot diffing (Test Case 11).

#### 4.8 Movement — **Improve in place**
- Extract `MV_applyTerrainEffectsOnMovementFinish(_tile)`, `MV_isMapEdgeFleeTile(_tile)`, `MV_checkMapEdgeMoraleOnMovementFinish(_tile)`, `MV_playMovementSound(_tile)`, `MV_applyTileEffectOnMovementFinish(_tile)` inside `actor.onMovementFinish` (`actor.nut:585-644`).

#### 4.9 Events for Skills and Origins — **Improve in place**
- **Fix `MV_onWorldEntitySpawned` (`G5-3`, `A5-6`)**: Queue spawned entities as `WeakTableRef` in `::ModularVanilla.PendingWorldSpawns` (not solely in `::Time.scheduleEvent`), flush from `world_state.onUpdate` + `starting_scenario.onSpawnAssets` + `world_state.onCombatFinished` (after `clearEvents`), and guard `if (::MSU.isNull(e) || !e.isAlive()) continue;`.
- **Fix `MV_onLocationEntered` (`A5-2`, `G5-2`)**: Move from `hook("scripts/entity/world/location")` to `hookTree("scripts/entity/world/location")` wrapping `onEnter` (runs once on leaf class AFTER `settlement.onEnter` finishes updating situations/roster/shop, covers `town_travel_dialog_module.nut:85` too, and fires regardless of return value, passing `ret` as optional `_openedDefaultScreen`).
- **Fix `MV_getHireableCharacterBackgrounds` (`G5-4`)**: Pre-build during main menu / `AfterHooks` (if safe without `::World`) or re-seed/defer outside campaign RNG generation (verify in game — Section 8).
- **Add Interruption (Test Case 10 / #4, #9)**: `MV_interrupt(_reason, _source)` + `MV_isImmuneToInterrupt` + `MV_onInterrupted`, wrapping vanilla's 5 status effects and knockback skills.
- **Add requested events**: `onBeforeSkillAdded`/`onSkillAdded` (#61), `onPushedBackInTurnOrder` (#65 in `turn_sequence_bar.pushEntityBack`), targeting tooltip event (#108 in `actor.getTooltip`), AI agent property update/reset (#29), settlement shop list hook (#89), `isUsableOn` cheap checks before `onVerifyTarget` (#8).

#### 4.10 Load Order and Packaging — **Improve in place**
- Drain `::ModularVanilla.QueueBucket.Late` in `scripts/!mods_preload/mod_modular_vanilla.nut` (`A5-7`).
- Delete empty/dead files: `mod_modular_vanilla/hooks/tools/weak_table_ref.nut`, `ui/mods/mod_modular_vanilla/css_hooks/ui/control/paperdoll_item.css`, `mod_modular_vanilla/hooks_helper.nut` (unless repurposed for wrapper helpers like `withVirtualTime`).
- Fix `A5-4` in `player.nut:93` (`if (t.getContainer() != null) t.addTitle();`).
- Fix `G1-2` in `skill.nut:49-50` (round to 4+ decimal places, e.g. `roundToDec(x, 4)`, keeping `+ fatigueAdjust` outside `ceil` as in vanilla).
- Update `ReadMe.md` to match actual API (`A1-10`, `A2-8`, `A5-8`).

---

### 5. Replacements That Can Become Wrappers (or Be Deleted)

Of MV's **32 substantial replacements** (`leads/hook_map.txt:78-110`), **17** should become wrappers or be deleted, and **3** (`lindwurm_tail.getSkills`, plus `player.setMoraleState`/`checkMorale` & `actor.*`) remain only where monoliths genuinely must be decomposed:

| Function | Action | How | Why it behaves the same |
|---|---|---|---|
| `voice_of_davkul_skill :: onUse` | **Delete** | Remove file (`A4-4`). | Vanilla 1.5.2 already checks `a.getBackground() != null` (`scripts/skills/actives/voice_of_davkul_skill.nut:62`). |
| `item :: clearSkills` | **Delete** | Remove from `hooks/items/item.nut:36`. | MSU already replaces `clearSkills` in `Normal` bucket (`mod_msu/msu/hooks/items/item.nut:79`), overwriting MV's `VeryEarly` copy anyway. |
| `corpse_explosion_skill :: onUse` | **Wrapper** | Helper `withVirtualTime`: set `::TimeUnit.Real = ::TimeUnit.Virtual`, call `__original(...)`, restore `::TimeUnit.Real`. | Vanilla only uses `TimeUnit.Real` for its two `scheduleEvent` calls (`corpse_explosion_skill.nut:126,131`); brief verified `::TimeUnit.Real` is writable at runtime. |
| `fire_mortar_skill :: onUse` | **Wrapper** | Same `withVirtualTime` wrapper. | Only diff vs vanilla is `TimeUnit.Real` -> `Virtual` (`vanilla_diff.md:695`). |
| `fire_mortar_skill :: updateImpact` | **Wrapper** | Same `withVirtualTime` wrapper. | Only diff vs vanilla is `TimeUnit.Real` -> `Virtual` (and cosmetic `MSU.Array.rand`). |
| `geomancy_once_skill :: updateTiles` | **Wrapper** | Same `withVirtualTime` wrapper. | Only diff vs vanilla is `TimeUnit.Real` -> `Virtual` (`vanilla_diff.md:721`). |
| `lightning_storm_skill :: updateImpact` | **Wrapper** | Same `withVirtualTime` wrapper. | Only diff vs vanilla is `TimeUnit.Real` -> `Virtual` (`vanilla_diff.md:767`). |
| `lightning_storm_skill :: onImpact` | **Wrapper** | Same `withVirtualTime` wrapper. | All tile `scheduleEvent` calls run synchronously inside `onImpact`'s `foreach` (`vanilla_diff.md:779`). |
| `throw_acid_flask :: onUse`, `throw_daze_bomb_skill :: onUse`, `throw_fire_bomb_skill :: onUse`, `throw_holy_water :: onUse`, `throw_smoke_bomb_skill :: onUse` (5 functions) | **Wrapper** | Wrap `::Tactical.spawnProjectileEffect` (capture returned `delay`, default `1`) and `::Time.scheduleEvent` (substitute `::TimeUnit.Virtual` and `delay`) around `__original(_user, _targetTile)`, then restore both. | Preserves `return true` (fixing `A4-3`), preserves other mods' hooks on `onUse`, and applies exact same projectile-synced virtual delay. (Verify native slot mutability on `::Tactical`/`::Time` — Section 8.) |
| `named_estoc :: onEquip`, `named_poleaxe :: onEquip` (2 functions) | **Wrapper** | Delete both replacements; add one `hookTree` wrapper on `named_weapon` and `named_shield` `onEquip`: after `__original()`, if `this.m.Name.len() == 0`, generate name via `named_weapon`/`named_shield` logic. | Fixes all 4 vanilla buggy named items (`named_estoc`, `named_poleaxe`, `named_exesword`, `named_buckler_shield`, `A5-3`) plus modded ones without copying any `onEquip`. |
| `dislocated_shoulder_injury :: onUpdate` | **Wrapper** | Save `local ap = actor.getActionPoints()`, call `__original(_properties)`, restore `actor.m.ActionPoints = ap` (or suppress `actor.setActionPoints` during `__original`); remove `onAfterUpdate` hook. | `skill_container.update()` already clamps `setActionPoints(min(AP, APMax))` after ALL `onUpdate` and `onAfterUpdate` finish (`scripts/skills/skill_container.nut:453`), fixing both the vanilla bug and `G2-8`. |
| `tactical_entity_manager :: update` | **Wrapper** *(conditional)* | Swap `::Time.getVirtualTimeF` to `::Time.getRealTimeF` (or `@() -9999.0` while `::Tactical.State.isPaused()`) around `__original()`. | Neither `checkCombatFinished()` nor `playIdleSound()` calls `getVirtualTimeF()` (`tactical_entity_manager.nut:117`, `actor.nut:1129`). Conditional on verifying `::Time` method swap in game (Section 8); if native slot is read-only or overhead is unwanted on per-frame `update()`, keeping the 30-line replacement is justified. |
| `lindwurm_tail :: getSkills` | **Delete** | Replaced by `MV_getDamageSkillContainer()` (Section 4.2). | Removes `A2-1` and `A2-5`. |

**Must remain replacements (12–14 functions) — and why**:
- `skill.attackEntity`, `skill.getHitchance`, `skill.onScheduledTargetHit`, `actor.onDamageReceived`, `lindwurm_tail.onDamageReceived`, `actor.onMovementFinish`, `actor.setMoraleState`, `actor.checkMorale`, `player.setMoraleState` (plus `player.checkMorale` to fix `G2-1`): core monolithic vanilla functions whose internal decisions call nothing hookable; decomposing them is MV's core mission.
- `player_party.updateStrength`: vanilla sorts by level and hardcodes `10.0 + (level - 1) * 2.0` inline (`scripts/entity/world/player_party.nut:10-28`); wrapping cannot change sort key or per-bro formula.
- `player.setStartValuesEx`: passing `_addTraits = false` to `__original` would run `addEquipment`/`setAppearance`/`Skills.update()`/`Hitpoints` *before* traits are added (`scripts/entity/tactical/player.nut:1964-2010`), changing order and HP; replacement is cleaner than re-running half the function.
- `skill.getFatigueCost`: vanilla computes `Math.ceil(...)` inline (`scripts/skills/skill.nut:396`), and target-dependent costs (Test Case 2) require passing `_targetTile` anyway; swapping `::Math.ceil` on a hot path is worse than a clean 12-line replacement.
- `cascade_skill.onUse` & `hail_skill.onUse`: MV changes the `activeEntity == null` branch condition in the middle of the function (`vanilla_diff.md:645-647`) as well as the scheduled callbacks; mocking `getActiveEntity` + `scheduleEvent` would be a fragile swap chain, so clean replacement is justified (note: if `activeEntity == null` is kept or fixed, guard `_user.isAlive()` in `attackEntity` as well).

*(Note: all 81 mechanical `onAfterUpdate` replacements in `actives/` are also collapsed into 1 data-driven loop — still replacing vanilla's absolute `=` assignments, because vanilla overwrites `this.m.FatigueCostMult = 1.0` so a wrapper cannot recover prior multipliers without saving/dividing/restoring, which fails when vanilla sets `0` or overwrites `ActionPointCost`.)*

---

### 6. Candidates for MSU

MSU is widely used and must never break existing mods; every candidate below is additive, with old MSU APIs preserved and deprecated.

| Feature | Status | Benefit & what MSU already has | Non-breaking addition & deprecation | Risks & what to test |
|---|---|---|---|---|
| **Cost Preview (Snapshot + Lifecycle)** | **Not yet** *(prove stable in MV first!)* | Replaces MV sitting awkwardly on top of MSU's preview (`msu/hooks/.../turn_sequence_bar.nut:33`, `msu/hooks/skills/skill_container.nut:259`, `msu/hooks/skills/skill.nut:493`) and eliminates duplicate `JSHandle` swaps (`G3-6`). | Add `MV_withPreviewState` (as `MSU` preview evaluation) and `onPreviewBuild`/`onPreviewApplied`/`onPreviewEnded` alongside existing `onAffordablePreview`/`modifyPreviewField`. Deprecate `onAffordablePreview`/`modifyPreviewField` while keeping them invoked inside `onPreviewBuild` so existing MSU mods keep working. Fix MSU's `MSU_JSHandle` bug (`turn_sequence_bar.nut:13`) immediately! | Risk: mods reading `skill_container.m.IsPreviewing` or `skill.m.PreviewField` directly. Test: Dodge defense during/after preview (`G3-4`), `removeSelf` during preview (`G3-3`), nested `getCostString` (`G3-7`), MSU's own `modifyPreviewField` consumers, camera drag / invalid click (`A3-2`). |
| **Base Items for Named Items + `MV_collectSkills`** | **Not yet** *(prove collector design in MV first)* | MV's own `ReadMe.md:199` notes this belongs in MSU; general item-creation infrastructure useful to every content mod. MSU already hooks `scripts/items/item` (`msu/hooks/items/item.nut:1`) with `getSkills()`, `isItemType()`, `clearSkills()`. | Add `BaseItemScript`, `IsUsingBaseItemSkills`, `getBaseItemFields`, `setValuesBeforeRandomize`, `MV_collectSkills` (as `collectSkills`) to `msu/hooks/items/item.nut` and `named_*`. Nothing deprecated. | Risk: mods with custom `randomizeValues` or `create` hooks expecting final values in `create`. Test: vanilla + Reforged + Hardened named items on spawn, equip, unequip, save/load, and TC8 (base item with custom parent + `addSkill`). |
| **Skill container events (`onMoraleStateChanged`, `onInterrupted`, `onBeforeSkillAdded`, `onPushedBack`, `getQueryTargetValueMult`)** | **Ready** *(for simple events like `onMoraleStateChanged` & `getQueryTargetValueMult`; **Not yet** for `onInterrupted`)* | MSU already owns `::MSU.Skills.addEvent` (`msu/utils/skills.nut:15`) and `callSkillsFunction` (`msu/hooks/skills/skill_container.nut:28`) and already hosts 15+ custom skill events (`onMovementStarted`, `onEquip`, `onDeathWithInfo`, etc.). Centralizing skill events in MSU prevents `MV_` vs `MSU_` prefix fragmentation. | Register via `::MSU.Skills.addEvent(...)`; MV keeps thin alias or calls MSU's event. Note: `getQueryTargetValueMult` returns a product (needs a small accumulator helper, not plain `callSkillsFunction`). | Risk: `callSkillsFunction` leaves `IsUpdating = true` on thrown exception (`msu/hooks/skills/skill_container.nut:34-52`), and `onMoraleStateChanged` requires MV's `setMoraleState` hook to trigger unless MSU also wraps `setMoraleState`. Test: event firing order, garbage skills skipped, AI scoring perf with `getQueryTargetValueMult`. |
| **`MV_getHireableCharacterBackgrounds`** | **Not yet** *(fix `G5-4` RNG consumption first)* | General world-config query helper, fits MSU's `::MSU.Utils` / `::Const` helpers rather than vanilla modularization. | Add `::MSU.Utils.getHireableCharacterBackgrounds()` once RNG-safe; keep MV alias. | Risk: instantiating modded settlements/buildings/situations before `::World.State` exists (`G5-4`). Test: identical campaign map seed with and without calling the getter; modded backgrounds included. |
| **MSU `turn_sequence_bar` `JSHandle` fix (`G3-6`)** | **Ready (bugfix)** | MSU itself has the exact `vargv.insert(0, this)` crash bug (`msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:13`) that MV copied. | Change `vargv.insert(0, this)` to `vargv.insert(0, this.__JSHandle)`. | Test: any other `asyncCall` fired while `setActiveEntityCostsPreview` runs. |

*(Core vanilla modularizations — Attack pipeline, Damage/Injuries, Morale rules, Movement, Actives mastery conversion, and Vanilla Fixes — should stay in MV, not MSU, because they replace vanilla combat functions and belong in a dedicated modularization layer.)*

---

### 7. Rejected Ideas

1. **Instantiating a BB script class (`::new("scripts/.../mv_attack")`) inside `getHitchance`**: Rejected because `getHitchance` runs thousands of times per battle in AI scoring and Reforged's HitchanceOverlay (0.4 ms/call with Reforged, `architecture-brief.md:143`), and moving step methods off `skill` prevents individual skills from overriding a step on themselves without global hooks. Using a lightweight `AttackContext` table + hookable methods on `skill` + `Outcomes` registry gives full extensibility with zero `getHitchance` allocation overhead.
2. **Moving weapon mastery logic into `perk_mastery_*.onAfterUpdate`**: Rejected because vanilla sets `BaseProperties.IsSpecializedIn* = true` directly on 300+ enemy definitions without giving them the mastery perk (`scripts/entity/tactical/enemies/bandit_leader.nut:39-48`, `bandit_marauder.nut:35-42`). A mastery registry keyed by specialization property (`IsSpecializedIn*`) serves both player perks and enemies uniformly.
3. **Replacing Modern Hooks with a custom global phase/event-bus framework across all of MV**: Rejected for Movement, Events, and general hooks. Modern Hooks' `hook`/`hookTree` with `__original` already composes cleanly for linear hooks; adding a second dispatch layer everywhere adds indirection and debugging friction without solving any test case that hookable methods + targeted registries (`Attack.Outcomes`, `WeaponMasteries`, `Fixes`) don't already solve.
4. **Cloning the entire `actor` / `skill_container` for Cost Preview**: Rejected. Actors hold native engine pointers, sprites, tiles, weakrefs, and circular references to items/skills; deep-cloning an actor is impossible in Squirrel/BB, whereas snapshot-and-restore of `CurrentProperties` + `SoftResetFields` is O(skills), exact, and cuts `update()` calls in half.
5. **Wrapping preview updates in `try/catch` to restore flags**: Rejected per user limit (`architecture-brief.md:18`: broken code must fail visibly) and because snapshot-and-restore only runs one `update()` without silently swallowing errors.
6. **Wrapping `actor.onDamageReceived` or `skill.attackEntity` instead of replacing them**: Rejected. Both are 150+ line monolithic vanilla functions with internal local variables, branching, and inline math that call nothing hookable; breaking them up is the core reason MV exists.

---

### 8. Open Questions

1. **Native slot mutability on `::Time` and `::Tactical` (game test)**: Can `::Time.scheduleEvent`, `::Time.getVirtualTimeF`, and `::Tactical.spawnProjectileEffect` be temporarily swapped in Squirrel (either directly or via `getclass()`, as Hardened does in `main_hardened.nut:257-305`) without C++ errors? This decides whether the 5 `throw_*` skills and `tactical_entity_manager.update` become wrappers.
2. **Combat log vs `RerollDefenseChance` timing (user decision)**: Vanilla prints the attack log *before* `RerollDefenseChance` (`scripts/skills/skill.nut:1452-1496`), hiding Lucky's reroll from the player. Should the new Attack pipeline preserve hidden rerolls (pre-reroll log) or resolve rerolls before logging so third outcomes like Graze never log "hits" and then reroll into a graze/miss?
3. **`MV_getHireableCharacterBackgrounds` timing (game test)**: Can all vanilla + Reforged + Hardened `settlement`, `attached_location`, `building`, and `situation` scripts be instantiated safely in `AfterHooks` (before any campaign RNG seed is set), avoiding `G5-4`? If any modded settlement touches `::World.State`, we instead need a way to isolate RNG (or cache at first `world_state.onInit` before map generation).
4. **Target-dependent costs in AI scoring (user decision)**: Should MV's target-aware `getActionPointCost(_targetTile)` / `getFatigueCost(_targetTile)` also be wired into vanilla AI behaviors (`ai_attack_default`, etc.) where they currently check `skill.isAffordable()` before iterating targets, or only into `skill.isUsableOn`, `skill.use`, and player preview?
5. **Opt-in toggle granularity for Vanilla Fixes (user decision)**: Should vanilla fixes be toggled per-module (all fixes on/off), per-fix in MSU ModSettings (20+ checkboxes), or per-fix via a code/config table with one master MSU toggle?

---

### 9. Bugs Came Across by Chance

1. **MV — Dead `clearSkills` fix overwritten by MSU**: `mod_modular_vanilla/hooks/items/item.nut:36` replaces `item.clearSkills` in `VeryEarly`, which is unconditionally overwritten by MSU's replacement in `Normal` (`mod_msu/msu/hooks/items/item.nut:79`). (Confirmed)
2. **MV — Duplicate `"StaminaModifier"` entry**: `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:9,16` lists `"StaminaModifier"` twice in `getBaseItemFields()`. (Confirmed)
3. **MV — Goblin Grunt potion check gated behind `IsFleetfooted`**: `mod_modular_vanilla/hooks/skills/actives/footwork.nut:9` and `rotation.nut:9` moved `hasSkill("effects.goblin_grunt_potion")` inside `if (_properties.IsFleetfooted)`, whereas vanilla (`scripts/skills/actives/footwork.nut:130`) checks it unconditionally (matters if a mod modifies `IsFleetfooted` independently of the potion). (Confirmed)
4. **MSU — `MSU_JSHandle` proxy crashes on non-preview calls**: `mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:13` passes `this` (the proxy table) instead of `this.__JSHandle` to native `asyncCall.acall(vargv)` — the upstream source of MV's `G3-6`. (Confirmed)
5. **MSU — Preview `temp` table key collision**: `mod_msu/msu/hooks/skills/skill.nut:503,521` stores both `this.m[field]` and `properties[field]` into the same `temp[field]` table; if a skill previews a skill field and a property with the same key, restoring overwrites `this.m[field]` with the property value. (Confirmed)
6. **Vanilla — `actor.playIdleSound` missing `()`**: `scripts/entity/tactical/actor.nut:1131` writes `(this.isHiddenToPlayer ? 0.33 : 1.0)` without calling the function, so the closure is always truthy and all idle sounds play at 33% volume even when visible. (Confirmed)
7. **Vanilla — Duplicate `onEquip` in `named_shield`**: `scripts/items/shields/named/named_shield.nut:56` and `:111` define identical `function onEquip()` twice in the same table literal (harmless overwrite, dead code). (Confirmed)
8. **Hardened — `MV_onAttackRolled` throws in tactical scenarios**: `mod_hardened/mod_hardened/hooks/skills/skill.nut:144` accesses `::World.Assets.m.CombatDifficulty` without checking `("Assets" in ::World) && ::World.Assets != null`, throwing in standalone tactical scenarios from the main menu. (Confirmed)
9. **Hardened — `perk_rf_bone_breaker` leaks `MV_applyInjury` mock if attacker dies**: `mod_hardened/mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut:27-30,40-44` mocks `_targetEntity.MV_applyInjury` in `onBeforeTargetHit` and only cleans it up in `onTargetHit`; if the attacker dies during `onDamageReceived` (e.g. reflect/thorns), `skill.onScheduledTargetHit` returns early at `skill.nut:656`, leaving the surviving target permanently unable to receive injuries. (Confirmed)

---

### 10. Coverage

- **Read in full**:
  - Briefs & leads: `architecture-brief.md`, `brief.md`, `leads/hook_map.txt`, `leads/api_use.txt`, `leads/vanilla_diff.md`, `leads/cost_conversion.md`.
  - All of `src/mod_modular_vanilla` except the 81 mechanical `onAfterUpdate`-only files in `hooks/skills/actives/` (read in full via `leads/cost_conversion.md`): `scripts/!mods_preload/mod_modular_vanilla.nut`, `ReadMe.md`, `mod_conflicts.nut`, `hooks_helper.nut`, `config/mod_modular_vanilla_config.nut`, all config/ai/entity/factions/items/native/scenarios/skills(non-mechanical)/states/tools/ui hooks, `tests/build_goblin_camp_action.nut`, and `paperdoll_item.css`.
  - MSU: `scripts/!mods_preload/msu.nut`, `msu/utils/skills.nut`, `msu/hooks/skills/skill.nut`, `msu/hooks/skills/skill_container.nut`, `msu/hooks/entity/tactical/actor.nut`, `msu/hooks/items/item.nut`, `msu/hooks/states/tactical_state.nut`, `msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut`.
  - Reforged/Hardened consumer files: `mod_hardened/hooks/skills/perks/perk_rf_bone_breaker.nut`, `mod_hardened/hooks_last/turn_sequence_bar.nut`, `mod_hardened/hooks_last/snipe_hooks.nut`, `mod_hardened/api/hooks_early/skills/actives/reload_handgonne_skill.nut`, `mod_hardened/hooks/items/shields/named/named_shield.nut`, `mod_hardened/api/hooks/items/weapons/named/named_weapon.nut`, `mod_hardened/hooks/skills/perks/perk_rf_feral_rage.nut`, `mod_hardened/hooks/skills/traits/lucky_trait.nut`, `mod_reforged/hooks/skills/skill_container.nut`, `mod_reforged/hooks/skills/actives/hook.nut`, `mod_reforged/hooks/skills/actives/shoot_bolt.nut`, `mod_reforged/hooks/skills/perks/perk_mastery_polearm.nut`, `mod_reforged/scripts/skills/effects/rf_bone_platings_effect.nut`.
- **Read in targeted sections / skimmed**:
  - Vanilla 1.5.2: `skill.nut` (costs, `isUsableOn`, `use`, `getExpectedDamage`, `getHitchance`, `attackEntity`, `onShieldHit`, `divertAttack`, `onScheduledTargetHit`), `actor.nut` (setters, `onOtherActorDeath`/`Fleeing`, `onSkillsUpdated`, `playIdleSound`, `onDamageReceived`/`onMovementFinish`/`checkMorale` via `vanilla_diff.md`), `player.nut` (`setMoraleState`, `checkMorale`, `setStartValuesEx`), `lindwurm_tail.nut`, `skill_container.nut` (`add`, `remove`, `collectGarbage`, `update`, `buildProperties*`), `tactical_state.nut` (skill/travel preview & `updateCursorAndTooltip`), `turn_sequence_bar.nut`, `tactical_entity_manager.nut`, `item.nut`, `weapon.nut`, `named_weapon.nut`, `named_shield.nut`, `named_armor.nut`, `bone_platings_upgrade.nut`, `location.nut`, `settlement.nut`, `world_state.nut` (`enterLocation`), `player_party.nut`, `character_screen.nut`, `config/character.nut`, `stunned_effect.nut`, `disarmed_effect.nut`, `shieldwall_effect.nut`, `goblin_grunt_potion_effect.nut`, `dislocated_shoulder_injury.nut`, `footwork.nut`, `cascade_skill.nut`, `throw_acid_flask.nut`, `voice_of_davkul_skill.nut`, `perk_mastery_polearm.nut`, `ai_attack_default.nut`.
  - Modern Hooks: `private_globals.nut` (`__processRawHooks`, `__finalizeHooks` / `hookTree`).
  - Reforged/Hardened large files: `hitchance_overlay.nut` (preview sections), `mod_reforged/hooks/entity/tactical/actor.nut`, `mod_hardened/api/hooks/entity/tactical/actor.nut`, `mod_hardened/hooks/entity/tactical/actor.nut`, `mod_hardened/api/hooks/skills/skill.nut`, `mod_hardened/hooks/skills/skill.nut`, `mod_hardened/scripts/!mods_preload/main_hardened.nut` (`mockFunction`).
