#!/usr/bin/env node
/**
 * Package the skill folder as a .skill archive (a zip with SKILL.md at the root).
 *
 * Usage:
 *   node scripts/package_skill.mjs
 *   node scripts/package_skill.mjs --out C:\path\to\roblox-apex.skill
 *
 * The writer is intentionally dependency-free. It emits forward-slash entry
 * names, which is what the ZIP format and cross-platform skill installers
 * expect. The previous PowerShell Compress-Archive path produced backslashes
 * on Windows, so this script no longer shells out.
 *
 * Excludes build output (plugin/dist), node_modules, and the archive itself.
 * Run scripts/verify_bundle.mjs before packaging.
 */

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');

function usage() {
  console.log(`Usage: node scripts/package_skill.mjs [--out path/to/roblox-apex.skill]

Packages the skill folder as a .skill ZIP archive with SKILL.md at the root.
Excludes dist/, plugin/dist/, node_modules/, previous .skill/.zip archives, and
dot-files/dot-directories. Default output: dist/roblox-apex.skill`);
}

function argError(message) {
  console.error(`package_skill: ${message}`);
  process.exit(2);
}

function parseArgs(argv) {
  let out = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--out') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) argError('--out needs a value');
      out = value;
      index += 1;
    } else {
      argError(`unknown argument: ${arg}`);
    }
  }
  return { out };
}

const options = parseArgs(process.argv.slice(2));
const outPath = options.out
  ? path.resolve(options.out)
  : path.join(ROOT, 'dist', 'roblox-apex.skill');

if (!fs.existsSync(path.join(ROOT, 'SKILL.md'))) {
  console.error('package_skill: SKILL.md not found; run from the skill folder');
  process.exit(1);
}

// ---------------------------------------------------------------------------
// CRC-32
// ---------------------------------------------------------------------------

const CRC_TABLE = new Uint32Array(256);
for (let i = 0; i < 256; i += 1) {
  let value = i;
  for (let bit = 0; bit < 8; bit += 1) {
    value = (value & 1) ? (0xEDB88320 ^ (value >>> 1)) : (value >>> 1);
  }
  CRC_TABLE[i] = value >>> 0;
}

function crc32(buffer) {
  let crc = 0xFFFFFFFF;
  for (let i = 0; i < buffer.length; i += 1) {
    crc = CRC_TABLE[(crc ^ buffer[i]) & 0xFF] ^ (crc >>> 8);
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

// ---------------------------------------------------------------------------
// DOS date/time
// ---------------------------------------------------------------------------

function dosDateTime(date) {
  const year = Math.max(1980, date.getFullYear());
  const dosTime = (date.getHours() << 11) | (date.getMinutes() << 5) | Math.floor(date.getSeconds() / 2);
  const dosDate = ((year - 1980) << 9) | ((date.getMonth() + 1) << 5) | date.getDate();
  return { dosTime, dosDate };
}

// ---------------------------------------------------------------------------
// File walk
// ---------------------------------------------------------------------------

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    // Skip build output, dependencies, dot-entries, and any previously written
    // archive (for example one passed with --out inside the repository).
    if (
      entry.name === 'dist'
      || entry.name === 'node_modules'
      || entry.name.startsWith('.')
      || (entry.isFile() && /\.(skill|zip)$/i.test(entry.name))
    ) {
      continue;
    }
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walk(full, out);
    } else if (entry.isFile()) {
      out.push(full);
    }
  }
  return out;
}

// ---------------------------------------------------------------------------
// Minimal ZIP writer
// ---------------------------------------------------------------------------

