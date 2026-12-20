#!/bin/sh
# Install command skills globally
# Runs generate-skills.sh first, then copies skills to the user's provider directory.
#
# Usage: ./scripts/install-skills.sh --provider <github|opencode|cursor|codex|claude>

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PROVIDER=""
SKILLS_REL=""
TARGET_DIR=""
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
            echo "  github   Generate .github/skills/ and install to ~/.copilot/skills/"
            echo "  opencode Generate .opencode/skills/ and install to ~/.config/opencode/skills/"
            echo "  cursor   Generate .cursor/skills/ and install to ~/.cursor/skills/"
            echo "  codex    Generate .agents/skills/ and install to ~/.agents/skills/"
            echo "  claude   Generate .claude/skills/ and install to ~/.claude/skills/"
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

if [ -z "${HOME:-}" ]; then
    echo "Error: HOME is not set" >&2
    exit 1
fi

case "$PROVIDER" in
    github)
        SKILLS_REL=".github/skills"
        TARGET_DIR="$HOME/.copilot/skills"
        LABEL="GitHub Copilot"
        ;;
    opencode)
        SKILLS_REL=".opencode/skills"
        TARGET_DIR="$HOME/.config/opencode/skills"
        LABEL="OpenCode"
        ;;
    cursor)
        SKILLS_REL=".cursor/skills"
        TARGET_DIR="$HOME/.cursor/skills"
        LABEL="Cursor"
        ;;
    codex)
        SKILLS_REL=".agents/skills"
        TARGET_DIR="$HOME/.agents/skills"
        LABEL="OpenAI Codex"
        ;;
    claude)
        SKILLS_REL=".claude/skills"
        TARGET_DIR="$HOME/.claude/skills"
        LABEL="Claude Code"
        ;;
    *)
        echo "Error: unknown provider '$PROVIDER'" >&2
        echo "Supported providers: github, opencode, cursor, codex, claude" >&2
        exit 1
        ;;
esac

echo "Running skill generator for provider: $PROVIDER..."
"$SCRIPT_DIR/generate-skills.sh" --provider "$PROVIDER"

STAGING_DIR="$REPO_DIR/$SKILLS_REL"
if [ ! -d "$TARGET_DIR" ]; then
    echo "Creating target directory: $TARGET_DIR"
    mkdir -p "$TARGET_DIR"
fi

echo "Installing skills to $TARGET_DIR..."
count=0
for skill_dir in "$STAGING_DIR"/*; do
    [ -d "$skill_dir" ] || continue
    slug=$(basename "$skill_dir")
    mkdir -p "$TARGET_DIR/$slug"
    cp -R "$skill_dir"/. "$TARGET_DIR/$slug/"
    echo "  Installed: $slug"
    count=$((count + 1))
done

echo "Done. Installed $count skills globally for $LABEL."
