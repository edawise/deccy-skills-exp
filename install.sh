#!/usr/bin/env bash
# Install the deccy skills for one or more agent harnesses.
#
# By default each skill directory is symlinked into the harness skills directory
# so `git pull` in this checkout updates the installed skills in place. Copies
# are supported with --copy. Existing non-symlink files/directories are never
# overwritten.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$SCRIPT_DIR/skills"

DRY_RUN=0
UNINSTALL=0
COPY=0
LIST_ONLY=0
PROJECT_DIR=""
HARNESSES=()

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --claude          Install for Claude Code (~/.claude/skills)
  --codex           Install for Codex (${CODEX_SKILLS_DIR:-~/.agents/skills})
  --cursor          Install for Cursor (~/.cursor/skills)
  --copilot         Install for GitHub Copilot (~/.copilot/skills)
  --antigravity     Install for Antigravity (~/.gemini/config/skills)
  --pi              Install for Pi (${PI_AGENT_DIR:-~/.pi/agent}/skills)
  --opencode        Install for OpenCode (${XDG_CONFIG_HOME:-~/.config}/opencode/skills)
  --agents          Install into the portable Agent Skills directory (~/.agents/skills)
  --all             Install for all of the above
  --project <dir>   Install into a project instead of globally; with no harness
                    flag, uses the harness directories that already exist in
                    <dir>, or <dir>/.agents/skills when none are detected
  --copy            Copy skill directories instead of symlinking them
  --dry-run         Print planned actions without changing files
  --uninstall       Remove symlinks created by this installer
  --list            Show source skills and target directories, then exit
  -h, --help        Show this help

With no harness flag and no --project, existing harness directories in $HOME are
detected; if none exist, the portable ~/.agents/skills directory is used.

Project-scope destinations:
  claude: <dir>/.claude/skills        codex/agents: <dir>/.agents/skills
  cursor: <dir>/.cursor/skills        copilot: <dir>/.github/skills
  antigravity: <dir>/.agents/skills   pi: <dir>/.pi/skills
  opencode: <dir>/.opencode/skills

The .agents/skills directory is shared by several hosts (GitHub Copilot,
Cursor, Antigravity, Codex, Pi, OpenCode and others): a project install with
--agents covers all of them at once.

Environment overrides:
  CLAUDE_SKILLS_DIR, CODEX_SKILLS_DIR, CURSOR_SKILLS_DIR, COPILOT_SKILLS_DIR,
  ANTIGRAVITY_SKILLS_DIR, PI_SKILLS_DIR, PI_AGENT_DIR, PI_CODING_AGENT_DIR,
  OPENCODE_SKILLS_DIR
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --claude) HARNESSES+=("claude") ;;
    --codex) HARNESSES+=("codex") ;;
    --cursor) HARNESSES+=("cursor") ;;
    --copilot|--github-copilot) HARNESSES+=("copilot") ;;
    --antigravity) HARNESSES+=("antigravity") ;;
    --pi) HARNESSES+=("pi") ;;
    --opencode) HARNESSES+=("opencode") ;;
    --agents) HARNESSES+=("agents") ;;
    --all) HARNESSES=("claude" "codex" "cursor" "copilot" "pi" "opencode" "antigravity" "agents") ;;
    --project)
      shift
      [[ $# -gt 0 ]] || { echo "install.sh: --project needs a directory" >&2; exit 2; }
      PROJECT_DIR="$1"
      ;;
    --project=*)
      PROJECT_DIR="${1#--project=}"
      ;;
    --copy) COPY=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --list) LIST_ONLY=1 ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "install.sh: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if [[ ! -d "$SKILLS_SRC" ]]; then
  echo "install.sh: skills directory not found: $SKILLS_SRC" >&2
  exit 1
fi

if [[ -n "$PROJECT_DIR" && ! -d "$PROJECT_DIR" ]]; then
  echo "install.sh: project directory does not exist: $PROJECT_DIR" >&2
  exit 2
fi

