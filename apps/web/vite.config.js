import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');

  // Support standard VITE_* vars as well as repo-level SUPABASE_URL / SUPABASE_ANON_KEY
  // (e.g. if Vercel env vars were added matching root .env.example or Next/Supabase integration)
  const supabaseUrl = (
    process.env.VITE_SUPABASE_URL ||
    env.VITE_SUPABASE_URL ||
    process.env.NEXT_PUBLIC_SUPABASE_URL ||
    process.env.SUPABASE_URL ||
    env.SUPABASE_URL ||
    ''
  ).trim();

  const rawAnonKey = (
    process.env.VITE_SUPABASE_ANON_KEY ||
    env.VITE_SUPABASE_ANON_KEY ||
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ||
    process.env.SUPABASE_ANON_KEY ||
    env.SUPABASE_ANON_KEY ||
    ''
  ).trim();

  // Safety guard: never embed a secret/service_role key into the client bundle
  const safeAnonKey = rawAnonKey.startsWith('sb_secret_') ? '' : rawAnonKey;

  return {
    plugins: [react()],
    define: {
      'import.meta.env.VITE_SUPABASE_URL': JSON.stringify(supabaseUrl),
      'import.meta.env.VITE_SUPABASE_ANON_KEY': JSON.stringify(safeAnonKey),
    },
    server: {
      port: 5173,
    },
  };
});
