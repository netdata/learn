#!/usr/bin/env node
// Keeps the Ask Nedi jsDelivr assets on the versions installed from package.json.
// Dependabot tracks those packages in package.json; jsDelivr serves the npm package
// files unchanged, so each Subresource Integrity hash is computed from node_modules.
//
//   node scripts/nedi-cdn-assets.mjs          report drift (exit 1 when out of date)
//   node scripts/nedi-cdn-assets.mjs --write  rewrite src/components/Nedi/assets.js
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const ASSETS_FILE = path.join(root, 'src/components/Nedi/assets.js');

const CDN_ASSET =
  /src: 'https:\/\/cdn\.jsdelivr\.net\/npm\/((?:@[^/@']+\/)?[^/@']+)@([^/']+)\/([^']+)',\n(\s*)integrity: '([^']+)',/g;

function installed(pkg, file) {
  const dir = path.join(root, 'node_modules', pkg);
  const { version } = JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8'));
  const digest = crypto.createHash('sha384').update(fs.readFileSync(path.join(dir, file))).digest('base64');
  return { version, integrity: `sha384-${digest}` };
}

// Every jsDelivr URL must be in the pinned form with an integrity hash; anything else
// would be skipped by the version and hash checks.
function assertAllParsed(source) {
  const urls = source.match(/cdn\.jsdelivr\.net\/npm\//g)?.length ?? 0;
  const parsed = [...source.matchAll(CDN_ASSET)].length;
  if (urls !== parsed) {
    throw new Error(`${urls - parsed} jsDelivr asset(s) are not in the pinned form with an integrity hash`);
  }
}

export function checkNediCdnAssets(source = fs.readFileSync(ASSETS_FILE, 'utf8')) {
  assertAllParsed(source);
  const assets = [...source.matchAll(CDN_ASSET)].map(([, pkg, version, file, , integrity]) => {
    const expected = installed(pkg, file);
    return { pkg, file, version, integrity, expected };
  });
  return {
    assets,
    drift: assets.filter((a) => a.version !== a.expected.version || a.integrity !== a.expected.integrity),
  };
}

export function rewriteNediCdnAssets(source) {
  assertAllParsed(source);
  return source.replace(CDN_ASSET, (_, pkg, _version, file, indent) => {
    const { version, integrity } = installed(pkg, file);
    return `src: 'https://cdn.jsdelivr.net/npm/${pkg}@${version}/${file}',\n${indent}integrity: '${integrity}',`;
  });
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const source = fs.readFileSync(ASSETS_FILE, 'utf8');
  if (process.argv.includes('--write')) {
    fs.writeFileSync(ASSETS_FILE, rewriteNediCdnAssets(source));
  }
  const { assets, drift } = checkNediCdnAssets();
  for (const a of assets) {
    const ok = !drift.includes(a);
    console.log(`${ok ? 'ok   ' : 'DRIFT'} ${a.pkg}@${a.version} (installed ${a.expected.version})`);
  }
  process.exitCode = drift.length ? 1 : 0;
}
