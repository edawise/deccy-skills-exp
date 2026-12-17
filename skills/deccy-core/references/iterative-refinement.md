# Iterative refinement protocol

This is the shared method for the deccy skills. It turns "implement decisions" into small, reviewable rounds between agent and developer.

## Principles

1. **One unit at a time.** A refinement round works on one decision or one evaluation. Do not batch-expand a whole system unprompted.
2. **Draft before commit.** Present the proposed decision/evaluation set to the developer before writing it, unless they explicitly gave a go-ahead or the change is a mechanical correction they asked for. A draft may be read now or later; keep it available (conversation history, a named draft card, a VCS branch, or a copied store compared with `deccy diff`).
3. **The developer owns intent.** The agent expands, implements, verifies, and reports. Never invent a rationale or record a decision in the developer's name that they did not make. When adopting existing code or docs, only record decisions evidenced and confirmed by the developer.
4. **Modify at the appropriate level.** If feedback changes what or why, change the decision node and let stale connectors point to downstream work. Do not patch many files to route around a wrong decision. If feedback is about how a settled leaf is implemented, change the leaf's code/claim.
5. **Rationale last, and current.** In implementation, write the rationale to describe the settled behavior; before that the node's rationale is a draft/proposal. A rationale is why the current version is the way it is now: constraints, tradeoffs, rejected alternatives, why the check is sufficient. No changelogs, no plans, no verdicts.
6. **Evidence stays outside the graph.** Runs produce logs and results in the session, CI, or report. A connector says what is checked and why; never "passed" or "failed".
7. **Nothing hidden.** If a needed decision is missing, stop and expand it instead of smuggling the choice into code or a check. If a check is wrong, route to evaluation authoring instead of weakening it to pass.

## Draft card

Use a compact form like this when proposing work to the developer:

```text
Draft <name> (builds on: <decision id | draft>)
Decision D1 [<type>] <one-line statement>
  Why: <one or two sentences>
  Claims: <path>, <path>
  Evaluated by: E1
Decision D2 [<type>] ...
Connector E1 [<check type>]
  {tail: D1, ...} -> {head: D2, ...}
  Check: <what it verifies and how it runs>
  Claims: <check/test path>
  Why: <why this check is sufficient and fair>
Open questions: ...
Not decided here: ...
```

Show alternatives side by side when there is a real fork:

```text
Alternative A (base <id>) ...
Alternative B (base <id>) ...
```

Both alternatives build on the same base and neither builds on the other. Only record the chosen one unless the developer asks to keep others (on separate VCS branches or store snapshots). To compare a draft store with the current store, use `deccy diff <base-store> <draft-store>`.

## Refining a decision (expand)

1. **Frame.** Restate the decision in scope (id and one line) and the feedback/question that prompted the round. If it is new, write the top decision together with the developer first.
2. **Read.** `deccy show <id>`, `deccy show <id> --rationale`, its claimed files, incident connectors (where it appears in `tail`/`head`), and any child decisions. Read existing code/tests only enough to know what is settled versus open. Check project vocabulary with `deccy list`.
3. **Choose the smallest move.**
   - **Clarify**: the decision exists but is vague → tighten title, type, rationale, or claims.
   - **Split forward**: expand into 2–5 child decisions (concrete commitments) and evaluation connectors from parent/premise tails to child heads.
   - **Add premises**: a sibling spec/fixture decision the children depend on; connect it into the relevant tail.
   - **Alternative**: when a choice belongs to the developer, offer 2–3 draft alternatives rather than silently choosing.
4. **Propose.** Use the draft card. Name the files each decision would claim (existing or to be created) and how each dependency will be evaluated. Ask focused questions; give a recommendation; say what is uncertain.
5. **Iterate.** Apply the developer's feedback at the right level; re-show only what changed. When accepted, record accepted nodes immediately (see `cli.md`), then re-run `deccy validate` and `deccy status`.
6. **Stop expanding** a branch when leaves are:
   - one commitment each, concrete enough to implement;
   - mapped to exclusive whole-file claims (or a check file for a connector);
   - evaluated against their dependencies by connectors whose check is defined (a runnable test or clear review criteria);
   - rationalized, with no open question blocking implementation.

   Finer than that is implementation detail inside the leaf.

## Refining an evaluation

- Tail = premises/dependencies (including specs and decided fixtures); head = the decision(s) verified as a unit; check files belong to the connector.
- Make the check able to go red for a plausible wrong implementation; check the joint property, not just presence. For an evaluation of an evaluation, put a connector in `tail`/`head` and verify adequacy or coverage, not pass/fail.
- When a connector is stale, read what changed (`deccy diff` / VCS) and re-verify before `--repin`. If the check no longer fits, revise the evaluation or the head implementation first.

## Implementing

- Work one leaf at a time. Edit only files owned by the decision being implemented, or check files owned by a connector whose check you are intentionally writing. `deccy explain <path>` tells you the owner.
- Write code faithful to the decision and its premises. If you find a missing decision, stop and expand.
- Run the evaluations covering the decision; report command and result. Then refresh claims (`deccy claim <id> --refresh`), verify affected connectors, repin them (`deccy link <connector> --repin`), and run `deccy validate`.
- If developer feedback changes intent, update the decision node at the appropriate level and handle the stale downstream through sync/evaluate/implement rather than hand-editing downstream code to match.

## Review and acceptance

- Present decisions in plain language (statement, why, claims, evaluations), not raw JSON dumps. Include graph health and anything you would not sign off on.
- Ask the developer for the verdict in their own words. Never mark a decision accepted, passed, or reviewed on their behalf.
- If they say not now, keep the draft available and stop at a clean state (validate passing, work items reported).

## Headless or non-interactive runs

When no developer can answer: make the smallest reversible move; state assumptions; do not invent rationales or record decisions the evidence does not support; leave open questions as explicit blockers in the final message. Do not leave a half-linked connector or an unrecorded claim.
