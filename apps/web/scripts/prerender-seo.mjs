import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BRANCHES } from '../src/config/branches.js';
import { PUBLIC_SEO_ROUTES, getRouteSeo, SITE_URL } from '../src/config/seoRoutes.js';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const DIST_DIR = path.resolve(__dirname, '../dist');

function escapeHtml(value = '') {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function escapeXml(value = '') {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&apos;');
}

function replaceTag(html, regex, replacement) {
  if (regex.test(html)) {
    return html.replace(regex, replacement);
  }
  return html.replace('</head>', `  ${replacement}\n  </head>`);
}

function buildSemanticBody(routePath, seo, branch = null) {
  if (seo.noindex) {
    return `<main data-prerendered="true"><h1>${escapeHtml(seo.title)}</h1><p>${escapeHtml(seo.description)}</p></main>`;
  }

  if (branch) {
    const phone = branch.displayPhone || branch.phone || branch.contactNumber || '';
    return [
      '<main data-prerendered="true">',
      `<header><h1>${escapeHtml(branch.name)}</h1><p>${escapeHtml(seo.description)}</p></header>`,
      '<section>',
      `<p>Address: ${escapeHtml(branch.address)}</p>`,
      `<p>Phone: ${escapeHtml(phone)}</p>`,
      `<p>Hours: ${escapeHtml(branch.hours)}</p>`,
      `<p><a href="${escapeHtml(branch.mapsUrl)}">Google Maps Directions</a></p>`,
      '</section>',
      '<section><h2>Clinical Bite Care Services</h2>',
      '<ul>',
      '<li>WHO-Aligned Anti-Rabies PEP &amp; PrEP Vaccination</li>',
      '<li>Category III Weight-Based ERIG / HRIG Infiltration</li>',
      '<li>Tetanus Toxoid (TT) &amp; ATS Wound Care</li>',
      '<li>PhilHealth Animal Bite Treatment Package (ABTP)</li>',
      '</ul>',
      '</section>',
      '<nav aria-label="Primary"><a href="/">Home</a> | <a href="/branches">All Branches</a> | <a href="/services">Services</a> | <a href="/triage-guide">Triage Guide</a></nav>',
      '</main>',
    ].join('');
  }

  const branchLinks =
    routePath === '/' || routePath === '/branches'
      ? `<ul>${BRANCHES.map(
          (b) =>
            `<li><a href="/branches/${escapeHtml(b.slug)}">${escapeHtml(b.name)}</a> — ${escapeHtml(b.address)} (${escapeHtml(b.displayPhone || b.phone)})</li>`
        ).join('')}</ul>`
      : '';

  return [
    '<main data-prerendered="true">',
    `<header><h1>${escapeHtml(seo.title)}</h1><p>${escapeHtml(seo.description)}</p></header>`,
    branchLinks,
    '<nav aria-label="Primary">',
    '<a href="/">Home</a> | <a href="/services">Services</a> | <a href="/branches">Our Branches</a> | ',
    '<a href="/triage-guide">Triage Guide</a> | <a href="/roadmap">PEP Roadmap</a> | <a href="/protocols">Protocols</a> | ',
    '<a href="/mobile-app">Mobile App Guide</a> | <a href="/about">About Us</a> | <a href="/privacy-policy">Privacy Policy</a>',
    '</nav>',
    '</main>',
  ].join('');
}

function injectRouteSeo(templateHtml, routePath, seo, branch = null) {
  const canonicalUrl =
    seo.canonicalPath === '/' ? `${SITE_URL}/` : `${SITE_URL}${seo.canonicalPath}`;
  const robotsValue = seo.noindex ? 'noindex, nofollow' : 'index, follow';

  let html = templateHtml;

  html = replaceTag(html, /<title>[\s\S]*?<\/title>/i, `<title>${escapeHtml(seo.title)}</title>`);
  html = replaceTag(
    html,
    /<meta\s+name=["']description["'][\s\S]*?\/?>/i,
    `<meta name="description" content="${escapeHtml(seo.description)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+name=["']robots["'][\s\S]*?\/?>/i,
    `<meta name="robots" content="${robotsValue}" />`
  );
  html = replaceTag(
    html,
    /<link\s+rel=["']canonical["'][\s\S]*?\/?>/i,
    `<link rel="canonical" href="${escapeHtml(canonicalUrl)}" />`
  );

  html = replaceTag(
    html,
    /<meta\s+property=["']og:type["'][\s\S]*?\/?>/i,
    `<meta property="og:type" content="${escapeHtml(seo.ogType || 'website')}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:url["'][\s\S]*?\/?>/i,
    `<meta property="og:url" content="${escapeHtml(canonicalUrl)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:title["'][\s\S]*?\/?>/i,
    `<meta property="og:title" content="${escapeHtml(seo.title)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:description["'][\s\S]*?\/?>/i,
    `<meta property="og:description" content="${escapeHtml(seo.description)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:image["'][\s\S]*?\/?>/i,
    `<meta property="og:image" content="${escapeHtml(seo.ogImage)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:image:width["'][\s\S]*?\/?>/i,
    `<meta property="og:image:width" content="1200" />`
  );
  html = replaceTag(
    html,
    /<meta\s+property=["']og:image:height["'][\s\S]*?\/?>/i,
    `<meta property="og:image:height" content="630" />`
  );

  html = replaceTag(
    html,
    /<meta\s+name=["']twitter:card["'][\s\S]*?\/?>/i,
    `<meta name="twitter:card" content="summary_large_image" />`
  );
  html = replaceTag(
    html,
    /<meta\s+name=["']twitter:title["'][\s\S]*?\/?>/i,
    `<meta name="twitter:title" content="${escapeHtml(seo.title)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+name=["']twitter:description["'][\s\S]*?\/?>/i,
    `<meta name="twitter:description" content="${escapeHtml(seo.description)}" />`
  );
  html = replaceTag(
    html,
    /<meta\s+name=["']twitter:image["'][\s\S]*?\/?>/i,
    `<meta name="twitter:image" content="${escapeHtml(seo.ogImage)}" />`
  );

  // Strip any existing vabc-jsonld before inserting route-specific JSON-LD
  html = html.replace(/<script\s+id=["']vabc-jsonld["'][\s\S]*?<\/script>\s*/gi, '');
  if (seo.jsonLd) {
    const safeJson = JSON.stringify(seo.jsonLd).replace(/</g, '\\u003c');
    html = html.replace(
      '</head>',
      `  <script id="vabc-jsonld" type="application/ld+json">${safeJson}</script>\n  </head>`
    );
  }

  const semanticHtml = buildSemanticBody(routePath, seo, branch);
  html = html.replace(/<div id="root">[\s\S]*?<\/div>/i, `<div id="root">${semanticHtml}</div>`);

  return html;
}

function buildSitemapXml(entries) {
  const lastmod = new Date().toISOString().split('T')[0];
  const urls = entries
    .map(
      ({ loc, changefreq, priority }) =>
        `  <url>\n    <loc>${escapeXml(loc)}</loc>\n    <lastmod>${lastmod}</lastmod>\n    <changefreq>${changefreq}</changefreq>\n    <priority>${priority}</priority>\n  </url>`
    )
    .join('\n');

  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${urls}\n</urlset>\n`;
}

async function run() {
  const indexHtmlPath = path.join(DIST_DIR, 'index.html');
  const templateHtml = await fs.readFile(indexHtmlPath, 'utf8');

  const targets = [
    ...PUBLIC_SEO_ROUTES.map((route) => ({
      routePath: route.path,
      branch: null,
      changefreq: route.changefreq || 'monthly',
      priority: route.priority || '0.7',
    })),
    ...BRANCHES.map((branch) => ({
      routePath: `/branches/${branch.slug}`,
      branch,
      changefreq: 'weekly',
      priority: '0.85',
    })),
    {
      routePath: '/staff-login',
      branch: null,
      changefreq: 'yearly',
      priority: '0.1',
    },
  ];

  const sitemapEntries = [];

  for (const target of targets) {
    const seo = getRouteSeo(
      target.routePath,
      target.branch ? { branch: target.branch } : {}
    );
    const renderedHtml = injectRouteSeo(
      templateHtml,
      target.routePath,
      seo,
      target.branch
    );

    const outPath =
      target.routePath === '/'
        ? indexHtmlPath
        : path.join(DIST_DIR, target.routePath.replace(/^\/+/, ''), 'index.html');

    await fs.mkdir(path.dirname(outPath), { recursive: true });
    await fs.writeFile(outPath, renderedHtml, 'utf8');

    if (!seo.noindex) {
      const loc =
        seo.canonicalPath === '/'
          ? `${SITE_URL}/`
          : `${SITE_URL}${seo.canonicalPath}`;
      sitemapEntries.push({
        loc,
        changefreq: target.changefreq,
        priority: target.priority,
      });
    }
  }

  const sitemapXml = buildSitemapXml(sitemapEntries);
  await fs.writeFile(path.join(DIST_DIR, 'sitemap.xml'), sitemapXml, 'utf8');

  console.log(
    `[prerender-seo] Generated ${targets.length} HTML routes and sitemap.xml (${sitemapEntries.length} indexable URLs).`
  );
}

run().catch((err) => {
  console.error('[prerender-seo] Failed:', err);
  process.exit(1);
});
