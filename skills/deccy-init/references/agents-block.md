<!-- deccy-skills:begin -->
## Decisions (deccy)

This repository tracks its decisions in `.deccy/` at the root (decisions, connectors/evaluations, rationales, and file claims).

- Before changing code, read the relevant decisions: `deccy list`, `deccy show <id>`, `deccy show <id> --rationale`, and use `deccy explain <path>` to find the node that owns a file.
- Check `deccy status` and `deccy validate` before and after changes.
- Use the deccy skills for the loop: `deccy-init`, `deccy-expand`, `deccy-evaluate`, `deccy-implement`, `deccy-sync`, `deccy-review` (with `deccy-core` as the shared model). If skills are not installed, follow the same loop and record/update decisions with the `deccy` CLI; never hand-edit `.deccy/` files.
- Do not change behavior outside the decisions that own it; if a decision is missing or wrong, change or refine the decision and let stale connectors show the downstream work.
- Mutate the graph only with `deccy` verbs. Report check evidence in the conversation; do not store pass/fail verdicts in the graph.
<!-- deccy-skills:end -->
