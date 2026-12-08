import { useCallback, useEffect, useState } from 'react';
import {
  Building2,
  HeartHandshake,
  HelpCircle,
  Globe,
  Lock,
  Unlock,
  Plus,
  Pencil,
  Trash2,
  Save,
  X,
  CheckCircle2,
  AlertTriangle,
  RefreshCw,
} from 'lucide-react';
import { supabase, isSupabaseConfigured } from '../../lib/supabase';
import { useBranch } from '../../context/BranchContext';
import { useSiteContent, DEFAULT_SITE_SETTINGS } from '../../context/SiteContentContext';
import { slugifyBranchName } from '../../config/branches';

const CMS_TABS = [
  { id: 'branches', label: 'Branches', icon: Building2 },
  { id: 'partners', label: 'Partners', icon: HeartHandshake },
  { id: 'faqs', label: 'FAQs', icon: HelpCircle },
  { id: 'settings', label: 'Public Info & Services', icon: Globe },
];

const EMPTY_BRANCH_FORM = {
  id: '',
  name: '',
  short_name: '',
  area: '',
  address: '',
  phone: '',
  hours: 'Open Daily • 8:00 AM – 5:00 PM',
  maps_query: '',
  facebook_url: '',
  display_order: 11,
};

const EMPTY_PARTNER_FORM = {
  id: null,
  name: '',
  category: 'Healthcare Partner',
  logo_url: '',
  website_url: '',
  display_order: 0,
  is_active: true,
};

const EMPTY_FAQ_FORM = {
  id: null,
  question: '',
  answer: '',
  display_order: 0,
  is_active: true,
};

