## Findings

### A5-1 [major] [confirmed] `character_screen.helper_isActionAllowed` blocks changing armor, helmets, and wardogs in Battle Preparation
- Where: `mod_modular_vanilla/hooks/ui/screens/character/character_screen.nut:4`
- Category: logic
- Scenario: Start any main-menu tactical scenario with an unlocked stash (e.g. `scenario_advanced_combat`), which opens the character screen in `BattlePreparation` mode so the player can equip brothers before combat. Attempting to equip, unequip, or swap any body armor, helmet, or wardog (`isChangeableInBattle() == false`) fails with `ItemIsNotChangableInBattle`, because `::MSU.Utils.hasState("tactical_state")` is already `true` during Battle Preparation even though `InventoryMode` is `BattlePreparation`, not `Ground`.
- Evidence: `mod_modular_vanilla/hooks/ui/screens/character/character_screen.nut:4-27`; `vanilla_battle_brothers/scripts/ui/screens/character/character_screen.nut:2158` (checks `this.m.InventoryMode == this.Const.CharacterScreen.InventoryMode.Ground`); `vanilla_battle_brothers/scripts/states/tactical_state.nut:733-736` (sets `BattlePreparation` mode inside `tactical_state`); `vanilla_battle_brothers/scripts/scenarios/tactical/scenario_advanced_combat.nut:203` (`this.Stash.setLocked(false)`); `mod_msu/msu/hooks/states/state.nut:2-6` (registers `::MSU.Utils.States["tactical_state"]` during `tactical_state.onInit`); `vanilla_battle_brothers/scripts/items/item.nut:161-164`.
- Refutation tried: Checked whether `MSU.Utils.States["tactical_state"]` is registered only after Battle Preparation — it is registered in `state.onInit` before scenario setup opens Battle Preparation. Checked `_putIntoBags = false` at `:30` — safe because `item_container.addToBag` (`scripts/items/item_container.nut:339`) still enforces `isAllowedInBag()`.
- Reproduce: Launch a main-menu scenario with Battle Preparation (e.g. Advanced Combat) and try to change any brother's armor or helmet before starting the battle.
- Cause: slip (checked `::MSU.Utils.hasState("tactical_state")` instead of `this.isInGroundMode()` / `this.m.InventoryMode == ::Const.CharacterScreen.InventoryMode.Ground`).

### A5-2 [major] [confirmed] `location.onEnter` hook fires `MV_onLocationEntered` before `settlement.onEnter` updates the settlement and skips settlements with `OnEnter`/`OnEnterCallback`
- Where: `mod_modular_vanilla/hooks/entity/world/location.nut:2-14`
- Category: hook
- Scenario: A starting scenario implements `MV_onLocationEntered(_location)` to inspect or modify a settlement's situations, hiring roster, or shops on entry. Because MV hooks `location.onEnter` with `hook` instead of `hookTree`, `settlement.onEnter()` runs `this.location.onEnter()` first — firing `MV_onLocationEntered` before `updateSituations()`, `updateRoster()`, and `updateShop()` — so the origin sees stale data and its edits can be overwritten immediately. Additionally, if a settlement has an unvisited `m.OnEnter` event or an `m.OnEnterCallback`, `location.onEnter()` returns `false`, so MV's `if (ret)` suppresses `MV_onLocationEntered` even though `settlement.onEnter()` ignores that return value and enters the settlement anyway (returning `true`).
- Evidence: `mod_modular_vanilla/hooks/entity/world/location.nut:2-14`; `vanilla_battle_brothers/scripts/entity/world/settlement.nut:1853-1862`; `vanilla_battle_brothers/scripts/entity/world/location.nut:319-337`; `vanilla_battle_brothers/scripts/states/world_state.nut:1221`; `vanilla_battle_brothers/scripts/ui/screens/world/modules/world_town_screen/town_travel_dialog_module.nut:85`.
- Refutation tried: Checked all overrides of `onEnter` in `scripts/entity/world/` (`settlement.nut:1853`, `kraken_cult_location.nut:21`). Checked `brief.md:60` / `mod_modern_hooks/modern_hooks/private_globals.nut:423`: `hookTree("scripts/entity/world/location")` would wrap `settlement.onEnter()` without re-running on `this.location.onEnter()`.
- Reproduce: Hook `MV_onLocationEntered` on any origin, enter a settlement whose roster/shop is due to refresh (or that has an `OnEnterCallback`), and observe stale roster/shop (or the callback not firing at all).
- Cause: slip (used `hook` instead of `hookTree`).

