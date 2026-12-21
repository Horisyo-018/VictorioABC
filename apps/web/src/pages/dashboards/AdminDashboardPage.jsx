import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowRightLeft,
  CheckCircle2,
  Copy,
  Download,
  Edit3,
  ExternalLink,
  Eye,
  EyeOff,
  Mail,
  Plus,
  RefreshCw,
  Save,
  Search,
  ShieldCheck,
  Syringe,
  ThermometerSnowflake,
  Trash2,
  X,
} from 'lucide-react';
import api from '../../lib/api';
import { useBranch } from '../../context/BranchContext';
import { WorkspaceSkeleton } from '../../components/ui/BufferLoader';
import { AdminSiteContentManager } from '../../components/dashboard/AdminSiteContentManager';

const DEFAULT_BRANCH_CONFIG = {
  pricing: {
    pvrv_dose: 650,
    erig_200iu: 1800,
    tetanus_wash: 350,
    day28_pep_package: 2400,
  },
  pos_channels: {
    cash_gcash_qr: true,
    maya_card_terminal: true,
    hmo_billing: true,
    philhealth_abtp: true,
  },
  alert_thresholds: {
    low_erig_buffer: 10,
    low_pvrv_buffer: 15,
    cold_chain_min_c: 2.0,
    cold_chain_max_c: 8.0,
  },
};

function formatPhpCompact(amount) {
  const num = Number(amount || 0);
  if (Math.abs(num) >= 1000) {
    return `₱${Math.round(num).toLocaleString('en-PH')}`;
  }
  return `₱${num.toLocaleString('en-PH', {
    minimumFractionDigits: 0,
    maximumFractionDigits: 2,
  })}`;
}

function formatPhpExact(amount) {
  return `₱${Number(amount || 0).toLocaleString('en-PH', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  })}`;
}

function formatDateTime(iso) {
  if (!iso) return '—';
  try {
    return new Date(iso).toLocaleString('en-PH', {
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });
  } catch {
    return iso;
  }
}

function roleDisplayLabel(role) {
  const r = String(role || '').toLowerCase();
  if (r === 'doctor') return 'Clinic Physician';
  if (r === 'nurse') return 'PEP Nurse';
  if (r === 'admin') return 'Administrator';
  return r || 'Clinical Staff';
}

