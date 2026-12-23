#!/usr/bin/env node
/**
 * Run every deterministic pattern spec in tests/ with the official Luau CLI.
 *
 * Each tests/<Name>.spec.luau is a standalone Luau script that requires the
 * module under test (../patterns/<Name>) and the shared assertion helper
 * (./harness). A spec passes only when the CLI exits 0 and the spec prints
 * exactly one line of the form:
 *
 *   PASS  <Name> (<count> checks)
 *
 * with <Name> matching the file name and <count> greater than zero. A missing
 * marker, a failed assertion, an error, a timeout, or a non-zero exit fails the
 * run. Unlike scripts/check_luau.mjs (compiles only) and verify_bundle.mjs
 * (static checks), this executes the pure-Luau modules for real.
 *
 * Usage:
 *   node scripts/test_patterns.mjs
 *   node scripts/test_patterns.mjs --luau path/to/luau
 *
 * Interpreter lookup: --luau, then LUAU, then luau(.exe) on PATH.
 */

import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const SPEC_TIMEOUT_MS = 30000;
const PASS_LINE = /^PASS {2}(\S+) \((\d+) checks\)$/;

function usage() {
  console.log(`Usage: node scripts/test_patterns.mjs [--luau path/to/luau]

Runs every tests/*.spec.luau with the Luau CLI and prints one summary line.
Lookup order for the interpreter: --luau, LUAU, then luau(.exe) on PATH.
Releases: https://github.com/luau-lang/luau/releases`);
}

function fail(message, code = 1) {
  console.error(`test_patterns: ${message}`);
  process.exit(code);
}

function parseArgs(argv) {
  let explicit = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--luau') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) {
        fail('--luau needs a value', 2);
      }
      explicit = value;
      index += 1;
    } else {
      fail(`unknown argument: ${arg}`, 2);
    }
  }
  return explicit;
}

function usableInterpreter(candidate) {
  const probe = spawnSync(candidate, ['--help'], { stdio: 'ignore' });
  return !probe.error;
}

function resolveInterpreter(explicitArg) {
  const explicit = explicitArg || process.env.LUAU;
  if (explicit) {
    const hasSeparator = explicit.includes('/') || explicit.includes('\\');
    const exeSuffix = process.platform === 'win32' && !explicit.toLowerCase().endsWith('.exe')
      ? [`${explicit}.exe`]
      : [];
    const candidates = hasSeparator
      ? [explicit, ...exeSuffix].map((candidate) => path.resolve(candidate))
      : [explicit, ...exeSuffix];
    for (const candidate of candidates) {
      if (usableInterpreter(candidate)) return candidate;
    }
    fail(`interpreter not found or not runnable: ${explicit}`, 2);
  }
  const names = process.platform === 'win32' ? ['luau.exe', 'luau'] : ['luau'];
  for (const name of names) {
    if (usableInterpreter(name)) return name;
  }
  fail(
    'luau was not found. Install the Luau CLI and put it on PATH, '
    + 'or pass --luau path/to/luau (or set LUAU).\n'
    + 'Releases: https://github.com/luau-lang/luau/releases',
    2,
  );
}

function indentDetail(text) {
  return text
    .replace(/\r\n/g, '\n')
    .split('\n')
    .map((line) => line.trimEnd())
    .filter((line) => line.length > 0)
    .slice(0, 24)
    .map((line) => `        ${line}`)
    .join('\n');
}

function parsePassLine(stdout) {
  const lines = stdout.replace(/\r\n/g, '\n').split('\n');
  const passes = [];
  for (const line of lines) {
    const match = line.match(PASS_LINE);
    if (match) passes.push({ name: match[1], checks: Number(match[2]) });
  }
  return passes;
}

const explicitArg = parseArgs(process.argv.slice(2));
const interpreter = resolveInterpreter(explicitArg);

const testsDir = path.join(ROOT, 'tests');
let specFiles;
try {
  specFiles = fs.readdirSync(testsDir)
    .filter((name) => name.endsWith('.spec.luau'))
    .sort((a, b) => a.localeCompare(b));
} catch {
  fail('tests/ directory was not found', 2);
}
if (specFiles.length === 0) {
  fail('no tests/*.spec.luau files were found', 1);
}

let failures = 0;
let totalChecks = 0;

for (const file of specFiles) {
  const expectedName = file.replace(/\.spec\.luau$/, '');
  const specPath = path.join(testsDir, file);
  const run = spawnSync(interpreter, [specPath], {
    cwd: ROOT,
    encoding: 'utf8',
    timeout: SPEC_TIMEOUT_MS,
    maxBuffer: 8 * 1024 * 1024,
  });

  const stdout = typeof run.stdout === 'string' ? run.stdout : '';
  const stderr = typeof run.stderr === 'string' ? run.stderr : '';
  let reason = null;

  if (run.error && run.error.code === 'ETIMEDOUT') {
    reason = `timed out after ${SPEC_TIMEOUT_MS / 1000}s`;
  } else if (run.error) {
    reason = `could not start the interpreter: ${run.error.message}`;
  } else if (run.status !== 0) {
    reason = run.signal ? `killed by signal ${run.signal}` : `exited with code ${run.status}`;
  } else {
    const passes = parsePassLine(stdout);
    if (passes.length === 0) {
      reason = 'no PASS line was printed';
    } else if (passes.length > 1) {
      reason = `expected one PASS line, got ${passes.length}`;
    } else if (passes[0].name !== expectedName) {
      reason = `PASS line names ${passes[0].name}, expected ${expectedName}`;
    } else if (!(passes[0].checks > 0)) {
      reason = 'PASS line reported zero checks';
    } else if (stderr.trim().length > 0) {
      reason = 'wrote to stderr while passing';
    } else {
      totalChecks += passes[0].checks;
      console.log(`  PASS  ${passes[0].name} (${passes[0].checks} checks)`);
    }
  }

  if (reason !== null) {
    failures += 1;
    console.error(`  FAIL  ${file}`);
    console.error(`        ${reason}`);
    if (stderr.trim().length > 0) console.error(indentDetail(stderr));
    if (stdout.trim().length > 0) console.error(indentDetail(stdout));
  }
}

if (failures > 0) {
  console.error(`FAILED  ${failures} of ${specFiles.length} specs failed, ${totalChecks} runtime checks passed`);
  process.exit(1);
}
console.log(`OK  ${specFiles.length} specs, ${totalChecks} runtime checks passed`);
