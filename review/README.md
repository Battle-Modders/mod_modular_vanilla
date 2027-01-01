# Review of mod_modular_vanilla, January 2027

**Never merge this branch into `development`, and don't merge `development` into it.** It only holds the review, in this folder. The code on the branch is the reviewed commit `e817d78`, so every `file:line` matches it. The branch is deleted once `findings.md` has no open findings left.

| File | Content |
|---|---|
| `findings.md` | the open findings by severity, code quality, and bugs found by chance in vanilla, MSU, Reforged and Hardened |
| `resolved.md` | the finished ones |
| `architecture.md` | the verdict: would a new architecture be better, and for which parts? With tested prototypes, wrappers, candidates for MSU and open decisions |
| `rejected.md` | claims that turned out to be wrong; look here before you report something as new |
| `vanilla-bug-reports.md` | drafts for bug reports, not posted, and the comment for MV that belongs to A2-3 |
| `reports/` | the reports behind it: A1 to A5 (defects) and B1 to B3 (architecture). `-agy` is from Gemini 4 Neon, the others are from Claude. Their claims are partly wrong, `findings.md` and `architecture.md` count |
| `tests/`, `runs/` | in-game tests for `bb-testing` and their output |
| `tools/`, `leads/` | scripts and what they found. `tools/make_proto.py` builds the prototype for the cost conversions |
| `process/` | how the review was done, only for the record |

## Fixing a finding

1. Start a branch from the current `development`, **not from this one**: otherwise the review files end up in the pull request.
2. Check "Decisions by the user" in `architecture.md`: some fixes are already decided there.
3. Search for the code instead of trusting the line number: `development` moves on, the line numbers stay at the reviewed commit.
4. Name the finding in the commit body, e.g. `Review: A1-3`. If its test is worth keeping, move it to the mod's `tests/` folder in the same commit.
5. Once the fix is on `development`, move the entry from `findings.md` to `resolved.md` with the final commit hash, and commit that on this branch.

"Code quality" and "Bugs elsewhere" in `findings.md` have no IDs. Remove a line there when it is done. Bugs in other mods don't have to be resolved before the branch is deleted.

## Where it is checked out

`.worktrees/mod_modular_vanilla-review`, next to the mods. Without that worktree, read one file with `git show review/2027-01:review/findings.md`.

## Tools and building

The scripts in `tools/` expect the review's original folder, with the other mods in `src/` and `vanilla_battle_brothers` next to the mods. BBBuilder packs every folder, so exclude `review` if you build from this branch.
