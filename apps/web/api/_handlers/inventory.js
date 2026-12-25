import { requireAdmin, sendServerError } from './_adminAuth.js';

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    res.setHeader('Allow', 'GET');
    return res.status(405).json({ error: 'Method not allowed.' });
  }

  const ctx = await requireAdmin(req, res);
  if (!ctx) return;
  const { supabaseAdmin } = ctx;

  try {
    const todayIso = new Date().toISOString().slice(0, 10);
    const in14Days = new Date(Date.now() + 14 * 86400000).toISOString().slice(0, 10);

    const [
      branchesRes,
      invRes,
      dosesRes,
      coldRes,
      vialsRes,
      transfersRes,
      settingsRes,
    ] = await Promise.all([
      supabaseAdmin
        .from('branches')
        .select('id, name, short_name, branch_config, display_order')
        .eq('is_active', true)
        .order('display_order', { ascending: true }),
      supabaseAdmin
        .from('vaccine_inventory')
        .select('id, branch_id, vaccine_name, vaccine_type, lot_number, quantity_vials, unit_cost_php, expiry_date')
        .order('expiry_date', { ascending: true }),
      supabaseAdmin
        .from('pep_doses')
        .select('id, branch_id, scheduled_date, status')
        .eq('status', 'scheduled')
        .gte('scheduled_date', todayIso)
        .lte('scheduled_date', in14Days),
      supabaseAdmin
        .from('cold_chain_logs')
        .select('id, branch_id, temperature_c, recorded_at')
        .order('recorded_at', { ascending: false })
        .limit(200),
      supabaseAdmin
        .from('reconstituted_vials')
        .select('id, branch_id, total_doses, doses_used, doses_wasted'),
      supabaseAdmin
        .from('stock_transfers')
        .select('id, from_branch_id, to_branch_id, vaccine_name, lot_number, quantity_vials, status, dispatched_at, received_at, notes')
        .order('dispatched_at', { ascending: false })
        .limit(50),
      supabaseAdmin
        .from('site_settings')
        .select('branch_configs')
        .eq('id', 'default')
        .maybeSingle(),
    ]);

    const firstErr = [branchesRes, invRes, transfersRes].find((r) => r.error);
    if (firstErr?.error) {
      return sendServerError(res, '[inventory] query error:', firstErr.error, 'Failed to load vaccine inventory.');
    }

    const branches = branchesRes.data || [];
    const inventory = invRes.data || [];
    const scheduledDoses = dosesRes.data || [];
    const coldLogs = coldRes.data || [];
    const openVials = vialsRes.data || [];
    const transfers = transfersRes.data || [];
    const globalConfigs = settingsRes.data?.branch_configs || {};

    let totalValuation = 0;
    let totalPvrv = 0;
    let totalErig = 0;
    let lowStockBranches = 0;

    const matrix = branches.map((b) => {
      const bInv = inventory.filter((i) => i.branch_id === b.id);
      const bCfg = globalConfigs[b.id] || b.branch_config || {};
      const pricing = bCfg.pricing || {};
      const lowErigBuffer = Number(bCfg?.alert_thresholds?.low_erig_buffer ?? 10);
      const lowPvrvBuffer = Number(bCfg?.alert_thresholds?.low_pvrv_buffer ?? 15);
      const minC = Number(bCfg?.alert_thresholds?.cold_chain_min_c ?? 2.0);
      const maxC = Number(bCfg?.alert_thresholds?.cold_chain_max_c ?? 8.0);

      let pvrv = 0;
      let erig = 0;
      let tetanus = 0;
      let valuation = 0;

      for (const lot of bInv) {
        const qty = Number(lot.quantity_vials || 0);
        const typeStr = `${lot.vaccine_type || ''} ${lot.vaccine_name || ''}`;
        const defaultCost = /erig|hrig/i.test(typeStr)
          ? Number(pricing.erig_200iu || 1800)
          : /tetanus|tt/i.test(typeStr)
            ? Number(pricing.tetanus_wash || 350)
            : Number(pricing.pvrv_dose || 650);
        const unitCost = Number(lot.unit_cost_php || 0) > 0 ? Number(lot.unit_cost_php) : defaultCost;
        valuation += qty * unitCost;

        if (/erig|hrig/i.test(typeStr)) erig += qty;
        else if (/tetanus|tt/i.test(typeStr)) tetanus += qty;
        else pvrv += qty;
      }

      totalValuation += valuation;
      totalPvrv += pvrv;
      totalErig += erig;

      const upcomingDoses14d = scheduledDoses.filter((d) => d.branch_id === b.id).length;
      const dailyBurn = upcomingDoses14d / 14;
      const daysLeft = dailyBurn > 0 ? Math.floor((pvrv * 5) / dailyBurn) : null;
      const nextExpiryLot = bInv.find((i) => i.expiry_date && Number(i.quantity_vials) > 0);
      const latestCold = coldLogs.find((l) => l.branch_id === b.id);
      const tempBreach =
        latestCold &&
        (Number(latestCold.temperature_c) < minC || Number(latestCold.temperature_c) > maxC);

      const isLow = bInv.length > 0 && (erig < lowErigBuffer || pvrv < lowPvrvBuffer);
      if (isLow) lowStockBranches += 1;

      return {
        branch_id: b.id,
        short_name: b.short_name || b.name,
        pvrv_vials: pvrv,
        erig_vials: erig,
        tetanus_vials: tetanus,
        valuation_php: valuation,
        next_expiry: nextExpiryLot?.expiry_date || '—',
        burn_14d_doses: upcomingDoses14d,
        days_left: daysLeft,
        latest_temp_c: latestCold ? Number(latestCold.temperature_c) : null,
        temp_breach: Boolean(tempBreach),
        is_low_stock: isLow,
        status: isLow ? 'Low Stock' : 'Healthy',
      };
    });

    // Automated rebalance suggestions from surplus -> deficit branches
    const rebalanceSuggestions = [];
    const lowTargets = matrix.filter((m) => m.is_low_stock);
    const surplusSources = [...matrix]
      .filter((m) => !m.is_low_stock && m.pvrv_vials >= 20)
      .sort((a, b) => b.pvrv_vials - a.pvrv_vials);

    if (surplusSources.length > 0) {
      for (const target of lowTargets) {
        const donor = surplusSources[0];
        if (!donor || donor.branch_id === target.branch_id) continue;
        const donorLot = inventory.find(
          (i) => i.branch_id === donor.branch_id && Number(i.quantity_vials) >= 5
        );
        if (!donorLot) continue;
        rebalanceSuggestions.push({
          id: `reb-${donor.branch_id}-${target.branch_id}`,
          from_branch_id: donor.branch_id,
          from_branch_name: donor.short_name,
          to_branch_id: target.branch_id,
          to_branch_name: target.short_name,
          vaccine_name: donorLot.vaccine_name,
          lot_number: donorLot.lot_number,
          recommended_vials: Math.min(10, Math.floor(Number(donorLot.quantity_vials) / 2)),
          rationale: `${target.short_name} below buffer (PVRV ${target.pvrv_vials}, ERIG ${target.erig_vials}); ${donor.short_name} has surplus FEFO stock.`,
        });
      }
    }

    const totalOpenDoses = openVials.reduce((s, v) => s + Number(v.total_doses || 0), 0);
    const totalWastedDoses = openVials.reduce((s, v) => s + Number(v.doses_wasted || 0), 0);
    const wastageRatePct =
      totalOpenDoses > 0 ? Number(((totalWastedDoses / totalOpenDoses) * 100).toFixed(1)) : 0;

    const latestNetworkTemp = coldLogs[0] ? Number(coldLogs[0].temperature_c) : null;
    const anyTempBreach = matrix.some((m) => m.temp_breach);

    return res.status(200).json({
      data: {
        kpis: {
          stockValuation: totalValuation,
          pvrvVials: totalPvrv,
          erigVials: totalErig,
          lowStockBranches,
          latestTempC: latestNetworkTemp,
          anyTempBreach,
          wastageRatePct,
        },
        matrix,
        rebalanceSuggestions,
        transfers,
      },
    });
  } catch (err) {
    return sendServerError(res, '[inventory] handler error:', err, 'Failed to load vaccine inventory.');
  }
}
