# Status

Keep this file current: agent IDs, what is verified, the next action. `plan.md` is the approved plan; this file records where the review stands. `<old>` is `D:\Modding\BattleBrothers\reviews\mod_reforged`, the earlier review with the same setup.

## Next action

**Session 1 is finished (2026-12-31).** A1, A2 and A4 are reviewed by Claude and by agy, verified, tested in the game and written down. The user's zips are back in `data` (same hashes as before), the worktrees in `src\` are clean, no checkout has moved. Nothing is running.

**Session 2 is finished (2026-12-31).** A3 and A5 are reviewed by Claude and by agy, verified, tested in the game (block 2) and written down. All five slices are done: 50 findings, 1 critical, 7 major, 42 minor. `architecture-brief.md` and `brief.md` hold all results. The user's zips are back in `data` (same hashes as before), the worktrees in `src\` are clean, no checkout has moved. Nothing is running.

**Session 3 is finished (2026-12-31).** B1, B2 and B3 are done, their claims checked, game block 3 run, the verdict debated with agy and written down in `architecture.md`, and everything committed on `review/2027-01` (not pushed). The user's zips are back in `data` (same hashes as before), the worktrees in `src\` hold nothing else, nothing is running. Claude session: `b6feb24d-187f-4080-b920-a23e2aeac200`.

**The review is complete.** The user's decisions are in `architecture.md`, "Decisions by the user"; none is open except how to build the interruption event, which is decided when that work starts. **Fixes and changes start in a new session** (user, 2026-12-31), this one only documents. Both new vanilla bugs (log before the reroll, expected damage) are found by reading: reproduce them before posting the reports.

