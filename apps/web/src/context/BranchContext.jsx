import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { useAuth, ROLES, BRANCH_SWITCH_SIGNOUT_MESSAGE } from './AuthContext';
import {
  OFFICIAL_BRANCHES,
  DEFAULT_BRANCH_SLUG,
  BRANCH_STORAGE_KEY,
  BRANCH_MANUAL_OVERRIDE_KEY,
  getBranchBySlug,
  findNearestOfficialBranch,
  normalizeBranchRecord,
} from '../config/branches';

const BranchContext = createContext(null);

function resolveInitialBranchState() {
  if (typeof window === 'undefined') {
    return { slug: DEFAULT_BRANCH_SLUG, hasManualSelection: false };
  }
  try {
    const params = new URLSearchParams(window.location.search);
    const fromQuery = params.get('branch');
    if (fromQuery) {
      const matched = getBranchBySlug(fromQuery);
      window.localStorage.setItem(BRANCH_STORAGE_KEY, matched.slug);
      return { slug: matched.slug, hasManualSelection: true };
    }
    const isManual = window.sessionStorage.getItem(BRANCH_MANUAL_OVERRIDE_KEY) === 'true';
    const fromStorage = window.localStorage.getItem(BRANCH_STORAGE_KEY);
    if (fromStorage) {
      return { slug: getBranchBySlug(fromStorage).slug, hasManualSelection: isManual };
    }
  } catch {
    // Ignore storage errors
  }
  return { slug: DEFAULT_BRANCH_SLUG, hasManualSelection: false };
}

