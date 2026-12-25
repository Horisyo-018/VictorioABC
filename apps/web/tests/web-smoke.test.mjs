import test from 'node:test';
import assert from 'node:assert/strict';
import { PUBLIC_SEO_ROUTES, getRouteSeo } from '../src/config/seoRoutes.js';
import {
  OFFICIAL_BRANCHES,
  DEFAULT_BRANCH_SLUG,
  getBranchBySlug,
  formatPhoneDisplay,
  slugifyBranchName,
} from '../src/config/branches.js';
import adminHandler from '../api/admin.js';

function createMockRes() {
  const headers = new Map();
  return {
    statusCode: 200,
    headers,
    body: undefined,
    ended: false,
    setHeader(key, value) {
      headers.set(String(key).toLowerCase(), value);
    },
    getHeader(key) {
      return headers.get(String(key).toLowerCase());
    },
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      this.ended = true;
      return this;
    },
    end() {
      this.ended = true;
      return this;
    },
  };
}

test('seoRoutes: 25 prerendered routes (14 public + 10 branch + /staff-login) with unique meta', () => {
  assert.equal(PUBLIC_SEO_ROUTES.length, 14);
  assert.equal(OFFICIAL_BRANCHES.length, 10);

  const allTargets = [
    ...PUBLIC_SEO_ROUTES.map((r) => ({ path: r.path, branch: null })),
    ...OFFICIAL_BRANCHES.map((b) => ({ path: `/branches/${b.slug}`, branch: b })),
    { path: '/staff-login', branch: null },
  ];

  assert.equal(allTargets.length, 25);

  const titles = new Set();
  const descriptions = new Set();
  const canonicalPaths = new Set();

  for (const target of allTargets) {
    const seo = getRouteSeo(target.path, target.branch ? { branch: target.branch } : {});
    assert.ok(seo.title && seo.title.length > 10, `Missing title for ${target.path}`);
    assert.ok(seo.description && seo.description.length > 20, `Missing description for ${target.path}`);
    titles.add(seo.title);
    descriptions.add(seo.description);
    canonicalPaths.add(seo.canonicalPath);
  }

  // /app-download is an alias with canonicalPath: '/mobile-app'
  assert.equal(canonicalPaths.size, 24, '24 unique canonical paths across 25 prerendered routes');
  assert.equal(titles.size, 24, 'All 24 canonical routes must have unique titles');
  assert.equal(descriptions.size, 24, 'All 24 canonical routes must have unique descriptions');
});

test('seoRoutes: private/staff routes are marked noindex', () => {
  const privatePaths = ['/staff-login', '/login', '/portal', '/unauthorized', '/dashboard', '/dashboard/admin'];
  for (const p of privatePaths) {
    const seo = getRouteSeo(p);
    assert.equal(seo.noindex, true, `${p} should be noindex`);
  }

  const homeSeo = getRouteSeo('/');
  assert.equal(homeSeo.noindex, false);
});

test('branches: 10 official branches, legacy aliases, and formatting helpers', () => {
  assert.equal(OFFICIAL_BRANCHES.length, 10);
  const def = getBranchBySlug(DEFAULT_BRANCH_SLUG);
  assert.equal(def?.slug, 'sta-maria');

  assert.equal(getBranchBySlug('santa-maria')?.slug, 'sta-maria');
  assert.equal(getBranchBySlug('meycauayan-poblacion')?.slug, 'poblacion');
  assert.equal(getBranchBySlug('cefels-caloocan')?.slug, 'cefels');

  assert.equal(formatPhoneDisplay('09454378284'), '0945 437 8284');
  assert.equal(slugifyBranchName('San José del Monte'), 'san-jose-del-monte');
});

test('api/admin: CORS allows trusted origin, blocks unknown origin, and /api/health returns ok', async () => {
  // Allowed origin preflight
  const allowedReq = {
    method: 'OPTIONS',
    url: '/api/v1/admin/overview',
    headers: { origin: 'https://victorioabc.ph' },
  };
  const allowedRes = createMockRes();
  await adminHandler(allowedReq, allowedRes);
  assert.equal(allowedRes.statusCode, 204);
  assert.equal(allowedRes.getHeader('access-control-allow-origin'), 'https://victorioabc.ph');
  assert.equal(allowedRes.getHeader('cache-control'), 'no-store, private');

  // Disallowed origin preflight
  const blockedReq = {
    method: 'OPTIONS',
    url: '/api/v1/admin/overview',
    headers: { origin: 'https://evil.example.com' },
  };
  const blockedRes = createMockRes();
  await adminHandler(blockedReq, blockedRes);
  assert.equal(blockedRes.statusCode, 204);
  assert.equal(blockedRes.getHeader('access-control-allow-origin'), undefined);

  // Health check
  const healthReq = {
    method: 'GET',
    url: '/api/health',
    headers: {},
  };
  const healthRes = createMockRes();
  await adminHandler(healthReq, healthRes);
  assert.equal(healthRes.statusCode, 200);
  assert.equal(healthRes.body?.ok, true);
  assert.equal(healthRes.body?.service, 'victorio-abc-api');
});
