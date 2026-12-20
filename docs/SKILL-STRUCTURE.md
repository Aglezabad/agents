# How to create a skill

In this repository, Agent Skills are **generated from command definitions**.
There is no standalone `skills/` source directory: the only source of truth is
`commands/*.txt`. Each source produces one single-file skill at
`<provider-staging>/<slug>/SKILL.md`.

Current state of the repo:

- `scripts/generate-skills.sh` / `generate-skills.bat` read every
  `commands/*.txt` file.
- Generated skill directories are staging artifacts and are gitignored in
  `.github/`, `.opencode/`, `.cursor/`, `.agents/` and `.claude/`. Do not edit or
  commit them.
- Command definitions live in `commands/<ID>.txt`.
- Skills are currently single-file: only `SKILL.md` is generated. Auxiliary
  files such as `references/` or `scripts/` are not part of the current
  generator contract.
- Skills are self-contained and do **not** inject `preambles/`. Never add a
  `[**PREAMBLES**]` marker to a skill source.

For the full command metadata and generation contract, see
[`COMMAND-STRUCTURE.md`](COMMAND-STRUCTURE.md).

## 1. File location and name

```text
commands/<ID>.txt
```

- One skill per file.
- `ID` may contain `A-Z`, `a-z`, `0-9`, `_` and `-`; other characters are
  stripped by the generator.
- The skill slug is `ID` lowercased with `_` replaced by `-`:
  `FEATURE` -> `feature`, `RUN_CHECKS` -> `run-checks`.
- The slug must match `^[a-z0-9]+(-[a-z0-9]+)*$`, be at most 64 characters,
  and becomes the generated skill directory name.
- Two sources that map to the same slug make generation fail loudly instead of
  overwriting a skill.

## 2. Metadata header

The lines **before the first blank line** are metadata, not skill content:

```text
ID: FEATURE
NAME: feature
DESCRIPTION: Plan, implement and review a feature through PLANNER, ALPHA and OMEGA with validation gates.
ARGUMENT-HINT: [feature request]
```

| Field | Required | Notes |
|---|---|---|
| `ID` | Yes | Source of the slug and the generated `name` frontmatter field. Missing or empty skips the file with a warning. |
| `NAME` | No | Display heading only (`# NAME`); falls back to `ID`. Frontmatter `name` always uses the slug. |
| `DESCRIPTION` | Yes | Becomes the skill `description`. Missing or empty skips the file with a warning. |
| `ARGUMENT-HINT` | No | Emitted as `argument-hint` frontmatter when present. |

Only the first match of each key is read. Trailing whitespace is trimmed.
Descriptions and argument hints are emitted as double-quoted YAML scalars with
backslashes and double quotes escaped.

## 3. Body

Everything after the first blank line is the prompt body, copied after the
`# <NAME>` heading. The body must be non-empty and should contain the full
workflow, constraints and closing report format for the skill.

The existing flow command uses this skeleton:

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
Required report: status, approvals, changed files, checks/tests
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

- The selected provider's staging directory is cleaned before writing, so
  removed or renamed sources do not leave stale skill directories.
- If `commands/` does not exist, generation reports zero skills and leaves an
  empty staging directory.
- The generator validates slugs, emits valid YAML frontmatter, and fails loudly
  on duplicate slugs or empty bodies.

## 5. Provider paths and invocation

| Provider | Staging path in `agents` | Global install target | Invocation |
|---|---|---|---|
| GitHub Copilot | `.github/skills/<slug>/SKILL.md` | `~/.copilot/skills/` | `/name` |
| OpenCode | `.opencode/skills/<slug>/SKILL.md` | `~/.config/opencode/skills/` | `@skill-id` / skill tool |
| Cursor | `.cursor/skills/<slug>/SKILL.md` | `~/.cursor/skills/` | `/name` |
| OpenAI Codex | `.agents/skills/<slug>/SKILL.md` | `~/.agents/skills/` | `$skill` / `/skills` |
| Claude Code | `.claude/skills/<slug>/SKILL.md` | `~/.claude/skills/` | `/name` |

All staging directories are gitignored. Do not commit generated skill files.

## 6. Generate, install and verify

**Linux / macOS / WSL:**

```bash
./scripts/generate-skills.sh --provider <github|opencode|cursor|codex|claude>
./scripts/install-skills.sh --provider <github|opencode|cursor|codex|claude>
./scripts/check-sync-skills.sh --provider <github|opencode|cursor|codex|claude>
```

**Windows:**

```batch
scripts\generate-skills.bat --provider <github|opencode|cursor|codex|claude>
scripts\install-skills.bat --provider <github|opencode|cursor|codex|claude>
scripts\check-sync-skills.bat --provider <github|opencode|cursor|codex|claude>
```

- `generate-skills` writes only the selected provider's staging directory.
- `install-skills` regenerates first, then recursively copies each `<slug>/`
  directory to the global target. It overwrites generated skill files but does
  not delete unrelated user skills.
- `check-sync-skills` saves the current staging output, regenerates, and
  compares recursively. It exits 0 only when new, changed and removed skill
  files match `commands/`.

## 7. Adding a skill

1. Create `commands/<ID>.txt` with the metadata header and body.
2. Keep it self-contained: no `[**PREAMBLES**]` marker.
3. Run `generate-skills` and `check-sync-skills` for all five providers.
4. Commit the source file and any documentation/tests. Do not commit generated
   skill files.

## Checklist

- [ ] `commands/<ID>.txt` exists with `ID`, `DESCRIPTION` and optional `NAME` / `ARGUMENT-HINT`
- [ ] First blank line separates metadata from the body
- [ ] Slug is lowercase kebab-case, at most 64 characters and unique
- [ ] Body is non-empty, self-contained and has no `[**PREAMBLES**]` marker
- [ ] Body contains gates, bounded loops and fail-loud reporting where applicable
- [ ] All five providers generated and `check-sync-skills` passes
- [ ] No generated skill file is committed
- [ ] Generated staging output is left untouched (it is recreated by the scripts)

## Example: minimal skill

```text
ID: CHECK_DOCS
NAME: check-docs
DESCRIPTION: Verify that public symbols are documented.
ARGUMENT-HINT: [path or module]

# COMMAND DEFINITION

## ROLE
You review documentation coverage for the requested path or module.

## INPUT PRECONDITION
If no path or module is supplied, ask for one and stop. Do not edit files.

## WORKFLOW
1. Inspect the requested scope and list public symbols without documentation.
2. Report gaps as a list, most severe first.

## RULES
- Never modify files.
- Report only verified gaps with file and line references.

## FINALLY
State the number of gaps found and the checks performed.
```
