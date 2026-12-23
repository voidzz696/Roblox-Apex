## What changed

<!-- Name the files and summarize the change in a few concrete lines. -->

## Why

<!-- What was wrong, missing, or unclear? Link an issue or eval case if one exists. -->

## Verification

- [ ] `node scripts/verify_bundle.mjs` passes with 0 failures (with an API dump when API claims changed).
- [ ] `node scripts/check_luau.mjs --compiler path/to/luau-compile` passes when Luau files or fenced blocks changed.
- [ ] `node scripts/test_patterns.mjs --luau path/to/luau` passes when a pure-Luau pattern or spec changed.
- [ ] `plugin/dist/Apex.rbxmx` was rebuilt if `plugin/ApexForge.server.lua` changed.
- [ ] New tracked files are in the `required` list in `scripts/verify_bundle.mjs` and the repository map in `README.md`.
- [ ] Any changed facts, limits, or counts were updated everywhere they appear.

## Honest limits

<!-- List what was not tested here: Studio, a device, a fresh API dump, live model evals, and so on. -->
