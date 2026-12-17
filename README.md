# deccy skills

Portable agent skills for `deccy`: a decision-management framework where a project's decisions, the rationale behind them, the files they own, and the checks that evaluate them are kept in a plain-file graph under `.deccy/`.

These skills teach an agent to work through the graph with a developer **through iterative refinement**:

1. turn intent into decisions,
2. expand a decision into finer decisions and evaluations one round at a time,
3. implement each leaf in the files it owns,
4. verify and sync drift, stale pins, and rationales,
5. show the developer what is decided and why before anything is accepted.

They are plain `SKILL.md` directories and work in any harness that loads Agent Skills (Claude Code, Codex, Cursor, GitHub Copilot, Antigravity, Pi, OpenCode, and others). There is no new runtime: `deccy` does the graph work, and the skills encode the method.

## Requirements

- The `deccy` CLI from **`deccy-cli-exp`** on `PATH` (the `.deccy/` store interface: `deccy init`, `new`, `show`, `list`, `describe`, `rationale`, `claim`, `link`, `remove`, `status`, `validate`, `explain`, `hash`, `diff`). It is not the CLI that keeps `nodes/` at the repository root and uses `deccy log` / `deccy record`.
- `bash` for `install.sh` (macOS/Linux).
- The skills themselves have no network or Python/Node dependency.

Check your CLI:

```sh
command -v deccy
deccy init --help     # should describe creating .deccy/
deccy status          # in a repository with .deccy/
```

## Skills

| Skill | Use when |
| :--- | :--- |
| `deccy-core` | Shared model, invariants, CLI map, and refinement protocol. Loads before any deccy work. |
| `deccy-init` | No `.deccy/` store yet, or adopting an existing codebase/docs into a first decision graph; wires agent instructions. |
| `deccy-expand` | A decision is too coarse, vague, or needs planning/splitting/refinement; design a feature as decisions. |
| `deccy-evaluate` | A dependency needs an evaluation connector, a check/test/criteria file must be written, or a connector is stale and needs verification. |
| `deccy-implement` | Implement an accepted leaf decision in its claimed files; refresh claims; verify and repin affected evaluations. |
| `deccy-sync` | `deccy status`/`validate` reports drift, stale pins, orphans, missing rationales, or structural faults. |
| `deccy-review` | Explain, review, show, or diff the graph, a decision subtree, or a draft for the developer. |

The shared reference files live in `skills/deccy-core/references/`:

- `model.md` — decisions, connectors/evaluations, rationale, claims, digests, staleness, drafts.
- `cli.md` — verified commands with long flags, JSON shapes, exit codes, and gotchas.
- `iterative-refinement.md` — the draft card, alternatives, refinement stops, and acceptance protocol.

## Install

### Let your agent install it

Point your agent at this repository's `INSTALL.md` and say:

```text
Read and follow INSTALL.md in this repository to install the deccy skills.
```

`INSTALL.md` is written for agents: it checks the CLI, picks global or project scope and the right harness directory, previews the install, adds the optional `AGENTS.md`/`CLAUDE.md` block, and verifies the result.

### Install from a checkout

```sh
git clone <this repository> deccy-skills
cd deccy-skills

./install.sh --dry-run --claude        # preview for Claude Code
./install.sh --claude                  # symlink skills into ~/.claude/skills
./install.sh --cursor                  # ~/.cursor/skills
./install.sh --copilot                 # ~/.copilot/skills (GitHub Copilot)
./install.sh --antigravity             # ~/.gemini/config/skills
./install.sh --pi                      # ~/.pi/agent/skills
./install.sh --codex                   # ~/.agents/skills
./install.sh --opencode                # ~/.config/opencode/skills
./install.sh --all                     # every harness above

./install.sh --project . --claude      # project-local: .claude/skills
./install.sh --project . --cursor      # project-local: .cursor/skills
./install.sh --project . --copilot     # project-local: .github/skills
./install.sh --project . --agents      # project-local portable: .agents/skills
./install.sh --project . --antigravity # Antigravity workspace path: .agents/skills

./install.sh --uninstall --claude      # remove symlinks created by this installer
```

- With no harness flag, `install.sh` detects existing harness directories in `$HOME` (or in `--project <dir>`) and falls back to the portable `~/.agents/skills`.
- Symlinks are the default so `git pull` updates installed skills in place. `--copy` copies instead.
- Existing non-symlink files/directories are never overwritten.
- Each target directory gets the seven `deccy-*` skill folders, including the references in `deccy-core`.
- `--all` includes Claude Code, Codex, Cursor, GitHub Copilot, Antigravity, Pi, OpenCode, and the portable directory; duplicate destinations are written once.

