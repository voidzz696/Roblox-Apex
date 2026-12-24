# Changelog

All notable changes to this repository, the `roblox-apex` skill, and the APEX Prompt are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [Semantic Versioning](https://semver.org/) for the bundle.

## [5.0.0] — 2026-12-23

First public release. The repository bundles the APEX Prompt v5 (Master Edition) with the `roblox-apex` skill, and the skill folder is the repository root so it can be cloned straight into a skills directory.

### Prompt — APEX Prompt v5, Master Edition

**Added**

- Tiered reading protocol: Tier 0 Quick Card + Core 50, Tier 1 §19 Short Form, Tier 2 full reference, with instructions for partial copies.
- Core expanded from 40 to 50 non-negotiables: extend existing patterns before inventing new ones; state owner, lifetime, and cleanup for every connection, instance, and loop; atomic logged currency flows; clamp before allocating; no client-writable gameplay truth; loops need cancel and failure paths; pure logic ships tested; comments explain why; mobile-first; zero-follow-up finish.
- §2.6 checklist tracking and context-hygiene rules for agent sessions.
- §9.13 Onboarding and the first session (FTUE): beat table with time targets, rules, honest retention hooks, first-purchase timing, telemetry funnel.
- §9.14 Game feel, controls, and camera: response chain, buffering, hitstop, shake, camera rules, input architecture, safe areas.
- §9.15 Combat design: telegraphs, TTK and defense knobs, counterplay, enemy roles, attack tokens, boss phases, server-side damage math, PvP rules.
- §9.16 Economy and monetization design: currency law, faucet/sink ledger, reward cadence, game pass and developer product surfaces, receipt rules, store-trust rules.
- §9.17 Accessibility, input parity, and localization: baseline settings, parity matrix, safe areas, localization rules, test matrix.
- §10.11 verified API ledger rows for purchases and prompts, input and devices, UI containers and safe areas, teleport and join, pathfinding, policy, and `Enum.RenderPriority`.
- §10.12 recipes G–L: session-locked profile store, idempotent `ProcessReceipt` handler, character lifecycle, cross-platform action binding with glyph switching, teleport flow, and a pure v1 → v2 migration with its spec.
- §14.7 filled model answer for a short code task.
- §15 new slash modes: `/onboard`, `/feel`, `/combat`, `/economy`, `/a11y`, `/eval`.
- §17.1 self-test expanded to twelve questions, with answers for the receipt-replay and safe-area/input cases.
- §19 and §20: short form updated with the new rules; glossary entries for attack token, coyote time, eHP, FTUE, hitstop, i-frames, input buffer, pity, pseudo-localization, safe-area insets, telegraph, and TTK.

**Changed**

- §0 Router and the "the user says…" routing table point at §9.13–§9.17, §10.12, §14, and the new modes.
- Onboarding targets now match the skill everywhere: first action ≤ 5 s and first reward ≤ 20 s, consistent with `SKILL.md`, `references/08-qa-rubric.md`, `references/15-production-and-scope.md`, and `references/36-narrative-quests-and-onboarding.md`. Mirrored in §9.13, §19, and `prompt/APEX_PROMPT_SHORT.md`.
- Game-feel numbers now match the skill references exactly: coyote time and jump buffering 0.1–0.15 s; hitstop 40–70 ms light, 70–110 ms medium, 100–160 ms heavy, 160–260 ms finisher; screen shake 0.2–1.2 studs with the `CameraShake` defaults; FOV kick 2–6° (0.1–0.2 s out, 0.2–0.3 s back); dodge i-frames 0.20–0.30 s. Mirrored in §9.14, §9.15, §19, §20, and `prompt/APEX_PROMPT_SHORT.md`.
- Starter skeleton mapping clarified: `src/server/Main.server.luau` maps to a `Main` script placed inside `ServerScriptService`, with services under the sibling `Services` folder.
- Pet blueprint performance line now matches the skill's budget language: 1–4 equipped pets per player, visible pets capped per scene budget (HEURISTIC 6–10 mobile, 12–20 PC).

### Skill — `roblox-apex`

- 45 specialist agent roles, roster, pods, routing matrix, and handoff envelope.
- 37 reference documents (`00`–`36`) and 8 copy-ready recipe files.
- 19 dependency-free Luau modules in `patterns/`, 27 fill-in specs in `assets/templates/`, six palettes and five lighting presets in `assets/palettes.json`.
- Studio plugin (source plus prebuilt `plugin/dist/Apex.rbxmx`).
- 29 regression evals with a shared rubric.
- `scripts/verify_bundle.mjs`, `scripts/package_skill.mjs`, and `scripts/build_plugin.mjs` — dependency-free Node scripts.
- `scripts/fetch_api_dump.mjs` downloads the Roblox API dump for API-grounding checks; it makes up to three attempts (two retries with backoff) for network failures, body read failures, timeouts, and HTTP 408/429/5xx responses, validates non-empty `Classes` and `Enums` arrays before writing, and supports `--out`, `--url`, and `--help`. `scripts/check_luau.mjs` compiles every Luau file and fenced lua/luau block with the official Luau CLI.
- `tests/` — executable runtime specs for the eight pure-Luau modules (`ComboMachine`, `Inventory`, `LootRoller`, `ObjectPool`, `OnboardingDirector`, `QuestLog`, `RateLimiter`, `WaveDirector`) sharing `tests/harness.luau`; 8 specs and 2,294 runtime checks at release.
- `scripts/test_patterns.mjs` runs every `tests/*.spec.luau` with the Luau CLI (`--luau`, `LUAU`, or `luau` on PATH), enforces a 30 s per-spec timeout, requires one `PASS  <Name> (<N> checks)` line with a non-zero count and exit code 0, and fails on stderr output or any spec failure. Both Luau CLI scripts accept an explicit Windows path with or without the `.exe` suffix.
- All six scripts share the same CLI conventions: `--help`/`-h` prints usage, unknown options and missing option values exit with code 2, and `--dump`/`--out`/`--compiler`/`--luau` no longer silently fall back when a value is missing. `scripts/verify_bundle.mjs --dump` fails verification when the named file is missing (only the absent default dump downgrades API grounding to warnings), malformed API dumps are reported cleanly, and the verifier no longer prints a PASS line for plugin grounding checks that failed. `scripts/build_plugin.mjs --install` resolves the default Plugins folder on Windows (`%LOCALAPPDATA%\Roblox\Plugins`) and macOS (`~/Documents/Roblox/Plugins`) and fails with guidance on other platforms.

**Fixed**

- `Inventory`: `moveTo` keeps non-stackable uids, rejects an incoming uid the target already holds (`uid_conflict`) on both the single-uid and count paths without changing either inventory, and adopts moved uid suffixes into the target's `nextUid` so later mints cannot collide; `add` prechecks the whole non-stackable batch against the uid cap before inserting, so exhaustion raises `"Inventory uid space exhausted"` with no partial insert. Covered by `tests/Inventory.spec.luau`.
- `scripts/verify_bundle.mjs` and `scripts/package_skill.mjs` now resolve `.forge/api-dump.json` and `dist/` relative to the repository root, so the scripts work when the skill folder is the repository root (cloned directly into a skills directory).
- `scripts/package_skill.mjs` skips dot-directories (such as `.github`) when building the `.skill` archive.
- Removed an unused `EPSILON` constant from `patterns/LootRoller.luau` and an unused `cloneStep` helper from `patterns/OnboardingDirector.luau`; `luau-analyze` reports nothing beyond the missing Roblox globals.
- Renamed the developer-products heading in `references/33-monetization-and-policy.md` from "robust receipt flow" to "receipt flow".
- Updated the `references/36-narrative-quests-and-onboarding.md` beat table so the first reward lands in the 5–20 s window and the 1–5 min beat is the first meaningful upgrade or choice, matching the QA and production metrics.
- `LootRoller:resetPity()` now fails closed after `destroy()`, matching every other mutation; `tests/LootRoller.spec.luau` covers it.
- `scripts/package_skill.mjs` excludes previously written `.skill` and `.zip` archives anywhere in the tree, so packaging once with `--out` inside the repository cannot leak an archive into a later build.
- `scripts/verify_bundle.mjs` API grounding now recognizes two-argument and single-quoted `Instance.new("Class", parent)` / `GetService("Service")` calls in the plugin, patterns, and markdown code blocks.
- `scripts/verify_bundle.mjs` now reports the actual folder name when the `SKILL.md` frontmatter name does not match it.
- Corrected `patterns/README.md` claims that did not match module behavior: the install tree lists `VoxelDebris` instead of a nonexistent `CombatService`; `PetFollower`, `VoxelDebris`, `CooldownButton`, and `RateLimiter` contracts now describe the actual argument handling, palette filtering, option validation, and denial refill semantics.

### Repository

- New landing README covering both artifacts, repository map, quick start, validation, and limits, with the release-time check results written down.
- Added `docs/architecture.svg`, a one-page map of how the prompt and the skill share one standard, embedded at the top of the README.
- Added `LICENSE` (MIT), `CONTRIBUTING.md`, this changelog, `.gitignore`, `.gitattributes`, and `package.json` script shortcuts.
- The verifier's required-file list now covers the root docs, `package.json`, `docs/`, `prompt/` files, `tests/` (harness and all eight specs), and every tracked file under `scripts/`; the verifier also validates markdown heading anchors.
- CI defines two jobs: **verify** checks out the repository into a `roblox-apex/` subdirectory (so the skill-folder check matches the frontmatter name even when the GitHub repository is displayed with different capitalization), runs on Node 20 and 22, fetches the current API dump before running the bundle verifier with API grounding, builds and uploads the `.skill` archive from that subdirectory as `roblox-apex_skill_node_<version>` artifacts, builds the plugin, and confirms `plugin/dist/Apex.rbxmx` is byte-identical to a fresh build; **syntax** downloads the Luau 0.751 CLI, compiles every Luau file and fenced `lua`/`luau` block with `scripts/check_luau.mjs`, and runs the eight pattern specs with `scripts/test_patterns.mjs --luau luau/luau`. Workflow actions are pinned to Node 24 releases (`actions/checkout@v7.0.1`, `actions/setup-node@v7.2.0`, `actions/upload-artifact@v7.0.2`). `package.json` adds the `test:patterns` shortcut.
- Repository hardening: added `SECURITY.md`, `CODE_OF_CONDUCT.md`, issue forms for reproducible bugs and scoped proposals, a pull-request verification checklist, Dependabot for GitHub Actions, and `.editorconfig`; workflow checkouts set `persist-credentials: false`.
- The README adds a pattern runtime-test section, lists `tests/` and `scripts/test_patterns.mjs` in the repository map, records the runtime-spec result in the release-check table, and scopes the Limits section to what the CLI specs can and cannot prove.

## Prompt lineage (pre-release)

Earlier prompt revisions were kept as separate files and are not part of this repository:

- **v1** — original APEX art and design prompt.
- **v2–v3** — coverage and consistency expansions of the art and design disciplines.
- **v4** — added the engineering half of APEX: Quick Card, Core 40, tool/task protocol, source-priority and verification rules, filled contracts, economy/data/bandwidth math, DataStore error codes, exploiter model, engine gotchas, starter skeleton, ten genre blueprints, sixteen playbooks, review severity, output formats, and the first self-test.
- **v5** — Master Edition, described above.
