import { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { supabase, isSupabaseConfigured } from '../lib/supabase';

export const DEFAULT_SITE_SETTINGS = {
  id: 'default',
  show_partners: false,
  show_faq: false,
  emergency_hotline: '0945 437 8284',
  contact_email: 'care@victorioabc.ph',
  announcement_banner: '',
  hero_subheadline:
    'Immediate walk-in Anti-Rabies Vaccination (PEP & PrEP), weight-based Category III ERIG/HRIG wound infiltration, and cross-branch Digital QR Pass continuity across our 10 Bulacan, Rizal, and Metro Manila clinics.',
  service_highlights: [
    'WHO-Aligned Anti-Rabies PEP & PrEP Vaccination',
    'Category III Weight-Based ERIG / HRIG Infiltration',
    'Tetanus Toxoid (TT) & ATS Wound Care',
    'PhilHealth Animal Bite Treatment Package (ABTP)',
  ],
};

const SiteContentContext = createContext(null);

export function SiteContentProvider({ children }) {
  const [partners, setPartners] = useState([]);
  const [faqs, setFaqs] = useState([]);
  const [siteSettings, setSiteSettings] = useState(DEFAULT_SITE_SETTINGS);
  const [loading, setLoading] = useState(false);

  const refreshSiteContent = useCallback(async () => {
    if (!isSupabaseConfigured) {
      setPartners([]);
      setFaqs([]);
      setSiteSettings(DEFAULT_SITE_SETTINGS);
      return;
    }

    setLoading(true);
    try {
      const [partnersRes, faqsRes, settingsRes] = await Promise.all([
        supabase
          .from('site_partners')
          .select('id, name, logo_url, category, website_url, display_order, is_active')
          .eq('is_active', true)
          .order('display_order', { ascending: true })
          .order('created_at', { ascending: true }),
        supabase
          .from('site_faqs')
          .select('id, question, answer, display_order, is_active')
          .eq('is_active', true)
          .order('display_order', { ascending: true })
          .order('created_at', { ascending: true }),
        supabase
          .from('site_settings')
          .select('id, show_partners, show_faq, emergency_hotline, contact_email, announcement_banner, hero_subheadline, service_highlights')
          .eq('id', 'default')
          .maybeSingle(),
      ]);

      if (!partnersRes.error && Array.isArray(partnersRes.data)) {
        setPartners(partnersRes.data);
      }
      if (!faqsRes.error && Array.isArray(faqsRes.data)) {
        setFaqs(faqsRes.data);
      }
      if (!settingsRes.error && settingsRes.data) {
        const row = settingsRes.data;
        setSiteSettings({
          ...DEFAULT_SITE_SETTINGS,
          ...row,
          show_partners: Boolean(row.show_partners),
          show_faq: Boolean(row.show_faq),
          service_highlights: Array.isArray(row.service_highlights)
            ? row.service_highlights
            : DEFAULT_SITE_SETTINGS.service_highlights,
        });
      }
    } catch {
      // Keep current state cleanly if tables are not yet migrated
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refreshSiteContent();
  }, [refreshSiteContent]);

  return (
    <SiteContentContext.Provider
      value={{
        partners,
        faqs,
        siteSettings,
        loading,
        refreshSiteContent,
      }}
    >
      {children}
    </SiteContentContext.Provider>
  );
}

export function useSiteContent() {
  const ctx = useContext(SiteContentContext);
  if (!ctx) {
    throw new Error('useSiteContent must be used inside a SiteContentProvider');
  }
  return ctx;
}