### Harness locations

| Harness | Global | Project | Notes |
| :--- | :--- | :--- | :--- |
| Claude Code | `~/.claude/skills` | `.claude/skills` | |
| Codex | `~/.agents/skills` | `.agents/skills` | `--codex` honours `CODEX_SKILLS_DIR` |
| Cursor | `~/.cursor/skills` | `.cursor/skills` | Also reads `.agents/skills`, `.claude/skills`, `.codex/skills` |
| GitHub Copilot | `~/.copilot/skills` | `.github/skills` | Also reads `.claude/skills`, `.agents/skills`, `~/.agents/skills`; cloud sessions read `.github/skills` and dotfiles `.copilot/skills` |
| Antigravity | `~/.gemini/config/skills` | `.agents/skills` | App, CLI and IDE read both; CLI also reads `~/.gemini/antigravity-cli/skills` and `~/.gemini/skills`; `~/.gemini/config/skills` takes precedence over `~/.agents/skills` |
| Pi | `~/.pi/agent/skills` | `.pi/skills` | Also reads `.agents/skills` and `~/.agents/skills` |
| OpenCode | `~/.config/opencode/skills` | `.opencode/skills` | |
| Portable Agent Skills | `~/.agents/skills` | `.agents/skills` | Shared by Copilot, Cursor, Antigravity, Codex, Pi, OpenCode and others; one install covers all of them |

> **Shortcut:** when you want a single install to reach Copilot, Cursor, Antigravity, Codex, Pi, OpenCode and other Agent Skills hosts, use the portable directory: `./install.sh --agents` (global) or `./install.sh --project . --agents` (project). For a published GitHub repository, Copilot users can also use `gh skill install <owner>/<repo> <skill> --agent github-copilot` (GitHub CLI 2.90+).

Harness invocation syntax differs: Claude Code uses `/deccy-expand`, Codex uses `$deccy-expand` or the skills picker, Cursor selects skills from the `/` menu, GitHub Copilot uses `/deccy-expand` in a prompt (or `/skills list` in Copilot CLI), Antigravity exposes `/<skill-name>`, Pi uses `/skill:deccy-expand`, and OpenCode selects by name. Natural language works too: each skill's `description` states when it applies.

## The loop in practice

```text
  intent / feedback
        |
   deccy-expand  ── draft card ── developer reviews / corrects
        |                              |
   decisions + connectors        update decision at its level
        |
   deccy-evaluate  ── define check, run it, report evidence, repin after verify
        |
   deccy-implement ── edit claimed files, refresh claims, verify + repin
        |
   deccy-sync      ── triage drift / stale / orphans / structural faults
        |
   deccy-review    ── show what is decided, why, and how it is verified
        |
  accepted result  (or feedback starts the next round)
```

### How the essence maps to the bootstrap CLI

`deccy-new` describes the essence; `deccy-cli-exp` implements it with a minimal store. The skills use what the CLI has and make the rest explicit conventions:

| deccy essence | In `deccy-cli-exp` / these skills |
| :--- | :--- |
| Decision = unit commitment with a rationale | A node of kind `decision` with `type`, `title`, `rationale`, `claims`. |
| Connector = hyperedge + evaluation `{A,B} -> {C,D}`, both ends AND | A node of kind `connector` with pinned `tail` and `head` sets, a check `type`, rationale, and claimed check files. |
| Every decision evaluated against what it depends on; evaluations can be evaluated | Connector `tail` = premises, `head` = result; connectors may appear in another connector's `tail`/`head`. Verdicts are never stored. |
| Rationale = why the current version is this way | One prose file per node under `.deccy/rationale/`; written with `--rationale -` / `deccy rationale`. |
| Claims / ownership / drift | Whole-file claims with BLAKE3 snapshots; `drift` until `deccy claim --refresh`. |
| Staleness / pins | Connector pins store endpoint digests; target edits make the connector `stale`; `deccy link --repin` only after verifying. |
| Drafts, built-on, alternatives | Draft cards in conversation; persistent alternatives on VCS branches or copied stores compared with `deccy diff`. Only accepted nodes are recorded. |
| Runs = apply a check in the environment; byproducts ephemeral | Run the check/test/script; report command + evidence in the session; never write a pass/fail verdict into the graph. |
| Modify the decision at the appropriate level, not all the code | Change the decision node; stale connectors mark downstream work to re-verify and re-implement. |
| Agent expansion at one decision or one evaluation | Each refinement round works on one decision or one connector; `deccy-expand` stops at implementable leaves. |

