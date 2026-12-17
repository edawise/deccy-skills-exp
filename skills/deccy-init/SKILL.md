---
name: deccy-init
description: "Set up a deccy decision graph in a repository: initialize .deccy, adopt an existing codebase or docs into a first set of decisions and evaluations, and wire agent instructions to read the graph. Use when there is no .deccy store yet, when asked to set up or initialize deccy, or when bringing an existing project under deccy."
---

# deccy init and adopt

Set up the store and, if the project already exists, seed it with the decisions the developer actually confirms. Keep the first seed small: a few high-level decisions and the evaluations that connect them are enough to start the iterative loop.

## Read first

From the installed skill set, read `../deccy-core/references/model.md`, `../deccy-core/references/cli.md`, and `../deccy-core/references/iterative-refinement.md`. If that path is not next to this skill, locate the `deccy-core` skill directory from your skill list and read the files there.

## Steps

1. **Check the CLI.** Run `command -v deccy` and `deccy init --help`. This skill set targets `deccy-cli-exp`, which stores `.deccy/format`, `.deccy/nodes/`, and `.deccy/rationale/`. If `deccy` is missing or does not accept this interface, stop and tell the developer how to install it (for example `cargo install --path <deccy-cli-exp checkout>` or a release binary). Do not hand-create `.deccy/` files.
2. **Find the repository root.** Use the top level reported by `jj` or `git` when present, or ask the developer. Work there; the store lives at `<root>/.deccy/`.
3. **Check for an existing store.** If `.deccy/` exists, do not run `deccy init` again. Run `deccy status` and `deccy validate`.
   - Structural problems (`validate` exits 1): route to `deccy-sync` first.
   - Empty graph: continue with adoption below.
   - Non-empty graph: ask what the developer wants (seed more decisions, review, repair) and route to `deccy-expand`, `deccy-review`, or `deccy-sync`.
4. **Initialize if needed.** Run `deccy init` from the repository root. It creates the store and prints the VCS it sees (`jj`, `git`, or `none`). `deccy` never commits, branches, or stages; do not run VCS writes on its behalf.
5. **Survey the project for adoption.** Read the README, existing docs/specs/ADRs, `AGENTS.md`/`CLAUDE.md`, build files, directory layout, and tests. Look for decisions that are already made and evidenced:
   - architecture and boundaries, data formats and invariants, key contracts/APIs, build/test/release rules, external constraints.
   - Avoid recording implementation trivia or decisions the project has not made. Do not infer past decisions and present them as fact: ask.
   - Note which existing files evidence each decision and which existing tests/checks could serve as evaluations.
   - You can use `deccy explain <path>` to confirm a path is unclaimed (the store is empty at first, but this matters when re-seeding).
6. **Draft the seed.** Present a small draft card (template in `iterative-refinement.md`) with, for each proposed node:
   - decisions: one-line title, free-form type from the project's vocabulary, draft rationale, proposed claim files;
   - connectors/evaluations: `{tail} -> {head}`, what check verifies it (existing test or review criteria), claimed check files, rationale.
   Ask which to record; split or drop anything the developer does not confirm. A single confirmed decision is fine — do not invent a second node just to avoid an orphan; report the orphan as a work item instead.
7. **Record accepted decisions.** For each accepted decision, create it with a rationale:

   ```sh
   deccy --json new --kind decision --type <type> --title "<one line>" \
     --claim <existing-file>... --rationale - <<'EOF'
   <why this decision is the way it is now>
   EOF
   ```

   Capture the returned `id`. Use `--create` only for empty files the developer agrees to create now (parent directories must exist). Do not claim generated files, lockfiles, or files owned by another node; if a needed path is already claimed, resolve ownership first.
8. **Record accepted connectors.** After the decisions exist, wire each dependency/evaluation:

   ```sh
   deccy --json new --kind connector --type <check-type> --title "<one line>" \
     --tail <premise-id>... --head <result-id>... \
     --claim <check-file>... --rationale - <<'EOF'
   <what this check verifies, against which premises, and why it is sufficient>
   EOF
   ```

   A connector with filled ends and no claims is a valid declared dependency whose check has not been written yet; say so and leave it for `deccy-evaluate`. Do not create empty-ended connectors unless the developer wants a skeleton; they count as orphans until linked.
9. **Wire agent instructions (optional, ask first).** Read `references/agents-block.md` from this skill. Offer to add the marked block to the project's instruction file (`AGENTS.md`, `CLAUDE.md`, or equivalent) so agents read the graph before changing code. Keep existing content; update inside the `deccy-skills` markers if the block already exists; never duplicate it. If the project uses another rules system, adapt the placement but keep the content accurate.
10. **Verify and report.** Run `deccy validate` (must report 0 problems) and `deccy status`. Report:
    - the store location and VCS seen;
    - nodes created (ids, titles), files claimed, evaluations wired;
    - any remaining `status` work items (`orphans`, `no-rationale`, `stale`, ...) and the next step (`deccy-expand`, `deccy-evaluate`, `deccy-implement`);
    - whether the instruction block was added.

Also suggest (do not apply without agreement) the `.gitattributes` line `.deccy/nodes/*.json text eol=lf`.

## Rules

- Record only decisions the developer confirmed. Evidence from code/docs is a prompt for the conversation, not permission to write the developer's rationale.
- Keep the seed small and connected; one node is one commitment.
- Never move or delete existing documentation as part of adoption unless the developer explicitly asks; linking or pointing is enough.
- Mutate the graph only through `deccy`; never hand-edit `.deccy/`.

## Done when

- `.deccy/` exists and `deccy validate` reports 0 problems.
- Accepted seed decisions are recorded with rationales and linked by connectors where applicable; the report lists any orphans and open questions.
- The developer has the instruction block if they wanted it, and knows the next step in the loop.

## Stop and ask when

- `deccy` is missing or is a different CLI than `deccy-cli-exp`.
- An existing store has structural faults (route to `deccy-sync` first).
- The developer asks to record a decision they did not make or confirm.
- Existing docs and code disagree about what was decided.
- Recording a seed would require a claim collision, or moving/deleting existing docs.