### A5-3 [major] [confirmed] `World.spawnEntity`/`World.spawnLocation` fires `MV_onWorldEntitySpawned` on dead or removed entities
- Where: `mod_modular_vanilla/hooks/native/World.nut:1-4`, `:12-15`, `:24`, `:35`
- Category: lifetime
- Scenario: During `startNewCampaign()`, `settlement.buildAttachedLocation` spawns an attached location via `World.spawnLocation`, which queues `worldEntitySpawnedCallback` 1 ms later in real time with a strong reference to the entity. If `entity.onBuild()` returns `false` (e.g. `harbor_location` failing to find a valid water/adjacent tile), vanilla immediately calls `entity.die()`. Likewise, `FactionManager.runSimulation()` can call `u.die()` on newly spawned empty parties before `startNewCampaign()` finishes. One millisecond later, `worldEntitySpawnedCallback` runs with no `null`/`isNull()`/`isAlive()` guard and passes the dead/removed entity to `::World.Assets.getOrigin().MV_onWorldEntitySpawned(_entity)`. A mod listening to `MV_onWorldEntitySpawned` (such as Reforged's `rf_old_swordmaster_scenario`, which matches `::isKindOf(_entity, "location")` — true for `harbor_location` — and calls `_entity.getTile().X`) receives a destroyed entity.
- Evidence: `mod_modular_vanilla/hooks/native/World.nut:1-4`, `:12-15`, `:24`, `:35`; `vanilla_battle_brothers/scripts/entity/world/settlement.nut:1105-1122`; `vanilla_battle_brothers/scripts/entity/world/attached_location/harbor_location.nut:75`, `:85`; `vanilla_battle_brothers/scripts/factions/faction.nut:666-668`; `vanilla_battle_brothers/scripts/entity/world/world_entity.nut:701-704`; `mod_reforged/scripts/scenarios/world/rf_old_swordmaster_scenario.nut:201-221`.
- Refutation tried: Checked whether `startNewCampaign()` calls `Time.clearEvents()` (it does not; only `onBeforeDeserialize` at `world_state.nut:3750` and `onFinish` at `world_state.nut:600` do). Checked whether `World.nut` wraps `_entity` in `WeakTableRef` or checks `isAlive()` — it does neither.
- Reproduce: Start a new campaign on a map seed where a coastal settlement fails `harbor_location.onBuild()` (or spawn any location/party via `World.spawnLocation`/`World.spawnEntity` and immediately call `.die()`); log `_entity.isAlive()` inside `MV_onWorldEntitySpawned`.
- Cause: structure (deferring spawn notification by 1 ms via `Time.scheduleEvent` opens a window in which entities can die before the callback runs, without a `WeakTableRef` and `isNull()`/`isAlive()` check).

### A5-4 [major] [confirmed] `::Const.MV_getHireableCharacterBackgrounds()` consumes seeded RNG on first call, breaking campaign seed determinism
- Where: `mod_modular_vanilla/hooks/config/character_backgrounds.nut:14-31`
- Category: state
- Scenario: Start a new campaign with an origin that calls `::Const.MV_getHireableCharacterBackgrounds()` inside `onSpawnAssets()` (documented as a safe example in `ReadMe.md:26`, and done by Reforged's `rf_random_solo` and `rf_random_trio`). `world_state.startNewCampaign()` seeds the PRNG with `CampaignSettings.Seed` right before `setCampaignSettings()` -> `Origin.onSpawnAssets()`. On the first campaign of a game session, `__MV_hasGeneratedHireableCharacterBackgrounds` is `false`, so `__MV_generateHireableCharacterBackgroundsList()` instantiates every script under `scripts/entity/world` — invoking `Math.rand` hundreds of times in settlement/location `create()` functions (e.g. `small_farming_village`, `bandit_camp_location`) without saving/restoring the seed. Starting a second campaign with the same seed in the same session skips generation because the list is now cached, yielding a different starting character and different initial faction simulation for the exact same seed.
- Evidence: `mod_modular_vanilla/hooks/config/character_backgrounds.nut:14-31`; `mod_modular_vanilla/ReadMe.md:25-26`; `vanilla_battle_brothers/scripts/states/world_state.nut:1103-1117`; `vanilla_battle_brothers/scripts/states/world/asset_manager.nut:362-403`; `vanilla_battle_brothers/scripts/entity/world/settlements/small_farming_village.nut:6`; `vanilla_battle_brothers/scripts/entity/world/locations/bandit_camp_location.nut:18`; `mod_reforged/scripts/scenarios/world/rf_random_solo.nut:27`.
- Refutation tried: Checked whether `world_state.startNewCampaign()` re-seeds the RNG after `onSpawnAssets()` (it does not; line 1117 re-seeds with real time only after `runSimulation()`). Checked whether `character_backgrounds.nut` preserves/restores the RNG state (it does not).
- Reproduce: With Reforged, launch the game, start a "Random Solo" campaign with a fixed seed, note the starting bro; return to main menu and start a second "Random Solo" campaign with the same seed — the starting bro differs.
- Cause: structure (lazy on-demand list generation instantiates world scripts with side effects inside seeded campaign initialization without preserving RNG state).

### A5-5 [major] [confirmed] `item.onEquip` tree hook crashes on direct `item` subclasses and mishandles `baseItem` intermediate parents
- Where: `mod_modular_vanilla/hooks/items/item.nut:96-125`, `:149-152`
- Category: logic
- Scenario: Two bugs in the `BaseItemScript` `onEquip` handler (which is declared on `scripts/items/item` and applied via `hookTree("scripts/items/item")`):
  1. If any item inheriting directly from `scripts/items/item` (`SuperName == "item"`) sets `BaseItemScript` (with default `IsUsingBaseItemSkills = true`), `getParents(this)` (`:96-105`) terminates immediately and returns `[]`, so `local topParent = myParents.pop();` (`:125`) throws on `onEquip()`.
  2. When `baseItem` has an intermediate parent `p` not in `myParents` (`:118-123`), `this[p] <- baseItem[p]; this[p].onEquip = this[p].onEquip.bindenv(this);` uses assignment (`=`) directly on `baseItem[p]` without cloning it or restoring `onEquip` afterwards (`:149-152` only deletes `this[p]`). If `p` does not define its own `onEquip` slot, `this[p].onEquip = ...` throws `the index 'onEquip' does not exist`; and if `p` does define `onEquip` and parent subtables are shared across instances, `baseItem[p].onEquip` remains permanently bound to `this`.
- Evidence: `mod_modular_vanilla/hooks/items/item.nut:3-4`, `:56`, `:91-125`, `:149-152`; `mod_modular_vanilla/ReadMe.md:200-216`.
- Refutation tried: Verified vanilla named weapons/armors/helmets/shields inherit via `named_* -> weapon/armor/helmet/shield -> item` (2 parents, so they do not hit `:125`). However, `BaseItemScript` is defined on `item` and documented on `<item>`, and `:109-123` explicitly targets `baseItem` classes with intermediate parents.
- Reproduce: (1) Create a subclass of `scripts/items/item` with `m.BaseItemScript` set and equip it -> crashes at `item.nut:125`. (2) Create a `base_parent -> weapon` (without overriding `onEquip`) -> `base_child`, set `BaseItemScript` to `base_child` on a `named_weapon`, and equip it -> fails at `item.nut:122`.
- Cause: slip (assumed `myParents` is non-empty and assumed `baseItem[p]` always has an own mutable `onEquip` slot).

### A5-6 [minor] [confirmed] `item.clearSkills` replacement is shadowed by MSU and never runs
- Where: `mod_modular_vanilla/hooks/items/item.nut:36-52`
- Category: order
- Scenario: MV replaces `scripts/items/item::clearSkills` with `@()` in `VeryEarly`. MSU (a required dependency of MV) replaces `scripts/items/item::clearSkills` with `@()` in `Normal` (`mod_msu/msu/hooks/items/item.nut:79-97`), completely overwriting MV's version so MV's function is dead code. (MSU already implements the same vanilla fix, and calls `collectGarbage()` rather than `update()`, which also works when `!actor.isAlive()`, whereas `skill_container.update()` returns early at `scripts/skills/skill_container.nut:414`.)
- Evidence: `mod_modular_vanilla/scripts/!mods_preload/mod_modular_vanilla.nut:24`, `:29-47`; `mod_modular_vanilla/hooks/items/item.nut:36-52`; `mod_msu/scripts/!mods_preload/msu.nut:5-7`; `mod_msu/msu/hooks/items/item.nut:72-97`.
- Refutation tried: Checked whether MV re-hooks `clearSkills` in `VeryLate` (`item.nut:55-155` does not).
- Reproduce: Inspect `::new("scripts/items/weapons/noble_sword").clearSkills.getinfos().src` at runtime — it points to `msu/hooks/items/item.nut`, never MV.
- Cause: slip (duplicate fix already present in required dependency MSU in a later bucket).

### A5-7 [minor] [confirmed] `::ModularVanilla.QueueBucket.Late` is declared but never executed
- Where: `scripts/!mods_preload/mod_modular_vanilla.nut:9`, `:49-89`
- Category: order
- Scenario: `::ModularVanilla.QueueBucket` declares `Late = []` alongside `Early`, `Normal`, `VeryLate`, `AfterHooks`, and `FirstWorldInit`, but no `::ModularVanilla.MH.queue(..., ::Hooks.QueueBucket.Late)` block exists. Any function pushed to `::ModularVanilla.QueueBucket.Late` silently never runs and is discarded when `delete ::ModularVanilla.QueueBucket` runs in `FirstWorldInit`.
- Evidence: `mod_modular_vanilla/scripts/!mods_preload/mod_modular_vanilla.nut:6-13`, `:49-89`.
- Refutation tried: Grepped MV, Reforged, and Hardened for `ModularVanilla.QueueBucket` — nothing currently pushes to `.Late`, so no existing MV hook is broken today.
- Reproduce: Push a callback to `::ModularVanilla.QueueBucket.Late` during `VeryEarly` and launch the game; the callback never executes.
- Cause: slip.

### A5-8 [minor] [confirmed] VanillaFix for named items calling `weapon`/`shield.onEquip` omits `named_exesword` and `named_buckler_shield`
- Where: `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:2-11`, `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut:2-20`
- Category: logic
- Scenario: MV fixes the vanilla bug where `named_estoc` and `named_poleaxe` call `this.weapon.onEquip()` instead of `this.named_weapon.onEquip()` (leaving `m.Name == ""` when equipped directly on an enemy champion without passing through the stash). In vanilla 1.5.2, the exact same bug also exists in `named_exesword` (added in the same patch) and `named_buckler_shield`, neither of which MV hooks. Without another mod setting `BaseItemScript` on them, champions spawning with `named_exesword` or `named_buckler_shield` still have unnamed items.
- Evidence: `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:2-11`; `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut:2-20`; `vanilla_battle_brothers/scripts/items/weapons/named/named_exesword.nut:42` (`this.weapon.onEquip()`); `vanilla_battle_brothers/scripts/items/shields/named/named_buckler_shield.nut:34` (`this.shield.onEquip()`).
- Refutation tried: Grepped all `scripts/items/**/named/**` in vanilla for `this.(weapon|shield|armor|helmet).onEquip()` — only `named_estoc`, `named_poleaxe`, `named_exesword`, and `named_buckler_shield` (aside from the 4 `named_*` base classes) have this bug.
- Reproduce: With only vanilla + MSU + MV, spawn a champion or actor and equip `::new("scripts/items/weapons/named/named_exesword")` or `named_buckler_shield`; its `getName()` remains `""`.
- Cause: slip.

### A5-9 [minor] [confirmed] `player.setStartValuesEx` drops vanilla's `getContainer() != null` check before `addTitle()`, and `MV_addTraits` returns rejected traits
- Where: `mod_modular_vanilla/hooks/entity/tactical/player.nut:58-60`, `:93-96`
- Category: copy
- Scenario: Vanilla guards `traits[i].addTitle()` with `if (traits[i].getContainer() != null)` because `character_trait.addTitle()` immediately calls `this.getContainer().getActor()`. MV pushes `trait` to `addedTraits` before `this.getSkills().add(trait)` and calls `t.addTitle()` unconditionally in `setStartValuesEx`. If `MV_addTraits` is called while `IsUpdating == true` and a non-stacking trait is already pending in `SkillsToAdd` (which `getSkillsByFunction` does not check, so `skill_container.add` returns early without setting `Container`), or if a mod rejects/removes the trait in `add`/`onAdded`, `t.getContainer()` is `null` and `t.addTitle()` throws.
- Evidence: `mod_modular_vanilla/hooks/entity/tactical/player.nut:37`, `:58-63`, `:93-96`; `vanilla_battle_brothers/scripts/entity/tactical/player.nut:1995-2003`; `vanilla_battle_brothers/scripts/skills/traits/character_trait.nut:17-25`; `vanilla_battle_brothers/scripts/skills/skill_container.nut:50-59`; `mod_msu/msu/hooks/skills/skill_container.nut:564-574`.
- Refutation tried: Checked whether `getSkillsByFunction` inspects `SkillsToAdd` — it only iterates `this.m.Skills`.
- Reproduce: Call `bro.MV_addTraits(1)` when a trait from `Const.CharacterTraits` is already in `SkillsToAdd` (with `IsUpdating = true`), or hook `skill_container.add` to skip adding a trait during `setStartValuesEx`; `t.addTitle()` crashes on `this.getContainer().getActor()`.
- Cause: slip.

### A5-10 [minor] [confirmed] `goblin_wolfrider.onFactionChanged` does not flip the wolf's injury sprite `injury_body`
- Where: `mod_modular_vanilla/hooks/entity/tactical/enemies/goblin_wolfrider.nut:22-24`
- Category: ui
- Scenario: Vanilla `goblin_wolfrider.onInit()` replaces `"injury_body"` with the wolf's injury brush `"bust_wolf_01_injured"` at the wolf's `(0, -20)` offset, alongside `"wolf"`, `"wolf_head"`, and `"wolf_armor"`. MV's `onFactionChanged` flips `"wolf"`, `"wolf_head"`, and `"wolf_armor"`, but omits `"injury_body"` (compare `warwolf.onFactionChanged`, which flips all four wolf sprites). When an allied goblin wolfrider is injured, its wolf injury overlay faces backwards.
- Evidence: `mod_modular_vanilla/hooks/entity/tactical/enemies/goblin_wolfrider.nut:6-25`; `vanilla_battle_brothers/scripts/entity/tactical/enemies/goblin_wolfrider.nut:97-115`; `vanilla_battle_brothers/scripts/entity/tactical/goblin.nut:180-183`; `vanilla_battle_brothers/scripts/entity/tactical/actor.nut:2151-2174`; `vanilla_battle_brothers/scripts/entity/tactical/warwolf.nut:181-188`.
- Refutation tried: Checked `goblin.onFactionChanged` and `actor.onFactionChanged` — neither flips `"injury_body"`.
- Reproduce: Spawn a `goblin_wolfrider` in `Const.Faction.Player`, damage it until `injury_body` becomes visible, and observe the wolf injury sprite facing left while the wolf faces right.
- Cause: slip.

### A5-11 [minor] [confirmed] `setValuesBeforeRandomize` clears `ItemType.Named` during subclass hooks and rebuilds `Categories` when `_baseItem == null`
- Where: `mod_modular_vanilla/hooks/items/item.nut:72-88`, `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:39-46`
- Category: logic
- Scenario: (1) `item.nut:72-88` restores `::Const.Items.ItemType.Named` in a `hookTree` wrapper only after `__original(_baseItem)` returns, rather than inside `item.setValuesBeforeRandomize` (`item.nut:13-22`) right after copying fields. Thus inside `named_weapon.setValuesBeforeRandomize` and any mod's hook on `setValuesBeforeRandomize`, `this.isItemType(::Const.Items.ItemType.Named)` temporarily returns `false` once `ItemType` is copied from `_baseItem`. (2) `named_weapon.nut:39-46` calls `this.buildCategoriesFromWeaponType()` unconditionally even when `_baseItem == null`, overwriting `m.Categories` on named weapons that do not use `BaseItemScript` (affecting any modded named weapon with a custom `Categories` string).
- Evidence: `mod_modular_vanilla/hooks/items/item.nut:13-22`, `:72-88`; `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:29`, `:39-46`; `mod_modern_hooks/modern_hooks/private_globals.nut:423-437`.
- Refutation tried: Verified vanilla named weapons' `Categories` match MSU's `WeaponTypeName` (`mod_msu/msu/hooks/config/items.nut:60-98`), so vanilla named weapons are unaffected; only modded named weapons with custom `Categories` or hooks checking `isItemType(Named)` inside `setValuesBeforeRandomize` see the wrong state.
- Reproduce: Hook `setValuesBeforeRandomize` on a `named_weapon` with `BaseItemScript` set and check `this.isItemType(::Const.Items.ItemType.Named)` after `__original(_baseItem)` — it is `false`. Or create a `named_weapon` with `BaseItemScript = null` and custom `m.Categories = "Custom, One-Handed"` — `Categories` is overwritten to `"One-Handed"`.
- Cause: slip.

### A5-12 [minor] [confirmed] `ReadMe.md` mismatches for slice A5 APIs
- Where: `ReadMe.md:18`, `:23`, `:222`, `:229`
- Category: text
- Scenario: Four documentation inaccuracies in `ReadMe.md`: (1) line 18 writes `:Const.MV_HireableCharacterBackgrounds` (missing leading `:`); (2) line 23 says manual entries should be pushed before `AfterHooks`, contradicting `character_backgrounds.nut:4` (`FirstWorldInit`) and the actual lazy first-call generation; (3) line 222 omits `named_helmet` when listing classes with default `getBaseItemFields()` implementations; (4) line 229 claims `player_party.updateStrength` modularization adds strength-calculation events to `skill_container`, which has none.
- Evidence: `mod_modular_vanilla/ReadMe.md:18`, `:23`, `:222`, `:229`; `mod_modular_vanilla/hooks/config/character_backgrounds.nut:4`, `:14-23`; `mod_modular_vanilla/hooks/items/helmets/named/named_helmet.nut:3`; `leads/hook_map.txt:54-58`.
- Refutation tried: Checked `hooks/skills/skill_container.nut` via `leads/hook_map.txt` and grepped MV for `MV_StrengthMult` / `updateStrength` — no strength events exist in `skill_container`.
- Reproduce: Read `ReadMe.md` at the cited lines against the corresponding hook files.
- Cause: slip.

---

## Replaced functions

| Function | MV location | Status | Wrapper? |
|---|---|---|---|
| `scripts/entity/tactical/player :: setStartValuesEx` | `mod_modular_vanilla/hooks/entity/tactical/player.nut:70` | Changed on purpose (extracts `MV_getMaxStartingTraits` / `MV_addTraits` with full-list filtering); also A5-9 | Needs replacing: `_addTraits` gates both trait addition and talent/attribute filling, and traits must run before `setAppearance`/`buildDescription(true)`/`Skills.update()`/`Hitpoints` |
| `scripts/entity/tactical/player :: setMoraleState` | `mod_modular_vanilla/hooks/entity/tactical/player.nut:113` | Checked by another slice (removes hardcoded vanilla checks) | Needs replacing: removes hardcoded early returns in vanilla before calling `this.actor.setMoraleState(_m)` |
| `scripts/entity/tactical/tactical_entity_manager :: update` | `mod_modular_vanilla/hooks/entity/tactical/tactical_entity_manager.nut:5` | Changed on purpose (`getRealTimeF()` and `!isPaused()` for idle sounds) | Could be a wrapper: raise `this.m.LastIdleSound` above `getVirtualTimeF()` across `__original()`, restore it, then run the real-time idle-sound check (tradeoff: builds `instances` twice per frame) |
| `scripts/entity/world/player_party :: updateStrength` | `mod_modular_vanilla/hooks/entity/world/player_party.nut:7` | Changed on purpose (sorts by `MV_getStrength()`, uses `MV_getEmptyBroStrength()` and `MV_getPlayerPartyStrengthMult()`) | Needs replacing: vanilla hardcodes level-based sorting, empty-slot strength `10.0`, and per-bro strength formula |
| `scripts/items/item :: clearSkills` | `mod_modular_vanilla/hooks/items/item.nut:36` | A5-4 / A5-6 (shadowed by MSU's replacement) | Unnecessary (remove): MSU already replaces `clearSkills` in `Normal` with the same fix (`mod_msu/msu/hooks/items/item.nut:79`) |
| `scripts/items/weapons/named/named_estoc :: onEquip` | `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5` | Changed on purpose (VanillaFix: calls `named_weapon.onEquip`) | Could be a wrapper: call `__original()`, then temporarily no-op `this.weapon.onEquip`, call `this.named_weapon.onEquip()`, and restore `this.weapon.onEquip` |
| `scripts/items/weapons/named/named_poleaxe :: onEquip` | `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut:5` | Changed on purpose (VanillaFix: calls `named_weapon.onEquip`) | Could be a wrapper: call `__original()`, then temporarily no-op `this.weapon.onEquip`, call `this.named_weapon.onEquip()`, and restore `this.weapon.onEquip` |

---

## Structural observations

1. **Fragile temporary-swap mechanics in `item.nut`:** `item.create` (`mod_modular_vanilla/hooks/items/item.nut:62-68`) and `item.onEquip` (`:91-153`) mutate `this.randomizeValues`, `this[topParent].onEquip`, `this[p].onEquip`, and `this.m.BaseItemScript` around calls without restoring on exception, and `item.create` unconditionally calls `this.randomizeValues()` on every `item` subclass even if a named item intentionally omits randomization.
2. **Deferred native world hooks lack lifetime guards:** Scheduling `MV_onWorldEntitySpawned` 1 ms in real time (`mod_modular_vanilla/hooks/native/World.nut:1-15`) to wait for post-spawn setup creates a gap where entities die before the callback runs, yet raw entity references are passed without `WeakTableRef` or `isAlive()` checks.
3. **Full-directory instantiation for lazy metadata:** `MV_getHireableCharacterBackgrounds()` (`mod_modular_vanilla/hooks/config/character_backgrounds.nut:25-54`) instantiates every script under `scripts/entity/world` on first call, coupling unrelated location/manager `create()` side effects (including PRNG rolls) to whatever context happens to call it first (such as seeded `onSpawnAssets`).
4. **Full replacements for small VanillaFixes:** Replacing `named_estoc.onEquip`, `named_poleaxe.onEquip`, and `tactical_entity_manager.update` (`mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut:5`, `named_poleaxe.nut:5`, `tactical_entity_manager.nut:5`) duplicates vanilla code and drops earlier mods' hooks where wrappers would preserve them.

---

## Code quality

- `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut:9,16`: `"StaminaModifier"` is duplicated in `getBaseItemFields()`.
- `mod_modular_vanilla/hooks/tools/weak_table_ref.nut`: empty 0-byte file still enumerated and included at preload.
- `ui/mods/mod_modular_vanilla/css_hooks/ui/control/paperdoll_item.css`: empty 0-byte CSS file still registered via `::Hooks.registerCSS`.
- `mod_modular_vanilla/hooks_helper.nut:1-3` and `scripts/!mods_preload/mod_modular_vanilla.nut:31,88`: empty `::ModularVanilla.HooksHelper` table is created and deleted without ever being used.
- `mod_modular_vanilla/config/mod_modular_vanilla_config.nut:1`: empty `::ModularVanilla.Const` table is never used.
- `mod_modular_vanilla/hooks/config/character_backgrounds.nut:28`: enumerates all of `"scripts/entity/world"` (instantiating ~70 enemy/legendary locations, managers, and parties only to discard them) instead of `"scripts/entity/world/settlements"` and `"scripts/entity/world/attached_location"`.
- `mod_modular_vanilla/hooks/factions/actions/build_goblin_camp_action.nut:4`: comment says vanilla skips two arguments, whereas it skips three (`_minDistToEnemyLocations`, `_minDistToAlliedLocations`, `_nearTile`).
- `mod_modular_vanilla/mod_conflicts.nut:17`: checks `path.find("data/" + filename) != null` instead of `== 0`, despite the comment on `:16` saying it avoids matching inside subfolders.

---

## Bugs elsewhere

- `A5-V1` Hardened (`mod_hardened/hooks/items/shields/named/named_shield.nut:11`): overwrites `this.onEquip = ::new(this.m.BaseItemScript).onEquip` directly on named shield instances inside `randomizeValues()`, bypassing `named_shield.onEquip()` (so named shields equipped directly on champions do not generate a name) and duplicating MV's `BaseItemScript` `onEquip` handling. Confirmed.
- `A5-V2` Vanilla (`scripts/items/weapons/named/named_exesword.nut:42`, `scripts/items/shields/named/named_buckler_shield.nut:34`): `onEquip()` calls `this.weapon.onEquip()` / `this.shield.onEquip()` instead of `this.named_weapon.onEquip()` / `this.named_shield.onEquip()`, leaving `m.Name == ""` when equipped directly on an actor without going through the stash. Confirmed.
- `A5-V3` Vanilla (`scripts/items/shields/named/named_shield.nut:56,111`): defines `function onEquip()` twice with identical bodies. Confirmed.
- `A5-V4` Vanilla (`scripts/items/weapons/named/named_handgonne.nut:117,133`, `named_crossbow.nut:74,90`, `oriental/handgonne.nut:85,101`, `heavy_crossbow.nut:67,83`): each defines `function onCombatFinished()` twice, so the second definition overwrites the first (skipping `setLoaded(true)` and its armament icon update on handgonnes). Confirmed.

---

## Leads

- `hook_map.txt` (`item.clearSkills` shadowed by MSU): **Valid (A5-6)** — MV hooks `scripts/items/item::clearSkills` in `VeryEarly` (`scripts/!mods_preload/mod_modular_vanilla.nut:29`), while required dependency MSU replaces it with `@()` in `Normal` (`mod_msu/scripts/!mods_preload/msu.nut:5`, `mod_msu/msu/hooks/items/item.nut:79`), so MV's replacement never runs (and MSU already ships the same fix using `collectGarbage()`).

---

## Coverage

- **Read in full (all 26 owned files + ReadMe):**
  - `mod_modular_vanilla/config/mod_modular_vanilla_config.nut`
  - `mod_modular_vanilla/hooks/config/character_backgrounds.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/enemies/direwolf_high.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/enemies/goblin_wolfrider.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/enemies/hyena_high.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/player.nut`
  - `mod_modular_vanilla/hooks/entity/tactical/tactical_entity_manager.nut`
  - `mod_modular_vanilla/hooks/entity/world/location.nut`
  - `mod_modular_vanilla/hooks/entity/world/player_party.nut`
  - `mod_modular_vanilla/hooks/entity/world/settlements/buildings/tavern_building.nut`
  - `mod_modular_vanilla/hooks/factions/actions/build_goblin_camp_action.nut`
  - `mod_modular_vanilla/hooks/items/armor/named/named_armor.nut`
  - `mod_modular_vanilla/hooks/items/helmets/named/named_helmet.nut`
  - `mod_modular_vanilla/hooks/items/item.nut`
  - `mod_modular_vanilla/hooks/items/shields/named/named_shield.nut`
  - `mod_modular_vanilla/hooks/items/weapons/named/named_estoc.nut`
  - `mod_modular_vanilla/hooks/items/weapons/named/named_poleaxe.nut`
  - `mod_modular_vanilla/hooks/items/weapons/named/named_weapon.nut`
  - `mod_modular_vanilla/hooks/native/World.nut`
  - `mod_modular_vanilla/hooks/scenarios/world/starting_scenario.nut`
  - `mod_modular_vanilla/hooks/tools/weak_table_ref.nut`
  - `mod_modular_vanilla/hooks/ui/screens/character/character_screen.nut`
  - `mod_modular_vanilla/hooks_helper.nut`
  - `mod_modular_vanilla/mod_conflicts.nut`
  - `scripts/!mods_preload/mod_modular_vanilla.nut`
  - `ui/mods/mod_modular_vanilla/css_hooks/ui/control/paperdoll_item.css`
  - `ReadMe.md`
- **Also checked:** vanilla counterparts for every hooked class/function, MSU (`msu.nut`, `!msu.nut`, `hooks/items/item.nut`, `hooks/items/weapons/weapon.nut`, `hooks/config/items.nut`, `hooks/states/state.nut`, `utils/utils.nut`), Modern Hooks (`private_globals.nut`, `public_globals.nut`, `q_object.nut`), and relevant Reforged/Hardened callers (`leads/hook_map.txt`, `leads/api_use.txt`, `leads/vanilla_diff.md`).
- **Not covered:** `player.setMoraleState` (excluded per prompt as owned by another slice); C++ engine internals for `::new()` parent-subtable sharing and `world_entity.getTile()` after `die()` (noted where relevant).
