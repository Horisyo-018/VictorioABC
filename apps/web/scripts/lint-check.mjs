import { execFileSync } from 'node:child_process';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const WEB_ROOT = path.resolve(__dirname, '..');

async function walkFiles(dir, predicate) {
  const entries = await fs.readdir(dir, { withFileTypes: true });
  const results = [];
  for (const entry of entries) {
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...(await walkFiles(fullPath, predicate)));
    } else if (predicate(fullPath, entry.name)) {
      results.push(fullPath);
    }
  }
  return results;
}

async function run() {
  const errors = [];

  // 1. Syntax-check all api/**/*.js and scripts/*.mjs with `node --check`
  const apiFiles = await walkFiles(path.join(WEB_ROOT, 'api'), (p) => p.endsWith('.js'));
  const scriptFiles = await walkFiles(path.join(WEB_ROOT, 'scripts'), (p) => p.endsWith('.mjs'));
  for (const file of [...apiFiles, ...scriptFiles]) {
    try {
      execFileSync(process.execPath, ['--check', file], { stdio: 'pipe' });
    } catch (err) {
      errors.push(`Syntax check failed for ${path.relative(WEB_ROOT, file)}: ${err.stderr?.toString() || err.message}`);
    }
  }

  // 2. Verify zero axios / hardcoded sb_secret_ / service_role in src/
  const srcFiles = await walkFiles(path.join(WEB_ROOT, 'src'), (_, name) =>
    /\.(js|jsx|ts|tsx|mjs)$/.test(name)
  );
  const forbiddenPatterns = [
    { name: 'axios', regex: /\baxios\b/ },
    { name: 'hardcoded sb_secret_ key', regex: /sb_secret_[A-Za-z0-9_-]{8,}/ },
    { name: 'service_role key reference', regex: /SUPABASE_SERVICE_ROLE|service_role_key/i },
  ];

  for (const file of srcFiles) {
    const content = await fs.readFile(file, 'utf8');
    for (const pattern of forbiddenPatterns) {
      if (pattern.regex.test(content)) {
        errors.push(`Forbidden pattern "${pattern.name}" found in ${path.relative(WEB_ROOT, file)}`);
      }
    }
  }

  // 3. Verify hero-pets.svg is absent
  const publicFiles = await walkFiles(path.join(WEB_ROOT, 'public'), () => true);
  for (const file of publicFiles) {
    if (path.basename(file) === 'hero-pets.svg') {
      errors.push(`Deprecated asset hero-pets.svg still present at ${path.relative(WEB_ROOT, file)}`);
    }
  }

  // 4. Verify robots.txt, sitemap.xml, .well-known/assetlinks.json, .well-known/apple-app-site-association exist & parse cleanly
  const robotsPath = path.join(WEB_ROOT, 'public', 'robots.txt');
  const sitemapPath = path.join(WEB_ROOT, 'public', 'sitemap.xml');
  const assetLinksPath = path.join(WEB_ROOT, 'public', '.well-known', 'assetlinks.json');
  const aasaPath = path.join(WEB_ROOT, 'public', '.well-known', 'apple-app-site-association');

  for (const requiredFile of [robotsPath, sitemapPath, assetLinksPath, aasaPath]) {
    try {
      const stat = await fs.stat(requiredFile);
      if (!stat.isFile() || stat.size === 0) {
        errors.push(`Required public file is empty or not a file: ${path.relative(WEB_ROOT, requiredFile)}`);
      }
    } catch {
      errors.push(`Missing required public file: ${path.relative(WEB_ROOT, requiredFile)}`);
    }
  }

  try {
    const robots = await fs.readFile(robotsPath, 'utf8');
    if (!/User-agent:/i.test(robots)) {
      errors.push('public/robots.txt is missing User-agent directive');
    }
  } catch {
    // Already reported above
  }

  try {
    const sitemap = await fs.readFile(sitemapPath, 'utf8');
    if (!/<urlset[\s>]/i.test(sitemap) || !/<\/urlset>/i.test(sitemap)) {
      errors.push('public/sitemap.xml is not a valid XML urlset');
    }
  } catch {
    // Already reported above
  }

  for (const jsonPath of [assetLinksPath, aasaPath]) {
    try {
      const raw = await fs.readFile(jsonPath, 'utf8');
      JSON.parse(raw);
    } catch (err) {
      errors.push(`Invalid JSON in ${path.relative(WEB_ROOT, jsonPath)}: ${err.message}`);
    }
  }

  if (errors.length > 0) {
    console.error('[lint-check] FAILED:');
    for (const msg of errors) {
      console.error(` - ${msg}`);
    }
    process.exit(1);
  }

  console.log(
    `[lint-check] PASSED (${apiFiles.length} api files, ${scriptFiles.length} scripts, ${srcFiles.length} src files, 4 public metadata files).`
  );
}

run().catch((err) => {
  console.error('[lint-check] Fatal error:', err);
  process.exit(1);
});
