#!/usr/bin/env node
/**
 * Build the Apex Studio plugin.
 *
 * The plugin is a single Luau script. This script packages it as a Roblox
 * model file (.rbxmx) that Studio loads from the Plugins folder.
 *
 * Usage:
 *   node scripts/build_plugin.mjs
 *   node scripts/build_plugin.mjs --install
 *   node scripts/build_plugin.mjs --out path/to/Apex.rbxmx
 */

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const SOURCE = path.join(ROOT, 'plugin', 'ApexForge.server.lua');
const DIST = path.join(ROOT, 'plugin', 'dist');
function defaultPluginsDir() {
  if (process.platform === 'win32') {
    return path.join(
      process.env.LOCALAPPDATA || path.join(os.homedir(), 'AppData', 'Local'),
      'Roblox',
      'Plugins',
    );
  }
  if (process.platform === 'darwin') {
    return path.join(os.homedir(), 'Documents', 'Roblox', 'Plugins');
  }
  return null;
}
const PLUGINS_DIR = defaultPluginsDir();

function usage() {
  console.log(`Usage: node scripts/build_plugin.mjs [--out path/to/Apex.rbxmx] [--install]

Builds plugin/ApexForge.server.lua into a Roblox model .rbxmx.
--out writes to a different file; --install also copies it into the default
Roblox Plugins folder (Windows and macOS). Default output: plugin/dist/Apex.rbxmx`);
}

function argError(message) {
  console.error(`build_plugin: ${message}`);
  process.exit(2);
}

function parseArgs(argv) {
  let install = false;
  let out = null;
  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];
    if (arg === '--help' || arg === '-h') {
      usage();
      process.exit(0);
    } else if (arg === '--install') {
      install = true;
    } else if (arg === '--out') {
      const value = argv[index + 1];
      if (!value || value.startsWith('--')) argError('--out needs a value');
      out = value;
      index += 1;
    } else {
      argError(`unknown argument: ${arg}`);
    }
  }
  return { install, out };
}

const options = parseArgs(process.argv.slice(2));
const install = options.install;
const outPath = options.out
  ? path.resolve(options.out)
  : path.join(DIST, 'Apex.rbxmx');

function fail(message) {
  console.error(`build_plugin: ${message}`);
  process.exit(1);
}

if (!fs.existsSync(SOURCE)) {
  fail(`missing plugin source: ${SOURCE}`);
}

const source = fs.readFileSync(SOURCE, 'utf8');

if (!source.includes('--!nocheck')) {
  fail('plugin source must start with --!nocheck so Studio does not block on type warnings');
}

// The plugin must be safe: every editing action should create an undo waypoint.
if (!source.includes('ChangeHistoryService')) {
  fail('plugin source does not reference ChangeHistoryService; refusing to ship an unsafe plugin');
}

// A CDATA section cannot contain "]]>". Split it if it ever appears.
const safe = source.replaceAll(']]>', ']]]]><![CDATA[>');

const xml = `<roblox version="4">
  <Item class="Script" referent="RBX0">
    <Properties>
      <string name="Name">Apex</string>
      <bool name="Disabled">false</bool>
      <ProtectedString name="Source"><![CDATA[${safe}]]></ProtectedString>
    </Properties>
  </Item>
</roblox>
`;

fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, xml, 'utf8');

const bytes = Buffer.byteLength(xml, 'utf8');
console.log(`built  ${outPath}  (${(bytes / 1024).toFixed(1)} KB, ${source.split('\n').length} lines of Luau)`);

if (install) {
  if (!PLUGINS_DIR) {
    fail('--install is supported on Windows and macOS; use --out and copy the plugin into Studio manually');
  }
  fs.mkdirSync(PLUGINS_DIR, { recursive: true });
  const installed = path.join(PLUGINS_DIR, 'Apex.rbxmx');
  fs.copyFileSync(outPath, installed);
  console.log(`installed  ${installed}`);
  console.log('Restart Studio or run "Reload Plugins" from the Plugins tab, then click Apex in the toolbar.');
}
