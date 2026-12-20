# Plan 0003 — Add `COMMITTEE` decision command

> **Status: IMPLEMENTED** (2026-12-20) — implemented by `AGENT: ALPHA`.

## Context

The repository has no command for evaluating a decision from multiple
perspectives. The user wants a `committee` command/skill that, given a decision
to evaluate:

1. Asks the user up to four grouped clarifying questions about the decision
   substance if the question is too broad to be answered.
2. Consults four separate instances, each with a distinct lens preamble:
   - **Pragmatic**: fastest, simplest, most logical and most profitable path to
     the objective.
   - **Technical**: operational details, unknowns, and realistic execution
     requirements.
   - **Empathic**: effects on affected people, ethics, and long-term
     consequences.
   - **Tenth man / Devil's advocate**: assumes the other three are wrong and
     finds the reasons why.
3. Shows **all** decisions made by each instance, using **actual decision
   models/capabilities exposed by the executing toolchain** when available and
   when the question/options match their required input; otherwise uses
   transparent structured decision frameworks and says so. Different LLM models
   may be selected for the lens instances where the toolchain supports it.

The command is a prompt/workflow source in `commands/COMMITTEE.txt`, generated
into provider skills by the existing `*-skills` scripts. It is self-contained:
no `[**PREAMBLES**]` marker and no edits to `preambles/`.

## Goal / success criteria

1. `commands/COMMITTEE.txt` exists with a valid metadata header and a non-empty,
   self-contained body.
2. Generated skill slug is `committee` for all five providers.
3. The command has a hard input gate: it asks up to four grouped clarifying
   questions about decision substance only and **stops before convening the
   committee** when the decision is too broad or underspecified; it does not
   invent missing constraints or options, and never asks about model choice or
   model-specific data.
4. The body defines four explicit lens preambles and dispatch instructions for
   four fresh, isolated instances, in parallel where supported, without passing
   one lens's output to another.
5. If the toolchain cannot create isolated instances, the command fails loud
   before dispatch: it declares that independence is unavailable, dispatches
   nothing, and requires explicit user approval before any clearly labeled
   single-instance role simulation. It never presents a simulation as four
   independent decisions.
6. Before dispatch, the command discovers and selects available LLM models
   internally for the four lens instances where the toolchain supports model
   selection. Different verified models are selected across lenses where
   appropriate to reduce correlated bias, never guessed IDs, respecting user
   constraints and cost; if unavailable or restricted, the default model is used
   and disclosed. Model selection is not part of the question for the committee.
7. Available decision models/capabilities are matched against the frozen
   Decision Brief inputs and used **only** when the decision question/options
   match their required input format/schema. The command never distorts the
   question, invents options/labels/values, fabricates model output to fit a
   model, or asks the user to supply model-specific data. If none is available
   or inputs cannot be matched, it marks the model `skipped: <reason>`, says so
   explicitly, and falls back to a named structured decision framework.
8. Each lens uses the chair-provided decision-model output when a decision model
   is matched/available, or otherwise a named decision framework (weighted
   matrix, cost-benefit, feasibility/risk register, stakeholder/ethics
   analysis, pre-mortem/inversion) with explicit assumptions and no fabricated
   data. The chair invokes each matched model once, validates its schema/output,
   and passes the labeled output plus matched inputs to the lens; lenses report
   it verbatim and never re-invoke or invent decision-model output.
9. The final output presents every lens's full decision, any chair-provided
   decision-model output actually used (labeled with inputs, schema match and
   limitations), the cross-lens comparison/synthesis, and a disclosure of LLM
   models and decision models used, unavailable or skipped with reasons. Any
   chair recommendation is clearly separate from the four decisions.
10. `generate-skills.sh` and `check-sync-skills.sh` pass for `github`, `opencode`,
    `cursor`, `codex`, and `claude`; no generated file is committed.
11. No project files other than `commands/COMMITTEE.txt` and this plan document
    are changed.

## Scope

### In scope

- New `commands/COMMITTEE.txt`; implementation status is recorded in this plan
  document.
- Manual/static verification and generation checks for all providers.