export function BranchProvider({ children }) {
  const { profile, role, isAuthenticated, loading: authLoading, signOut } = useAuth();
  const navigate = useNavigate();
  const hasAutoDetectedRef = useRef(false);

  const [branches, setBranches] = useState(OFFICIAL_BRANCHES);
  const [initialState] = useState(resolveInitialBranchState);
  const [selectedBranchSlug, setSelectedBranchSlugState] = useState(initialState.slug);
  const [hasManualSelection, setHasManualSelection] = useState(
    initialState.hasManualSelection
  );
  const [loadingBranches, setLoadingBranches] = useState(false);

  const [geolocationStatus, setGeolocationStatus] = useState('idle');
  const [nearestBranchSlug, setNearestBranchSlug] = useState(null);

  const enforceBranchSwitchSessionRule = useCallback(
    async (nextBranchSlug) => {
      if (!isAuthenticated || !profile) return;
      const isBranchBoundStaff =
        role === ROLES.DOCTOR || role === ROLES.NURSE || role === ROLES.FRANCHISE;
      const normalizedProfileBranch = profile.branch_id
        ? getBranchBySlug(profile.branch_id, branches).slug
        : null;
      if (isBranchBoundStaff && normalizedProfileBranch && normalizedProfileBranch !== nextBranchSlug) {
        await signOut(BRANCH_SWITCH_SIGNOUT_MESSAGE);
        navigate('/staff-login', { replace: true });
      }
    },
    [isAuthenticated, profile, role, branches, signOut, navigate]
  );

  const persistBranchSlug = useCallback(
    (slug, markManual = false) => {
      const matched = getBranchBySlug(slug, branches);
      setSelectedBranchSlugState(matched.slug);
      if (markManual) {
        setHasManualSelection(true);
      }

      if (typeof window !== 'undefined') {
        try {
          window.localStorage.setItem(BRANCH_STORAGE_KEY, matched.slug);
          if (markManual) {
            window.sessionStorage.setItem(BRANCH_MANUAL_OVERRIDE_KEY, 'true');
          }
          const url = new URL(window.location.href);
          url.searchParams.set('branch', matched.slug);
          window.history.replaceState({}, '', url.toString());
        } catch {
          // Ignore URL/storage errors
        }
      }

      enforceBranchSwitchSessionRule(matched.slug);
    },
    [branches, enforceBranchSwitchSessionRule]
  );

  const syncBranchSilently = useCallback(
    (slugOrId) => {
      if (!slugOrId) return;
      const matched = getBranchBySlug(slugOrId, branches);
      setSelectedBranchSlugState(matched.slug);
      if (typeof window !== 'undefined') {
        try {
          window.localStorage.setItem(BRANCH_STORAGE_KEY, matched.slug);
          const url = new URL(window.location.href);
          url.searchParams.set('branch', matched.slug);
          window.history.replaceState({}, '', url.toString());
        } catch {
          // Ignore URL/storage errors
        }
      }
    },
    [branches]
  );

  // Enforce assigned branch lock on page refresh / restored session for non-admin staff
  useEffect(() => {
    if (!isAuthenticated || !profile) return;
    const isBranchBoundStaff =
      role === ROLES.DOCTOR || role === ROLES.NURSE || role === ROLES.FRANCHISE;
    const normalizedProfileBranch = profile.branch_id
      ? getBranchBySlug(profile.branch_id, branches).slug
      : null;
    if (isBranchBoundStaff && normalizedProfileBranch && normalizedProfileBranch !== selectedBranchSlug) {
      syncBranchSilently(normalizedProfileBranch);
    }
  }, [isAuthenticated, profile, role, branches, selectedBranchSlug, syncBranchSilently]);

  const setSelectedBranchSlug = useCallback(
    (slugOrId) => {
      persistBranchSlug(slugOrId, true);
    },
    [persistBranchSlug]
  );

  const detectNearestBranch = useCallback(
    ({ autoSelect = true } = {}) => {
      if (typeof window === 'undefined' || !navigator?.geolocation) {
        setGeolocationStatus('unavailable');
        return;
      }

      setGeolocationStatus('detecting');
      navigator.geolocation.getCurrentPosition(
        (position) => {
          const { latitude, longitude } = position.coords;
          const result = findNearestOfficialBranch(latitude, longitude, branches);
          if (result?.branch) {
            setNearestBranchSlug(result.branch.slug);
            setGeolocationStatus('detected');
            if (autoSelect) {
              persistBranchSlug(result.branch.slug, false);
            }
          } else {
            setGeolocationStatus('unavailable');
          }
        },
        () => {
          setGeolocationStatus('denied');
        },
        {
          enableHighAccuracy: false,
          timeout: 8000,
          maximumAge: 300000,
        }
      );
    },
    [branches, persistBranchSlug]
  );

  useEffect(() => {
    if (authLoading) return;
    const isBranchBoundStaff =
      isAuthenticated &&
      (role === ROLES.DOCTOR || role === ROLES.NURSE || role === ROLES.FRANCHISE);
    if (isBranchBoundStaff) {
      hasAutoDetectedRef.current = true;
      return;
    }
    if (hasAutoDetectedRef.current) return;
    hasAutoDetectedRef.current = true;
    detectNearestBranch({ autoSelect: !hasManualSelection });
  }, [authLoading, detectNearestBranch, hasManualSelection, isAuthenticated, role]);

  useEffect(() => {
    if (typeof window === 'undefined') return undefined;
    const handlePopState = () => {
      const params = new URLSearchParams(window.location.search);
      const q = params.get('branch');
      if (q) {
        const matched = getBranchBySlug(q, branches);
        setSelectedBranchSlugState(matched.slug);
      }
    };
    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, [branches]);

  const refreshBranches = useCallback(async () => {
    if (!isSupabaseConfigured) {
      setBranches(OFFICIAL_BRANCHES);
      return OFFICIAL_BRANCHES;
    }

    setLoadingBranches(true);
    try {
      const { data, error } = await supabase
        .from('branches')
        .select('id, name, short_name, area, address, phone, hours, maps_query, facebook_url, lat, lng, display_order, is_active')
        .eq('is_active', true)
        .order('display_order', { ascending: true })
        .order('name', { ascending: true });

      if (!error && Array.isArray(data) && data.length > 0) {
        const liveBranches = data.map((row, idx) => normalizeBranchRecord(row, idx));
        setBranches(liveBranches);
        setSelectedBranchSlugState((prev) =>
          liveBranches.some((b) => b.slug === prev) ? prev : liveBranches[0].slug
        );
        return liveBranches;
      }

      setBranches(OFFICIAL_BRANCHES);
      return OFFICIAL_BRANCHES;
    } catch {
      setBranches(OFFICIAL_BRANCHES);
      return OFFICIAL_BRANCHES;
    } finally {
      setLoadingBranches(false);
    }
  }, []);

  useEffect(() => {
    refreshBranches();
  }, [refreshBranches, isAuthenticated]);

  const selectedPublicBranch = useMemo(
    () => getBranchBySlug(selectedBranchSlug, branches),
    [selectedBranchSlug, branches]
  );

  const activeBranchId = selectedPublicBranch.id;
  const activeBranch = selectedPublicBranch;

  const setActiveBranchId = useCallback(
    (branchIdOrSlug) => {
      if (!branchIdOrSlug) return;
      setSelectedBranchSlug(branchIdOrSlug);
    },
    [setSelectedBranchSlug]
  );

  const value = {
    branches,
    publicBranches: branches,
    selectedBranchSlug,
    selectedPublicBranch,
    setSelectedBranchSlug,
    syncBranchSilently,
    activeBranchId,
    activeBranch,
    canSwitchBranch: true,
    loadingBranches,
    refreshBranches,
    setActiveBranchId,
    geolocationStatus,
    nearestBranchSlug,
    isNearestBranchSelected:
      Boolean(nearestBranchSlug) && nearestBranchSlug === selectedPublicBranch.slug,
    detectNearestBranch: () => detectNearestBranch({ autoSelect: true }),
  };

  return <BranchContext.Provider value={value}>{children}</BranchContext.Provider>;
}

export function useBranch() {
  const ctx = useContext(BranchContext);
  if (!ctx) {
    throw new Error('useBranch must be used inside a BranchProvider');
  }
  return ctx;
}
