## Findings

### A3-1 [major] [confirmed] Skill bar affordability overlays never see MV preview updates because `MV_doCostsPreview` uses `asyncCall`
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:150-156`
- Category: ui
- Scenario: A character has a skill or perk that modifies active skills' AP or Fatigue costs in `onUpdate`/`onAfterUpdate` when `actor.isPreviewing()` is true (the core feature of MV's preview system, used by Reforged's `perk_rf_combo`, `perk_rf_vigorous_assault`, `perk_rf_vanquisher`, `perk_mastery_spear`, and Hardened's `perk_rf_leverage`, `perk_rf_the_rush_of_battle`). When the player selects a skill or previews a path with MSU's `ExpandedSkillTooltips` enabled, the skill bar's unaffordable overlay (red X) is calculated from the *non-preview* skill costs instead of the previewed costs—contradicting the skill tooltips (`getCostString`). For example, in Reforged a bro with inactive `perk.rf_combo`, 7 AP, and two 4-AP cleaver skills (Cleave and Decapitate) selects Cleave (`actionPointsPreview = 3`); Combo will activate and reduce Decapitate to 3 AP, so Decapitate's tooltip shows green `3 AP`, yet its icon in the skill bar displays the red X. Conversely, after moving 2 tiles with `perk.rf_vigorous_assault` (3-AP attacks) and 6 AP left, selecting one 3-AP attack leaves 3 AP and expires Vigorous Assault (raising other attacks back to 4 AP), yet those icons show no red X even though their tooltips show red `4 AP`. In addition, the two full `skill_container.update()` calls inside `setActiveEntityCostsPreview` have no effect on the UI.
- Evidence:
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:150-156`: `setActiveEntityCostsPreview` runs `activeEntity.getSkills().MV_runBetweenPreviewUpdates(this.MV_doCostsPreview, this)`, where `MV_doCostsPreview` only calls `this.m.JSHandle.asyncCall("updateCostsPreview", this.m.ActiveEntityCostsPreview)`.
  - `mod_modular_vanilla/hooks/skills/skill_container.nut:34-41`: `MV_runBetweenPreviewUpdates` runs `MV_doPreviewUpdate(true)`, calls `MV_doCostsPreview()`, and immediately calls `MV_doPreviewUpdate(false)` (`this.update()` with `MV_IsPreviewing = false`). Because `asyncCall` only queues an asynchronous IPC message to JS and returns immediately, MSU's `skill_container.update` (`mod_msu/msu/hooks/skills/skill_container.nut:15`) `softReset`s all skills and recomputes non-preview costs before JS executes `updateCostsPreview`.
  - Vanilla `ui/screens/tactical/modules/tactical_screen_turnsequencebar/turnsequencebar_module.js:2280-2290, 1486, 2425-2428`: JS `updateCostsPreview` calls `updateEntitySkillsPreview(_previewData.id)` -> `SQ.call(this.mSQHandle, 'onQueryEntitySkills', _entityId, _callback)`.
  - Vanilla `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:972-982, 1224-1257`: `onQueryEntitySkills` -> `convertEntitySkillsToUIData` calls `skill.isAffordablePreview()` (`:1242`) with no MV preview update active. Neither MV nor MSU wraps `onQueryEntitySkills`, `convertEntitySkillsToUIData`, or `isAffordablePreview` in `MV_runBetweenPreviewUpdates` (`mod_msu/msu/hooks/skills/skill.nut:555-562` only applies MSU's own `PreviewField`/`PreviewProperty`).
  - Reforged consumers relying on this: `mod_reforged/scripts/skills/perks/perk_rf_combo.nut:64-86`, `mod_reforged/scripts/skills/perks/perk_rf_vigorous_assault.nut:58-127`.
- Refutation tried: Checked whether `MV_doCostsPreview` does anything else besides `asyncCall` (no, 1 line). Grepped MV, MSU, Reforged, and Hardened for hooks on `onQueryEntitySkills`, `convertEntitySkillsToUIData`, and `isAffordablePreview` (only Reforged's `recover_skill.nut:87` hooks `isAffordablePreview` to check `actor.isPreviewing()`, which does not run a preview update).
- Reproduce: In Reforged with `ExpandedSkillTooltips` on, give a bro `perk.rf_combo` and a weapon with two 4-AP attacks; at 7 AP, click the first 4-AP attack. Observe the second 4-AP skill icon gets the red-X unaffordable overlay while hovering it shows green `3 AP`.
- Cause: structure (wrapping an asynchronous JS IPC call in a synchronous enter/exit update pair).

### A3-2 [major] [confirmed] `initNextRound` fails to clear `__MV_FirstSlotEntityID` when the previous round ended at `TurnPosition == 0`, skipping `onTurnStart` next round
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:69-77`
- Category: state
- Scenario: At the start of a round (`TurnPosition == 0`), the first-acting entity A kills every other actor currently in `CurrentEntities` while at least one hostile remains in `AllEntities` (added via `addEntity`, e.g., a medium or large Ifrit splitting into smaller Ifrits on death, or a Schrat that spawned a sapling on hit before dying). Because removing entries at `currentIndex > 0` does not increment `TurnPosition`, `CurrentEntities` shrinks to `[A]` with `TurnPosition == 0`. Ending A's turn sets `IsInitNextRound = true` without incrementing `TurnPosition`. When `initNextRound()` runs, `tp` is `0` and vanilla sets `this.m.TurnPosition = 0`, so `tp != this.m.TurnPosition` is false and `__MV_FirstSlotEntityID` stays `A.getID()`. In the next round, if A acts first again (higher initiative or Adrenaline), `onEntityEntersFirstSlot(A.getID())` matches `__MV_FirstSlotEntityID` and returns early without calling `__original`, completely skipping `A.onTurnStart()`: A gets no fatigue recovery, no HP recovery, no `onTurnStart` skill ticks/expirations (e.g., Shieldwall/Spearwall/Riposte/Indomitable/Adrenaline do not expire; Bleed/Poison do not tick), no fleeing rally check, no visibility update, and (if AI) no `AIAgent.onTurnStarted()`.
- Evidence:
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:38-50`: `onEntityEntersFirstSlot` returns early if `_entityId == this.m.__MV_FirstSlotEntityID`.
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:69-77`: `initNextRound` only sets `this.m.__MV_FirstSlotEntityID = null` if `tp != this.m.TurnPosition`.
  - Vanilla `scripts/entity/tactical/enemies/sand_golem.nut:127` + `scripts/entity/tactical/actor.nut:79, 2289-2299`: split Ifrits have `IsActingImmediately == false`, so `onPlacedOnMap` calls `TurnSequenceBar.addEntity` (`AllEntities` only, not `CurrentEntities`).
  - Vanilla `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:276-295, 412-421`: removing non-first entities and ending turn when `CurrentEntities.len() <= 1` both leave `TurnPosition == 0`.
  - Vanilla `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:320-385`: `initNextRound` clears the JS bar (`:329`) and sets `this.m.TurnPosition = 0` (`:374`).
  - Vanilla `scripts/entity/tactical/actor.nut:1221-1319`: `onRoundStart` refreshes AP (`:1233`), while fatigue/HP recovery, `Skills.onTurnStart()`, morale rally, visibility, and `AIAgent.onTurnStarted()` all run in `onTurnStart`.
- Refutation tried: Checked all callers of `initNextRound` (`turn_sequence_bar.nut:1345` after clearing `IsInitNextRound = false`, and battle start in `tactical_state.nut`) and hooks in Reforged/Hardened (`mod_reforged/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:20-25`, `mod_hardened/api/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:5-9`); none change `TurnPosition`, and `initNextRound` only returns early when `IsBattleEnded == true` (`vanilla:322`).
- Reproduce: Fight 1 medium Ifrit with 1 faster bro (e.g. Lone Wolf or Arena 1v1). On Round 1 (`TurnPosition == 0`), kill the Ifrit so it splits, build fatigue / activate Shieldwall or Adrenaline, and end turn. On Round 2, the bro acts first again with no fatigue recovery and Shieldwall/Adrenaline still active.
- Cause: slip (copy-pasted the `tp != this.m.TurnPosition` guard from `initNextTurn` into `initNextRound`, where `TurnPosition` is reset to `0` rather than incremented).

### A3-3 [major] [confirmed] `MV_doPreviewUpdate` suppresses `collectGarbage` but not `removeSelf()` or `SkillsToAdd`, permanently deleting or adding skills during preview
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22, 99-103`
- Category: state
- Scenario: A vanilla skill calls `this.removeSelf()` inside `onUpdate` when its condition does not hold during a preview update:
  1. When a mod uses `MV_doPreviewUpdate` while temporarily relocating an actor for movement preview (as Reforged does in `hitchance_overlay.nut:629`), a bro standing in smoke previewing movement to a non-smoke tile triggers `smoke_effect.onUpdate`, which calls `this.removeSelf()`, setting `m.IsGarbage = true`.
  2. When a previewed skill grants immunity to Daze, Stun, or Disarm in `onUpdate`, `dazed_effect.onUpdate`, `stunned_effect.onUpdate`, or `disarmed_effect.onUpdate` reads `actor.getCurrentProperties().IsImmuneTo*` during `MV_doPreviewUpdate(false)` (see A3-4) and calls `this.removeSelf()`.
  Because MV only suppresses `collectGarbage` during `MV_IsDoingPreviewUpdate` and never blocks or restores `m.IsGarbage` (or `m.SkillsToAdd`), the skill immediately disappears from `hasSkill`/`getSkillByID`/`query` and is permanently deleted on the next normal `update()`.
- Evidence:
  - `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22, 99-103`: skips `collectGarbage` while `MV_IsDoingPreviewUpdate` is true, with no protection on `skill.removeSelf()` (`m.IsGarbage`) or `m.SkillsToAdd`.
  - Vanilla `scripts/skills/skill.nut:769-772`: `removeSelf()` sets `this.m.IsGarbage = true`.
  - Vanilla `scripts/skills/skill_container.nut:62-65, 319-409`: `add()` during `IsUpdating` pushes into `m.SkillsToAdd`, and all query/lookup methods skip skills with `isGarbage() == true`.
  - Vanilla skills calling `removeSelf()` in `onUpdate`: `scripts/skills/effects/smoke_effect.nut:82-85`, `scripts/skills/effects/dazed_effect.nut:125, 140`, `scripts/skills/effects/stunned_effect.nut:105, 132`, `scripts/skills/effects/disarmed_effect.nut:106-112, 141`, `scripts/skills/effects/hex_master_effect.nut:90-92`, `scripts/skills/effects/hex_slave_effect.nut:109-111`.
  - Confirmed in practice by Reforged's explicit workaround in `mod_reforged/hitchance_overlay.nut:606-608, 667-671` (`NonGarbageSkills` saved and restored because MV leaves `smoke_effect` marked garbage).
- Refutation tried: Checked whether MV hooks `skill.removeSelf` or `skill_container.add` anywhere (it does not; grepped `<mod>` for `MV_IsDoingPreviewUpdate`). Checked whether `MV_doPreviewUpdate(false)` clears `m.IsGarbage` (it does not).
- Reproduce: Put a bro in a smoke cloud and call `MV_doPreviewUpdate(true)` with `getTile` temporarily returning an adjacent non-smoke tile (without Reforged's `NonGarbageSkills` workaround), then `MV_doPreviewUpdate(false)` and `update()`; `effects.smoke` is permanently removed. Or give a dazed bro a modded skill that sets `_properties.IsImmuneToDaze = true` while `actor.isPreviewing()` and select it; `effects.dazed` is permanently removed.
- Cause: structure (suppressing `collectGarbage` hides removal only until the next real update instead of isolating `m.IsGarbage` / `m.SkillsToAdd` during preview updates).

### A3-4 [major] [confirmed] `MV_doPreviewUpdate(false)` runs `update()` against stale preview `CurrentProperties`, leaking preview stats into real actor properties
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22, 34-41`
- Category: state
- Scenario: `MV_doPreviewUpdate(true)` overwrites `actor.m.CurrentProperties` with the previewed properties. When `MV_doPreviewUpdate(false)` subsequently calls `this.update()` to restore the real properties, every skill's `onUpdate` and `onAfterUpdate` executes *before* `actor.setCurrentProperties(current)` runs. Any vanilla skill that reads `actor.getCurrentProperties()`, `actor.getBravery()`, or `actor.getInitiative()` during `onUpdate`/`onAfterUpdate` therefore computes the *real* properties from the *preview* properties, leaving corrupted values on `actor.m.CurrentProperties` until the next non-preview `update()`.
  - Concrete Reforged scenario: A bro with `injury.rf_dislocated_jaw` (applies `BraveryMult *= 0.7` during preview of non-attack skills) stands near an ally with `perk.captain` (giving `effects.captain`, whose `onAfterUpdate` calls `actor.getBravery()` -> `this.m.CurrentProperties.getBravery()`). Suppose the bro has 75 Bravery and the Captain has 80 Bravery (real bonus = `min(12, 80 - 75) = 5`). Clicking any non-attack skill (e.g. Shieldwall, Taunt, Rally, Footwork, Rotation) runs `MV_doPreviewUpdate(true)` (dropping `CurrentProperties` Bravery to ~52) followed by `MV_doPreviewUpdate(false)`. During the restore update, `captain_effect.onAfterUpdate` still reads `actor.getBravery() == 52`, adds `+12` Bravery instead of `+5` (and sets `m.Difference = 12`), and `setCurrentProperties` persists the inflated Bravery onto the bro's real stats.
  - Same leak affects `dodge_effect.onAfterUpdate` (reads `actor.getInitiative()`, leaking previewed Initiative/Stamina changes into real Melee/Ranged Defense), `dazed_effect`/`stunned_effect`/`disarmed_effect` (read `CurrentProperties.IsImmuneTo*`, permanently removing themselves per A3-3), and `shieldwall_effect`/`spearwall_effect` (read `CurrentProperties.IsSpecializedIn*`).
- Evidence:
  - `mod_modular_vanilla/hooks/skills/skill_container.nut:10-22, 34-41`: `MV_doPreviewUpdate(true)` runs `this.update()`, then `MV_doPreviewUpdate(false)` runs `this.update()` without first restoring `actor.m.CurrentProperties` to the pre-preview snapshot.
  - Vanilla `scripts/skills/skill_container.nut:434-446`: `onUpdate` and `onAfterUpdate` run before `this.m.Actor.setCurrentProperties(current)`.
  - Vanilla `scripts/entity/tactical/actor.nut:194-197, 220-223`: `getBravery()` and `getInitiative()` read `this.m.CurrentProperties`.
  - Vanilla skills reading `CurrentProperties` in `onUpdate`/`onAfterUpdate`: `scripts/skills/effects/captain_effect.nut:82, 88-96`, `scripts/skills/effects/dodge_effect.nut:44-49`, `scripts/skills/effects/dazed_effect.nut:125`, `scripts/skills/effects/stunned_effect.nut:105`, `scripts/skills/effects/disarmed_effect.nut:112`, `scripts/skills/effects/shieldwall_effect.nut:114, 119`, `scripts/skills/effects/spearwall_effect.nut:34`.
  - Reforged trigger: `mod_reforged/scripts/skills/injury/rf_dislocated_jaw_injury.nut:74-78`.
- Refutation tried: Checked whether `resetPreview()` fixes it (only if/when the player cancels or executes the skill—while the skill is selected and previewed, or after hovering `getCostString()`, the corrupted `CurrentProperties` persists; and even on `resetPreview()`, `captain_effect`'s next update then reads the *inflated* Bravery `75 + 7 = 82 >= 80`, dropping the Captain bonus to `0` instead of `5`!). Checked whether `MV_doPreviewUpdate` saves `actor.m.CurrentProperties` before `this.update()` (it does not).
- Reproduce: In Reforged, place a bro with `injury.rf_dislocated_jaw` (~75 Resolve) adjacent to a Captain (~80 Resolve). Click a targeted non-attack skill (e.g. Taunt/Rotation/Footwork) and check the bro's `getBravery()` / Captain tooltip: bonus jumps from `+5` to `+12` (then drops to `0` upon cancelling).
- Cause: structure (`MV_doPreviewUpdate` relies on a second `update()` to undo the first rather than restoring the saved `CurrentProperties` before running the restore pass).

### A3-5 [minor] [confirmed] `executeEntityTravel` and `executeEntitySkill` wipe preview state even when the click does not execute the action
- Where: `mod_modular_vanilla/hooks/states/tactical_state.nut:42-54`
- Category: state
- Scenario: While a movement path (`ComputePath`) or targeted skill (`SkillSelected`) is previewed, the player drags the camera with the left mouse button, clicks an invalid target tile ("Invalid target!"), or clicks a tile with 0 reachable path tiles. Vanilla returns early while keeping `CurrentActionState`, `SelectedSkillID`, `TurnSequenceBar.m.ActiveEntityCostsPreview`, `actor.m.PreviewActionPoints`/`PreviewFatigue`/`PreviewSkillID`, and the visual preview/highlights active. Because MV calls `_activeEntity.resetPreview()` unconditionally *before* `__original`, MV clears `MV_IsPreviewing`, `MV_CostsPreview`, `MV_PreviewSkill`, and `MV_PreviewMovement`. Afterwards, `actor.isPreviewing()` returns `false` and `skill.getCostString()` stops showing MV preview costs (and Reforged/Hardened preview checks stop firing) even though the action is still selected and previewing in the UI.
- Evidence:
  - `mod_modular_vanilla/hooks/states/tactical_state.nut:42-54`: both `executeEntityTravel` and `executeEntitySkill` call `_activeEntity.resetPreview()` before `__original`.
  - Vanilla `scripts/states/tactical_state.nut:462-464, 1285-1304`: mouse-up after a left-drag calls `setActionStateByMouseEvent` -> `executeEntityTravel` / `executeEntitySkill`.
  - Vanilla `scripts/states/tactical_state.nut:1519-1551`: `executeEntityTravel` returns without travelling or resetting UI preview when `this.wasInCameraMovementMode()` (`:1521-1524`), when `movementCosts.Tiles == 0` (`:1532`), or when falling through to `computeEntityPath` (`:1549`) on an undiscovered tile / rooted actor (`:1452-1456`) or 0-tile path (`:1490-1497`).
  - Vanilla `scripts/states/tactical_state.nut:1553-1601`: `executeEntitySkill` returns without executing or cancelling the skill when `_targetTile == null || skill.isTargeted() && this.wasInCameraMovementMode()` (`:1559-1562`) or `!skill.isUsableOn(_targetTile)` (`:1595-1599`).
- Refutation tried: Verified `onMouseInput` (`vanilla tactical_state.nut:462-465`) does not filter out camera drags before `setActionStateByMouseEvent`, which is why vanilla checks `wasInCameraMovementMode()` inside `executeEntityTravel` and `executeEntitySkill`.
- Reproduce: Select a targeted attack skill (or click a tile to preview a movement path), then left-click an empty invalid tile (or drag the camera slightly with left mouse button). The skill/path stays selected and the AP/Fatigue preview bars stay active, but hovering skills in the bar no longer shows MV preview cost changes (and `activeEntity.isPreviewing()` is `false`).
- Cause: slip (copied MSU's pattern from `mod_msu/msu/hooks/states/tactical_state.nut:2-12` without checking whether the action actually executed).

### A3-6 [minor] [confirmed] `MV_JSHandle.asyncCall` passes the wrapper table as `this` to native `JSHandle.asyncCall.acall`
- Where: `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:12-31`
- Category: logic
- Scenario: During `setActiveEntityCostsPreview`, `this.m.JSHandle` is swapped to `this.m.MV_JSHandle` while `__original(_costsPreview)` runs (which executes MSU's `onAffordablePreview` on every skill and any other mod's Normal/Late hook on `setActiveEntityCostsPreview`). If any code during that window calls a `TurnSequenceBar` method that triggers `this.m.JSHandle.asyncCall(...)` for any function other than `"updateCostsPreview"` (e.g., `updateEntity`, `flashProgressbars`, `selectSkillById`), or calls `this.m.JSHandle.call(...)` via the `_get` delegate, Squirrel invokes the native C++ `JSHandle` method with `this.m.MV_JSHandle` (a Squirrel table) as `this` instead of `this.__JSHandle`, throwing a runtime error.
- Evidence:
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:14-22`: `vargv.insert(0, _funcName); vargv.insert(0, this); this.__JSHandle.asyncCall.acall(vargv);` passes `this` (`MV_JSHandle`) instead of `this.__JSHandle`.
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:24-31`: `_get` returns `this.__JSHandle[_key]` unbound, so calling e.g. `this.m.JSHandle.call(...)` also binds `this` to `MV_JSHandle`.
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:115-118`: `MV_JSHandle` is active during `__original(_costsPreview)`.
  - Confirmed observed in-game in `mod_reforged/hooks/experimental_modules/onAnySkillExecutedFully.nut:557-561` (comment noting `_args.insert(0, this); this.__JSHandle.asyncCall.acall(_args)` throws an error).
- Refutation tried: Checked whether vanilla or MSU `setActiveEntityCostsPreview` calls any `JSHandle` method other than `asyncCall("updateCostsPreview", ...)` (they don't, which is why it doesn't crash without another mod or `onAffordablePreview` skill calling `TurnSequenceBar`).
- Reproduce: In any skill's `onAffordablePreview` (or a Normal-bucket hook on `setActiveEntityCostsPreview`), call `::Tactical.TurnSequenceBar.flashProgressbars(true, false)` or `::Tactical.TurnSequenceBar.updateEntity(activeEntity.getID())`, then preview a skill with `ExpandedSkillTooltips` enabled.
- Cause: slip (copied verbatim from `mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:5-24`).

### A3-7 [minor] [confirmed] `MV_doPreviewUpdate` and `MV_runBetweenPreviewUpdates` are not re-entrant
- Where: `mod_modular_vanilla/hooks/skills/skill_container.nut:10-41`
- Category: state
- Scenario:
  1. A mod wraps preview-dependent logic in `actor.getSkills().MV_runBetweenPreviewUpdates(fn, env)` (as documented at `:26-33`), and inside `fn` calls `skill.getCostString()` (which calls `MV_runBetweenPreviewUpdates` at `skill.nut:699`) or another helper using `MV_runBetweenPreviewUpdates`. When the inner `MV_runBetweenPreviewUpdates` finishes, it calls `this.MV_doPreviewUpdate(false)` (`:39`), restoring the actor to non-preview state while the outer `fn` is still running and expecting preview state.
  2. If `MV_doPreviewUpdate` is invoked while `actor.m.MV_IsDoingPreviewUpdate` is already `true` (e.g., from inside `onUpdate`/`onAfterUpdate`), line 19 unconditionally resets `actor.m.MV_IsDoingPreviewUpdate = false` instead of saving/restoring the previous value, so the outer `this.update()` then executes `setHitpointsPct`, `setActionPoints`, `setFatigue`, `onSkillsUpdated`, and `updateOverlay` unguarded.
- Evidence:
  - `mod_modular_vanilla/hooks/skills/skill_container.nut:17-19`: sets `actor.m.MV_IsDoingPreviewUpdate = true` and unconditionally `false` without saving `wasDoingPreviewUpdate` (despite saving `wasPreviewing` on line 13).
  - `mod_modular_vanilla/hooks/skills/skill_container.nut:34-41`: `MV_runBetweenPreviewUpdates` unconditionally runs `MV_doPreviewUpdate(true)` before and `MV_doPreviewUpdate(false)` after `_function`, without tracking nesting depth or whether the container is already in a preview-updated state.
  - `mod_modular_vanilla/hooks/skills/skill.nut:699`: `getCostString` calls `MV_runBetweenPreviewUpdates`.
- Refutation tried: Checked whether MV tracks a preview-update stack/depth anywhere on `actor` or `skill_container` (it does not; only booleans `MV_IsDoingPreviewUpdate` and `MV_IsPreviewing`).
- Reproduce: Call `actor.getSkills().MV_runBetweenPreviewUpdates(function() { skillA.getCostString(); /* inspect skillB.getActionPointCost() */ }, this)` while `actor.isPreviewing()` is true; after `skillA.getCostString()`, `skillB.getActionPointCost()` returns the non-preview cost instead of the preview cost.
- Cause: slip (no re-entrancy tracking on `MV_IsDoingPreviewUpdate` or `MV_runBetweenPreviewUpdates`).

---

## Replaced functions

None in slice A3 (all hooks in the owned files and assigned sections of `actor.nut` and `skill.nut` are additions or `@(__original)` / `@(__native)` wrappers).

---

## Structural observations

1. **Previewing by mutating live actor state via `skill_container.update()` is inherently leaky**: `MV_doPreviewUpdate` (`mod_modular_vanilla/hooks/skills/skill_container.nut:10-22`) runs full `update()` passes on the real actor and blacklists individual side effects (`actor.nut:9-43`, `skill_container.nut:99-103`), which still misses `removeSelf()` (`m.IsGarbage`), `m.SkillsToAdd`, and vanilla skills reading `actor.getCurrentProperties()` during the restore update (A3-3, A3-4). Downstream mods have to add defensive workarounds around MV (e.g., `mod_reforged/hitchance_overlay.nut:427-440, 606-608`).
2. **Synchronous preview scoping cannot span asynchronous UI IPC**: `turn_sequence_bar.setActiveEntityCostsPreview` (`mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:150-156`) wraps `JSHandle.asyncCall("updateCostsPreview", ...)` in `MV_runBetweenPreviewUpdates`, even though JS queries `onQueryEntitySkills` asynchronously afterwards (A3-1).
3. **MV's affordability preview runs layered on top of MSU's rather than replacing it cleanly**: MV hooks the same functions (`turn_sequence_bar.nut:105-171`, `skill.nut:694-710`, `tactical_state.nut:42-54`) in `VeryLate <mod_msu`, so MSU's `onAffordablePreview` still runs inside `setActiveEntityCostsPreview`, MSU's `getCostString` sits *outside* MV's `getCostString` (keeping `this.m.IsApplyingPreview = true` while MV runs `this.update()`), and MV has to manually clear MSU's `m.IsPreviewing` (`turn_sequence_bar.nut:166`).

---

## Code quality

- `mod_modular_vanilla/hooks/entity/tactical/actor.nut:71-78` (called from `skill_container.nut:109, 117, 125`, `tactical_state.nut:44, 52`, `turn_sequence_bar.nut:168`): `resetPreview()` unconditionally calls `this.getSkills().update()` even when `MV_IsPreviewing` is already `false`, triggering redundant skill updates on every AI turn end/wait, combat end, and click even with `ExpandedSkillTooltips` disabled.
- `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:120-127`: setting `MV_PreviewSkill` does not clear `MV_PreviewMovement` and vice versa (unlike vanilla clearing `PreviewSkillID` at `turn_sequence_bar.nut:706`); a direct call switching preview types without a reset leaves both non-null.
- `mod_modular_vanilla/hooks/skills/skill.nut:2-16`: `hookTree("scripts/skills/skill", ...)` wraps `onRemoved` on every skill subclass without checking `q.contains("onRemoved")`, creating hundreds of redundant wrapper closures.
- `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:134-145`: clamps `actionPointsPreview < 0` and `fatiguePreview > fatigueMaxPreview` after `onCostsPreview`, but does not clamp `fatiguePreview < 0`.
- `mod_modular_vanilla/hooks/entity/tactical/actor.nut:1044` and `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:5`: comments say `onEntityEntersFirstSlotFully` instead of `onEntityEnteredFirstSlotFully`.
- `mod_modular_vanilla/hooks/skills/skill.nut:701-709`: commented-out dead code left inside `getCostString`.

---

## Bugs elsewhere

- `A3-V1` — MSU, `mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:12-24`: `MSU_JSHandle.asyncCall` passes `this` (the wrapper table) instead of `this.__JSHandle` to `acall` (and `_get` returns unbound native methods), crashing if any non-`updateCostsPreview` JS call runs during `setActiveEntityCostsPreview` (copied by MV in A3-6), confirmed.
- `A3-V2` — MSU, `mod_msu/msu/hooks/states/tactical_state.nut:2-12`: `executeEntityTravel` and `executeEntitySkill` unconditionally set `m.IsPreviewing = false` before `__original`, wiping MSU preview state on camera drags, invalid target clicks, and 0-tile paths while the preview remains active (copied by MV in A3-5), confirmed.
- `A3-V3` — Vanilla, `scripts/states/tactical_state.nut:1553-1594`: `executeEntitySkill` does not reset `TurnSequenceBar.m.ActiveEntityCostsPreview` or `actor.m.PreviewActionPoints`/`PreviewFatigue`, so after a skill that refunds AP (e.g., Berserk kill) or recovers fatigue (e.g., Recover), `skill.getCostString()` (`scripts/skills/skill.nut:521, 556-579`) colors skill costs against stale pre-refund preview values until another preview/cancel occurs, confirmed.
- `A3-V4` — Vanilla, `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut:620-625`: `findEntityById(_entityID)` checks `if (this._entityId == null)` (wrong casing and `this.` prefix), which throws an unknown-index error if called, confirmed.
- `A3-V5` — Vanilla, `scripts/skills/effects/horrified_effect.nut:33`: `onAdded` references `this.actor` instead of `this.getContainer().getActor()` when logging resistance via `IsResistantToAnyStatuses`, throwing an unknown-index error, confirmed.

---

## Leads

- `leads/hook_map.txt`, `leads/api_use.txt`, `leads/replaced.tsv`, `leads/vanilla_diff.md`, `leads/lint.json`: Checked all entries for slice A3 files; `lint.json` reported 0 errors/warnings on the 3 owned files, `replaced.tsv` and `vanilla_diff.md` had no entries for slice A3 (all hooks are additions/wrappers), and `hook_map.txt` / `api_use.txt` were used to trace every MSU/Reforged/Hardened interaction.

---

## Coverage

- **Read in full**:
  - `mod_modular_vanilla/hooks/skills/skill_container.nut`
  - `mod_modular_vanilla/hooks/states/tactical_state.nut`
  - `mod_modular_vanilla/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/actor.nut`
  - `mod_modular_vanilla/hooks/skills/skill.nut`
  - `mod_modular_vanilla/scripts/!mods_preload/mod_modular_vanilla.nut`
  - `mod_modular_vanilla/ReadMe.md`
  - `mod_msu/scripts/!mods_preload/msu.nut`
  - `mod_msu/msu/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut`
  - `mod_msu/msu/hooks/states/tactical_state.nut`
  - `mod_msu/msu/hooks/skills/skill_container.nut`
  - `mod_msu/msu/hooks/skills/skill.nut`
  - `mod_msu/msu/hooks/entity/tactical/actor.nut`
  - Vanilla `scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut`
  - Vanilla `ui/screens/tactical/modules/tactical_screen_turnsequencebar/turnsequencebar_module.js`
  - Vanilla `scripts/skills/skill_container.nut`
  - Vanilla skills checked for `onUpdate`/`onAfterUpdate` side effects: `smoke_effect.nut`, `disarmed_effect.nut`, `shieldwall_effect.nut`, `spearwall_effect.nut`, `unhold_potion_effect.nut`, `drums_of_war_effect.nut`, `voice_of_davkul_effect.nut`, `stunned_effect.nut`, `horrified_effect.nut`, `sleeping_effect.nut`, `stealth_effect.nut`, `berserker_rage_effect.nut`, `overwhelmed_effect.nut`, `dazed_effect.nut`, `chilled_effect.nut`, `hex_master_effect.nut`, `hex_slave_effect.nut`, `insect_swarm_effect.nut`, `shellshocked_effect.nut`, `oath_of_fortification_warning.nut`, `generic_item.nut`, `lone_wolf_effect.nut`
  - Reforged/Hardened preview consumers: `mod_reforged/hooks/skills/skill_container.nut`, `mod_reforged/hooks/skills/actives/recover_skill.nut`, `mod_reforged/scripts/skills/perks/perk_rf_combo.nut`, `perk_rf_vigorous_assault.nut`, `perk_rf_vanquisher.nut`, `rf_dislocated_jaw_injury.nut`, `rf_formidable_approach_manager.nut`, `mod_hardened/hooks_last/turn_sequence_bar.nut`, `mod_hardened/hooks/skills/perks/perk_rf_rattle.nut`, `perk_rf_the_rush_of_battle.nut`, `perk_rf_leverage.nut`
- **Read targeted sections / grepped**:
  - Vanilla `scripts/states/tactical_state.nut` (lines 170-350, 1270-1325, 1390-1630, 2515-2618, plus greps)
  - Vanilla `scripts/entity/tactical/actor.nut` (lines 105-305, 790-900, 1220-1370, 1915-1940, 2270-2345, 2525-2560, plus greps)
  - Vanilla `scripts/skills/skill.nut` (lines 480-600, 764-774)
  - Vanilla `scripts/skills/{effects,perks,actives,traits,injury,injury_permanent,special,racial,terrain,items,backgrounds}` (grepped for `onUpdate`/`onAfterUpdate` and side-effecting calls; read `battle_standard_effect.nut`, `captain_effect.nut`, `dodge_effect.nut`, `injury.nut`, `sickness_injury.nut`, `addict_trait.nut`, `unleash_wardog.nut`, `release_falcon_skill.nut`, `hand_to_hand.nut`)
  - Vanilla `scripts/entity/tactical/enemies/sand_golem.nut` (lines 120-220) and `tactical_entity_manager.nut` (lines 117-200)
  - `mod_reforged/hitchance_overlay.nut` (lines 420-455, 560-710), `mod_reforged/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut` (lines 1-45), `mod_reforged/hooks/experimental_modules/onAnySkillExecutedFully.nut` (lines 530-585)
  - `mod_hardened/api/hooks/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar.nut` (lines 1-45), `mod_hardened/hooks/states/tactical_state.nut` (lines 60-100)
  - `mod_modern_hooks/modern_hooks/private_globals.nut` (lines 370-420)
  - `mod_msu/ui/` (grepped for preview/ExpandedSkillTooltips — 0 matches)
- **Not covered**: `__MV_CurrentAttackInfos` and `__MV_CurrentHitInfos` in `tactical_state.nut`, and the parts of `actor.nut` and `skill.nut` outside slice A3's scope (owned by other slices).