### Non-goals

- No new agents in `agents/`, no new files in `preambles/`, no script changes.
- The command does not implement, edit files, run destructive commands, or
  apply the decision; it only advises. Applying a decision requires a separate
  explicit user request under normal repository rules.
- No new automated test harness for commands (none exists today).
- No changes to `README.md` or `docs/` (no public command list is maintained).

## Assumptions (accepted for implementation; non-blocking)

1. "Use decision models" means **use actual decision models/capabilities
   exposed by the executing toolchain when available**, and only when the
   decision question and options can be matched to each model's required input
   format/schema. If no suitable decision model is available or inputs cannot
   be matched, the command states that explicitly and falls back to transparent
   structured decision frameworks. It never distorts the question or invents
   options/labels to fit a model.
2. Selecting different LLM models across the four lens instances is appropriate
   where the toolchain supports model selection, using only models verified as
   available and allowed. Respect user constraints (explicit model, cost,
   latency, privacy/data policy); never guess model IDs. If selection is
   unavailable or restricted, use the default model and disclose that.
3. All four lenses run in one parallel round on the same neutral brief. Because
   the Tenth Man instance cannot see peer outputs without breaking isolation,
   its preamble targets the strongest conventional case implied by the brief
   and the likely pragmatic/technical/empathic arguments; synthesis then maps
   its objections against the actual returned decisions.
4. The command defaults to presenting all four views and a comparison rather
   than a forced single verdict. If the user asks for a recommendation, the
   chair may add one after presenting all four.
5. "Show all decisions" means each lens's full structured decision is shown, not
   only consensus points or a condensed table.

## Command design

### Metadata

```text
ID: COMMITTEE
NAME: committee
DESCRIPTION: Convene four independent perspectives (pragmatic, technical, empathic, tenth man) on a decision using available decision models and present all decisions.
ARGUMENT-HINT: [decision to evaluate]
```

### Body outline (`# COMMAND DEFINITION` skeleton)

- **ROLE**: You chair a committee of four independent instances (Pragmatic,
  Technical, Empathic, Tenth man). You clarify, freeze the brief, preflight and
  select available LLM models and decision models, dispatch, validate and
  present. You do not answer the decision yourself in place of the committee.

- **INPUT PRECONDITION**:
  - Read the decision text after the invocation and any user-provided context.
  - Build/check a Decision Brief: one-sentence decision question, objective and
    success criteria, options (including status quo unless excluded), hard
    constraints, affected people, time horizon, reversibility, known facts, and
    unknowns.
  - "Too broad/underspecified" triggers: multiple separate decisions; no
    objective; no plausible options; or a missing constraint that could change
    the ranking (budget, deadline, risk tolerance, non-negotiables).
  - Preflight the toolchain's exposed capabilities: list verified selectable
    LLM models and any decision-model capabilities with their required input
    formats/schemas. Model selection and model-required inputs are internal to
    the committee workflow, not part of the decision question. Clarification
    questions concern only decision substance (objective, options, constraints,
    affected people, horizon, known facts and unknowns); never ask the user to
    choose a model or supply model-specific data. If a decision model's
    required input/schema cannot be matched from the frozen brief, mark it
    `skipped: <reason>`, disclose why, and use the structured framework
    fallback; never treat this as a clarification trigger.
  - Ask at most 4 grouped clarifying questions (offer default assumptions/options
    to confirm). **Stop after asking; do not dispatch any lens in the same turn.**
  - If unknowns are low-impact, proceed with explicitly labeled assumptions.
    If the user explicitly says to proceed with available information, proceed
    and label assumptions.