detect_harnesses() {
  local found=()
  if [[ -n "$PROJECT_DIR" ]]; then
    if [[ -d "$PROJECT_DIR/.claude" ]]; then found+=("claude"); fi
    if [[ -d "$PROJECT_DIR/.cursor" ]]; then found+=("cursor"); fi
    if [[ -d "$PROJECT_DIR/.copilot" || -d "$PROJECT_DIR/.github/skills" || -f "$PROJECT_DIR/.github/copilot-instructions.md" ]]; then found+=("copilot"); fi
    if [[ -d "$PROJECT_DIR/.pi" ]]; then found+=("pi"); fi
    if [[ -d "$PROJECT_DIR/.opencode" ]]; then found+=("opencode"); fi
    if [[ -d "$PROJECT_DIR/.gemini" ]]; then found+=("antigravity"); fi
    if [[ -d "$PROJECT_DIR/.agents" || -d "$PROJECT_DIR/.codex" ]]; then found+=("codex"); fi
  else
    if [[ -d "$HOME/.claude" ]]; then found+=("claude"); fi
    if [[ -d "$HOME/.cursor" ]]; then found+=("cursor"); fi
    if [[ -d "$HOME/.copilot" ]]; then found+=("copilot"); fi
    if [[ -d "$HOME/.pi" ]]; then found+=("pi"); fi
    if [[ -d "$HOME/.config/opencode" ]]; then found+=("opencode"); fi
    if [[ -d "$HOME/.gemini" ]]; then found+=("antigravity"); fi
    if [[ -d "$HOME/.agents" || -d "$HOME/.codex" ]]; then found+=("codex"); fi
  fi
  if [[ ${#found[@]} -eq 0 ]]; then
    found+=("agents")
  fi
  printf '%s\n' "${found[@]}"
}

if [[ ${#HARNESSES[@]} -eq 0 ]]; then
  while IFS= read -r detected; do
    [[ -n "$detected" ]] && HARNESSES+=("$detected")
  done < <(detect_harnesses)
fi

# Return the destination skills directory for a harness.
target_dir() {
  local harness="$1"
  if [[ -n "$PROJECT_DIR" ]]; then
    local root="$PROJECT_DIR"
    case "$harness" in
      claude) printf '%s/.claude/skills\n' "$root" ;;
      codex|agents|antigravity) printf '%s/.agents/skills\n' "$root" ;;
      cursor) printf '%s/.cursor/skills\n' "$root" ;;
      copilot) printf '%s/.github/skills\n' "$root" ;;
      pi) printf '%s/.pi/skills\n' "$root" ;;
      opencode) printf '%s/.opencode/skills\n' "$root" ;;
    esac
    return
  fi
  case "$harness" in
    claude) printf '%s\n' "${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}" ;;
    codex) printf '%s\n' "${CODEX_SKILLS_DIR:-$HOME/.agents/skills}" ;;
    agents) printf '%s\n' "${HOME}/.agents/skills" ;;
    cursor) printf '%s\n' "${CURSOR_SKILLS_DIR:-$HOME/.cursor/skills}" ;;
    copilot) printf '%s\n' "${COPILOT_SKILLS_DIR:-$HOME/.copilot/skills}" ;;
    antigravity) printf '%s\n' "${ANTIGRAVITY_SKILLS_DIR:-$HOME/.gemini/config/skills}" ;;
    pi) printf '%s\n' "${PI_SKILLS_DIR:-${PI_AGENT_DIR:-${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}}/skills}" ;;
    opencode) printf '%s\n' "${OPENCODE_SKILLS_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills}" ;;
  esac
}

source_skills() {
  local d
  for d in "$SKILLS_SRC"/deccy-*/; do
    [[ -f "${d}SKILL.md" ]] || continue
    basename "${d%/}"
  done
}

if [[ "$LIST_ONLY" -eq 1 ]]; then
  echo "source: $SKILLS_SRC"
  echo "skills:"
  for name in $(source_skills); do echo "  $name"; done
  echo "targets:"
  for h in "${HARNESSES[@]}"; do echo "  $h: $(target_dir "$h")"; done
  exit 0
fi

FAILED=0

link_skill() {
  local src="$1" dst="$2"
  if [[ -e "$dst" && ! -L "$dst" ]]; then
    echo "skip (exists, not a symlink): $dst" >&2
    FAILED=1
    return 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "would link: $dst -> $src"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  ln -sfn "$src" "$dst"
  echo "linked: $dst -> $src"
}

copy_skill() {
  local src="$1" dst="$2"
  if [[ -e "$dst" || -L "$dst" ]]; then
    echo "skip (already exists): $dst" >&2
    FAILED=1
    return 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "would copy: $src -> $dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp -R "$src" "$dst"
  echo "copied: $src -> $dst"
}

unlink_skill() {
  local dst="$1"
  if [[ ! -L "$dst" ]]; then
    if [[ -e "$dst" ]]; then
      echo "skip (not a symlink, left in place): $dst" >&2
    fi
    return 0
  fi
  local target
  target="$(readlink "$dst")"
  case "$target" in
    "$SKILLS_SRC"/*)
      if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "would remove: $dst"
      else
        rm -f "$dst"
        echo "removed: $dst"
      fi
      ;;
    *)
      echo "skip (symlink not owned by this checkout): $dst -> $target" >&2
      FAILED=1
      ;;
  esac
}

SEEN_TARGETS=""
for harness in "${HARNESSES[@]}"; do
  dest_root="$(target_dir "$harness")"
  case "$SEEN_TARGETS" in
    *"|$dest_root|"*)
      echo "== $harness: $dest_root (same as an earlier target; skipped)"
      continue
      ;;
  esac
  SEEN_TARGETS="$SEEN_TARGETS|$dest_root|"
  echo "== $harness: $dest_root"
  for name in $(source_skills); do
    src="$SKILLS_SRC/$name"
    dst="$dest_root/$name"
    if [[ "$UNINSTALL" -eq 1 ]]; then
      unlink_skill "$dst"
    elif [[ "$COPY" -eq 1 ]]; then
      copy_skill "$src" "$dst"
    else
      link_skill "$src" "$dst"
    fi
  done
done

if [[ "$UNINSTALL" -eq 0 && "$DRY_RUN" -eq 0 ]]; then
  if ! command -v deccy > /dev/null 2>&1; then
    echo
    echo "warning: 'deccy' is not on PATH." >&2
    echo "  install the deccy-cli-exp CLI (for example: cargo install --path <deccy-cli-exp checkout>)" >&2
  fi
  cat <<'EOF'

Installed. The skills are:
  deccy-core, deccy-init, deccy-expand, deccy-evaluate,
  deccy-implement, deccy-sync, deccy-review

Next:
  - Make sure `deccy` (deccy-cli-exp) is on PATH: `command -v deccy`.
  - In a repository without a store: ask your agent to use deccy-init.
  - See INSTALL.md to add the deccy instruction block to AGENTS.md/CLAUDE.md.
EOF
fi

exit "$FAILED"
