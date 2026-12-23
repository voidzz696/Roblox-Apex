# Contributing

Thanks for helping improve Roblox Apex. This repo has two artifacts that must stay consistent: the `roblox-apex` skill (root `SKILL.md` plus folders) and the APEX Prompt (`prompt/APEX_PROMPT.md`, mirrored short form in `prompt/APEX_PROMPT_SHORT.md`).

## Ground rules

- **Never invent an API, limit, benchmark, or test result.** If a claim cannot be verified, write `VERIFY API: <name>` or `TUNE — verify in Studio` in the prompt and keep the same honesty in skill files.
- **Tier every number:** `LAW` (engine or official fact), `MEASURED` (read from source, say how), `HEURISTIC` (a default that works), `TUNE` (must be tested on target hardware).
- **Official docs win.** When the Roblox Creator Hub disagrees with the prompt or the skill, fix the files and note it in the changelog.
- **Keep both artifacts in sync.** Jump math, DataStore budgets, API names, and output contracts appear in both. Change every place that states the same fact.
- **Keep the skill root installable.** `SKILL.md` sits at the repository root and its frontmatter `name: roblox-apex` must match the folder name, so the repo can be cloned to `~/.claude/skills/roblox-apex`.

## Before you open a pull request

From the repository root:

```powershell
node scripts/fetch_api_dump.mjs   # needs network: writes .forge/api-dump.json (CI runs this too)
node scripts/verify_bundle.mjs
node scripts/check_luau.mjs --compiler path/to/luau-compile   # optional: needs the Luau CLI
node scripts/test_patterns.mjs --luau path/to/luau            # optional: needs the Luau CLI
```

`npm run verify`, `npm run verify:api`, `npm run syntax`, and `npm run test:patterns` are shortcuts for the same commands. CI defines two jobs: **verify** fetches the current API dump, runs `verify_bundle.mjs` on Node 20 and 22, builds and uploads the `.skill` archive per Node version, builds the plugin, and checks that `plugin/dist/Apex.rbxmx` matches a fresh build; **syntax** downloads the Luau 0.751 CLI, runs `check_luau.mjs`, and executes the eight pattern specs with `test_patterns.mjs --luau luau/luau`. A pull request should keep the verifier at zero failures. If you edit the prompt, a fenced Luau block, or one of the eight pure-Luau patterns, run the syntax check and `test_patterns.mjs` locally with Luau 0.751 or newer. If you edit `plugin/ApexForge.server.lua`, rebuild `plugin/dist/Apex.rbxmx` with `node scripts/build_plugin.mjs` so the CI freshness check passes.

## Adding or changing skill content

- **New agent, reference, pattern, template, or eval** — add the file under its folder, then:
  1. add its path to the `required` list in `scripts/verify_bundle.mjs`;
  2. add it to the `SKILL.md` routing table (references and patterns must be reachable from `SKILL.md`);
  3. add it to the repository map in `README.md`;
  4. update the inventory counts in `README.md`, `SKILL.md`, and `evals/README.md` if the count changed (the verifier checks these claims);
  5. for new patterns, document the module in `patterns/README.md` (table row plus a test-contract bullet) and list it in `SKILL.md`.
- **New templates** — follow the structure of the existing specs so the template checks pass.
- **New evals** — number them `NN-slug.md` and include the sections `## Prompt`, `## Must include`, `## Must avoid`, `## Scoring emphasis`, and `## Pass bar`.
- **Plugin or pattern code** — keep it dependency-free, keep `Instance.new` in constructors, and keep delimiter and block balance intact.
- **Runtime specs** — the eight pure-Luau modules (`ComboMachine`, `Inventory`, `LootRoller`, `ObjectPool`, `OnboardingDirector`, `QuestLog`, `RateLimiter`, `WaveDirector`) each have a matching `tests/<Name>.spec.luau`. After changing one of those modules, run `node scripts/test_patterns.mjs --luau path/to/luau` and update the spec's expectations only when the contract changed on purpose. Every tracked file under `tests/` and `scripts/` must be in the `required` list in `scripts/verify_bundle.mjs`; the other eleven patterns depend on Roblox instances or schedulers, so keep their test protocol in `patterns/README.md` accurate instead.

## Changing the prompt

1. Edit `prompt/APEX_PROMPT.md` and bump the version in its header.
2. If §19 (Short Form) changes, update `prompt/APEX_PROMPT_SHORT.md` and the "What the full prompt adds" table there.
3. If the change touches a fact the skill also states (game-feel timings, engine limits, budgets, API names), update the matching skill reference and pattern so the two artifacts agree.
4. Add an entry to `CHANGELOG.md`.
5. If the change affects the repository map or the prompt section list in the root `README.md`, update those tables.

## Commit and PR notes

- Describe what changed and which verifier output you saw.
- Call out anything you could not verify locally (for example, the eleven instance-bound patterns or anything that needs Studio, a device, or a live Roblox session) so reviewers know what still needs a check.
- Avoid words that the verifier treats as unfinished placeholders in committed files.

## Community and security

- **Security:** report vulnerabilities privately as described in [`SECURITY.md`](SECURITY.md). Do not open a public issue for a repository vulnerability.
- **Conduct:** participation in issues, pull requests, and discussions is covered by [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md).

## Maintainer setup

These are one-time repository settings, not contributor steps:

- Enable **Private vulnerability reporting** under **Settings → Code security** so the **Security** tab offers **Report a vulnerability** as described in [`SECURITY.md`](SECURITY.md).
- Keep Dependabot alerts and security updates enabled (`.github/dependabot.yml`) and make the `verify` workflow a required check on `main`.
- Add a dedicated conduct contact to [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) if conduct reports should go somewhere other than the repository owner's GitHub profile contact.

## License

By contributing, you agree that your contributions are licensed under the MIT License in `LICENSE`.