- **WORKFLOW**:
  1. **Phase 1 — Clarify, freeze the Decision Brief, and preflight capabilities**.
     Record the capability inventory: selectable LLM models verified
     available/allowed, decision models with their required input schemas, and
     any capability not exposed by the toolchain. Run a pre-dispatch
     independence check for the ability to create four fresh isolated
     instances; if unavailable, loudly emit
     `INDEPENDENCE UNAVAILABLE: <toolchain reason>`, ask whether to stop or
     proceed with a clearly labeled single-instance role simulation, and
     dispatch nothing until the user explicitly approves that simulation.
     **Gate 1 (standalone heading)** validates: one decision question,
     objective, at least two options (or do-nothing vs change), constraints,
     and unknown log; no embedded recommendation; clarification gate resolved;
     and four isolated instances available or explicitly approved simulation.
     Stop before Phase 2 until Gate 1 passes.
  2. **Phase 2 — Select models and decision models, then dispatch four fresh
     instances**.
     - **LLM model selection**: where the toolchain supports choosing a model
       per instance, select from verified available/allowed models. Different
       models across lenses are appropriate to reduce correlated bias when they
       fit the user's constraints and cost; do not guess model IDs or use
       unverified/unauthorized models. If the user fixed a model, use it. If
       selection is unavailable or restricted, use the default model and record
       that fact. Record the model assigned to each lens for disclosure.
     - **Decision-model matching and chair-owned invocation**: for each
       available decision model, compare its required inputs/schema against the
       frozen brief. Use it only if the question, options and data map to the
       required input without changing or inventing them. Do not force labels,
       options, scores or probabilities to fit a model. If a model is
       unsuitable or inputs cannot be matched from the frozen brief, mark it
       `skipped: <reason>`, disclose why, and use the lens's structured
       framework fallback; never ask the user for model-specific data. The
       chair invokes each matched decision model once, validates the output
       against its schema, and includes the labeled output (model name, matched
       inputs/schema, output, limitations) in the corresponding lens dispatch
       prompt. On invocation failure or schema-invalid output, the chair retries
       once; if still failing, mark it unavailable/failed, fall back to the
       lens's named structured framework, and disclose the failure. Never
       fabricate decision-model output. Lenses use the provided output, report
       it verbatim and labeled, and never re-invoke or invent it.
     - **Dispatch**: use the toolchain's subagent/new-session/delegation
       facility. Launch four fresh isolated instances in parallel where
       supported. Each prompt contains only the frozen Decision Brief, that
       lens's preamble, the shared output template, any assigned LLM model, any
       chair-provided decision-model output with its matched inputs/schema and
       limitations (or `none`), and the read-only constraint. Instruct each lens
       to use the provided output as-is and not re-invoke or invent one. Do not
       include history, prior recommendations, or other lens outputs.
     - Lens preambles (defined verbatim in the command):
       - **PRAGMATIC**: optimize speed, simplicity, logic and payoff to the
         stated objective. Framework: cost-benefit/ROI and effort-impact/time-
         to-value; weighted matrix only with known criteria. Emphasize first
         actions, fastest viable path, and what can be deferred.
       - **TECHNICAL**: focus on operating details, hidden unknowns and
         realistic execution requirements. Framework: feasibility assessment,
         requirements/dependency checklist, risk register and unknown/assumption
         log, cheapest validation for each unknown, realistic range for effort
         and time.
       - **EMPATHIC**: focus on affected people, ethics and long-term effects.
         Framework: stakeholder impact map (benefit/harm/voice/consent), ethics
         checks (fairness, harm, autonomy, transparency, privacy, power) and
         second-order/long-term horizon analysis; propose mitigations and who
         must be consulted.
       - **TENTH MAN / DEVIL'S ADVOCATE**: assume the other three are wrong and
         find why. Framework: steelman then refute the strongest conventional
         case from the brief, pre-mortem, inversion, base rates, hidden
         assumptions and falsifying evidence. It must give reasons, not bare
         contrarianism, and state what would change its mind.
     - Shared output template for each lens: recommendation (one option or
       conditional), confidence (High/Medium/Low with reason), model used (LLM
       model name/ID or default/unavailable note), decision model used (name,
       matched inputs/schema, chair-provided labeled output reported verbatim,
       or `none` with reason, plus fallback framework; never re-invoke or
       invent model output), framework used (weights/scores or qualitative
       rationale, marking inputs as fact, assumption or unknown), key reasons,
       assumptions/unknowns, strongest weakness of its own view / what would
       change its mind, and first next step.
  3. **Gate 2 (standalone heading) — Validate committee returns** before
     presenting.
     - Require all four responses and every template field; reject fabricated
       numbers, citations, model outputs, or claims of evidence not supplied in
       the brief. For any decision-model output, verify the lens reported the
       chair-provided labeled output verbatim, that recorded inputs match the
       model's required schema, and that the output is labeled as
       model-generated with its limitations; reject re-invoked or invented
       output.
     - On a missing/invalid lens, retry that lens once with a fresh isolated
       instance (maximum 1 retry per lens), using the same assigned model and
       chair-provided decision-model inputs/output. If still missing, stop,
       report which lens failed and show completed raw outputs clearly labeled
       incomplete; do not synthesize a missing voice.
     - If a model ID, decision model or capability cannot be verified or invoked,
       do not substitute a guessed one; record `unavailable`/`restricted`/
       `skipped` with the reason and use the default/fallback where allowed.
     - Validate that the Phase 1 pre-dispatch independence check passed. If
       evidence shows isolated instances were not actually created, stop,
       loudly state `INDEPENDENCE UNAVAILABLE: <toolchain reason>`, and ask the
       user whether to stop or proceed with a clearly labeled single-instance
       role simulation. Never claim independence for the simulation.
  4. **Phase 3 — Present all decisions and synthesize**.
     - Present each lens's full structured decision under its own heading,
       including the lens's LLM model, any chair-provided decision-model output
       actually used (labeled, with inputs, schema match and limitations), and
       its framework, without cherry-picking or rewriting away dissent.
     - Then show a comparison matrix (lens, LLM model, decision model or
       fallback, recommendation, confidence, framework, key condition),
       convergences, conflicts, shared assumptions, unresolved unknowns, and
       gaps where the Tenth Man's critique lands on each lens.
     - Include a disclosure section listing: LLM model per lens; decision models
       used with their matched inputs/schema and verbatim output excerpts or
       summaries; and decision models/LLM models unavailable, restricted or
       skipped with reasons (including missing schema inputs or toolchain
       limits).
     - If the user asked what to do, add a clearly separated chair
       recommendation with weighting rationale and conditions; otherwise do not
       force a single verdict. Do not introduce facts absent from the lens
       outputs or brief.
     - Offer next steps; do not apply them.

