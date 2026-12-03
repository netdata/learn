import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import {createRequire} from 'node:module';
import {afterEach, describe, expect, it} from 'vitest';

const require = createRequire(import.meta.url);
const {
  assertNoPublishedRedirects,
  firstMatch,
  parseRedirects,
  routeSet,
  ruleMatches,
  verifyRedirectGraph,
} = require('../../scripts/verify-redirect-graph');
const root = path.resolve(import.meta.dirname, '../..');
const temporaryDirectories = [];
const publishedRoutes = routeSet(path.join(root, 'build'));

const historicalNetworkFlowSuffixes = [
  '', '/anti-patterns', '/configuration', '/enrichment', '/enrichment-intel-downloader',
  '/enrichment-methods', '/enrichment-methods/aws-ip-ranges',
  '/enrichment-methods/azure-ip-ranges', '/enrichment-methods/bio-rd-ripe-ris',
  '/enrichment-methods/bmp-bgp-monitoring-protocol',
  '/enrichment-methods/caida-routeviews-prefix-to-as', '/enrichment-methods/classifiers',
  '/enrichment-methods/custom-mmdb-database', '/enrichment-methods/db-ip-ip-intelligence',
  '/enrichment-methods/decapsulation', '/enrichment-methods/gcp-ip-ranges',
  '/enrichment-methods/generic-json-over-http-ipam',
  '/enrichment-methods/ip2location-lite-ip-country',
  '/enrichment-methods/ipdeny-country-zones', '/enrichment-methods/ipip-country-database',
  '/enrichment-methods/iptoasn', '/enrichment-methods/maxmind-geoip-geolite2',
  '/enrichment-methods/netbox', '/enrichment-methods/static-metadata', '/field-reference',
  '/flow-protocols', '/flow-protocols/ipfix', '/flow-protocols/netflow',
  '/flow-protocols/sflow', '/installation', '/investigation-playbooks', '/quick-start',
  '/retention-and-tiers', '/sizing-and-capacity-planning', '/troubleshooting',
  '/validation-and-data-quality', '/visualization', '/visualization/filters-and-facets',
  '/visualization/maps-and-globe', '/visualization/plugin-health-charts',
  '/visualization/sankey-and-table', '/visualization/time-series',
];

function options(netlifyPath = path.join(root, 'netlify.toml')) {
  return {
    netlifyPath,
    staticPath: path.join(root, 'static.toml'),
    publishDir: path.join(root, 'build'),
    policyPath: path.join(root, 'config/redirect-policy.json'),
    publishedRoutes,
  };
}

