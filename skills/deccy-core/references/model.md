# The deccy model

`deccy` stores a project's decision graph as plain files in `.deccy/` at the repository root. Nothing else is authoritative: if the graph and the prose or code disagree, the graph is the record and the discrepancy is work (`drift`, `stale`, or a missing/incorrect decision).

## Store

- `.deccy/format` — `deccy-cli-exp 1`; the CLI target.
- `.deccy/nodes/<id>.json` — one node per file, pretty JSON. Never hand-edit; every write preserves canonical JSON, digests, and rationale publication order.
- `.deccy/rationale/...` — prose files referenced by each node's `rationale`; default `rationale/<id>.md`.
- IDs are 128-bit, 32 reverse-hex characters (`k..z`). Any unique prefix of 8+ characters works where an ID is expected. IDs are identity across edits; digests are versions.

## Two kinds of node

### Decision

A **decision** is a unit commitment: one thing that is decided, with a rationale. It may take any digital form — prose, an EARS requirement, a schema, an interface choice, a code function. `type` is a free-form, project-local label; `deccy` does not restrict the vocabulary. A decision has `title`, `type`, `rationale`, and `claims`; never `head` or `tail`.

### Connector (evaluation)

A **connector** is a hyperedge that is also a node. It records a dependency between two sets of nodes, along with the check/evaluation that evaluates the head against the tail:

```
{ A, B } -> { C, D }    means C and D together satisfy A and B together.
```

- Both `tail` and `head` are AND-sets, not OR. The head is evaluated as a single unit against the conjunction of the tail.
- Every end element is a **pin**: `{ "id": <node id>, "at": <target digest at link time> }`.
- The connector *is* the evaluation. There is no separate evaluation kind. Its `type` names the check form (`test`, `review-criteria`, `ears`, `schema-validate`, ...), its rationale says what property is verified and why the check is sufficient, and its claimed files can hold tests, harnesses, or check criteria.
- Put specs and decided fixtures in the `tail` (the implementation depends on them); put harness code and check files in the connector's `claims`; the compiler/test runner belongs to the environment.
- "Every decision is evaluated against the decisions it depends on." So a connector's `tail` holds premises/dependencies and its `head` holds the result that must satisfy them.
- "Evaluations can also be evaluated." A connector may appear in the `tail` or `head` of another connector to check the adequacy or coverage of a check. It never stores whether anything passed.
- A connector with both ends empty is a skeleton/draft and counts as an `orphan` until completed. A connector with filled ends and no claims is a declared dependency whose check has not been written yet.

## Rationale tells why; the graph tells what

A **rationale** is the justification attached to a decision or connector. It always describes why the *current* version of the node is the way it is now: constraints, tradeoffs, alternatives rejected, why the check is sufficient. It is not a changelog, a plan, or a place for test verdicts. Every node should have one; `no-rationale` is a `status` work item. `deccy rationale <id> --file -` changes the node digest.

## Claims and ownership

`claims` maps whole-file, repo-relative paths to the BLAKE3 digest of the file when claimed.

- **Exclusive:** a path can be owned by one node; two claims are a `collision` (validate fails).
- **Whole regular files only:** no directories, symlinks, paths outside the repository, or paths inside `.deccy/`. Parent directories must exist for `--create`.
- Ownership, not attachment: `deccy remove` deletes every claimed file. Release first (`deccy claim <id> --release <path>`) to keep a file.
- Implementation code is claimed by the decision it implements. Check/test files are usually claimed by the connector/evaluation that runs them. Upstream specs/fixtures belong to decisions in the `tail`.
- Editing a claimed file on disk causes **drift** — a `status` work item, not a validate error — until `deccy claim <id> --refresh` re-snapshots it.

## Digests, pins, and staleness

- A node digest is BLAKE3 over the canonical record JSON plus the rationale bytes. Editing title, type, rationale, claims, or pins changes the digest.
- Connector pins snapshot the targets' digests. When a target changes, the connector is **stale** in `status` (not a validate error). Re-pin only after verifying the check still holds at the new versions: `deccy link <connector> --repin`. Repinning without verifying asserts something that was not checked.
- **Drift** = code moved from its claim snapshot. **Stale** = a dependency moved from its evaluation snapshot.
- **Structural problems** (`deccy validate`, exit 1): `broken`, `conflicted`, `collision`, `dangling`, `cycle`, `unpinned`, `missing-claims`, `missing-rationales`. Fix these before semantic work.
- `deccy diff` compares graph states node by node and reports impact (`stale`, `dangling`, `collision`, `cycle`, `orphan` introduced and resolved).

## Drafts, alternatives, and runs

The bootstrap CLI has no draft object and no verdict storage. The skills model them this way:

- A **draft** is a proposed set of decisions and evaluations shown to the developer before it is written, or kept on a VCS branch / copied store snapshot. As soon as a draft exists the developer can look at it; it stays available until they choose to look.
- A later draft **builds on** an earlier draft; two drafts are **alternatives** if both build on the same earlier draft and neither builds on the other. Keep alternatives separate (conversation, VCS branch, or copied `.deccy/` store compared with `deccy diff`) and record only what the developer chooses.
- A **run** is applying an evaluation's check to a graph snapshot in an external environment. Its byproducts and verdicts are ephemeral (session report, CI, logs); the graph stores only the check definition and its rationale.
- **Modification at the appropriate level:** if what or why changes, change that decision node at its level, not dozens of downstream files. Downstream connectors become stale and mark the work to redo. If only an implementation detail of a settled leaf changes, change the leaf's code/claim.

## Invariants from deccy's intent

- Engineering is decision-making; the developer's contribution is the decisions themselves.
- A decision is a unit commitment with a rationale.
- Dependencies between decisions are many-to-many, expressed through connectors.
- Every decision is evaluated against the decisions it depends on; evaluations can be evaluated.
- Agents expand decisions at the granularity of a single decision or a single evaluation.
- The developer can modify any decision at the appropriate level. If a decision affects a lot of code, the developer changes the decision, not all that code.
