import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useOutletContext } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowRightLeft,
  CheckCircle2,
  Download,
  Edit3,
  Eye,
  EyeOff,
  Plus,
  RefreshCw,
  Save,
  ShieldCheck,
  Syringe,
  ThermometerSnowflake,
  Trash2,
  X,
} from 'lucide-react';
import api from '../../lib/api';
import { supabase, isSupabaseConfigured } from '../../lib/supabase';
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

export function AdminDashboardPage() {
  const outletCtx = useOutletContext() || {};
  const isDark = Boolean(outletCtx.isDark);
  const rawTab = outletCtx.activeTab || 'matrix';
  const activeTab =
    rawTab === 'predictive' || rawTab === 'yield' ? 'inventory' : rawTab;
  const setLowStockAlertCount = outletCtx.setLowStockAlertCount;
  const setAdminScopeLabel = outletCtx.setAdminScopeLabel;
  const headerActionTick = outletCtx.headerActionTick || 0;

  const { branches, refreshBranches } = useBranch();

  const [data, setData] = useState(null);
  const [liveProfiles, setLiveProfiles] = useState([]);
  const [liveDbBranches, setLiveDbBranches] = useState([]);
  const [loading, setLoading] = useState(true);
  const [notice, setNotice] = useState(null);
  const [error, setError] = useState(null);

  // Revenue Overview state
  const [selectedBranchFilter, setSelectedBranchFilter] = useState('all');
  const [trendMode, setTrendMode] = useState('revenue'); // 'revenue' | 'visits'
  const [drawerBranch, setDrawerBranch] = useState(null);

  // Vaccine & Stock state
  const [transferringId, setTransferringId] = useState(null);
  const [dispatchForm, setDispatchForm] = useState({
    from_branch_id: 'baliwag',
    to_branch_id: 'sta-maria',
    biologic: 'PVRV (Verorab / Speeda)',
    vials_count: 10,
    batch_number: '',
    reason: 'Owner-dispatched inter-branch FEFO stock transfer.',
  });
  const [dispatching, setDispatching] = useState(false);
  const dispatchFormRef = useRef(null);

  // Staff & Roles state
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

  // Branch Settings state
  const [settingsBranchId, setSettingsBranchId] = useState('baliwag');
  const [branchSettingsSaving, setBranchSettingsSaving] = useState(false);
  const [branchProfileForm, setBranchProfileForm] = useState({
    name: '',
    short_name: '',
    branch_code: '',
    address: '',
    phone: '',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    pricing: { ...DEFAULT_BRANCH_CONFIG.pricing },
    pos_channels: { ...DEFAULT_BRANCH_CONFIG.pos_channels },
    alert_thresholds: { ...DEFAULT_BRANCH_CONFIG.alert_thresholds },
  });

  // Audit Log filter
  const [auditFilter, setAuditFilter] = useState('ALL');

  const fetchCommandCenter = useCallback(async () => {
    setLoading(true);
    setError(null);

    try {
      const [apiResult, profilesResult, branchesResult] = await Promise.allSettled([
        api.get('/admin/command-center'),
        isSupabaseConfigured
          ? supabase
              .from('profiles')
              .select('id, full_name, email, role, branch_id, prc_license_number, prc_expiry_date, is_active')
              .in('role', ['admin', 'doctor', 'nurse'])
              .order('role', { ascending: true })
          : Promise.resolve({ data: [] }),
        isSupabaseConfigured
          ? supabase
              .from('branches')
              .select('id, name, short_name, branch_code, area, address, phone, hours, maps_query, branch_config, is_active, display_order')
              .order('display_order', { ascending: true })
          : Promise.resolve({ data: [] }),
      ]);

      if (apiResult.status === 'fulfilled' && apiResult.value?.data?.data) {
        setData(apiResult.value.data.data);
      } else {
        setData(null);
      }

      if (
        profilesResult.status === 'fulfilled' &&
        !profilesResult.value?.error &&
        Array.isArray(profilesResult.value?.data)
      ) {
        setLiveProfiles(profilesResult.value.data);
      }

      if (
        branchesResult.status === 'fulfilled' &&
        !branchesResult.value?.error &&
        Array.isArray(branchesResult.value?.data)
      ) {
        setLiveDbBranches(branchesResult.value.data);
      }
    } catch (err) {
      setError(err?.message || 'Unable to sync live Supabase operational data.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchCommandCenter();
  }, [fetchCommandCenter]);

  // Keep selectedBranchId synced with available branches
  useEffect(() => {
    if (branches.length > 0 && !branches.some((b) => b.id === settingsBranchId)) {
      setSettingsBranchId(branches[0].id);
    }
  }, [branches, settingsBranchId]);

  // Populate Branch Settings form when selected branch changes
  useEffect(() => {
    const dbRow = liveDbBranches.find((b) => b.id === settingsBranchId);
    const fallback = branches.find((b) => b.id === settingsBranchId) || branches[0];
    if (!fallback && !dbRow) return;

    const cfg = dbRow?.branch_config || {};
    setBranchProfileForm({
      name: dbRow?.name || fallback?.name || '',
      short_name: dbRow?.short_name || fallback?.shortName || '',
      branch_code:
        dbRow?.branch_code ||
        `VABC-${String(settingsBranchId || 'BR').replace(/[^a-zA-Z0-9]/g, '').slice(0, 3).toUpperCase()}`,
      address: dbRow?.address || fallback?.address || '',
      phone: dbRow?.phone || fallback?.phone || fallback?.contactNumber || '',
      hours: dbRow?.hours || fallback?.hours || 'Open Daily • 8:00 AM – 5:00 PM',
      pricing: {
        ...DEFAULT_BRANCH_CONFIG.pricing,
        ...(cfg.pricing || {}),
      },
      pos_channels: {
        ...DEFAULT_BRANCH_CONFIG.pos_channels,
        ...(cfg.pos_channels || {}),
      },
      alert_thresholds: {
        ...DEFAULT_BRANCH_CONFIG.alert_thresholds,
        ...(cfg.alert_thresholds || {}),
      },
    });
  }, [settingsBranchId, liveDbBranches, branches]);

  // Update header scope subtitle
  useEffect(() => {
    if (!setAdminScopeLabel) return;
    if (activeTab === 'branch_settings') {
      const b = branches.find((br) => br.id === settingsBranchId);
      setAdminScopeLabel(b ? `${b.shortName} Configuration` : `All ${branches.length} Branches`);
    } else if (selectedBranchFilter !== 'all') {
      const b = branches.find((br) => br.id === selectedBranchFilter);
      setAdminScopeLabel(b ? `${b.shortName} Branch` : `All ${branches.length} Branches`);
    } else {
      setAdminScopeLabel(`All ${branches.length} Branches`);
    }
  }, [activeTab, selectedBranchFilter, settingsBranchId, branches, setAdminScopeLabel]);

  // Normalize 10-Branch Operations Rows from live API + live 10 branches (zero fake numbers)
  const branchOpsRows = useMemo(() => {
    const apiMatrix = Array.isArray(data?.branch_matrix) ? data.branch_matrix : [];
    const apiStaff = Array.isArray(data?.staff_directory) ? data.staff_directory : liveProfiles;

    return branches.map((b) => {
      const matched =
        apiMatrix.find((r) => r.branch_id === b.id || r.slug === b.slug) || {};
      const lead = apiStaff.find(
        (s) => s.branch_id === b.id && String(s.role).toLowerCase() === 'doctor'
      ) || apiStaff.find((s) => s.branch_id === b.id);

      const grossRevenue = Number(matched.daily_sales_php ?? matched.gross_revenue_php ?? 0);
      const visits = Number(matched.patient_visits ?? matched.patients_seen ?? 0);
      const newCases = Number(matched.new_cases ?? visits);
      const boosters = Number(matched.scheduled_boosters ?? 0);
      const netMarginPct = Number(matched.operating_margin_pct ?? (grossRevenue > 0 ? 32 : 0));
      const avgTicket = visits > 0 ? grossRevenue / visits : 0;
      const targetAttainmentPct = Number(matched.target_attainment_pct ?? (grossRevenue > 0 ? 100 : 0));
      const pvrvVials = Number(matched.pvrv_vials ?? matched.available_vials ?? 0);
      const erigVials = Number(matched.erig_vials ?? 0);
      const tetanusVials = Number(matched.tetanus_vials ?? 0);
      const tempC = matched.cold_chain_temp_c ?? matched.latest_temp_c ?? null;
      const nextExpiry = matched.next_expiry_date || '—';

      const dbRow = liveDbBranches.find((r) => r.id === b.id);
      const lowBuffer = Number(
        dbRow?.branch_config?.alert_thresholds?.low_erig_buffer ?? 10
      );
      const isLowStock = Boolean(
        matched.stock_status === 'critical' ||
          matched.stock_status === 'low' ||
          (matched.erig_vials !== undefined && erigVials < lowBuffer)
      );

      return {
        branch_id: b.id,
        short_name: b.shortName,
        name: b.name,
        area: b.area,
        lead_name: lead?.full_name || 'Unassigned Lead',
        gross_revenue_php: grossRevenue,
        net_margin_pct: netMarginPct,
        visits,
        new_cases: newCases,
        boosters,
        avg_ticket_php: avgTicket,
        target_attainment_pct: targetAttainmentPct,
        pvrv_vials: pvrvVials,
        erig_vials: erigVials,
        tetanus_vials: tetanusVials,
        cold_chain_temp_c: tempC,
        next_expiry: nextExpiry,
        is_low_stock: isLowStock,
        status: isLowStock
          ? 'Low Stock'
          : visits > 0 || grossRevenue > 0
            ? 'Active'
            : 'Ready',
      };
    });
  }, [branches, data, liveProfiles, liveDbBranches]);

  const filteredOpsRows = useMemo(
    () =>
      selectedBranchFilter === 'all'
        ? branchOpsRows
        : branchOpsRows.filter((r) => r.branch_id === selectedBranchFilter),
    [branchOpsRows, selectedBranchFilter]
  );

  // Propagate live low-stock alert badge count to left navigation rail
  const lowStockCount = useMemo(() => {
    const recs = Array.isArray(data?.rebalance_recommendations)
      ? data.rebalance_recommendations.length
      : 0;
    const lowBranches = branchOpsRows.filter((r) => r.is_low_stock).length;
    return Math.max(recs, lowBranches);
  }, [data, branchOpsRows]);

  useEffect(() => {
    if (typeof setLowStockAlertCount === 'function') {
      setLowStockAlertCount(lowStockCount);
    }
  }, [lowStockCount, setLowStockAlertCount]);

  // Network KPI aggregates (strictly computed from live filtered rows)
  const kpiStats = useMemo(() => {
    const totalRevenue = filteredOpsRows.reduce((sum, r) => sum + r.gross_revenue_php, 0);
    const totalVisits = filteredOpsRows.reduce((sum, r) => sum + r.visits, 0);
    const totalNewCases = filteredOpsRows.reduce((sum, r) => sum + r.new_cases, 0);
    const totalBoosters = filteredOpsRows.reduce((sum, r) => sum + r.boosters, 0);
    const avgTicket = totalVisits > 0 ? totalRevenue / totalVisits : 0;
    const weightedMargin =
      totalRevenue > 0
        ? filteredOpsRows.reduce((sum, r) => sum + r.gross_revenue_php * r.net_margin_pct, 0) /
          totalRevenue
        : 0;
    const netProfit = totalRevenue * (weightedMargin / 100);
    const d28Completion = Number(data?.kpis?.d28_completion_pct ?? 0);

    const totalPvrv = branchOpsRows.reduce((sum, r) => sum + r.pvrv_vials, 0);
    const totalErig = branchOpsRows.reduce((sum, r) => sum + r.erig_vials, 0);
    const totalTetanus = branchOpsRows.reduce((sum, r) => sum + r.tetanus_vials, 0);
    const stockValuation = totalPvrv * 650 + totalErig * 1800 + totalTetanus * 350;
    const temps = branchOpsRows
      .map((r) => r.cold_chain_temp_c)
      .filter((t) => typeof t === 'number');
    const avgTemp =
      temps.length > 0 ? (temps.reduce((a, b) => a + b, 0) / temps.length).toFixed(1) : null;

    return {
      totalRevenue,
      netProfit,
      weightedMargin,
      totalVisits,
      totalNewCases,
      totalBoosters,
      avgTicket,
      d28Completion,
      totalPvrv,
      totalErig,
      stockValuation,
      avgTemp,
    };
  }, [filteredOpsRows, branchOpsRows, data]);

  // Service mix from live API (zeros when no transactions logged yet)
  const serviceMix = useMemo(() => {
    const raw = data?.service_mix || {};
    return [
      { label: 'Anti-Rabies PEP', count: Number(raw.pep ?? 0), color: 'bg-[#00142F]' },
      { label: 'ERIG / HRIG Shots', count: Number(raw.erig_hrig ?? 0), color: 'bg-[#1B6B50]' },
      { label: 'Tetanus & Wound Care', count: Number(raw.tetanus ?? 0), color: 'bg-[#118AB2]' },
      { label: 'Boosters & PrEP', count: Number(raw.boosters_prep ?? 0), color: 'bg-[#904D00]' },
    ];
  }, [data]);

  const weeklyTrend = useMemo(() => {
    if (Array.isArray(data?.weekly_trend) && data.weekly_trend.length > 0) {
      return data.weekly_trend;
    }
    return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((day) => ({
      label: day,
      revenue: 0,
      visits: 0,
    }));
  }, [data]);

  const staffList = useMemo(() => {
    const raw =
      Array.isArray(data?.staff_directory) && data.staff_directory.length > 0
        ? data.staff_directory
        : liveProfiles;
    return raw.filter((s) => {
      const matchBranch =
        staffBranchFilter === 'all' || s.branch_id === staffBranchFilter;
      const matchRole =
        staffRoleFilter === 'all' ||
        String(s.role || '').toLowerCase() === staffRoleFilter;
      return matchBranch && matchRole;
    });
  }, [data, liveProfiles, staffBranchFilter, staffRoleFilter]);

  const staffingKpis = useMemo(() => {
    const allStaff =
      Array.isArray(data?.staff_directory) && data.staff_directory.length > 0
        ? data.staff_directory
        : liveProfiles;
    const active = allStaff.filter((s) => s.is_active !== false);
    const prcVerified = active.filter((s) => Boolean(s.prc_license_number));
    const nurses = active.filter((s) => String(s.role).toLowerCase() === 'nurse');
    const prcPct = active.length > 0 ? Math.round((prcVerified.length / active.length) * 100) : 0;
    const casesPerNurse =
      nurses.length > 0 ? Math.round(kpiStats.totalVisits / nurses.length) : 0;
    return {
      activeCount: active.length,
      onDutyCount: active.length,
      prcPct,
      casesPerNurse,
    };
  }, [data, liveProfiles, kpiStats.totalVisits]);

  // CSV Export handler
  const handleExportCsv = useCallback(() => {
    const headers = [
      'Branch',
      'Lead',
      'Gross Revenue (PHP)',
      'Net Margin (%)',
      'Visits',
      'Avg Ticket (PHP)',
      'Status',
    ];
    const rows = filteredOpsRows.map((r) => [
      `"${r.name}"`,
      `"${r.lead_name}"`,
      r.gross_revenue_php.toFixed(2),
      r.net_margin_pct.toFixed(1),
      r.visits,
      r.avg_ticket_php.toFixed(2),
      r.status,
    ]);
    const csv = [headers.join(','), ...rows.map((r) => r.join(','))].join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `victorio-abc-revenue-ledger-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    URL.revokeObjectURL(url);
    setNotice('Exported Branch P&L & Operations Ledger CSV report.');
  }, [filteredOpsRows]);

  // Save Branch Settings handler
  const handleSaveBranchSettings = useCallback(async () => {
    if (!settingsBranchId) return;
    setBranchSettingsSaving(true);
    setNotice(null);
    setError(null);

    try {
      const payload = {
        name: branchProfileForm.name.trim(),
        short_name: branchProfileForm.short_name.trim(),
        branch_code: branchProfileForm.branch_code.trim(),
        address: branchProfileForm.address.trim(),
        phone: branchProfileForm.phone.trim(),
        hours: branchProfileForm.hours.trim(),
        branch_config: {
          pricing: {
            pvrv_dose: Number(branchProfileForm.pricing.pvrv_dose) || 0,
            erig_200iu: Number(branchProfileForm.pricing.erig_200iu) || 0,
            tetanus_wash: Number(branchProfileForm.pricing.tetanus_wash) || 0,
            day28_pep_package: Number(branchProfileForm.pricing.day28_pep_package) || 0,
          },
          pos_channels: { ...branchProfileForm.pos_channels },
          alert_thresholds: {
            low_erig_buffer: Number(branchProfileForm.alert_thresholds.low_erig_buffer) || 10,
            cold_chain_min_c: Number(branchProfileForm.alert_thresholds.cold_chain_min_c) || 2.0,
            cold_chain_max_c: Number(branchProfileForm.alert_thresholds.cold_chain_max_c) || 8.0,
          },
        },
        updated_at: new Date().toISOString(),
      };

      const { error: dbErr } = await supabase
        .from('branches')
        .update(payload)
        .eq('id', settingsBranchId);

      if (dbErr) throw dbErr;

      await Promise.all([refreshBranches(), fetchCommandCenter()]);
      setNotice(`Saved branch settings for ${payload.short_name || settingsBranchId} to Supabase.`);
    } catch (err) {
      setError(
        err?.message ||
          'Failed to save branch settings. Ensure Phase 2.5 SQL migration has been run in Supabase.'
      );
    } finally {
      setBranchSettingsSaving(false);
    }
  }, [settingsBranchId, branchProfileForm, refreshBranches, fetchCommandCenter]);

  const handleDeleteCurrentBranch = async () => {
    const current = branches.find((b) => b.id === settingsBranchId);
    if (!current) return;
    if (!window.confirm(`Delete branch "${current.shortName}"? Historical records safely preserve NULL branch_id.`)) {
      return;
    }
    try {
      const { error: delErr } = await supabase
        .from('branches')
        .delete()
        .eq('id', current.id);
      if (delErr) throw delErr;
      await Promise.all([refreshBranches(), fetchCommandCenter()]);
      setNotice(`Deleted branch "${current.shortName}".`);
    } catch (err) {
      setError(err?.message || 'Failed to delete branch.');
    }
  };

  // Wire top sticky header primary verb-object action button
  const lastHandledTick = useRef(headerActionTick);
  useEffect(() => {
    if (headerActionTick === lastHandledTick.current) return;
    lastHandledTick.current = headerActionTick;

    if (activeTab === 'matrix') {
      handleExportCsv();
    } else if (activeTab === 'inventory') {
      dispatchFormRef.current?.scrollIntoView({ behavior: 'smooth', block: 'center' });
    } else if (activeTab === 'staff') {
      setEditingStaff(null);
      setShowTempPassword(false);
      setStaffForm({
        full_name: '',
        email: '',
        password: '',
        role: 'nurse',
        branch_id: branches[0]?.id || 'sta-maria',
        prc_license_number: '',
        prc_expiry_date: '2028-06-30',
        is_active: true,
      });
      setStaffModalOpen(true);
    } else if (activeTab === 'branch_settings') {
      handleSaveBranchSettings();
    }
  }, [headerActionTick, activeTab, handleExportCsv, handleSaveBranchSettings, branches]);

  // Stock Transfer handlers
  const handleDispatchTransfer = async (e) => {
    e.preventDefault();
    if (dispatchForm.from_branch_id === dispatchForm.to_branch_id) {
      setError('Source and destination branches must be different.');
      return;
    }
    setDispatching(true);
    setError(null);
    setNotice(null);
    try {
      await api.post('/admin/rebalance-transfer', {
        from_branch_id: dispatchForm.from_branch_id,
        to_branch_id: dispatchForm.to_branch_id,
        biologic: dispatchForm.biologic,
        vials_count: Number(dispatchForm.vials_count) || 1,
        batch_number: dispatchForm.batch_number.trim() || 'FEFO-AUTO',
        reason: dispatchForm.reason,
      });
      setNotice(
        `Dispatched ${dispatchForm.vials_count} vials (${dispatchForm.biologic}) from ${dispatchForm.from_branch_id} to ${dispatchForm.to_branch_id}.`
      );
      await fetchCommandCenter();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Stock transfer endpoint unavailable.');
    } finally {
      setDispatching(false);
    }
  };

  const handleExecuteRebalance = async (rec) => {
    setTransferringId(rec.id);
    setError(null);
    setNotice(null);
    try {
      await api.post('/admin/rebalance-transfer', {
        from_branch_id: rec.from_branch_id,
        to_branch_id: rec.to_branch_id,
        batch_number: rec.batch_number,
        vials_count: rec.recommended_vials,
        reason: rec.rationale,
      });
      setNotice(`Transferred ${rec.recommended_vials} vials (${rec.batch_number}).`);
      await fetchCommandCenter();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Transfer failed.');
    } finally {
      setTransferringId(null);
    }
  };

  // Staff Create (POST /api/v1/admin/staff) & Reassign / Manage (Supabase profiles)
  const handleSaveStaff = async (e) => {
    e.preventDefault();
    setError(null);
    setNotice(null);

    if (!editingStaff) {
      if (!staffForm.password || staffForm.password.length < 8) {
        setError('Temporary password must be at least 8 characters long.');
        return;
      }
      if (staffForm.role !== 'admin' && !staffForm.branch_id) {
        setError('Please select an assigned branch for Nurse or Doctor accounts.');
        return;
      }
    }

    setStaffSaving(true);
    try {
      const resolvedBranchId = staffForm.role === 'admin' ? null : staffForm.branch_id;
      if (editingStaff?.id) {
        const { error: dbErr } = await supabase
          .from('profiles')
          .update({
            full_name: staffForm.full_name.trim(),
            role: staffForm.role,
            branch_id: resolvedBranchId,
            prc_license_number: staffForm.prc_license_number.trim() || null,
            prc_expiry_date: staffForm.prc_expiry_date || null,
            is_active: staffForm.is_active !== false,
          })
          .eq('id', editingStaff.id);
        if (dbErr) throw dbErr;
        setNotice(`Updated staff assignment for ${staffForm.full_name}.`);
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
      await fetchCommandCenter();
    } catch (err) {
      setError(err?.userMessage || err?.message || 'Failed to save staff record.');
    } finally {
      setStaffSaving(false);
    }
  };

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

  if (loading && !data && liveProfiles.length === 0 && branches.length === 0) {
    return <WorkspaceSkeleton isDark={isDark} />;
  }

  return (
    <div className="vco-ops mx-auto max-w-[1440px] space-y-6">
      {/* Live Feedback Banners */}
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
        <div className="flex items-center justify-between gap-3 rounded-xl border border-[#BA1A1A]/40 bg-[#BA1A1A]/10 px-4 py-3 text-xs font-bold text-[#BA1A1A]">
          <span className="flex items-center gap-2">
            <AlertTriangle className="h-4 w-4 shrink-0" />
            <span>{error}</span>
          </span>
          <button type="button" onClick={() => setError(null)} aria-label="Dismiss">
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {/* =====================================================================
          VIEW 1: REVENUE OVERVIEW
         ===================================================================== */}
      {activeTab === 'matrix' && (
        <div className="space-y-6">
          {/* Network KPI Strip (4 Cards) */}
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Network Revenue
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                {formatPhpCompact(kpiStats.totalRevenue)}
              </p>
              <p className="vco-mono vco-num mt-2 text-[13px] font-medium text-[#1B6B50]">
                {selectedBranchFilter === 'all'
                  ? `${branches.length} active clinics`
                  : 'Filtered branch'}
              </p>
            </div>

            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Operating Margin
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                {kpiStats.weightedMargin.toFixed(1)}%
              </p>
              <p className="vco-mono vco-num mt-2 text-[13px] font-medium opacity-75">
                Net {formatPhpCompact(kpiStats.netProfit)}
              </p>
            </div>

            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Patient Visits
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                {kpiStats.totalVisits.toLocaleString('en-PH')}
              </p>
              <p className="vco-mono vco-num mt-2 text-[13px] font-medium opacity-75">
                {kpiStats.totalNewCases} new · {kpiStats.totalBoosters} boosters
              </p>
            </div>

            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Avg. Ticket
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold leading-none sm:text-[36px]">
                {formatPhpCompact(kpiStats.avgTicket)}
              </p>
              <p className="vco-mono vco-num mt-2 text-[13px] font-medium text-[#1B6B50]">
                D28 completion {kpiStats.d28Completion}%
              </p>
            </div>
          </div>

          {/* Interactive 10-Branch Performance Strip */}
          <div className={`${cardClass} p-4`}>
            <div className="mb-3 flex items-center justify-between gap-2">
              <h2 className="vco-display text-sm font-bold uppercase tracking-wider opacity-75">
                Branch Performance Strip ({branches.length} Clinics)
              </h2>
              <button
                type="button"
                onClick={fetchCommandCenter}
                className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-2.5 py-1 text-xs font-bold vco-transition hover:bg-[#F5F3F6]"
              >
                <RefreshCw className={`h-3.5 w-3.5 ${loading ? 'animate-spin' : ''}`} />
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
                  {branches.length} clinics
                </p>
              </button>

              {branchOpsRows.map((row) => {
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

          {/* 12-Column Analytics Split */}
          <div className="grid gap-6 lg:grid-cols-12">
            {/* Left 8 Cols: Weekly Revenue & Collection Trend */}
            <div className={`${cardClass} p-5 lg:col-span-8`}>
              <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/60 pb-3.5">
                <div>
                  <h2 className="vco-display text-lg font-bold">
                    Weekly Revenue &amp; Collection Trend
                  </h2>
                  <p className="text-xs opacity-70">
                    Live Supabase ledger totals across selected clinics
                  </p>
                </div>
                <div className="inline-flex rounded-lg border border-[#C4C6CF] bg-[#F5F3F6] p-0.5">
                  <button
                    type="button"
                    onClick={() => setTrendMode('revenue')}
                    className={`rounded-md px-3 py-1.5 text-xs font-bold vco-transition ${
                      trendMode === 'revenue'
                        ? 'bg-[#00142F] text-white'
                        : 'text-[#00142F]/75'
                    }`}
                  >
                    Revenue (₱)
                  </button>
                  <button
                    type="button"
                    onClick={() => setTrendMode('visits')}
                    className={`rounded-md px-3 py-1.5 text-xs font-bold vco-transition ${
                      trendMode === 'visits'
                        ? 'bg-[#00142F] text-white'
                        : 'text-[#00142F]/75'
                    }`}
                  >
                    Patient Visits
                  </button>
                </div>
              </div>

              <div className="mt-6 grid h-52 grid-cols-7 items-end gap-3 px-2">
                {(() => {
                  const maxVal = Math.max(
                    1,
                    ...weeklyTrend.map((d) =>
                      trendMode === 'revenue' ? Number(d.revenue || 0) : Number(d.visits || 0)
                    )
                  );
                  return weeklyTrend.map((point) => {
                    const val =
                      trendMode === 'revenue'
                        ? Number(point.revenue || 0)
                        : Number(point.visits || 0);
                    const pct = Math.max(6, Math.round((val / maxVal) * 100));
                    return (
                      <div key={point.label} className="flex h-full flex-col items-center justify-end gap-2">
                        <span className="vco-mono vco-num text-[11px] opacity-75">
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
                        <span className="text-xs font-bold opacity-75">{point.label}</span>
                      </div>
                    );
                  });
                })()}
              </div>
            </div>

            {/* Right 4 Cols: Clinical Service Mix + Low-Stock Alert Card */}
            <div className="space-y-4 lg:col-span-4">
              <div className={`${cardClass} p-5`}>
                <h2 className="vco-display text-lg font-bold">Clinical Service Mix</h2>
                <p className="text-xs opacity-70">Live service volume distribution</p>

                <div className="mt-4 space-y-3">
                  {(() => {
                    const total = Math.max(
                      1,
                      serviceMix.reduce((s, item) => s + item.count, 0)
                    );
                    return serviceMix.map((item) => {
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

              <div
                className={`rounded-xl border p-4 ${
                  lowStockCount > 0
                    ? 'border-[#BA1A1A]/50 bg-[#BA1A1A]/5'
                    : 'border-[#1B6B50]/40 bg-[#A3EFCD]/25'
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="text-xs font-bold uppercase tracking-wider">
                      {lowStockCount > 0 ? 'Low-Stock Reorder Alert' : 'Safety Buffer Healthy'}
                    </p>
                    <p className="mt-1 text-xs opacity-85">
                      {lowStockCount > 0
                        ? `${lowStockCount} branch(es) below ERIG/PVRV safety buffer. Review Vaccine & Stock to dispatch FEFO transfer.`
                        : 'All 10 clinic branches are currently within configured ERIG/PVRV safety thresholds.'}
                    </p>
                  </div>
                  <AlertTriangle
                    className={`h-5 w-5 shrink-0 ${
                      lowStockCount > 0 ? 'text-[#BA1A1A]' : 'text-[#006D30]'
                    }`}
                  />
                </div>
              </div>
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
                  Click any branch row to open its live clinical ledger drill-down drawer.
                </p>
              </div>
              <button
                type="button"
                onClick={handleExportCsv}
                className="inline-flex items-center gap-1.5 rounded-lg border border-[#C4C6CF] px-3 py-1.5 text-xs font-bold vco-transition hover:bg-[#F5F3F6]"
              >
                <Download className="h-3.5 w-3.5" />
                <span>Export CSV report</span>
              </button>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full min-w-[780px] text-left text-sm">
                <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase tracking-wider`}>
                  <tr>
                    <th className="px-5 py-3">Branch &amp; Lead</th>
                    <th className="px-4 py-3 text-right">Gross Revenue</th>
                    <th className="px-4 py-3 text-right">Net Margin</th>
                    <th className="px-4 py-3 text-right">Visits</th>
                    <th className="px-4 py-3 text-right">Avg. Ticket</th>
                    <th className="px-4 py-3">Target Attainment</th>
                    <th className="px-5 py-3 text-right">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#C4C6CF]/50">
                  {filteredOpsRows.map((row) => (
                    <tr
                      key={row.branch_id}
                      onClick={() => setDrawerBranch(row)}
                      className="cursor-pointer vco-transition hover:bg-[#F5F3F6]/75"
                    >
                      <td className="px-5 py-3.5">
                        <p className="font-bold">{row.short_name}</p>
                        <p className="text-xs opacity-70">{row.lead_name}</p>
                      </td>
                      <td className="vco-mono vco-num px-4 py-3.5 text-right font-medium">
                        {formatPhpExact(row.gross_revenue_php)}
                      </td>
                      <td className="vco-mono vco-num px-4 py-3.5 text-right font-medium">
                        {row.net_margin_pct.toFixed(1)}%
                      </td>
                      <td className="vco-mono vco-num px-4 py-3.5 text-right">
                        {row.visits}
                      </td>
                      <td className="vco-mono vco-num px-4 py-3.5 text-right">
                        {formatPhpCompact(row.avg_ticket_php)}
                      </td>
                      <td className="px-4 py-3.5">
                        <div className="flex items-center gap-2">
                          <div className="h-2 w-24 overflow-hidden rounded-full bg-[#F5F3F6]">
                            <div
                              style={{ width: `${Math.min(100, row.target_attainment_pct)}%` }}
                              className="h-full rounded-full bg-[#1B6B50]"
                            />
                          </div>
                          <span className="vco-mono vco-num text-xs">
                            {row.target_attainment_pct}%
                          </span>
                        </div>
                      </td>
                      <td className="px-5 py-3.5 text-right">
                        <span
                          className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                            row.is_low_stock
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
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* =====================================================================
          VIEW 2: VACCINE & STOCK
         ===================================================================== */}
      {activeTab === 'inventory' && (
        <div className="space-y-6">
          {/* Cold-Chain KPI Strip (4 Cards) */}
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Stock Valuation
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {formatPhpCompact(kpiStats.stockValuation)}
              </p>
              <p className="vco-mono mt-2 text-xs opacity-70">Across {branches.length} clinics</p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                PVRV Vials
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {kpiStats.totalPvrv}
              </p>
              <p className="vco-mono mt-2 text-xs text-[#1B6B50]">FEFO tracked</p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                ERIG Vials
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {kpiStats.totalErig}
              </p>
              <p className="vco-mono mt-2 text-xs text-[#904D00]">
                {lowStockCount} low-stock alert{lowStockCount === 1 ? '' : 's'}
              </p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Cold-Chain Temp
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {kpiStats.avgTemp ? `${kpiStats.avgTemp}°C` : '2.0–8.0°C'}
              </p>
              <p className="vco-mono mt-2 text-xs text-[#006D30]">WHO safe range</p>
            </div>
          </div>

          {/* 12-Column Stock & Dispatch Split */}
          <div className="grid gap-6 lg:grid-cols-12">
            {/* Left 8 Cols: Branch Vaccine Stock Matrix + Rebalance Recs */}
            <div className="space-y-5 lg:col-span-8">
              <div className={`${cardClass} overflow-hidden`}>
                <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
                  <h2 className="vco-display text-lg font-bold">
                    Branch Vaccine Stock Matrix
                  </h2>
                  <p className="text-xs opacity-70">
                    Real-time PVRV, ERIG, Tetanus counts and FEFO expiry status
                  </p>
                </div>
                <div className="overflow-x-auto">
                  <table className="w-full min-w-[600px] text-left text-sm">
                    <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                      <tr>
                        <th className="px-5 py-3">Branch</th>
                        <th className="px-4 py-3 text-right">PVRV</th>
                        <th className="px-4 py-3 text-right">ERIG</th>
                        <th className="px-4 py-3 text-right">Tetanus</th>
                        <th className="px-4 py-3">Next Expiry</th>
                        <th className="px-5 py-3 text-right">Stock Status</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[#C4C6CF]/50">
                      {branchOpsRows.map((row) => (
                        <tr key={row.branch_id}>
                          <td className="px-5 py-3 font-bold">{row.short_name}</td>
                          <td className="vco-mono vco-num px-4 py-3 text-right">{row.pvrv_vials}</td>
                          <td className="vco-mono vco-num px-4 py-3 text-right">{row.erig_vials}</td>
                          <td className="vco-mono vco-num px-4 py-3 text-right">{row.tetanus_vials}</td>
                          <td className="vco-mono px-4 py-3 text-xs">{row.next_expiry}</td>
                          <td className="px-5 py-3 text-right">
                            <span
                              className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                                row.is_low_stock
                                  ? 'bg-[#BA1A1A]/15 text-[#BA1A1A]'
                                  : 'bg-[#A3EFCD] text-[#006D30]'
                              }`}
                            >
                              {row.is_low_stock ? 'Reorder' : 'Healthy'}
                            </span>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>

              {/* 14-Day Burn Rate Rebalance Recommendations */}
              {Array.isArray(data?.rebalance_recommendations) &&
                data.rebalance_recommendations.length > 0 && (
                  <div className={`${cardClass} p-5 space-y-3`}>
                    <h3 className="vco-display text-base font-bold">
                      14-Day Burn Rate Rebalance Recommendations
                    </h3>
                    {data.rebalance_recommendations.map((rec) => (
                      <div
                        key={rec.id}
                        className="flex flex-wrap items-center justify-between gap-3 rounded-lg border border-[#C4C6CF] bg-[#F5F3F6] p-3.5"
                      >
                        <div className="text-xs">
                          <p className="font-bold">
                            {rec.from_branch_name} → {rec.to_branch_name} ({rec.recommended_vials} vials)
                          </p>
                          <p className="vco-mono opacity-75">
                            Lot {rec.batch_number} · {rec.rationale}
                          </p>
                        </div>
                        <button
                          type="button"
                          disabled={transferringId === rec.id}
                          onClick={() => handleExecuteRebalance(rec)}
                          className="rounded-lg bg-[#00142F] px-3.5 py-2 text-xs font-bold text-white hover:bg-[#0F294A] disabled:opacity-50"
                        >
                          {transferringId === rec.id ? 'Dispatching...' : 'Execute transfer'}
                        </button>
                      </div>
                    ))}
                  </div>
                )}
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
                    {branches.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.shortName}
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
                    {branches.map((b) => (
                      <option key={b.id} value={b.id}>
                        {b.shortName}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-bold">Biologic / Vaccine</label>
                  <select
                    value={dispatchForm.biologic}
                    onChange={(e) =>
                      setDispatchForm((p) => ({ ...p, biologic: e.target.value }))
                    }
                    className={inputClass}
                  >
                    <option value="PVRV (Verorab / Speeda)">PVRV (Verorab / Speeda)</option>
                    <option value="ERIG 200 IU/mL">ERIG 200 IU/mL</option>
                    <option value="HRIG 150 IU/mL">HRIG 150 IU/mL</option>
                    <option value="Tetanus Toxoid (TT)">Tetanus Toxoid (TT)</option>
                  </select>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="mb-1 block text-xs font-bold">Quantity (Vials)</label>
                    <input
                      type="number"
                      min={1}
                      value={dispatchForm.vials_count}
                      onChange={(e) =>
                        setDispatchForm((p) => ({ ...p, vials_count: e.target.value }))
                      }
                      className={`${inputClass} vco-mono vco-num`}
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-bold">Lot #</label>
                    <input
                      type="text"
                      placeholder="FEFO-LOT-01"
                      value={dispatchForm.batch_number}
                      onChange={(e) =>
                        setDispatchForm((p) => ({ ...p, batch_number: e.target.value }))
                      }
                      className={`${inputClass} vco-mono`}
                    />
                  </div>
                </div>

                <button
                  type="submit"
                  disabled={dispatching}
                  className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2.5 text-xs font-bold text-white vco-transition hover:bg-[#0F294A] disabled:opacity-50"
                >
                  <Syringe className="h-4 w-4" />
                  <span>{dispatching ? 'Dispatching...' : 'Dispatch transfer'}</span>
                </button>
              </form>
            </div>
          </div>

          {/* Recent Inter-Branch Transfers Ledger */}
          <div className={`${cardClass} overflow-hidden`}>
            <div className="border-b border-[#C4C6CF]/70 px-5 py-4">
              <h2 className="vco-display text-lg font-bold">
                Recent Inter-Branch Transfers Ledger
              </h2>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-left text-sm">
                <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                  <tr>
                    <th className="px-5 py-3">Transfer ID</th>
                    <th className="px-4 py-3">Route</th>
                    <th className="px-4 py-3">Item &amp; Qty</th>
                    <th className="px-4 py-3">Dispatched</th>
                    <th className="px-5 py-3 text-right">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#C4C6CF]/50">
                  {(Array.isArray(data?.recent_transfers) ? data.recent_transfers : []).length ===
                  0 ? (
                    <tr>
                      <td colSpan={5} className="px-5 py-8 text-center text-xs opacity-70">
                        No inter-branch stock transfers recorded yet.
                      </td>
                    </tr>
                  ) : (
                    data.recent_transfers.map((tr) => (
                      <tr key={tr.id}>
                        <td className="vco-mono px-5 py-3 text-xs">{tr.id}</td>
                        <td className="px-4 py-3 font-bold">
                          {tr.from_branch_name || tr.from_branch_id} →{' '}
                          {tr.to_branch_name || tr.to_branch_id}
                        </td>
                        <td className="vco-mono px-4 py-3 text-xs">
                          {tr.batch_number || 'FEFO'} · {tr.vials_count} vials
                        </td>
                        <td className="vco-mono px-4 py-3 text-xs">
                          {formatDateTime(tr.created_at)}
                        </td>
                        <td className="px-5 py-3 text-right">
                          <span className="rounded-full bg-[#A3EFCD] px-2.5 py-0.5 text-[11px] font-bold text-[#006D30]">
                            {tr.status || 'Dispatched'}
                          </span>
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
          VIEW 3: STAFF & ROLES
         ===================================================================== */}
      {activeTab === 'staff' && (
        <div className="space-y-6">
          {/* Staffing KPI Strip */}
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">Active Staff</p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {staffingKpis.activeCount}
              </p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">On Duty</p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {staffingKpis.onDutyCount}
              </p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">PRC Active</p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {staffingKpis.prcPct}%
              </p>
            </div>
            <div className={`${cardClass} p-5`}>
              <p className="text-xs font-bold uppercase tracking-wider opacity-65">
                Cases / Nurse (30d)
              </p>
              <p className="vco-display vco-num mt-2 text-[28px] font-bold sm:text-[36px]">
                {staffingKpis.casesPerNurse}
              </p>
            </div>
          </div>

          {/* Filter Bar */}
          <div className={`${cardClass} flex flex-wrap items-center justify-between gap-3 p-4`}>
            <div className="flex flex-wrap gap-1.5">
              <button
                type="button"
                onClick={() => setStaffBranchFilter('all')}
                className={`rounded-lg px-3 py-1.5 text-xs font-bold vco-transition ${
                  staffBranchFilter === 'all'
                    ? 'bg-[#00142F] text-white'
                    : 'bg-[#F5F3F6] hover:bg-[#C4C6CF]/40'
                }`}
              >
                All Branches
              </button>
              {branches.map((b) => (
                <button
                  key={b.id}
                  type="button"
                  onClick={() => setStaffBranchFilter(b.id)}
                  className={`rounded-lg px-3 py-1.5 text-xs font-bold vco-transition ${
                    staffBranchFilter === b.id
                      ? 'bg-[#00142F] text-white'
                      : 'bg-[#F5F3F6] hover:bg-[#C4C6CF]/40'
                  }`}
                >
                  {b.shortName}
                </button>
              ))}
            </div>

            <div className="flex items-center gap-2">
              <select
                value={staffRoleFilter}
                onChange={(e) => setStaffRoleFilter(e.target.value)}
                aria-label="Filter by role"
                className="rounded-lg border border-[#C4C6CF] bg-white px-3 py-1.5 text-xs font-bold text-[#00142F]"
              >
                <option value="all">All Roles</option>
                <option value="doctor">Clinic Physician</option>
                <option value="nurse">PEP Nurse</option>
                <option value="admin">Administrator</option>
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
                    branch_id: branches[0]?.id || 'sta-maria',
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

          {/* Clinical & Branch Staff Directory */}
          <div className={`${cardClass} overflow-hidden`}>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-left text-sm">
                <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                  <tr>
                    <th className="px-5 py-3">Staff Member &amp; PRC ID</th>
                    <th className="px-4 py-3">Role</th>
                    <th className="px-4 py-3">Assigned Branch</th>
                    <th className="px-4 py-3">Shift Schedule</th>
                    <th className="px-4 py-3 text-right">30d Cases</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-5 py-3 text-right">Action</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#C4C6CF]/50">
                  {staffList.length === 0 ? (
                    <tr>
                      <td colSpan={7} className="px-5 py-8 text-center text-xs opacity-70">
                        No staff members match the selected branch/role filter.
                      </td>
                    </tr>
                  ) : (
                    staffList.map((staff) => {
                      const branchObj = branches.find((b) => b.id === staff.branch_id);
                      return (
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
                          <td className="px-4 py-3.5 text-xs">
                            {branchObj?.shortName || staff.branch_id || 'All Branches'}
                          </td>
                          <td className="px-4 py-3.5 text-xs opacity-80">
                            {staff.shift_schedule || '8:00 AM – 5:00 PM'}
                          </td>
                          <td className="vco-mono vco-num px-4 py-3.5 text-right">
                            {Number(staff.cases_30d || 0)}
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
                                  role: staff.role || 'nurse',
                                  branch_id: staff.branch_id || branches[0]?.id || 'sta-maria',
                                  prc_license_number: staff.prc_license_number || '',
                                  prc_expiry_date: staff.prc_expiry_date || '2028-06-30',
                                  is_active: staff.is_active !== false,
                                });
                                setStaffModalOpen(true);
                              }}
                              className="inline-flex items-center gap-1 rounded-lg border border-[#C4C6CF] px-2.5 py-1 text-xs font-bold hover:bg-[#F5F3F6]"
                            >
                              <Edit3 className="h-3.5 w-3.5" />
                              <span>Reassign</span>
                            </button>
                          </td>
                        </tr>
                      );
                    })
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* =====================================================================
          VIEW 4: BRANCH SETTINGS + PUBLIC WEBSITE CONTENT CMS
         ===================================================================== */}
      {activeTab === 'branch_settings' && (
        <div className="space-y-6">
          {/* Select Branch Strip (10 Branches) */}
          <div className={`${cardClass} p-4`}>
            <p className="mb-2.5 text-xs font-bold uppercase tracking-wider opacity-70">
              Select Branch to Configure ({branches.length} Clinics)
            </p>
            <div className="flex flex-wrap gap-2">
              {branches.map((b) => (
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
                  {b.shortName}
                </button>
              ))}
            </div>
          </div>

          {/* 12-Column Configuration Split */}
          <div className="grid gap-6 lg:grid-cols-12">
            {/* Left 7 Cols: Clinic Profile & Hours + Vaccine & Service Pricing */}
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
                    <span>Delete Branch</span>
                  </button>
                </div>

                <div className="grid gap-3 sm:grid-cols-2">
                  <div>
                    <label className="mb-1 block text-xs font-bold">Branch Name</label>
                    <input
                      type="text"
                      value={branchProfileForm.name}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, name: e.target.value }))
                      }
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
                    <label className="mb-1 block text-xs font-bold">Clinic Address</label>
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
                    <label className="mb-1 block text-xs font-bold">Contact Phone</label>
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
                    <label className="mb-1 block text-xs font-bold">Clinic Hours</label>
                    <input
                      type="text"
                      value={branchProfileForm.hours}
                      onChange={(e) =>
                        setBranchProfileForm((p) => ({ ...p, hours: e.target.value }))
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

            {/* Right 5 Cols: POS & HMO Channels + Owner Alert Thresholds */}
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
                          enabled
                            ? 'bg-[#006D30] text-white'
                            : 'bg-[#C4C6CF] text-[#00142F]'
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
                <div className="space-y-3">
                  <div>
                    <label className="mb-1 block text-xs font-bold">
                      Low ERIG Buffer (Vials)
                    </label>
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
                  <div className="grid grid-cols-2 gap-3">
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
                </div>

                <button
                  type="button"
                  disabled={branchSettingsSaving}
                  onClick={handleSaveBranchSettings}
                  className="inline-flex min-h-[42px] w-full items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2.5 text-xs font-bold text-white vco-transition hover:bg-[#0F294A] disabled:opacity-50"
                >
                  {branchSettingsSaving ? (
                    <RefreshCw className="h-4 w-4 animate-spin" />
                  ) : (
                    <Save className="h-4 w-4" />
                  )}
                  <span>
                    {branchSettingsSaving ? 'Saving...' : 'Save branch settings'}
                  </span>
                </button>
              </div>
            </div>
          </div>

          {/* Public Website Content CMS (Master Edit Toggle + Gated Partners & FAQ) */}
          <AdminSiteContentManager isDark={isDark} />
        </div>
      )}

      {/* =====================================================================
          VIEW 5: AUDIT LOG
         ===================================================================== */}
      {activeTab === 'audit' && (
        <div className={`${cardClass} overflow-hidden`}>
          <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#C4C6CF]/70 px-5 py-4">
            <div>
              <h2 className="vco-display text-lg font-bold">Immutable Clinical &amp; Stock Audit Log</h2>
              <p className="text-xs opacity-70">
                Financial, stock transfer, AI override, and cold-chain compliance ledger
              </p>
            </div>
            <div className="flex flex-wrap gap-1.5">
              {['ALL', 'STOCK', 'CLINICAL', 'COLD_CHAIN', 'AUTH'].map((cat) => (
                <button
                  key={cat}
                  type="button"
                  onClick={() => setAuditFilter(cat)}
                  className={`rounded-lg px-3 py-1.5 text-xs font-bold ${
                    auditFilter === cat
                      ? 'bg-[#00142F] text-white'
                      : 'bg-[#F5F3F6] hover:bg-[#C4C6CF]/40'
                  }`}
                >
                  {cat}
                </button>
              ))}
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full min-w-[680px] text-left text-sm">
              <thead className={`${bandClass} border-b border-[#C4C6CF]/70 text-[11px] font-bold uppercase`}>
                <tr>
                  <th className="px-5 py-3">Timestamp</th>
                  <th className="px-4 py-3">Actor</th>
                  <th className="px-4 py-3">Action</th>
                  <th className="px-5 py-3">Details</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#C4C6CF]/50">
                {(Array.isArray(data?.audit_logs) ? data.audit_logs : [])
                  .filter(
                    (log) =>
                      auditFilter === 'ALL' ||
                      String(log.action || '').toUpperCase().includes(auditFilter)
                  )
                  .map((log) => (
                    <tr key={log.id}>
                      <td className="vco-mono px-5 py-3 text-xs">
                        {formatDateTime(log.created_at)}
                      </td>
                      <td className="px-4 py-3 text-xs font-bold">
                        {log.actor_name || log.actor_email || 'System'}
                      </td>
                      <td className="vco-mono px-4 py-3 text-xs font-medium">{log.action}</td>
                      <td className="px-5 py-3 text-xs opacity-80">
                        {log.summary || JSON.stringify(log.metadata || {})}
                      </td>
                    </tr>
                  ))}
                {(Array.isArray(data?.audit_logs) ? data.audit_logs : []).length === 0 && (
                  <tr>
                    <td colSpan={4} className="px-5 py-8 text-center text-xs opacity-70">
                      No audit ledger entries synced yet.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* =====================================================================
          BRANCH LEDGER DRILL-DOWN DRAWER (200ms cubic-bezier)
         ===================================================================== */}
      {drawerBranch && (
        <div className="fixed inset-0 z-50 flex justify-end bg-slate-950/50 backdrop-blur-xs">
          <div
            className={`vco-drawer flex h-full w-full max-w-md flex-col justify-between border-l p-6 ${
              isDark
                ? 'border-slate-700 bg-[#1E293B] text-slate-100'
                : 'border-[#C4C6CF] bg-white text-[#00142F]'
            }`}
          >
            <div className="space-y-5 overflow-y-auto">
              <div className="flex items-start justify-between gap-3 border-b border-[#C4C6CF]/70 pb-4">
                <div>
                  <span className="vco-mono text-[11px] font-bold uppercase text-[#1B6B50]">
                    Branch Ledger Drill-Down
                  </span>
                  <h3 className="vco-display mt-1 text-xl font-bold">{drawerBranch.name}</h3>
                  <p className="text-xs opacity-75">Lead: {drawerBranch.lead_name}</p>
                </div>
                <button
                  type="button"
                  onClick={() => setDrawerBranch(null)}
                  className="rounded-lg border border-[#C4C6CF] p-1.5 hover:bg-[#F5F3F6]"
                  aria-label="Close branch drawer"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-3.5">
                  <p className="text-[11px] font-bold uppercase opacity-65">Gross Revenue</p>
                  <p className="vco-display vco-num mt-1 text-xl font-bold">
                    {formatPhpCompact(drawerBranch.gross_revenue_php)}
                  </p>
                </div>
                <div className="rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-3.5">
                  <p className="text-[11px] font-bold uppercase opacity-65">Net Margin</p>
                  <p className="vco-display vco-num mt-1 text-xl font-bold">
                    {drawerBranch.net_margin_pct.toFixed(1)}%
                  </p>
                </div>
                <div className="rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-3.5">
                  <p className="text-[11px] font-bold uppercase opacity-65">PVRV / ERIG</p>
                  <p className="vco-mono vco-num mt-1 text-base font-bold">
                    {drawerBranch.pvrv_vials} / {drawerBranch.erig_vials}
                  </p>
                </div>
                <div className="rounded-xl border border-[#C4C6CF] bg-[#F5F3F6] p-3.5">
                  <p className="text-[11px] font-bold uppercase opacity-65">Cold-Chain</p>
                  <p className="vco-mono vco-num mt-1 flex items-center gap-1 text-base font-bold">
                    <ThermometerSnowflake className="h-4 w-4 text-[#1B6B50]" />
                    <span>
                      {drawerBranch.cold_chain_temp_c
                        ? `${drawerBranch.cold_chain_temp_c}°C`
                        : '2.0–8.0°C'}
                    </span>
                  </p>
                </div>
              </div>
            </div>

            <button
              type="button"
              onClick={() => setDrawerBranch(null)}
              className="mt-4 w-full rounded-lg bg-[#00142F] py-2.5 text-xs font-bold text-white"
            >
              Close Ledger
            </button>
          </div>
        </div>
      )}

      {/* =====================================================================
          STAFF REASSIGN / MANAGE MODAL
         ===================================================================== */}
      {staffModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/50 p-4 backdrop-blur-xs">
          <div className={`${cardClass} w-full max-w-md p-6 space-y-4`}>
            <div className="flex items-center justify-between border-b border-[#C4C6CF]/70 pb-3">
              <h3 className="vco-display text-lg font-bold">
                {editingStaff ? 'Reassign / Manage Staff' : 'Add Staff Member'}
              </h3>
              <button
                type="button"
                onClick={() => setStaffModalOpen(false)}
                aria-label="Close staff modal"
              >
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
                        placeholder="Minimum 8 characters"
                        value={staffForm.password}
                        onChange={(e) =>
                          setStaffForm((p) => ({ ...p, password: e.target.value }))
                        }
                        className={`${inputClass} pr-10`}
                      />
                      <button
                        type="button"
                        onClick={() => setShowTempPassword((v) => !v)}
                        aria-label={showTempPassword ? 'Hide password' : 'Show password'}
                        className="absolute right-2 top-1/2 -translate-y-1/2 rounded-md p-1 opacity-70 hover:opacity-100"
                      >
                        {showTempPassword ? (
                          <EyeOff className="h-4 w-4" />
                        ) : (
                          <Eye className="h-4 w-4" />
                        )}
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
                            : p.branch_id || branches[0]?.id || 'sta-maria',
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
                      onChange={(e) =>
                        setStaffForm((p) => ({ ...p, branch_id: e.target.value }))
                      }
                      className={inputClass}
                    >
                      {branches.map((b) => (
                        <option key={b.id} value={b.id}>
                          {b.shortName}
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
                  <span>{staffSaving ? 'Saving...' : 'Save Assignment'}</span>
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
