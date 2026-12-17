# Plan 0002 — Make generated agents usable as subagents in every provider

> **Status: IMPLEMENTED** (2026-12-17) — implemented by `AGENT: ALPHA`.

## Context

This repository stores one plain-text definition per agent in `agents/*.txt` and
generates provider-specific files from `scripts/generate.sh` / `generate.bat`.
The generated files are expected to be loadable by each toolchain, including as
**subagents** (delegated child agents).

Current output is a uniform Markdown file with only `name` and `description`
frontmatter for every provider. That is not sufficient for all providers:

| Provider | Current output | Issue |
|---|---|---|
| GitHub Copilot | `.github/agents/<ID>.agent.md` with `name`, `description` | Already subagent-capable: omitting `tools` enables all tools including `agent`/`task`, and `disable-model-invocation` defaults to `false`. No format change needed. |
| OpenCode | `.opencode/agents/<ID>.md` with `name`, `description` | V2 custom agents default to `mode: primary`; must set `mode: all` to be selectable by the subagent tool while remaining usable as primary. |
| Cursor | `.cursor/agents/<ID>.md` with `name`, `description` | Docs use lowercase-hyphen names; current uppercase filenames/frontmatter names are not guaranteed valid. |
| Claude Code | `.claude/agents/<ID>.md` with `name`, `description` | Docs/compatibility reference require/expect lowercase-hyphen names. Current uppercase files may fail to load or display. |
| Codex | `.codex/agents/<ID>.md` with `name`, `description` | Codex custom agents must be standalone **TOML** files (`name`, `description`, `developer_instructions`). Markdown files are not loaded as custom agents. |

Additionally, `install.sh` / `install.bat` copy compiled files into directories
that are not the documented user-level locations for Claude Code, Cursor, Codex
or Copilot, so installed agents are not discovered as subagents.

Decisions confirmed with the user:

1. OpenCode uses `mode: all`.
2. Claude Code, Cursor and Codex output uses lowercase kebab-case names
   (`ALPHA` -> `alpha`, `FOO_BAR` -> `foo-bar`); source IDs in `agents/` and
   GitHub/OpenCode names remain unchanged.
3. Codex output replaces Markdown with TOML (stale `.codex/agents/*.md` removed).
4. Global install paths are fixed to documented provider locations.

## Goal / success criteria

1. Every generated agent file is valid for its provider and can be invoked as a
   subagent (and, where applicable, remains selectable as primary).
2. Re-running the generator for all five providers produces deterministic,
   valid output; `check-sync.sh` passes for each provider.
3. Codex output is valid TOML with the full prompt body in
   `developer_instructions`.
4. OpenCode output contains `mode: all`.
5. Claude Code and Cursor output uses lowercase kebab-case filenames and `name`
   fields.
6. `install.sh` and `install.bat` copy each provider's output to its documented
   user-level directory.
7. README, docs and the generated `AGENTS.md` usage notes describe the correct
   formats and subagent invocation.

## Provider output contract

For every source `agents/<ID>.txt` (metadata: `ID`, `NAME`, `DESCRIPTION`;
body after first blank line, with `[**PREAMBLES**]` injection):

| Provider | Output path | Filename | Frontmatter / fields |
|---|---|---|---|
| GitHub Copilot | `.github/agents/` | `<ID>.agent.md` (unchanged, e.g. `ALPHA.agent.md`) | `name: <NAME>`, `description: <DESCRIPTION>` (unchanged) |
| OpenCode | `.opencode/agents/` | `<ID>.md` (unchanged) | `name: <NAME>`, `description: <DESCRIPTION>`, **`mode: all`** |
| Cursor | `.cursor/agents/` | `<slug>.md` (e.g. `alpha.md`) | `name: <slug>`, `description: <DESCRIPTION>` |
| Claude Code | `.claude/agents/` | `<slug>.md` | `name: <slug>`, `description: <DESCRIPTION>` |
| Codex | `.codex/agents/` | `<slug>.toml` | TOML keys `name = "<slug>"`, `description = "<DESCRIPTION>"`, `developer_instructions = '''...'''` |

Where `slug` = `ID` lowercased with `_` replaced by `-` (IDs are already
sanitized to `A-Za-z0-9_-` by the generator).

The generated Markdown body remains `# <NAME>` followed by the preprocessed
source body, as today. For Codex, the same `# <NAME>` + body content becomes
the value of `developer_instructions`.

## Changes

