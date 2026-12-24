#!/usr/bin/env node
/**
 * Verify the Apex skill bundle before shipping.
 *
 * Checks:
 *   - required files exist and are non-empty
 *   - every file in agents/, references/, patterns/, assets/templates/, evals/, scripts/, and tests/ is tracked
 *   - SKILL.md frontmatter and internal links; relative links, heading anchors, and backticked bundle paths
 *   - agent frontmatter, required sections, depth, handoff targets, roster, and count claims
 *   - every markdown citation of a Class.member, Enum.item, or apex-* agent resolves,
 *     and markdown code blocks only create real classes / call real services
 *   - patterns keep Instance.new in constructors (no hot-path allocation)
 *   - JSON assets parse and use valid hex colors
 *   - plugin and pattern Luau only reference real Roblox classes, services, and enums
 *     (grounded in .forge/api-dump.json when available)
 *   - no placeholders or accidental TODO text
 *
 * Usage:
 *   node scripts/verify_bundle.mjs
 *   node scripts/verify_bundle.mjs --dump path/to/api-dump.json
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function usage() {
  console.log(`Usage: node scripts/verify_bundle.mjs [--dump path/to/api-dump.json]

Checks required files, frontmatter, markdown links and anchors, bundle paths,
agent and template structure, evals, pattern docs, JSON assets, placeholders,
Luau balance, and Roblox API grounding. --dump overrides the default API dump
at .forge/api-dump.json; a missing or malformed explicit --dump file fails
verification. Without the default dump, API grounding is skipped with warnings.
Exit codes: 0 = no failures, 1 = verification failed, 2 = invalid usage.`);
}

function argError(message) {
  console.error(`verify_bundle: ${message}`);
  process.exit(2);
}

function parseArgs(argv) {
  let dump = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--dump') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) argError('--dump needs a value');
      dump = value;
      index += 1;
    } else {
      argError(`unknown argument: ${arg}`);
    }
  }
  return { dump };
}

const options = parseArgs(process.argv.slice(2));
const dumpPath = options.dump
  ? path.resolve(options.dump)
  : path.join(ROOT, '.forge', 'api-dump.json');

let failures = 0;
let warnings = 0;

function pass(message) {
  console.log(`  PASS  ${message}`);
}

function warn(message) {
  warnings += 1;
  console.log(`  WARN  ${message}`);
}

function fail(message) {
  failures += 1;
  console.log(`  FAIL  ${message}`);
}

function rel(file) {
  return path.relative(ROOT, file).replaceAll('\\', '/');
}

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === 'dist' || entry.name === 'node_modules' || entry.name.startsWith('.')) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full, out);
    else out.push(full);
  }
  return out;
}

const files = walk(ROOT);
const byRel = new Map(files.map((file) => [rel(file), file]));

console.log('\nApex bundle verification\n');

// ---------------------------------------------------------------------------
// 1. Required files
// ---------------------------------------------------------------------------

const required = [
  'SKILL.md',
  'README.md',
  'LICENSE',
  'CHANGELOG.md',
  'CONTRIBUTING.md',
  'CODE_OF_CONDUCT.md',
  'SECURITY.md',
  'package.json',
  'docs/architecture.svg',
  'prompt/README.md',
  'prompt/APEX_PROMPT.md',
  'prompt/APEX_PROMPT_SHORT.md',
  'agents/README.md',
  'agents/apex-2d-artist.md',
  'agents/apex-accessibility-auditor.md',
  'agents/apex-animation-director.md',
  'agents/apex-animator.md',
  'agents/apex-artifact-designer.md',
  'agents/apex-audio-designer.md',
  'agents/apex-audio-engineer.md',
  'agents/apex-builder.md',
  'agents/apex-camera-director.md',
  'agents/apex-character-artist.md',
  'agents/apex-combat-feel-designer.md',
  'agents/apex-combat-systems-engineer.md',
  'agents/apex-creature-animator.md',
  'agents/apex-diagnostician.md',
  'agents/apex-director.md',
  'agents/apex-economy-designer.md',
  'agents/apex-encounter-designer.md',
  'agents/apex-environment-artist.md',
  'agents/apex-gameplay-designer.md',
  'agents/apex-hud-engineer.md',
  'agents/apex-item-designer.md',
  'agents/apex-level-designer.md',
  'agents/apex-lighting-artist.md',
  'agents/apex-modeler-3d.md',
  'agents/apex-narrative-designer.md',
  'agents/apex-pet-designer.md',
  'agents/apex-platform-auditor.md',
  'agents/apex-procedural-animator.md',
  'agents/apex-production-lead.md',
  'agents/apex-qa-engineer.md',
  'agents/apex-quest-designer.md',
  'agents/apex-reference-scout.md',
  'agents/apex-rendering-tech-artist.md',
  'agents/apex-rigger.md',
  'agents/apex-slop-auditor.md',
  'agents/apex-sprite-animator.md',
  'agents/apex-store-artist.md',
  'agents/apex-systems-builder.md',
  'agents/apex-tech-artist.md',
  'agents/apex-ui-engineer.md',
  'agents/apex-ui-ux-designer.md',
  'agents/apex-vfx-director.md',
  'agents/apex-vfx-engineer.md',
  'agents/apex-voxel-artist.md',
  'agents/apex-weapon-designer.md',
  'references/00-art-direction.md',
  'references/01-animation.md',
  'references/02-vfx.md',
  'references/03-level-design.md',
  'references/04-modeling.md',
  'references/05-2d-art-ui.md',
  'references/06-game-feel.md',
  'references/07-tech-art.md',
  'references/08-qa-rubric.md',
  'references/09-lighting-and-color.md',
  'references/10-character-art.md',
  'references/11-combat-systems.md',
  'references/12-environment-and-terrain.md',
  'references/13-audio-design.md',
  'references/14-ui-ux-systems.md',
  'references/15-production-and-scope.md',
  'references/16-reference-study.md',
  'references/17-diagnostics.md',
  'references/18-platform-limits.md',
  'references/19-worked-example.md',
  'references/20-voxel-and-blocky-art.md',
  'references/21-pets-and-companions.md',
  'references/22-items-icons-and-rarity.md',
  'references/23-slop-field-guide.md',
  'references/24-2d-animation.md',
  'references/25-hud-and-combat-ui.md',
  'references/26-rendering-and-fake-shaders.md',
  'references/27-camera-and-cinematography.md',
  'references/28-audio-implementation.md',
  'references/29-micro-stud-maps.md',
  'references/30-artifacts-and-collectibles.md',
  'references/31-systems-and-data.md',
  'references/32-networking-and-replication.md',
  'references/33-monetization-and-policy.md',
  'references/34-localization-and-input.md',
  'references/35-liveops-and-analytics.md',
  'references/36-narrative-quests-and-onboarding.md',
  'references/recipes/animation-recipes.md',
  'references/recipes/2d-animation-recipes.md',
  'references/recipes/hud-recipes.md',
  'references/recipes/map-recipes.md',
  'references/recipes/vfx-recipes.md',
  'references/recipes/ui-recipes.md',
  'references/recipes/audio-recipes.md',
  'references/recipes/micro-map-recipes.md',
  'patterns/README.md',
  'patterns/ComboMachine.luau',
  'patterns/HitValidator.luau',
  'patterns/ImpactFX.luau',
  'patterns/CameraShake.luau',
  'patterns/CameraBoom.luau',
  'patterns/ObjectPool.luau',
  'patterns/UIButton.luau',
  'patterns/PetFollower.luau',
  'patterns/SpriteAnimator.luau',
  'patterns/DamageNumbers.luau',
  'patterns/VoxelDebris.luau',
  'patterns/CooldownButton.luau',
  'patterns/SoundKit.luau',
  'patterns/LootRoller.luau',
  'patterns/RateLimiter.luau',
  'patterns/Inventory.luau',
  'patterns/QuestLog.luau',
  'patterns/WaveDirector.luau',
  'patterns/OnboardingDirector.luau',
  'assets/palettes.json',
  'assets/templates/art-bible.md',
  'assets/templates/animation-spec.md',
  'assets/templates/vfx-spec.md',
  'assets/templates/map-brief.md',
  'assets/templates/model-spec.md',
  'assets/templates/ui-spec.md',
  'assets/templates/combat-spec.md',
  'assets/templates/audio-spec.md',
  'assets/templates/lighting-spec.md',
  'assets/templates/production-brief.md',
  'assets/templates/pet-spec.md',
  'assets/templates/item-spec.md',
  'assets/templates/sprite-spec.md',
  'assets/templates/hud-spec.md',
  'assets/templates/voxel-spec.md',
  'assets/templates/camera-spec.md',
  'assets/templates/micro-map-brief.md',
  'assets/templates/artifact-spec.md',
  'assets/templates/systems-contract.md',
  'assets/templates/quest-spec.md',
  'assets/templates/economy-spec.md',
  'assets/templates/network-contract.md',
  'assets/templates/monetization-spec.md',
  'assets/templates/accessibility-spec.md',
  'assets/templates/boss-spec.md',
  'assets/templates/liveops-event-spec.md',
  'assets/templates/narrative-spec.md',
  'plugin/ApexForge.server.lua',
  'scripts/build_plugin.mjs',
  'scripts/verify_bundle.mjs',
  'scripts/package_skill.mjs',
  'scripts/fetch_api_dump.mjs',
  'scripts/check_luau.mjs',
  'scripts/test_patterns.mjs',
  'tests/harness.luau',
  'tests/ComboMachine.spec.luau',
  'tests/Inventory.spec.luau',
  'tests/LootRoller.spec.luau',
  'tests/ObjectPool.spec.luau',
  'tests/OnboardingDirector.spec.luau',
  'tests/QuestLog.spec.luau',
  'tests/RateLimiter.spec.luau',
  'tests/WaveDirector.spec.luau',
  'evals/README.md',
  'evals/rubric.json',
  'evals/01-vfx-heavy-slash.md',
  'evals/02-boss-arena.md',
  'evals/03-run-cycle.md',
  'evals/04-mobile-shop-ui.md',
  'evals/05-fishing-village-props.md',
  'evals/06-slop-audit.md',
  'evals/07-lighting-dread.md',
  'evals/08-character-hero.md',
  'evals/09-combat-parry.md',
  'evals/10-ui-accessibility.md',
  'evals/11-production-scope.md',
  'evals/12-diagnostics.md',
  'evals/13-platform-limits.md',
  'evals/14-voxel-pet.md',
  'evals/15-item-icons.md',
  'evals/16-sprite-animation.md',
  'evals/17-combat-hud.md',
  'evals/18-voxel-arena.md',
  'evals/19-camera-framing.md',
  'evals/20-sound-system.md',
  'evals/21-hero-weapon-model.md',
  'evals/22-agent-team-routing.md',
  'evals/23-pattern-hardening.md',
  'evals/24-micro-diorama-slice.md',
  'evals/25-networked-inventory-quests.md',
  'evals/26-monetization-and-trust.md',
  'evals/27-accessibility-input-localization.md',
  'evals/28-boss-encounter-waves.md',
  'evals/29-narrative-quest-onboarding.md',
];

console.log('Files');
for (const name of required) {
  const file = path.join(ROOT, name);
  if (!fs.existsSync(file)) {
    fail(`missing ${name}`);
  } else if (fs.statSync(file).size < 40) {
    fail(`${name} is suspiciously small`);
  } else {
    pass(name);
  }
}

// A tracked file that is not required is a file the packager will ship but the
// verifier will never check. Fail instead of letting the bundle drift.
const requiredSet = new Set(required);
const trackedPrefixes = ['agents/', 'references/', 'patterns/', 'assets/templates/', 'evals/', 'scripts/', 'tests/'];
let untracked = 0;
for (const file of files) {
  const name = rel(file);
  if (!trackedPrefixes.some((prefix) => name.startsWith(prefix))) continue;
  if (name.endsWith('/README.md')) continue;
  if (!requiredSet.has(name)) {
    fail(`tracked file not in required list: ${name}`);
    untracked += 1;
  }
}
if (untracked === 0) pass('every tracked agent, reference, pattern, template, eval, script, and test is required');

// ---------------------------------------------------------------------------
// 2. SKILL.md frontmatter and links
// ---------------------------------------------------------------------------

console.log('\nSKILL.md');
const skillPath = path.join(ROOT, 'SKILL.md');
if (fs.existsSync(skillPath)) {
  const skill = fs.readFileSync(skillPath, 'utf8');
  const front = skill.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!front) {
    fail('missing YAML frontmatter');
  } else {
    const name = front[1].match(/^name:\s*(.+)$/m);
    const desc = front[1].match(/^description:\s*(.+)$/m);
    if (!name) fail('frontmatter has no name');
    else if (name[1].trim() !== path.basename(ROOT)) fail(`frontmatter name "${name[1].trim()}" does not match folder "${path.basename(ROOT)}"`);
    else pass('frontmatter name matches folder');
    if (!desc) fail('frontmatter has no description');
    else if (desc[1].trim().length < 120) warn('description is short; triggering may be weak');
    else pass(`description present (${desc[1].trim().length} chars)`);
  }

  const linked = new Set();
  const candidates = [];
  const linkRe = /\]\(([^)]+)\)/g;
  let match;
  while ((match = linkRe.exec(skill))) candidates.push(match[1].trim());
  const tickRe = /`([^`\n]+)`/g;
  while ((match = tickRe.exec(skill))) candidates.push(match[1].trim());

  for (const target of candidates) {
    if (target.startsWith('http') || target.startsWith('#')) continue;
    const clean = target.split('#')[0];
    if (!/\.(md|json)$/i.test(clean)) continue;
    if (
      !clean.startsWith('references/')
      && !clean.startsWith('assets/')
      && !clean.startsWith('patterns/')
      && !clean.startsWith('agents/')
    ) continue;
    linked.add(clean);
    if (!fs.existsSync(path.join(ROOT, clean))) fail(`SKILL.md links to missing ${clean}`);
  }
  pass(`SKILL.md internal links resolve (${linked.size} targets)`);

  for (const file of files) {
    const r = rel(file);
    if (
      (r.startsWith('references/') || r.startsWith('patterns/'))
      && r.endsWith('.md')
      && !linked.has(r)
    ) {
      fail(`markdown file not reachable from SKILL.md: ${r}`);
    }
  }
}

// ---------------------------------------------------------------------------
// 2b. Every relative markdown link resolves
// ---------------------------------------------------------------------------

console.log('\nMarkdown links');

const slugCache = new Map();
function headingSlugs(markdownFile) {
  if (slugCache.has(markdownFile)) return slugCache.get(markdownFile);
  const slugs = new Set();
  const text = fs.readFileSync(markdownFile, 'utf8');
  let fence = null;
  for (const line of text.split(/\r?\n/)) {
    const fenceMatch = line.match(/^\s*(`{3,}|~{3,})/);
    if (fenceMatch) {
      const marker = fenceMatch[1][0];
      if (fence === null) fence = { marker, length: fenceMatch[1].length };
      else if (marker === fence.marker && fenceMatch[1].length >= fence.length) fence = null;
      continue;
    }
    if (fence !== null) continue;
    const heading = line.match(/^#{1,6}\s+(.*?)\s*#*\s*$/);
    if (!heading) continue;
    const base = heading[1]
      .replace(/!\[([^\]]*)\]\([^)]*\)/g, '$1')
      .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1')
      .replace(/<[^>]+>/g, '')
      .replace(/`/g, '')
      .toLowerCase()
      .trim()
      .replace(/[^\p{L}\p{N}\s_-]/gu, '')
      .replace(/\s/g, '-');
    if (!base) continue;
    let slug = base;
    let suffix = 1;
    while (slugs.has(slug)) {
      slug = `${base}-${suffix}`;
      suffix += 1;
    }
    slugs.add(slug);
  }
  slugCache.set(markdownFile, slugs);
  return slugs;
}

let linkCount = 0;
let brokenLinks = 0;
let anchorCount = 0;
let brokenAnchors = 0;
for (const file of files) {
  if (!file.endsWith('.md')) continue;
  const text = fs.readFileSync(file, 'utf8');
  const dir = path.dirname(file);
  const linkRe = /\]\(([^)\s]+)\)/g;
  let match;
  while ((match = linkRe.exec(text))) {
    const rawTarget = match[1].trim();
    if (!rawTarget || rawTarget.startsWith('http') || rawTarget.startsWith('mailto:')) continue;
    const hashIndex = rawTarget.indexOf('#');
    const rawPath = hashIndex >= 0 ? rawTarget.slice(0, hashIndex) : rawTarget;
    const rawFragment = hashIndex >= 0 ? rawTarget.slice(hashIndex + 1) : '';
    let decodedPath;
    let decodedFragment;
    try {
      decodedPath = decodeURIComponent(rawPath);
      decodedFragment = decodeURIComponent(rawFragment);
    } catch {
      fail(`${rel(file)} has a malformed percent-encoded link: ${rawTarget}`);
      brokenLinks += 1;
      continue;
    }
    const resolved = decodedPath ? path.resolve(dir, decodedPath) : file;
    linkCount += 1;
    if (!fs.existsSync(resolved)) {
      fail(`${rel(file)} links to missing ${rawPath}`);
      brokenLinks += 1;
      continue;
    }
    if (!decodedFragment) continue;
    if (!resolved.endsWith('.md')) continue;
    anchorCount += 1;
    const wanted = decodedFragment.toLowerCase();
    if (!headingSlugs(resolved).has(wanted)) {
      fail(`${rel(file)} links to missing heading #${rawFragment} in ${rel(resolved)}`);
      brokenAnchors += 1;
    }
  }
}
if (brokenLinks === 0) pass(`all ${linkCount} relative markdown links resolve`);
if (brokenAnchors === 0) pass(`all ${anchorCount} markdown heading anchors resolve`);

// ---------------------------------------------------------------------------
// 2b-ii. Backticked bundle file paths
// ---------------------------------------------------------------------------

console.log('\nBundle path references');
let pathRefCount = 0;
let missingPathRefs = 0;
const bundlePathRe = /`((?:references|patterns|assets|agents|scripts|evals|tests|plugin)\/[A-Za-z0-9_./-]+\.(?:md|json|luau|lua|mjs|rbxmx))`/g;
for (const file of files) {
  if (!file.endsWith('.md')) continue;
  const text = fs.readFileSync(file, 'utf8');
  let match;
  while ((match = bundlePathRe.exec(text))) {
    pathRefCount += 1;
    if (!fs.existsSync(path.join(ROOT, match[1]))) {
      fail(`${rel(file)} names missing bundle file ${match[1]}`);
      missingPathRefs += 1;
    }
  }
}
if (missingPathRefs === 0) pass(`all ${pathRefCount} backticked bundle file paths exist`);

// ---------------------------------------------------------------------------
// 2c. Specialist agents
// ---------------------------------------------------------------------------

console.log('\nSpecialist agents');
const agentsDir = path.join(ROOT, 'agents');
const agentFiles = fs.existsSync(agentsDir)
  ? fs.readdirSync(agentsDir).filter((name) => /^apex-[a-z0-9-]+\.md$/.test(name)).sort()
  : [];
const agentNames = new Set(agentFiles.map((name) => name.slice(0, -3)));
const requiredAgentNames = new Set(
  [...requiredSet]
    .filter((name) => /^agents\/apex-[a-z0-9-]+\.md$/.test(name))
    .map((name) => path.basename(name, '.md')),
);
const EXPECTED_AGENTS = 45;
let agentIssues = 0;

for (const name of requiredAgentNames) {
  if (!agentNames.has(name)) {
    fail(`required agent missing from agents/: ${name}.md`);
    agentIssues += 1;
  }
}
for (const name of agentNames) {
  if (!requiredAgentNames.has(name)) {
    fail(`agent not in required list: agents/${name}.md`);
    agentIssues += 1;
  }
}
if (agentNames.size !== EXPECTED_AGENTS) {
  fail(`expected ${EXPECTED_AGENTS} specialist agents, found ${agentNames.size}`);
  agentIssues += 1;
}

const agentSections = ['Mission', 'Invoke when', 'Method', 'Deliverable', 'Hard fails', 'Handoffs'];
for (const name of [...agentNames].sort()) {
  const fileLabel = `agents/${name}.md`;
  const text = fs.readFileSync(path.join(agentsDir, `${name}.md`), 'utf8');
  const front = text.match(/^---\r?\n([\s\S]*?)\r?\n---/);
  if (!front) {
    fail(`${fileLabel}: missing YAML frontmatter`);
    agentIssues += 1;
    continue;
  }
  const fmName = front[1].match(/^name:\s*(.+?)\s*$/m);
  const fmDesc = front[1].match(/^description:\s*(.+?)\s*$/m);
  if (!fmName) {
    fail(`${fileLabel}: frontmatter missing name`);
    agentIssues += 1;
  } else if (fmName[1] !== name) {
    fail(`${fileLabel}: frontmatter name "${fmName[1]}" does not match filename`);
    agentIssues += 1;
  }
  if (!fmDesc) {
    fail(`${fileLabel}: frontmatter missing description`);
    agentIssues += 1;
  } else if (fmDesc[1].length < 120) {
    fail(`${fileLabel}: description is ${fmDesc[1].length} chars; needs >= 120`);
    agentIssues += 1;
  }

  const sectionText = (section) => {
    const marker = new RegExp(`^## ${section}\\s*$`, 'm');
    if (!marker.test(text)) return '';
    return text.split(marker)[1].split(/^## /m)[0];
  };

  const missingSections = agentSections.filter((section) => !sectionText(section));
  if (missingSections.length) {
    fail(`${fileLabel}: missing section(s): ${missingSections.join(', ')}`);
    agentIssues += 1;
  }
  const steps = (sectionText('Method').match(/^\d+\.\s/gm) || []).length;
  if (steps < 7) {
    fail(`${fileLabel}: Method has ${steps} numbered steps; needs >= 7`);
    agentIssues += 1;
  }
  const hardFails = (sectionText('Hard fails').match(/^- \S/gm) || []).length;
  if (hardFails < 5) {
    fail(`${fileLabel}: Hard fails has ${hardFails} bullets; needs >= 5`);
    agentIssues += 1;
  }
  const handoffBlock = sectionText('Handoffs');
  const handoffs = (handoffBlock.match(/^- \S/gm) || []).length;
  if (handoffs < 2) {
    fail(`${fileLabel}: Handoffs has ${handoffs} bullets; needs >= 2`);
    agentIssues += 1;
  }
  const handoffTargets = new Set((handoffBlock.match(/`(apex-[a-z0-9-]+)`/g) || []));
  if (handoffTargets.size < 1) {
    fail(`${fileLabel}: Handoffs names no target agent`);
    agentIssues += 1;
  }
  const fences = (sectionText('Deliverable').match(/^```/gm) || []).length;
  if (fences < 2) {
    fail(`${fileLabel}: Deliverable needs a fenced contract block`);
    agentIssues += 1;
  }
}
if (agentIssues === 0) {
  pass(`all ${agentNames.size} agents have matching frontmatter, sections, depth, and handoff contracts`);
}

const rosterPath = path.join(agentsDir, 'README.md');
const roster = fs.existsSync(rosterPath) ? fs.readFileSync(rosterPath, 'utf8') : '';
const unlistedAgents = [...agentNames].filter((name) => !roster.includes(`\`${name}\``));
if (unlistedAgents.length) {
  fail(`agents/README.md roster is missing: ${unlistedAgents.join(', ')}`);
} else {
  pass(`agents/README.md roster lists all ${agentNames.size} agents`);
}

const rootReadme = fs.existsSync(path.join(ROOT, 'README.md'))
  ? fs.readFileSync(path.join(ROOT, 'README.md'), 'utf8')
  : '';
const missingFromTree = [...agentNames].filter((name) => !rootReadme.includes(name));
if (missingFromTree.length) {
  fail(`README.md tree is missing agents: ${missingFromTree.join(', ')}`);
} else {
  pass('README.md tree lists every agent');
}

const skillText = fs.existsSync(skillPath) ? fs.readFileSync(skillPath, 'utf8') : '';
const countClaims = [
  ['SKILL.md', skillText.match(/(\d+)\s+specialist role prompts/)],
  ['README.md', rootReadme.match(/(\d+)\s+specialist role prompts/)],
  ['agents/README.md', roster.match(/(\d+)\s+specialist roles/)],
];
let countMismatch = 0;
for (const [label, match] of countClaims) {
  if (!match || Number(match[1]) !== agentNames.size) {
    fail(`${label}: specialist agent count claim missing or stale`);
    countMismatch += 1;
  }
}
if (countMismatch === 0) pass(`agent count claims agree (${agentNames.size})`);

// Bundle inventory counts must agree with the claims in SKILL.md and README.md.
const EXPECTED_PATTERNS = 19;
const EXPECTED_TEMPLATES = 27;
const EXPECTED_EVALS = 29;
const countIn = (dir, pattern) => {
  const full = path.join(ROOT, dir);
  return fs.existsSync(full) ? fs.readdirSync(full).filter((name) => pattern.test(name)).length : 0;
};
const actualPatterns = countIn('patterns', /^[A-Za-z0-9]+\.luau$/);
const actualTemplates = countIn('assets/templates', /\.md$/);
const actualEvals = countIn('evals', /^\d\d-[a-z0-9-]+\.md$/);
let inventoryIssues = 0;
for (const [label, actual, expected] of [
  ['patterns', actualPatterns, EXPECTED_PATTERNS],
  ['templates', actualTemplates, EXPECTED_TEMPLATES],
  ['evals', actualEvals, EXPECTED_EVALS],
]) {
  if (actual !== expected) {
    fail(`expected ${expected} ${label}, found ${actual}`);
    inventoryIssues += 1;
  }
}
const claims = [
  ['SKILL.md', skillText, 'nineteen dependency-free Luau modules'],
  ['README.md', rootReadme, 'nineteen dependency-free Luau modules'],
  ['README.md', rootReadme, 'twenty-seven specs'],
  ['README.md', rootReadme, 'twenty-nine prompts'],
  ['README.md', rootReadme, 'twenty-nine realistic prompts'],
  ['evals/README.md', fs.existsSync(path.join(ROOT, 'evals', 'README.md')) ? fs.readFileSync(path.join(ROOT, 'evals', 'README.md'), 'utf8') : '', 'twenty-nine'],
];
for (const [label, body, phrase] of claims) {
  if (!body.includes(phrase)) {
    fail(`${label}: missing count claim "${phrase}"`);
    inventoryIssues += 1;
  }
}
if (inventoryIssues === 0) pass(`inventory counts agree (${actualPatterns} patterns, ${actualTemplates} templates, ${actualEvals} evals)`);

// Every eval case carries the shared scoring contract, every template is a
// structured fill-in spec, and every pattern is documented with a test bullet.
let structureIssues = 0;
const evalSections = ['## Prompt', '## Must include', '## Must avoid', '## Scoring emphasis', '## Pass bar'];
for (const name of fs.readdirSync(path.join(ROOT, 'evals')).filter((n) => /^\d\d-[a-z0-9-]+\.md$/.test(n))) {
  const body = fs.readFileSync(path.join(ROOT, 'evals', name), 'utf8');
  for (const heading of evalSections) {
    const at = body.indexOf(heading);
    if (at === -1) {
      fail(`evals/${name}: missing section "${heading}"`);
      structureIssues += 1;
      continue;
    }
    const after = body.slice(at + heading.length);
    const next = after.search(/\n## /);
    const section = (next === -1 ? after : after.slice(0, next)).trim();
    if (section.length < 40) {
      fail(`evals/${name}: section "${heading}" is empty or too thin`);
      structureIssues += 1;
    }
    if ((heading === '## Must include' || heading === '## Must avoid') && !/^- /m.test(section)) {
      fail(`evals/${name}: section "${heading}" needs bulleted criteria`);
      structureIssues += 1;
    }
  }
}
if (structureIssues === 0) pass(`all ${actualEvals} eval cases carry complete scoring sections`);

let templateIssues = 0;
for (const name of fs.readdirSync(path.join(ROOT, 'assets', 'templates')).filter((n) => n.endsWith('.md'))) {
  const body = fs.readFileSync(path.join(ROOT, 'assets', 'templates', name), 'utf8');
  const headings = (body.match(/^#{1,6} /gm) || []).length;
  const hasTitle = /^# /m.test(body);
  const hasStructure = /^\|.*\|.*\|/m.test(body) || /^- \[ \]/m.test(body) || /^[A-Z][^\n]{0,40}:\s*$/m.test(body);
  if (!hasTitle || headings < 4 || !hasStructure) {
    fail(`assets/templates/${name}: needs a title, at least four headings, and fields/tables/checks`);
    templateIssues += 1;
  }
}
if (templateIssues === 0) pass(`all ${actualTemplates} templates have a title, fields/checks, and structure`);

let patternDocIssues = 0;
const patternsReadme = fs.readFileSync(path.join(ROOT, 'patterns', 'README.md'), 'utf8');
for (const name of fs.readdirSync(path.join(ROOT, 'patterns')).filter((n) => n.endsWith('.luau'))) {
  const stem = name.replace(/\.luau$/, '');
  if (!patternsReadme.includes(stem) || !patternsReadme.includes(`- **${stem}:**`)) {
    fail(`patterns/README.md: ${stem} needs a table row and a test-contract bullet`);
    patternDocIssues += 1;
  }
  if (!skillText.includes(stem)) {
    fail(`SKILL.md: pattern ${stem} is not listed`);
    patternDocIssues += 1;
  }
}
if (patternDocIssues === 0) pass(`all ${actualPatterns} patterns are documented in patterns/README.md and SKILL.md`);

let unknownAgentRefs = 0;
for (const file of files) {
  if (!file.endsWith('.md')) continue;
  const text = fs.readFileSync(file, 'utf8');
  const tokens = new Set(text.match(/\bapex-[a-z0-9-]+/g) || []);
  for (const token of tokens) {
    if (!agentNames.has(token)) {
      fail(`${rel(file)} mentions unknown agent "${token}"`);
      unknownAgentRefs += 1;
    }
  }
}
if (unknownAgentRefs === 0) {
  pass('every apex-* agent name mentioned in markdown resolves to an agent file');
}

// ---------------------------------------------------------------------------
// 3. JSON assets
// ---------------------------------------------------------------------------

console.log('\nAssets');
const palettePath = path.join(ROOT, 'assets', 'palettes.json');
try {
  const raw = fs.readFileSync(palettePath, 'utf8');
  const json = JSON.parse(raw);
  if (!json.palettes || Object.keys(json.palettes).length < 4) {
    fail('palettes.json needs at least four palettes');
  } else {
    pass(`palettes.json parses (${Object.keys(json.palettes).length} palettes)`);
  }
  const hexes = raw.match(/#[0-9A-Fa-f]{6}\b/g) || [];
  const bad = hexes.filter((hex) => !/^#[0-9A-Fa-f]{6}$/.test(hex));
  if (bad.length) fail(`invalid hex colors: ${bad.slice(0, 3).join(', ')}`);
  else pass(`all ${hexes.length} hex colors are valid`);
} catch (error) {
  fail(`palettes.json: ${error.message}`);
}

const rubricPath = path.join(ROOT, 'evals', 'rubric.json');
try {
  JSON.parse(fs.readFileSync(rubricPath, 'utf8'));
  pass('evals/rubric.json parses');
} catch (error) {
  fail(`evals/rubric.json: ${error.message}`);
}

// ---------------------------------------------------------------------------
// 4. Placeholders
// ---------------------------------------------------------------------------

console.log('\nContent');
const placeholder = /\b(TODO|TBD|FIXME|lorem ipsum)\b/i;
let placeholderHits = 0;
for (const file of files) {
  if (!/\.(md|json|luau?|mjs)$/i.test(file)) continue;
  // The verifier necessarily contains the words it searches for.
  if (rel(file) === 'scripts/verify_bundle.mjs') continue;
  const text = fs.readFileSync(file, 'utf8');
  const hit = text.match(placeholder);
  if (hit) {
    fail(`${rel(file)} contains placeholder "${hit[0]}"`);
    placeholderHits += 1;
  }
}
if (placeholderHits === 0) pass('no placeholder markers');

// An unclosed code fence silently swallows the rest of a reference.
let fenceFailures = 0;
for (const file of files) {
  if (!file.endsWith('.md')) continue;
  const text = fs.readFileSync(file, 'utf8');
  const fences = (text.match(/^```/gm) || []).length;
  if (fences % 2 !== 0) {
    fail(`${rel(file)} has an unclosed code fence`);
    fenceFailures += 1;
  }
}
if (fenceFailures === 0) pass('all markdown code fences are closed');

// ---------------------------------------------------------------------------
// 5. Plugin grounding against the Roblox API dump
// ---------------------------------------------------------------------------

console.log('\nPlugin API grounding');
const pluginPath = path.join(ROOT, 'plugin', 'ApexForge.server.lua');
let dump = null;
let dumpStatus = 'missing';
if (fs.existsSync(dumpPath)) {
  try {
    const parsedDump = JSON.parse(fs.readFileSync(dumpPath, 'utf8'));
    if (!Array.isArray(parsedDump.Classes) || !Array.isArray(parsedDump.Enums)) {
      fail(`API dump at ${dumpPath} must contain Classes and Enums arrays`);
      dumpStatus = 'invalid';
    } else {
      dump = parsedDump;
      dumpStatus = 'loaded';
      pass(`API dump loaded (${dump.Classes.length} classes, ${dump.Enums.length} enums)`);
    }
  } catch (error) {
    fail(`API dump at ${dumpPath} is not valid JSON: ${error.message}`);
    dumpStatus = 'invalid';
  }
} else if (options.dump) {
  fail(`API dump not found at ${dumpPath}; --dump requires an existing file`);
  dumpStatus = 'invalid';
} else {
  warn(`no API dump at ${dumpPath}; skipping ground-truth checks`);
}

if (fs.existsSync(pluginPath)) {
  const plugin = fs.readFileSync(pluginPath, 'utf8');
  if (!plugin.startsWith('--!nocheck')) fail('plugin source must start with --!nocheck');
  else pass('plugin has --!nocheck');

  if (dump) {
    const classes = new Map((dump.Classes || []).map((c) => [c.Name, c]));
    const enums = new Map((dump.Enums || []).map((e) => [e.Name, new Set((e.Items || []).map((i) => i.Name))]));

    const enumRe = /Enum\.([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)/g;
    const enumSeen = new Set();
    const enumFailuresBefore = failures;
    let m;
    while ((m = enumRe.exec(plugin))) {
      const key = `${m[1]}.${m[2]}`;
      if (enumSeen.has(key)) continue;
      enumSeen.add(key);
      const items = enums.get(m[1]);
      if (!items) fail(`unknown enum: Enum.${m[1]}`);
      else if (!items.has(m[2])) fail(`unknown enum item: Enum.${key}`);
    }
    if (failures === enumFailuresBefore) pass(`all ${enumSeen.size} enum references exist`);

    const classRe = /Instance\.new\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g;
    const classSeen = new Set();
    const classFailuresBefore = failures;
    while ((m = classRe.exec(plugin))) {
      classSeen.add(m[1]);
      if (!classes.has(m[1])) fail(`unknown class: ${m[1]}`);
    }
    if (failures === classFailuresBefore) pass(`all ${classSeen.size} Instance.new classes exist`);

    const serviceRe = /GetService\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g;
    const serviceSeen = new Set();
    const serviceFailuresBefore = failures;
    while ((m = serviceRe.exec(plugin))) {
      serviceSeen.add(m[1]);
      const cls = classes.get(m[1]);
      if (!cls) fail(`unknown service class: ${m[1]}`);
      else if (!(cls.Tags || []).includes('Service')) fail(`not a service: ${m[1]}`);
    }
    if (failures === serviceFailuresBefore) pass(`all ${serviceSeen.size} services are real services`);
    const emitterBlock = plugin.match(/local function addEmitter[\s\S]*?\nend\n/);
    if (emitterBlock) {
      // Verify property names used in table-style emitter setup, including inherited ones.
      const propsOf = (className) => {
        const props = new Set();
        const guard = new Set();
        let current = classes.get(className);
        while (current && !guard.has(current.Name)) {
          guard.add(current.Name);
          for (const member of current.Members || []) {
            if (member.MemberType === 'Property') props.add(member.Name);
          }
          current = current.Superclass ? classes.get(current.Superclass) : null;
        }
        return props;
      };
      const emitterProps = propsOf('ParticleEmitter');
      const keys = [...emitterBlock[0].matchAll(/\b([A-Z][A-Za-z0-9_]+)\s*=/g)].map((x) => x[1]);
      const ignored = new Set(['ParticleEmitter']);
      const emitterFailuresBefore = failures;
      for (const key of new Set(keys)) {
        if (ignored.has(key)) continue;
        if (!emitterProps.has(key)) fail(`ParticleEmitter has no property ${key}`);
      }
      if (failures === emitterFailuresBefore) pass('emitter property names check out');
    }
  }

  if (!plugin.includes('ChangeHistoryService')) fail('plugin does not create undo waypoints');
  else pass('plugin creates undo waypoints');

  // Strip comments and strings while preserving offsets, then check delimiters.
  const blank = (text) => text.replace(/[^\n]/g, ' ');
  const stripped = plugin
    .replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, blank)
    .replace(/\[(=*)\[[\s\S]*?\]\1\]/g, blank)
    .replace(/--[^\n]*/g, '')
    .replace(/"(?:\\.|[^"\\\n])*"/g, blank)
    .replace(/'(?:\\.|[^'\\\n])*'/g, blank);

  const pairs = [['(', ')'], ['{', '}'], ['[', ']']];
  let delimitersOk = true;
  for (const [open, close] of pairs) {
    const a = (stripped.match(new RegExp(`\\${open}`, 'g')) || []).length;
    const b = (stripped.match(new RegExp(`\\${close}`, 'g')) || []).length;
    if (a !== b) {
      fail(`unbalanced ${open}${close}: ${a} vs ${b}`);
      delimitersOk = false;
    }
  }
  if (delimitersOk) pass('delimiters are balanced');

  // Block structure: function/if/for/while/do/repeat must close correctly.
  // This catches missing `end`s that a delimiter check cannot see.
  const stack = [];
  let line = 1;
  let lastIndex = 0;
  const blockRe = /\b(function|if|for|while|do|then|repeat|until|end|elseif|else)\b/g;
  let token;
  let blockError = false;
  while ((token = blockRe.exec(stripped))) {
    for (let i = lastIndex; i < token.index; i++) {
      if (stripped[i] === '\n') line += 1;
    }
    lastIndex = token.index;
    const word = token[1];
    const top = stack[stack.length - 1];

    if (word === 'function' || word === 'if' || word === 'repeat') {
      stack.push({ type: word, line });
    } else if (word === 'for' || word === 'while') {
      stack.push({ type: word, line, doSeen: false });
    } else if (word === 'do') {
      if (top && (top.type === 'for' || top.type === 'while') && !top.doSeen) {
        top.doSeen = true;
      } else {
        stack.push({ type: 'do', line });
      }
    } else if (word === 'end') {
      if (!top) {
        fail(`line ${line}: end without an open block`);
        blockError = true;
        break;
      }
      if ((top.type === 'for' || top.type === 'while') && !top.doSeen) {
        fail(`line ${line}: loop closed before its do`);
        blockError = true;
        break;
      }
      stack.pop();
    } else if (word === 'until') {
      if (!top || top.type !== 'repeat') {
        fail(`line ${line}: until without repeat`);
        blockError = true;
        break;
      }
      stack.pop();
    } else if (word === 'elseif' || word === 'else') {
      if (!top || top.type !== 'if') {
        fail(`line ${line}: ${word} outside an if block`);
        blockError = true;
        break;
      }
    }
  }

  if (!blockError && stack.length) {
    fail(`${stack.length} unclosed block(s); first is ${stack[0].type} at line ${stack[0].line}`);
    blockError = true;
  }
  if (!blockError) pass('Lua block structure is balanced');
}

