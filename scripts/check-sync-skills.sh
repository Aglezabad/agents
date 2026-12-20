#!/bin/sh
# Verify generated command skills match commands/*.txt.
# Exits 0 if in sync, 1 if any generated file differs.
#
# Usage: ./scripts/check-sync-skills.sh --provider <github|opencode|cursor|codex|claude>
# Manually copied private command sources use the *.plus.txt suffix and are
# gitignored in commands/.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMP_DIR="$(mktemp -d)"

PROVIDER=""
SKILLS_REL=""
LABEL=""

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        --provider)
            PROVIDER="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 --provider <github|opencode|cursor|codex|claude>"
            echo ""
            echo "Providers:"
            echo "  github   Check GitHub Copilot skills (.github/skills/)"
            echo "  opencode Check OpenCode skills (.opencode/skills/)"
            echo "  cursor   Check Cursor skills (.cursor/skills/)"
            echo "  codex    Check OpenAI Codex skills (.agents/skills/)"
            echo "  claude   Check Claude Code skills (.claude/skills/)"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            echo "Usage: $0 --provider <github|opencode|cursor|codex|claude>" >&2
            exit 1
            ;;
    esac
done

if [ -z "$PROVIDER" ]; then
    echo "Error: --provider is required" >&2
    echo "Usage: $0 --provider <github|opencode|cursor|codex|claude>" >&2
    exit 1
fi

case "$PROVIDER" in
    github)
        SKILLS_REL=".github/skills"
        LABEL="GitHub Copilot"
        ;;
    opencode)
        SKILLS_REL=".opencode/skills"
        LABEL="OpenCode"
        ;;
    cursor)
        SKILLS_REL=".cursor/skills"
        LABEL="Cursor"
        ;;
    codex)
        SKILLS_REL=".agents/skills"
        LABEL="OpenAI Codex"
        ;;
    claude)
        SKILLS_REL=".claude/skills"
        LABEL="Claude Code"
        ;;
    *)
        echo "Error: unknown provider '$PROVIDER'" >&2
        echo "Supported providers: github, opencode, cursor, codex, claude" >&2
        exit 1
        ;;
esac

trap 'rm -rf "$TEMP_DIR"' EXIT

# Step 1: Save current generated skills before regenerating
SAVED_DIR="$TEMP_DIR/$SKILLS_REL"
mkdir -p "$SAVED_DIR"
if [ -d "$REPO_DIR/$SKILLS_REL" ]; then
    cp -R "$REPO_DIR/$SKILLS_REL"/. "$SAVED_DIR"/
fi

# Step 2: Regenerate fresh skills
echo "Regenerating fresh skills..."
"$SCRIPT_DIR/generate-skills.sh" --provider "$PROVIDER" >/dev/null

# Step 3: Compare saved output with freshly generated output
DIFF_FOUND=0
if [ -d "$REPO_DIR/$SKILLS_REL" ]; then
    DIFF_OUTPUT=$(diff -rq "$SAVED_DIR" "$REPO_DIR/$SKILLS_REL" 2>&1 || true)
    if [ -n "$DIFF_OUTPUT" ]; then
        printf '%s\n' "$DIFF_OUTPUT" | sed 's/^/MISMATCH: /'
        DIFF_FOUND=1
    fi
else
    if find "$SAVED_DIR" -mindepth 1 | grep -q .; then
        echo "MISMATCH: $SKILLS_REL (skill directory removed)"
        DIFF_FOUND=1
    fi
fi

if [ "$DIFF_FOUND" -eq 1 ]; then
    echo ""
    echo "Error: generated skills are out of sync with commands/. Run scripts/generate-skills.sh to fix." >&2
    exit 1
else
    echo "All generated skills for $LABEL are in sync with commands/."
    exit 0
fi
