"""Writes slices/<name>.agy.md: the slice prompt for the agy reviewer (second reviewer, asked for by the user on 2026-12-31).

Run: python -I -X utf8 agy_prompts.py A1 A2 A4
It names the slice's prompt text unchanged, plus what differs for agy. It doesn't mention the other reviewer or its findings.
"""
import os
import sys

REVIEW = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = 'D:/Modding/BattleBrothers/reviews/mod_modular_vanilla'
HEAD = f"""This is a review of whole files, not of a diff. You are one reviewer of one slice of a mod. The task is below; these points come first:

- Read `{R}/brief.md` in full before anything else. It holds the scope, the facts about the code base, the standard of proof and the report format. It replaces the usual output format of a review.
- **Which copy counts:** the frozen copies in `{R}/src/` for this mod, MSU, Modern Hooks, Reforged and Hardened, not the folders of the same name in `D:/Modding/BattleBrothers`. Vanilla is read in place, in `D:/Modding/BattleBrothers/vanilla_battle_brothers`.
- **Use only the folders that the brief names** (`src/`, `leads/`, vanilla). Don't open anything else in `{R}`, above all not `reports/`, `findings.md`, `rejected.md`, `status.md`, `plan.md` or `slices/`: your result has to be independent. Don't use the git history.
- Where the brief says `SubagentHandback`, give the complete report as your final reply instead. Where it says `Grep` and `Glob`, use your own search tools.
- Compare the code with vanilla line by line yourself. Prove each finding with `path:line` from every layer involved, then try to refute it. A few proven findings are worth more than many guesses.

---

"""
for name in sys.argv[1:]:
    body = open(os.path.join(REVIEW, 'slices', name + '.prompt.md'), encoding='utf-8').read()
    out = os.path.join(REVIEW, 'slices', name + '.agy.md')
    open(out, 'w', encoding='utf-8', newline='\n').write(HEAD + body)
    print(out)