- **RULES**:
  - Never convene the committee when the clarification gate is unresolved; ask
    at most 4 grouped questions, only about decision substance, never about
    model choice or model-specific data.
  - Never pass one lens's output to another lens, and never reuse a single
    conversation as multiple "independent" instances. If four fresh isolated
    instances are unavailable, loudly emit
    `INDEPENDENCE UNAVAILABLE: <toolchain reason>`, dispatch nothing, and
    require explicit user approval before any clearly labeled single-instance
    role simulation.
  - Use a decision model only when it is exposed by the toolchain, available,
    and its required input format matches the frozen brief. Never distort the
    question, invent options/labels, or fabricate outputs to fit a model. If
    unavailable or unmatched, mark it `skipped: <reason>`, disclose why, and
    use a transparent structured framework; never ask the user for
    model-specific data. The chair invokes matched models and supplies labeled
    output to lenses; lenses must not re-invoke or invent decision-model output.
  - Select LLM models only from models verified as available and allowed; never
    guess model IDs; respect user constraints, cost and privacy policy; use the
    default when selection is unavailable/restricted and disclose it.
  - Never fabricate data, costs, probabilities, stakeholders, citations or
    peer agreement. Distinguish fact, assumption and unknown.
  - No file edits, destructive commands or external actions by the chair or
    any lens; each dispatch prompt includes a read-only constraint.
  - Do not add any preamble injection marker; keep the command self-contained.
  - Fail loud on missing lenses, failed retries, unavailable independence,
    unavailable/unmatched models, or incomplete returns; do not silently drop a
    perspective or silently fake a capability.

