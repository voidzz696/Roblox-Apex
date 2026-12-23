#!/usr/bin/env node
/**
 * Syntax-check every Luau source file and every lua/luau code fence in the repo.
 *
 * This uses the official Luau compiler (luau-compile --null) to parse and
 * compile each unit. It does not need Roblox types and does not execute code,
 * so it proves syntax and nothing about runtime behavior.
 *
 * Usage:
 *   node scripts/check_luau.mjs
 *   node scripts/check_luau.mjs --compiler path/to/luau-compile
 *
 * Compiler lookup: --compiler, then LUAU_COMPILE, then luau-compile(.exe) on PATH.
 */

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function usage() {
  console.log(`Usage: node scripts/check_luau.mjs [--compiler path/to/luau-compile]

Compiles every .luau/.lua file and every fenced lua/luau markdown block.
Lookup order for the compiler: --compiler, LUAU_COMPILE, then
luau-compile(.exe) on PATH. Releases: https://github.com/luau-lang/luau/releases`);
}

function argError(message) {
  console.error(`check_luau: ${message}`);
  process.exit(2);
}

function parseArgs(argv) {
  let compiler = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--compiler') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) argError('--compiler needs a value');
      compiler = value;
      index += 1;
    } else {
      argError(`unknown argument: ${arg}`);
    }
  }
  return { compiler };
}

function fail(message, code = 1) {
  console.error(`check_luau: ${message}`);
  process.exit(code);
}

function usableCompiler(candidate) {
  const probe = spawnSync(candidate, ['--help'], { stdio: 'ignore' });
  return !probe.error;
}

const parsedArgs = parseArgs(process.argv.slice(2));

function resolveCompiler() {
  const explicit = parsedArgs.compiler || process.env.LUAU_COMPILE;
  if (explicit) {
    const hasSeparator = explicit.includes('/') || explicit.includes('\\');
    const exeSuffix = process.platform === 'win32' && !explicit.toLowerCase().endsWith('.exe')
      ? [`${explicit}.exe`]
      : [];
    const candidates = hasSeparator
      ? [explicit, ...exeSuffix].map((candidate) => path.resolve(candidate))
      : [explicit, ...exeSuffix];
    for (const candidate of candidates) {
      if (usableCompiler(candidate)) return candidate;
    }
    fail(`compiler not found or not runnable: ${explicit}`, 2);
  }
  const names = process.platform === 'win32'
    ? ['luau-compile.exe', 'luau-compile']
    : ['luau-compile'];
  for (const name of names) {
    if (usableCompiler(name)) return name;
  }
  fail(
    'luau-compile was not found. Install the Luau CLI and put it on PATH, '
    + 'or pass --compiler path/to/luau-compile (or set LUAU_COMPILE).\n'
    + 'Releases: https://github.com/luau-lang/luau/releases',
    2,
  );
}

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.name === '.git' || entry.name === 'dist' || entry.name === 'node_modules' || entry.name === '.forge') {
      continue;
    }
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full, out);
    else if (entry.isFile()) out.push(full);
  }
  return out;
}

function rel(file) {
  return path.relative(ROOT, file).replaceAll('\\', '/');
}

function outputOf(error) {
  const parts = [error.stderr, error.stdout].filter(Boolean).map((part) => part.toString().trim());
  return parts.join('\n').split(/\r?\n/).filter(Boolean).slice(0, 3).join(' / ') || error.message;
}

const compiler = resolveCompiler();
const allFiles = walk(ROOT).sort((a, b) => rel(a).localeCompare(rel(b)));

const luaFiles = allFiles.filter((file) => /\.(luau|lua)$/i.test(file));
const mdFiles = allFiles.filter((file) => file.endsWith('.md'));

/** Collect fenced lua/luau blocks with their 1-based starting line. */
function luaBlocks(text) {
  const lines = text.split(/\r?\n/);
  const blocks = [];
  for (let index = 0; index < lines.length; index += 1) {
    const open = lines[index].match(/^(`{3,})\s*(lua|luau)\s*$/i);
    if (!open) continue;
    const fence = open[1];
    const close = new RegExp(`^\`{${fence.length},}\\s*$`);
    const start = index + 1;
    let end = index + 1;
    while (end < lines.length && !close.test(lines[end])) end += 1;
    blocks.push({ line: start + 1, code: lines.slice(start, end).join('\n') });
    index = end;
  }
  return blocks;
}

function check(unit) {
  try {
    execFileSync(compiler, ['--null', unit.file], { stdio: 'pipe' });
    return null;
  } catch (error) {
    return outputOf(error);
  }
}

let failures = 0;
let blockCount = 0;
const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), 'apex-luau-'));

try {
  const units = [];

  for (const file of luaFiles) {
    units.push({ label: rel(file), file });
  }

  let blockIndex = 0;
  for (const file of mdFiles) {
    const blocks = luaBlocks(fs.readFileSync(file, 'utf8'));
    for (const block of blocks) {
      blockIndex += 1;
      const tempFile = path.join(tempDir, `block_${String(blockIndex).padStart(3, '0')}.luau`);
      fs.writeFileSync(tempFile, block.code);
      units.push({ label: `${rel(file)}:${block.line} (fenced ${blockIndex})`, file: tempFile });
      blockCount += 1;
    }
  }

  for (const unit of units) {
    const problem = check(unit);
    if (problem) {
      failures += 1;
      const detail = problem
        .split(unit.file).join(unit.label)
        .split(unit.file.replaceAll('\\', '/')).join(unit.label)
        .split(tempDir).join('')
        .split(tempDir.replaceAll('\\', '/')).join('');
      console.error(`  FAIL  ${unit.label}`);
      console.error(`        ${detail}`);
    }
  }
} finally {
  fs.rmSync(tempDir, { recursive: true, force: true });
}

if (failures > 0) {
  console.error(`FAILED  ${luaFiles.length} Luau files, ${blockCount} fenced blocks, ${failures} failure(s)`);
  process.exit(1);
}
console.log(`OK  ${luaFiles.length} Luau files and ${blockCount} fenced lua/luau blocks compile with ${compiler}`);
