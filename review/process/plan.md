# Comprehensive review of mod_modular_vanilla (MV)

> **Changed by the user on 2026-12-31, after the approval. This counts where the text below says otherwise:**
> - Agents run in two batches of 3 and 4 with roughly the same total of tokens, not five and then two. **Batch 1:** A1, A2, A4 (the large slices). **Batch 2:** A3, A5 (the small ones), B1, B2.
> - Batch 2 starts after batch 1 is verified (step 3 for A1, A2, A4). B1 and B2 get those findings in `architecture-brief.md`. The verified findings of A3 and A5 go to B1 and B2 afterwards with `SendMessage`, before the verdict.
> - The two batches run in two sessions. Session 1 ends with the verified findings of batch 1 and the handoff for session 2, see `status.md`.
> - Agents don't hunt for vanilla or MSU bugs, but report every one that they come across by chance.
> - **Later on 2026-12-31, this replaces the points on batches and sessions above:** three sessions. Session 1: A1, A2, A4 (done). Session 2: A3, A5. Session 3: B1, B2 and the verdict, with all verified findings in `architecture-brief.md` from the start, so nothing has to be sent to them afterwards.
> - agy (Gemini 4 Neon, high) reviews each slice as well, and writes an architecture review of its own (B3). Its runs go one after the other, each in its own agy session.
> - Test runs in the game go to a Sonnet subagent.

## Context

The mod_reforged review of December 2026 worked well: frozen worktrees, one read-only Opus agent per slice, every finding verified by the main session. This plan reuses that setup for MV and adds a second question.

- **Part A, defects:** what is wrong in the current code?
- **Part B, architecture:** would an entirely different architecture be significantly superior to today's, and if so, for which parts?

**What MV is for (the yardstick of both parts):** it breaks vanilla functions into modular ones, so that modders have more flexibility while their mods stay compatible with each other. It may also add features of its own, as MSU does. Wrapping vanilla is preferred over replacing whole functions wherever possible.

MV is small: about 4,100 lines in some 130 `.nut` files on `development`, against 93,000 lines in Reforged. So five review slices are enough. The risk is concentrated in 113 vanilla functions that MV replaces completely: 81 are mechanical cost conversions in `skills/actives`, 32 are substantial.

**Outcome:** verified findings by severity, and an architecture verdict with evidence. The review changes no mod code; fixes and any redesign are separate, later tasks.

**Decided by the user**
- A proposed architecture may break MV's API freely. Migration effort is mentioned but doesn't count against a proposal.
- An architecture must work inside the MV repo, with MSU and Modern Hooks as they are today. Features that would be good to port to MSU are suggested in a separate list, and no verdict depends on them.
- MSU's limits for such suggestions: it is widely used and sensitive, so never a breaking change. Old functions can be deprecated but must keep working, and additions need extra care and testing.
- Only mod_reforged and mod_hardened count as mods that use MV. `mod_graze_and_crit`, `mod_field_reports` and `mod_injury_threshold` are ignored.
- The review runs in its own worktree off `development`.

**Debated with agy** (Gemini 4 Neon, high, 2 rounds, session `f0ccfc9e-debate-1`): all factual points settled and worked in, no dispute left. No further debate is needed unless the plan changes substantially.

**Carried over from the Reforged review:** balance is not in scope; ask before each block of game runs; no commits to `development`, no pushes.

## Paths

- `<ws>` = `D:\Modding\BattleBrothers`, `<old>` = `<ws>\reviews\mod_reforged`
- `<review>` = `<ws>\reviews\mod_modular_vanilla`: brief, slices, reports, tools, tests, runs, status
- `<mv>` = `<review>\src\mod_modular_vanilla`: the review worktree, new branch `review/2027-01` from `development` (`e817d78`). The folder keeps the mod's name, because the zip name follows it.

The user's checkout stays on whatever branch it is on and isn't touched.

## Two sessions

New agent types load only at the start of a session, so as last time:
- **Setup session** (this one, after approval): step 1. It starts no review agents and no game runs, and ends with `<review>\start-prompt.md`.
- **Main session** (fresh, started in `<review>`): steps 2-6. It keeps `<review>\status.md` current, so that another session can take over.

## Step 1: Setup