- **FINALLY**:
  Report: clarification questions asked and answers/assumptions; pre-dispatch
  independence check result; dispatch mode (parallel independent / sequential
  fresh instances / explicitly approved single-instance simulation) and
  retries; each lens's status and assigned LLM model; decision models used,
  unavailable, restricted or skipped with reasons and schema-match notes;
  confirmation that all four full decisions and any decision-model output were
  shown; comparison outcome and unresolved unknowns; files modified (always
  none for this command); and the recommended next step or question for the
  user.

## Affected files / symbols

- **New**: `commands/COMMITTEE.txt` — source definition for the `committee`
  skill; header (`ID`, `NAME`, `DESCRIPTION`, `ARGUMENT-HINT`) and body sections
  `ROLE`, `INPUT PRECONDITION`, `WORKFLOW`, `RULES`, `FINALLY`, including the
  four lens preambles, model/decision-model selection rules and shared output
  template.
- **Generated, gitignored, not committed**:
  - `.github/skills/committee/SKILL.md`
  - `.opencode/skills/committee/SKILL.md`
  - `.cursor/skills/committee/SKILL.md`
  - `.agents/skills/committee/SKILL.md`
  - `.claude/skills/committee/SKILL.md`
- **No changes** to `scripts/`, `agents/`, `preambles/`, `README.md`, `docs/`,
  or `tests/`.

## Ordered implementation steps

1. Create `commands/COMMITTEE.txt` with the metadata header and body outlined
   above. Keep line wrapping and style consistent with `commands/FEATURE.plus.txt`
   / `docs/COMMAND-STRUCTURE.md`.
2. Self-check the source against the `docs/COMMAND-STRUCTURE.md` checklist:
   header before first blank line, non-empty body, `committee` slug, no marker,
   gates/bounded retry/fail-loud reporting present, clarification substance
   separation, pre-dispatch independence check, chair-owned decision-model
   matching/invocation/fallback, standalone Gate 1/Gate 2 headings.
3. Generate and verify all five providers with the existing scripts (below).
   Inspect the generated `SKILL.md` to confirm frontmatter, `# committee`
   heading and intact body.
4. Confirm `git status --short` shows only `commands/COMMITTEE.txt` as a new
   tracked-to-be source file (plus this plan if uncommitted); no generated
   staging files are staged or committed.
5. Run the manual dry-run cases below and record results for the final report.

Suggested commit (not created): `feat: add COMMITTEE multi-perspective decision command`.

## Verification

1. Static source checks:
   ```bash
   head -5 commands/COMMITTEE.txt
   grep -n '\[\*\*PREAMBLES\*\*\]' commands/COMMITTEE.txt   # expect no matches
   grep -nE 'TODO|TBD|FIXME' commands/COMMITTEE.txt         # expect no matches
   ```
2. Generate and sync-check all five providers:
   ```bash
   for p in github opencode cursor codex claude; do
     ./scripts/generate-skills.sh --provider "$p" &&
     ./scripts/check-sync-skills.sh --provider "$p" || exit 1
   done
   ```
   Expect exit 0 and `committee` listed in each staging directory.
3. Inspect generated skills:
   ```bash
   sed -n '1,25p' .opencode/skills/committee/SKILL.md
   for p in .github/skills .opencode/skills .cursor/skills .agents/skills .claude/skills; do
     test -f "$p/committee/SKILL.md" || echo "missing $p/committee/SKILL.md"
   done
   ```
   Confirm frontmatter `name: committee`, quoted description, argument hint,
   `# committee`, and body matching the source.
4. Verification evidence recorded (2026-12-20):
   - Static checks and the five-provider generate/check-sync loop passed; all
     five staging `committee/SKILL.md` files exist, contain frontmatter
     `name: committee`, `# committee`, and the updated body.
   - Live toolchain probes loaded the generated `committee` skill, listed
     verified chat and decision models, and invoked one matched
     `tools.classify` decision-model call returning labeled option
     probabilities. Model-selection/default and per-lens assignment behavior
     were checked by capability inventory and source trace; no guessed IDs.
   - Dry-run limitation: no live end-to-end four-subagent committee run was
     executed in the verification context. The clarification gate, four-lens
     dispatch/isolation gates, decision-model fallback, and retry/missing-lens
     fail-loud behavior were verified by exact source/section trace; the
     scenarios below remain the expected manual checks in a user-facing session.
     No files were modified by dry runs.
