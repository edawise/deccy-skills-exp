---
name: deccy-evaluate
description: "Author, run, and re-pin deccy connector evaluations. Use when a decision needs a check against its dependencies, when a connector's check file or review criteria must be written, when a connector is stale and needs verification, or when evaluating an evaluation in deccy."
---

# deccy evaluate

A connector is the evaluation. Define what is checked, against which premises, with a check that can actually fail; run it and report evidence; repin only after verifying it against the current versions. Verdicts never go into the graph.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory and read the files there.

## Steps

1. **Orient.** Run `deccy status` and `deccy validate`. If structural faults exist, route to `deccy-sync` first. For the connector in scope, read `deccy show <connector>`, `deccy show <connector> --rationale`, and `deccy show` on every endpoint. Check existing connectors with `deccy list` so you refine rather than duplicate one.
2. **Decide what is evaluated.**
   - For a new evaluation: choose the premises in `tail` (the decisions, specs, or fixtures the result depends on) and the decision(s) in `head` that must satisfy them as a unit. Both ends are AND-sets: `{A, B} -> {C, D}` asserts C and D together satisfy A and B together. If only one decision is involved, that is fine. Do not put the check specification only in the head if the head depends on it — put specs and decided fixtures in the tail.
   - For a stale connector: `deccy status` shows which end and target moved (`expects` vs `has`). Use `deccy diff` or VCS to see what changed in the target(s); understand whether the check still applies before touching anything.
3. **Design the check.**
   - Pick `type` from the project's vocabulary (`deccy list`): for example `test`, `review-criteria`, `ears`, or a project-specific label. Do not invent a new type if an existing one fits.
   - Write the rationale as the check definition: what property is verified, against which premises, how it is run/judged, and why it is sufficient and fair. For a review-criteria connector, list concrete criteria in the rationale or a claimed criteria file.
   - For a runnable check, put the test/script/criteria file in the connector's claims (`--claim`, `deccy claim`). Check files are usually owned by the connector, not the implementation decision. Respect exclusive ownership: `deccy explain <path>` before claiming; if a test file is owned elsewhere, coordinate or choose a new file rather than stealing it.
   - Make it able to fail: a plausible wrong implementation should go red. Check the joint property, not just file existence. If evaluating a check (an evaluation of an evaluation), put the other connector in `tail`/`head` and verify its adequacy/coverage, not whether it passed.
   - Never write a verdict into a title, rationale, or node field. Evidence belongs in the session report or CI.
4. **Record or update the connector.**
   - New connector:

     ```sh
     deccy --json new --kind connector --type <check-type> --title "<one line>" \
       --tail <premise-id>... --head <result-id>... \
       --claim <check-file>... --rationale - <<'EOF'
     <what this check verifies, against which premises, and why it is sufficient>
     EOF
     ```

     `--create` is available on `new` for absent claim files (parent directories must exist).
   - Update title/type: `deccy describe <connector> --title ... --type ...`
   - Update rationale: `deccy rationale <connector> --file -` (or `--path` to an existing file inside `.deccy/rationale/`)
   - Add/refresh/release check files: `deccy claim <connector> <path> [--refresh]` / `--release <path>`
   - Replace ends: `deccy link <connector> --tail <id>... --head <id>...`; clear an end with `--clear tail` / `--clear head`. Both ends empty is an orphan; finish or remove it.
   - If you need a connector before its decisions exist, create a skeleton with `deccy new --kind connector ...`, then fill ends with `deccy link`; do not leave it empty at the end of the session.
5. **Run the evaluation.** Execute the check in the repository (test command, script, or a careful criteria review by the agent/developer). Capture the exact command and result to report to the developer. If it fails, report the evidence and route:
   - implementation wrong → `deccy-implement`;
   - check wrong, too weak, or ambiguous → revise the evaluation with the developer;
   - premise/decision wrong → `deccy-expand` or modify the decision at the appropriate level.
   Do not weaken a check to make it pass, and do not edit another node's claimed files.
6. **Repin only after verification.**
   ```sh
   deccy link <connector> --repin
   ```
   Repinning asserts the check holds at the endpoints' current digests. Never repin blindly because `status` shows stale. If the check is red or the endpoints must change, do not repin.
7. **Close the loop.** Run `deccy validate` (0 problems) and `deccy status`. Report the connector id, endpoints, check command and result, what was repinned or left stale, and any remaining work.

## Rules

- Tail and head are conjunction sets; check the head against the joint tail.
- The graph records the check, never its pass/fail verdict.
- Verify before `--repin`; repinning without verification is false attestation.
- Check files belong to the connector unless the decision's vocabulary says otherwise; never steal another node's claim.
- Evaluations can be evaluated; use a connector in `tail`/`head` for adequacy, not a verdict.

## Done when

- The evaluation connector exists or is updated with rationale and (where runnable) a check file.
- The check was run when runnable, with the command and result reported.
- Stale connectors in scope were either verified and repinned or reported with the reason they were not.
- `deccy validate` passes and no orphan connector was left behind.

## Stop and ask when

- The store is missing (`deccy-init`) or structurally broken (`deccy-sync`).
- The premises or head decision is missing/unclear — record/refine the decision first (`deccy-expand`).
- The check file path is claimed by another node.
- A stale connector's target changed in a way the developer must rule on (is the new decision still intended?).