// ---------------------------------------------------------------------------
// 5b. Luau pattern files
// ---------------------------------------------------------------------------

console.log('\nLuau patterns');

function stripLuau(text) {
  const blank = (value) => value.replace(/[^\n]/g, ' ');
  return text
    .replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, blank)
    .replace(/\[(=*)\[[\s\S]*?\]\1\]/g, blank)
    .replace(/--[^\n]*/g, '')
    .replace(/"(?:\\.|[^"\\\n])*"/g, blank)
    .replace(/'(?:\\.|[^'\\\n])*'/g, blank);
}

function checkLuauBalance(text, label) {
  const stripped = stripLuau(text);
  let balanceOk = true;

  for (const [open, close] of [['(', ')'], ['{', '}'], ['[', ']']]) {
    const left = (stripped.match(new RegExp(`\\${open}`, 'g')) || []).length;
    const right = (stripped.match(new RegExp(`\\${close}`, 'g')) || []).length;
    if (left !== right) {
      fail(`${label}: unbalanced ${open}${close}: ${left} vs ${right}`);
      balanceOk = false;
    }
  }

  const stack = [];
  let line = 1;
  let lastIndex = 0;
  let blockError = false;
  const blockRe = /\b(function|if|for|while|do|then|repeat|until|end|elseif|else)\b/g;
  let token;
  while ((token = blockRe.exec(stripped))) {
    for (let i = lastIndex; i < token.index; i += 1) {
      if (stripped[i] === '\n') line += 1;
    }
    lastIndex = token.index;
    const word = token[1];
    const top = stack[stack.length - 1];

    if (word === 'function' || word === 'if' || word === 'repeat') {
      stack.push({ type: word, line });
    } else if (word === 'for' || word === 'while') {
      stack.push({ type: word, line, doSeen: false });
    } else if (word === 'do') {
      if (top && (top.type === 'for' || top.type === 'while') && !top.doSeen) {
        top.doSeen = true;
      } else {
        stack.push({ type: 'do', line });
      }
    } else if (word === 'end') {
      if (!top) {
        fail(`${label}: line ${line}: end without an open block`);
        blockError = true;
        break;
      }
      if ((top.type === 'for' || top.type === 'while') && !top.doSeen) {
        fail(`${label}: line ${line}: loop closed before its do`);
        blockError = true;
        break;
      }
      stack.pop();
    } else if (word === 'until') {
      if (!top || top.type !== 'repeat') {
        fail(`${label}: line ${line}: until without repeat`);
        blockError = true;
        break;
      }
      stack.pop();
    } else if (word === 'elseif' || word === 'else') {
      if (!top || top.type !== 'if') {
        fail(`${label}: line ${line}: ${word} outside an if block`);
        blockError = true;
        break;
      }
    }
  }

  if (!blockError && stack.length) {
    fail(`${label}: ${stack.length} unclosed block(s); first is ${stack[0].type} at line ${stack[0].line}`);
    blockError = true;
  }
  return balanceOk && !blockError;
}