export function AdminSiteContentManager({ isDark = false }) {
  const { branches: liveBranches, refreshBranches } = useBranch();
  const { refreshSiteContent } = useSiteContent();

  // Mandatory Master Edit Toggle — ALWAYS defaults to OFF whenever Admin opens Settings
  const [editEnabled, setEditEnabled] = useState(false);
  const [cmsTab, setCmsTab] = useState('branches');
  const [statusMsg, setStatusMsg] = useState(null);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);

  // Live CMS records from Supabase
  const [dbBranches, setDbBranches] = useState([]);
  const [dbPartners, setDbPartners] = useState([]);
  const [dbFaqs, setDbFaqs] = useState([]);
  const [settingsForm, setSettingsForm] = useState({
    show_partners: false,
    show_faq: false,
    emergency_hotline: DEFAULT_SITE_SETTINGS.emergency_hotline,
    contact_email: DEFAULT_SITE_SETTINGS.contact_email,
    announcement_banner: DEFAULT_SITE_SETTINGS.announcement_banner,
    hero_subheadline: DEFAULT_SITE_SETTINGS.hero_subheadline,
    service_highlights_text: DEFAULT_SITE_SETTINGS.service_highlights.join('\n'),
  });
  const [visibilityError, setVisibilityError] = useState('');

  // Form states
  const [branchForm, setBranchForm] = useState(EMPTY_BRANCH_FORM);
  const [editingBranchId, setEditingBranchId] = useState(null);
  const [partnerForm, setPartnerForm] = useState(EMPTY_PARTNER_FORM);
  const [faqForm, setFaqForm] = useState(EMPTY_FAQ_FORM);

  const showNotice = (type, text) => {
    setStatusMsg({ type, text });
  };

  const loadAllCmsData = useCallback(async () => {
    if (!isSupabaseConfigured) {
      setDbBranches(
        liveBranches.map((b, idx) => ({
          id: b.id,
          name: b.name,
          short_name: b.shortName,
          area: b.area,
          address: b.address,
          phone: b.phone || b.contactNumber,
          hours: b.hours,
          maps_query: b.mapsQuery,
          facebook_url: b.facebookUrl || '',
          display_order: b.displayOrder ?? idx + 1,
          is_active: true,
        }))
      );
      return;
    }

    setLoading(true);
    try {
      const [bRes, pRes, fRes, sRes] = await Promise.all([
        supabase
          .from('branches')
          .select('id, name, short_name, area, address, phone, hours, maps_query, facebook_url, display_order, is_active')
          .order('display_order', { ascending: true })
          .order('name', { ascending: true }),
        supabase
          .from('site_partners')
          .select('id, name, logo_url, category, website_url, display_order, is_active')
          .order('display_order', { ascending: true })
          .order('created_at', { ascending: true }),
        supabase
          .from('site_faqs')
          .select('id, question, answer, display_order, is_active')
          .order('display_order', { ascending: true })
          .order('created_at', { ascending: true }),
        supabase
          .from('site_settings')
          .select('id, show_partners, show_faq, emergency_hotline, contact_email, announcement_banner, hero_subheadline, service_highlights')
          .eq('id', 'default')
          .maybeSingle(),
      ]);

      if (!bRes.error && Array.isArray(bRes.data)) {
        setDbBranches(bRes.data);
      }
      if (!pRes.error && Array.isArray(pRes.data)) {
        setDbPartners(pRes.data);
      }
      if (!fRes.error && Array.isArray(fRes.data)) {
        setDbFaqs(fRes.data);
      }
      if (!sRes.error && sRes.data) {
        const s = sRes.data;
        setSettingsForm({
          show_partners: Boolean(s.show_partners),
          show_faq: Boolean(s.show_faq),
          emergency_hotline: s.emergency_hotline ?? DEFAULT_SITE_SETTINGS.emergency_hotline,
          contact_email: s.contact_email ?? DEFAULT_SITE_SETTINGS.contact_email,
          announcement_banner: s.announcement_banner ?? '',
          hero_subheadline: s.hero_subheadline ?? DEFAULT_SITE_SETTINGS.hero_subheadline,
          service_highlights_text: Array.isArray(s.service_highlights)
            ? s.service_highlights.join('\n')
            : DEFAULT_SITE_SETTINGS.service_highlights.join('\n'),
        });
      }
    } catch (err) {
      showNotice('error', err?.message || 'Unable to load CMS data from Supabase.');
    } finally {
      setLoading(false);
    }
  }, [liveBranches]);

  useEffect(() => {
    loadAllCmsData();
  }, [loadAllCmsData]);

  // ---------------- BRANCHES CRUD ----------------
  const handleSaveBranch = async (e) => {
    e.preventDefault();
    if (!editEnabled) return;
    if (!branchForm.name.trim() || !branchForm.address.trim()) {
      showNotice('error', 'Branch name and address are required.');
      return;
    }

    setSaving(true);
    setStatusMsg(null);
    try {
      const slugId = editingBranchId || slugifyBranchName(branchForm.short_name || branchForm.name);
      const payload = {
        id: slugId,
        name: branchForm.name.trim(),
        short_name: (branchForm.short_name || branchForm.name.replace(/^Victorio ABC\s*[—-]\s*/i, '')).trim(),
        area: (branchForm.area || branchForm.short_name || branchForm.name).trim(),
        address: branchForm.address.trim(),
        phone: branchForm.phone.trim(),
        hours: branchForm.hours.trim() || 'Open Daily • 8:00 AM – 5:00 PM',
        maps_query: (branchForm.maps_query || branchForm.address).trim(),
        facebook_url: branchForm.facebook_url.trim(),
        display_order: Number(branchForm.display_order) || dbBranches.length + 1,
        is_active: true,
        updated_at: new Date().toISOString(),
      };

      const { error } = editingBranchId
        ? await supabase.from('branches').update(payload).eq('id', editingBranchId)
        : await supabase.from('branches').insert(payload);

      if (error) throw error;

      setBranchForm(EMPTY_BRANCH_FORM);
      setEditingBranchId(null);
      await Promise.all([loadAllCmsData(), refreshBranches()]);
      showNotice(
        'success',
        editingBranchId
          ? `Branch "${payload.short_name}" updated live.`
          : `Branch "${payload.short_name}" added live to the public site.`
      );
    } catch (err) {
      showNotice('error', err?.message || 'Failed to save branch.');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteBranch = async (branch) => {
    if (!editEnabled) return;
    if (!window.confirm(`Delete branch "${branch.short_name || branch.name}"? Historical records will safely keep NULL branch reference.`)) {
      return;
    }

    setSaving(true);
    setStatusMsg(null);
    try {
      const { error } = await supabase.from('branches').delete().eq('id', branch.id);
      if (error) throw error;
      if (editingBranchId === branch.id) {
        setEditingBranchId(null);
        setBranchForm(EMPTY_BRANCH_FORM);
      }
      await Promise.all([loadAllCmsData(), refreshBranches()]);
      showNotice('success', `Branch "${branch.short_name || branch.name}" deleted cleanly.`);
    } catch (err) {
      showNotice('error', err?.message || 'Failed to delete branch. Ensure Phase 2.4 SQL migration has been applied.');
    } finally {
      setSaving(false);
    }
  };

  // ---------------- PARTNERS CRUD ----------------
  const handleSavePartner = async (e) => {
    e.preventDefault();
    if (!editEnabled) return;
    if (!partnerForm.name.trim()) {
      showNotice('error', 'Partner name is required.');
      return;
    }

    setSaving(true);
    setStatusMsg(null);
    try {
      const payload = {
        name: partnerForm.name.trim(),
        category: partnerForm.category.trim() || 'Healthcare Partner',
        logo_url: partnerForm.logo_url.trim(),
        website_url: partnerForm.website_url.trim(),
        display_order: Number(partnerForm.display_order) || 0,
        is_active: partnerForm.is_active !== false,
        updated_at: new Date().toISOString(),
      };

      const { error } = partnerForm.id
        ? await supabase.from('site_partners').update(payload).eq('id', partnerForm.id)
        : await supabase.from('site_partners').insert(payload);

      if (error) throw error;

      setPartnerForm(EMPTY_PARTNER_FORM);
      await Promise.all([loadAllCmsData(), refreshSiteContent()]);
      showNotice('success', `Partner "${payload.name}" saved live.`);
    } catch (err) {
      showNotice('error', err?.message || 'Failed to save partner.');
    } finally {
      setSaving(false);
    }
  };

  const handleDeletePartner = async (partner) => {
    if (!editEnabled) return;
    setSaving(true);
    setStatusMsg(null);
    try {
      const { error } = await supabase.from('site_partners').delete().eq('id', partner.id);
      if (error) throw error;
      if (partnerForm.id === partner.id) setPartnerForm(EMPTY_PARTNER_FORM);
      await Promise.all([loadAllCmsData(), refreshSiteContent()]);
      showNotice('success', `Partner "${partner.name}" deleted.`);
    } catch (err) {
      showNotice('error', err?.message || 'Failed to delete partner.');
    } finally {
      setSaving(false);
    }
  };

  // ---------------- FAQ CRUD ----------------
  const handleSaveFaq = async (e) => {
    e.preventDefault();
    if (!editEnabled) return;
    if (!faqForm.question.trim() || !faqForm.answer.trim()) {
      showNotice('error', 'Both question and answer are required.');
      return;
    }

    setSaving(true);
    setStatusMsg(null);
    try {
      const payload = {
        question: faqForm.question.trim(),
        answer: faqForm.answer.trim(),
        display_order: Number(faqForm.display_order) || 0,
        is_active: faqForm.is_active !== false,
        updated_at: new Date().toISOString(),
      };

      const { error } = faqForm.id
        ? await supabase.from('site_faqs').update(payload).eq('id', faqForm.id)
        : await supabase.from('site_faqs').insert(payload);

      if (error) throw error;

      setFaqForm(EMPTY_FAQ_FORM);
      await Promise.all([loadAllCmsData(), refreshSiteContent()]);
      showNotice('success', 'FAQ saved live to the public /faq page.');
    } catch (err) {
      showNotice('error', err?.message || 'Failed to save FAQ.');
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteFaq = async (faq) => {
    if (!editEnabled) return;
    setSaving(true);
    setStatusMsg(null);
    try {
      const { error } = await supabase.from('site_faqs').delete().eq('id', faq.id);
      if (error) throw error;
      if (faqForm.id === faq.id) setFaqForm(EMPTY_FAQ_FORM);
      await Promise.all([loadAllCmsData(), refreshSiteContent()]);
      showNotice('success', 'FAQ removed.');
    } catch (err) {
      showNotice('error', err?.message || 'Failed to delete FAQ.');
    } finally {
      setSaving(false);
    }
  };

  // ---------------- SITE SETTINGS & VISIBILITY GATES SAVE ----------------
  const handleSaveSettings = async (e) => {
    if (e?.preventDefault) e.preventDefault();
    if (!editEnabled) return;
    setVisibilityError('');
    setStatusMsg(null);

    // Mandatory Validation: Partners Visibility requires >= 1 active partner with name & category
    if (settingsForm.show_partners) {
      const hasValidPartner = dbPartners.some(
        (p) =>
          p.is_active !== false &&
          String(p.name || '').trim().length > 0 &&
          String(p.category || '').trim().length > 0
      );
      if (!hasValidPartner) {
        const msg =
          'Add at least one partner with a name and category before enabling Partners on the public site.';
        setVisibilityError(msg);
        showNotice('error', msg);
        return;
      }
    }

    // Mandatory Validation: FAQ Visibility requires >= 1 active FAQ with question & answer
    if (settingsForm.show_faq) {
      const hasValidFaq = dbFaqs.some(
        (f) =>
          f.is_active !== false &&
          String(f.question || '').trim().length > 0 &&
          String(f.answer || '').trim().length > 0
      );
      if (!hasValidFaq) {
        const msg =
          'Add at least one complete FAQ question and answer before enabling FAQ on the public site.';
        setVisibilityError(msg);
        showNotice('error', msg);
        return;
      }
    }

    setSaving(true);
    try {
      const highlights = settingsForm.service_highlights_text
        .split('\n')
        .map((line) => line.trim())
        .filter(Boolean);

      const payload = {
        id: 'default',
        show_partners: Boolean(settingsForm.show_partners),
        show_faq: Boolean(settingsForm.show_faq),
        emergency_hotline: settingsForm.emergency_hotline.trim(),
        contact_email: settingsForm.contact_email.trim(),
        announcement_banner: settingsForm.announcement_banner.trim(),
        hero_subheadline: settingsForm.hero_subheadline.trim(),
        service_highlights: highlights,
        updated_at: new Date().toISOString(),
      };

      const { error } = await supabase
        .from('site_settings')
        .upsert(payload, { onConflict: 'id' });

      if (error) throw error;

      await refreshSiteContent();
      showNotice('success', 'Public site settings & visibility rules published live.');
    } catch (err) {
      showNotice('error', err?.message || 'Failed to save site settings.');
    } finally {
      setSaving(false);
    }
  };

  const inputClass = `w-full rounded-xl border px-3.5 py-2.5 text-sm font-semibold transition focus:border-[#118AB2] focus:outline-none disabled:cursor-not-allowed disabled:opacity-55 ${
    isDark
      ? 'border-slate-700 bg-slate-900 text-slate-100'
      : 'border-[#DDDCD4] bg-[#F2F2ED] text-[#464B71]'
  }`;

  return (
    <section
      data-testid="admin-site-content-manager"
      className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-xs space-y-5"
    >
      {/* Header + Mandatory Master Edit Toggle */}
      <div className="flex flex-col justify-between gap-4 border-b border-[#DDDCD4] pb-4 md:flex-row md:items-center">
        <div>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-[#118AB2]">
            <Globe className="h-3.5 w-3.5" />
            <span>Dynamic Public Site CMS</span>
          </span>
          <h2 className="mt-1.5 text-lg font-extrabold">
            Site Content &amp; Branches Manager
          </h2>
          <p className="mt-0.5 text-xs opacity-75">
            Manage live branches, partners, FAQs, and public contact/service info synced directly with Supabase.
          </p>
        </div>

        {/* Mandatory Master Edit Switch (OFF by default) */}
        <div className="flex items-center gap-3">
          <button
            type="button"
            role="switch"
            aria-checked={editEnabled}
            data-testid="master-public-edit-toggle"
            onClick={() => setEditEnabled((prev) => !prev)}
            className={`inline-flex min-h-[44px] items-center gap-2.5 rounded-xl border px-4 py-2 text-xs font-extrabold transition ${
              editEnabled
                ? 'border-emerald-500 bg-emerald-600 text-white shadow-sm'
                : 'border-[#DDDCD4] bg-[#F2F2ED] text-[#464B71]'
            }`}
          >
            {editEnabled ? (
              <Unlock className="h-4 w-4 shrink-0" />
            ) : (
              <Lock className="h-4 w-4 shrink-0" />
            )}
            <span>Enable Public Site Editing</span>
            <span
              className={`rounded-full px-2 py-0.5 text-[10px] font-extrabold uppercase ${
                editEnabled ? 'bg-white/20 text-white' : 'bg-[#464B71]/15 text-[#464B71]'
              }`}
            >
              {editEnabled ? 'ON' : 'OFF'}
            </span>
          </button>

          <button
            type="button"
            onClick={loadAllCmsData}
            title="Refresh live CMS records"
            className="inline-flex h-11 w-11 items-center justify-center rounded-xl border border-[#DDDCD4] bg-[#F2F2ED] transition hover:border-[#118AB2]"
          >
            <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {/* Safety Lock Notice when OFF */}
      {!editEnabled && (
        <div
          data-testid="cms-locked-notice"
          className="flex items-center gap-2.5 rounded-2xl border border-amber-400/50 bg-amber-500/10 px-4 py-3 text-xs font-bold"
        >
          <Lock className="h-4 w-4 shrink-0 text-amber-600" />
          <span>
            Toggle &apos;Enable Public Site Editing&apos; ON to modify what visitors see on the public website.
          </span>
        </div>
      )}

      {statusMsg && (
        <div
          className={`flex items-center justify-between gap-2 rounded-2xl border px-4 py-3 text-xs font-bold ${
            statusMsg.type === 'success'
              ? 'border-emerald-500/40 bg-emerald-500/10 text-emerald-700'
              : 'border-red-500/40 bg-red-500/10 text-red-600'
          }`}
        >
          <span className="flex items-center gap-2">
            {statusMsg.type === 'success' ? (
              <CheckCircle2 className="h-4 w-4 shrink-0" />
            ) : (
              <AlertTriangle className="h-4 w-4 shrink-0" />
            )}
            <span>{statusMsg.text}</span>
          </span>
          <button type="button" onClick={() => setStatusMsg(null)} aria-label="Dismiss notice">
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {/* Gated Public Section Visibility Toggles (Partners & FAQ — Both OFF by Default) */}
      <div className="rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-4 space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div>
            <p className="text-xs font-bold uppercase tracking-wider text-[#00142F]">
              Public Page Visibility Gates
            </p>
            <p className="text-[11px] opacity-75">
              Partners and FAQ remain hidden from public visitors until required entries exist and you click Save.
            </p>
          </div>
          <button
            type="button"
            disabled={!editEnabled || saving}
            onClick={handleSaveSettings}
            data-testid="save-public-site-settings-btn"
            className="inline-flex min-h-[38px] items-center gap-2 rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white vco-transition hover:bg-[#0F294A] disabled:cursor-not-allowed disabled:opacity-50"
          >
            {saving ? (
              <RefreshCw className="h-3.5 w-3.5 animate-spin" />
            ) : (
              <Save className="h-3.5 w-3.5" />
            )}
            <span>{saving ? 'Saving...' : 'Save public site settings'}</span>
          </button>
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <button
            type="button"
            role="switch"
            aria-checked={settingsForm.show_partners}
            disabled={!editEnabled}
            data-testid="toggle-partners-visibility"
            onClick={() => {
              setVisibilityError('');
              setSettingsForm((p) => ({ ...p, show_partners: !p.show_partners }));
            }}
            className={`flex items-center justify-between gap-3 rounded-lg border px-3.5 py-2.5 text-left vco-transition disabled:cursor-not-allowed disabled:opacity-55 ${
              settingsForm.show_partners
                ? 'border-[#1B6B50] bg-[#A3EFCD]/25 text-[#00142F]'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <div>
              <p className="text-xs font-bold">Partners Visibility</p>
              <p className="text-[11px] opacity-75">
                {dbPartners.length} partner{dbPartners.length === 1 ? '' : 's'} configured
              </p>
            </div>
            <span
              className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                settingsForm.show_partners
                  ? 'bg-[#006D30] text-white'
                  : 'bg-[#C4C6CF]/50 text-[#00142F]'
              }`}
            >
              {settingsForm.show_partners ? 'ON' : 'OFF'}
            </span>
          </button>

          <button
            type="button"
            role="switch"
            aria-checked={settingsForm.show_faq}
            disabled={!editEnabled}
            data-testid="toggle-faq-visibility"
            onClick={() => {
              setVisibilityError('');
              setSettingsForm((p) => ({ ...p, show_faq: !p.show_faq }));
            }}
            className={`flex items-center justify-between gap-3 rounded-lg border px-3.5 py-2.5 text-left vco-transition disabled:cursor-not-allowed disabled:opacity-55 ${
              settingsForm.show_faq
                ? 'border-[#1B6B50] bg-[#A3EFCD]/25 text-[#00142F]'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <div>
              <p className="text-xs font-bold">FAQ Visibility</p>
              <p className="text-[11px] opacity-75">
                {dbFaqs.length} FAQ{dbFaqs.length === 1 ? '' : 's'} configured
              </p>
            </div>
            <span
              className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                settingsForm.show_faq
                  ? 'bg-[#006D30] text-white'
                  : 'bg-[#C4C6CF]/50 text-[#00142F]'
              }`}
            >
              {settingsForm.show_faq ? 'ON' : 'OFF'}
            </span>
          </button>
        </div>

        {visibilityError && (
          <div
            data-testid="cms-visibility-validation-error"
            className="flex items-center gap-2 rounded-lg border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-3 py-2 text-xs font-bold text-[#BA1A1A]"
          >
            <AlertTriangle className="h-4 w-4 shrink-0" />
            <span>{visibilityError}</span>
          </div>
        )}
      </div>

      {/* CMS Section Tabs */}
      <div className="flex flex-wrap gap-2">
        {CMS_TABS.map(({ id, label, icon: Icon }) => (
          <button
            key={id}
            type="button"
            onClick={() => setCmsTab(id)}
            className={`inline-flex items-center gap-2 rounded-xl px-4 py-2 text-xs font-extrabold transition ${
              cmsTab === id
                ? 'bg-[#118AB2] text-white shadow-xs'
                : 'border border-[#DDDCD4] bg-[#F2F2ED] hover:border-[#118AB2]'
            }`}
          >
            <Icon className="h-4 w-4" />
            <span>{label}</span>
          </button>
        ))}
      </div>

      {/* TAB 1: BRANCHES MANAGER */}
      {cmsTab === 'branches' && (
        <div className="space-y-5">
          <form onSubmit={handleSaveBranch} className="grid gap-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-4 sm:grid-cols-2">
            <div className="sm:col-span-2 flex items-center justify-between">
              <p className="text-xs font-extrabold uppercase tracking-wider text-[#118AB2]">
                {editingBranchId ? `Editing Branch: ${editingBranchId}` : 'Add New Clinic Branch'}
              </p>
              {editingBranchId && (
                <button
                  type="button"
                  disabled={!editEnabled}
                  onClick={() => {
                    setEditingBranchId(null);
                    setBranchForm(EMPTY_BRANCH_FORM);
                  }}
                  className="text-xs font-bold underline disabled:opacity-50"
                >
                  Cancel Edit
                </button>
              )}
            </div>

            <input
              type="text"
              placeholder="Full Branch Name (e.g. Victorio ABC — Baliwag)"
              value={branchForm.name}
              onChange={(e) => setBranchForm((p) => ({ ...p, name: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Short Name (e.g. Baliwag)"
              value={branchForm.short_name}
              onChange={(e) => setBranchForm((p) => ({ ...p, short_name: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Area / Municipality (e.g. Bulacan)"
              value={branchForm.area}
              onChange={(e) => setBranchForm((p) => ({ ...p, area: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Contact Phone (e.g. 09454378284)"
              value={branchForm.phone}
              onChange={(e) => setBranchForm((p) => ({ ...p, phone: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Clinic Address"
              value={branchForm.address}
              onChange={(e) => setBranchForm((p) => ({ ...p, address: e.target.value }))}
              disabled={!editEnabled}
              className={`${inputClass} sm:col-span-2`}
            />
            <input
              type="text"
              placeholder="Clinic Hours (e.g. Open Daily • 8:00 AM – 5:00 PM)"
              value={branchForm.hours}
              onChange={(e) => setBranchForm((p) => ({ ...p, hours: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Google Maps Query"
              value={branchForm.maps_query}
              onChange={(e) => setBranchForm((p) => ({ ...p, maps_query: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <div className="sm:col-span-2 flex justify-end">
              <button
                type="submit"
                disabled={!editEnabled || saving}
                className="inline-flex min-h-[42px] items-center gap-2 rounded-xl bg-[#118AB2] px-5 py-2 text-xs font-extrabold text-white transition hover:bg-[#0D6E8E] disabled:cursor-not-allowed disabled:opacity-50"
              >
                {editingBranchId ? <Save className="h-4 w-4" /> : <Plus className="h-4 w-4" />}
                <span>{saving ? 'Saving...' : editingBranchId ? 'Save Branch Changes' : 'Add Branch'}</span>
              </button>
            </div>
          </form>

          <div className="grid gap-3 md:grid-cols-2">
            {dbBranches.map((branch) => (
              <div
                key={branch.id}
                className="flex flex-col justify-between gap-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/40 p-4"
              >
                <div className="space-y-1">
                  <div className="flex items-center justify-between gap-2">
                    <p className="text-sm font-extrabold">{branch.short_name || branch.name}</p>
                    <span className="rounded-full bg-[#118AB2]/15 px-2.5 py-0.5 font-mono text-[10px] font-bold text-[#118AB2]">
                      {branch.id}
                    </span>
                  </div>
                  <p className="text-xs opacity-80">{branch.address}</p>
                  <p className="text-[11px] font-semibold opacity-75">
                    {branch.hours || 'Open Daily • 8:00 AM – 5:00 PM'} • {branch.phone || 'No hotline'}
                  </p>
                </div>

                <div className="flex items-center gap-2 pt-1">
                  <button
                    type="button"
                    disabled={!editEnabled || saving}
                    onClick={() => {
                      setEditingBranchId(branch.id);
                      setBranchForm({
                        id: branch.id,
                        name: branch.name || '',
                        short_name: branch.short_name || '',
                        area: branch.area || '',
                        address: branch.address || '',
                        phone: branch.phone || '',
                        hours: branch.hours || 'Open Daily • 8:00 AM – 5:00 PM',
                        maps_query: branch.maps_query || '',
                        facebook_url: branch.facebook_url || '',
                        display_order: branch.display_order || 0,
                      });
                    }}
                    className="inline-flex items-center gap-1 rounded-lg border border-[#DDDCD4] bg-white px-3 py-1.5 text-xs font-extrabold transition hover:border-[#118AB2] disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    <Pencil className="h-3.5 w-3.5" />
                    <span>Edit</span>
                  </button>
                  <button
                    type="button"
                    disabled={!editEnabled || saving}
                    onClick={() => handleDeleteBranch(branch)}
                    className="inline-flex items-center gap-1 rounded-lg border border-red-300 bg-red-50 px-3 py-1.5 text-xs font-extrabold text-red-700 transition hover:bg-red-100 disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                    <span>Delete</span>
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* TAB 2: PARTNERS MANAGER */}
      {cmsTab === 'partners' && (
        <div className="space-y-5">
          <form onSubmit={handleSavePartner} className="grid gap-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-4 sm:grid-cols-2">
            <input
              type="text"
              placeholder="Partner Name (e.g. PhilHealth / HMO / LGU)"
              value={partnerForm.name}
              onChange={(e) => setPartnerForm((p) => ({ ...p, name: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="text"
              placeholder="Category (e.g. HMO, LGU, Hospital)"
              value={partnerForm.category}
              onChange={(e) => setPartnerForm((p) => ({ ...p, category: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="url"
              placeholder="Logo Image URL (optional)"
              value={partnerForm.logo_url}
              onChange={(e) => setPartnerForm((p) => ({ ...p, logo_url: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <input
              type="url"
              placeholder="Website URL (optional)"
              value={partnerForm.website_url}
              onChange={(e) => setPartnerForm((p) => ({ ...p, website_url: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <div className="sm:col-span-2 flex items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <label className="text-xs font-bold">
                  Order:
                  <input
                    type="number"
                    value={partnerForm.display_order}
                    onChange={(e) => setPartnerForm((p) => ({ ...p, display_order: e.target.value }))}
                    disabled={!editEnabled}
                    className="ml-2 w-20 rounded-lg border border-[#DDDCD4] px-2 py-1 text-xs"
                  />
                </label>
                {partnerForm.id && (
                  <button
                    type="button"
                    disabled={!editEnabled}
                    onClick={() => setPartnerForm(EMPTY_PARTNER_FORM)}
                    className="text-xs font-bold underline"
                  >
                    Cancel Edit
                  </button>
                )}
              </div>
              <button
                type="submit"
                disabled={!editEnabled || saving}
                className="inline-flex min-h-[42px] items-center gap-2 rounded-xl bg-[#118AB2] px-5 py-2 text-xs font-extrabold text-white hover:bg-[#0D6E8E] disabled:cursor-not-allowed disabled:opacity-50"
              >
                <Plus className="h-4 w-4" />
                <span>{partnerForm.id ? 'Save Partner' : 'Add Partner'}</span>
              </button>
            </div>
          </form>

          {dbPartners.length === 0 ? (
            <p className="rounded-2xl border border-dashed border-[#DDDCD4] p-6 text-center text-xs opacity-75">
              No active partners yet. Public <code>/partners</code> shows the blank placeholder showcase until you add partners here.
            </p>
          ) : (
            <div className="grid gap-3 sm:grid-cols-2">
              {dbPartners.map((p) => (
                <div key={p.id} className="flex items-center justify-between gap-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/40 p-4">
                  <div className="min-w-0">
                    <p className="truncate text-sm font-extrabold">{p.name}</p>
                    <p className="text-xs opacity-75">{p.category} • Order #{p.display_order}</p>
                  </div>
                  <div className="flex shrink-0 gap-1.5">
                    <button
                      type="button"
                      disabled={!editEnabled || saving}
                      onClick={() => setPartnerForm(p)}
                      className="rounded-lg border border-[#DDDCD4] bg-white px-2.5 py-1.5 text-xs font-bold disabled:opacity-50"
                    >
                      Edit
                    </button>
                    <button
                      type="button"
                      disabled={!editEnabled || saving}
                      onClick={() => handleDeletePartner(p)}
                      className="rounded-lg border border-red-300 bg-red-50 px-2.5 py-1.5 text-xs font-bold text-red-700 disabled:opacity-50"
                    >
                      Delete
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* TAB 3: FAQ MANAGER */}
      {cmsTab === 'faqs' && (
        <div className="space-y-5">
          <form onSubmit={handleSaveFaq} className="space-y-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-4">
            <input
              type="text"
              placeholder="FAQ Question"
              value={faqForm.question}
              onChange={(e) => setFaqForm((p) => ({ ...p, question: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <textarea
              rows={3}
              placeholder="Official Clinical Answer"
              value={faqForm.answer}
              onChange={(e) => setFaqForm((p) => ({ ...p, answer: e.target.value }))}
              disabled={!editEnabled}
              className={inputClass}
            />
            <div className="flex items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <label className="text-xs font-bold">
                  Order:
                  <input
                    type="number"
                    value={faqForm.display_order}
                    onChange={(e) => setFaqForm((p) => ({ ...p, display_order: e.target.value }))}
                    disabled={!editEnabled}
                    className="ml-2 w-20 rounded-lg border border-[#DDDCD4] px-2 py-1 text-xs"
                  />
                </label>
                {faqForm.id && (
                  <button
                    type="button"
                    disabled={!editEnabled}
                    onClick={() => setFaqForm(EMPTY_FAQ_FORM)}
                    className="text-xs font-bold underline"
                  >
                    Cancel Edit
                  </button>
                )}
              </div>
              <button
                type="submit"
                disabled={!editEnabled || saving}
                className="inline-flex min-h-[42px] items-center gap-2 rounded-xl bg-[#118AB2] px-5 py-2 text-xs font-extrabold text-white hover:bg-[#0D6E8E] disabled:cursor-not-allowed disabled:opacity-50"
              >
                <Plus className="h-4 w-4" />
                <span>{faqForm.id ? 'Save FAQ' : 'Add FAQ'}</span>
              </button>
            </div>
          </form>

          {dbFaqs.length === 0 ? (
            <p className="rounded-2xl border border-dashed border-[#DDDCD4] p-6 text-center text-xs opacity-75">
              No FAQs published yet. Public <code>/faq</code> displays &ldquo;Clinic FAQs coming soon.&rdquo; until you add items here.
            </p>
          ) : (
            <div className="space-y-2.5">
              {dbFaqs.map((faq) => (
                <div key={faq.id} className="rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/40 p-4">
                  <div className="flex items-start justify-between gap-3">
                    <div>
                      <p className="text-sm font-extrabold">{faq.question}</p>
                      <p className="mt-1 text-xs opacity-80">{faq.answer}</p>
                    </div>
                    <div className="flex shrink-0 gap-1.5">
                      <button
                        type="button"
                        disabled={!editEnabled || saving}
                        onClick={() => setFaqForm(faq)}
                        className="rounded-lg border border-[#DDDCD4] bg-white px-2.5 py-1.5 text-xs font-bold disabled:opacity-50"
                      >
                        Edit
                      </button>
                      <button
                        type="button"
                        disabled={!editEnabled || saving}
                        onClick={() => handleDeleteFaq(faq)}
                        className="rounded-lg border border-red-300 bg-red-50 px-2.5 py-1.5 text-xs font-bold text-red-700 disabled:opacity-50"
                      >
                        Delete
                      </button>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* TAB 4: PUBLIC INFO & SERVICE HIGHLIGHTS */}
      {cmsTab === 'settings' && (
        <form onSubmit={handleSaveSettings} className="space-y-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/50 p-4">
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-bold">Public Emergency Hotline</label>
              <input
                type="text"
                value={settingsForm.emergency_hotline}
                onChange={(e) =>
                  setSettingsForm((p) => ({ ...p, emergency_hotline: e.target.value }))
                }
                disabled={!editEnabled}
                className={inputClass}
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-bold">Clinic Contact Email</label>
              <input
                type="email"
                value={settingsForm.contact_email}
                onChange={(e) =>
                  setSettingsForm((p) => ({ ...p, contact_email: e.target.value }))
                }
                disabled={!editEnabled}
                className={inputClass}
              />
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold">
              Public Announcement Banner (leave blank to hide)
            </label>
            <input
              type="text"
              placeholder="e.g. Walk-in Anti-Rabies PEP available daily across all 10 branches"
              value={settingsForm.announcement_banner}
              onChange={(e) =>
                setSettingsForm((p) => ({ ...p, announcement_banner: e.target.value }))
              }
              disabled={!editEnabled}
              className={inputClass}
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold">Homepage Hero Subheadline</label>
            <textarea
              rows={3}
              value={settingsForm.hero_subheadline}
              onChange={(e) =>
                setSettingsForm((p) => ({ ...p, hero_subheadline: e.target.value }))
              }
              disabled={!editEnabled}
              className={inputClass}
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold">
              Service Highlights (one highlight per line)
            </label>
            <textarea
              rows={4}
              value={settingsForm.service_highlights_text}
              onChange={(e) =>
                setSettingsForm((p) => ({ ...p, service_highlights_text: e.target.value }))
              }
              disabled={!editEnabled}
              className={inputClass}
            />
          </div>

          <div className="flex justify-end">
            <button
              type="submit"
              disabled={!editEnabled || saving}
              className="inline-flex min-h-[42px] items-center gap-2 rounded-lg bg-[#00142F] px-5 py-2 text-xs font-bold text-white vco-transition hover:bg-[#0F294A] disabled:cursor-not-allowed disabled:opacity-50"
            >
              {saving ? <RefreshCw className="h-4 w-4 animate-spin" /> : <Save className="h-4 w-4" />}
              <span>{saving ? 'Saving...' : 'Save public site settings'}</span>
            </button>
          </div>
        </form>
      )}
    </section>
  );
}