function triggerCsvDownload(filename, headers, rows) {
  const csv = [
    headers.join(','),
    ...rows.map((r) => r.map((v) => `"${String(v ?? '').replace(/"/g, '""')}"`).join(',')),
  ].join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

export function AdminDashboardPage() {
  const outletCtx = useOutletContext() || {};
  const isDark = Boolean(outletCtx.isDark);
  const rawTab = outletCtx.activeTab || 'matrix';
  const activeTab =
    rawTab === 'predictive' || rawTab === 'yield' ? 'inventory' : rawTab;
  const setSearchParams = outletCtx.setSearchParams;
  const setLowStockAlertCount = outletCtx.setLowStockAlertCount;
  const setPendingPartnerCount = outletCtx.setPendingPartnerCount;
  const setAdminScopeLabel = outletCtx.setAdminScopeLabel;
  const headerActionTick = outletCtx.headerActionTick || 0;

  const { branches, refreshBranches } = useBranch();

  const [notice, setNotice] = useState(null);
  const [error, setError] = useState(null);

  // ---------------- VIEW 1: REVENUE OVERVIEW STATE ----------------
  const [selectedBranchFilter, setSelectedBranchFilter] = useState('all');
  const [trendMode, setTrendMode] = useState('revenue');
  const [overviewData, setOverviewData] = useState(null);
  const [overviewLoading, setOverviewLoading] = useState(false);

  // Live Branch Detail Drawer (GET /api/v1/admin/branches/:id/ledger)
  const [drawerBranchId, setDrawerBranchId] = useState(null);
  const [drawerLedger, setDrawerLedger] = useState(null);
  const [drawerLoading, setDrawerLoading] = useState(false);

  // ---------------- VIEW 2: VACCINE & STOCK STATE ----------------
  const [inventoryData, setInventoryData] = useState(null);
  const [inventoryLoading, setInventoryLoading] = useState(false);
  const [dispatching, setDispatching] = useState(false);
  const [receivingId, setReceivingId] = useState(null);
  const [dispatchForm, setDispatchForm] = useState({
    from_branch_id: 'baliwag',
    to_branch_id: 'sta-maria',
    vaccine_name: 'PVRV (Verorab / Speeda)',
    lot_number: '',
    quantity_vials: 10,
    notes: 'Owner-dispatched inter-branch FEFO stock transfer.',
  });
  const dispatchFormRef = useRef(null);

  // ---------------- VIEW 3: STAFF & ROLES STATE ----------------
  const [staffData, setStaffData] = useState(null);
  const [staffLoading, setStaffLoading] = useState(false);
  const [staffBranchFilter, setStaffBranchFilter] = useState('all');
  const [staffRoleFilter, setStaffRoleFilter] = useState('all');
  const [staffModalOpen, setStaffModalOpen] = useState(false);
  const [editingStaff, setEditingStaff] = useState(null);
  const [staffSaving, setStaffSaving] = useState(false);
  const [showTempPassword, setShowTempPassword] = useState(false);
  const [staffForm, setStaffForm] = useState({
    full_name: '',
    email: '',
    password: '',
    role: 'nurse',
    branch_id: 'sta-maria',
    prc_license_number: '',
    prc_expiry_date: '2028-06-30',
    is_active: true,
  });

  // ---------------- VIEW 4: BRANCH SETTINGS STATE ----------------
  const [adminBranches, setAdminBranches] = useState([]);
  const [globalBranchConfigs, setGlobalBranchConfigs] = useState({});
  const [settingsBranchId, setSettingsBranchId] = useState('baliwag');
  const [branchSettingsSaving, setBranchSettingsSaving] = useState(false);
  const [addBranchModalOpen, setAddBranchModalOpen] = useState(false);
  const [newBranchForm, setNewBranchForm] = useState({
    name: '',
    short_name: '',
    area: '',
    address: '',
    phone: '',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    maps_query: '',
  });
  const [branchProfileForm, setBranchProfileForm] = useState({
    name: '',
    short_name: '',
    branch_code: '',
    area: '',
    address: '',
    phone: '',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    maps_query: '',
    pricing: { ...DEFAULT_BRANCH_CONFIG.pricing },
    pos_channels: { ...DEFAULT_BRANCH_CONFIG.pos_channels },
    alert_thresholds: { ...DEFAULT_BRANCH_CONFIG.alert_thresholds },
  });

  // ---------------- VIEW 5: AUDIT LOG STATE ----------------
  const [auditLogs, setAuditLogs] = useState([]);
  const [auditLoading, setAuditLoading] = useState(false);
  const [auditBranchFilter, setAuditBranchFilter] = useState('all');
  const [auditActionFilter, setAuditActionFilter] = useState('ALL');
  const [auditSearch, setAuditSearch] = useState('');

  // ---------------- VIEW 6: PARTNER REQUESTS STATE ----------------
  const [partnerRequests, setPartnerRequests] = useState([]);
  const [partnerReqFilter, setPartnerReqFilter] = useState('pending');
  const [partnerReqLoading, setPartnerReqLoading] = useState(false);
  const [approvingApp, setApprovingApp] = useState(null);
  const [approveForm, setApproveForm] = useState({
    role: 'nurse',
    branch_id: 'sta-maria',
    default_password: '',
    review_notes: '',
  });
  const [approveSubmitting, setApproveSubmitting] = useState(false);
  const [approvedCredentials, setApprovedCredentials] = useState(null);
  const [rejectingApp, setRejectingApp] = useState(null);
  const [rejectNotes, setRejectNotes] = useState('');
  const [rejectSubmitting, setRejectSubmitting] = useState(false);
  const [copiedCreds, setCopiedCreds] = useState(false);

  // ---------------- DATA FETCHERS ----------------
  const fetchOverview = useCallback(async () => {
    setOverviewLoading(true);
    setError(null);
    try {
      const res = await api.get(`/admin/overview?branchId=${encodeURIComponent(selectedBranchFilter)}`);
      const payload = res?.data?.data || null;
      setOverviewData(payload);
      if (payload?.alerts && typeof setLowStockAlertCount === 'function') {
        const lowCount = payload.alerts.filter((a) => a.type === 'low_stock').length;
        setLowStockAlertCount(lowCount);
      }
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load live Revenue Overview.');
    } finally {
      setOverviewLoading(false);
    }
  }, [selectedBranchFilter, setLowStockAlertCount]);

  const fetchInventory = useCallback(async () => {
    setInventoryLoading(true);
    setError(null);
    try {
      const res = await api.get('/admin/inventory');
      const payload = res?.data?.data || null;
      setInventoryData(payload);
      if (typeof setLowStockAlertCount === 'function' && payload?.kpis) {
        setLowStockAlertCount(Number(payload.kpis.lowStockBranches || 0));
      }
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load Vaccine & Stock inventory.');
    } finally {
      setInventoryLoading(false);
    }
  }, [setLowStockAlertCount]);

  const fetchStaff = useCallback(async () => {
    setStaffLoading(true);
    setError(null);
    try {
      const res = await api.get('/admin/staff');
      setStaffData(res?.data?.data || null);
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load Staff directory.');
    } finally {
      setStaffLoading(false);
    }
  }, []);

  const fetchBranchSettingsData = useCallback(async () => {
    setError(null);
    try {
      const [bRes, sRes] = await Promise.all([
        api.get('/admin/branches'),
        api.get('/admin/settings'),
      ]);
      if (Array.isArray(bRes?.data?.data)) setAdminBranches(bRes.data.data);
      if (sRes?.data?.data?.settings?.branch_configs) {
        setGlobalBranchConfigs(sRes.data.data.settings.branch_configs);
      }
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load Branch Settings.');
    }
  }, []);

  const fetchAuditLogs = useCallback(async () => {
    setAuditLoading(true);
    setError(null);
    try {
      const params = new URLSearchParams();
      if (auditBranchFilter !== 'all') params.set('branchId', auditBranchFilter);
      if (auditActionFilter !== 'ALL') params.set('action', auditActionFilter);
      if (auditSearch.trim()) params.set('search', auditSearch.trim());
      const res = await api.get(`/admin/audit-logs?${params.toString()}`);
      setAuditLogs(Array.isArray(res?.data?.data) ? res.data.data : []);
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load Audit Logs.');
    } finally {
      setAuditLoading(false);
    }
  }, [auditBranchFilter, auditActionFilter, auditSearch]);

  const fetchPartnerRequests = useCallback(async () => {
    setPartnerReqLoading(true);
    setError(null);
    try {
      const res = await api.get(
        `/admin/partner-applications?status=${encodeURIComponent(partnerReqFilter)}`
      );
      setPartnerRequests(Array.isArray(res?.data?.data) ? res.data.data : []);
      if (typeof setPendingPartnerCount === 'function' && typeof res?.data?.pendingCount === 'number') {
        setPendingPartnerCount(res.data.pendingCount);
      }
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load Partner Requests.');
    } finally {
      setPartnerReqLoading(false);
    }
  }, [partnerReqFilter, setPendingPartnerCount]);

  const openBranchLedgerDrawer = useCallback(async (branchId) => {
    setDrawerBranchId(branchId);
    setDrawerLedger(null);
    setDrawerLoading(true);
    try {
      const res = await api.get(`/admin/branches/${encodeURIComponent(branchId)}/ledger`);
      setDrawerLedger(res?.data?.data || null);
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to load branch ledger.');
    } finally {
      setDrawerLoading(false);
    }
  }, []);

  // Load active tab data on view change
  useEffect(() => {
    if (activeTab === 'matrix') fetchOverview();
    else if (activeTab === 'inventory') fetchInventory();
    else if (activeTab === 'staff') fetchStaff();
    else if (activeTab === 'partner_requests') fetchPartnerRequests();
    else if (activeTab === 'branch_settings') fetchBranchSettingsData();
    else if (activeTab === 'audit') fetchAuditLogs();
  }, [
    activeTab,
    fetchOverview,
    fetchInventory,
    fetchStaff,
    fetchPartnerRequests,
    fetchBranchSettingsData,
    fetchAuditLogs,
  ]);

  // Sync Branch Settings form when branch changes
  const activeBranchList = adminBranches.length > 0 ? adminBranches : branches;
  useEffect(() => {
    if (activeBranchList.length > 0 && !activeBranchList.some((b) => b.id === settingsBranchId)) {
      setSettingsBranchId(activeBranchList[0].id);
    }
  }, [activeBranchList, settingsBranchId]);

  useEffect(() => {
    const b = activeBranchList.find((row) => row.id === settingsBranchId);
    if (!b) return;
    const cfg = globalBranchConfigs[b.id] || b.branch_config || {};
    setBranchProfileForm({
      name: b.name || '',
      short_name: b.short_name || b.shortName || '',
      branch_code:
        b.branch_code ||
        `VABC-${String(b.id).replace(/[^a-zA-Z0-9]/g, '').slice(0, 3).toUpperCase()}`,
      area: b.area || '',
      address: b.address || '',
      phone: b.phone || b.contactNumber || '',
      hours: b.hours || 'Open Daily • 8:00 AM – 5:00 PM',
      maps_query: b.maps_query || b.mapsQuery || b.address || '',
      pricing: { ...DEFAULT_BRANCH_CONFIG.pricing, ...(cfg.pricing || {}) },
      pos_channels: { ...DEFAULT_BRANCH_CONFIG.pos_channels, ...(cfg.pos_channels || {}) },
      alert_thresholds: {
        ...DEFAULT_BRANCH_CONFIG.alert_thresholds,
        ...(cfg.alert_thresholds || {}),
      },
    });
  }, [settingsBranchId, activeBranchList, globalBranchConfigs]);

  // Update sticky top header scope label
  useEffect(() => {
    if (!setAdminScopeLabel) return;
    if (activeTab === 'branch_settings') {
      const b = activeBranchList.find((br) => br.id === settingsBranchId);
      setAdminScopeLabel(b ? `${b.short_name || b.shortName} Settings` : `All ${activeBranchList.length} Branches`);
    } else if (activeTab === 'matrix' && selectedBranchFilter !== 'all') {
      const b = activeBranchList.find((br) => br.id === selectedBranchFilter);
      setAdminScopeLabel(b ? `${b.short_name || b.shortName} Branch` : `All ${activeBranchList.length} Branches`);
    } else {
      setAdminScopeLabel(`All ${activeBranchList.length} Branches`);
    }
  }, [activeTab, selectedBranchFilter, settingsBranchId, activeBranchList, setAdminScopeLabel]);

  // ---------------- MUTATION HANDLERS ----------------
  const handleExportRevenueCsv = useCallback(() => {
    const rows = (overviewData?.scorecard || []).filter(
      (r) => selectedBranchFilter === 'all' || r.branch_id === selectedBranchFilter
    );
    triggerCsvDownload(
      `victorio-abc-revenue-${new Date().toISOString().slice(0, 10)}.csv`,
      ['Branch', 'Lead', 'Gross Revenue (PHP)', 'Net Margin (%)', 'Visits', 'Avg Ticket (PHP)', 'Status'],
      rows.map((r) => [
        r.name,
        r.lead_name,
        Number(r.gross_revenue_php || 0).toFixed(2),
        r.net_margin_pct !== null ? r.net_margin_pct : 'N/A',
        r.visits,
        Number(r.avg_ticket_php || 0).toFixed(2),
        r.status,
      ])
    );
    setNotice('Exported Branch P&L & Operations Ledger CSV.');
  }, [overviewData, selectedBranchFilter]);

  const handleExportAuditCsv = useCallback(() => {
    triggerCsvDownload(
      `victorio-abc-audit-logs-${new Date().toISOString().slice(0, 10)}.csv`,
      ['Timestamp', 'Branch', 'Actor', 'Action', 'Entity', 'Reason'],
      auditLogs.map((l) => [
        l.created_at,
        l.branch_id || 'Global',
        l.actor_name || l.actor_email || 'System',
        l.action,
        `${l.entity_type || ''} ${l.entity_id || ''}`.trim(),
        l.reason || l.summary || '',
      ])
    );
    setNotice('Exported Audit Log CSV report.');
  }, [auditLogs]);

  const handleSaveBranchSettings = useCallback(async () => {
    if (!settingsBranchId) return;
    setBranchSettingsSaving(true);
    setError(null);
    setNotice(null);
    try {
      const nextBranchConfig = {
        pricing: {
          pvrv_dose: Number(branchProfileForm.pricing.pvrv_dose) || 0,
          erig_200iu: Number(branchProfileForm.pricing.erig_200iu) || 0,
          tetanus_wash: Number(branchProfileForm.pricing.tetanus_wash) || 0,
          day28_pep_package: Number(branchProfileForm.pricing.day28_pep_package) || 0,
        },
        pos_channels: { ...branchProfileForm.pos_channels },
        alert_thresholds: {
          low_erig_buffer: Number(branchProfileForm.alert_thresholds.low_erig_buffer) || 10,
          low_pvrv_buffer: Number(branchProfileForm.alert_thresholds.low_pvrv_buffer) || 15,
          cold_chain_min_c: Number(branchProfileForm.alert_thresholds.cold_chain_min_c) || 2.0,
          cold_chain_max_c: Number(branchProfileForm.alert_thresholds.cold_chain_max_c) || 8.0,
        },
      };

      await Promise.all([
        api.patch(`/admin/branches/${encodeURIComponent(settingsBranchId)}`, {
          name: branchProfileForm.name.trim(),
          short_name: branchProfileForm.short_name.trim(),
          branch_code: branchProfileForm.branch_code.trim(),
          area: branchProfileForm.area.trim(),
          address: branchProfileForm.address.trim(),
          phone: branchProfileForm.phone.trim(),
          hours: branchProfileForm.hours.trim(),
          maps_query: branchProfileForm.maps_query.trim(),
          branch_config: nextBranchConfig,
        }),
        api.patch('/admin/settings', {
          branch_configs: { [settingsBranchId]: nextBranchConfig },
        }),
      ]);

      await Promise.all([refreshBranches(), fetchBranchSettingsData()]);
      setNotice(`Saved settings for ${branchProfileForm.short_name || settingsBranchId}.`);
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to save branch settings.');
    } finally {
      setBranchSettingsSaving(false);
    }
  }, [settingsBranchId, branchProfileForm, refreshBranches, fetchBranchSettingsData]);

  const handleCreateBranch = async (e) => {
    e.preventDefault();
    setError(null);
    setNotice(null);
    try {
      await api.post('/admin/branches', newBranchForm);
      setAddBranchModalOpen(false);
      setNewBranchForm({
        name: '',
        short_name: '',
        area: '',
        address: '',
        phone: '',
        hours: 'Open Daily • 8:00 AM – 5:00 PM',
        maps_query: '',
      });
      await Promise.all([refreshBranches(), fetchBranchSettingsData()]);
      setNotice('New clinic branch created in Supabase.');
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to create branch.');
    }
  };

  const handleDeleteCurrentBranch = async () => {
    const current = activeBranchList.find((b) => b.id === settingsBranchId);
    if (!current) return;
    if (!window.confirm(`Delete branch "${current.short_name || current.shortName}"? Historical records safely preserve NULL branch_id.`)) {
      return;
    }
    try {
      await api.delete(`/admin/branches/${encodeURIComponent(current.id)}`);
      await Promise.all([refreshBranches(), fetchBranchSettingsData()]);
      setNotice(`Deleted branch "${current.short_name || current.shortName}".`);
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to delete branch.');
    }
  };

  const handleDispatchTransfer = async (e) => {
    e.preventDefault();
    setDispatching(true);
    setError(null);
    setNotice(null);
    try {
      await api.post('/admin/transfers', {
        from_branch_id: dispatchForm.from_branch_id,
        to_branch_id: dispatchForm.to_branch_id,
        vaccine_name: dispatchForm.vaccine_name,
        lot_number: dispatchForm.lot_number.trim() || undefined,
        quantity_vials: Number(dispatchForm.quantity_vials) || 1,
        notes: dispatchForm.notes,
      });
      setNotice(`Dispatched ${dispatchForm.quantity_vials} vials from ${dispatchForm.from_branch_id} to ${dispatchForm.to_branch_id}.`);
      await fetchInventory();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Transfer dispatch failed.');
    } finally {
      setDispatching(false);
    }
  };

  const handleMarkTransferReceived = async (transferId) => {
    setReceivingId(transferId);
    setError(null);
    setNotice(null);
    try {
      await api.patch(`/admin/transfers/${encodeURIComponent(transferId)}`, { status: 'received' });
      setNotice('Transfer marked as received.');
      await fetchInventory();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to update transfer status.');
    } finally {
      setReceivingId(null);
    }
  };

  const handleSaveStaff = async (e) => {
    e.preventDefault();
    setError(null);
    setNotice(null);
    if (!editingStaff && (!staffForm.password || staffForm.password.length < 8)) {
      setError('Temporary password must be at least 8 characters long.');
      return;
    }

    setStaffSaving(true);
    try {
      const resolvedBranchId = staffForm.role === 'admin' ? null : staffForm.branch_id;
      if (editingStaff?.id) {
        await api.patch(`/admin/staff/${encodeURIComponent(editingStaff.id)}`, {
          full_name: staffForm.full_name.trim(),
          role: staffForm.role,
          branch_id: resolvedBranchId,
          prc_license_number: staffForm.prc_license_number.trim() || null,
          prc_expiry_date: staffForm.prc_expiry_date || null,
          is_active: staffForm.is_active !== false,
        });
        setNotice(`Updated staff profile for ${staffForm.full_name.trim()}.`);
      } else {
        await api.post('/admin/staff', {
          full_name: staffForm.full_name.trim(),
          email: staffForm.email.trim(),
          password: staffForm.password,
          role: staffForm.role,
          branch_id: resolvedBranchId,
          prc_license_number: staffForm.prc_license_number.trim() || null,
          prc_expiry_date: staffForm.prc_expiry_date || null,
        });
        setNotice(
          `Created staff account for ${staffForm.full_name.trim()} (${staffForm.email.trim()}). They can sign in at /staff-login immediately.`
        );
      }
      setStaffModalOpen(false);
      setEditingStaff(null);
      await fetchStaff();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to save staff account.');
    } finally {
      setStaffSaving(false);
    }
  };

  // Sticky top header primary verb-object button wiring
  const lastHandledTick = useRef(headerActionTick);
  useEffect(() => {
    if (headerActionTick === lastHandledTick.current) return;
    lastHandledTick.current = headerActionTick;

    if (activeTab === 'matrix') handleExportRevenueCsv();
    else if (activeTab === 'inventory') {
      dispatchFormRef.current?.scrollIntoView({ behavior: 'smooth', block: 'center' });
    } else if (activeTab === 'staff') {
      setEditingStaff(null);
      setShowTempPassword(false);
      setStaffForm({
        full_name: '',
        email: '',
        password: '',
        role: 'nurse',
        branch_id: activeBranchList[0]?.id || 'sta-maria',
        prc_license_number: '',
        prc_expiry_date: '2028-06-30',
        is_active: true,
      });
      setStaffModalOpen(true);
    } else if (activeTab === 'branch_settings') {
      handleSaveBranchSettings();
    } else if (activeTab === 'audit') {
      handleExportAuditCsv();
    }
  }, [
    headerActionTick,
    activeTab,
    handleExportRevenueCsv,
    handleExportAuditCsv,
    handleSaveBranchSettings,
    activeBranchList,
  ]);

  const filteredStaff = useMemo(() => {
    const list = staffData?.staff || [];
    return list.filter((s) => {
      const matchBranch = staffBranchFilter === 'all' || s.branch_id === staffBranchFilter;
      const matchRole = staffRoleFilter === 'all' || String(s.role).toLowerCase() === staffRoleFilter;
      return matchBranch && matchRole;
    });
  }, [staffData, staffBranchFilter, staffRoleFilter]);

  const cardClass = `rounded-xl border vco-transition ${
    isDark
      ? 'border-slate-700 bg-[#1E293B] text-slate-100'
      : 'border-[#C4C6CF] bg-white text-[#00142F]'
  }`;
  const bandClass = isDark ? 'bg-slate-900/70 text-slate-200' : 'bg-[#F5F3F6] text-[#00142F]';
  const inputClass = `w-full rounded-lg border px-3 py-2 text-sm font-normal vco-transition focus:border-[#00142F] focus:outline-none ${
    isDark
      ? 'border-slate-700 bg-slate-900 text-slate-100'
      : 'border-[#C4C6CF] bg-white text-[#00142F]'
  }`;

  const retryActiveTab = () => {
    if (activeTab === 'matrix') fetchOverview();
    else if (activeTab === 'inventory') fetchInventory();
    else if (activeTab === 'staff') fetchStaff();
    else if (activeTab === 'partner_requests') fetchPartnerRequests();
    else if (activeTab === 'branch_settings') fetchBranchSettingsData();
    else if (activeTab === 'audit') fetchAuditLogs();
  };

  const openApproveModal = (app) => {
    const rand = Math.random().toString(36).slice(2, 6).toUpperCase();
    const rand2 = Math.random().toString(36).slice(2, 6).toUpperCase();
    setApprovingApp(app);
    setApproveForm({
      role: app.partner_type || 'nurse',
      branch_id:
        app.partner_type === 'franchise'
          ? ''
          : app.preferred_branch_id || activeBranchList[0]?.id || 'sta-maria',
      default_password: `VABC-${rand}-${rand2}`,
      review_notes: '',
    });
  };

  const handleConfirmApprove = async (e) => {
    e.preventDefault();
    if (!approvingApp?.id) return;
    setApproveSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      const res = await api.post(
        `/admin/partner-applications/${encodeURIComponent(approvingApp.id)}/approve`,
        {
          role: approveForm.role,
          branch_id: approveForm.branch_id || null,
          default_password: approveForm.default_password.trim(),
          review_notes: approveForm.review_notes.trim() || null,
        }
      );
      setApprovingApp(null);
      setCopiedCreds(false);
      setApprovedCredentials(res?.data?.credentials || null);
      setNotice(`Approved ${approvingApp.full_name} and created their Supabase staff account.`);
      await fetchPartnerRequests();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Approval failed.');
    } finally {
      setApproveSubmitting(false);
    }
  };

  const handleConfirmReject = async (e) => {
    e.preventDefault();
    if (!rejectingApp?.id) return;
    setRejectSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      await api.post(
        `/admin/partner-applications/${encodeURIComponent(rejectingApp.id)}/reject`,
        { review_notes: rejectNotes.trim() || null }
      );
      setNotice(`Rejected application for ${rejectingApp.full_name}.`);
      setRejectingApp(null);
      setRejectNotes('');
      await fetchPartnerRequests();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Rejection failed.');
    } finally {
      setRejectSubmitting(false);
    }
  };

  return (
    <div className="vco-ops mx-auto max-w-[1440px] space-y-6">
      {/* Live Feedback & Retryable Error Banners */}
      {notice && (
        <div className="flex items-center justify-between gap-3 rounded-xl border border-[#006D30]/40 bg-[#A3EFCD]/35 px-4 py-3 text-xs font-bold text-[#006D30]">
          <span className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4 shrink-0" />
            <span>{notice}</span>
          </span>
          <button type="button" onClick={() => setNotice(null)} aria-label="Dismiss">
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {error && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-4 py-3 text-xs font-bold text-[#BA1A1A]">
          <span className="flex items-center gap-2">
            <AlertTriangle className="h-4 w-4 shrink-0" />
            <span>{error}</span>
          </span>
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={retryActiveTab}
              className="inline-flex items-center gap-1 rounded-lg bg-[#BA1A1A] px-3 py-1 text-white"
            >
              <RefreshCw className="h-3.5 w-3.5" />
              <span>Retry</span>
            </button>
            <button type="button" onClick={() => setError(null)} aria-label="Dismiss">
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>
      )}

      {/* =====================================================================
          VIEW 1: REVENUE OVERVIEW
         ===================================================================== */}
      {activeTab === 'matrix' &&
        (overviewLoading && !overviewData ? (
          <WorkspaceSkeleton isDark={isDark} />
        ) : (
          <div className="space-y-6">
            {/* 4-Card Network KPI Strip */}
            <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Network Revenue
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                  {formatPhpCompact(overviewData?.networkRevenue || 0)}
                </p>
                <p className="vco-mono vco-num mt-2 text-[12px] opacity-75">
                  Cash {formatPhpCompact(overviewData?.revenueBreakdown?.cash || 0)} · Digital{' '}
                  {formatPhpCompact(
                    (overviewData?.revenueBreakdown?.gcash_maya || 0) +
                      (overviewData?.revenueBreakdown?.card || 0)
                  )}
                </p>
              </div>

              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  {overviewData?.operatingMarginPct !== null &&
                  overviewData?.operatingMarginPct !== undefined
                    ? 'Operating Margin'
                    : 'Pending PhilHealth ABTP'}
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                  {overviewData?.operatingMarginPct !== null &&
                  overviewData?.operatingMarginPct !== undefined
                    ? `${overviewData.operatingMarginPct}%`
                    : formatPhpCompact(overviewData?.pendingPhilhealthAbtp || 0)}
                </p>
                <p className="vco-mono vco-num mt-2 text-[12px] opacity-75">
                  {overviewData?.netProfit !== null && overviewData?.netProfit !== undefined
                    ? `Net ${formatPhpCompact(overviewData.netProfit)}`
                    : 'Awaiting ABTP claim settlement'}
                </p>
              </div>

              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Patient Visits
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                  {Number(overviewData?.patientVisits || 0).toLocaleString('en-PH')}
                </p>
                <p className="vco-mono vco-num mt-2 text-[12px] opacity-75">
                  {overviewData?.newCasesCount || 0} new · {overviewData?.completedBoosters || 0}{' '}
                  boosters
                </p>
              </div>

              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Avg. Ticket
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                  {formatPhpCompact(overviewData?.avgTicket || 0)}
                </p>
                <p className="vco-mono vco-num mt-2 text-[12px] text-[#1B6B50]">
                  D28 completion {overviewData?.d28CompletionRate || 0}%
                </p>
              </div>
            </div>

            {/* Interactive Branch Performance Strip */}
            <div className={`${cardClass} p-4`}>
              <div className="mb-3 flex items-center justify-between gap-2">
                <h2 className="vco-display text-sm font-bold uppercase tracking-wider opacity-75">
                  Branch Performance Strip ({(overviewData?.scorecard || activeBranchList).length} Clinics)
                </h2>
                <button
                  type="button"
                  onClick={fetchOverview}
                  className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-2.5 py-1 text-xs font-bold hover:bg-[#F5F3F6]"
                >
                  <RefreshCw className={`h-3.5 w-3.5 ${overviewLoading ? 'animate-spin' : ''}`} />
                  <span>Refresh</span>
                </button>
              </div>

              <div className="flex gap-2.5 overflow-x-auto pb-1">
                <button
                  type="button"
                  onClick={() => setSelectedBranchFilter('all')}
                  className={`shrink-0 rounded-lg border px-3.5 py-2.5 text-left vco-transition ${
                    selectedBranchFilter === 'all'
                      ? 'border-[#00142F] bg-[#00142F] text-white'
                      : 'border-[#C4C6CF] bg-[#FAF9FC] hover:border-[#00142F]'
                  }`}
                >
                  <p className="text-xs font-bold">All Branches</p>
                  <p className="vco-mono vco-num mt-0.5 text-[12px] opacity-80">
                    {(overviewData?.scorecard || activeBranchList).length} clinics
                  </p>
                </button>

                {(overviewData?.scorecard || []).map((row) => {
                  const active = selectedBranchFilter === row.branch_id;
                  return (
                    <button
                      key={row.branch_id}
                      type="button"
                      onClick={() => setSelectedBranchFilter(row.branch_id)}
                      className={`min-w-[140px] shrink-0 rounded-lg border px-3.5 py-2.5 text-left vco-transition ${
                        active
                          ? 'border-[#00142F] bg-[#00142F] text-white'
                          : 'border-[#C4C6CF] bg-white hover:border-[#00142F]'
                      }`}
                    >
                      <p className="truncate text-xs font-bold">{row.short_name}</p>
                      <p className="vco-mono vco-num mt-0.5 text-[12px] opacity-80">
                        {formatPhpCompact(row.gross_revenue_php)} · {row.visits}v
                      </p>
                    </button>
                  );
                })}
              </div>
            </div>

            {/* 12-Col Analytics Split */}
            <div className="grid gap-6 lg:grid-cols-12">
              <div className={`${cardClass} p-5 lg:col-span-8`}>
                <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/60 pb-3.5">
                  <div>
                    <h2 className="vco-display text-lg font-bold">
                      8-Week Revenue &amp; Collection Trend
                    </h2>
                    <p className="text-xs opacity-70">
                      Aggregated directly from Supabase billing_transactions &amp; clinical_cases
                    </p>
                  </div>
                  <div className="inline-flex rounded-lg border border-[#C4C6CF] bg-[#F5F3F6] p-0.5">
                    <button
                      type="button"
                      onClick={() => setTrendMode('revenue')}
                      className={`rounded-md px-3 py-1.5 text-xs font-bold ${
                        trendMode === 'revenue' ? 'bg-[#00142F] text-white' : 'opacity-75'
                      }`}
                    >
                      Revenue (₱)
                    </button>
                    <button
                      type="button"
                      onClick={() => setTrendMode('visits')}
                      className={`rounded-md px-3 py-1.5 text-xs font-bold ${
                        trendMode === 'visits' ? 'bg-[#00142F] text-white' : 'opacity-75'
                      }`}
                    >
                      Patient Visits
                    </button>
                  </div>
                </div>

                <div className="mt-6 grid h-52 grid-cols-8 items-end gap-2 px-1">
                  {(() => {
                    const trend = overviewData?.weeklyTrend || [];
                    const maxVal = Math.max(
                      1,
                      ...trend.map((d) =>
                        trendMode === 'revenue' ? Number(d.revenue || 0) : Number(d.visits || 0)
                      )
                    );
                    return trend.map((pt) => {
                      const val =
                        trendMode === 'revenue' ? Number(pt.revenue || 0) : Number(pt.visits || 0);
                      const pct = Math.max(6, Math.round((val / maxVal) * 100));
                      return (
                        <div key={pt.label} className="flex h-full flex-col items-center justify-end gap-1.5">
                          <span className="vco-mono vco-num text-[10px] opacity-75">
                            {trendMode === 'revenue' ? formatPhpCompact(val) : val}
                          </span>
                          <div className="flex h-36 w-full items-end rounded-lg bg-[#F5F3F6] p-1">
                            <div
                              style={{ height: `${pct}%` }}
                              className={`w-full rounded-md vco-transition ${
                                trendMode === 'revenue' ? 'bg-[#00142F]' : 'bg-[#1B6B50]'
                              }`}
                            />
                          </div>
                          <span className="text-[10px] font-bold opacity-75">{pt.label}</span>
                        </div>
                      );
                    });
                  })()}
                </div>
              </div>

              {/* Right 4 Cols: Service Mix + Clickable Alert Card */}
              <div className="space-y-4 lg:col-span-4">
                <div className={`${cardClass} p-5`}>
                  <h2 className="vco-display text-lg font-bold">Clinical Service Mix</h2>
                  <p className="text-xs opacity-70">Live service category breakdown</p>
                  <div className="mt-4 space-y-3">
                    {(() => {
                      const mix = overviewData?.serviceMix || {};
                      const items = [
                        { label: 'Anti-Rabies PEP', count: Number(mix.pep || 0), color: 'bg-[#00142F]' },
                        { label: 'ERIG / HRIG Shots', count: Number(mix.erig_hrig || 0), color: 'bg-[#1B6B50]' },
                        { label: 'Tetanus & Wound Care', count: Number(mix.tetanus || 0), color: 'bg-[#118AB2]' },
                        { label: 'Boosters & PrEP', count: Number(mix.boosters_prep || 0), color: 'bg-[#904D00]' },
                      ];
                      const total = Math.max(1, items.reduce((s, i) => s + i.count, 0));
                      return items.map((item) => {
                        const pct = Math.round((item.count / total) * 100);
                        return (
                          <div key={item.label} className="space-y-1">
                            <div className="flex items-center justify-between text-xs font-bold">
                              <span>{item.label}</span>
                              <span className="vco-mono vco-num">
                                {item.count} ({pct}%)
                              </span>
                            </div>
                            <div className="h-2 w-full overflow-hidden rounded-full bg-[#F5F3F6]">
                              <div
                                style={{ width: `${pct}%` }}
                                className={`h-full rounded-full ${item.color}`}
                              />
                            </div>
                          </div>
                        );
                      });
                    })()}
                  </div>
                </div>

                <button
                  type="button"
                  onClick={() => setSearchParams?.({ tab: 'inventory' })}
                  className={`w-full rounded-xl border p-4 text-left vco-transition hover:opacity-90 ${
                    (overviewData?.alerts || []).length > 0
                      ? 'border-[#BA1A1A]/50 bg-[#BA1A1A]/5'
                      : 'border-[#1B6B50]/40 bg-[#A3EFCD]/25'
                  }`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="text-xs font-bold uppercase tracking-wider">
                        {(overviewData?.alerts || []).length > 0
                          ? `${overviewData.alerts.length} Active Stock / Cold-Chain Alert(s)`
                          : 'All Safety Buffers Healthy'}
                      </p>
                      <p className="mt-1 text-xs opacity-85">
                        {(overviewData?.alerts || []).length > 0
                          ? `${overviewData.alerts[0].branch_name}: ${overviewData.alerts[0].message} Click to open Vaccine & Stock →`
                          : 'Click to inspect Vaccine & Stock matrix and cold-chain logs →'}
                      </p>
                    </div>
                    <AlertTriangle
                      className={`h-5 w-5 shrink-0 ${
                        (overviewData?.alerts || []).length > 0
                          ? 'text-[#BA1A1A]'
                          : 'text-[#006D30]'
                      }`}
                    />
                  </div>
                </button>
              </div>
            </div>

            {/* Branch P&L & Operations Ledger */}
            <div className={`${cardClass} overflow-hidden`}>
              <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/70 px-5 py-4">
                <div>
                  <h2 className="vco-display text-lg font-bold">
                    Branch P&amp;L &amp; Operations Ledger
                  </h2>
                  <p className="text-xs opacity-70">
                    Click any branch row to open the live Branch Detail Drawer (transactions, cold-chain, stock, staff).
                  </p>
                </div>
                <button
                  type="button"
                  onClick={handleExportRevenueCsv}
                  className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold hover:bg-[#F5F3F6]"
                >
                  <Download className="h-3.5 w-3.5" />
                  <span>Export CSV report</span>
                </button>
              </div>

              <div className="overflow-x-auto">
                <table className="w-full min-w-[760px] text-left text-sm">
                  <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                    <tr>
                      <th className="px-5 py-3">Branch &amp; Lead</th>
                      <th className="px-4 py-3 text-right">Gross Revenue</th>
                      <th className="px-4 py-3 text-right">Net Margin</th>
                      <th className="px-4 py-3 text-right">Visits</th>
                      <th className="px-4 py-3 text-right">Avg. Ticket</th>
                      <th className="px-4 py-3 text-right">PVRV / ERIG</th>
                      <th className="px-5 py-3 text-right">Status</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#C4C6CF]/50">
                    {(overviewData?.scorecard || [])
                      .filter(
                        (r) => selectedBranchFilter === 'all' || r.branch_id === selectedBranchFilter
                      )
                      .map((row) => (
                        <tr
                          key={row.branch_id}
                          onClick={() => openBranchLedgerDrawer(row.branch_id)}
                          className="cursor-pointer vco-transition hover:bg-[#F5F3F6]/75"
                        >
                          <td className="px-5 py-3.5">
                            <p className="font-bold">{row.short_name}</p>
                            <p className="text-xs opacity-70">{row.lead_name}</p>
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right font-medium">
                            {formatPhpExact(row.gross_revenue_php)}
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">
                            {row.net_margin_pct !== null ? `${row.net_margin_pct}%` : '—'}
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">{row.visits}</td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">
                            {formatPhpCompact(row.avg_ticket_php)}
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">
                            {row.pvrv_vials} / {row.erig_vials}
                          </td>
                          <td className="px-5 py-3.5 text-right">
                            <span
                              className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                                row.temp_breach || row.is_low_stock
                                  ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                                  : row.status === 'Active'
                                    ? 'bg-[#A3EFCD] text-[#006D30]'
                                    : 'bg-[#F5F3F6] text-[#00142F]'
                              }`}
                            >
                              {row.status}
                            </span>
                          </td>
                        </tr>
                      ))}
                    {(overviewData?.scorecard || []).length === 0 && (
                      <tr>
                        <td colSpan={7} className="px-5 py-8 text-center text-xs opacity-70">
                          No active branches found in Supabase.
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        ))}

      {/* =====================================================================
          VIEW 2: VACCINE & STOCK
         ===================================================================== */}
      {activeTab === 'inventory' &&
        (inventoryLoading && !inventoryData ? (
          <WorkspaceSkeleton isDark={isDark} />
        ) : (
          <div className="space-y-6">
            {/* 4-Card Cold-Chain KPI Strip */}
            <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Stock Valuation
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {formatPhpCompact(inventoryData?.kpis?.stockValuation || 0)}
                </p>
                <p className="vco-mono mt-2 text-xs opacity-70">
                  Wastage {inventoryData?.kpis?.wastageRatePct || 0}%
                </p>
              </div>
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  PVRV Vials
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {inventoryData?.kpis?.pvrvVials || 0}
                </p>
                <p className="vco-mono mt-2 text-xs text-[#1B6B50]">FEFO tracked</p>
              </div>
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  ERIG / HRIG Vials
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {inventoryData?.kpis?.erigVials || 0}
                </p>
                <p className="vco-mono mt-2 text-xs text-[#904D00]">
                  {inventoryData?.kpis?.lowStockBranches || 0} low-stock branch(es)
                </p>
              </div>
              <div
                className={`${cardClass} p-5 ${
                  inventoryData?.kpis?.anyTempBreach ? 'border-[#BA1A1A]' : ''
                }`}
              >
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Cold-Chain Temp
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {inventoryData?.kpis?.latestTempC !== null &&
                  inventoryData?.kpis?.latestTempC !== undefined
                    ? `${inventoryData.kpis.latestTempC}°C`
                    : '—'}
                </p>
                <p
                  className={`vco-mono mt-2 text-xs ${
                    inventoryData?.kpis?.anyTempBreach ? 'text-[#BA1A1A]' : 'text-[#006D30]'
                  }`}
                >
                  {inventoryData?.kpis?.anyTempBreach
                    ? 'Temperature breach detected'
                    : 'Target 2.0°C–8.0°C'}
                </p>
              </div>
            </div>

            {/* 12-Column Stock Matrix & Transfer Dispatch Split */}
            <div className="grid gap-6 lg:grid-cols-12">
              <div className="space-y-5 lg:col-span-8">
                {/* Auto-Rebalance Suggestion Banner */}
                {(inventoryData?.rebalanceSuggestions || []).length > 0 && (
                  <div className="space-y-2.5 rounded-xl border border-[#904D00]/40 bg-[#904D00]/5 p-4">
                    <p className="text-xs font-bold uppercase tracking-wider text-[#904D00]">
                      Automated Inter-Branch Rebalance Suggestions
                    </p>
                    {inventoryData.rebalanceSuggestions.map((rec) => (
                      <div
                        key={rec.id}
                        className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-[#C4C6CF] bg-white p-3"
                      >
                        <div className="text-xs">
                          <p className="font-bold">
                            {rec.from_branch_name} → {rec.to_branch_name} ({rec.recommended_vials}{' '}
                            vials {rec.vaccine_name})
                          </p>
                          <p className="vco-mono opacity-75">
                            Lot {rec.lot_number} · {rec.rationale}
                          </p>
                        </div>
                        <button
                          type="button"
                          onClick={() => {
                            setDispatchForm({
                              from_branch_id: rec.from_branch_id,
                              to_branch_id: rec.to_branch_id,
                              vaccine_name: rec.vaccine_name,
                              lot_number: rec.lot_number,
                              quantity_vials: rec.recommended_vials,
                              notes: rec.rationale,
                            });
                            dispatchFormRef.current?.scrollIntoView({ behavior: 'smooth' });
                          }}
                          className="rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
                        >
                          Load into transfer
                        </button>
                      </div>
                    ))}
                  </div>
                )}

                <div className={`${cardClass} overflow-hidden`}>
                  <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
                    <h2 className="vco-display text-lg font-bold">
                      Branch Vaccine Stock Matrix
                    </h2>
                  </div>
                  <div className="overflow-x-auto">
                    <table className="w-full min-w-[640px] text-left text-sm">
                      <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                        <tr>
                          <th className="px-5 py-3">Branch</th>
                          <th className="px-3 py-3 text-right">PVRV</th>
                          <th className="px-3 py-3 text-right">ERIG</th>
                          <th className="px-3 py-3 text-right">Tetanus</th>
                          <th className="px-3 py-3">Next Expiry</th>
                          <th className="px-3 py-3 text-right">14d Burn / Days Left</th>
                          <th className="px-5 py-3 text-right">Status</th>
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-[#C4C6CF]/50">
                        {(inventoryData?.matrix || []).map((row) => (
                          <tr key={row.branch_id}>
                            <td className="px-5 py-3 font-bold">{row.short_name}</td>
                            <td className="vco-mono vco-num px-3 py-3 text-right">{row.pvrv_vials}</td>
                            <td className="vco-mono vco-num px-3 py-3 text-right">{row.erig_vials}</td>
                            <td className="vco-mono vco-num px-3 py-3 text-right">{row.tetanus_vials}</td>
                            <td className="vco-mono px-3 py-3 text-xs">{row.next_expiry}</td>
                            <td className="vco-mono vco-num px-3 py-3 text-right text-xs">
                              {row.burn_14d_doses}d · {row.days_left !== null ? `${row.days_left}d left` : '—'}
                            </td>
                            <td className="px-5 py-3 text-right">
                              <span
                                className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                                  row.is_low_stock
                                    ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                                    : 'bg-[#A3EFCD] text-[#006D30]'
                                }`}
                              >
                                {row.status}
                              </span>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </div>
              </div>

              {/* Right 4 Cols: Dispatch Stock Transfer Form */}
              <div ref={dispatchFormRef} className={`${cardClass} p-5 lg:col-span-4`}>
                <div className="flex items-center gap-2 border-b border-[#C4C6CF]/70 pb-3">
                  <ArrowRightLeft className="h-4 w-4 text-[#1B6B50]" />
                  <h2 className="vco-display text-lg font-bold">Dispatch Stock Transfer</h2>
                </div>
                <form onSubmit={handleDispatchTransfer} className="mt-4 space-y-3.5">
                  <div>
                    <label className="mb-1 block text-xs font-bold">From Branch</label>
                    <select
                      value={dispatchForm.from_branch_id}
                      onChange={(e) =>
                        setDispatchForm((p) => ({ ...p, from_branch_id: e.target.value }))
                      }
                      className={inputClass}
                    >
                      {activeBranchList.map((b) => (
                        <option key={b.id} value={b.id}>
                          {b.short_name || b.shortName}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">To Branch</label>
                    <select
                      value={dispatchForm.to_branch_id}
                      onChange={(e) =>
                        setDispatchForm((p) => ({ ...p, to_branch_id: e.target.value }))
                      }
                      className={inputClass}
                    >
                      {activeBranchList.map((b) => (
                        <option key={b.id} value={b.id}>
                          {b.short_name || b.shortName}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Biologic / Vaccine</label>
                    <input
                      type="text"
                      required
                      value={dispatchForm.vaccine_name}
                      onChange={(e) =>
                        setDispatchForm((p) => ({ ...p, vaccine_name: e.target.value }))
                      }
                      className={inputClass}
                    />
                  </div>
                  <div className="grid grid-cols-2 gap-3">
                    <div>
                      <label className="mb-1 block text-xs font-bold">Lot #</label>
                      <input
                        type="text"
                        placeholder="Optional FEFO"
                        value={dispatchForm.lot_number}
                        onChange={(e) =>
                          setDispatchForm((p) => ({ ...p, lot_number: e.target.value }))
                        }
                        className={`${inputClass} vco-mono`}
                      />
                    </div>
                    <div>
                      <label className="mb-1 block text-xs font-bold">Quantity</label>
                      <input
                        type="number"
                        min={1}
                        required
                        value={dispatchForm.quantity_vials}
                        onChange={(e) =>
                          setDispatchForm((p) => ({ ...p, quantity_vials: e.target.value }))
                        }
                        className={`${inputClass} vco-mono vco-num`}
                      />
                    </div>
                  </div>
                  <button
                    type="submit"
                    disabled={dispatching}
                    className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2.5 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
                  >
                    <Syringe className="h-4 w-4" />
                    <span>{dispatching ? 'Dispatching...' : 'Dispatch transfer'}</span>
                  </button>
                </form>
              </div>
            </div>

            {/* Recent Inter-Branch Transfers Ledger with Mark Received */}
            <div className={`${cardClass} overflow-hidden`}>
              <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
                <h2 className="vco-display text-lg font-bold">
                  Recent Inter-Branch Transfers Ledger
                </h2>
              </div>
              <div className="overflow-x-auto">
                <table className="w-full min-w-[680px] text-left text-sm">
                  <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                    <tr>
                      <th className="px-5 py-3">Transfer ID</th>
                      <th className="px-4 py-3">Route</th>
                      <th className="px-4 py-3">Item &amp; Qty</th>
                      <th className="px-4 py-3">Dispatched</th>
                      <th className="px-5 py-3 text-right">Status / Action</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#C4C6CF]/50">
                    {(inventoryData?.transfers || []).length === 0 ? (
                      <tr>
                        <td colSpan={5} className="px-5 py-8 text-center text-xs opacity-70">
                          No stock transfers recorded in public.stock_transfers yet.
                        </td>
                      </tr>
                    ) : (
                      inventoryData.transfers.map((tr) => (
                        <tr key={tr.id}>
                          <td className="vco-mono px-5 py-3 text-xs">{String(tr.id).slice(0, 8)}</td>
                          <td className="px-4 py-3 font-bold">
                            {tr.from_branch_id} → {tr.to_branch_id}
                          </td>
                          <td className="vco-mono px-4 py-3 text-xs">
                            {tr.vaccine_name} ({tr.lot_number}) · {tr.quantity_vials} vials
                          </td>
                          <td className="vco-mono px-4 py-3 text-xs">
                            {formatDateTime(tr.dispatched_at)}
                          </td>
                          <td className="px-5 py-3 text-right">
                            {tr.status === 'in_transit' ? (
                              <button
                                type="button"
                                disabled={receivingId === tr.id}
                                onClick={() => handleMarkTransferReceived(tr.id)}
                                className="rounded-lg bg-[#1B6B50] px-3 py-1 text-xs font-bold text-white disabled:opacity-50"
                              >
                                {receivingId === tr.id ? 'Updating...' : 'Mark received'}
                              </button>
                            ) : (
                              <span className="rounded-full bg-[#A3EFCD] px-2.5 py-0.5 text-[11px] font-bold text-[#006D30]">
                                {tr.status}
                              </span>
                            )}
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        ))}

      {/* =====================================================================
          VIEW 3: STAFF & ROLES
         ===================================================================== */}
      {activeTab === 'staff' &&
        (staffLoading && !staffData ? (
          <WorkspaceSkeleton isDark={isDark} />
        ) : (
          <div className="space-y-6">
            <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">Active Staff</p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {staffData?.kpis?.activeStaff || 0}
                </p>
              </div>
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  Role Distribution
                </p>
                <p className="vco-display vco-num mt-2 text-lg font-bold">
                  {staffData?.kpis?.adminsCount || 0}A · {staffData?.kpis?.doctorsCount || 0}D ·{' '}
                  {staffData?.kpis?.nursesCount || 0}N
                </p>
                <p className="text-xs opacity-70">Admins · Doctors · Nurses</p>
              </div>
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  PRC Compliance
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {staffData?.kpis?.prcCompliancePct || 0}%
                </p>
              </div>
              <div className={`${cardClass} p-5`}>
                <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                  30d Cases / Nurse
                </p>
                <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                  {staffData?.kpis?.casesPerNurse || 0}
                </p>
              </div>
            </div>

            <div className={`${cardClass} flex flex-wrap items-center justify-between gap-3 p-4`}>
              <div className="flex flex-wrap gap-1.5">
                <button
                  type="button"
                  onClick={() => setStaffBranchFilter('all')}
                  className={`rounded-lg px-3 py-1.5 text-xs font-bold ${
                    staffBranchFilter === 'all' ? 'bg-[#00142F] text-white' : 'bg-[#F5F3F6]'
                  }`}
                >
                  All Branches
                </button>
                {activeBranchList.map((b) => (
                  <button
                    key={b.id}
                    type="button"
                    onClick={() => setStaffBranchFilter(b.id)}
                    className={`rounded-lg px-3 py-1.5 text-xs font-bold ${
                      staffBranchFilter === b.id ? 'bg-[#00142F] text-white' : 'bg-[#F5F3F6]'
                    }`}
                  >
                    {b.short_name || b.shortName}
                  </button>
                ))}
              </div>
              <div className="flex items-center gap-2">
                <select
                  value={staffRoleFilter}
                  onChange={(e) => setStaffRoleFilter(e.target.value)}
                  className="rounded-lg border border-[#C4C6CF] bg-white px-3 py-1.5 text-xs font-bold text-[#00142F]"
                >
                  <option value="all">All Roles</option>
                  <option value="doctor">Doctor</option>
                  <option value="nurse">Nurse</option>
                  <option value="admin">Admin</option>
                </select>
                <button
                  type="button"
                  data-testid="add-staff-member-btn"
                  onClick={() => {
                    setEditingStaff(null);
                    setShowTempPassword(false);
                    setStaffForm({
                      full_name: '',
                      email: '',
                      password: '',
                      role: 'nurse',
                      branch_id: activeBranchList[0]?.id || 'sta-maria',
                      prc_license_number: '',
                      prc_expiry_date: '2028-06-30',
                      is_active: true,
                    });
                    setStaffModalOpen(true);
                  }}
                  className="inline-flex items-center gap-1.5 rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
                >
                  <Plus className="h-3.5 w-3.5" />
                  <span>Add staff member</span>
                </button>
              </div>
            </div>

            <div className={`${cardClass} overflow-hidden`}>
              <div className="overflow-x-auto">
                <table className="w-full min-w-[780px] text-left text-sm">
                  <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                    <tr>
                      <th className="px-5 py-3">Member &amp; PRC ID</th>
                      <th className="px-4 py-3">Role</th>
                      <th className="px-4 py-3">Assigned Branch</th>
                      <th className="px-4 py-3">PRC Expiry</th>
                      <th className="px-4 py-3 text-right">30d Cases</th>
                      <th className="px-4 py-3">Status</th>
                      <th className="px-5 py-3 text-right">Action</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-[#C4C6CF]/50">
                    {filteredStaff.length === 0 ? (
                      <tr>
                        <td colSpan={7} className="px-5 py-8 text-center text-xs opacity-70">
                          No staff profiles match the selected filter.
                        </td>
                      </tr>
                    ) : (
                      filteredStaff.map((staff) => (
                        <tr key={staff.id}>
                          <td className="px-5 py-3.5">
                            <p className="font-bold">{staff.full_name || staff.email}</p>
                            <p className="vco-mono text-[12px] opacity-70">
                              {staff.prc_license_number || staff.id?.slice(0, 8)}
                            </p>
                          </td>
                          <td className="px-4 py-3.5 text-xs font-bold">
                            {roleDisplayLabel(staff.role)}
                          </td>
                          <td className="px-4 py-3.5 text-xs">{staff.branch_name}</td>
                          <td className="px-4 py-3.5">
                            <span
                              className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                                staff.prc_status === 'expired'
                                  ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                                  : staff.prc_status === 'expiring_soon'
                                    ? 'bg-[#904D00]/15 text-[#904D00]'
                                    : staff.prc_status === 'active'
                                      ? 'bg-[#A3EFCD] text-[#006D30]'
                                      : 'bg-[#F5F3F6] text-[#00142F]'
                              }`}
                            >
                              {staff.prc_expiry_date || staff.prc_status}
                            </span>
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">
                            {staff.cases_30d || 0}
                          </td>
                          <td className="px-4 py-3.5">
                            <span
                              className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                                staff.is_active === false
                                  ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                                  : 'bg-[#A3EFCD] text-[#006D30]'
                              }`}
                            >
                              {staff.is_active === false ? 'Inactive' : 'Active'}
                            </span>
                          </td>
                          <td className="px-5 py-3.5 text-right">
                            <button
                              type="button"
                              onClick={() => {
                                setEditingStaff(staff);
                                setStaffForm({
                                  full_name: staff.full_name || '',
                                  email: staff.email || '',
                                  password: '',
                                  role: staff.role || 'nurse',
                                  branch_id: staff.branch_id || activeBranchList[0]?.id || 'sta-maria',
                                  prc_license_number: staff.prc_license_number || '',
                                  prc_expiry_date: staff.prc_expiry_date || '',
                                  is_active: staff.is_active !== false,
                                });
                                setStaffModalOpen(true);
                              }}
                              className="inline-flex items-center gap-1 rounded-lg border border-[#C4C6CF] px-2.5 py-1 text-xs font-bold hover:bg-[#F5F3F6]"
                            >
                              <Edit3 className="h-3.5 w-3.5" />
                              <span>Manage</span>
                            </button>
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        ))}

      {/* =====================================================================
          VIEW 4: BRANCH SETTINGS + PUBLIC WEBSITE CONTENT CMS
         ===================================================================== */}
      {activeTab === 'branch_settings' && (
        <div className="space-y-6">
          <div className={`${cardClass} p-4`}>
            <div className="mb-2.5 flex flex-wrap items-center justify-between gap-2">
              <p className="text-xs font-bold uppercase tracking-wider opacity-70">
                Select Branch ({activeBranchList.length} Clinics)
              </p>
              <button
                type="button"
                onClick={() => setAddBranchModalOpen(true)}
                className="inline-flex items-center gap-1.5 rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
              >
                <Plus className="h-3.5 w-3.5" />
                <span>Add new branch</span>
              </button>
            </div>
            <div className="flex flex-wrap gap-2">
              {activeBranchList.map((b) => (
                <button
                  key={b.id}
                  type="button"
                  onClick={() => setSettingsBranchId(b.id)}
                  className={`rounded-lg border px-3.5 py-2 text-xs font-bold vco-transition ${
                    settingsBranchId === b.id
                      ? 'border-[#00142F] bg-[#00142F] text-white'
                      : 'border-[#C4C6CF] bg-white hover:border-[#00142F]'
                  }`}
                >
                  {b.short_name || b.shortName}
                </button>
              ))}
            </div>
          </div>

          <div className="grid gap-6 lg:grid-cols-12">
            {/* Left 7 Cols */}
            <div className="space-y-6 lg:col-span-7">
              <div className={`${cardClass} p-5 space-y-4`}>
                <div className="flex items-center justify-between gap-2 border-b border-[#C4C6CF]/70 pb-3">
                  <h2 className="vco-display text-lg font-bold">Clinic Profile &amp; Hours</h2>
                  <button
                    type="button"
                    onClick={handleDeleteCurrentBranch}
                    className="inline-flex items-center gap-1 rounded-lg border border-[#BA1A1A]/40 px-2.5 py-1 text-xs font-bold text-[#BA1A1A] hover:bg-[#BA1A1A]/10"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                    <span>Delete branch</span>
                  </button>
                </div>
                <div className="grid gap-3 sm:grid-cols-2">
                  <div>
                    <label className="mb-1 block text-xs font-bold">Branch Name</label>
                    <input
                      type="text"
                      value={branchProfileForm.name}
                      onChange={(e) => setBranchProfileForm((p) => ({ ...p, name: e.target.value }))}
                      className={inputClass}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Short Name</label>
                    <input
                      type="text"
                      value={branchProfileForm.short_name}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, short_name: e.target.value }))
                      }
                      className={inputClass}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Area / Municipality</label>
                    <input
                      type="text"
                      value={branchProfileForm.area}
                      onChange={(e) => setBranchProfileForm((p) => ({ ...p, area: e.target.value }))}
                      className={inputClass}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Branch Code</label>
                    <input
                      type="text"
                      value={branchProfileForm.branch_code}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, branch_code: e.target.value }))
                      }
                      className={`${inputClass} vco-mono`}
                    />
                  </div>
                  <div className="sm:col-span-2">
                    <label className="mb-1 block text-xs font-bold">Address</label>
                    <input
                      type="text"
                      value={branchProfileForm.address}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, address: e.target.value }))
                      }
                      className={inputClass}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Phone</label>
                    <input
                      type="text"
                      value={branchProfileForm.phone}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, phone: e.target.value }))
                      }
                      className={`${inputClass} vco-mono`}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Hours</label>
                    <input
                      type="text"
                      value={branchProfileForm.hours}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, hours: e.target.value }))
                      }
                      className={inputClass}
                    />
                  </div>
                  <div className="sm:col-span-2">
                    <label className="mb-1 block text-xs font-bold">Google Maps Query</label>
                    <input
                      type="text"
                      value={branchProfileForm.maps_query}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, maps_query: e.target.value }))
                      }
                      className={inputClass}
                    />
                  </div>
                </div>
              </div>

              <div className={`${cardClass} p-5 space-y-4`}>
                <h2 className="vco-display border-b border-[#C4C6CF]/70 pb-3 text-lg font-bold">
                  Vaccine &amp; Service Pricing (₱)
                </h2>
                <div className="grid gap-3 sm:grid-cols-2">
                  {[
                    { key: 'pvrv_dose', label: 'Anti-Rabies PVRV (₱)' },
                    { key: 'erig_200iu', label: 'ERIG 200 IU/mL (₱)' },
                    { key: 'tetanus_wash', label: 'Tetanus Toxoid & Wash (₱)' },
                    { key: 'day28_pep_package', label: 'Day-28 Full PEP Package (₱)' },
                  ].map(({ key, label }) => (
                    <div key={key}>
                      <label className="mb-1 block text-xs font-bold">{label}</label>
                      <input
                        type="number"
                        min={0}
                        value={branchProfileForm.pricing[key]}
                        onChange={(e) =>
                          setBranchProfileForm((p) => ({
                            ...p,
                            pricing: { ...p.pricing, [key]: e.target.value },
                          }))
                        }
                        className={`${inputClass} vco-mono vco-num`}
                      />
                    </div>
                  ))}
                </div>
              </div>
            </div>

            {/* Right 5 Cols */}
            <div className="space-y-6 lg:col-span-5">
              <div className={`${cardClass} p-5 space-y-3`}>
                <h2 className="vco-display border-b border-[#C4C6CF]/70 pb-3 text-lg font-bold">
                  POS &amp; HMO Channels
                </h2>
                {[
                  { key: 'cash_gcash_qr', label: 'Cash & GCash QR' },
                  { key: 'maya_card_terminal', label: 'Maya & Card Terminal' },
                  { key: 'hmo_billing', label: 'HMO Billing' },
                  { key: 'philhealth_abtp', label: 'PhilHealth ABTP Package' },
                ].map(({ key, label }) => {
                  const enabled = Boolean(branchProfileForm.pos_channels[key]);
                  return (
                    <button
                      key={key}
                      type="button"
                      role="switch"
                      aria-checked={enabled}
                      onClick={() =>
                        setBranchProfileForm((p) => ({
                          ...p,
                          pos_channels: { ...p.pos_channels, [key]: !enabled },
                        }))
                      }
                      className="flex w-full items-center justify-between rounded-lg border border-[#C4C6CF] bg-[#F5F3F6] px-3.5 py-2.5 text-xs font-bold"
                    >
                      <span>{label}</span>
                      <span
                        className={`rounded-full px-2.5 py-0.5 text-[10px] font-bold uppercase ${
                          enabled ? 'bg-[#006D30] text-white' : 'bg-[#C4C6CF] text-[#00142F]'
                        }`}
                      >
                        {enabled ? 'ON' : 'OFF'}
                      </span>
                    </button>
                  );
                })}
              </div>

              <div className={`${cardClass} p-5 space-y-4`}>
                <h2 className="vco-display border-b border-[#C4C6CF]/70 pb-3 text-lg font-bold">
                  Owner Alert Thresholds
                </h2>
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="mb-1 block text-xs font-bold">Low ERIG Buffer</label>
                    <input
                      type="number"
                      min={1}
                      value={branchProfileForm.alert_thresholds.low_erig_buffer}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({
                          ...p,
                          alert_thresholds: {
                            ...p.alert_thresholds,
                            low_erig_buffer: e.target.value,
                          },
                        }))
                      }
                      className={`${inputClass} vco-mono vco-num`}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Low PVRV Buffer</label>
                    <input
                      type="number"
                      min={1}
                      value={branchProfileForm.alert_thresholds.low_pvrv_buffer}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({
                          ...p,
                          alert_thresholds: {
                            ...p.alert_thresholds,
                            low_pvrv_buffer: e.target.value,
                          },
                        }))
                      }
                      className={`${inputClass} vco-mono vco-num`}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Cold-Chain Min (°C)</label>
                    <input
                      type="number"
                      step="0.1"
                      value={branchProfileForm.alert_thresholds.cold_chain_min_c}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({
                          ...p,
                          alert_thresholds: {
                            ...p.alert_thresholds,
                            cold_chain_min_c: e.target.value,
                          },
                        }))
                      }
                      className={`${inputClass} vco-mono vco-num`}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Cold-Chain Max (°C)</label>
                    <input
                      type="number"
                      step="0.1"
                      value={branchProfileForm.alert_thresholds.cold_chain_max_c}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({
                          ...p,
                          alert_thresholds: {
                            ...p.alert_thresholds,
                            cold_chain_max_c: e.target.value,
                          },
                        }))
                      }
                      className={`${inputClass} vco-mono vco-num`}
                    />
                  </div>
                </div>
                <button
                  type="button"
                  disabled={branchSettingsSaving}
                  onClick={handleSaveBranchSettings}
                  className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2.5 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
                >
                  {branchSettingsSaving ? (
                    <RefreshCw className="h-4 w-4 animate-spin" />
                  ) : (
                    <Save className="h-4 w-4" />
                  )}
                  <span>{branchSettingsSaving ? 'Saving...' : 'Save branch settings'}</span>
                </button>
              </div>
            </div>
          </div>

          <AdminSiteContentManager isDark={isDark} />
        </div>
      )}

      {/* =====================================================================
          VIEW 6: PARTNER REQUESTS (APPROVAL & GMAIL CREDENTIALS DELIVERY)
         ===================================================================== */}
      {activeTab === 'partner_requests' && (
        <div className="space-y-5">
          <div className={`${cardClass} flex flex-wrap items-center justify-between gap-3 p-4`}>
            <div className="flex flex-wrap gap-1.5">
              {[
                { id: 'pending', label: 'Pending' },
                { id: 'approved', label: 'Approved' },
                { id: 'rejected', label: 'Rejected' },
                { id: 'all', label: 'All' },
              ].map(({ id, label }) => (
                <button
                  key={id}
                  type="button"
                  onClick={() => setPartnerReqFilter(id)}
                  className={`rounded-lg px-3.5 py-1.5 text-xs font-bold vco-transition ${
                    partnerReqFilter === id ? 'bg-[#00142F] text-white' : 'bg-[#F5F3F6]'
                  }`}
                >
                  {label}
                </button>
              ))}
            </div>
            <button
              type="button"
              onClick={fetchPartnerRequests}
              className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold hover:bg-[#F5F3F6]"
            >
              <RefreshCw className={`h-3.5 w-3.5 ${partnerReqLoading ? 'animate-spin' : ''}`} />
              <span>Refresh</span>
            </button>
          </div>

          <div className={`${cardClass} overflow-hidden`}>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[880px] text-left text-sm">
                <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                  <tr>
                    <th className="px-5 py-3">Applicant &amp; Gmail</th>
                    <th className="px-4 py-3">Type</th>
                    <th className="px-4 py-3">Branch / Area</th>
                    <th className="px-4 py-3">PRC License</th>
                    <th className="px-4 py-3">Message</th>
                    <th className="px-4 py-3">Submitted</th>
                    <th className="px-5 py-3 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#C4C6CF]/50">
                  {partnerRequests.length === 0 ? (
                    <tr>
                      <td colSpan={7} className="px-5 py-8 text-center text-xs opacity-70">
                        {partnerReqLoading
                          ? 'Loading partner requests...'
                          : `No ${partnerReqFilter} partner applications found.`}
                      </td>
                    </tr>
                  ) : (
                    partnerRequests.map((app) => (
                      <tr key={app.id}>
                        <td className="px-5 py-3.5">
                          <p className="font-bold">{app.full_name}</p>
                          <p className="vco-mono text-xs opacity-75">{app.gmail}</p>
                          <p className="vco-mono text-[11px] opacity-65">{app.phone}</p>
                        </td>
                        <td className="px-4 py-3.5">
                          <span className="rounded-full bg-[#00142F]/10 px-2.5 py-0.5 text-[11px] font-bold uppercase text-[#00142F]">
                            {app.partner_type}
                          </span>
                        </td>
                        <td className="px-4 py-3.5 text-xs">
                          {app.preferred_branch_name || app.proposed_location || 'Any Branch'}
                        </td>
                        <td className="vco-mono px-4 py-3.5 text-xs">
                          {app.prc_license_number || '—'}
                        </td>
                        <td className="max-w-[220px] truncate px-4 py-3.5 text-xs opacity-80" title={app.message || ''}>
                          {app.message || '—'}
                        </td>
                        <td className="vco-mono px-4 py-3.5 text-xs">
                          {formatDateTime(app.created_at)}
                        </td>
                        <td className="px-5 py-3.5 text-right">
                          {app.status === 'pending' ? (
                            <div className="inline-flex items-center gap-1.5">
                              <button
                                type="button"
                                onClick={() => openApproveModal(app)}
                                className="rounded-lg bg-[#1B6B50] px-3 py-1.5 text-xs font-bold text-white hover:opacity-90"
                              >
                                Approve &amp; Create Account
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  setRejectingApp(app);
                                  setRejectNotes('');
                                }}
                                className="rounded-lg border border-[#BA1A1A]/40 px-2.5 py-1.5 text-xs font-bold text-[#BA1A1A] hover:bg-[#BA1A1A]/10"
                              >
                                Reject
                              </button>
                            </div>
                          ) : (
                            <span
                              className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                                app.status === 'approved'
                                  ? 'bg-[#A3EFCD] text-[#006D30]'
                                  : 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                              }`}
                            >
                              {app.status}
                            </span>
                          )}
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* =====================================================================
          VIEW 5: AUDIT LOG
         ===================================================================== */}
      {activeTab === 'audit' && (
        <div className={`${cardClass} overflow-hidden`}>
          <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/70 px-5 py-4">
            <div>
              <h2 className="vco-display text-lg font-bold">Immutable Audit Log</h2>
              <p className="text-xs opacity-70">
                Append-only financial, stock transfer, staff, and CMS audit trail
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-2">
              <div className="relative">
                <Search className="pointer-events-none absolute left-2.5 top-1/2 h-3.5 w-3.5 -translate-y-1/2 opacity-60" />
                <input
                  type="text"
                  placeholder="Search keyword..."
                  value={auditSearch}
                  onChange={(e) => setAuditSearch(e.target.value)}
                  className="rounded-lg border border-[#C4C6CF] bg-white py-1.5 pl-8 pr-3 text-xs text-[#00142F]"
                />
              </div>
              <select
                value={auditBranchFilter}
                onChange={(e) => setAuditBranchFilter(e.target.value)}
                className="rounded-lg border border-[#C4C6CF] bg-white px-2.5 py-1.5 text-xs font-bold text-[#00142F]"
              >
                <option value="all">All Branches</option>
                {activeBranchList.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.short_name || b.shortName}
                  </option>
                ))}
              </select>
              <select
                value={auditActionFilter}
                onChange={(e) => setAuditActionFilter(e.target.value)}
                className="rounded-lg border border-[#C4C6CF] bg-white px-2.5 py-1.5 text-xs font-bold text-[#00142F]"
              >
                <option value="ALL">All Actions</option>
                <option value="STOCK">Stock Transfers</option>
                <option value="STAFF">Staff Changes</option>
                <option value="BRANCH">Branch Changes</option>
                <option value="SITE">CMS / Settings</option>
              </select>
              <button
                type="button"
                onClick={fetchAuditLogs}
                className="inline-flex items-center gap-1 rounded-lg border border-[#C4C6CF] px-2.5 py-1.5 text-xs font-bold"
              >
                <RefreshCw className={`h-3.5 w-3.5 ${auditLoading ? 'animate-spin' : ''}`} />
                <span>Refresh</span>
              </button>
              <button
                type="button"
                onClick={handleExportAuditCsv}
                className="inline-flex items-center gap-1 rounded-lg bg-[#00142F] px-3 py-1.5 text-xs font-bold text-white"
              >
                <Download className="h-3.5 w-3.5" />
                <span>Export CSV report</span>
              </button>
            </div>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full min-w-[780px] text-left text-sm">
              <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                <tr>
                  <th className="px-5 py-3">Timestamp</th>
                  <th className="px-4 py-3">Branch</th>
                  <th className="px-4 py-3">Actor</th>
                  <th className="px-4 py-3">Action</th>
                  <th className="px-4 py-3">Entity</th>
                  <th className="px-5 py-3">Reason</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#C4C6CF]/50">
                {auditLogs.length === 0 ? (
                  <tr>
                    <td colSpan={6} className="px-5 py-8 text-center text-xs opacity-70">
                      {auditLoading ? 'Loading audit logs...' : 'No audit log entries found.'}
                    </td>
                  </tr>
                ) : (
                  auditLogs.map((log) => (
                    <tr key={log.id}>
                      <td className="vco-mono px-5 py-3 text-xs">{formatDateTime(log.created_at)}</td>
                      <td className="px-4 py-3 text-xs font-bold">{log.branch_id || 'Global'}</td>
                      <td className="px-4 py-3 text-xs">{log.actor_name || log.actor_email || 'System'}</td>
                      <td className="vco-mono px-4 py-3 text-xs font-medium">{log.action}</td>
                      <td className="vco-mono px-4 py-3 text-xs opacity-75">
                        {log.entity_type || '—'} {log.entity_id ? `#${String(log.entity_id).slice(0, 8)}` : ''}
                      </td>
                      <td className="px-5 py-3 text-xs opacity-85">{log.reason || log.summary || '—'}</td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* =====================================================================
          LIVE BRANCH DETAIL DRAWER (GET /api/v1/admin/branches/:id/ledger)
         ===================================================================== */}
      {drawerBranchId && (
        <div className="fixed inset-0 z-50 flex justify-end bg-slate-950/50 backdrop-blur-xs">
          <div
            className={`vco-drawer flex h-full w-full max-w-lg flex-col justify-between border-l p-6 ${
              isDark
                ? 'border-slate-700 bg-[#1E293B] text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <div className="space-y-5 overflow-y-auto pr-1">
              <div className="flex items-start justify-between gap-3 border-b border-[#C4C6CF]/70 pb-4">
                <div>
                  <span className="vco-mono text-[11px] font-bold uppercase text-[#1B6B50]">
                    Live Branch Ledger
                  </span>
                  <h3 className="vco-display mt-1 text-xl font-bold">
                    {drawerLedger?.branch?.name || drawerBranchId}
                  </h3>
                </div>
                <button
                  type="button"
                  onClick={() => setDrawerBranchId(null)}
                  className="rounded-lg border border-[#C4C6CF] p-1.5"
                  aria-label="Close drawer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              {drawerLoading ? (
                <p className="py-10 text-center text-xs opacity-75">Loading live branch ledger...</p>
              ) : (
                <div className="space-y-4 text-xs">
                  <div>
                    <p className="mb-1.5 font-bold uppercase opacity-70">Recent Billing Transactions</p>
                    {(drawerLedger?.recentTransactions || []).length === 0 ? (
                      <p className="rounded-lg bg-[#F5F3F6] p-3 opacity-70">No billing transactions yet.</p>
                    ) : (
                      <div className="space-y-1.5">
                        {drawerLedger.recentTransactions.slice(0, 6).map((tx) => (
                          <div key={tx.id} className="flex justify-between rounded-lg bg-[#F5F3F6] px-3 py-2">
                            <span className="vco-mono">{tx.invoice_code || tx.id.slice(0, 8)} · {tx.payment_channel}</span>
                            <span className="vco-mono vco-num font-bold">{formatPhpExact(tx.amount_php)}</span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>

                  <div>
                    <p className="mb-1.5 font-bold uppercase opacity-70">Latest Cold-Chain Readings</p>
                    {(drawerLedger?.coldChainLogs || []).length === 0 ? (
                      <p className="rounded-lg bg-[#F5F3F6] p-3 opacity-70">No cold-chain readings logged.</p>
                    ) : (
                      <div className="flex flex-wrap gap-2">
                        {drawerLedger.coldChainLogs.slice(0, 4).map((l) => (
                          <span key={l.id} className="vco-mono inline-flex items-center gap-1 rounded-lg bg-[#F5F3F6] px-2.5 py-1.5 font-bold">
                            <ThermometerSnowflake className="h-3.5 w-3.5 text-[#1B6B50]" />
                            {l.temperature_c}°C ({formatDateTime(l.recorded_at)})
                          </span>
                        ))}
                      </div>
                    )}
                  </div>

                  <div>
                    <p className="mb-1.5 font-bold uppercase opacity-70">
                      Assigned Staff ({(drawerLedger?.assignedStaff || []).length})
                    </p>
                    <div className="space-y-1">
                      {(drawerLedger?.assignedStaff || []).map((s) => (
                        <div key={s.id} className="flex justify-between rounded-lg bg-[#F5F3F6] px-3 py-2">
                          <span className="font-bold">{s.full_name}</span>
                          <span className="vco-mono opacity-75">{roleDisplayLabel(s.role)}</span>
                        </div>
                      ))}
                    </div>
                  </div>
                </div>
              )}
            </div>

            <button
              type="button"
              onClick={() => setDrawerBranchId(null)}
              className="mt-4 w-full rounded-lg bg-[#00142F] py-2.5 text-xs font-bold text-white"
            >
              Close Ledger
            </button>
          </div>
        </div>
      )}

      {/* =====================================================================
          ADD NEW BRANCH MODAL (POST /api/v1/admin/branches)
         ===================================================================== */}
      {addBranchModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-md p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold">Add New Clinic Branch</h3>
              <button type="button" onClick={() => setAddBranchModalOpen(false)}>
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleCreateBranch} className="space-y-3">
              <input
                type="text"
                required
                placeholder="Full Branch Name (e.g. Victorio ABC — Malolos)"
                value={newBranchForm.name}
                onChange={(e) => setNewBranchForm((p) => ({ ...p, name: e.target.value }))}
                className={inputClass}
              />
              <div className="grid grid-cols-2 gap-3">
                <input
                  type="text"
                  required
                  placeholder="Short Name"
                  value={newBranchForm.short_name}
                  onChange={(e) => setNewBranchForm((p) => ({ ...p, short_name: e.target.value }))}
                  className={inputClass}
                />
                <input
                  type="text"
                  placeholder="Area / Municipality"
                  value={newBranchForm.area}
                  onChange={(e) => setNewBranchForm((p) => ({ ...p, area: e.target.value }))}
                  className={inputClass}
                />
              </div>
              <input
                type="text"
                required
                placeholder="Complete Address"
                value={newBranchForm.address}
                onChange={(e) => setNewBranchForm((p) => ({ ...p, address: e.target.value }))}
                className={inputClass}
              />
              <div className="grid grid-cols-2 gap-3">
                <input
                  type="text"
                  placeholder="Contact Phone"
                  value={newBranchForm.phone}
                  onChange={(e) => setNewBranchForm((p) => ({ ...p, phone: e.target.value }))}
                  className={inputClass}
                />
                <input
                  type="text"
                  placeholder="Clinic Hours"
                  value={newBranchForm.hours}
                  onChange={(e) => setNewBranchForm((p) => ({ ...p, hours: e.target.value }))}
                  className={inputClass}
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setAddBranchModalOpen(false)}
                  className="rounded-lg border border-[#C4C6CF] px-4 py-2 text-xs font-bold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white"
                >
                  Create Branch
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* =====================================================================
          APPROVE PARTNER MODAL + ONE-TIME CREDENTIALS DIALOG + REJECT MODAL
         ===================================================================== */}
      {approvingApp && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-md p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold">Approve &amp; Create Partner Account</h3>
              <button type="button" onClick={() => setApprovingApp(null)}>
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-xs opacity-80">
              Applicant: <strong>{approvingApp.full_name}</strong> ({approvingApp.gmail})
            </p>
            <form onSubmit={handleConfirmApprove} className="space-y-3">
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-bold">Assigned Role</label>
                  <select
                    value={approveForm.role}
                    onChange={(e) => setApproveForm((p) => ({ ...p, role: e.target.value }))}
                    className={inputClass}
                  >
                    <option value="nurse">Nurse (RN)</option>
                    <option value="doctor">Doctor (MD)</option>
                    <option value="franchise">Franchise Partner</option>
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold">Assigned Branch</label>
                  <select
                    value={approveForm.branch_id}
                    onChange={(e) => setApproveForm((p) => ({ ...p, branch_id: e.target.value }))}
                    className={inputClass}
                  >
                    {approveForm.role === 'franchise' && (
                      <option value="">Global / Pending Branch</option>
                    )}
                    {activeBranchList.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.short_name || b.shortName}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-bold">
                  Default Temporary Password (editable, min 8 chars)
                </label>
                <input
                  type="text"
                  required
                  minLength={8}
                  value={approveForm.default_password}
                  onChange={(e) =>
                    setApproveForm((p) => ({ ...p, default_password: e.target.value }))
                  }
                  className={`${inputClass} vco-mono`}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-bold">Review Notes (optional)</label>
                <input
                  type="text"
                  placeholder="Verified PRC / Franchise approval note"
                  value={approveForm.review_notes}
                  onChange={(e) => setApproveForm((p) => ({ ...p, review_notes: e.target.value }))}
                  className={inputClass}
                />
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setApprovingApp(null)}
                  className="rounded-lg border border-[#C4C6CF] px-4 py-2 text-xs font-bold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={approveSubmitting}
                  className="rounded-lg bg-[#1B6B50] px-4 py-2 text-xs font-bold text-white disabled:opacity-50"
                >
                  {approveSubmitting ? 'Creating Account...' : 'Approve & Create Account'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {approvedCredentials && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-lg p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold text-[#006D30]">
                Account Created — Send Default Credentials
              </h3>
              <button type="button" onClick={() => setApprovedCredentials(null)}>
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-xs opacity-80">
              {approvedCredentials.emailSentAutomatically
                ? 'An approval email with these credentials was automatically sent to the applicant.'
                : 'Copy these one-time credentials or click "Send via Gmail" below to deliver them directly to the applicant.'}
            </p>
            <div className="space-y-1.5 rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-4 vco-mono text-xs">
              <p>Portal: {approvedCredentials.loginUrl}</p>
              <p>Gmail: {approvedCredentials.email}</p>
              <p>Temp Password: {approvedCredentials.password}</p>
              <p>Role: {approvedCredentials.role} · Branch: {approvedCredentials.branchName}</p>
            </div>
            <div className="flex flex-wrap items-center justify-end gap-2 pt-1">
              <button
                type="button"
                onClick={() => {
                  const text = `Victorio ABC Staff Portal\nURL: ${approvedCredentials.loginUrl}\nGmail: ${approvedCredentials.email}\nTemporary Password: ${approvedCredentials.password}\nRole: ${approvedCredentials.role}\nBranch: ${approvedCredentials.branchName}`;
                  navigator.clipboard?.writeText(text);
                  setCopiedCreds(true);
                }}
                className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-4 py-2 text-xs font-bold"
              >
                <Copy className="h-3.5 w-3.5" />
                <span>{copiedCreds ? 'Copied!' : 'Copy Credentials'}</span>
              </button>
              <a
                href={approvedCredentials.gmailComposeUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="inline-flex items-center gap-1.5 rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white"
              >
                <Mail className="h-3.5 w-3.5" />
                <span>Send via Gmail</span>
                <ExternalLink className="h-3.5 w-3.5" />
              </a>
            </div>
          </div>
        </div>
      )}

      {rejectingApp && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-md p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold text-[#BA1A1A]">
                Reject Partner Application
              </h3>
              <button type="button" onClick={() => setRejectingApp(null)}>
                <X className="h-4 w-4" />
              </button>
            </div>
            <p className="text-xs opacity-80">
              Rejecting application from <strong>{rejectingApp.full_name}</strong> ({rejectingApp.gmail}).
            </p>
            <form onSubmit={handleConfirmReject} className="space-y-3">
              <textarea
                rows={3}
                placeholder="Optional review notes / reason for rejection..."
                value={rejectNotes}
                onChange={(e) => setRejectNotes(e.target.value)}
                className={inputClass}
              />
              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setRejectingApp(null)}
                  className="rounded-lg border border-[#C4C6CF] px-4 py-2 text-xs font-bold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={rejectSubmitting}
                  className="rounded-lg bg-[#BA1A1A] px-4 py-2 text-xs font-bold text-white disabled:opacity-50"
                >
                  {rejectSubmitting ? 'Rejecting...' : 'Confirm Reject'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* =====================================================================
          STAFF CREATE / MANAGE MODAL
         ===================================================================== */}
      {staffModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-md p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold">
                {editingStaff ? 'Manage / Reassign Staff' : 'Add Staff Member'}
              </h3>
              <button type="button" onClick={() => setStaffModalOpen(false)}>
                <X className="h-4 w-4" />
              </button>
            </div>
            <form onSubmit={handleSaveStaff} className="space-y-3">
              <div>
                <label className="mb-1 block text-xs font-bold">Full Name</label>
                <input
                  type="text"
                  required
                  value={staffForm.full_name}
                  onChange={(e) => setStaffForm((p) => ({ ...p, full_name: e.target.value }))}
                  className={inputClass}
                />
              </div>
              {!editingStaff && (
                <>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Email Address</label>
                    <input
                      type="email"
                      required
                      placeholder="staff@victorioabc.ph"
                      value={staffForm.email}
                      onChange={(e) => setStaffForm((p) => ({ ...p, email: e.target.value }))}
                      className={inputClass}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">
                      Temporary Password (min 8 chars)
                    </label>
                    <div className="relative">
                      <input
                        type={showTempPassword ? 'text' : 'password'}
                        required
                        minLength={8}
                        value={staffForm.password}
                        onChange={(e) => setStaffForm((p) => ({ ...p, password: e.target.value }))}
                        className={`${inputClass} pr-10`}
                      />
                      <button
                        type="button"
                        onClick={() => setShowTempPassword((v) => !v)}
                        className="absolute right-2 top-1/2 -translate-y-1/2 p-1 opacity-70"
                      >
                        {showTempPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                      </button>
                    </div>
                  </div>
                </>
              )}
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-bold">Role</label>
                  <select
                    value={staffForm.role}
                    onChange={(e) => {
                      const nextRole = e.target.value;
                      setStaffForm((p) => ({
                        ...p,
                        role: nextRole,
                        branch_id:
                          nextRole === 'admin'
                            ? null
                            : p.branch_id || activeBranchList[0]?.id || 'sta-maria',
                      }));
                    }}
                    className={inputClass}
                  >
                    <option value="nurse">PEP Nurse (nurse)</option>
                    <option value="doctor">Clinic Physician (doctor)</option>
                    <option value="admin">Administrator (admin)</option>
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold">Assigned Branch</label>
                  {staffForm.role === 'admin' ? (
                    <input
                      type="text"
                      disabled
                      value="All Branches (Global)"
                      className={`${inputClass} opacity-70`}
                    />
                  ) : (
                    <select
                      required
                      value={staffForm.branch_id || ''}
                      onChange={(e) => setStaffForm((p) => ({ ...p, branch_id: e.target.value }))}
                      className={inputClass}
                    >
                      {activeBranchList.map((b) => (
                        <option key={b.id} value={b.id}>
                          {b.short_name || b.shortName}
                        </option>
                      ))}
                    </select>
                  )}
                </div>
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-bold">PRC License #</label>
                  <input
                    type="text"
                    value={staffForm.prc_license_number}
                    onChange={(e) =>
                      setStaffForm((p) => ({ ...p, prc_license_number: e.target.value }))
                    }
                    className={`${inputClass} vco-mono`}
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-bold">PRC Expiry</label>
                  <input
                    type="date"
                    value={staffForm.prc_expiry_date}
                    onChange={(e) =>
                      setStaffForm((p) => ({ ...p, prc_expiry_date: e.target.value }))
                    }
                    className={`${inputClass} vco-mono`}
                  />
                </div>
              </div>
              {editingStaff && (
                <label className="flex items-center gap-2 text-xs font-bold">
                  <input
                    type="checkbox"
                    checked={staffForm.is_active !== false}
                    onChange={(e) => setStaffForm((p) => ({ ...p, is_active: e.target.checked }))}
                  />
                  <span>Account Active (can log in to Clinical Portal)</span>
                </label>
              )}
              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setStaffModalOpen(false)}
                  className="rounded-lg border border-[#C4C6CF] px-4 py-2 text-xs font-bold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={staffSaving}
                  className="inline-flex items-center gap-1.5 rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white disabled:opacity-50"
                >
                  <ShieldCheck className="h-4 w-4" />
                  <span>{staffSaving ? 'Saving...' : editingStaff ? 'Save Changes' : 'Create Account'}</span>
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

export default AdminDashboardPage;
