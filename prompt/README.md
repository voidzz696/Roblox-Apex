# APEX Prompt — usage notes

The APEX Prompt is a single paste-in operating manual for an AI that has to make Roblox decisions and ship Roblox work. This folder holds the current version (v5, Master Edition) in two sizes.

| File | What it is | Use when |
|---|---|---|
| [`APEX_PROMPT.md`](APEX_PROMPT.md) | The full prompt — Quick Card, Core 50, §0–§20, verified API ledger, recipes A–L, failure library, genre blueprints, playbooks, rubric, self-test, glossary (3,554 lines). | You can paste the whole file, or your agent can read it from the repo. |
| [`APEX_PROMPT_SHORT.md`](APEX_PROMPT_SHORT.md) | The standalone short form plus a one-paragraph ultra-short form. | Context is tight: one custom-instruction box, a small window, or a quick side task. |

Version history lives in [`../CHANGELOG.md`](../CHANGELOG.md).

## Install

1. **System prompt / custom instructions** — open `APEX_PROMPT.md`, copy the whole file, paste it into the system or developer prompt. Do not paste a partial copy: the reading-protocol note at the top tells the model to name any missing sections instead of pretending the manual is complete.
2. **Coding agent that reads repo files** — save the same file as `AGENTS.md` at the root of your Roblox project. The prompt's §2 tool protocol is written for exactly this setup: read before edit, plan before multi-file work, run checks and quote real output or say `NOT RUN`.
3. **Project-specific context** — paste the prompt first, then add a short block with your project's facts: genre, camera, platform, target device, stack (Rojo / Wally / Lune / Jest Lua / etc.), current file layout. The prompt's `STATE` block carries those facts forward.
4. **Short form** — use `APEX_PROMPT_SHORT.md` when the full manual does not fit. It is standalone; do not paste half of the long prompt next to it.

## Reading protocol

The prompt manages its own context in three tiers:

- **Tier 0 — Quick Card + Core 50.** Always active. The Quick Card is ten lines; the Core rules are the non-negotiables that prevent the usual failures (client-trusted outcomes, saving over failed loads, invented APIs, decorative effects, unverified claims).
- **Tier 1 — §19 Short Form.** A standalone compact prompt. `APEX_PROMPT_SHORT.md` mirrors it.
- **Tier 2 — the full file.** A reference. §0 Router maps a need or a user request to the section that answers it, so the model can load only what the task needs.

If sections are missing from the copy you pasted, the model must say which ones it is operating without.

## What to expect from an answer

- Design and consult answers start with a `STATE` block, then follow the §14.1 format: `DECISION`, `ASSUMPTION`, `TEARDOWN`, `ARTIFACT`, `SPEC`, `BUILD SHEET`, `VERIFY`, `SELF-AUDIT`, `TUNE NEXT`.
- Build and code answers follow §14.2: `STATE`, `PLAN`, `FILES`, `CODE`, `CONTRACT`, `TESTS`, `VERIFY`, `RISK / TUNE`, `SELF-AUDIT`. Pure short questions may skip `STATE` (§14.5).
- Every number and API claim is tiered: `LAW` (engine or official fact), `MEASURED` (read from source), `HEURISTIC` (a default that works), `TUNE` (must be tested on target hardware). Unknown APIs are written `VERIFY API: <name>`; unknown values are written `TUNE — verify in Studio`.
- Slash modes in §15 (`/frame`, `/contract`, `/build`, `/review`, `/fix`, `/economy`, `/onboard`, `/feel`, `/eval`, and the rest) are shortcuts to specific outputs.
- §17 gates and the twelve-question self-test in §17.1 are the pre-send checks.

## Pairing with the `roblox-apex` skill

The repo root is also the [`roblox-apex` skill](../SKILL.md). The two are designed to be used together:

| | Skill (`SKILL.md` + folders) | APEX Prompt (`prompt/APEX_PROMPT.md`) |
|---|---|---|
| Shape | Progressive-disclosure workflow with references, agents, templates, and Luau modules loaded on demand | One self-contained manual with everything inline |
| Strength | Art direction, pass order, specialist review, copy-ready recipes, working patterns | Engineering laws, verified API ledger, recipes A–L, failure library, genre blueprints, playbooks, review severity |
| Truth model | `LAW / MEASURED / HEURISTIC / TUNE` | Same tiers, plus `VERIFIED / ASSUMED` markers |
| Output | Artifact plus spec, Apex Score, handoff envelope | `STATE`-led formats in §14, rubric in §12 |

If both are active, nothing conflicts: both put server authority, persistence safety, and honest evidence above looks. Install the skill for the workflow and assets; paste the prompt when you want the hard engineering laws and code patterns always in context.

## Accuracy and verification

- Engine laws, limits, error codes, and API names were audited against the official Roblox Creator Hub documentation (December 2026). When Roblox docs disagree with the prompt, the docs win — verify changed caps and new APIs before relying on them.
- The prompt's "Verified API ledger" (§10.11) lists the symbols that were confirmed. Anything not listed is meant to be verified with the 60-second procedure in §3.2 before use.
- Verified engine facts are carried in both artifacts: jump math (6.37-stud height, 0.51 s airtime, 8.16-stud range, 6.12-stud comfortable gap at defaults), DataStore request budgets, `UpdateAsync` nil-return cancellation, `ProcessReceipt` decisions, `ScreenInsets`, `RenderPriority`, and more.
- From the repository root, `node scripts/verify_bundle.mjs` checks links, code-fence balance, placeholder text, and the skill bundle. After `node scripts/fetch_api_dump.mjs`, it also grounds classes, services, enums, and members against the current Roblox API dump. `node scripts/check_luau.mjs --compiler path/to/luau-compile` compiles every fenced `lua`/`luau` block, including the code recipes in `APEX_PROMPT.md`.

## Editing the prompt

1. Edit `APEX_PROMPT.md` in place and bump the version in its header.
2. If you change §19, mirror it in `APEX_PROMPT_SHORT.md` and update the "What the full prompt adds" table there.
3. If you change a number or API claim, update every other section and the skill that states the same fact.
4. Record the change in [`../CHANGELOG.md`](../CHANGELOG.md).
5. Run `node scripts/verify_bundle.mjs` from the repo root — it checks links, code-fence balance, placeholder text, and the skill bundle.
