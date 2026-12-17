---
name: deccy-core
description: "Shared model, invariants, and CLI map for working with a deccy decision graph (.deccy/ store) using deccy-cli-exp. Load this before creating, refining, evaluating, implementing, reviewing, or repairing deccy decisions."
---

# deccy core

`deccy` keeps a project's decisions as a graph of plain files in `.deccy/` at the repository root. Decisions and connectors (evaluations) are nodes; a node's rationale says why, its claims say which files it owns, and a connector pins the versions it was verified against.

Read these three reference files from this skill's directory before acting:

- `references/model.md` — decisions, connectors/evaluations, rationale, claims, digests, staleness, drafts.
- `references/cli.md` — verified commands for `deccy-cli-exp`, with long flags and gotchas.
- `references/iterative-refinement.md` — the drafting and refinement protocol shared by all deccy skills.

## Route the request

| Situation | Skill |
| :--- | :--- |
| No `.deccy/` store yet; setting up deccy; adopting an existing project | `deccy-init` |
| A decision is too coarse, vague, or needs planning, splitting, or refinement | `deccy-expand` |
| A check/evaluation is needed; a connector's check file must be written; a connector is stale | `deccy-evaluate` |
| Implement an accepted decision in code; apply a decision to its claimed files | `deccy-implement` |
| `deccy status` or `deccy validate` reports drift, stale pins, orphans, missing rationales, or structural faults | `deccy-sync` |
| Explain, review, show, or diff a graph, draft, or decision for the developer | `deccy-review` |

If the request spans steps, use the loop: orient → expand → evaluate → implement → sync → review. Do one small round at a time.

## Orient before touching anything

Run from the repository root that holds `.deccy/`:

```sh
deccy status        # work items and structural problems; always exits 0
deccy validate      # structural faults; exits 1 when problems > 0
deccy list          # id  kind  type  digest8  title
deccy show <id>     # one node's record
deccy show <id> --rationale
```

- If `.deccy/` is missing, stop and use `deccy-init`.
- If `deccy` is missing or does not accept this interface (`deccy init`, `deccy status`, `deccy new --kind`), this skill set does not match the CLI: stop and tell the developer it targets `deccy-cli-exp`.
- Structural faults (`broken`, `conflicted`, `collision`, `dangling`, `cycle`, `unpinned`, `missing-claims`, `missing-rationales`) block semantic work: route to `deccy-sync` first.
- `deccy status` always exits 0. Do not treat exit 0 as a clean graph; read the counts and detail lines.

## Rules that never bend

1. **Mutate the graph only through `deccy` verbs.** Never hand-edit `.deccy/nodes/*.json` or rationale files; the CLI owns canonical JSON, digests, and atomic writes. Reading them is fine.
2. **One node, one unit.** A decision is one commitment with a rationale; a connector is one dependency/evaluation between sets of nodes. Split anything carrying two decisions.
3. **Every node gets a rationale.** Write it with `--rationale -` at creation or `deccy rationale <id> --file -`. Rationale says why the current version is this way; no plans, changelogs, or pass/fail verdicts.
4. **Connect every decision.** Each decision should be named by at least one connector (in a `tail` or `head`), and each connector should have meaningful ends; empty-ended connectors are unfinished drafts. Every decision dependency belongs to a connector that evaluates the dependent against its premises.
5. **Evaluations are connectors.** Tail = premises/dependencies (AND-set), head = the node(s) verified as a unit (AND-set). The connector's type, title, rationale, and claimed files define the check; never store its verdict. Repin (`deccy link --repin`) only after verifying the check holds at the new versions.
6. **Claims are exclusive whole-file ownership.** Check `deccy explain <path>` before touching a file; do not claim or edit a file owned by another node without resolving ownership (release/transfer or change that node). `deccy remove` deletes claimed files — release first to keep them.
7. **Use long flags.** Short flags collide between verbs: `-T` is `--title` on `new`/`describe` but `--tail` on `link`; `-r` is `--rationale` on `new` but `--repin` on `link`.
8. **Never invent a decision or rationale.** The developer owns intent. Present drafts and ask; in headless runs state assumptions and leave blockers instead of fabricating commitments.
9. **Modify at the appropriate level.** Change the decision that is wrong (title/type/rationale/claims) and let stale pins mark downstream work; do not patch many files to dodge a wrong decision.
10. **No verdicts or drafts in the graph fields.** Drafts live in the conversation, a VCS branch, or a copied store compared with `deccy diff`. Run outputs and evidence are reported in the session, not stored in nodes.

## Loop at a glance

1. **Orient**: `deccy status` / `validate` / `list`; read the decisions in scope and their rationales.
2. **Expand** (`deccy-expand`): refine one decision into smaller decisions and evaluations with the developer; record accepted parts.
3. **Evaluate** (`deccy-evaluate`): define the check for each dependency as a connector; run it and report evidence.
4. **Implement** (`deccy-implement`): write the claimed files for a leaf decision; refresh claims; verify and repin affected evaluations.
5. **Sync** (`deccy-sync`): clear drift, stale pins, orphans, rationale gaps, and structural faults.
6. **Review** (`deccy-review`): show the developer what is decided, why, and how it is verified; ask for their verdict.

Repeat until the developer accepts the result. Stop at a clean state: `deccy validate` reports 0 problems, and `deccy status` work items are resolved or explicitly reported.

## Done when

- The requested decision/evaluation work is recorded, connected, and rationalized.
- `deccy validate` exits 0 (no structural problems).
- `deccy status` shows no unexplained `orphans` or `no-rationale` on touched nodes; any `drift`/`stale` is reported with its next step.
- Any check run is reported as command plus evidence; nothing is called accepted or passed on the developer's behalf.
