import { useCallback, useEffect, useState } from 'react';
import { api } from '../lib/api';
import {
  addInventoryBatch as addInventoryBatchSupa,
  administerPepDose as administerPepDoseSupa,
  createClinicalCaseRecord,
  createPatientRecord,
  deleteInventoryBatch as deleteInventoryBatchSupa,
  fetchBranchCases,
  fetchBranchDoses,
  fetchBranchInventory,
  fetchBranchPatients,
  getBranchDashboardSummary,
  rescheduleOrMissPepDose,
  subscribeBranchClinicalRealtime,
  updateClinicalCaseRecord,
  updateInventoryBatch as updateInventoryBatchSupa,
  updatePatientRecord,
} from '../lib/clinicalSupabase';

/**
 * Live clinical data hook for Admin, Nurse, and Doctor dashboards.
 * Uses direct Supabase RLS + Phase 5A RPCs + Realtime for clinical branch data,
 * and keeps admin staff management on `/api/v1/admin/staff`.
 */
export function useClinicalBranchData(branchId = 'santa-maria', { isAdmin = false } = {}) {
  const resolvedBranchId = branchId || 'santa-maria';

  const [summary, setSummary] = useState({
    totalPatients: 0,
    totalCases: 0,
    activeCases: 0,
    nurseQueue: 0,
    doctorQueue: 0,
    completedCases: 0,
    todayDueDoses: 0,
    todayCompletedDoses: 0,
    missedDoses: 0,
    lowStockCount: 0,
    activeStaffCount: 0,
  });
  const [staff, setStaff] = useState([]);
  const [allStaff, setAllStaff] = useState([]);
  const [inventory, setInventory] = useState([]);
  const [cases, setCases] = useState([]);
  const [doses, setDoses] = useState([]);
  const [patients, setPatients] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadData = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const clinicalRequests = [
        getBranchDashboardSummary(resolvedBranchId),
        fetchBranchInventory(resolvedBranchId),
        fetchBranchCases(resolvedBranchId),
        fetchBranchDoses(resolvedBranchId),
        fetchBranchPatients(resolvedBranchId),
      ];

      const adminRequests = isAdmin
        ? [
            api.get('/admin/staff', { params: { branch_id: resolvedBranchId } }),
            api.get('/admin/staff', { params: { branch_id: 'all' } }),
          ]
        : [];

      const [sumData, invData, casesData, dosesData, patData, branchStaffRes, allStaffRes] =
        await Promise.all([...clinicalRequests, ...adminRequests]);

      if (sumData) setSummary(sumData);
      setInventory(invData || []);
      setCases(casesData || []);
      setDoses(dosesData || []);
      setPatients(patData || []);

      if (isAdmin) {
        setStaff(branchStaffRes?.data?.staff || []);
        setAllStaff(allStaffRes?.data?.staff || []);
      }
    } catch (err) {
      setError(err.userMessage || err.message || 'Failed to load live branch data.');
    } finally {
      setLoading(false);
    }
  }, [resolvedBranchId, isAdmin]);

  useEffect(() => {
    loadData();
    const unsubscribe = subscribeBranchClinicalRealtime(resolvedBranchId, () => {
      loadData();
    });
    return () => unsubscribe();
  }, [loadData, resolvedBranchId]);

  // Admin: Staff CRUD (stays on consolidated /api/v1/admin/staff)
  const createStaffAccount = async (payload) => {
    const res = await api.post('/admin/staff', {
      ...payload,
      branch_id: payload.role === 'admin' ? null : payload.branch_id || resolvedBranchId,
    });
    await loadData();
    return res.data?.staff || res.data?.data;
  };

  const updateStaffAccount = async (id, payload) => {
    const res = await api.patch(`/admin/staff/${id}`, payload);
    await loadData();
    return res.data?.staff || res.data?.data;
  };

  // Inventory CRUD
  const addInventoryBatch = async (payload) => {
    const created = await addInventoryBatchSupa(resolvedBranchId, payload);
    await loadData();
    return created;
  };

  const updateInventoryBatch = async (id, payload) => {
    const updated = await updateInventoryBatchSupa(id, payload);
    await loadData();
    return updated;
  };

  const deleteInventoryBatch = async (id) => {
    await deleteInventoryBatchSupa(id);
    await loadData();
  };

  // Patients & Walk-In Intake CRUD
  const createWalkInPatient = async (payload) => {
    const created = await createPatientRecord(resolvedBranchId, payload);
    await loadData();
    return created;
  };

  const updatePatientInfo = async (id, payload) => {
    const updated = await updatePatientRecord(id, payload);
    await loadData();
    return updated;
  };

  // Clinical Cases CRUD
  const createClinicalCase = async (payload) => {
    const created = await createClinicalCaseRecord(resolvedBranchId, payload);
    await loadData();
    return created;
  };

  const updateClinicalCase = async (id, payload) => {
    const updated = await updateClinicalCaseRecord(id, payload);
    await loadData();
    return updated;
  };

  // PEP Doses CRUD
  const administerPepDose = async (id, payload = {}) => {
    const res = await administerPepDoseSupa(
      id,
      payload.reconstituted_vial_id || payload.vial_id || null,
      payload.notes || payload.administration_notes || ''
    );
    await loadData();
    return res?.dose || res;
  };

  const missOrReschedulePepDose = async (id, payload = {}) => {
    const status = payload.status || (payload.scheduled_date ? 'scheduled' : 'missed');
    const res = await rescheduleOrMissPepDose(id, status, payload.scheduled_date || null);
    await loadData();
    return res?.dose || res;
  };

  return {
    branchId: resolvedBranchId,
    summary,
    staff,
    allStaff,
    inventory,
    cases,
    doses,
    patients,
    loading,
    error,
    refresh: loadData,
    createStaffAccount,
    updateStaffAccount,
    addInventoryBatch,
    updateInventoryBatch,
    deleteInventoryBatch,
    createWalkInPatient,
    updatePatientInfo,
    createClinicalCase,
    updateClinicalCase,
    administerPepDose,
    missOrReschedulePepDose,
  };
}

export default useClinicalBranchData;
