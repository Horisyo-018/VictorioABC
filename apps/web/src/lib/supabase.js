import { createClient } from '@supabase/supabase-js';

// Public browser-safe fallback (publishable anon key only, protected by Supabase RLS).
// Overridden automatically whenever VITE_SUPABASE_URL / VITE_SUPABASE_ANON_KEY are set in Vercel or apps/web/.env.
const PUBLIC_FALLBACK_SUPABASE_URL = 'https://inmiuzftffuywbvnmrzx.supabase.co';
const PUBLIC_FALLBACK_PUBLISHABLE_KEY = 'sb_publishable_hP-vs2uK9EfrZVM2_Crudg_htV3tpci';

function cleanEnvValue(raw) {
  return String(raw || '')
    .trim()
    .replace(/^['"]+|['"]+$/g, '')
    .trim();
}

const rawUrl = cleanEnvValue(import.meta.env.VITE_SUPABASE_URL) || PUBLIC_FALLBACK_SUPABASE_URL;
const supabaseUrl = rawUrl.replace(/\/+$/, '');
const supabaseAnonKey =
  cleanEnvValue(import.meta.env.VITE_SUPABASE_ANON_KEY) || PUBLIC_FALLBACK_PUBLISHABLE_KEY;

const PLACEHOLDER_PATTERNS = [
  'your-project-ref',
  'your-supabase-anon-key',
  'placeholder.supabase.co',
  'localhost:54321',
];

/**
 * Validates the browser-safe Supabase env vars. The service_role key must NEVER be used in apps/web/.
 */
function validateSupabaseEnv() {
  const problems = [];
  if (!supabaseUrl) problems.push('VITE_SUPABASE_URL is missing');
  if (!supabaseAnonKey) problems.push('VITE_SUPABASE_ANON_KEY is missing');

  if (
    PLACEHOLDER_PATTERNS.some(
      (p) => supabaseUrl.toLowerCase().includes(p) || supabaseAnonKey.toLowerCase().includes(p)
    )
  ) {
    problems.push('Supabase env values are still placeholders');
  }

  if (supabaseUrl && !/^https:\/\/[a-z0-9.-]+\.[a-z]{2,}$/i.test(supabaseUrl)) {
    problems.push('VITE_SUPABASE_URL must be a valid https:// Supabase project origin');
  }

  if (supabaseAnonKey.startsWith('sb_secret_')) {
    problems.push(
      'VITE_SUPABASE_ANON_KEY contains a secret/service_role key — use the public anon/publishable key only'
    );
  } else if (supabaseAnonKey.split('.').length === 3) {
    try {
      const payload = JSON.parse(atob(supabaseAnonKey.split('.')[1]));
      if (payload?.role === 'service_role') {
        problems.push(
          'VITE_SUPABASE_ANON_KEY contains a service_role key — use the public anon key only'
        );
      }
    } catch {
      // Not a decodable JWT; ignore
    }
  }

  return problems;
}

const configProblems = validateSupabaseEnv();

export const isSupabaseConfigured = configProblems.length === 0;

export const supabaseConfigWarning = isSupabaseConfigured
  ? ''
  : `Supabase is not configured: ${configProblems.join('; ')}. Set VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in Vercel Project Settings (or apps/web/.env) and redeploy.`;

if (!isSupabaseConfigured && typeof console !== 'undefined') {
  console.warn(`[Victorio ABC] ${supabaseConfigWarning}`);
}

export const supabase = createClient(
  isSupabaseConfigured ? supabaseUrl : PUBLIC_FALLBACK_SUPABASE_URL,
  isSupabaseConfigured ? supabaseAnonKey : PUBLIC_FALLBACK_PUBLISHABLE_KEY,
  {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  }
);
