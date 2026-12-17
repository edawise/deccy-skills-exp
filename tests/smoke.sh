#!/usr/bin/env bash
# Smoke test for the deccy skills: metadata, installer, and a real deccy workflow.
set -eu

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok - $*"; }

# 1. Skill metadata and layout.
python3 - <<'PY'
import os
import re
import sys

REPO = os.environ.get("REPO") or os.getcwd()
SKILLS = os.path.join(REPO, "skills")
EXPECTED = {
    "deccy-core",
    "deccy-init",
    "deccy-expand",
    "deccy-evaluate",
    "deccy-implement",
    "deccy-sync",
    "deccy-review",
}
found = {
    d
    for d in os.listdir(SKILLS)
    if os.path.isdir(os.path.join(SKILLS, d))
}
if found != EXPECTED:
    sys.exit(f"skill directories mismatch: expected {sorted(EXPECTED)}, found {sorted(found)}")

for name in sorted(EXPECTED):
    path = os.path.join(SKILLS, name, "SKILL.md")
    if not os.path.isfile(path):
        sys.exit(f"missing {path}")
    text = open(path, encoding="utf-8").read()
    if not text.startswith("---\n"):
        sys.exit(f"{name}: missing YAML frontmatter")
    end = text.find("\n---\n", 4)
    if end < 0:
        sys.exit(f"{name}: unterminated frontmatter")
    fm = text[4:end]
    fields = {}
    for line in fm.splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            fields[k.strip()] = v.strip().strip('"')
    if fields.get("name") != name:
        sys.exit(f"{name}: frontmatter name is {fields.get('name')!r}")
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name) or len(name) > 64:
        sys.exit(f"{name}: invalid skill name")
    desc = fields.get("description", "")
    if not desc or len(desc) > 1024:
        sys.exit(f"{name}: description missing or too long ({len(desc)})")
    body = text[end + 5 :]
    if name != "deccy-core":
        for ref in ("model.md", "cli.md", "iterative-refinement.md"):
            if f"deccy-core/references/{ref}" not in body:
                sys.exit(f"{name}: does not point at deccy-core/references/{ref}")

for rel in (
    "deccy-core/references/model.md",
    "deccy-core/references/cli.md",
    "deccy-core/references/iterative-refinement.md",
    "deccy-init/references/agents-block.md",
):
    if not os.path.isfile(os.path.join(SKILLS, rel)):
        sys.exit(f"missing reference: skills/{rel}")

block = open(os.path.join(SKILLS, "deccy-init/references/agents-block.md"), encoding="utf-8").read()
for marker in ("<!-- deccy-skills:begin -->", "<!-- deccy-skills:end -->"):
    if marker not in block:
        sys.exit(f"agents block missing marker {marker}")
PY
ok "skill metadata and references"

# 2. Installer in an isolated HOME.
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
HOME="$TMP/home"
mkdir -p "$HOME"
export HOME
HARNESS_SKILLS="deccy-core deccy-init deccy-expand deccy-evaluate deccy-implement deccy-sync deccy-review"

"$REPO/install.sh" --dry-run --claude > "$TMP/dry.out"
grep -q "would link" "$TMP/dry.out" || fail "dry-run printed no link lines"
[ ! -e "$HOME/.claude/skills/deccy-core" ] || fail "dry-run created files"

"$REPO/install.sh" --claude > /dev/null
for skill in $HARNESS_SKILLS; do
  dst="$HOME/.claude/skills/$skill"
  [ -L "$dst" ] || fail "expected symlink: $dst"
  [ -f "$dst/SKILL.md" ] || fail "missing SKILL.md through symlink: $dst"
done
ok "install --claude (symlinks)"

"$REPO/install.sh" --list --claude | grep -q "deccy-expand" || fail "--list omitted skills"
"$REPO/install.sh" --uninstall --claude > /dev/null
for skill in $HARNESS_SKILLS; do
  [ ! -e "$HOME/.claude/skills/$skill" ] || fail "uninstall left $skill behind"
done
ok "uninstall --claude"