### 1. `scripts/generate.sh`

- Add a slug helper for provider-specific naming:
  - Compute `agent_slug` from `agent_id` (`tr '[:upper:]' '[:lower:]'`, `tr '_' '-'`).
  - Use `agent_slug` only for `cursor`, `claude`, `codex` output filename and
    `name` field; keep `agent_id`/`agent_name` for GitHub, OpenCode and
    `AGENTS.md`.
  - Detect slug collisions (two source IDs mapping to the same slug) and fail
    loudly with a clear error instead of silently overwriting a file.
- Extend the provider config with a frontmatter/naming mode (e.g. a variable
  for provider-specific frontmatter lines and whether to use the slug) rather
  than duplicating the main loop:
  - OpenCode branch emits `mode: all` after `description`.
  - Cursor/Claude branches emit `name: <slug>` and use `<slug>.md`.
- Add Codex generation branch:
  - Output extension `toml`; clean both `*.toml` and `*.md` in
    `.codex/agents/` before generating so stale Markdown files from the old
    generator are removed.
  - Escape `description` as a TOML basic string (`\` -> `\\`, `"` -> `\"`, and
    any control characters handled). Use a single-line basic string.
  - Emit `developer_instructions` as a TOML multiline literal string (`'''`)
    so prompt content with Markdown backticks, quotes, backslashes, `$`, `%`
    and `!` is preserved verbatim. If the body contains `'''` (no current agent
    does), fall back to a properly escaped multiline basic string (`"""`) or
    fail with a clear error; do not silently corrupt the prompt.
  - Do not emit YAML frontmatter or the Markdown-specific header lines for
    Codex; place the `# <NAME>` heading inside `developer_instructions`.
- Ensure the reset/clean step removes stale files for the target extension
  (e.g. when Cursor/Claude names change from uppercase to lowercase, old
  `ALPHA.md` must not remain alongside `alpha.md`).
- Keep the `AGENTS.md` master index generation behavior; optionally update the
  footer "Usage rules" to note subagent invocation and the lowercase names used
  by Claude Code/Cursor/Codex.

### 2. `scripts/generate.bat`

Mirror all `generate.sh` changes:

- Same slug normalization for Cursor/Claude/Codex; fail on collisions.
- Same OpenCode `mode: all` frontmatter.
- Same Codex `.toml` writer with the same field order and escaping, and cleanup
  of both `*.toml` and `*.md` in `.codex/agents`.
- Be careful with existing delayed expansion (`!` characters) when writing
  agent bodies and TOML; verify generated Codex output matches the POSIX
  generator byte-for-byte for all current agents (normalize line endings if
  needed).
- Update help text to mention `.codex/agents/*.toml`.

### 3. `scripts/check-sync.sh` and `scripts/check-sync.bat`

- Change Codex provider extension from `md` to `toml` in the provider mapping
  and any help text.
- Keep comparison logic unchanged; regeneration for Codex will now produce
  `.toml` files.

### 4. `scripts/install.sh` and `scripts/install.bat`

Fix global target directories to the documented user-level locations:

| Provider | Target directory |
|---|---|
| GitHub Copilot / Copilot CLI | `~/.copilot/agents` (`%USERPROFILE%\.copilot\agents`) |
| OpenCode | `~/.config/opencode/agents` (already correct) |
| Cursor | `~/.cursor/agents` (`%USERPROFILE%\.cursor\agents`) |
| Codex | `~/.codex/agents` (`%USERPROFILE%\.codex\agents`) |
| Claude Code | `~/.claude/agents` (`%USERPROFILE%\.claude\agents`) |

- Update the per-provider extension mapping (Codex `toml`) and install loop so
  `.codex/agents/*.toml` files are copied.
- Update help text to show the new paths.
- Do not delete files in old global locations automatically; only report/copy
  to the correct destinations.

### 5. Documentation

- `README.md`:
  - Update generated-file list: `.codex/agents/*.toml` instead of `.md`.
  - Document naming: Claude Code/Cursor/Codex output uses lowercase kebab-case
    names derived from the source ID; GitHub/OpenCode keep the original ID.
  - Document OpenCode `mode: all` and Codex TOML custom-agent format.
  - Update the "Install Agents Globally" section / help path descriptions.
  - Update "Usage" with subagent invocation guidance per provider:
    - OpenCode: ask the primary agent to use the generated agent as a subagent.
    - Claude Code: delegate to the lowercase subagent name (e.g. `alpha`).
    - Cursor: invoke `/alpha` or ask the agent to use the `alpha` subagent.
    - Codex: ask Codex to delegate to the custom agent name (e.g. `alpha`).
    - GitHub Copilot: use the custom agent as before; it is available to the
      subagent/delegation tool.
