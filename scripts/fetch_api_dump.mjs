#!/usr/bin/env node
/**
 * Download the Roblox API dump used by scripts/verify_bundle.mjs.
 *
 * The dump is a community mirror (MaximumADHD/Roblox-Client-Tracker) of the
 * API metadata published by Roblox. It is only used for offline name checks:
 * classes, services, enums, and members cited by the skill and the prompt.
 *
 * Usage:
 *   node scripts/fetch_api_dump.mjs
 *   node scripts/fetch_api_dump.mjs --out path/to/api-dump.json
 *   node scripts/fetch_api_dump.mjs --url https://example.test/API-Dump.json
 *   node scripts/fetch_api_dump.mjs --help
 *
 * Network failures, HTTP 408/429/5xx responses, timeouts, and body read
 * failures are retried with backoff, up to three attempts total (two retries).
 * The file is written only after the download parses as JSON and contains
 * non-empty Classes and Enums arrays.
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const DEFAULT_URL = 'https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json';
const DEFAULT_OUT = path.join(ROOT, '.forge', 'api-dump.json');
const MAX_ATTEMPTS = 3;
const REQUEST_TIMEOUT_MS = 60000;
const RETRYABLE_STATUS = new Set([408, 429, 500, 502, 503, 504]);

function usage() {
  console.log(`Usage: node scripts/fetch_api_dump.mjs [--out path/to/api-dump.json] [--url url]

Downloads the current Roblox API dump as JSON and validates that it has
non-empty Classes and Enums arrays. Default output: .forge/api-dump.json
Default source: MaximumADHD/Roblox-Client-Tracker API-Dump.json mirror.

Network errors, timeouts, and HTTP 408/429/5xx responses are retried with
backoff, up to ${MAX_ATTEMPTS} attempts total.`);
}

function fail(message, code = 1) {
  console.error(`fetch_api_dump: ${message}`);
  process.exit(code);
}

function parseArgs(argv) {
  let out = null;
  let url = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--out' || arg === '--url') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) {
        fail(`${arg} needs a value`, 2);
      }
      if (arg === '--out') out = value;
      else url = value;
      index += 1;
    } else {
      fail(`unknown argument: ${arg}`, 2);
    }
  }
  return { out, url };
}

function retryDelayMs(response, attempt) {
  const header = response?.headers?.get('retry-after');
  if (header && /^\d+$/.test(header.trim())) {
    return Math.min(Number(header.trim()), 10) * 1000;
  }
  return attempt * 2000;
}

if (typeof fetch !== 'function') {
  fail('this script needs Node 20 or newer (global fetch is missing)');
}

const parsed = parseArgs(process.argv.slice(2));
const outPath = parsed.out ? path.resolve(parsed.out) : DEFAULT_OUT;
const url = parsed.url || DEFAULT_URL;

let response = null;
let text = null;
let completed = false;
let lastError = null;
let attemptsMade = 0;

function attemptLabel(count) {
  return count === 1 ? '1 attempt' : `${count} attempts`;
}

function wait(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function discardBody(res) {
  try {
    await res.body?.cancel();
  } catch {
    // The body is already closed or unusable; nothing left to release.
  }
}

for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt += 1) {
  attemptsMade = attempt;
  response = null;
  try {
    response = await fetch(url, {
      headers: { 'user-agent': 'roblox-apex-fetch-api-dump' },
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
  } catch (error) {
    lastError = error;
  }

  if (response) {
    if (response.ok) {
      try {
        text = await response.text();
        completed = true;
        lastError = null;
        break;
      } catch (error) {
        // A timeout or dropped connection while reading the body is retryable.
        await discardBody(response);
        response = null;
        text = null;
        lastError = error;
      }
    } else if (!RETRYABLE_STATUS.has(response.status)) {
      break;
    } else {
      await discardBody(response);
    }
  }

  if (attempt < MAX_ATTEMPTS) {
    await wait(retryDelayMs(response, attempt));
  }
}

if (!completed) {
  if (response && !response.ok) {
    const status = response.statusText ? `${response.status} ${response.statusText}` : `${response.status}`;
    fail(`download failed after ${attemptLabel(attemptsMade)}: HTTP ${status}`);
  }
  fail(`download failed after ${attemptLabel(attemptsMade)}: ${lastError?.message || 'unknown network error'}`);
}

let dump;
try {
  dump = JSON.parse(text);
} catch (error) {
  fail(`download is not valid JSON: ${error.message}`);
}
if (!Array.isArray(dump.Classes) || dump.Classes.length === 0) {
  fail('download has no Classes array; refusing to write it as an API dump');
}
if (!Array.isArray(dump.Enums) || dump.Enums.length === 0) {
  fail('download has no Enums array; refusing to write it as an API dump');
}

fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, text);

const kb = Math.round(Buffer.byteLength(text) / 1024);
console.log(`fetched API dump: ${dump.Classes.length} classes, ${dump.Enums.length} enums (${kb} KB)${attemptsMade > 1 ? ` after ${attemptsMade} attempts` : ''}`);
console.log(`written to ${outPath}`);
console.log('next: node scripts/verify_bundle.mjs');