1. **Freeze the sources.** Worktrees in `<review>\src\`, commits recorded in `findings.md`. After a `git fetch`, use the newer of local and `origin`; ask if they have diverged.
   - Dependencies: `mod_msu` (`development`), `mod_modern_hooks` (`main`).
   - Mods that use MV: `mod_reforged` (`development`), `mod_hardened` (`develop`).
   - `vanilla_battle_brothers` is read in place.
   - **`bb_test.py` builds dependencies from the local `development` or `main` branch**, not from these worktrees. So the local branches must equal the frozen commits. Checked on 2026-12-31 after the user's pull: MV (`e817d78`), MSU, Modern Hooks, Reforged (`628b255b8`) and its other required mods except `mod_reforged_assets` (not checked) equal `origin`. Only `mod_hardened` is behind (local `c0893ed6`, `origin` `156e0698e`). It is only read, not built, so its worktree can use `origin/develop` without a pull.
   - The user keeps merging into Reforged. The frozen commits stay fixed for the whole review. If a local branch has moved on before a block of game runs, compare the changes that touch MV: if there are none, run with the new commit and note it, otherwise ask the user.
2. **Tools.** Copy `bbms.cjs` (current build from `bb-modding-suite\packages\cli\dist`, record its hash), and from `<old>\tools` `check_citations.py`, `hook_map.py`, `check_coverage.py`, `grep_coverage.py`, `check_context.py` and `save_report.py`; change their hard-coded mod names. Their rows are leads, not findings.
   - `hook_map.py` must look into the hook's body. `geomancy_once_skill.nut` takes `__original` and never calls it, so it is a replacement, not a wrapper. Overrides of MV's own functions (9: `MV_onMoraleStateChanged`, `getBaseItemFields`) count separately.
   - New `vanilla_diff.py`: for each of the 32 substantial replacements, a normalized diff against today's vanilla function (`this.X`/`::X`, `m.Skills`/`getSkills()`, whitespace). Shows copies that have drifted from vanilla and unmarked changes.
   - New `cost_conversion.py`: one table with vanilla's and MV's body of all 81 converted `onAfterUpdate` functions side by side, plus vanilla actives that set costs or ranges there and have no conversion. It must account for all 81.
   - New `api_use.py`: every MV function, field and event, with its users in Reforged and Hardened, and their overwrites, temporary swaps and mocks of MV or vanilla functions.
3. **Linter** on the whole mod, with MSU and Modern Hooks as libraries.
4. **`<review>\brief.md`**, from `<old>\brief.md`:
   - Keep: standard of proof, severities, report format, Squirrel/vanilla/MSU facts, load order.
   - Replace: the map of the shared layer now describes what MSU does underneath MV. MV itself is under review, so nothing about it is stated as fact.
   - Add to "What to look for": **replacements that a wrapper could do instead**, with a sketch of the wrapper and proof that it behaves the same; copies that differ from vanilla without a comment; replaced functions that skip other mods' hooks; order against MSU (`<mod_msu`, VeryEarly, VeryLate); `hookTree` on classes that override; `VanillaFix` hooks that are wrong or too broad; README or wiki text that doesn't match the code.
   - New report section, **"Structural observations"**, at most 5: problems that come from how MV is built, not from a single mistake. They feed Part B.
5. **Agents and path guard.** In `~/.claude/tools/mod-review/guard.mjs`, add two profiles and tests in `guard.test.mjs`; the old profiles stay. Both allow `<review>\src`, `brief.md`, `<review>\leads\` and vanilla; the architects' also allows `architecture-brief.md`. New agent files, modeled on `mod-reviewer.md` (Opus, high effort, `Read`/`Grep`/`Glob` only, `omitClaudeMd`):
   - `mv-reviewer.md` for Part A
   - `mv-architect.md` for Part B
6. **Handoff:** slice lists and prompts, `leads\` (script output), `status.md`, a copy of this plan, `start-prompt.md`. A script checks that every `.nut` and `.css` file has exactly one owner (`tests\` excluded).

## Step 2: Defect review, five agents in parallel

The main session first smoke-tests both agent types, including paths that must be refused. Then:

| Slice | Owns | Also responsible for, or reads |
|---|---|---|
| A1 Attack | `skills/skill.nut`, `config/tactical.nut`, `behavior.nut`, `ai_attack_default.nut` | attack info in `tactical_state.nut`; reads damage in `actor.nut` |
| A2 Damage, injuries, morale, movement | `actor.nut`, `lindwurm_tail.nut`, `config/character.nut`, `config/character_injuries.nut`, `skills/effects`, `traits`, `injury`, `anatomists_scenario.nut` | morale in `player.nut`, hit info in `tactical_state.nut`; reads `skill.nut` |
| A3 Affordability preview and turn bar | `skill_container.nut`, `turn_sequence_bar.nut`, `tactical_state.nut` | **the preview parts of `actor.nut` and `skill.nut`**; reads MSU's own preview and its JS |
| A4 Actives | `skills/actives` (87 files) | the conversion table for the 81 mechanical functions; opens the 23 files with other hooks, with their vanilla classes; reads MSU's base values and `softReset` |
| A5 Items, world, framework | `items`, `player.nut`, `entity/world`, other enemies, `tactical_entity_manager.nut`, other `scenarios`, `factions`, `native`, `ui/screens/character`, `character_backgrounds.nut`, preload and root files, `css_hooks` | uses of base items in Reforged and Hardened |

The table keeps A4 from opening some 175 files: the Reforged review had one slice of hook files that overflowed its agent's context that way.

Every agent compares each of the 32 substantial replacements in its slice with vanilla **line by line**, and with the leads.

There is no recall test this time: the same agent setup found 7 of 9 known bugs in the last one.

## Step 3: Verify the defects

1. Check every critical, major and minor candidate against the source. Unclear ones go back to the same agent with `SendMessage`. Compare with MV's open issues and pull requests (3 and 20) and with `M-2`, `M-3` of the Reforged review, both fixed since.
2. **Game runs**, collected in one block. Follow the block procedure in `<old>\status.md` ("Game runs": record zip hashes, move the zips away, run, restore, compare).
   - `--isolated` tests MV with only MSU and Modern Hooks. `--with` adds Reforged and all its required mods where a finding needs it.
   - **Equivalence tests** for the central rewrites, wherever MV claims vanilla behavior: attack, damage and morale check with the same random seed. The baseline is a dummy mod folder with the same tests, also run with `--isolated`, so that only MV differs and not MSU. If seeding turns out not to be comparable, compare distributions instead.
   - Record the cost of a skills update, `getHitchance` and one attack in both runs, as a baseline for Part B.
3. Write `findings.md` and `rejected.md`. Mark each finding that is a **consequence of the architecture**, not just a slip.

## Step 4: Architecture review, two independent agents

They start after step 3. `<review>\architecture-brief.md` holds everything they need in full, because they have no access to GitHub or the reports: the verified findings, the structural observations, the results of `hook_map` and `api_use`, and a short specification of each test case and each relevant open pull request (what the modder wants, not how the pull request does it). Neither agent sees the other's work.

| Agent | Starts from |
|---|---|
| B1 Inside out | the code: what makes today's structure fragile, costly to maintain or slow, and what would remove the cause |
| B2 Outside in | the modders: what Reforged, Hardened and MV's open pull requests try to do, where they need workarounds, and what structure would make that easy |

**The brief says:**
- MV's goal, as in "Context", and the user's limits: MV's own API may break freely, MSU and Modern Hooks are fixed, migration doesn't count against a proposal.
- **Wrap before replacing.** For every function that MV replaces today or a proposal would replace, first look for a way with hooks around vanilla: `__original` with changed arguments or results, hooks on the functions that vanilla calls inside, temporarily swapped functions or values, `hookTree`. Replacing the whole function is the last resort and needs a reason why no wrapper works, e.g. a decision in the middle of a long function that calls nothing hookable.
- A wrapper isn't automatically better: a fragile chain of temporary swaps has to be weighed against a clean replacement.
- Performance in skill updates and AI scoring matters.
- **Judge per subsystem, not all or nothing:** attack, damage and injuries, morale, movement, cost preview, actives' cost conversion, base items for named items, events for skills and origins, vanilla fixes, load order and packaging.
- **Directions to consider, not a closed list:** an attack or damage as an object with named, separately hookable steps; ordered phases in which mods register handlers instead of hooking; data tables or one tree hook instead of 81 separate conversions; separate modules for fixes, modular core and features. The agents should also look for ideas of their own.
- **Candidates for MSU**, a separate list: features of MV, today's or proposed, that fit better into MSU. Each with its benefit, what MSU has already (e.g. its own preview system, `callSkillsFunction`), how it can be added without breaking anything, which old functions would be deprecated and keep working, what could go wrong, and what to test. A feature that isn't proven stable in MV yet is marked "not yet".
- "Keep today's structure" is a valid answer.

**Fixed test cases**, so that proposals can be compared. Each is worked out in code for today's MV, for MV improved in place, and for the proposal:

| Subsystem | Test case |
|---|---|
| Attack | Two independent mods on one attack: one adds a third outcome between hit and miss, the other changes the hit chance |
| Attack, preview | Skill costs that depend on the target (#95) |
| Damage | Expected damage for tooltips and AI from the same code as real damage, without side effects (#42) |
| Damage, injuries | Change one step of a hit, as Hardened's Bone Breaker does today by mocking `MV_applyInjury` on the target |
| Morale | Two mods on one morale check: one logs and changes the chance and the roll without overwriting `checkMorale` (the reason for the conflict with Better Combat Log), the other allows a state that a third one forbids, whatever their order |
| Movement | A mod changes or skips one consequence of a finished move, without copying `onMovementFinish` |
| Cost preview | Another mod adds its own preview effect without relying on MV's private fields, the hook order, or the copy of MSU's `JSHandle` swap |
| Base items | A base item with another parent class and its own `addSkill`, without changing parent tables at runtime |
| Actives | Change what a weapon mastery does for all its skills, also those of other mods |
| Events | Interrupt or remove effects of an actor for a common reason (#4, #9) |
| Fixes, all replacements | A game patch changes `attackEntity` or `onDamageReceived`: how is the drift noticed, how much has to be redone, can one fix be switched off alone? |

Smaller open requests (#16, #31, #37, #41, the shield TODO) are not test cases, because today's structure can take them. They go to the in-place improvements.

**A proposal counts as significantly superior** for a subsystem only if it:
- solves that subsystem's test case, or removes a whole class of verified defects, where today's MV needs overwrites, mocks or private fields,
- **brings a benefit that improving today's structure in place can't bring,**
- makes no other test case worse, and doesn't replace more vanilla code than today without a compelling reason,
- has no clear performance cost in hot paths,
- can be built with Squirrel, MSU and Modern Hooks as they are, shown with source references.

Otherwise the verdict is "improve in place", with the concrete improvements. "Entirely new architecture" as an overall answer needs "replace" in the subsystems that carry MV: attack and damage at least.

## Step 5: Verdict

1. The main session checks each central claim in the source, above all "this can't be done today" and "this works with Modern Hooks". A claim that only the game can settle gets a small test in another block of runs.
2. It compares B1 and B2 on the test cases and writes one verdict per subsystem: **keep**, **improve in place** or **replace**.
3. It debates the verdict once with `/agy-debate`, as the user's standing rule asks for design recommendations.
4. `<review>\architecture.md`:
   - a one-page answer to "is an entirely new architecture significantly superior?"
   - the table of subsystems and the test cases: today, improved in place, proposed
   - for every "replace": target design, code sketch of its central part, risks, order of steps, and what Reforged and Hardened would have to change (for information)
   - replacements that can become wrappers, whatever the verdict
   - candidates for MSU, each checked against MSU's source by the main session
   - rejected directions, with reasons
   - open decisions for the user

## Step 6: Hand over

- Copy `findings.md`, `rejected.md`, `architecture.md`, reports, tests, runs, tools and a README to `review\` in `<mv>`, laid out like Reforged's `review/2026-12`, and commit them there. Push only if the user asks. The branch is never merged.
- Report: totals by severity, the most important findings, how many candidates didn't hold up, the architecture verdict, tokens per agent.
- **Stop.** Fixes and a prototype of a new architecture need the user's go-ahead.

## Files created or changed

- **New:** everything in `<review>`; `~/.claude/agents/mv-reviewer.md`, `mv-architect.md`
- **Changed:** `~/.claude/tools/mod-review/guard.mjs` and `guard.test.mjs` (profiles added)
- **In git:** the branch `review/2027-01` in mod_modular_vanilla, and detached worktrees of the other repos

Expected cost: seven review agents at about 250,000-500,000 tokens each, going by the Reforged review.

## Verification

- **Guard:** `node --test ~/.claude/tools/mod-review/guard.test.mjs` passes, the smoke test of both agent types too.
- **Coverage:** every file has one owner, and the transcripts show that every owned file was read in full (for A4's mechanical conversions: in the table).
- **Replaced functions:** all 113 are ticked off in a table as identical to vanilla, deliberately changed, or a finding, and as "needs replacing" or "could be a wrapper". `hook_map.py` confirms the number.
- **Citations:** `check_citations.py` reports 0 bad ones for `findings.md` and `architecture.md`.
- **Evidence:** every critical and major finding is reproduced or has a full source trace checked by the main session.
- **No side effects:** commits and status of all mod checkouts, and the hashes of all zips in `data`, are the same before and after, except for pulls by the user.
