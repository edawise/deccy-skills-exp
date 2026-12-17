# Installing the deccy skills

These instructions are written for an agent. A human can follow them too. The skills are plain Agent Skills (`skills/*/SKILL.md`) and work in any harness that loads `SKILL.md` directories; `install.sh` knows the common locations for Claude Code, Codex, Cursor, GitHub Copilot, Antigravity, Pi, OpenCode, and the portable `~/.agents/skills` path.

> **For agents:** If you are in an interactive session, ask the questions below. If you are headless/YOLO, make the reasonable choice, do not ask, and say what you chose.

The goal: make the seven deccy skills available to the user's agent(s), optionally add the project instruction block, and leave the user ready to run the iterative decision loop.

## 0. Locate this checkout

Find the directory containing this `INSTALL.md`, `install.sh`, and `skills/`. Call it `<repo>` below. Paths may contain spaces, so always quote them.

## 1. Check the deccy CLI

The skills target `deccy-cli-exp` — the CLI that stores `.deccy/format`, `.deccy/nodes/<id>.json`, and `.deccy/rationale/`. It is not the `nodes/`-at-repo-root CLI with `deccy log`/`deccy record`.

Run:

```sh
command -v deccy || true
deccy init --help 2>&1 | head -20 || true
```

If `deccy` is missing or does not describe the `.deccy/` store verbs, tell the user in one line. They can install it from the `deccy-cli-exp` checkout, for example:

```sh
cargo install --path <path-to-deccy-cli-exp>
```

or use a release binary. Do not fabricate `.deccy/` files or continue with graph writes until it is available; the skills can still be installed.

## 2. Choose scope and harness

Ask the user (if interactive) whether the skills should be available globally or only in this project, and which harness(es) they use. Detect existing configuration if it helps:

| Harness | Global skills directory | Project skills directory |
| :--- | :--- | :--- |
| Claude Code | `~/.claude/skills` | `<project>/.claude/skills` |
| Codex | `${CODEX_SKILLS_DIR:-~/.agents/skills}` | `<project>/.agents/skills` |
| Cursor | `~/.cursor/skills` | `<project>/.cursor/skills` (also reads `.agents/skills`, `.claude/skills`, `.codex/skills`) |
| GitHub Copilot | `~/.copilot/skills` | `<project>/.github/skills` (also reads `.claude/skills`, `.agents/skills`; personal also `~/.agents/skills`) |
| Antigravity | `~/.gemini/config/skills` | `<project>/.agents/skills` |
| Pi | `${PI_AGENT_DIR:-~/.pi/agent}/skills` | `<project>/.pi/skills` |
| OpenCode | `${XDG_CONFIG_HOME:-~/.config}/opencode/skills` | `<project>/.opencode/skills` |
| Portable Agent Skills | `~/.agents/skills` | `<project>/.agents/skills` |

Antigravity notes: the App, CLI, and IDE all read `<workspace-root>/.agents/skills/` and `~/.gemini/config/skills/`; the CLI also reads `~/.gemini/antigravity-cli/skills/` and `~/.gemini/skills/`, and `~/.gemini/config/skills/` takes precedence over `~/.agents/skills/`. The workspace path for Antigravity is `.agents/skills`, shared with the portable directory.

A single project install into `.agents/skills` reaches GitHub Copilot, Cursor, Antigravity, Codex, Pi, OpenCode, and other Agent Skills hosts; a personal install into `~/.agents/skills` reaches Copilot, Cursor, Antigravity, Codex, Pi, and others. Use explicit harness flags when you want a harness-specific directory or precedence.

Detection hints: `~/.claude` → Claude Code; `~/.cursor` → Cursor; `~/.copilot` → GitHub Copilot; `~/.gemini` → Antigravity; `~/.codex` or `~/.agents` → Codex/portable; `~/.pi` → Pi; `~/.config/opencode` or `.opencode` → OpenCode. In a project: `.claude` → Claude Code, `.cursor` → Cursor, `.github/copilot-instructions.md` or `.github/skills` or `.copilot` → GitHub Copilot, `.gemini` → Antigravity, `.codex`/`.agents` → Codex/portable, `.pi` → Pi, `.opencode` → OpenCode.

## 3. Preview and install

From `<repo>`:

```sh
./install.sh --dry-run <flags>
```

Flags: `--claude`, `--codex`, `--cursor`, `--copilot` (alias `--github-copilot`), `--antigravity`, `--pi`, `--opencode`, `--agents`, `--all`; add `--project "<dir>"` for a project install. With no harness flag, `install.sh` detects existing harness directories or falls back to `~/.agents/skills`. By default it symlinks each `deccy-*` skill directory so updates to the checkout are live; pass `--copy` to copy instead. It never overwrites a non-symlink destination.

Show the dry-run result to the user (interactive), then run the same command without `--dry-run`. If a destination is skipped because a non-symlink already exists, show the path and ask whether to move it aside; do not delete user files.

Verify each target directory contains the seven skill directories (`deccy-core`, `deccy-init`, `deccy-expand`, `deccy-evaluate`, `deccy-implement`, `deccy-sync`, `deccy-review`), each with a `SKILL.md`.

## 4. Add the agent instruction block (optional)

Ask whether to add the deccy rule block to the repository's instruction file (`AGENTS.md`, `CLAUDE.md`, or the project's equivalent). The block is in `<repo>/skills/deccy-init/references/agents-block.md`, delimited by `<!-- deccy-skills:begin -->` and `<!-- deccy-skills:end -->`.

- If the file already has that block, replace only the content between the markers.
- If not, append the block with a blank line before it.
- Do not overwrite or reorder existing instructions. Show the planned change first when interactive.

## 5. Optionally initialize the store

Ask whether the user wants the project initialized now. If yes, invoke the `deccy-init` skill behavior (or follow its `SKILL.md`) rather than running a bare `deccy init` and recording nothing: confirm decisions with the user before recording them. If the project already has `.deccy/`, run `deccy status` and `deccy validate` and report the counts.

## 6. Check your work

- [ ] `deccy` is on PATH and accepts the `.deccy/` store interface (or the user was told to install it).
- [ ] The seven skill directories are present in the target skills directory(ies), with `SKILL.md`.
- [ ] If the user agreed, the instruction block is in the project instruction file and appears once.
- [ ] If `.deccy/` exists: `deccy validate` was run and its result reported.
- [ ] The user knows how to invoke the skills (harness syntax or natural language) and that `--uninstall` removes symlinks created by the installer.

## Invoking the skills

Exact slash syntax varies by harness: Claude Code uses `/deccy-expand`, Codex uses `$deccy-expand` (or the skills picker), Cursor selects skills from the `/` menu, GitHub Copilot uses `/deccy-expand` in a prompt (and `/skills list` or `/skills get <name>` in Copilot CLI), Antigravity exposes `/<skill-name>`, Pi uses `/skill:deccy-expand`, OpenCode selects skills by name. Natural language also works because each skill's `description` states when to use it. Typical requests: "use deccy-init to set up decisions here", "expand decision `<id>`", "implement decision `<id>`", "deccy status shows drift — sync it", "review the decisions".

## Removing

Re-run the installer with `--uninstall` and the same scope/harness flags. It removes only symlinks that point into this checkout; copied directories must be removed manually.
