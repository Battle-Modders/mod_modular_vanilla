# Review of mod_modular_vanilla, January 2027

**Never merge this branch into `development`, and don't merge `development` into it.** It only holds the review, in this folder. The code on the branch is the reviewed commit `e817d78`, so every `file:line` matches it.

| File | Content |
|---|---|
| `findings.md` | 51 findings by severity, code quality, and bugs found by chance in vanilla, MSU, Reforged and Hardened |
| `architecture.md` | the verdict: would a new architecture be better, and for which parts? With tested prototypes, wrappers, candidates for MSU and open decisions |
| `rejected.md` | claims that turned out to be wrong; look here before you report something as new |
| `vanilla-bug-reports.md` | drafts for bug reports, not posted, and the comment for MV that belongs to A2-3 |
| `reports/` | the reports behind it: A1 to A5 (defects) and B1 to B3 (architecture). `-agy` is from Gemini 4 Neon, the others are from Claude. Their claims are partly wrong, `findings.md` and `architecture.md` count |
| `tests/`, `runs/` | in-game tests for `bb-testing` and their output |
| `tools/`, `leads/` | scripts and what they found. `tools/make_proto.py` builds the prototype for the cost conversions |
| `process/` | how the review was done, only for the record |

## Fixing a finding

1. Start a branch from the current `development`, not from this one.
2. Search for the code instead of trusting the line number: `development` moves on.
3. Name the finding in the commit body, e.g. `Review: A1-3`.

G5-3 is fixed on `development` in `e8ed0bf`.

The scripts in `tools/` expect the review's original folder, with the other mods in `src/` and `vanilla_battle_brothers` next to the mods. BBBuilder packs every folder, so exclude `review` if you build from this branch.
