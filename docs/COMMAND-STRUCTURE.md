# How to structure a flow command

Command definitions live in `commands/` of this repository as agnostic plain-text
sources. They generate Agent Skills for every supported provider. Generated
skills are local staging artifacts and are gitignored; global installation
copies them to documented user-level skill directories.

Public definitions use `commands/<ID>.txt`. Private definitions developed in the
private `agents-plus` repository use `<ID>.plus.txt`; copy them manually into
`commands/` and keep the suffix. The path `commands/*.plus.txt` is gitignored,
analogous to `agents/*.plus.txt`.

## 1. File location and name

```text
commands/<ID>.txt
commands/<ID>.plus.txt   # private source copied from agents-plus, gitignored
```

- One command per file, for example `commands/FEATURE.plus.txt`.
- `ID` may contain `A-Z`, `a-z`, `0-9`, `_` and `-`. The generated slug is the
  ID lowercased with `_` replaced by `-` (`FEATURE` -> `feature`,
  `RUN_CHECKS` -> `run-checks`).
- The slug must match `^[a-z0-9]+(-[a-z0-9]+)*$`, be at most 64 characters,
  and equal the generated skill directory name.
- Two source files that produce the same slug make the generator fail loudly;
  it never silently overwrites a skill.

## 2. Metadata header

The lines **before the first blank line** are metadata:

```text
ID: FEATURE
NAME: feature
DESCRIPTION: Plan, implement and review a feature through PLANNER, ALPHA and OMEGA with validation gates.
ARGUMENT-HINT: [feature request]
```

| Field | Required | Notes |
|---|---|---|
| `ID` | Yes | Source of the skill slug and `name` field. Missing or empty skips the file with a warning. |
| `NAME` | No | Display/heading name; falls back to `ID`. Emitted as the `# NAME` heading only (`name` frontmatter uses the slug). |
| `DESCRIPTION` | Yes | Becomes the skill `description`; missing or empty skips the file with a warning. |
| `ARGUMENT-HINT` | No | Becomes `argument-hint` frontmatter when present. |

Only the first match of each key is read. Trailing whitespace is trimmed.
Descriptions and argument hints are emitted as double-quoted YAML scalars with
backslashes and double quotes escaped.

## 3. Body

Everything after the first blank line is the command prompt body, copied after
the `# <NAME>` heading. The body must be non-empty.

Commands are self-contained skills and do **not** inject preambles. Do not add a
`[**PREAMBLES**]` marker to command files.

The example `FEATURE` body uses this skeleton:

```markdown
# COMMAND DEFINITION
## ROLE
What flow the main agent orchestrates and which subagents are required.

## INPUT PRECONDITION
How to read the invocation arguments and when to stop/ask.

## WORKFLOW
Phases with explicit gates:
- validation after each phase;
- user approval before implementation and before remediation;
- bounded retry loops;
- loud stop on unresolved failures.

## RULES
Hard constraints: never skip gates or claim unverified checks.

## FINALLY
Required per-phase report: status, approvals, changed files, checks/tests
(pass/fail/skipped), review findings and unresolved items.
```

## 4. Generated skill contract

```markdown
---
name: <slug>
description: "<DESCRIPTION>"
argument-hint: "<ARGUMENT-HINT>"   # only when provided
---

# <NAME>

<body>
```

Generation rules:

- Clean the target provider's staging directory before writing, so removed or
  renamed commands do not leave stale skill directories.
- If `commands/` does not exist, report zero generated skills and leave an empty
  staging directory.
- Validate the slug, emit valid YAML frontmatter, and fail loudly on collisions
  or empty bodies.

## 5. Provider paths and invocation

| Provider | Staging path in `agents` | Global install target | Invocation |
|---|---|---|---|
| GitHub Copilot | `.github/skills/<slug>/SKILL.md` | `~/.copilot/skills/` | `/name` |
| OpenCode | `.opencode/skills/<slug>/SKILL.md` | `~/.config/opencode/skills/` | `@skill-id` / skill tool |
| Cursor | `.cursor/skills/<slug>/SKILL.md` | `~/.cursor/skills/` | `/name` |
| OpenAI Codex | `.agents/skills/<slug>/SKILL.md` | `~/.agents/skills/` | `$skill` / `/skills` |
| Claude Code | `.claude/skills/<slug>/SKILL.md` | `~/.claude/skills/` | `/name` |

All staging directories are gitignored in this repository. Do not commit
generated skill files.

## 6. Generate, install and verify

```bash
# Linux / macOS / WSL
./scripts/generate-skills.sh --provider <github|opencode|cursor|codex|claude>
./scripts/install-skills.sh --provider <github|opencode|cursor|codex|claude>
./scripts/check-sync-skills.sh --provider <github|opencode|cursor|codex|claude>
```

```batch
:: Windows
scripts\generate-skills.bat --provider <github|opencode|cursor|codex|claude>
scripts\install-skills.bat --provider <github|opencode|cursor|codex|claude>
scripts\check-sync-skills.bat --provider <github|opencode|cursor|codex|claude>
```

- `generate-skills` writes only the selected provider's staging directory.
- `install-skills` regenerates, then recursively copies each `<slug>/` directory
  to the documented global target. It overwrites generated skill files but does
  not delete unrelated user skills.
- `check-sync-skills` regenerates and compares the previous staging output
  recursively; it exits 0 only when new, changed and removed skill files match.

## 7. Adding a command

Public commands:

1. Create `commands/<ID>.txt` with the metadata header and body.
2. Keep it self-contained: no `[**PREAMBLES**]` marker.
3. Add tests/documentation if needed.
4. Run all five providers through `generate-skills` and `check-sync-skills`.

Private commands from `agents-plus`:

1. Develop and keep the source in `agents-plus` as `commands/<ID>.plus.txt`.
2. Copy it manually into `agents/commands/`, keeping the `.plus.txt` suffix.
   That path is gitignored and must not be committed here.
3. Run the same scripts from this `agents` repository.
4. Do not commit the copied source or generated skill files to `agents`.

## Checklist

- [ ] `commands/<ID>.txt` (public) or `commands/<ID>.plus.txt` (private, ignored) present with `ID`, `DESCRIPTION` and optional `NAME` / `ARGUMENT-HINT`
- [ ] First blank line separates metadata from the body
- [ ] Body contains gates, bounded loops and fail-loud reporting where applicable
- [ ] No `[**PREAMBLES**]` marker
- [ ] All five providers generated and `check-sync-skills` passes
- [ ] No private `.plus.txt` source or generated skill file committed to `agents`