5. Expected manual dry-run cases in a user-facing executing toolchain:
   - **Too-broad input** (e.g. a vague question with no objective/options):
     command asks at most four grouped decision-substance clarifying questions
     and stops; no lens is dispatched and no model question is asked.
   - **Well-formed decision**: four complete structured decisions are shown,
     each with its lens heading, assigned LLM model, chair-provided decision
     model output or fallback framework, confidence and assumptions, followed
     by the comparison matrix and model/decision-model disclosure; no files
     changed.
   - **Decision model available and inputs match**: chair invokes once and
     passes its labeled output plus matched inputs/schema/limitations to the
     lens; lens reports it verbatim and it is disclosed in the final report.
   - **Decision model inputs do not match / unavailable**: command does not
     distort the question, invent options, or ask the user for model-specific
     data; it marks `skipped: <reason>` and uses a transparent fallback
     framework.
   - **Model selection unavailable/restricted/multiple models available**:
     verified available models are selected internally and disclosed per lens;
     when restricted/unavailable, the default model is used and stated; no
     guessed model IDs appear.
   - **No-subagent capability** (simulate by provider/toolchain without
     delegation): pre-dispatch check loudly declares independence unavailable,
     dispatches nothing, and asks before any clearly labeled single-instance
     simulation.
   - **Lens failure** (if testable): retry occurs once with the same assigned
     model and chair-provided decision-model inputs/output; persistent failure
     stops with a loud missing-lens report and no synthesized voice.
6. Confirm generated directories remain ignored:
   ```bash
   git check-ignore -v .opencode/skills/committee/SKILL.md
   git status --short --untracked-files=all
   ```

## Risks and mitigations

- **Independence cannot be guaranteed by prompt text alone.** Some providers
  may expose only one agent or a shared context. Mitigation: explicit fresh
  instance requirements, no peer outputs in dispatch prompts, a pre-dispatch
  independence check that emits `INDEPENDENCE UNAVAILABLE` and dispatches
  nothing until explicit user approval for any labeled simulation, and
  selecting different verified LLM models across lenses where supported to
  reduce correlated bias.
- **Decision-model capability may be absent or schema-mismatched.** A model may
  require specific inputs/labels the brief does not contain. Mitigation:
  preflight inventory and schema comparison, mark unmatched models
  `skipped: <reason>` and fall back to transparent structured frameworks, never
  ask the user for model-specific data, and never distort or fabricate.
- **LLM model availability/IDs can change or be restricted.** Guessing IDs or
  ignoring cost/privacy limits is unsafe. Mitigation: select only verified
  available/allowed models, respect user constraints, fall back to default with
  disclosure, and show each lens's model in the report.
- **Cross-model variance and behavior differences.** Different models may vary
  in capability, context limits, cost or policy. Mitigation: only use verified
  models fitting the task, record assignments, treat outputs as opinions without
  voting, and keep per-instance prompts bounded.
- **Tenth Man isolation vs "others are wrong".** In a parallel one-round design
  it cannot see actual peer decisions. Mitigation: preamble critiques the
  strongest conventional case from the brief; synthesis explicitly maps its
  objections to each returned lens. A second-round variant is out of scope.
- **Token/cost/latency of four instances.** Mitigation: same compact brief,
  shared bounded output template, one retry only, and respect user cost/model
  constraints. Parallel dispatch where available.
- **Judgment call on "too broad".** Mitigation: explicit triggers and a maximum
  of 4 clarifying questions; user can instruct proceeding with labeled
  assumptions.
- **Sensitive/personal/legal/financial decisions.** Mitigation: command is a
  reasoning aid, does not act, cites no invented evidence, and recommends
  qualified help where the decision requires professional advice.
- **Generator constraints.** Command must remain self-contained (no preamble
  marker), have non-empty body and valid metadata; verified by generate/sync
  checks.

## Unresolved blocking questions

None. Assumptions 1–5 above were accepted for the implemented command; no
blocking questions remain.
