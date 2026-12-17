---
name: deccy-sync
description: "Triage and repair a deccy decision graph: read deccy status and validate, distinguish drift and stale pins from structural faults, update the right decision, refresh claims, and re-pin evaluations. Use when deccy status reports work, after a code change or merge, or when validate fails."
---

# deccy sync

Keep the graph healthy and truthful after code changes, decision refinements, or merges. Fix structural faults first, then triage work items (`drift`, `stale`, `no-rationale`, `orphans`) by updating the right decision and re-verifying checks. Never repin blindly.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory and read the files there.

## Steps

1. **Read the graph's health.** From the repository root run:

   ```sh
   deccy status --json
   deccy validate --json
   ```

   `status` always exits 0; read the counts and detail lines. `validate` exits 1 on structural problems. Separate the two: structural faults block semantic work; `drift`, `stale`, `orphans`, and `no-rationale` are work items.

2. **Fix structural faults first.** These are `validate` failures (also shown by `status`): `broken`, `conflicted`, `collision`, `dangling`, `cycle`, `unpinned`, `missing-claims`, `missing-rationales`.

   - **broken / invalid node file**: inspect `deccy status` / `deccy validate` evidence and the node file. Do not hand-edit record JSON to guess canonical form; restore from VCS if available, or report the exact problem to the developer. If the CLI cannot load the graph, stop here.
   - **conflicted node**: a VCS conflict in `.deccy/nodes/`. Resolve it with the developer in VCS (deccy never writes VCS), then re-run `validate`.
   - **collision**: two nodes claim the same path. `deccy explain <path>` shows the owner(s); decide with the developer which decision owns it, then `deccy claim <wrong-node> --release <path>` (release keeps the file), or merge the decisions. Do not delete files.
   - **dangling**: a connector pins a missing node id. Use `deccy link <connector> --tail ... --head ...` / `--clear tail|head` to repair its ends, or remove the obsolete connector with `deccy remove <connector>` only with the developer's consent.
   - **unpinned**: a hand-edited `"at": "current"` pin. Fix by re-linking the end (`deccy link <connector> --tail ... --head ...`) or verifying and repinning (`--repin`) — not by hand-editing the record.
   - **cycle**: connector ends form a directed cycle. Break it by replacing the offending end with `deccy link ... --tail/--head` or clearing it with the developer's agreement; re-check the direction: `tail` premises point to `head` results.
   - **missing-claims**: a claimed file is gone or no longer a regular file. Restore it from VCS/history, recreate it deliberately with the decision owner, or release the claim (`deccy claim <id> --release <path>`) if the decision no longer owns it. Do not release just to silence the error without checking the decision.
   - **missing-rationales**: a record points to a missing rationale file. Rewrite the rationale with the developer (`deccy rationale <id> --file -`) or re-point to an existing file inside `rationale/` (`deccy rationale <id> --path rationale/<name>`). Do not invent the developer's rationale; ask.

   Re-run `deccy validate` until it reports 0 problems. Do not proceed to semantic work while structural faults remain.

3. **Triage drift.** Each `drift <path> expected <a> has <b>` line means a claimed file changed on disk since its snapshot.
   - `deccy explain <path>` gives the owning node. Read the node record and rationale, and inspect the file's change (VCS diff and/or the file itself).
   - Decide with the developer: the code moved on purpose and the decision is still true → refresh when settled (`deccy claim <id> --refresh`); the code moved away from the decision or outgrew it → modify the decision at the appropriate level (`deccy describe`/`rationale`) or expand it (`deccy-expand`), and fix or re-decide the code; the change was a mistake → revert it (with developer agreement).
   - Refreshing claims changes the node digest, so connectors pinning that node become stale. Handle those next.
4. **Triage stale pins.** For each stale connector and end (`connector <id>`, `tail|head <target> expects <a> has <b>`):
   - Read `deccy show <connector>`, its rationale, and the target node's current record/rationale. Understand what changed using `deccy diff` or VCS.
   - Re-run or re-check the evaluation against the current versions (see `deccy-evaluate`). Only if it holds, `deccy link <connector> --repin`.
   - If it does not hold: the head implementation may be wrong (`deccy-implement`), the decision may need changing (`deccy-expand`), or the check itself is outdated (`deccy-evaluate`). Never repin to clear a stale line without verifying.
5. **Triage no-rationale.** For every `no-rationale <id>`: read the node and its context, ask the developer why the current version is the way it is, and write a short current rationale: `deccy rationale <id> --file -`. If the why cannot be established, report it as an open item rather than inventing one.
6. **Triage orphans.**
   - A decision named by no connector: connect it into the graph with an evaluation/dependency (`deccy-expand`/`deccy-evaluate`), or if it is obsolete, release its claims and remove it with the developer's consent.
   - A connector with both ends empty: complete its `tail`/`head` with `deccy link`, or remove the skeleton if it is dead.
   - `deccy remove` deletes claimed files and rationale; release claims first if any file must stay.
7. **Re-check and report.** Run `deccy validate` and `deccy status` again. Iterate until `validate` reports 0 problems and every work item is either resolved or explicitly reported to the developer with options. In the report separate:
   - structural faults fixed;
   - per-drift resolution and per-stale verification (what check ran, result, whether repinned);
   - rationales written or outstanding;
   - remaining work items and why they remain.

## Rules

- Structural faults before semantic work.
- Verify before repinning; `--repin` is an attestation, not a cleanup command.
- Modify decisions at the appropriate level, not scattered code; do not hand-edit `.deccy/` records or rationale bytes.
- Never remove nodes or release claims merely to make `status`/`validate` green; ask when the right resolution is unclear.
- No verdicts or changelogs in rationales; evidence stays in the report.

## Done when

- `deccy validate` reports 0 problems.
- Every `status` work item is resolved or listed with a concrete next step and owner.
- Any repin was preceded by a verification recorded in the report.

## Stop and ask when

- `deccy` is missing/not `deccy-cli-exp`, or the store cannot be read.
- A structural fault can only be fixed by a decision only the developer can make (which node owns a file, whether a node is obsolete, what a missing rationale should say).
- Resolving drift or staleness would change behavior the developer has not agreed to change.
- A VCS merge/conflict is involved: deccy is read-only on VCS; the developer resolves VCS.
