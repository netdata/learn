const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const root = path.resolve(__dirname, '..');
const expectedResolutions = {
  '**/@11ty/gray-matter/js-yaml': '4.3.3',
  '**/@docusaurus/plugin-content-docs/js-yaml': '4.3.3',
  '**/@docusaurus/utils-validation/js-yaml': '4.3.3',
  '**/@docusaurus/utils/js-yaml': '4.3.3',
  '**/cosmiconfig/js-yaml': '4.3.3',
  '**/http-proxy-middleware': '2.0.12',
  '**/joi': '17.13.9',
  '**/nanoid': '3.3.20',
  '**/svgo': '3.3.5',
};

const expectedNpmVersionGroups = {
  'css-toolchain': ['"@tailwindcss/*"', 'tailwindcss', 'autoprefixer', 'postcss', '"postcss-*"'],
  'javascript-build-parser': ['"@babel/*"', 'acorn', 'dotenv', 'parse5', 'typescript', 'webpack'],
  'test-runtime': ['"@testing-library/*"', '"@vitejs/*"', '"@vitest/*"', 'happy-dom', 'jsdom', 'vite', 'vitest'],
  'browser-runtime': [
    '"@types/react"',
    'axios',
    'mermaid',
    'react',
    'react-dom',
    'react-inlinesvg',
    'swagger-ui-dist',
  ],
  'docusaurus-renderer': [
    '"@docusaurus/*"',
    '"@easyops-cn/docusaurus-search-local"',
    '"@mdx-js/*"',
    'posthog-docusaurus',
  ],
};

