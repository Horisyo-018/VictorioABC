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

/**
 * Single Consolidated Vercel Serverless Function for all `/api/v1/admin/*` routes.
 * Keeps total Serverless Functions well within Vercel Hobby's 12-function deployment limit.
 */
export default async function handler(req, res) {
  const url = new URL(req.url || '/', 'http://localhost');
  const rawPath = url.pathname
    .replace(/^\/api\/v1\/admin\/?/, '')
    .replace(/^\/api\/admin\/?/, '')
    .replace(/\/+$/, '');
  const segments = rawPath ? rawPath.split('/').filter(Boolean) : [];

  // Ensure req.query contains all URL search params
  req.query = { ...(req.query || {}) };
  for (const [k, v] of url.searchParams.entries()) {
    if (req.query[k] === undefined) req.query[k] = v;
  }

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

  return res.status(404).json({
    error: `Unknown admin API route: /api/v1/admin/${rawPath}`,
  });
}
