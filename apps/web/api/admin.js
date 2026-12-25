import overviewHandler from './_handlers/overview.js';
import inventoryHandler from './_handlers/inventory.js';
import transfersHandler from './_handlers/transfers.js';
import transferByIdHandler from './_handlers/transfers/[id].js';
import staffHandler from './_handlers/staff.js';
import staffByIdHandler from './_handlers/staff/[id].js';
import branchesHandler from './_handlers/branches.js';
import branchByIdHandler from './_handlers/branches/[id].js';
import branchLedgerHandler from './_handlers/branches/[id]/ledger.js';
import settingsHandler from './_handlers/settings.js';
import partnersHandler from './_handlers/partners.js';
import partnerByIdHandler from './_handlers/partners/[id].js';
import faqsHandler from './_handlers/faqs.js';
import faqByIdHandler from './_handlers/faqs/[id].js';
import auditLogsHandler from './_handlers/audit-logs.js';
import partnerAppsHandler from './_handlers/partner-applications.js';
import publicPartnerAppsHandler from './_handlers/public-partner-applications.js';
import accountProfileHandler from './_handlers/account-profile.js';

function applyCors(req, res) {
  const origin = String(req.headers?.origin || '');
  const allowLocalhost = process.env.VERCEL_ENV !== 'production';
  const extraOrigins = String(process.env.CORS_ALLOWED_ORIGINS || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const allowedOrigins = new Set(
    [
      'https://victorioabc.ph',
      'https://www.victorioabc.ph',
      'https://victorio-abc-ph.vercel.app',
      'https://victorioabc-coral.vercel.app',
      'https://victorioabc-horisyos-corner.vercel.app',
      process.env.VERCEL_URL ? `https://${process.env.VERCEL_URL}` : null,
      ...extraOrigins,
    ].filter(Boolean)
  );
  const isAllowed =
    !origin ||
    allowedOrigins.has(origin) ||
    (allowLocalhost && /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(origin));

  if (isAllowed && origin) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
  }
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, PUT, DELETE, OPTIONS');
  res.setHeader(
    'Access-Control-Allow-Headers',
    'Content-Type, Authorization, X-Branch-Id, X-Branch-Slug, X-Server-Tenant-Id'
  );
  res.setHeader('Cache-Control', 'no-store, private');
}

/**
 * Single Consolidated Vercel Serverless Function for all `/api/*` routes
 * (`/api/health`, `/api/v1/public/*`, `/api/v1/account/*`, `/api/v1/admin/*`).
 * Keeps total Serverless Functions at 1 (well within Vercel Hobby's 12-function limit).
 */
export default async function handler(req, res) {
  applyCors(req, res);
  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  const url = new URL(req.url || '/', 'http://localhost');
  const pathname = url.pathname.replace(/\/+$/, '');

  // Ensure req.query contains all URL search params
  req.query = { ...(req.query || {}) };
  for (const [k, v] of url.searchParams.entries()) {
    if (req.query[k] === undefined) req.query[k] = v;
  }

  // Health endpoint
  if (pathname === '/api/health' || pathname === '/api/v1/health') {
    return res.status(200).json({
      ok: true,
      service: 'victorio-abc-api',
      timestamp: new Date().toISOString(),
    });
  }

  // Public Partner Application endpoint
  if (pathname === '/api/v1/public/partner-applications') {
    return publicPartnerAppsHandler(req, res);
  }

  // Authenticated Staff / Partner Self-Service Account Profile endpoint
  if (pathname === '/api/v1/account/profile') {
    return accountProfileHandler(req, res);
  }

  // Admin API routes (`/api/v1/admin/*`)
  const adminPath = pathname
    .replace(/^\/api\/v1\/admin\/?/, '')
    .replace(/^\/api\/admin\/?/, '');
  const segments = adminPath ? adminPath.split('/').filter(Boolean) : [];
  const [resource, id, sub] = segments;

  if (resource === 'overview' && !id) {
    return overviewHandler(req, res);
  }
  if (resource === 'inventory' && !id) {
    return inventoryHandler(req, res);
  }
  if (resource === 'transfers') {
    if (!id) return transfersHandler(req, res);
    req.query.id = decodeURIComponent(id);
    return transferByIdHandler(req, res);
  }
  if (resource === 'staff') {
    if (!id) return staffHandler(req, res);
    req.query.id = decodeURIComponent(id);
    return staffByIdHandler(req, res);
  }
  if (resource === 'branches') {
    if (!id) return branchesHandler(req, res);
    req.query.id = decodeURIComponent(id);
    if (sub === 'ledger') return branchLedgerHandler(req, res);
    return branchByIdHandler(req, res);
  }
  if (resource === 'settings' && !id) {
    return settingsHandler(req, res);
  }
  if (resource === 'partners') {
    if (!id) return partnersHandler(req, res);
    req.query.id = decodeURIComponent(id);
    return partnerByIdHandler(req, res);
  }
  if (resource === 'faqs') {
    if (!id) return faqsHandler(req, res);
    req.query.id = decodeURIComponent(id);
    return faqByIdHandler(req, res);
  }
  if (resource === 'audit-logs' && !id) {
    return auditLogsHandler(req, res);
  }
  if (resource === 'partner-applications') {
    if (id) req.query.id = decodeURIComponent(id);
    if (sub) req.query.action = decodeURIComponent(sub);
    return partnerAppsHandler(req, res);
  }

  return res.status(404).json({
    error: `Unknown API route: ${pathname}`,
  });
}
