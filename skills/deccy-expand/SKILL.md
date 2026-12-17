---
name: deccy-expand
description: "Refine or expand one deccy decision into a draft set of finer decisions and connector evaluations, iterating with the developer until the leaves are implementable. Use when a decision is too coarse, vague, or needs planning, splitting, or refinement, or when asked to design a feature as decisions in deccy."
---

# deccy expand

Turn one decision into the next level of decisions and evaluations through a draft the developer reviews. One decision or one evaluation per round; the developer owns intent.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory and read the files there.

## Steps

1. **Locate the target.** Run `deccy status` and `deccy validate` in the repository root. If there is no `.deccy/` store, use `deccy-init`. If structural faults exist, use `deccy-sync` first.
   - With an id/prefix: resolve it with `deccy show <id>`.
   - Without one: find it with `deccy list`, or ask the developer which decision.
   - For a new intent not in the graph: write the top decision together with the developer first (title, type, rationale, provisional claims), record it, then refine it. Do not expand from an unrecorded guess.
   - If the target is a connector, use `deccy-evaluate` instead.
2. **Read the target.** Run `deccy show <id>` and `deccy show <id> --rationale`; read its claimed files (if any); inspect connectors that mention the id (`deccy list`, `deccy show` on connectors, or read `.deccy/nodes/*.json` for navigation only). Look for existing child decisions (connectors whose `tail` includes the target and whose `head` are children). Check the project's type vocabulary with `deccy list`.
3. **Choose the smallest move.**
   - **Clarify in place**: the decision is valid but vague → tighten title, type, rationale, or claims.
   - **Split forward**: expand into 2–5 child decisions and the evaluation connectors that connect the parent (and other premises) in `tail` to the children in `head`.
   - **Add a premise**: record a sibling spec/fixture/constraint decision the children depend on and include it in the relevant `tail`.
   - **Offer alternatives**: when the choice belongs to the developer, present 2–3 alternatives built on the same base instead of silently picking one.
4. **Draft before recording.** Present a draft card (template in `iterative-refinement.md`) containing:
   - each proposed decision: one-line statement, type, why (rationale draft), files it would claim (existing or to create);
   - each proposed evaluation connector: type, `{tail ids} -> {head ids}`, what it checks and how it runs, check-file claims, why the check is sufficient;
   - open questions and alternatives, and your recommendation;
   - what you are not deciding.
   Wait for feedback unless the developer already told you to go ahead. Re-show only what changed between rounds.
5. **Apply feedback at the right level.** If the developer changes what/why, change the decision and its connected draft, not a pile of child nodes. If they correct how a settled leaf works, adjust that leaf or move to `deccy-implement`. Keep iterating on the draft while it is still moving; record accepted parts as soon as they settle so the graph stays the source of truth.
6. **Record accepted nodes.**
   - Decisions:

     ```sh
     deccy --json new --kind decision --type <type> --title "<one line>" \
       --claim <path>... [--create] --rationale - <<'EOF'
     <why this decision is the way it is now>
     EOF
     ```

     Capture `id` from the JSON. Use `--create` only for empty files the developer agreed to create now; parent directories must exist. Never claim files owned by another node (`deccy explain <path>`).
   - Connectors:

     ```sh
     deccy --json new --kind connector --type <check-type> --title "<one line>" \
       --tail <premise-id>... --head <child-id>... \
       [--claim <check-file>]... --rationale - <<'EOF'
     <what this evaluation checks and why>
     EOF
     ```

     If the check cannot be defined yet, either leave the connector for `deccy-evaluate` as a declared dependency with filled ends and no claims, or (only if the developer wants a skeleton) create it empty and complete its ends with `deccy link` in the same session. Empty-ended connectors are orphans.
   - Refining the existing target: `deccy describe <id> --title ... --type ...`, `deccy rationale <id> --file -`, and `deccy claim <id> <path>... / --refresh`. These change the target digest, so connectors pinning it become stale — tell the developer and route to `deccy-evaluate`/`deccy-sync`.
7. **Verify.** Run `deccy validate` and `deccy status`. Check:
   - `validate` reports 0 problems;
   - each decision you created is named by at least one connector (no new orphans);
   - each node you touched has a rationale;
   - every dependency between decisions has an evaluation connector (or is explicitly left for `deccy-evaluate`);
   - any `stale` caused by your edits is listed with its next step.
8. **Report.** Give the ids created/updated, which files are now claimed (empty claim files may be placeholders), what is stale, open questions, and the next step (`deccy-evaluate` for missing checks, `deccy-implement` for implementable leaves, `deccy-review` to look at the draft with the developer).

## Rules

- Never fabricate a rationale or record a decision the developer did not make.
- One node is one commitment. Do not produce a huge tree in one turn; expand one level and let the developer react.
- Do not write implementation code here except empty placeholder files via `--create` when agreed.
- Do not edit `.deccy/` files by hand, do not remove nodes to revise them, and do not touch files owned by another node.

## Done when

- The target decision is refined or expanded as the developer agreed.
- Accepted decisions and connectors are recorded with rationales and correct pins.
- `deccy validate` passes; no unexplained orphans on touched nodes.
- Open questions and the next loop step are clear to the developer.

## Stop and ask when

- The store is missing (`deccy-init`) or structurally broken (`deccy-sync`).
- A needed decision has not been made or confirmed by the developer.
- A claim would collide with another node or an edit would change a file another node owns.
- The expansion would be large (many nodes) or one commit clearly hides two decisions — ask the developer how to slice it.
