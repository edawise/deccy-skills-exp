---
name: deccy-implement
description: "Implement an accepted deccy decision in the files it claims, keeping code, claims, rationales, and evaluations in sync. Use when asked to implement, build, or code a deccy decision or evaluation, or to apply a decision refinement to the codebase."
---

# deccy implement

Implement one settled leaf decision at a time in the files it owns. If the implementation needs a decision the graph does not have, stop and expand the graph; if the decision itself is wrong, change the decision rather than scattering workarounds through the code.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory and read the files there.

## Steps

1. **Orient.** Run `deccy status` and `deccy validate` in the repository root. A missing store is `deccy-init`; structural faults are `deccy-sync` and must be fixed before editing. Work items like drift/stale do not block implementation, but note them so you handle them after.
2. **Read the decision.** Run `deccy show <id>` and `deccy show <id> --rationale`; read the files it claims; read the connectors where it appears in `head` or `tail` and the rationales of its premises (the `tail` decisions). Confirm:
   - the decision is a settled leaf, not an open question or an unconfirmed draft;
   - its rationale says why the current commitment is what it is;
   - the files it should own are claimed (or can be added with `deccy claim`);
   - its evaluations are defined (check files or review criteria).
   If anything is ambiguous, too coarse, or missing a prerequisite, stop and use `deccy-expand` instead of guessing in code.
3. **Check ownership before editing.** For every file you intend to touch, run `deccy explain <path>`:
   - owned by this decision → you may edit it;
   - unclaimed → add it to this decision first: `deccy claim <id> <path> --create` (parent directories must exist), then write;
   - owned by another node → stop. Either that node's decision/implementation is what needs changing, or a new decision/connector is needed, or ownership must transfer (`deccy claim <owner> --release <path>`, then claim here). Ask the developer when unclear.
   Never edit another node's claimed file behind its back.
4. **Implement.**
   - Write the smallest change that satisfies the decision and its premises. Follow project conventions; keep to the scope of this decision.
   - Do not smuggle a new choice into code. If you discover a missing decision (a format, boundary, error policy, dependency), stop and record/refine it with the developer through `deccy-expand`; then implement against it.
   - If the decision itself turns out wrong or too coarse, modify the decision at the appropriate level (`deccy describe`, `deccy rationale`, `deccy claim`). Downstream connectors become stale, which marks what must be re-verified. Do not just patch code and leave the decision false.
   - If check files belong to a connector, do not edit them as part of implementing the decision unless the task explicitly includes changing that evaluation (`deccy-evaluate`).
5. **Run the evaluations.**
   - For every connector covering this decision (where it is in `head` or `tail`), run its check: the command or test file named in its rationale/claims, or project checks the connector points to.
   - Report the exact commands and results to the developer. Red is information: fix the implementation, or report a check defect and route to `deccy-evaluate`. Never weaken a check silently.
6. **Settle the graph.**
   - When the code is final, refresh the decision's claims: `deccy claim <id> --refresh` (and add any new file claims). This clears drift and changes the node digest, so connectors pinning the decision become stale — expected.
   - Write or update the rationale last so it describes the settled behavior, not the plan: `printf '%s\n' '<settled rationale>' | deccy rationale <id> --file -`. This changes the digest again.
   - Re-verify each affected connector's check against the settled artifacts. Only then repin: `deccy link <connector> --repin`. If a check no longer applies, revise the evaluation (`deccy-evaluate`) or the decision instead of repinning.
   - Run `deccy validate` (must report 0 problems) and `deccy status`. No new orphans; no missing rationales on touched nodes; remaining work items listed.
7. **Report.** Give the decision id(s), files changed, claims refreshed, connectors verified/repinned, the check commands and evidence, anything not done, and remaining `status` work items with the next step.

## Rules

- Never hand-edit `.deccy/` files. Never use `deccy remove` to revise or undo; it deletes claimed files.
- One decision at a time; keep the change attributable to the decision that owns it.
- No hidden decisions in code, and no verdicts in the graph.
- Treat claimed-file ownership as real: check with `deccy explain` before writing.
- Refresh claims and rationales only when the work is settled, then re-verify and repin.

## Done when

- The decision's claimed files implement it, and the claims are refreshed.
- Every affected evaluation was run with its evidence reported; each affected connector is repinned only after it held, or reported as needing work.
- The decision's rationale describes the settled behavior.
- `deccy validate` reports 0 problems; `deccy status` work items are resolved or reported.

## Stop and ask when

- The decision is unclear, too coarse, or lacks a prerequisite — expand/refine first.
- A file you must change is owned by another node, or a claim would collide.
- An evaluation is wrong or cannot be run in this environment — say so; do not weaken or skip it silently.
- The developer asks for behavior that contradicts a recorded decision — update the decision at its level first, with their confirmation.