install_expected() {
  harness="$1"
  dir="$2"
  "$REPO/install.sh" "--$harness" > /dev/null
  [ -L "$dir/deccy-core" ] || fail "$harness install missing $dir/deccy-core"
  [ -f "$dir/deccy-core/SKILL.md" ] || fail "$harness install missing SKILL.md"
  "$REPO/install.sh" "--$harness" --uninstall > /dev/null
  [ ! -e "$dir/deccy-core" ] || fail "$harness uninstall left deccy-core"
}
install_expected cursor "$HOME/.cursor/skills"
install_expected copilot "$HOME/.copilot/skills"
install_expected antigravity "$HOME/.gemini/config/skills"
ok "install/uninstall cursor, copilot, antigravity (global)"

"$REPO/install.sh" --all --dry-run > /dev/null || fail "--all --dry-run failed"

# Default detection in an empty HOME falls back to ~/.agents/skills.
EMPTY_HOME="$TMP/empty-home"
mkdir -p "$EMPTY_HOME"
HOME="$EMPTY_HOME" "$REPO/install.sh" --dry-run > "$TMP/default.out"
grep -q "$EMPTY_HOME/.agents/skills/deccy-core" "$TMP/default.out" || fail "default detection did not fall back to ~/.agents/skills"

# Existing harness directories are detected.
mkdir -p "$TMP/detect-home/.claude"
HOME="$TMP/detect-home" "$REPO/install.sh" --dry-run > "$TMP/detect.out"
grep -q "$TMP/detect-home/.claude/skills/deccy-core" "$TMP/detect.out" || fail "detection missed .claude"
if grep -q "detect-home/.agents/skills/deccy-core" "$TMP/detect.out"; then
  fail "detection installed universal skills when only .claude existed"
fi

mkdir -p "$TMP/multi-home/.cursor" "$TMP/multi-home/.copilot" "$TMP/multi-home/.gemini"
HOME="$TMP/multi-home" "$REPO/install.sh" --dry-run > "$TMP/multi.out"
for suffix in ".cursor/skills/deccy-core" ".copilot/skills/deccy-core" ".gemini/config/skills/deccy-core"; do
  grep -q "multi-home/$suffix" "$TMP/multi.out" || fail "detection missed $suffix"
done

mkdir -p "$TMP/proj/.claude"
"$REPO/install.sh" --project "$TMP/proj" --agents > /dev/null
[ -L "$TMP/proj/.agents/skills/deccy-core" ] || fail "project install missing deccy-core"
"$REPO/install.sh" --project "$TMP/proj" --agents --uninstall > /dev/null
[ ! -e "$TMP/proj/.agents/skills/deccy-core" ] || fail "project uninstall left deccy-core"

mkdir -p "$TMP/proj2"
"$REPO/install.sh" --project "$TMP/proj2" --cursor > /dev/null
[ -L "$TMP/proj2/.cursor/skills/deccy-core" ] || fail "project cursor install missing"
"$REPO/install.sh" --project "$TMP/proj2" --copilot > /dev/null
[ -L "$TMP/proj2/.github/skills/deccy-core" ] || fail "project copilot install missing"
"$REPO/install.sh" --project "$TMP/proj2" --antigravity > /dev/null
[ -L "$TMP/proj2/.agents/skills/deccy-core" ] || fail "project antigravity install missing"
"$REPO/install.sh" --project "$TMP/proj2" --cursor --copilot --antigravity --uninstall > /dev/null
for pair in ".cursor/skills" ".github/skills" ".agents/skills"; do
  [ ! -e "$TMP/proj2/$pair/deccy-core" ] || fail "project uninstall left $pair/deccy-core"
done

PI_AGENT_DIR="$TMP/pi" "$REPO/install.sh" --pi --copy > /dev/null
[ -d "$TMP/pi/skills/deccy-core" ] && [ ! -L "$TMP/pi/skills/deccy-core" ] || fail "copy install failed"
[ -f "$TMP/pi/skills/deccy-core/references/model.md" ] || fail "copy missed references"
ok "project install (claude/cursor/copilot/antigravity/agents) and --copy"

