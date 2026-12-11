# Dependencies of learn.netdata.cloud

What Learn depends on, how each dependency is tracked, and the rules that keep updates safe.

## Policy

1. Dependabot tracks every dependency it can read, including ones that are only declared so that
   it can track them.
2. Updates inside the version ranges the dependents accept are applied, not held back.
3. Only exceptions reach the maintainers for a decision: a security fix that no dependent accepts
   yet, a major version, or an update that fails the tests.

## Inventory

| Surface | Declared in | Dependabot |
|---|---|---|
| Site build and tooling (npm) | `package.json`, `yarn.lock` | npm `/`, grouped minor/patch per validation surface; alerts and security updates |
| Standalone link checker | `scripts/link-integrity/package.json`, `package-lock.json` | npm `/scripts/link-integrity` |
| Dependency-impact checker | `scripts/dep-impact/package.json`, `package-lock.json` | npm `/scripts/dep-impact` |
| Ingest (Python) | `.learn_environment/ingest-requirements.in` → hash-locked `.txt` (uv) | pip `/.learn_environment` |
| GitHub Actions | `.github/workflows/*.yml`, full commit plus `# vX.Y.Z` comment | github-actions `/` |
| Node.js runtime | `.devcontainer/Dockerfile` `FROM node:X.Y.Z` | docker `/.devcontainer` |
| npm runtime | none: Netlify uses the npm bundled with `NODE_VERSION` | follows Node.js |
| Ask Nedi CDN libraries (markdown-it, mermaid, @viz-js/viz, turndown, @guyplusplus/turndown-plugin-gfm) | `package.json` devDependencies (mermaid is also a site dependency) | npm `/` |
| Python runtime | `python-version: "3.13"` with `check-latest: true` in the workflows | not tracked: `setup-python` installs the newest 3.13 patch on every run; a new minor is a deliberate upgrade |
| Nedi endpoint bundles (`nedi.netdata.cloud/*.js?v=N`) | `src/components/Nedi/assets.js` | not tracked: first-party, redeployed in place, no package |

## Coherence rules

Where the tracked declaration is not the only place a version is used, a test fails when they
differ. CI runs these tests, with the rest of the site test suites, on every pull request
(`.github/workflows/dependency-coherence.yml`; the redirect graph, which needs a rendered build,
runs in the Netlify post-build gates):

- Node.js: `.devcontainer/Dockerfile`, `NODE_VERSION` in `netlify.toml` and `static.toml`, and the
  workflows' pinned Node versions are equal; no `NPM_VERSION` is set
  (`src/seo/deploymentIntegrations.test.js`). A Dependabot Node.js update must be completed by
  changing the other files to the same version. The Node.js major must be one that the installed
  `@netdata/site-build-gate` accepts in its `engines` field (22 and 26 since 10.2.0); a new major
  waits for a gate release that accepts it.
- Ask Nedi CDN: every jsDelivr URL names the installed version and its `integrity` is the SHA-384
  of the installed file (jsDelivr serves npm package files unchanged). After an update run
  `node scripts/nedi-cdn-assets.mjs --write` (`src/components/Nedi/assets.test.js`).
- Dependabot configuration covers every npm project and the Node.js image; the `resolutions`
  values are exact (`tests/dependency_authority.test.js`).
- Every workflow action is pinned to a full commit with its release comment
  (`ingest/test_dependency_policy.py`).

## Forced versions

`package.json` `resolutions` raise a transitive package to a patched release inside the major its
dependents accept. Each value is the newest release the dependents allow; a value above that range
is an exception for the maintainers, not a routine fix.

## Known exceptions (2026-12-10)

Security alerts whose fix is outside every range the dependents declare, with the newest
dependents still declaring the old range:

- websocket-driver 0.7 and uuid 8: required by sockjs 0.3.24 (its last release), used by
  webpack-dev-server 5, which Docusaurus 3.10.2 requires. Development server only.
- tinypool 1: required by @docusaurus/core 3.10.2. Production build.
- serialize-javascript 6: required by copy-webpack-plugin 11 and css-minimizer-webpack-plugin 5,
  the majors @docusaurus/bundler 3.10.2 accepts. Production build.
- css-what 6: required by css-select 4/5, cheerio-select 2.1.0 and svgo 3. Production build.
- postcss-selector-parser 6.0.10: pinned exactly by @tailwindcss/typography 0.5.20. Production build.
