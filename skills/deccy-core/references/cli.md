# deccy CLI cheat sheet (`deccy-cli-exp`)

Check `command -v deccy`. This skill set targets the `.deccy/` store CLI (`deccy-cli-exp 1`), not other deccy CLIs that store `nodes/` at the repository root and use `deccy log` / `deccy record` / `jj` change IDs. Run all verbs from the repository root containing `.deccy/`.

Every verb accepts `--json` / `-j` (before or after the verb). In human mode failures go to stderr; in JSON mode both success and refusal envelopes go to stdout. Exit code is 1 on refusal, on `validate` problems, or on `diff --exit-code` changes.

**Use long flags in instructions.** Short flags collide across verbs: `-T` is `--title` on `new`/`describe` but `--tail` on `link`; `-r` is `--rationale` on `new` but `--repin` on `link`. No combined short flags.

## Inspect (read-only)

```sh
deccy status                 # counts, stale, drift, orphans, no-rationale, structural faults, VCS view; always exit 0
deccy validate               # structural problems; exits 1 if problems > 0
deccy list                   # id  kind  type  digest8  title
deccy show <id>              # node record JSON as stored
deccy show <id> --rationale  # rationale bytes
deccy explain <path>         # node that claims <path> (+ last VCS change when available)
deccy diff                   # VCS revision -> worktree, node-by-node + impact
deccy diff --from <rev> [--to <rev>] [--exit-code]
deccy diff <store-root> [<store-root>]   # compare .deccy stores without VCS
deccy hash [<path>...]       # BLAKE3 deccy-blob digest; no store needed
```

`--json` shapes:

- success: `{"ok":true,"verb":"<verb>", ...}`
- refusal: `{"ok":false,"error":"...","evidence":["..."]}` — no files were modified
- validate problems: `{"ok":false,"problems":N,"report":[...],"summary":"...","verb":"validate"}`
- diff `--exit-code` change: `{"ok":false,"added":[...],"removed":[...],"changed":[...],"impact":{...},...}`

## Create decisions

```sh
deccy --json new --kind decision --type <type> --title "<one line>" \
  [--claim <path>]... [--create] --rationale - <<'EOF'
<why this decision is the way it is>
EOF
```

- `--create` creates absent claim files as empty regular files; parent directories must already exist.
- Capture the returned `id` (JSON: `{"id":"<32 chars>","ok":true,"verb":"new"}`; human mode prints just the id).
- Claims must be existing regular files owned by no other node, outside `.deccy/`, not symlinks.
- Nodes pinned by a connector need a rationale first; `new` refuses to pin a target with a missing rationale.

## Update a decision or connector

```sh
printf '%s\n' '<new rationale prose>' | deccy rationale <id> --file -
deccy describe <id> --title "<new one-line title>" --type <new-type>
```

Both change the node digest, so every connector pinning it becomes stale. Re-verify the check, then repin.

Rationales can live at any path inside `.deccy/rationale/`:

```sh
deccy rationale <id> --file - --path rationale/notes.md   # write from stdin to a chosen filename
deccy rationale <id> --path rationale/shared.md           # re-point to an existing file inside rationale/
```

`--path` must point inside `rationale/`. Without `--file -` or a file/stdin source, `deccy rationale <id>` opens `$EDITOR` — avoid that in agent runs.

## Claims

```sh
deccy claim <id> <new-path>... [--create] [--refresh]
deccy claim <id> --refresh
deccy claim <id> --release <path>...
```

- No mode flag: add and snapshot new paths (must exist unless `--create`).
- `--refresh`: re-snapshot every file currently claimed by `<id>`; clears drift, changes the node digest.
- `--release <path>`: drop ownership; the file stays on disk.
- A path named both positionally and in `--release` is refused; a path owned elsewhere is refused. Find the owner with `deccy explain <path>`.
- To transfer a file from A to B: `deccy claim <A> --release <path>` then `deccy claim <B> <path>`.

## Connectors / evaluations

```sh
deccy --json new --kind connector --type <check-type> --title "<one line>" \
  --tail <id-or-prefix>... --head <id-or-prefix>... \
  [--claim <check-file>]... --rationale - <<'EOF'
<what this check verifies, against which premises, and why it is sufficient>
EOF
```

- `--tail` = premises/dependencies; `--head` = the node(s) evaluated as a unit. Both ends are AND-sets and repeatable.
- A skeleton connector (no `--tail` / `--head`) is allowed; complete it with `deccy link` before finishing. A connector with both ends empty is an `orphan`.
- New ends are pinned at the targets' current digests. Self-pins and cycles are refused.

`deccy link` edits an existing connector:

```sh
deccy link <connector> --tail <id>... --head <id>...   # replace named ends entirely; unnamed ends unchanged
deccy link <connector> --clear tail                    # or --clear head; cannot mix with --tail/--head or --repin
deccy link <connector> --repin                         # re-pin existing ends at current target digests — verify first!
```

- `--tail` / `--head` in `link` replace the whole end, not append.
- `--clear` empties an end. `--clear tail` + `--clear head` leaves an orphan.
- `--repin` recomputes the pins without changing the edges; it changes the connector digest. Verify the check against the current targets before running it.
- If a connector's type/title/rationale/claim files need to change, use `describe`, `rationale`, and `claim` on the connector id.

## Remove

```sh
deccy remove <id>
```

Deletes every claimed file, the rationale file (if any), and the node record. Refused when a connector still pins the node, another node shares a claim/rationale, a sibling record is broken, or a claim path is unsafe.

To remove a node but keep its files:

```sh
deccy claim <id> --release <path>...
deccy remove <id>
```

Never use `remove` to undo an edit or reorganize nodes.

## Determinism, VCS, and safety

- Every mutating verb is prepare-then-commit: a refusal leaves the working directory byte-for-byte unchanged. Read the refusal evidence; do not retry blindly.
- `DECCY_ID_SEED` makes IDs deterministic (`BLAKE3("deccy-id\n" || seed || "\n" || attempt)`). Use only for tests/fixtures; empty or whitespace-only seeds refuse.
- `deccy` never commits, branches, stages, or snapshots VCS. When `jj` or `git` is present, it reads the VCS as a read-only oracle for `status`, `validate --merge/--since`, `explain`, and `diff`.
- Recommended `.gitattributes`: `.deccy/nodes/*.json text eol=lf`.
- Never hand-edit `.deccy/nodes/*.json` or rationale files directly. Use the verbs so canonical JSON, digests, and atomic publication stay intact. Reading them is fine.
- A unique ID prefix of 8+ characters works; shorter or ambiguous prefixes are refused. Copy full IDs from command output rather than guessing.

## Typical loop commands

```sh
deccy status --json
deccy show <id>
deccy show <id> --rationale
deccy explain <path>
deccy claim <id> --refresh
deccy link <connector> --repin
deccy validate --json
```

If `deccy` is missing or rejects `.deccy` store verbs, stop: ask the developer to install `deccy-cli-exp` (for example `cargo install --path <deccy-cli-exp checkout>` or a release binary). Do not fabricate `.deccy/` files by hand.
