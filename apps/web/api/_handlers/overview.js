import { requireAdmin, sendServerError } from './_adminAuth.js';

function startOfIsoWeek(date) {
  const d = new Date(date);
  const day = d.getUTCDay();
  const diff = d.getUTCDate() - day + (day === 0 ? -6 : 1);
  d.setUTCDate(diff);
  d.setUTCHours(0, 0, 0, 0);
  return d;
}

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin } = ctx;

  try {
    const branchIdParam = String(req.query?.branchId || 'all').trim();
    const filterBranch = branchIdParam && branchIdParam !== 'all' ? branchIdParam : null;

    const [
      branchesRes,
      profilesRes,
      billingRes,
      casesRes,
      dosesRes,
      inventoryRes,
      coldChainRes,
      settingsRes,
    ] = await Promise.all([
      supabaseAdmin
        .from('branches')
        .select('id, name, short_name, area, branch_code, is_active, display_order, branch_config')
        .eq('is_active', true)
        .order('display_order', { ascending: true }),
      supabaseAdmin
        .from('profiles')
        .select('id, full_name, role, branch_id, is_active')
        .in('role', ['doctor', 'nurse', 'admin']),
      supabaseAdmin
        .from('billing_transactions')
        .select('id, branch_id, amount_php, cost_php, payment_channel, service_category, status, created_at'),
      supabaseAdmin
        .from('clinical_cases')
        .select('id, branch_id, exposure_category, service_type, status, created_at'),
      supabaseAdmin
        .from('pep_doses')
        .select('id, branch_id, dose_day, status, scheduled_date, administered_at, created_at'),
      supabaseAdmin
        .from('vaccine_inventory')
        .select('id, branch_id, vaccine_name, vaccine_type, quantity_vials, expiry_date'),
      supabaseAdmin
        .from('cold_chain_logs')
        .select('id, branch_id, temperature_c, recorded_at')
        .order('recorded_at', { ascending: false })
        .limit(200),
      supabaseAdmin
        .from('site_settings')
        .select('branch_configs')
        .eq('id', 'default')
        .maybeSingle(),
    ]);

    const criticalErr = [branchesRes, billingRes, casesRes, dosesRes, inventoryRes].find(
      (r) => r.error
    );
    if (criticalErr?.error) {
      return sendServerError(res, '[overview] query error:', criticalErr.error, 'Failed to compute admin overview.');
    }

    const branches = branchesRes.data || [];
    const profiles = profilesRes.data || [];
    const allBilling = billingRes.data || [];
    const allCases = casesRes.data || [];
    const allDoses = dosesRes.data || [];
    const allInventory = inventoryRes.data || [];
    const coldLogs = coldChainRes.data || [];
    const globalBranchConfigs = settingsRes.data?.branch_configs || {};

    const scopedBilling = filterBranch
      ? allBilling.filter((t) => t.branch_id === filterBranch)
      : allBilling;
    const scopedCases = filterBranch
      ? allCases.filter((c) => c.branch_id === filterBranch)
      : allCases;
    const scopedDoses = filterBranch
      ? allDoses.filter((d) => d.branch_id === filterBranch)
      : allDoses;

    // Revenue & payment breakdown
    const revenueBreakdown = {
      cash: 0,
      gcash_maya: 0,
      card: 0,
      hmo: 0,
      philhealth_abtp: 0,
    };
    let networkRevenue = 0;
    let totalRecordedCosts = 0;
    let pendingPhilhealthAbtp = 0;

    for (const tx of scopedBilling) {
      const amt = Number(tx.amount_php || 0);
      const cost = Number(tx.cost_php || 0);
      const channel = String(tx.payment_channel || 'cash').toLowerCase();
      if (tx.status === 'pending' && channel.includes('philhealth')) {
        pendingPhilhealthAbtp += amt;
        continue;
      }
      if (tx.status === 'cancelled' || tx.status === 'void') continue;
      networkRevenue += amt;
      totalRecordedCosts += cost;

      if (channel.includes('gcash') || channel.includes('maya')) {
        revenueBreakdown.gcash_maya += amt;
      } else if (channel.includes('card')) {
        revenueBreakdown.card += amt;
      } else if (channel.includes('hmo')) {
        revenueBreakdown.hmo += amt;
      } else if (channel.includes('philhealth') || channel.includes('abtp')) {
        revenueBreakdown.philhealth_abtp += amt;
      } else {
        revenueBreakdown.cash += amt;
      }
    }

    const hasCostData = totalRecordedCosts > 0;
    const netProfit = hasCostData ? networkRevenue - totalRecordedCosts : null;
    const operatingMarginPct =
      hasCostData && networkRevenue > 0
        ? Number(((netProfit / networkRevenue) * 100).toFixed(1))
        : null;

    // Visits (New cases vs Boosters) & D28 Completion
    const newCasesCount = scopedCases.length;
    const completedBoosters = scopedDoses.filter(
      (d) => Number(d.dose_day) > 0 && String(d.status).toLowerCase() === 'completed'
    ).length;
    const patientVisits = newCasesCount + completedBoosters;
    const avgTicket = patientVisits > 0 ? networkRevenue / patientVisits : 0;

    const d28Scheduled = scopedDoses.filter((d) => Number(d.dose_day) === 28);
    const d28Done = d28Scheduled.filter(
      (d) => String(d.status).toLowerCase() === 'completed'
    ).length;
    const d28CompletionRate =
      d28Scheduled.length > 0 ? Math.round((d28Done / d28Scheduled.length) * 100) : 0;

    // 8-Week Trend
    const nowWeek = startOfIsoWeek(new Date());
    const weeklyTrend = [];
    for (let i = 7; i >= 0; i--) {
      const wStart = new Date(nowWeek);
      wStart.setUTCDate(wStart.getUTCDate() - i * 7);
      const wEnd = new Date(wStart);
      wEnd.setUTCDate(wEnd.getUTCDate() + 7);

      const weekRev = scopedBilling
        .filter((t) => {
          const dt = new Date(t.created_at);
          return dt >= wStart && dt < wEnd && t.status !== 'cancelled' && t.status !== 'void';
        })
        .reduce((s, t) => s + Number(t.amount_php || 0), 0);

      const weekVisits =
        scopedCases.filter((c) => {
          const dt = new Date(c.created_at);
          return dt >= wStart && dt < wEnd;
        }).length +
        scopedDoses.filter((d) => {
          const dt = new Date(d.administered_at || d.created_at);
          return (
            Number(d.dose_day) > 0 &&
            String(d.status).toLowerCase() === 'completed' &&
            dt >= wStart &&
            dt < wEnd
          );
        }).length;

      weeklyTrend.push({
        label: wStart.toLocaleDateString('en-PH', { month: 'short', day: 'numeric', timeZone: 'UTC' }),
        revenue: weekRev,
        visits: weekVisits,
      });
    }

    // Service Mix
    const serviceMix = {
      pep: 0,
      erig_hrig: 0,
      tetanus: 0,
      boosters_prep: 0,
    };
    for (const tx of scopedBilling) {
      const cat = String(tx.service_category || '').toLowerCase();
      if (cat.includes('erig') || cat.includes('hrig')) serviceMix.erig_hrig += 1;
      else if (cat.includes('tetanus')) serviceMix.tetanus += 1;
      else if (cat.includes('booster') || cat.includes('prep')) serviceMix.boosters_prep += 1;
      else serviceMix.pep += 1;
    }

    // Branch Scorecards + Alerts
    const alerts = [];
    const scorecard = branches.map((b) => {
      const bTx = allBilling.filter(
        (t) => t.branch_id === b.id && t.status !== 'cancelled' && t.status !== 'void'
      );
      const bRev = bTx.reduce((s, t) => s + Number(t.amount_php || 0), 0);
      const bCost = bTx.reduce((s, t) => s + Number(t.cost_php || 0), 0);
      const bCases = allCases.filter((c) => c.branch_id === b.id).length;
      const bBoosters = allDoses.filter(
        (d) =>
          d.branch_id === b.id &&
          Number(d.dose_day) > 0 &&
          String(d.status).toLowerCase() === 'completed'
      ).length;
      const bVisits = bCases + bBoosters;
      const bInv = allInventory.filter((i) => i.branch_id === b.id);
      const erigVials = bInv
        .filter((i) => /erig|hrig/i.test(i.vaccine_type || i.vaccine_name))
        .reduce((s, i) => s + Number(i.quantity_vials || 0), 0);
      const pvrvVials = bInv
        .filter((i) => /pvrv|verorab|speeda/i.test(i.vaccine_type || i.vaccine_name))
        .reduce((s, i) => s + Number(i.quantity_vials || 0), 0);

      const bCfg = globalBranchConfigs[b.id] || b.branch_config || {};
      const lowErigBuffer = Number(bCfg?.alert_thresholds?.low_erig_buffer ?? 10);
      const lowPvrvBuffer = Number(bCfg?.alert_thresholds?.low_pvrv_buffer ?? 15);
      const minC = Number(bCfg?.alert_thresholds?.cold_chain_min_c ?? 2.0);
      const maxC = Number(bCfg?.alert_thresholds?.cold_chain_max_c ?? 8.0);

      const latestTemp = coldLogs.find((l) => l.branch_id === b.id);
      const tempBreach =
        latestTemp &&
        (Number(latestTemp.temperature_c) < minC || Number(latestTemp.temperature_c) > maxC);

      const isLowStock = bInv.length > 0 && (erigVials < lowErigBuffer || pvrvVials < lowPvrvBuffer);

      if (isLowStock) {
        alerts.push({
          type: 'low_stock',
          branch_id: b.id,
          branch_name: b.short_name || b.name,
          message: `Low vaccine buffer (ERIG: ${erigVials}, PVRV: ${pvrvVials}).`,
        });
      }
      if (tempBreach) {
        alerts.push({
          type: 'cold_chain',
          branch_id: b.id,
          branch_name: b.short_name || b.name,
          message: `Cold-chain reading ${latestTemp.temperature_c}°C outside ${minC}–${maxC}°C.`,
        });
      }

      const lead =
        profiles.find((p) => p.branch_id === b.id && p.role === 'doctor') ||
        profiles.find((p) => p.branch_id === b.id);

      return {
        branch_id: b.id,
        short_name: b.short_name || b.name,
        name: b.name,
        area: b.area || '',
        lead_name: lead?.full_name || 'Unassigned Lead',
        gross_revenue_php: bRev,
        net_margin_pct: bCost > 0 && bRev > 0 ? Number((((bRev - bCost) / bRev) * 100).toFixed(1)) : null,
        visits: bVisits,
        new_cases: bCases,
        boosters: bBoosters,
        avg_ticket_php: bVisits > 0 ? bRev / bVisits : 0,
        pvrv_vials: pvrvVials,
        erig_vials: erigVials,
        latest_temp_c: latestTemp ? Number(latestTemp.temperature_c) : null,
        is_low_stock: isLowStock,
        temp_breach: Boolean(tempBreach),
        status: tempBreach ? 'Temp Alert' : isLowStock ? 'Low Stock' : bVisits > 0 ? 'Active' : 'Ready',
      };
    });

    return res.status(200).json({
      data: {
        networkRevenue,
        revenueBreakdown,
        operatingMarginPct,
        netProfit,
        pendingPhilhealthAbtp,
        patientVisits,
        newCasesCount,
        completedBoosters,
        avgTicket,
        d28CompletionRate,
        weeklyTrend,
        serviceMix,
        scorecard,
        alerts,
      },
    });
  } catch (err) {
    return sendServerError(res, '[overview] handler error:', err, 'Failed to compute admin overview.');
  }
}
