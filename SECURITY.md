# Security policy

## Supported versions

Security fixes land on `main` and the latest release. Older snapshots are not separately supported. See [`CHANGELOG.md`](CHANGELOG.md) for release history.

## Reporting a vulnerability

**Do not open a public issue for a vulnerability in this repository.**

Use GitHub's private vulnerability reporting on this repository (**Security** tab → **Report a vulnerability**) and include:

- the affected file, script, pattern, or workflow, and the commit or version;
- exact reproduction steps and the command or input that triggers the problem;
- expected and actual behavior, plus the impact you believe it has;
- a suggested fix or constraints if you have one.

If the **Report a vulnerability** button is not available, contact the repository owner privately through the contact method listed on their GitHub profile and ask for a private reporting channel before sharing details.

Never include real API keys, cookies, private game data, or exploit payloads aimed at a live experience. If a report involves a Roblox engine or platform vulnerability rather than this repository, report it to Roblox through its official channels.

## Scope

This repository contains documentation, a Claude skill, dependency-free Luau patterns, a Studio plugin, and Node tooling. In scope are problems such as:

- path traversal, unexpected file writes, or unsafe output in `scripts/` or `.github/workflows/`;
- credential exposure, destructive actions, or undo-breaking behavior in `plugin/ApexForge.server.lua`;
- ways to bypass `scripts/verify_bundle.mjs`, `scripts/check_luau.mjs`, or `scripts/test_patterns.mjs` that make a broken bundle look verified;
- scripts, patterns, or prompt instructions that could lead a generated game into an insecure default.

Out of scope are vulnerabilities in Roblox itself, issues in games or experiences built with the skill, and problems in code you added outside this repository.

## Response

Reports are handled on a best-effort basis by the repository maintainer. After a fix is available, the maintainer may publish an advisory or release note describing the affected versions and the change without exposing unnecessary exploit details.