async function mutatedNetlify(transform) {
  const directory = await fs.mkdtemp(path.join(os.tmpdir(), 'learn-redirect-graph-'));
  temporaryDirectories.push(directory);
  const filename = path.join(directory, 'netlify.toml');
  await fs.writeFile(filename, transform(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8')));
  return filename;
}

const historicalSnmpTrapSuffixes = [
  '',
  '/alerts',
  '/anti-patterns',
  '/configuration',
  '/enrichment',
  '/field-reference',
  '/forwarding-to-siem',
  '/installation',
  '/investigation-playbooks',
  '/journal-and-querying',
  '/metrics',
  '/quick-start',
  '/sizing-and-capacity-planning',
  '/snmp-trap-profile-format',
  '/trap-profiles',
  '/troubleshooting',
  '/usage-and-output',
  '/validation-and-data-quality',
];

function appendRule(text, from, to) {
  return text.replace(
    '# section: dynamic << END',
    `[[redirects]]\n  from="${from}"\n  to="${to}"\n\n# section: dynamic << END`,
  );
}

afterEach(async () => {
  await Promise.all(temporaryDirectories.splice(0).map((directory) => fs.rm(directory, {recursive: true, force: true})));
});

describe('Netlify redirect graph gate', () => {
  it('verifies the complete current graph', () => {
    expect(verifyRedirectGraph(options())).toMatchObject({historicalRoutes: 60});
  });

  it('enumerates all 42 routes moved by the Network Flows relocation', async () => {
    const policy = JSON.parse(await fs.readFile(path.join(root, 'config/redirect-policy.json'), 'utf8'));
    expect(policy.network_flows.historical_suffixes).toEqual(historicalNetworkFlowSuffixes);
  });

  it('enumerates all 18 routes moved by the SNMP Traps relocation', async () => {
    const policy = JSON.parse(await fs.readFile(path.join(root, 'config/redirect-policy.json'), 'utf8'));
    expect(policy.snmp_traps.historical_suffixes).toEqual(historicalSnmpTrapSuffixes);
  });

  it('pins every archived request previously handled by the retired wildcard classes', async () => {
    const policy = JSON.parse(await fs.readFile(path.join(root, 'config/redirect-policy.json'), 'utf8'));
    expect(policy.archived_wildcard_requests).toHaveLength(6);
    expect(policy.required_exact_redirects).toHaveLength(27);
    expect(policy.same_class_exact_redirects).toHaveLength(7);
    const requiredSources = new Set(policy.required_exact_redirects.map(([source]) => source));
    expect(policy.archived_wildcard_requests.filter(([source]) => requiredSources.has(source))).toEqual([]);
  });

  it('uses an exact root and a bounded terminal wildcard', async () => {
    const rules = parseRedirects(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
    expect(firstMatch(rules, '/docs/network-flows')).toMatchObject({
      target: '/docs/network-performance-monitoring/network-flows',
    });
    expect(firstMatch(rules, '/docs/network-flows/visualization/maps-and-globe')).toMatchObject({
      target: '/docs/network-performance-monitoring/network-flows/visualization/maps-and-globe',
    });
    expect(firstMatch(rules, '/docs/network-flows-archive/example')).toBeNull();
    expect(ruleMatches({from: '/docs/network-flows/*'}, '/docs/network-flows-archive/example')).toBe(false);
  });

  it('sends both escaped spellings of the auth integrations pages to the same decoded page', async () => {
    const rules = parseRedirects(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
    const decoded = '/docs/netdata-cloud/authentication-&-authorization/cloud-authentication-&-authorization-integrations';
    const escaped = [
      '/docs/netdata-cloud/authentication-&amp;-authorization/cloud-authentication-&amp;-authorization-integrations',
      '/docs/netdata-cloud/authentication-&-authorization/cloud-authentication-&amp;-authorization-integrations',
    ];
    for (const target of [decoded, ...['/okta-sso', '/scim', '/oidc'].map((child) => decoded + child)]) {
      expect(publishedRoutes.has(target), `${target} must render`).toBe(true);
      expect(firstMatch(rules, target), `${target} must not redirect again`).toBeNull();
    }
    for (const source of escaped) {
      expect(firstMatch(rules, source)).toMatchObject({target: decoded});
      for (const child of ['/okta-sso', '/scim', '/oidc']) {
        expect(firstMatch(rules, source + child)).toMatchObject({target: decoded + child});
      }
    }
  });

  it('redirects every SNMP Traps page to its relocated route through an exact root and a bounded wildcard', async () => {
    const rules = parseRedirects(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
    expect(firstMatch(rules, '/docs/snmp-traps')).toMatchObject({
      target: '/docs/network-performance-monitoring/snmp-traps',
    });
    expect(firstMatch(rules, '/docs/snmp-traps/quick-start')).toMatchObject({
      target: '/docs/network-performance-monitoring/snmp-traps/quick-start',
    });
    expect(firstMatch(rules, '/docs/snmp-traps-archive/example')).toBeNull();
  });

  it('permanently redirects the obsolete Ask Netdata route in one hop', async () => {
    const rules = parseRedirects(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
    expect(firstMatch(rules, '/docs/ask-netdata')).toMatchObject({target: '/docs/ask-nedi'});
    expect(publishedRoutes.has('/docs/ask-netdata')).toBe(false);
    expect(publishedRoutes.has('/docs/ask-nedi')).toBe(true);
    const robots = await fs.readFile(path.join(root, 'static/robots.txt'), 'utf8');
    expect(robots).not.toMatch(/^Disallow:\s*\/docs\/ask-netdata\/?$/m);
  });

  it('permanently redirects the root product entry point to Ask Nedi without a shadowing artifact', async () => {
    const rules = parseRedirects(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
    expect(firstMatch(rules, '/')).toMatchObject({target: '/docs/ask-nedi'});
    expect(publishedRoutes.has('/')).toBe(false);
    expect(publishedRoutes.has('/docs/ask-nedi')).toBe(true);
    const sitemap = await fs.readFile(path.join(root, 'build/sitemap.xml'), 'utf8');
    expect(sitemap).not.toContain('<loc>https://learn.netdata.cloud/</loc>');
    expect(sitemap).not.toContain('<loc>https://learn.netdata.cloud/docs/ask-nedi</loc>');
    const robots = await fs.readFile(path.join(root, 'static/robots.txt'), 'utf8');
    expect(robots).toMatch(/^Disallow:\s*\/docs\/ask-nedi\/?$/m);
  });

  it('does not invent a rendered root route when the build has no root artifact', async () => {
    const directory = await fs.mkdtemp(path.join(os.tmpdir(), 'learn-route-set-'));
    temporaryDirectories.push(directory);
    await fs.mkdir(path.join(directory, 'docs'), {recursive: true});
    await fs.writeFile(path.join(directory, 'docs', 'index.html'), '<h1>Docs</h1>');
    expect(routeSet(directory)).toEqual(new Set(['/docs', '/docs/index.html']));
  });

  it.each([
    ['duplicate', '/docs/rest-api/netdata-badges', '/api', /Duplicate redirect identity/],
    ['conflict', '/docs/rest-api/netdata-badges', '/docs/getting-started', /Conflicting redirect identity/],
    ['malformed source', 'missing-leading-slash', '/docs/getting-started', /Malformed redirect source/],
    ['dead target', '/test/dead-target', '/docs/does-not-exist', /does not render/],
    ['chain', '/test/chain', '/docs/rest-api/netdata-badges', /chain or cycle/],
    // A rendered route that no rule targets; a targeted one trips the chain check first.
    ['rendered source', '/docs/dashboards-and-charts/chart-annotations', '/docs/getting-started', /shadows rendered route/],
    ['retired wildcard', '/docs/agent/pt/*', '/docs/getting-started', /Retired wildcard returned/],
    ['bad percent escape', '/test/bad-%escape', '/docs/getting-started', /Malformed redirect source/],
    ['encoded separator', '/test/encoded%2Fseparator', '/docs/getting-started', /Malformed redirect source/],
    ['source query', '/test/query?value=1', '/docs/getting-started', /Malformed redirect source/],
    ['source fragment', '/test/fragment#part', '/docs/getting-started', /Malformed redirect source/],
    ['target query', '/test/target-query', '/docs/getting-started?value=1', /Malformed redirect target/],
    ['target fragment', '/test/target-fragment', '/docs/getting-started#part', /Malformed redirect target/],
    ['active wildcard source', '/docs/netdata-ai/insights/*', '/docs/getting-started', /Wildcard redirect source shadows rendered route/],
    ['wildcard to exact chain', '/test/wild/*', '/docs/rest-api/netdata-badges', /chain or cycle/],
    ['wildcard self-cycle', '/test/self/*', '/test/self/:splat', /chain or cycle/],
  ])('fails closed on a %s mutation', async (_name, from, to, message) => {
    const filename = await mutatedNetlify((text) => appendRule(text, from, to));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(message);
  });

  it('rejects a section inventory whose routes differ only by a trailing slash', async () => {
    const directory = await fs.mkdtemp(path.join(os.tmpdir(), 'learn-redirect-policy-'));
    temporaryDirectories.push(directory);
    const policy = JSON.parse(await fs.readFile(path.join(root, 'config/redirect-policy.json'), 'utf8'));
    policy.snmp_traps.historical_suffixes = policy.snmp_traps.historical_suffixes
      .map((suffix) => (suffix === '/alerts' ? '/quick-start/' : suffix));
    const policyPath = path.join(directory, 'redirect-policy.json');
    await fs.writeFile(policyPath, JSON.stringify(policy));
    expect(() => verifyRedirectGraph({...options(), policyPath})).toThrow(/exactly 18 unique routes/);
  });

  it('accepts an exact override for a renamed pinned page and rejects one that replaces a live page', async () => {
    const override = (target) => (text) => text.replace(
      '[[redirects]]\n  from="/docs/snmp-traps/*"',
      `[[redirects]]\n  from="/docs/snmp-traps/quick-start"\n  to="${target}"\n\n[[redirects]]\n  from="/docs/snmp-traps/*"`,
    );
    const write = async (name, text) => {
      const directory = await fs.mkdtemp(path.join(os.tmpdir(), 'learn-redirect-override-'));
      temporaryDirectories.push(directory);
      const filename = path.join(directory, name);
      await fs.writeFile(filename, text);
      return filename;
    };
    const variant = async (target) => {
      const netlifyText = override(target)(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
      const staticText = override(target)(await fs.readFile(path.join(root, 'static.toml'), 'utf8'));
      expect(netlifyText).not.toBe(await fs.readFile(path.join(root, 'netlify.toml'), 'utf8'));
      return {...options(await write('netlify.toml', netlifyText)), staticPath: await write('static.toml', staticText)};
    };
    // A later ingest renamed Quick Start to Getting Started: the relocated page no longer renders.
    const relocated = '/docs/network-performance-monitoring/snmp-traps/quick-start';
    const renamed = new Set([...publishedRoutes].filter((route) => route !== relocated));
    renamed.add('/docs/network-performance-monitoring/snmp-traps/getting-started');
    const rename = await variant('/docs/network-performance-monitoring/snmp-traps/getting-started');
    expect(() => verifyRedirectGraph({...rename, publishedRoutes: renamed})).not.toThrow();
    // While Quick Start still renders, an override to another page is rejected.
    const live = await variant('/docs/network-performance-monitoring/snmp-traps/installation');
    expect(() => verifyRedirectGraph(live)).toThrow(/override replaces a live page/);
  }, 15000);

  it('rejects an earlier wildcard that shadows a later exact rule', async () => {
    const filename = await mutatedNetlify((text) => text.replace(
      '# section: dynamic << START',
      '# section: dynamic << START\n\n[[redirects]]\n  from="/docs/agent/*"\n  to="/docs/getting-started"',
    ));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/shadowed by wildcard/);
  });

  it('rejects wildcard-to-wildcard and exact-to-wildcard chains', async () => {
    const wildcardFilename = await mutatedNetlify((text) =>
      appendRule(appendRule(text, '/test/a/*', '/test/b/:splat'), '/test/b/*', '/docs/getting-started'),
    );
    expect(() => verifyRedirectGraph(options(wildcardFilename))).toThrow(/Wildcard redirect chain or cycle/);

    const exactFilename = await mutatedNetlify((text) =>
      appendRule(appendRule(text, '/test/destination/*', '/docs/getting-started'), '/test/exact', '/test/destination/value'),
    );
    expect(() => verifyRedirectGraph(options(exactFilename))).toThrow(/Redirect chain or cycle/);
  }, 15000);

  it('rejects an absolute redirect target on Learn itself', async () => {
    const filename = await mutatedNetlify((text) =>
      appendRule(text, '/test/absolute', 'https://LEARN.netdata.cloud/docs/no-such-page'));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/Same-site redirect target must be a path/);
    const rooted = await mutatedNetlify((text) =>
      appendRule(text, '/test/absolute', 'https://learn.netdata.cloud./docs/no-such-page'));
    expect(() => verifyRedirectGraph(options(rooted))).toThrow(/Same-site redirect target must be a path/);
    const relative = await mutatedNetlify((text) =>
      appendRule(text, '/test/absolute', '//learn.netdata.cloud/docs/no-such-page'));
    expect(() => verifyRedirectGraph(options(relative))).toThrow(/Protocol-relative redirect target/);
    const backslash = await mutatedNetlify((text) => appendRule(text, '/test/absolute', '/\\evil.example/path'));
    expect(() => verifyRedirectGraph(options(backslash))).toThrow(/Protocol-relative redirect target/);
  });

  it('rejects a raw non-ASCII source, so it has one spelling', async () => {
    const filename = await mutatedNetlify((text) => appendRule(text, '/test/caf\u00e9', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/must percent-encode non-ASCII/);
    const escaped = await mutatedNetlify((text) => appendRule(text, '/test/caf%C3%A9', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(escaped))).not.toThrow();
  });

  it('requires uppercase hex in a source escape', async () => {
    const filename = await mutatedNetlify((text) => appendRule(text, '/test/caf%c3%a9', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/must use uppercase hex/);
  });

  it('reports an incomplete UTF-8 escape in a source with its line', async () => {
    const filename = await mutatedNetlify((text) => appendRule(text, '/test/caf%C3', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/Malformed redirect source at line \d+/);
  });

  it('rejects an encoded pattern character in a redirect source', async () => {
    const filename = await mutatedNetlify((text) => appendRule(text, '/test/%3Alegacy', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(filename))).toThrow(/escapes a character that may appear raw/);
    const spelled = await mutatedNetlify((text) => appendRule(text, '/docs/snmp-traps/%71uick-start', '/docs/getting-started'));
    expect(() => verifyRedirectGraph(options(spelled))).toThrow(/escapes a character that may appear raw/);
  });

  it('fails closed on unmodelled Netlify redirect fields', () => {
    expect(() => parseRedirects(
      '[[redirects]]\n  from="/old"\n  to="/new"\n  status=302\n',
    )).toThrow(/Unsupported or duplicate redirect field/);
  });

  it('requires the higher-precedence published _redirects file to be absent', async () => {
    const directory = await fs.mkdtemp(path.join(os.tmpdir(), 'learn-published-redirects-'));
    temporaryDirectories.push(directory);
    await fs.writeFile(path.join(directory, '_redirects'), '/old /new 301\n');
    expect(() => assertNoPublishedRedirects(directory)).toThrow(/would precede netlify\.toml/);
  });
});
