---
name: deccy-review
description: "Explain, review, show, or diff a deccy decision graph, decision subtree, or proposed draft for the developer. Use when asked to review, explain, walk through, summarize, or show deccy decisions, or before accepting a draft."
---

# deccy review

Make the decision graph legible to the developer: what is decided, why, what implements it, what verifies it, and what needs their call. Read-only unless the developer accepts a draft and asks you to record it.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory and read the files there.

## Steps

1. **Orient and scope.** Run `deccy status` and `deccy validate` to know graph health. Clarify what to review:
   - the whole graph;
   - one decision and its upstream/downstream closure;
   - changes between a base and now (`deccy diff` / VCS);
   - a draft proposal (from the conversation or a draft store/branch).
   Review only what was asked; say what scope you covered.
2. **Gather (read-only).**
   - `deccy list` for the node inventory and project `type` vocabulary.
   - `deccy show <id>` and `deccy show <id> --rationale` for decisions/connectors in scope.
   - `deccy show` on connectors touching those decisions to recover edges (`tail`/`head`).
   - `deccy explain <path>` for ownership questions.
   - For changes: `deccy diff` (VCS revision → worktree), `deccy diff --from <rev>` or `deccy diff <base-store> <other-store>`; note added/removed/changed nodes, claim/pin changes, and impact (`stale`, `dangling`, `collision`, `cycle`, `orphan` introduced/resolved).
   - Do not write anything; these commands are read-only.
3. **Present in plain language.** Organize around decisions, not raw JSON:
   - **Decisions**: title `[type]` (id short) — the commitment in one line; why (rationale summary); owned files; how it is evaluated.
   - **Structure**: the hierarchy/edges `{tails} -> {heads}`; alternatives or open questions if reviewing a draft.
   - **Changes** (if diffing): what was added/changed/removed, claim and pin changes, and the impact on the graph.
   - **Health**: `validate` problems; `status` work items — drift, stale pins, orphans, missing rationales — with their next step.
   - **Assessment**: what is clear and verified, what is weak or missing (unevaluated dependency, stale check, orphan, missing rationale, vague decision), and what needs the developer's decision.
4. **Draft presentation (if reviewing a draft).** Show the draft card (template in `iterative-refinement.md`), the base it builds on, any alternatives, and what accepting would change downstream (claims, stale connectors, implementation work). Ask: accept, modify, or reject? Do not record or accept on the developer's behalf.
   - On accept, route to `deccy-expand`/`deccy-evaluate`/`deccy-implement` to record and apply what was accepted.
   - On modify, apply feedback at the appropriate level and re-present the changed parts.
5. **Report and stop.** End with the developer's required verdict or choice, not a claimed approval. If the developer gives feedback that changes decisions, route to the right skill; if they want to fix graph health, route to `deccy-sync`.

## Rules

- Read-only: no `new`, `describe`, `rationale`, `claim`, `link`, or `remove` in this skill. Use the other skills to write.
- Do not dump raw records as the review; synthesize and cite ids/paths so the developer can drill in.
- Never say a decision is accepted, approved, or passed unless the developer said so.
- Report what you did not verify (for example, a check you did not run).

## Done when

- The developer can see what is decided, why, what implements it, how it is verified, and what needs their call.
- Any diff/draft impact and graph health are stated.
- No files were changed by this skill.

## Stop and ask when

- The store is missing (`deccy-init`) or structurally broken (`deccy-sync` first if the developer wants it fixed).
- The review scope is ambiguous and the graph is large — ask which decision or change to focus on.
- The developer asks you to accept or record as part of the review — route to the appropriate write skill and follow its draft/confirmation rules.