function writeZip(outFile, entries) {
  const localChunks = [];
  const centralChunks = [];
  let offset = 0;

  for (const entry of entries) {
    const name = entry.name.split(path.sep).join('/');
    const nameBuffer = Buffer.from(name, 'utf8');
    const data = entry.data;
    const compressed = zlib.deflateRawSync(data, { level: 9 });
    const checksum = crc32(data);
    const { dosTime, dosDate } = dosDateTime(entry.mtime);

    const local = Buffer.alloc(30);
    local.writeUInt32LE(0x04034B50, 0); // local file header
    local.writeUInt16LE(20, 4); // version needed
    local.writeUInt16LE(0x0800, 6); // UTF-8
    local.writeUInt16LE(8, 8); // deflate
    local.writeUInt16LE(dosTime, 10);
    local.writeUInt16LE(dosDate, 12);
    local.writeUInt32LE(checksum, 14);
    local.writeUInt32LE(compressed.length, 18);
    local.writeUInt32LE(data.length, 22);
    local.writeUInt16LE(nameBuffer.length, 26);
    local.writeUInt16LE(0, 28);
    localChunks.push(local, nameBuffer, compressed);

    const central = Buffer.alloc(46);
    central.writeUInt32LE(0x02014B50, 0); // central directory header
    central.writeUInt16LE(20, 4); // version made by
    central.writeUInt16LE(20, 6); // version needed
    central.writeUInt16LE(0x0800, 8); // UTF-8
    central.writeUInt16LE(8, 10); // deflate
    central.writeUInt16LE(dosTime, 12);
    central.writeUInt16LE(dosDate, 14);
    central.writeUInt32LE(checksum, 16);
    central.writeUInt32LE(compressed.length, 20);
    central.writeUInt32LE(data.length, 24);
    central.writeUInt16LE(nameBuffer.length, 28);
    central.writeUInt16LE(0, 30); // extra
    central.writeUInt16LE(0, 32); // comment
    central.writeUInt16LE(0, 34); // disk
    central.writeUInt16LE(0, 36); // internal attrs
    central.writeUInt32LE(0, 38); // external attrs
    central.writeUInt32LE(offset, 42);
    centralChunks.push(central, nameBuffer);

    offset += local.length + nameBuffer.length + compressed.length;
  }

  const centralOffset = offset;
  let centralSize = 0;
  for (const chunk of centralChunks) centralSize += chunk.length;

  const end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054B50, 0); // end of central directory
  end.writeUInt16LE(0, 4);
  end.writeUInt16LE(0, 6);
  end.writeUInt16LE(entries.length, 8);
  end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(centralSize, 12);
  end.writeUInt32LE(centralOffset, 16);
  end.writeUInt16LE(0, 20);

  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, Buffer.concat([...localChunks, ...centralChunks, end]));
}

// ---------------------------------------------------------------------------
// Build
// ---------------------------------------------------------------------------

const files = walk(ROOT)
  .filter((file) => path.resolve(file) !== path.resolve(outPath))
  .sort((a, b) => a.localeCompare(b));

if (!files.some((file) => path.basename(file) === 'SKILL.md' && path.dirname(file) === ROOT)) {
  console.error('package_skill: SKILL.md must be at the archive root');
  process.exit(1);
}

const entries = files.map((file) => {
  const stat = fs.statSync(file);
  return {
    name: path.relative(ROOT, file),
    data: fs.readFileSync(file),
    mtime: stat.mtime,
  };
});

writeZip(outPath, entries);

const archive = fs.readFileSync(outPath);
if (archive.readUInt32LE(0) !== 0x04034B50) {
  console.error('package_skill: archive does not start with a ZIP local header');
  process.exit(1);
}
const eocd = archive.lastIndexOf(Buffer.from([0x50, 0x4B, 0x05, 0x06]));
if (eocd < 0) {
  console.error('package_skill: archive has no end-of-central-directory record');
  process.exit(1);
}
const entryCount = archive.readUInt16LE(eocd + 10);
if (entryCount !== entries.length) {
  console.error(`package_skill: archive entry count mismatch (${entryCount} vs ${entries.length})`);
  process.exit(1);
}

const size = fs.statSync(outPath).size;
console.log(`packaged  ${outPath}  (${(size / 1024).toFixed(1)} KB, ${entries.length} files)`);
console.log('SKILL.md is at the archive root. Entry names use forward slashes; plugin/dist is excluded.');
