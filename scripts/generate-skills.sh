#!/bin/sh
# Command skill generator (POSIX Shell)
# Reads commands/*.txt (including manually copied *.plus.txt sources) and
# generates provider Agent Skills.
#
# Usage: ./scripts/generate-skills.sh --provider <github|opencode|cursor|codex|claude>

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
COMMANDS_DIR="$REPO_DIR/commands"

PROVIDER=""
SKILLS_REL=""
SKILLS_DIR=""
LABEL=""

yaml_escape() {
    printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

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
            echo "  github   Generate GitHub Copilot skills in .github/skills/"
            echo "  opencode Generate OpenCode skills in .opencode/skills/"
            echo "  cursor   Generate Cursor skills in .cursor/skills/"
            echo "  codex    Generate OpenAI Codex skills in .agents/skills/"
            echo "  claude   Generate Claude Code skills in .claude/skills/"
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

SKILLS_DIR="$REPO_DIR/$SKILLS_REL"

# Clean only the target provider staging directory
if [ -d "$SKILLS_DIR" ]; then
    rm -rf "$SKILLS_DIR"
fi
mkdir -p "$SKILLS_DIR"

if [ ! -d "$COMMANDS_DIR" ]; then
    echo "No commands directory found; generated 0 skills for $LABEL ($SKILLS_REL)"
    exit 0
fi

count=0
for command_file in "$COMMANDS_DIR"/*.txt; do
    [ -e "$command_file" ] || continue

    # Metadata is the lines before the first blank line
    meta=$(awk 'BEGIN{done=0} {sub(/\r$/, "")} done {next} /^[[:space:]]*$/ {done=1; next} {print}' "$command_file")

    get_meta() {
        printf '%s\n' "$meta" | awk -v key="$1" '
            index($0, key ":") == 1 {
                line = $0
                sub("^" key ":[[:space:]]*", "", line)
                sub(/[[:space:]]+$/, "", line)
                print line
                exit
            }'
    }

    cmd_id=$(printf '%s' "$(get_meta ID)" | tr -cd 'A-Za-z0-9_-')
    cmd_name=$(get_meta NAME)
    cmd_desc=$(get_meta DESCRIPTION)
    arg_hint=$(get_meta ARGUMENT-HINT)

    if [ -z "$cmd_id" ] || [ -z "$cmd_desc" ]; then
        echo "Warning: skipping $command_file (missing ID or DESCRIPTION)" >&2
        continue
    fi

    if [ -z "$cmd_name" ]; then
        cmd_name="$cmd_id"
    fi

    slug=$(printf '%s' "$cmd_id" | tr '[:upper:]' '[:lower:]' | tr '_' '-')
    if [ -z "$slug" ] || [ "${#slug}" -gt 64 ] || ! printf '%s\n' "$slug" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'; then
        echo "Error: $command_file has invalid command ID '$cmd_id'; expected a lowercase kebab-case slug up to 64 characters" >&2
        exit 1
    fi

    skill_file="$SKILLS_DIR/$slug/SKILL.md"
    if [ -e "$skill_file" ]; then
        echo "Error: $command_file maps to already generated $SKILLS_REL/$slug/SKILL.md (duplicate slug '$slug')" >&2
        exit 1
    fi

    # Body is everything after the first blank line
    body=$(awk 'BEGIN{found=0} {sub(/\r$/, "")} !found && /^[[:space:]]*$/ {found=1; next} found {print}' "$command_file")
    if [ -z "$body" ]; then
        echo "Error: $command_file has no body after metadata" >&2
        exit 1
    fi

    mkdir -p "$SKILLS_DIR/$slug"
    {
        printf '%s\n' "---"
        printf 'name: %s\n' "$slug"
        printf 'description: "%s"\n' "$(yaml_escape "$cmd_desc")"
        if [ -n "$arg_hint" ]; then
            printf 'argument-hint: "%s"\n' "$(yaml_escape "$arg_hint")"
        fi
        printf '%s\n' "---"
        printf '\n# %s\n\n' "$cmd_name"
        printf '%s\n' "$body"
    } > "$skill_file"

    count=$((count + 1))
done

echo "Generated $count skills for $LABEL ($SKILLS_REL)"