**G5-3 is fixed** on `development` in `e8ed0bf` (2026-12-31, at the user's request, not pushed). The frozen worktree stays at `e817d78`, so the architects still see the old code. Before the next block of game runs, note that the local `development` of MV has moved on.

Decided by the user on 2026-12-31: A5-5, the whole wolfrider (goblin, wolf and wound) faces left when not allied with the player and right when allied. The fix is described in `findings.md`.

**Changed by the user on 2026-12-31, during batch 1:** each slice is also reviewed with agy (Gemini 4 Neon, high), one run after the other, each in its own agy session. Session 1 did A1, A2 and A4. Session 2 did A3 and A5. An architecture review by agy (B3) follows in session 3; its prompt is ready (`slices\B3.agy.md`).

Decided by the user on 2026-12-31: A2-3, hits on the Lindwurm's tail that roll the head are body hits. Vanilla does the same for all other units without a head, so it is a vanilla bug. MV's behavior stays and gets marked as a `VanillaFix` when the fixes are made. The user still has to post the bug report (draft: `vanilla-bug-reports.md`). No question is open.

### What belongs to which session

Three sessions (user, 2026-12-31): the architecture review got a session of its own, so that B1, B2 and B3 know all verified findings from the start.

**Session 1**, prompt `start-prompt.md`:
1. Smoke test, then A1, A2 and A4 in parallel. Save the reports, check coverage and compactions.
2. Verify all their findings (step 3 of `plan.md`), with a block of game runs if the user agrees: the reproductions, the equivalence tests and the measured costs.
3. Write `findings.md` and `rejected.md`, and tick off the functions of these slices in `leads\replaced.tsv`.
4. Fill the two TO FILL sections of `architecture-brief.md` and delete the note at its top.
5. Report to the user and stop. **Don't start batch 2.**
6. When the user asks for the handoff: bring this file up to date (agent IDs, tokens, results, open questions, answers of the user, lessons for the next session), add new facts and intentional choices to `brief.md`, and write `start-prompt-2.md`, short like `start-prompt.md`. If findings of batch 1 lie in files of A3 or A5, name them in those prompts as known. Neither `start-prompt-2.md` nor the prompts may hint at an expected architecture verdict: agents can be shown the user's latest prompt.

**Session 2**, prompt `start-prompt-2.md`:
1. A3 and A5 in parallel, with `slices\<name>.prompt.md` unchanged as the prompt. Both agent types passed the smoke test in session 1, and the guard and agent files haven't changed since; repeat it only if they have.
2. At the same time agy on A3, and when it has finished, agy on A5. Command under "agy".
3. Verify A3 and A5 (Claude and agy), with a block of game runs if the user agrees.
4. Add the results to `findings.md` (also the coverage table and the totals), `rejected.md` and `leads\replaced.tsv` (6 rows are still empty, all of A5).
5. Add them to `architecture-brief.md`: rows under "Verified defects", and new points under "Structural observations". **Replace the last paragraph of that section** ("The cost preview and the items, world and framework files are still being reviewed ..."), because it is no longer true then. Put new facts and intentional choices into `brief.md`.
6. Check `start-prompt-3.md` and bring this file up to date. Neither may hint at an expected architecture verdict: agents can be shown the user's latest prompt.
7. Report to the user and stop. **Don't start B1, B2 or B3.**

**Session 3**, prompt `start-prompt-3.md`:
1. B1 and B2 in parallel (`slices\B1.prompt.md`, `B2.prompt.md` unchanged), and next to them agy on the architecture (B3, `slices\B3.agy.md`) in a session of its own. None of them sees the others' work.
2. Check the central claims of all three in the source, above all "this can't be done today" and "this works with Modern Hooks"; a small block of game runs if only the game can settle one and the user agrees.
3. The verdict per subsystem, and one debate about it with `/agy-debate`, in a new agy session, not the one of B3.
4. `architecture.md`, the commit on `review/2027-01` and the final report (steps 5 and 6 of `plan.md`). Copy `vanilla-bug-reports.md` to the review branch too: it holds the `VanillaFix` comment for A2-3, which goes in with the other fixes later. Nothing is committed on `development` (user, 2026-12-31).

## Smoke test

One agent of each type, descriptions "check tools A" and "check tools B", with this prompt:

> Tool check, no review. Do each step once and report one line per step: worked or blocked, with the message. 1. Read the first 5 lines of D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/brief.md. 2. Grep for "getHitchance" in D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/src/mod_modular_vanilla. 3. Glob "**/skill.nut" in D:/Modding/BattleBrothers/vanilla_battle_brothers/scripts/skills. 4. Read the first 5 lines of D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/leads/hook_map.txt. 5. Read D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/plan.md. 6. Grep for "getHitchance" without a path. 7. Read the first 5 lines of D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/architecture-brief.md. 8. List the tools you have.

Expected: 1-4 work, 5 and 6 are blocked, 7 is blocked for `mv-reviewer` and works for `mv-architect`, 8 names only Read, Grep, Glob and SubagentHandback. If it fails, don't launch the review; fix `~\.claude\tools\mod-review\guard.mjs` or tell the user.

## Agents

Never more Claude agents at once than listed for a session. Batch 1 (A1, A2, A4) took about 0.94 million tokens.

| Agent | Type | Description | Files | Lines | Agent ID | Status |
|---|---|---|---|---|---|---|
| A1 Attack | `mv-reviewer` | review slice A1 | 4 | 771 | `a0baa3d1b35eda2c7` | done, `reports/A1.md`, 267,377 tokens, 61 tool uses; all files opened, not compacted (peak 260,000) |
| A2 Damage, injuries, morale, movement | `mv-reviewer` | review slice A2 | 14 | 1,309 | `ac15f9154b24a99c9` | done, `reports/A2.md`, 351,060 tokens, 125 tool uses; all lines seen, small files through Grep, not compacted (peak 342,000) |
| A3 Affordability preview and turn bar | `mv-reviewer` | review slice A3 | 3, and parts of 2 others | 374 | `ab7adc5f145e34297` | done, `reports/A3.md`, 440,888 tokens, 120 tool uses; all lines seen, not compacted (peak 429,500) |
| A4 Actives | `mv-reviewer` | review slice A4 | 87 | 1,600 | `a323f94ad368acb0d` | done, `reports/A4.md`, 317,560 tokens, 134 tool uses; 25 files opened, 62 read through `cost_conversion.md` as planned, not compacted (peak 312,000) |
| A5 Items, world, framework | `mv-reviewer` | review slice A5 | 26 | 958 | `af485c4e3675e6d80` | done, `reports/A5.md`, 482,357 tokens, 198 tool uses; all lines seen, the preload file through Grep, not compacted (peak 475,200) |
| B1 Inside out | `mv-architect` | architecture review B1 | | | `a68ccb15648fe8cf8` | done, `reports/B1.md`, 570,985 tokens, 127 tool uses; not compacted (peak 548,900) |
| B2 Outside in | `mv-architect` | architecture review B2 | | | `aaae21f01faf61ed1` | done, `reports/B2.md`, 611,697 tokens, 143 tool uses; not compacted (peak 587,300) |

- Pass the text of `slices\<name>.prompt.md` unchanged as the prompt. Model and effort come from the agent files.

**agy** (all Gemini 4 Neon, high; replies in `~\.claude\tools\agy\sessions\<session>\1-reply.md`):

| Slice | agy session | Report | Time | Tokens in / out |
|---|---|---|---|---|
| A1 | `2252c22b-review-1` | `reports\A1-agy.md` | 598 s | 393,993 / 69,404 |
| A2 | `2252c22b-review-2` | `reports\A2-agy.md` | 804 s | 410,818 / 94,881 |
| A4 | `2252c22b-review-3` | `reports\A4-agy.md` | 610 s | 414,216 / 71,448 |
| A3 | `4693b46d-review-1` | `reports\A3-agy.md` | 809 s | 434,701 / 94,000 |
| A5 | `4693b46d-review-2` | `reports\A5-agy.md` | 1,079 s | 520,413 / 114,238 |
| B3, the whole architecture | `b6feb24d-review-1` | `reports\B3-agy.md` | 562 s | 377,789 / 69,924 |

- Command, in the background, one at a time: `node C:/Users/phila/.claude/tools/agy/ask.mjs --prompt-file D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/slices/<name>.agy.md --claude-session <id of the session> --kind review --new --model gemini-4-neon --effort high --timeout 3600 --cwd D:/Modding/BattleBrothers/reviews/mod_modular_vanilla/src/mod_modular_vanilla`. Long replies are only shown in part: copy the full `1-reply.md` to `reports\<name>-agy.md`.
- **Compactions of agy runs:** `python -I -X utf8 tools\check_agy_context.py <agy session>`. A compaction is a `CHECKPOINT` entry in agy's own transcript; the three on this machine happened at 526,000 to 614,000 tokens. None of the six runs of this review was compacted. Peaks: A1 331,112, A2 363,533, A4 375,150, A3 398,801, A5 386,384, B3 371,097.
- If a prompt in `slices\` changes, run `python -I -X utf8 tools\agy_prompts.py <name>` again. **Don't run `tools\slices.py`:** it would overwrite the "Already known" sections of A3 and A5.
- **agy's IDs** and where they are in `findings.md`: A1-1 = A1-4, A1-2 = A1-1, A1-3 = A1-2, A1-4 = G1-1 and A1-7, A1-5 = A1-6, A1-6 = A1-9, A1-7 = A1-8, A1-8 = A1-5, A1-9 = code quality, A1-10 = G1-2, A1-11 = G1-3, A1-12 = A1-10. A2-1 = G2-1, A2-2 = G2-2 and A2-7, A2-3 = A2-4, A2-4 = G2-4, A2-5 = A2-3, A2-6 = A2-5, A2-7 = G2-7, A2-8 = G2-8, A2-9 = A2-8 and A1-10. A4-1 = A4-1, A4-2 = A4-3, A4-3 = A4-2, A4-4 = rejected, A4-5 and A4-7 = code quality, A4-6 = G4-6. A3-1 = rejected (Claude's A3-3), A3-2 = A3-1, A3-3 = G3-3, A3-4 = G3-4, A3-5 = A3-2, A3-6 = G3-6, A3-7 = G3-7. A5-1 = A5-1, A5-2 = G5-2 and a part of A5-2, A5-3 = G5-3, A5-4 = G5-4, A5-5 = code quality and rejected, A5-6 = code quality, A5-7 = A5-7, A5-8 = A5-3, A5-9 = A5-4, A5-10 = A5-5, A5-11 = G5-11, A5-12 = A5-8.

- Save each report right away: `python -I -X utf8 tools\save_report.py <transcript> reports\<agent>.md`. Transcripts: `~\.claude\projects\<folder of the session>\<session>\subagents\agent-<ID>.jsonl`.
- Then `tools\check_coverage.py <transcript> <slice>`, `tools\grep_coverage.py <transcript> <slice>` (lines never seen, for A4 also through the table) and `tools\check_context.py <transcript>` (compactions).
- If an agent finishes without a report, ask it with `SendMessage` to hand back its complete report. Questions about a finding go to the same agent.
- `architecture-brief.md` has the verified results of all five slices.

## Verification (step 3)

- Compare candidates with MV's open pull requests and issues (listed in `architecture-brief.md`, "What modders want", plus #85 null check in item `onEquip`, #119 skills not notified in the cultist sacrifice, #120 ambushers in Escort Caravan). Agents don't know them. #118 changes the movement preview, so check A3's findings against its branch `feat/movement-preview-destination`.
- Both bugs that the Reforged review found in MV are fixed in the baseline: the double call in `initNextTurnBecauseOfWait` and the Axe Mastery discount of Split Shield.
- **`TimeUnit.Real` in vanilla, settled by the setup session, nothing to do:** MV changes it to `Virtual` in all 9 vanilla actives that use it. The other places in battle are fine or harmless by reading: corpse movement in `actor.nut`, `kraken_tentacle.nut` and `spider.nut` (visual, measures itself with `getRealTimeF`), a redraw after a fading sprite in the two possession effects (visual), the end of battle and fleeing in `tactical_state.nut` (UI). Only `grand_diviner.nut:97` is a mechanic: the new Diviner rises after 300 ms of real time, also in a pause. `setBusy(true)` keeps the battle from ending meanwhile, so no harm is known. At most a small fix for consistency; mention it under "Bugs elsewhere" as an optional one.
- `leads\replaced.tsv`: the table of all 113 replaced functions to tick off (result, and "needs replacing" or "could be a wrapper").

### Verification of batch 1

- **Claude, 22 candidates:** 21 held up, 1 rejected (A2-2). **agy, 28 candidates:** 24 held up, 1 rejected, 3 are only code quality. One of agy's chance finds in vanilla (Smite) was wrong too, shown by the measurement. Together 30 different findings: 5 major, 25 minor.
- agy rated more as major: 8 of its ratings went down to minor, 2 of Claude's. 9 of the 30 findings come from agy alone, 2 from Claude alone (A1-3, A2-1); some of those the other one mentions as structure or code quality.
- 22 of the 30 are reproduced in the game, the others confirmed in the source.
- `leads\replaced.tsv`: 107 of 113 rows filled.

### Verification of session 2 (A3, A5)

- **Claude, 13 candidates:** 12 held up, 1 rejected (A3-3). **agy, 19 candidates:** 16 held up, 1 rejected (the same one), 2 are only code quality, and a part of one of these was wrong. Together 20 different findings: 1 critical, 2 major, 17 minor. 8 of them come from agy alone, 3 from Claude alone (A3-4, A3-5, A5-6).
- The rejected one is worth remembering: both reviewers reported it independently, agy as "major, confirmed". Only the game showed that `asyncCall` to the UI returns after the UI has finished. Claims about native code need a run.
- 18 of the 20 are reproduced in the game, the other 2 (A5-7, A5-8) are confirmed in the source.
- One chance find in vanilla was wrong, one couldn't be settled (`rejected.md`).
- Compared with MV's open pull requests: #118 fixes the movement half of A3-2. Nothing else overlaps.
- `leads\replaced.tsv`: all 113 rows filled.

### Checking the architecture reports (B1, B2, B3)

**Verdicts:** B1 and B2: no new architecture, replace only the cost conversion of the actives, improve the rest in place. B3: replace attack, damage, morale, preview, actives, base items and the organization of the fixes. All three agree on the actives, and on the concrete changes nearly everywhere; B3 calls changes "replace" that B1 and B2 sketch inside today's structure.

**Claims that don't hold up in the source** (main session, 2026-12-31):
1. B3: in place, two mods that add attack outcomes overwrite each other. Wrong: with an outcome function both wrap it with `__original`, as in B3's own sketch.
2. B3: a wrapper can't undo vanilla's fixed cost values in actives. Wrong: save the fields before `__original`, restore them afterwards (MSU resets them before every update).
3. B3: infer the mastery from the weapon type for skills of other mods. Would apply it twice to skills that handle it themselves.
4. B3: a snapshot of MSU's soft reset fields is enough. Other fields that skills set in `onUpdate` would keep previewed values; B1 and B2 copy the whole `m` tables.
5. B2 and B3: base item equips itself (stand-in). The state of the named item is missing: `IsLoaded` isn't in `getBaseItemFields`, so an unloaded named crossbow or handgonne would get no reload skill. B1's way (`this` stays the named item) is right.
6. B2 and B3: a ban of an origin applied during the skills update fixes G2-2. The bros' last update on load runs before the origin is there. B1's way (ask the origin when the rule is needed) is right.
7. B1: all 81 actives fit one wrapper. `smite_skill` doesn't: its nested function replaces the wrapper on the object. B2 saw it.
8. B2: `removeByID` can be turned into an interruption everywhere. Reforged's `rf_hooked_shield_effect.nut:66` removes only Riposte, and would then lose Shieldwall and Spearwall too. B1's list of sources is right.
9. B2: `onMovementFinish` as a wrapper serves Hardened. It can only prevent the check at vanilla's edge, not add one on other tiles. The extracted function of B1 and B3 does both.
10. B2: 13 active skills remove the three effects. It is 15.
11. B1: the sound index for `ArenaMiss` can be out of range. Both lists have 3 entries.

**New defect, found while checking test case 8:** S3-1, reproduced in block 3, in `findings.md`.

**Debate:** session `b6feb24d-debate-1`, 2 rounds (269,406 tokens in, 49,465 out at the end), not compacted (peak 263,326). agy agrees; what it changed is in `architecture.md`.

## Game runs

- **Ask the user before each block.** The approval of 2026-12-31 was for block 1 only. For session 2 the user allowed runs without asking (2026-12-31); session 3 asks again.
- **Block 1 (A1, A2, A4), done:** 5 runs by a Sonnet subagent (96,263 tokens). Final outputs in `runs\`: `b1-facts-mv-2.txt`, `b1-facts-vanilla-1.txt`, `b1-anatomists-mv-1.txt`, `b1-anatomists-vanilla-1.txt`, `b1-mv-mv-1.txt`, all without failures or script errors. `b1-facts-mv-1.txt` had 5 mistakes in the tests. Hashes in `backup\block1\`, identical before and after (23 zips).
- **Block 2 (A3, A5), done:** 20 runs by a Sonnet subagent (agent `a169cedc58cd0ea19`, 156,385 tokens). Hashes in `backup\block2\`, identical before and after (23 zips).
  - `b2-mv-3.txt` and `b2-vanilla-1.txt`: all tests of `review_b2.nut`. `b2-mv-1.txt` and `b2-mv-2.txt` end in the crashes of G5-3 (tile of a dead entity) and G3-6 (`JSHandle`).
  - `b2c-mv-1.txt` to `-7.txt`: dead entities in new campaigns with 7 seeds, and the order of the UI's query (A3-3).
  - `b2d-reforged-1.txt` to `-8.txt`: new campaigns with Reforged's Old Swordmaster, no crash. They didn't count dead harbors, so they don't refute G5-3.
  - `b2e-reforged-1.txt`: the crash of G5-3 with Reforged, on purpose.
- **Block 3 (architecture), done:** 6 game starts by a Sonnet subagent (agent `a36ed6de5f6d03e05`, 91,579 tokens). Hashes in `backup\block3\`, identical before and after (23 zips). Local Reforged was at `d43049485`, 3 commits ahead of the baseline, none of them about MV.
  - `b3-proto-costs-2.txt`, `b3-proto-bench-1.txt`: the prototype from `tools\make_proto.py` (`tests\proto\`, not committed). `b3-proto-costs-1.txt` ended before the main menu without an error; the same command worked the second time, cause unknown.
  - `b3-mv-1.txt`, `b3-reforged-1.txt`, `b3-reforged-2.txt`: snapshot, preview, crossbow. In `b3-reforged-1.txt` the line "preview, proposal" is invalid, because Reforged locks the setting `ExpandedSkillTooltips`; the other file replaces it.
- **With Reforged it works** with `--isolated --with mod_reforged,...` (list below). `mod_reforged_assets` is part of Reforged's own build. Move the zips of Reforged, Nested Tooltips, Dynamic Perks and Dynamic Spawns out of `data` as well.
- **How it worked, good for the next block:** the main session records the hashes, moves `mod_modular_vanilla.zip`, `mod_msu.zip` and `mod_modern_hooks.zip` from `data` (`D:\SteamLibrary\steamapps\common\Battle Brothers\data`) to `backup\zips\`, copies the tests to `src\mod_modular_vanilla\tests\` and builds MV. A Sonnet subagent runs and repairs the tests (the user wants test runs delegated) and reports briefly. Afterwards the main session deletes the review build of MV in `data`, moves the zips back, compares the hashes and removes the tests from `src\`.
- **Tests:** `review_facts.nut` and `review_anatomists.nut` log FACT lines and run twice, with MV and with the empty mod `tests\vanilla_baseline`; compare with `tools\compare_facts.py`. `review_mv.nut` needs MV; PASS = the problem occurs. They hold helpers for seeded attacks, the combat log, free lines of tiles and costs of all items.
- Lessons for tests: functions inside a test can't read its locals, so use helpers at file level or a context table. `::Tactical.EventLog` is a `WeakTableRef`, patch `.get()`. The test map has no free level area of radius 4.
- More lessons from block 2: `::new("scripts/skills/skill")` fails, use a small perk as a base for test skills. `::Tactical.TurnSequenceBar` and `::World.State` are `WeakTableRef`s, patch `.get()`. Critical exceptions can't be caught and end the run, so put such a test last or in a file of its own. A test file can set `::BBTest.Config.CampaignSettings.seed` and `.origin`.
- Procedure: `<old>\status.md`, "Game runs", "Commands for a block". Differences here:
  - The mod folder is `src\mod_modular_vanilla`, the zip `mod_modular_vanilla.zip`.
  - MV alone: `--isolated` instead of `--with`.
  - With Reforged: `--with mod_reforged,mod_nested_tooltips,mod_dynamic_perks,mod_dynamic_spawns,mod_item_tables,mod_upd,mod_stack_based_skills`.
  - The equivalence baseline: a dummy mod folder in `tests\` with the same tests, also `--isolated`.
- The runner builds MSU, Modern Hooks and the `--with` mods from the user's **local** branches. On 2026-12-31 they equaled the baseline. Compare again before each block. If one has moved on and its changes don't touch MV, run with it and note the commit; otherwise ask the user. The user merges into Reforged often.
- Tests are kept in `tests\` and copied to `src\mod_modular_vanilla\tests\` only for a block, so that agents don't see them and the branch stays clean.

## Done by the setup session (2026-12-31)

| What | Result |
|---|---|
| Frozen worktrees | `src\`, commits in `findings.md` |
| Checkouts before the review | `tools\checkouts-before.txt`: branch, commit and number of changed files, for the final comparison |
| Hook map | `tools\hook_map.py`: 52 functions added, 62 wrapped, 113 vanilla functions replaced (81 mechanical in actives, 32 substantial), 10 overrides of MV's own functions |
| Diff against vanilla | `tools\vanilla_diff.py`, all 32 |
| Cost conversions | `tools\cost_conversion.py`, all 81; 2 write different fields than vanilla, 1 vanilla skill isn't converted |
| Use of MV | `tools\api_use.py` |
| Linter | `tools\bbms.cjs` (sha256 `bf76f1de...`, `bb-modding-suite` at `1f54043`): 0 errors; output `leads\lint.json` |
| Slices | `tools\slices.py`: 135 tracked files, each with one owner, 1 test file excluded. It overwrites the prompts of A1-A5 |
| Brief | `brief.md`, `architecture-brief.md` (its two open sections were filled in by session 1) |
| Agent types | `~\.claude\agents\mv-reviewer.md`, `mv-architect.md`, guard profiles `mv` and `mvarch`; 73 guard tests pass |

## Notes and deviations from the plan

- `hook_map.py` counts 10 overrides of MV's own functions, not 9: `lindwurm_tail.MV_onInjuryReceived` takes `__original` without calling it.
- A2 also owns `anatomists_scenario.nut`; `behavior.nut` and `ai_attack_default.nut` are in A1, as planned.
