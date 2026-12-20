# agents

A universal agent prompt repository for GitHub Copilot, OpenCode, Cursor, Codex, and Claude Code.

## Available Agents

- **ALPHA** — code generator (implement features, produce code + tests)
- **OMEGA** — code reviewer (review diffs/PRs for correctness and tests)
- **PARANOIA** — security reviewer (security-focused audits and remediation)
- **PERFO** — performance reviewer (optimizations for constrained systems)
- **BIGBOSS** — SOLID principle checker and fixer (detects violations and proposes refactors)
- **GOODREST** — REST API good practices analyzer
- **UNCLEBOB** — clean code reviewer (readability, maintainability, and code quality principles)
- **IOSGUIDER** — iOS, iPhone Duo, and CarPlay design-guidelines reviewer for projects and provided images; also checks App Store submission compliance
- **DEPCHECKER** — dependency reviewer (lists dependencies, detects unused ones, checks license compliance and copyleft/viral license risks, lists compliance changes)

## Supported Providers

- [GitHub Copilot](https://github.com/features/copilot)
- [OpenCode](https://opencode.ai)
- [Cursor](https://cursor.com)
- [OpenAI Codex](https://github.com/openai/codex)
- [Claude Code](https://claude.ai/code)

## How It Works

Agent definitions are stored as plain text in `agents/`. Provider-specific files are generated from this single source of truth using shell/batch scripts.

### Generate Provider Files

**You must specify a provider.** No default is assumed.

**Linux / macOS / WSL:**
```bash
# GitHub Copilot
./scripts/generate.sh --provider github

# OpenCode
./scripts/generate.sh --provider opencode

# Cursor
./scripts/generate.sh --provider cursor

# GitHub Codex
./scripts/generate.sh --provider codex

# Claude Code
./scripts/generate.sh --provider claude
```

**Windows:**
```batch
:: GitHub Copilot
scripts\generate.bat --provider github

:: OpenCode
scripts\generate.bat --provider opencode

:: Cursor
scripts\generate.bat --provider cursor

:: GitHub Codex
scripts\generate.bat --provider codex

:: Claude Code
scripts\generate.bat --provider claude
```

This generates files in the provider's expected directory:
- `.github/agents/*.agent.md` — GitHub Copilot
- `.opencode/agents/*.md` — OpenCode (`mode: all`, usable as primary or subagent)
- `.cursor/agents/*.md` — Cursor (lowercase kebab-case names)
- `.codex/agents/*.toml` — GitHub Codex custom agents (lowercase kebab-case names)
- `.claude/agents/*.md` — Claude Code (lowercase kebab-case names)
- `AGENTS.md` — human-readable master index (always generated)

Claude Code, Cursor and Codex output names are derived from the source ID,
lowercased with `_` replaced by `-` (for example `ALPHA` becomes `alpha`).
GitHub Copilot and OpenCode keep the source ID and `NAME`.

### Install Agents Globally

**You must specify a provider.**

**Linux / macOS / WSL:**
```bash
# OpenCode
./scripts/install.sh --provider opencode

# Cursor
./scripts/install.sh --provider cursor

# Claude Code
./scripts/install.sh --provider claude

# GitHub Copilot
./scripts/install.sh --provider github

# GitHub Codex
./scripts/install.sh --provider codex
```

**Windows:**
```batch
:: OpenCode
scripts\install.bat --provider opencode

:: Cursor
scripts\install.bat --provider cursor

:: Claude Code
scripts\install.bat --provider claude

:: GitHub Copilot
scripts\install.bat --provider github

:: GitHub Codex
scripts\install.bat --provider codex
```

Installed files go to the documented user-level locations:

- GitHub Copilot: `~/.copilot/agents/`
- OpenCode: `~/.config/opencode/agents/`
- Cursor: `~/.cursor/agents/`
- Codex: `~/.codex/agents/`
- Claude Code: `~/.claude/agents/`

### Verify Synchronization

**You must specify a provider.**

**Linux / macOS / WSL:**
```bash
./scripts/check-sync.sh --provider github
./scripts/check-sync.sh --provider opencode
./scripts/check-sync.sh --provider cursor
./scripts/check-sync.sh --provider codex
./scripts/check-sync.sh --provider claude
```

**Windows:**
```batch
scripts\check-sync.bat --provider github
scripts\check-sync.bat --provider opencode
scripts\check-sync.bat --provider cursor
scripts\check-sync.bat --provider codex
scripts\check-sync.bat --provider claude
```

Exits with code 0 if generated files match `agents/`, or 1 if any file is out of sync.

## Commands

Flow commands are defined as agnostic plain-text files in `commands/*.txt` and
generated as Agent Skills for every provider. Public command definitions live in
`commands/<ID>.txt`. Private definitions developed in the
[`agents-plus`](https://univunix.com/aglezabad/agents-plus) repository use the
`<ID>.plus.txt` suffix; copy them manually into `commands/` (gitignored via
`commands/*.plus.txt`), exactly like `agents/*.plus.txt`.

Command bodies are self-contained: they do not inject `preambles/`.

Generate, install and verify command skills:

```bash
# Linux / macOS / WSL
./scripts/generate-skills.sh --provider opencode
./scripts/install-skills.sh --provider opencode
./scripts/check-sync-skills.sh --provider opencode
```

```batch
:: Windows
scripts\generate-skills.bat --provider opencode
scripts\install-skills.bat --provider opencode
scripts\check-sync-skills.bat --provider opencode
```

`--provider` accepts `github`, `opencode`, `cursor`, `codex` or `claude`.
Generated skills are staged in gitignored provider directories and installed
globally as follows:

| Provider | Staging path | Global install target | Invocation |
|---|---|---|---|
| GitHub Copilot | `.github/skills/<slug>/SKILL.md` | `~/.copilot/skills/` | `/name` |
| OpenCode | `.opencode/skills/<slug>/SKILL.md` | `~/.config/opencode/skills/` | `@skill-id` / skill tool |
| Cursor | `.cursor/skills/<slug>/SKILL.md` | `~/.cursor/skills/` | `/name` |
| OpenAI Codex | `.agents/skills/<slug>/SKILL.md` | `~/.agents/skills/` | `$skill` / `/skills` |
| Claude Code | `.claude/skills/<slug>/SKILL.md` | `~/.claude/skills/` | `/name` |

Installing overwrites generated skill files but does not delete unrelated user
skills. See [`docs/COMMAND-STRUCTURE.md`](docs/COMMAND-STRUCTURE.md) for source
metadata, slug rules and generation details.

## Preambles

Optional behavior blocks in `preambles/` are injected into every generated agent file at the location of the `[**PREAMBLES**]` marker — the marker line is replaced by the preamble content. **All preambles are included by default.** If an agent file has no marker, preambles are skipped for that agent.

| Preamble | Purpose |
|----------|---------|
| `compact-thinking` | Keeps internal reasoning compact and responds in the user's language |
| `tokenomics` | Avoids filler and unnecessary rewrites; explains "why", never "what" |

Preambles are concatenated in file-name order, so `compact-thinking` is injected before `tokenomics`.

### Skipping preambles

Pass `--no-preamble` to exclude preambles. It accepts a comma-separated list of preamble names, or `all` to skip every preamble. With no value it also skips all preambles.

**Linux / macOS / WSL:**
```bash
# Skip only compact-thinking
./scripts/generate.sh --provider opencode --no-preamble compact-thinking

# Skip all preambles
./scripts/generate.sh --provider opencode --no-preamble all
```

**Windows:**
```batch
:: Windows equivalents
scripts\generate.bat --provider opencode --no-preamble compact-thinking
scripts\generate.bat --provider opencode --no-preamble all
```

To add a new preamble, drop a `name.txt` file in `preambles/`; it is picked up automatically.

## Adding or Editing Agents

1. Edit the corresponding file in `agents/` — keep the `[**PREAMBLES**]` marker where preambles should be injected
2. Run `scripts/generate.sh --provider <name>` (or `.bat`)
3. Commit both `agents/` and the generated files

See [`docs/AGENT-STRUCTURE.md`](docs/AGENT-STRUCTURE.md) for the full file format (metadata header, body skeleton, preamble marker, tests) and a minimal example, and [`docs/COMMAND-STRUCTURE.md`](docs/COMMAND-STRUCTURE.md) for command definitions generated as provider skills.

## Usage

All generated agents are available as subagents:

- **GitHub Copilot:** prefix requests with `AGENT: <NAME> — <task>`; custom
  agents can also be invoked by the subagent/delegation tool
- **OpenCode:** agents are available after installation as primary agents and
  subagents (`mode: all`); ask the primary agent to use `<ID>` as a subagent
- **Cursor:** use lowercase names (`/alpha`), or ask the agent to delegate to
  the `alpha` subagent
- **Claude Code:** ask Claude to delegate to the lowercase subagent name (for
  example `alpha`)
- **Codex:** ask Codex to delegate to the custom agent by its lowercase name
  (for example `alpha`)

See `AGENTS.md` for full agent prompts and recommended workflows.
