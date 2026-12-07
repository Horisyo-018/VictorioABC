import { useOutletContext } from 'react-router-dom';
import { NurseDashboardPage } from './NurseDashboardPage';
import { DoctorDashboardPage } from './DoctorDashboardPage';

/**
 * Unified Clinical Staff Dashboard (Phase 2.4):
 * - Serves both `nurse` and `doctor` roles via `/dashboard/nurse` and `/dashboard/doctor`.
 * - Defaults to Nurse Mode (`Triage & Boosters`, `Open-Vial & FEFO`, `Cold-Chain & Defaulters`).
 * - Toggling Doctor Mode ON inside Dashboard Settings immediately switches the workspace
 *   to Doctor Clinical Decision Support (`AI Triage Queue`, `Patient Dosing & PRC Sign-Off`,
 *   `High-Risk & AEFI`) while preserving strict branch lock.
 */
export function ClinicalDashboardPage() {
  const outletCtx = useOutletContext() || {};
  const clinicalMode = outletCtx.clinicalMode === 'doctor' ? 'doctor' : 'nurse';

  return clinicalMode === 'doctor' ? <DoctorDashboardPage /> : <NurseDashboardPage />;
}

export default ClinicalDashboardPage;