# 3. Real deccy workflow (skipped only if the CLI is absent).
if ! command -v deccy > /dev/null 2>&1; then
  echo "skip - deccy not on PATH; workflow not exercised"
  echo "PASS"
  exit 0
fi

WORK="$TMP/work"
mkdir -p "$WORK"
cd "$WORK"
deccy init > /dev/null
mkdir -p src tests

json_field() {
  python3 -c 'import json,sys; print(json.load(sys.stdin)[sys.argv[1]])' "$1"
}

id1="$(deccy --json new --kind decision --type text \
  --title "Greeting lives in one module" \
  --claim src/greeting.txt --create \
  --rationale - <<'EOF' | json_field id
One module owns the greeting so the message has a single owner.
EOF
)"
id2="$(deccy --json new --kind decision --type text \
  --title "Greeting says hello" \
  --claim src/hello.txt --create \
  --rationale - <<'EOF' | json_field id
The user-facing greeting is exactly "hello".
EOF
)"

printf '#!/bin/sh\ngrep -qx hello src/hello.txt\n' > tests/check-greeting.sh

cid="$(deccy --json new --kind connector --type test \
  --title "Greeting decision satisfies the one-module decision" \
  --tail "$id1" --head "$id2" \
  --claim tests/check-greeting.sh \
  --rationale - <<'EOF' | json_field id
tests/check-greeting.sh checks that the greeting module contains exactly
"hello", verifying the finer decision against the one-module decision.
EOF
)"

deccy validate > /dev/null || fail "validate failed on a fresh valid graph"
for line in "stale 0" "drift 0" "orphans 0" "no-rationale 0" "collisions 0"; do
  deccy status | grep -qx "$line" || fail "status expected '$line'"
done
deccy explain src/greeting.txt | grep -q "$id1" || fail "explain did not return owner"
ok "record decisions, connector, rationale; validate and status clean"

# Save a baseline store for diff before further edits.
mkdir -p "$TMP/base"
cp -R .deccy "$TMP/base/.deccy"

# Drift on an edited claim.
printf 'changed\n' > src/greeting.txt
deccy status | grep -qx "drift 1" || fail "expected drift after editing a claimed file"
deccy claim "$id1" --refresh > /dev/null
deccy status | grep -qx "stale 1" || fail "expected stale after refreshing a pinned decision"
deccy status | grep -qx "drift 0" || fail "refresh did not clear drift"
deccy link "$cid" --repin > /dev/null
deccy status | grep -qx "stale 0" || fail "repin did not clear stale"
ok "drift -> claim refresh -> stale -> link repin"

# Implement the leaf decision, run its check, refresh, repin.
printf 'hello\n' > src/hello.txt
sh tests/check-greeting.sh || fail "check script failed against implemented file"
deccy claim "$id2" --refresh > /dev/null
deccy status | grep -qx "stale 1" || fail "expected stale after refreshing the head decision"
deccy link "$cid" --repin > /dev/null
deccy validate > /dev/null || fail "validate failed after implementation settle"
ok "implement leaf, run evaluation, refresh and repin"

# Rationale edits change the digest too.
printf 'Updated rationale for the one-module decision.\n' | deccy rationale "$id1" --file - > /dev/null
deccy status | grep -qx "stale 1" || fail "expected stale after rationale update"
deccy link "$cid" --repin > /dev/null
deccy validate > /dev/null || fail "validate failed after rationale repin"

# Diff two store roots without VCS.
deccy --json diff "$TMP/base" . | grep -q '"ok":true' || fail "diff of store roots failed"
grep -q '"added":\[\]' <<< "$(deccy --json diff "$TMP/base" .)" || fail "unexpected diff additions"

# Removing a pinned node is refused; the files remain.
if deccy remove "$id1" > /dev/null 2>&1; then
  fail "remove should refuse a node still pinned by a connector"
fi
[ -f src/greeting.txt ] || fail "refused remove deleted a claimed file"
ok "diff store roots and remove refusal"

cd "$REPO"
echo "PASS"
