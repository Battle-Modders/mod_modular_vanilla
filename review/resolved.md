# Resolved findings

One entry per finding, newest first. Move the whole entry here from `findings.md`, otherwise unchanged, and put this line directly below its heading:

`- **Resolved:** fixed | won't fix | not a bug - <commit or pull request> - <date>, <who>; one sentence if there is something to know`

### G5-3 The game crashes when an origin uses the tile of an entity that died right after it was spawned
- **Resolved:** fixed - e8ed0bf - 2026-12-31, LordMidas
- Status: **reproduced**. agy; Claude notes the missing check as a structural problem. Cause: structure
- Where: `mod_modular_vanilla/hooks/native/World.nut:1-4`, `:12-15`
- MV calls `MV_onWorldEntitySpawned` 1 ms after the spawn and doesn't check whether the entity is still alive. Reading the tile of a dead entity is a critical exception: the game closes, and no script can catch it.
- Vanilla kills new entities at once in normal play: `settlement.buildAttachedLocation` spawns a harbor, and calls `die()` if `onBuild` fails (`scripts/entity/world/settlement.nut:1105-1122`), once per tile it tries. Parties can die at once too (`scripts/factions/faction.nut:668`).
- Measured with MV alone: 1 of 7 new campaigns (seed RV6271) handed over 333 dead harbors, the other 6 none.
- Affected mod: Reforged's Old Swordmaster uses the tile of every location that isn't unique (`mod_reforged/scripts/scenarios/world/rf_old_swordmaster_scenario.nut:218-221`). Reproduced with Reforged by spawning a harbor and killing it at once: crash in line 221 of that file, called from `mod_modular_vanilla/hooks/native/World.nut:3`. A living harbor in the same campaign is fine.
- Not shown: a crash while a campaign with Reforged is created. 8 seeds started without one; these runs didn't count dead harbors, and Reforged creates other maps.
- Since when: in 0.9.4 the event was delayed only while a campaign is created, since `41c4280` always. Reforged's origin uses the tile since `61587a37c`, which no release tag contains.
- **Fixed** on `development` in `e8ed0bf` (not in the frozen baseline): the callback returns if `!_entity.isAlive()`. Tested with Reforged's Old Swordmaster, no crash (`runs/fix-g5-3.txt`).