const patternFiles = files.filter((file) => file.endsWith('.luau'));
if (patternFiles.length === 0) {
  fail('no .luau pattern files found');
} else {
  pass(`${patternFiles.length} Luau pattern files found`);
}

for (const file of patternFiles) {
  const label = rel(file);
  const text = fs.readFileSync(file, 'utf8');
  if (!text.startsWith('--!nocheck') && !text.startsWith('--!strict') && !text.startsWith('--!nonstrict')) {
    fail(`${label}: missing Luau mode directive`);
  }
  const balanced = checkLuauBalance(text, label);
  if (balanced) pass(`${label}: delimiters and blocks balanced`);

  // Preallocation contract: Instance.new may appear in constructors (and
  // constructor helpers), never after the first colon method. This is where a
  // per-frame/play/emit/spawn allocation would otherwise creep in.
  const codeLines = stripLuau(text).split('\n');
  const constructorLine = codeLines.findIndex((line) => /^function\s+[A-Za-z_][A-Za-z0-9_]*\.new\s*\(/.test(line));
  const firstMethod = codeLines.findIndex((line, index) =>
    (constructorLine < 0 || index > constructorLine)
    && /^function\s+[A-Za-z_][A-Za-z0-9_]*:/.test(line)
  );
  if (firstMethod >= 0) {
    const late = [];
    for (let i = firstMethod; i < codeLines.length; i += 1) {
      if (/\bInstance\.new\b/.test(codeLines[i])) late.push(i + 1);
    }
    if (late.length > 0) {
      fail(`${label}: Instance.new after the first method (lines ${late.join(', ')}); preallocate in the constructor`);
    } else {
      pass(`${label}: Instance.new stays in the constructor (no hot-path allocation)`);
    }
  }
}

if (dump) {
  const classes = new Map((dump.Classes || []).map((c) => [c.Name, c]));
  const enums = new Map((dump.Enums || []).map((e) => [e.Name, new Set((e.Items || []).map((i) => i.Name))]));

  for (const file of patternFiles) {
    const label = rel(file);
    const text = fs.readFileSync(file, 'utf8');
    const failuresBefore = failures;

    const enumRe = /Enum\.([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)/g;
    const enumSeen = new Set();
    let match;
    while ((match = enumRe.exec(text))) {
      enumSeen.add(`${match[1]}.${match[2]}`);
    }
    for (const key of enumSeen) {
      const [enumName, itemName] = key.split('.');
      const items = enums.get(enumName);
      if (!items) fail(`${label}: unknown enum Enum.${enumName}`);
      else if (!items.has(itemName)) fail(`${label}: unknown enum item Enum.${key}`);
    }

    const classRe = /Instance\.new\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g;
    const classSeen = new Set();
    while ((match = classRe.exec(text))) classSeen.add(match[1]);
    for (const className of classSeen) {
      if (!classes.has(className)) fail(`${label}: unknown class ${className}`);
    }

    const serviceRe = /GetService\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g;
    const serviceSeen = new Set();
    while ((match = serviceRe.exec(text))) serviceSeen.add(match[1]);
    for (const service of serviceSeen) {
      const cls = classes.get(service);
      if (!cls) fail(`${label}: unknown service class ${service}`);
      else if (!(cls.Tags || []).includes('Service')) fail(`${label}: not a service ${service}`);
    }

    if (failures === failuresBefore) {
      pass(`${label}: ${enumSeen.size} enums, ${classSeen.size} classes, ${serviceSeen.size} services grounded`);
    }
  }
} else if (dumpStatus === 'missing') {
  warn('pattern API grounding skipped (no API dump)');
}

// ---------------------------------------------------------------------------
// 5c. API names cited in markdown
// ---------------------------------------------------------------------------

console.log('\nMarkdown API grounding');
if (dump) {
  const classMap = new Map((dump.Classes || []).map((c) => [c.Name, c]));
  const enumMap = new Map((dump.Enums || []).map((e) => [e.Name, new Set((e.Items || []).map((i) => i.Name))]));
  const memberCache = new Map();
  const memberExists = (className, memberName) => {
    const key = `${className}.${memberName}`;
    if (memberCache.has(key)) return memberCache.get(key);
    let current = classMap.get(className);
    const seen = new Set();
    let found = false;
    while (current && !seen.has(current.Name)) {
      seen.add(current.Name);
      if ((current.Members || []).some((m) => m.Name === memberName)) {
        found = true;
        break;
      }
      current = current.Superclass ? classMap.get(current.Superclass) : null;
    }
    memberCache.set(key, found);
    return found;
  };

  const apiRefs = new Set();
  const enumRefs = new Set();
  for (const file of files) {
    if (!file.endsWith('.md')) continue;
    const text = fs.readFileSync(file, 'utf8');
    for (const match of text.matchAll(/`([A-Z][A-Za-z0-9_]+)([.:])([A-Za-z_][A-Za-z0-9_]*)`/g)) {
      const [, className, , memberName] = match;
      if (!classMap.has(className)) continue;
      if (className === 'Instance' && memberName === 'new') continue;
      apiRefs.add(`${className}.${memberName}`);
    }
    for (const match of text.matchAll(/Enum\.([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)/g)) {
      enumRefs.add(`Enum.${match[1]}.${match[2]}`);
    }
  }

  // Also ground Instance.new classes and GetService services used inside
  // markdown fenced code blocks, not just backticked Class.member citations.
  const codeClasses = new Set();
  const codeServices = new Set();
  let codeIssues = 0;
  for (const file of files) {
    if (!file.endsWith('.md')) continue;
    const text = fs.readFileSync(file, 'utf8');
    for (const block of text.matchAll(/```[^\n]*\n([\s\S]*?)```/g)) {
      const code = block[1];
      for (const match of code.matchAll(/Instance\.new\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g)) {
        const className = match[1];
        codeClasses.add(className);
        if (!classMap.has(className)) {
          fail(`markdown code block in ${rel(file)} creates unknown class: ${className}`);
          codeIssues += 1;
        }
      }
      for (const match of code.matchAll(/GetService\(\s*["']([A-Za-z0-9_]+)["']\s*[,)]/g)) {
        const service = match[1];
        codeServices.add(service);
        const cls = classMap.get(service);
        if (!cls) {
          fail(`markdown code block in ${rel(file)} uses unknown service class: ${service}`);
          codeIssues += 1;
        } else if (!(cls.Tags || []).includes('Service')) {
          fail(`markdown code block in ${rel(file)} calls GetService on non-service: ${service}`);
          codeIssues += 1;
        }
      }
    }
  }
  if (codeIssues === 0) {
    pass(`all ${codeClasses.size} Instance.new classes and ${codeServices.size} services in markdown code blocks resolve`);
  }

  let mdIssues = 0;
  for (const ref of apiRefs) {
    const [className, memberName] = ref.split('.');
    if (!memberExists(className, memberName)) {
      fail(`markdown cites unknown API member: ${ref}`);
      mdIssues += 1;
    }
  }
  for (const ref of enumRefs) {
    const [, enumName, itemName] = ref.split('.');
    const items = enumMap.get(enumName);
    if (!items) {
      fail(`markdown cites unknown enum: Enum.${enumName}`);
      mdIssues += 1;
    } else if (!items.has(itemName)) {
      fail(`markdown cites unknown enum item: ${ref}`);
      mdIssues += 1;
    }
  }
  if (mdIssues === 0) {
    pass(`all ${apiRefs.size} Class.member and ${enumRefs.size} Enum.item citations resolve`);
  }
} else if (dumpStatus === 'missing') {
  warn('markdown API grounding skipped (no API dump)');
}

// ---------------------------------------------------------------------------
// Summary
// ---------------------------------------------------------------------------

const total = files.length;
console.log(`\n${failures === 0 ? 'OK' : 'FAILED'}  ${total} files, ${failures} failure(s), ${warnings} warning(s)\n`);
process.exit(failures === 0 ? 0 : 1);