function getUpdateBlocks(dependabot, ecosystem) {
  const starts = [...dependabot.matchAll(/^[ \t]*-[ \t]*package-ecosystem:[ \t]*([^\s#]+)[ \t]*$/gm)];
  return starts
    .map((match, index) => ({
      ecosystem: match[1],
      contents: dependabot.slice(match.index, starts[index + 1]?.index),
    }))
    .filter((block) => block.ecosystem === ecosystem)
    .map((block) => block.contents);
}

// The first block of an ecosystem is its root block; npm has further blocks for the
// standalone checker projects under scripts/.
function getUpdateBlock(dependabot, ecosystem) {
  const blocks = getUpdateBlocks(dependabot, ecosystem);
  assert.ok(blocks.length >= 1, `expected a ${ecosystem} Dependabot update block`);
  return blocks[0];
}

function getDirectories(dependabot, ecosystem) {
  return getUpdateBlocks(dependabot, ecosystem).map(
    (block) => block.match(/^[ \t]*directory:[ \t]*(\S+)[ \t]*$/m)?.[1],
  );
}

function assertScopedUpdateBlock(dependabot, ecosystem, directory) {
  const block = getUpdateBlock(dependabot, ecosystem);
  const escapedDirectory = directory.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  assert.match(
    block,
    new RegExp(`^[ \\t]*directory:[ \\t]*${escapedDirectory}[ \\t]*$`, 'm'),
    `${ecosystem} must be scoped to ${directory}`,
  );
}

function getVersionGroup(updateBlock, groupName) {
  const matchingGroups = getVersionGroups(updateBlock)
    .filter((group) => group.name === groupName);

  assert.equal(matchingGroups.length, 1, `expected one ${groupName} update group`);
  return matchingGroups[0].contents;
}

function getVersionGroups(updateBlock) {
  const starts = [...updateBlock.matchAll(
    /^ {6}(?:(["'])([A-Za-z](?:[A-Za-z_|-]*[A-Za-z])?)\1|([A-Za-z](?:[A-Za-z_|-]*[A-Za-z])?)):\s*$/gm,
  )];
  return starts
    .map((match, index) => ({
      name: match[2] ?? match[3],
      contents: updateBlock.slice(match.index, starts[index + 1]?.index),
    }));
}

function getGroupList(group, key) {
  const starts = [...group.matchAll(/^ {8}([a-z][a-z-]*):(?:\s+.*)?$/gm)];
  const matchingLists = starts
    .map((match, index) => ({
      key: match[1],
      contents: group.slice(match.index, starts[index + 1]?.index),
    }))
    .filter((list) => list.key === key);

  assert.equal(matchingLists.length, 1, `expected one ${key} list`);
  return [...matchingLists[0].contents.matchAll(/^ {10}- (.+)$/gm)].map((match) => match[1]);
}

function assertNpmVersionGroups(dependabot) {
  const npmBlock = getUpdateBlock(dependabot, 'npm');
  const groups = getVersionGroups(npmBlock);
  assert.deepEqual(
    groups.map((group) => group.name).sort(),
    Object.keys(expectedNpmVersionGroups).sort(),
    'npm update groups must match the approved validation surfaces',
  );
  for (const [groupName, patterns] of Object.entries(expectedNpmVersionGroups)) {
    const group = getVersionGroup(npmBlock, groupName);
    assert.match(group, /^ {8}applies-to: version-updates$/m, `${groupName} must exclude security updates`);
    assert.match(group, /^ {8}update-types:\n {10}- minor\n {10}- patch$/m, `${groupName} must leave majors separate`);
    assert.deepEqual(
      getGroupList(group, 'patterns').sort(),
      [...patterns].sort(),
      `${groupName} patterns must match its approved validation surface`,
    );
  }
}

function assertCompatibleVersionGroup(updateBlock, groupName) {
  const groups = getVersionGroups(updateBlock);
  assert.deepEqual(
    groups.map((group) => group.name),
    [groupName],
    `${groupName} must be the only update group`,
  );
  const group = getVersionGroup(updateBlock, groupName);
  assert.match(group, /^ {8}applies-to: version-updates$/m, `${groupName} must exclude security updates`);
  assert.deepEqual(getGroupList(group, 'patterns'), ['"*"'], `${groupName} must cover its whole ecosystem`);
  assert.match(group, /^ {8}update-types:\n {10}- minor\n {10}- patch$/m, `${groupName} must leave majors separate`);
}

test('uses one root Yarn authority', () => {
  const packageJson = require('../package.json');
  assert.equal(packageJson.packageManager, 'yarn@1.22.22');
  assert.deepEqual(packageJson.resolutions, expectedResolutions);
  assert.equal(fs.existsSync(path.join(root, 'yarn.lock')), true);
  assert.equal(fs.existsSync(path.join(root, 'package-lock.json')), false);

  const dependabot = fs.readFileSync(path.join(root, '.github/dependabot.yml'), 'utf8');
  assertScopedUpdateBlock(dependabot, 'npm', '/');
  assertScopedUpdateBlock(dependabot, 'github-actions', '/');
  assertScopedUpdateBlock(dependabot, 'pip', '"/.learn_environment"');

  assert.throws(
    () => assertScopedUpdateBlock(dependabot.replace('directory: /', 'directory: /packages'), 'npm', '/'),
    /npm must be scoped to \//,
  );
  assert.throws(
    () =>
      assertScopedUpdateBlock(
        dependabot.replace(
          'package-ecosystem: github-actions\n    directory: /',
          'package-ecosystem: github-actions\n    directory: /actions',
        ),
        'github-actions',
        '/',
      ),
    /github-actions must be scoped to \//,
  );
});

test('tracks every npm project and the Node.js runtime image', () => {
  const dependabot = fs.readFileSync(path.join(root, '.github/dependabot.yml'), 'utf8');
  const npmProjects = ['/', '/scripts/link-integrity', '/scripts/dep-impact'];
  assert.deepEqual(getDirectories(dependabot, 'npm'), npmProjects);
  for (const project of npmProjects.slice(1)) {
    assert.equal(fs.existsSync(path.join(root, project, 'package-lock.json')), true, project);
  }
  assert.deepEqual(getDirectories(dependabot, 'docker'), ['/.devcontainer']);
});

test('groups only compatible version updates by validation surface', () => {
  const dependabot = fs.readFileSync(path.join(root, '.github/dependabot.yml'), 'utf8');
  assertNpmVersionGroups(dependabot);

  assert.throws(
    () => assertNpmVersionGroups(dependabot.replace('- patch', '- major')),
    /must leave majors separate/,
  );
  assert.throws(
    () =>
      assertNpmVersionGroups(
        dependabot.replace('          - "@tailwindcss/*"', '          - "@tailwindcss/*"\n          - "*"'),
      ),
    /css-toolchain patterns must match its approved validation surface/,
  );
  assert.throws(
    () =>
      assertNpmVersionGroups(
        dependabot.replace(
          '      css-toolchain:',
          '      "unapproved_group":\n        applies-to: version-updates\n        patterns:\n          - unapproved\n        update-types:\n          - minor\n          - patch\n      css-toolchain:',
        ),
      ),
    /npm update groups must match the approved validation surfaces/,
  );
});

test('groups compatible Actions and Python updates without absorbing security fixes or majors', () => {
  const dependabot = fs.readFileSync(path.join(root, '.github/dependabot.yml'), 'utf8');
  const actionsBlock = getUpdateBlock(dependabot, 'github-actions');
  const pythonBlock = getUpdateBlock(dependabot, 'pip');

  assertCompatibleVersionGroup(actionsBlock, 'compatible-actions');
  assertCompatibleVersionGroup(pythonBlock, 'compatible-python');

  assert.throws(
    () => assertCompatibleVersionGroup(actionsBlock.replace('- patch', '- major'), 'compatible-actions'),
    /must leave majors separate/,
  );
  assert.throws(
    () =>
      assertCompatibleVersionGroup(
        pythonBlock.replace('applies-to: version-updates', 'applies-to: security-updates'),
        'compatible-python',
      ),
    /must exclude security updates/,
  );
  assert.throws(
    () =>
      assertCompatibleVersionGroup(
        actionsBlock.replace(
          '      compatible-actions:',
          '      selective_actions:\n        applies-to: version-updates\n        patterns:\n          - "actions/*"\n        update-types:\n          - minor\n          - patch\n      compatible-actions:',
        ),
        'compatible-actions',
      ),
    /compatible-actions must be the only update group/,
  );
});

// A developer's npm or Yarn registry setting (for example a mirror in ~/.npmrc) is written
// into the lockfiles on install; CI and Netlify must download from the official registry.
test('every lockfile resolves packages from the official npm registry', () => {
  const lockfiles = ['yarn.lock', 'scripts/link-integrity/package-lock.json', 'scripts/dep-impact/package-lock.json'];
  for (const relative of lockfiles) {
    const lock = fs.readFileSync(path.join(root, relative), 'utf8');
    const urls = [...lock.matchAll(/"?resolved"?:?\s+"([^"]+)"/g)].map((match) => match[1]);
    assert.ok(urls.length > 0, `${relative} has resolved URLs`);
    const foreign = urls.filter((url) => !url.startsWith('https://registry.npmjs.org/'));
    assert.deepEqual(foreign, [], `${relative} must resolve from https://registry.npmjs.org/`);
  }
});