### Relation to the documentation pyramid and werk

- **The Documentation Pyramid** layers project docs (L1–L4) with a routing index refreshed by a tool. Its install instructions, house style, and skill descriptions inspired these skills; deccy is the decision graph and evaluation layer rather than a doc hierarchy.
- **Werk** gives an agent a workspace with fixed stages, plain-English contracts, and checks, driven by a `ws` program and harness plugins. deccy skills use the existing `deccy` CLI as the program instead of adding a runner; the "stages" are the decision loop (expand/evaluate/implement/sync/review); the "contracts" are decision rationales and evaluation connectors; the "checks" are evaluations wired as graph connectors.
- Both alternatives install with an agent-readable guide and a small installer. This repository follows that pattern: `INSTALL.md`, `install.sh`, and plain `SKILL.md` folders.

## Quickstart walkthrough

In a repository with `deccy` installed:

```sh
deccy init
mkdir -p src tests

# Create a top decision that owns a file (empty placeholder with --create)
deccy --json new --kind decision --type text \
  --title "Greeting lives in one module" \
  --claim src/greeting.txt --create \
  --rationale - <<'EOF'
One module owns the greeting so the message has a single owner.
EOF
# -> {"id":"<id1>","ok":true,"verb":"new"}

# Create a finer decision and an evaluation connector
deccy --json new --kind decision --type text \
  --title "Greeting says hello" \
  --claim src/hello.txt --create \
  --rationale - <<'EOF'
The user-facing greeting is exactly "hello".
EOF
# -> {"id":"<id2>","ok":true,"verb":"new"}

printf '#!/bin/sh\ngrep -qx hello src/hello.txt\n' > tests/check-greeting.sh

deccy --json new --kind connector --type test \
  --title "Greeting decision satisfies the one-module decision" \
  --tail <id1> --head <id2> \
  --claim tests/check-greeting.sh \
  --rationale - <<'EOF'
tests/check-greeting.sh checks that the greeting module contains exactly
"hello", verifying the finer decision against the one-module decision.
EOF
# -> {"id":"<cid>","ok":true,"verb":"new"}

deccy status      # drift/stale/orphans/no-rationale at a glance
deccy validate    # structural check; exits 0 when valid
```

Then implement `src/hello.txt`, run the check, and settle:

```sh
printf 'hello\n' > src/hello.txt
sh tests/check-greeting.sh
deccy claim <id2> --refresh        # code changed -> refresh claim
deccy link <cid> --repin           # check verified -> repin endpoints
deccy validate
```

With the skills installed, ask your agent things like:

- "Use deccy-init to seed decisions for this repo."
- "Expand decision `<id1>` into finer decisions and evaluations; show me a draft first."
- "Implement decision `<id2>` and verify its evaluations."
- "Sync the graph: `deccy status` shows drift and a stale connector."
- "Review the decisions behind `src/hello.txt`."

## Repository layout

```text
README.md
INSTALL.md                 agent-readable install steps
install.sh                 links/copies the skills into harness directories
skills/
  deccy-core/
    SKILL.md
    references/
      model.md             decisions, connectors/evaluations, rationale, claims, staleness
      cli.md               deccy-cli-exp cheat sheet, long flags, JSON, gotchas
      iterative-refinement.md  draft cards, alternatives, refinement stops, acceptance
  deccy-init/
    SKILL.md
    references/agents-block.md
  deccy-expand/SKILL.md
  deccy-evaluate/SKILL.md
  deccy-implement/SKILL.md
  deccy-sync/SKILL.md
  deccy-review/SKILL.md
tests/smoke.sh             checks skill metadata, installer, and a real deccy workflow
```

## Test

```sh
bash tests/smoke.sh
```

The smoke test validates the skill frontmatter and reference layout, exercises `install.sh` in a temporary `$HOME` (dry-run, install, uninstall, project scope, cursor/copilot/antigravity targets, detection), and runs the command patterns from the skills against a temporary repository with the real `deccy` binary (decision + connector creation, status/validate, drift, claim refresh, stale pin, repin, diff, explain, remove refusal).