- `docs/AGENT-STRUCTURE.md`:
  - Update the provider paths/extensions table (`codex` `.toml`).
  - Describe metadata-to-frontmatter mapping and lowercase kebab naming for
    Claude/Cursor/Codex.
  - Update the generation/check instructions and checklist accordingly.
- No edits to `agents/*.txt` are required for this feature.

## Risks and notes

- **Naming change is observable**: Claude Code/Cursor/Codex agents will be
  invoked by lowercase names (`alpha`) instead of uppercase (`ALPHA`). The
  source IDs and GitHub/OpenCode display names remain uppercase. Docs must be
  explicit about this.
- **Windows batch parity** is the main implementation risk: TOML escaping and
  case conversion in cmd must be tested against the POSIX output for every
  current agent.
- **TOML literal strings**: `'''` multiline literal strings are ideal for
  prompt bodies but cannot contain `'''`; the generator must fail clearly or
  use the escaped fallback rather than emitting invalid TOML.
- **Generated directories are gitignored** (`.github`, `.codex`, `.claude`,
  `.opencode`, `.cursor`, `AGENTS.md`); verification still requires running
  generation and `check-sync` locally for all providers.
- **Stale generated files**: the generator's directory cleanup must remove old
  uppercase/stale extension files, otherwise both old and new outputs could be
  discovered by a provider.
- **Global install paths**: existing agents previously installed to
  `~/.config/...` locations may remain there; users may need to remove stale
  copies manually, but the scripts must not delete unrelated user files.

## Verification

1. Run all providers:
   ```bash
   for p in github opencode cursor codex claude; do
     ./scripts/generate.sh --provider "$p"
     ./scripts/check-sync.sh --provider "$p"
   done
   ```
   Expect exit 0 for every provider.
2. Inspect generated output:
   - `.opencode/agents/ALPHA.md` frontmatter has `mode: all`.
   - `.claude/agents/alpha.md` and `.cursor/agents/alpha.md` exist, with
     `name: alpha`; uppercase files from the previous run are gone.
   - `.codex/agents/alpha.toml` exists and parses as valid TOML (e.g.
     `python3 -c 'import tomllib; ...'`), with `name`, `description` and
     `developer_instructions` matching the source body (including preambles).
   - `.codex/agents/*.md` no longer exists.
   - `.github/agents/ALPHA.agent.md` remains a valid existing custom agent
     format (no regression).
3. Verify `generate.bat`/`check-sync.bat`/`install.bat` logic by inspection and,
   if a Windows environment is available, run the same generate/check-sync
   loop and diff Codex TOML output against the POSIX output.
4. Check install script targets resolve to the documented paths above (run
   `install.sh --help` and inspect/copy output to temporary home if desired),
   and that Codex install copies `.toml` files.
5. Manual provider smoke test (where available):
   - Claude Code loads the `.claude/agents/alpha.md` subagent without debug
     errors and allows delegation to `alpha`.
   - Cursor lists `.cursor/agents/alpha.md` as a subagent and `/alpha` or
     delegation works.
   - OpenCode sees the agent as both primary and subagent (`mode: all`).
   - Codex recognizes `.codex/agents/alpha.toml` as a custom agent by name.
   - GitHub Copilot still discovers `.github/agents/ALPHA.agent.md` and can use
     it as a subagent.

## Task breakdown (suggested commit sequence)

1. `chg: generate provider-specific subagent-compatible agent outputs` —
   update `scripts/generate.sh` and `scripts/generate.bat` (OpenCode `mode: all`,
   lowercase slug naming for Cursor/Claude/Codex, Codex TOML output and cleanup).
2. `chg: update sync checks and install paths for provider formats` — update
   `scripts/check-sync.sh/.bat` and `scripts/install.sh/.bat` (Codex extension,
   documented global paths).
3. `docs: document provider subagent formats and invocation` — update
   `README.md`, `docs/AGENT-STRUCTURE.md`, and generator `AGENTS.md` usage
   footer if included.
4. Regenerate locally for all five providers and run `check-sync` for each as
   final verification (generated outputs are gitignored; no generated files
   need to be committed).
