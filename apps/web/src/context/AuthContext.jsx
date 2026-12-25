import { createContext, useContext, useEffect, useRef, useState, useCallback } from 'react';
import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { updateMyProfilePreferences, logStaffSessionEvent } from '../lib/clinicalSupabase';
import {
  BRANCH_STORAGE_KEY,
  DEFAULT_BRANCH_SLUG,
  getBranchBySlug,
} from '../config/branches';

export const ROLES = Object.freeze({
  PATIENT: 'patient',
  NURSE: 'nurse',
  DOCTOR: 'doctor',
  FRANCHISE: 'franchise',
  ADMIN: 'admin',
});

export const STAFF_ROLES = [ROLES.NURSE, ROLES.DOCTOR, ROLES.FRANCHISE, ROLES.ADMIN];

export const ROLE_HOME_PATHS = Object.freeze({
  [ROLES.ADMIN]: '/dashboard/admin',
  [ROLES.NURSE]: '/dashboard/nurse',
  [ROLES.DOCTOR]: '/dashboard/nurse',
  [ROLES.FRANCHISE]: '/dashboard/nurse',
});

export const THEME_STORAGE_KEY = 'victorio_abc_dashboard_theme';
export const NOTIF_PREFS_STORAGE_KEY = 'victorio_abc_notification_prefs';
export const CLINICAL_MODE_STORAGE_KEY = 'victorio_abc_clinical_mode';
export const BRANCH_REROUTE_SESSION_KEY = 'victorio_abc_branch_reroute_notice';
export const IDLE_TIMEOUT_MS = 15 * 60 * 1000;

/** Post-login landing route for authorized staff roles. */
export function getRoleHome(role) {
  return ROLE_HOME_PATHS[String(role || '').toLowerCase()] || '/staff-login';
}

export const CROSS_BRANCH_DENIED_MESSAGE =
  'This account is not assigned to this branch. Please switch to your assigned branch and try again.';

export const BRANCH_SWITCH_SIGNOUT_MESSAGE =
  'Signed out because you switched to a different branch.';

export const PATIENT_PORTAL_DENIED_MESSAGE =
  'Access denied. This portal is for authorized Victorio ABC clinic personnel only. Patients should use the Victorio ABC mobile app.';

function normalizeBranchSlug(val) {
  if (!val) return null;
  const cleaned = String(val).trim();
  if (!cleaned) return null;
  return getBranchBySlug(cleaned).slug;
}

const DEFAULT_NOTIF_PREFS = {
  critical_clinical: true,
  cold_chain: true,
  inventory_alerts: true,
  sound_alerts: false,
};

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [session, setSession] = useState(null);
  const [profile, setProfile] = useState(null);
  const [loading, setLoading] = useState(true);
  const [authError, setAuthError] = useState(null);
  const [bufferMessage, setBufferMessage] = useState(null);
  const [bufferSubmessage, setBufferSubmessage] = useState(null);

  const [dashboardTheme, setDashboardTheme] = useState(() => {
    if (typeof window !== 'undefined') {
      const saved = window.localStorage.getItem(THEME_STORAGE_KEY);
      if (saved === 'dark' || saved === 'light') return saved;
    }
    return 'light';
  });

  const [notificationPrefs, setNotificationPrefs] = useState(() => {
    if (typeof window !== 'undefined') {
      try {
        const raw = window.localStorage.getItem(NOTIF_PREFS_STORAGE_KEY);
        if (raw) return { ...DEFAULT_NOTIF_PREFS, ...JSON.parse(raw) };
      } catch {
        // ignore parse errors
      }
    }
    return DEFAULT_NOTIF_PREFS;
  });

  const validatingRef = useRef(false);

  const runBuffer = useCallback(async (message, minMs = 550) => {
    setBufferMessage(message);
    await new Promise((resolve) => setTimeout(resolve, minMs));
    setBufferMessage(null);
  }, []);

  const queryUserProfile = useCallback(async (authUser) => {
    const userId = typeof authUser === 'string' ? authUser : authUser?.id;
    if (!userId) return null;

    const { data, error } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', userId)
      .maybeSingle();

    if (error || !data) {
      return null;
    }

    const role = String(data.role || 'patient').toLowerCase();
    const prcLicense = data.prc_license_number || data.license_number || null;
    return {
      ...data,
      role,
      branch_id:
        role === ROLES.ADMIN || role === ROLES.PATIENT
          ? normalizeBranchSlug(data.branch_id) || null
          : normalizeBranchSlug(data.branch_id),
      license_number: prcLicense,
      prc_license_number: prcLicense,
      prc_expiry_date: data.prc_expiry_date || '2028-06-30',
      theme_preference: data.theme_preference || 'light',
      must_change_password: Boolean(data.must_change_password),
      notification_prefs: data.notification_prefs || DEFAULT_NOTIF_PREFS,
    };
  }, []);

  const syncProfilePreferencesToState = useCallback((loadedProfile) => {
    if (!loadedProfile) return;
    if (
      loadedProfile.theme_preference === 'dark' ||
      loadedProfile.theme_preference === 'light'
    ) {
      const savedLocal =
        typeof window !== 'undefined'
          ? window.localStorage.getItem(THEME_STORAGE_KEY)
          : null;
      const resolvedTheme = savedLocal || loadedProfile.theme_preference;
      setDashboardTheme(resolvedTheme);
      if (typeof window !== 'undefined') {
        window.localStorage.setItem(THEME_STORAGE_KEY, resolvedTheme);
      }
    }
    if (loadedProfile.notification_prefs) {
      const merged = { ...DEFAULT_NOTIF_PREFS, ...loadedProfile.notification_prefs };
      setNotificationPrefs(merged);
      if (typeof window !== 'undefined') {
        window.localStorage.setItem(NOTIF_PREFS_STORAGE_KEY, JSON.stringify(merged));
      }
    }
    if (
      (loadedProfile.role === ROLES.DOCTOR ||
        loadedProfile.role === ROLES.NURSE ||
        loadedProfile.role === ROLES.FRANCHISE) &&
      loadedProfile.branch_id &&
      typeof window !== 'undefined'
    ) {
      window.localStorage.setItem(BRANCH_STORAGE_KEY, loadedProfile.branch_id);
    }
  }, []);

  useEffect(() => {
    let isMounted = true;

    async function initAuth() {
      if (!isSupabaseConfigured) {
        if (isMounted) setLoading(false);
        return;
      }

      try {
        const {
          data: { session: initialSession },
        } = await supabase.auth.getSession();

        if (!isMounted) return;

        if (initialSession?.user?.id) {
          const loadedProfile = await queryUserProfile(initialSession.user);

          if (
            !loadedProfile ||
            loadedProfile.is_active === false ||
            !STAFF_ROLES.includes(loadedProfile.role)
          ) {
            await supabase.auth.signOut();
            if (isMounted) {
              setSession(null);
              setProfile(null);
            }
          } else if (isMounted) {
            syncProfilePreferencesToState(loadedProfile);
            setSession(initialSession);
            setProfile(loadedProfile);
          }
        } else {
          setSession(null);
          setProfile(null);
        }
      } finally {
        if (isMounted) setLoading(false);
      }
    }

    initAuth();

    if (!isSupabaseConfigured) return undefined;

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange(async (event, nextSession) => {
      if (validatingRef.current) {
        return;
      }

      if (event === 'SIGNED_OUT' || !nextSession?.user?.id) {
        setSession(null);
        setProfile(null);
        return;
      }

      const loadedProfile = await queryUserProfile(nextSession.user);
      if (!loadedProfile || !STAFF_ROLES.includes(loadedProfile.role)) {
        return;
      }

      syncProfilePreferencesToState(loadedProfile);
      setSession(nextSession);
      setProfile(loadedProfile);
    });

    return () => {
      isMounted = false;
      subscription.unsubscribe();
    };
  }, [queryUserProfile, syncProfilePreferencesToState]);

  /**
   * Staff-Only Atomic Sign-In with Automatic Assigned-Branch Reroute:
   * - Keeps full-screen BufferLoader COMPLETELY HIDDEN while validating credentials, profile & branch.
   * - On failure (wrong credentials, inactive profile, patient/non-staff, missing/inactive assigned branch,
   *   or RLS/network error), signs out any partial session and returns a clear error without
   *   ever mounting BufferLoader or mutating the selected public branch.
   * - For branch-bound staff (nurse, doctor, franchise) logging in from a different public branch:
   *   automatically switches active location to their assigned branch, logs enriched STAFF_LOGIN
   *   metadata, shows Stage 1 BufferLoader reroute notice, and passes Stage 2 banner state.
   * - Admin accounts operate globally with zero branch lock or reroute warning.
   */
  const signIn = useCallback(
    async (email, password, activeBranchArg, availableBranches = []) => {
      validatingRef.current = true;
      setAuthError(null);
      setBufferMessage(null);
      setBufferSubmessage(null);

      try {
        const previousBranchObj =
          typeof activeBranchArg === 'string'
            ? getBranchBySlug(activeBranchArg, availableBranches)
            : activeBranchArg ||
              getBranchBySlug(
                typeof window !== 'undefined'
                  ? window.localStorage.getItem(BRANCH_STORAGE_KEY) || DEFAULT_BRANCH_SLUG
                  : DEFAULT_BRANCH_SLUG,
                availableBranches
              );
        const previousBranchId = previousBranchObj?.id || previousBranchObj?.slug || null;
        const previousBranchName =
          previousBranchObj?.shortName ||
          previousBranchObj?.short_name ||
          previousBranchObj?.name ||
          previousBranchId ||
          'previous branch';

        if (!isSupabaseConfigured) {
          const msg =
            'Supabase is not configured for this build. Verify VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY in Vercel Project Settings.';
          setAuthError(msg);
          return { ok: false, error: msg };
        }

        const { data, error } = await supabase.auth.signInWithPassword({
          email: String(email || '').trim().toLowerCase(),
          password,
        });

        if (error || !data?.user) {
          const rawMsg = String(error?.message || '');
          const msg = /failed to fetch|networkerror/i.test(rawMsg)
            ? 'Cannot reach Supabase Auth server. Check your internet connection and verify VITE_SUPABASE_URL in Vercel Project Settings.'
            : rawMsg && !/invalid login credentials/i.test(rawMsg)
              ? rawMsg
              : 'Invalid email or password. Please verify your staff credentials and try again.';
          setAuthError(msg);
          return { ok: false, error: msg };
        }

        const loadedProfile = await queryUserProfile(data.user);
        if (!loadedProfile || loadedProfile.is_active === false) {
          await supabase.auth.signOut().catch(() => {});
          setSession(null);
          setProfile(null);
          const msg =
            loadedProfile?.is_active === false
              ? 'This staff account is currently deactivated. Contact your clinic administrator.'
              : 'Staff profile is not configured in public.profiles. Contact your clinic administrator.';
          setAuthError(msg);
          return { ok: false, error: msg };
        }

        const resolvedRole = String(loadedProfile.role || 'patient').toLowerCase();

        // Reject patient or non-staff accounts immediately on /staff-login
        if (!STAFF_ROLES.includes(resolvedRole)) {
          await supabase.auth.signOut().catch(() => {});
          setSession(null);
          setProfile(null);
          setAuthError(PATIENT_PORTAL_DENIED_MESSAGE);
          return {
            ok: false,
            error: PATIENT_PORTAL_DENIED_MESSAGE,
          };
        }

        const isBranchBoundStaff =
          resolvedRole === ROLES.DOCTOR ||
          resolvedRole === ROLES.NURSE ||
          resolvedRole === ROLES.FRANCHISE;

        let assignedBranch = null;
        let rerouteNotice = null;

        if (isBranchBoundStaff) {
          const rawAssignedId = loadedProfile.branch_id
            ? String(loadedProfile.branch_id).trim()
            : '';

          if (!rawAssignedId) {
            await supabase.auth.signOut().catch(() => {});
            setSession(null);
            setProfile(null);
            const msg =
              'No active branch is assigned to this staff account. Please contact Administration.';
            setAuthError(msg);
            return { ok: false, error: msg };
          }

          const branchPool = Array.isArray(availableBranches) ? availableBranches : [];
          let matchedBranch = branchPool.find(
            (b) => b && (b.id === rawAssignedId || b.slug === rawAssignedId) && b.is_active !== false
          );

          // Cold-load / hydration safety: query live public.branches directly if not in BranchContext yet
          if (!matchedBranch) {
            const { data: dbBranch, error: dbBranchErr } = await supabase
              .from('branches')
              .select('id, name, short_name, area, is_active')
              .eq('id', rawAssignedId)
              .maybeSingle();

            if (!dbBranchErr && dbBranch && dbBranch.is_active !== false) {
              matchedBranch = {
                id: dbBranch.id,
                slug: dbBranch.id,
                name: dbBranch.name,
                shortName: dbBranch.short_name || dbBranch.name,
                short_name: dbBranch.short_name || dbBranch.name,
                area: dbBranch.area || dbBranch.short_name || dbBranch.name,
                is_active: true,
              };
            }
          }

          if (!matchedBranch) {
            await supabase.auth.signOut().catch(() => {});
            setSession(null);
            setProfile(null);
            const msg =
              'No active branch is assigned to this staff account. Please contact Administration.';
            setAuthError(msg);
            return { ok: false, error: msg };
          }

          assignedBranch = matchedBranch;
          const assignedBranchName =
            assignedBranch.shortName || assignedBranch.short_name || assignedBranch.name || assignedBranch.id;
          const wasRerouted = !previousBranchId || previousBranchId !== assignedBranch.id;

          if (typeof window !== 'undefined') {
            try {
              window.localStorage.setItem(BRANCH_STORAGE_KEY, assignedBranch.id);
              if (wasRerouted) {
                rerouteNotice = {
                  branchRerouted: true,
                  fromBranchId: previousBranchId,
                  fromBranchName: previousBranchName,
                  toBranchId: assignedBranch.id,
                  toBranchName: assignedBranchName,
                };
                window.sessionStorage.setItem(
                  BRANCH_REROUTE_SESSION_KEY,
                  JSON.stringify(rerouteNotice)
                );
              } else {
                window.sessionStorage.removeItem(BRANCH_REROUTE_SESSION_KEY);
              }
            } catch {
              // Ignore storage errors
            }
          }

          await logStaffSessionEvent('STAFF_LOGIN', {
            was_rerouted: wasRerouted,
            from_branch_id: previousBranchId,
            from_branch_name: previousBranchName,
            to_branch_id: assignedBranch.id,
            to_branch_name: assignedBranchName,
          });

          if (wasRerouted) {
            const prefersReducedMotion =
              typeof window !== 'undefined' &&
              window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
            setBufferMessage(`Rerouting to ${assignedBranchName} Branch...`);
            setBufferSubmessage(
              `Your account is assigned to ${assignedBranchName}. Automatically switching your location from ${previousBranchName}.`
            );
            await new Promise((r) => setTimeout(r, prefersReducedMotion ? 250 : 1400));
          } else {
            setBufferMessage('Signing in to Victorio ABC Workspace...');
            setBufferSubmessage(null);
            await new Promise((r) => setTimeout(r, 450));
          }
        } else {
          // Admin account: global multi-branch access, no reroute banner
          if (typeof window !== 'undefined') {
            try {
              window.sessionStorage.removeItem(BRANCH_REROUTE_SESSION_KEY);
            } catch {
              // Ignore storage errors
            }
          }
          await logStaffSessionEvent('STAFF_LOGIN', {
            was_rerouted: false,
            scope: 'all_branches',
          });
          setBufferMessage('Signing in to Victorio ABC Workspace...');
          setBufferSubmessage(null);
          await new Promise((r) => setTimeout(r, 450));
        }

        syncProfilePreferencesToState(loadedProfile);
        setSession(data.session);
        setProfile(loadedProfile);
        return {
          ok: true,
          role: resolvedRole,
          profile: loadedProfile,
          session: data.session,
          user: data.user,
          assignedBranch,
          rerouteNotice,
        };
      } catch (err) {
        await supabase.auth.signOut().catch(() => {});
        setSession(null);
        setProfile(null);
        const rawMsg = String(err?.message || '');
        const msg = /failed to fetch|networkerror/i.test(rawMsg)
          ? 'Cannot reach Supabase Auth server. Check your internet connection and verify VITE_SUPABASE_URL in Vercel Project Settings.'
          : rawMsg || 'Unable to reach Supabase authentication. Check your network and try again.';
        setAuthError(msg);
        return { ok: false, error: msg };
      } finally {
        setBufferMessage(null);
        setBufferSubmessage(null);
        validatingRef.current = false;
      }
    },
    [queryUserProfile, syncProfilePreferencesToState]
  );

  const signOut = useCallback(async (reasonMessage = null, auditMetadata = {}) => {
    validatingRef.current = true;
    setBufferMessage('Signing out of clinical workspace...');
    try {
      const startMs = Date.now();
      if (isSupabaseConfigured) {
        await logStaffSessionEvent('STAFF_LOGOUT', auditMetadata);
        await supabase.auth.signOut();
      }
      const elapsed = Date.now() - startMs;
      if (elapsed < 550) {
        await new Promise((r) => setTimeout(r, 550 - elapsed));
      }
      setSession(null);
      setProfile(null);
      if (typeof window !== 'undefined') {
        try {
          window.localStorage.removeItem(CLINICAL_MODE_STORAGE_KEY);
          window.sessionStorage.removeItem(BRANCH_REROUTE_SESSION_KEY);
        } catch {
          // Ignore storage errors
        }
      }
      if (typeof reasonMessage === 'string' && reasonMessage.trim()) {
        setAuthError(reasonMessage.trim());
      } else {
        setAuthError(null);
      }
    } finally {
      setBufferMessage(null);
      validatingRef.current = false;
    }
  }, []);

  const updatePreferences = useCallback(
    async ({ theme_preference, notification_prefs }) => {
      if (theme_preference === 'dark' || theme_preference === 'light') {
        setDashboardTheme(theme_preference);
        if (typeof window !== 'undefined') {
          window.localStorage.setItem(THEME_STORAGE_KEY, theme_preference);
        }
      }
      if (notification_prefs) {
        setNotificationPrefs((prev) => {
          const next = { ...prev, ...notification_prefs };
          if (typeof window !== 'undefined') {
            window.localStorage.setItem(NOTIF_PREFS_STORAGE_KEY, JSON.stringify(next));
          }
          return next;
        });
      }

      try {
        const res = await updateMyProfilePreferences(
          theme_preference || null,
          notification_prefs || null
        );
        if (res?.profile) {
          setProfile((prev) => ({ ...prev, ...res.profile }));
        }
      } catch {
        // Local preference state is already updated
      }
    },
    []
  );

  const toggleDashboardTheme = useCallback(() => {
    const next = dashboardTheme === 'dark' ? 'light' : 'dark';
    updatePreferences({ theme_preference: next });
  }, [dashboardTheme, updatePreferences]);

  const clearAuthError = useCallback(() => {
    setAuthError(null);
  }, []);

  const refreshProfile = useCallback(async () => {
    if (!session?.user) return null;
    const loaded = await queryUserProfile(session.user);
    if (loaded) {
      setProfile(loaded);
    }
    return loaded;
  }, [session, queryUserProfile]);

  const role = profile?.role ? String(profile.role).toLowerCase() : null;
  const isAuthenticated = Boolean(
    session?.user && profile && STAFF_ROLES.includes(role)
  );

  // F-79: 15-minute inactivity auto-logout for authenticated staff sessions
  useEffect(() => {
    if (!isAuthenticated || typeof window === 'undefined') return undefined;

    let lastActivityAt = Date.now();
    let lastThrottleAt = 0;
    let idleTimerId = null;
    let signedOutByIdle = false;

    const triggerIdleLogout = () => {
      if (signedOutByIdle) return;
      signedOutByIdle = true;
      signOut('Signed out due to 15 minutes of inactivity.', {
        reason: 'idle_timeout',
      });
    };

    const scheduleIdleTimer = () => {
      if (idleTimerId !== null) {
        window.clearTimeout(idleTimerId);
      }
      const elapsed = Date.now() - lastActivityAt;
      const remaining = IDLE_TIMEOUT_MS - elapsed;
      if (remaining <= 0) {
        triggerIdleLogout();
        return;
      }
      idleTimerId = window.setTimeout(triggerIdleLogout, remaining);
    };

    const handleActivity = () => {
      const now = Date.now();
      if (now - lastThrottleAt < 5000) return;
      lastThrottleAt = now;
      lastActivityAt = now;
      scheduleIdleTimer();
    };

    const handleVisibilityChange = () => {
      if (document.visibilityState === 'visible') {
        if (Date.now() - lastActivityAt >= IDLE_TIMEOUT_MS) {
          triggerIdleLogout();
        } else {
          scheduleIdleTimer();
        }
      }
    };

    const activityEvents = ['mousemove', 'mousedown', 'keydown', 'touchstart', 'scroll'];
    for (const evt of activityEvents) {
      window.addEventListener(evt, handleActivity, { passive: true });
    }
    document.addEventListener('visibilitychange', handleVisibilityChange);
    scheduleIdleTimer();

    return () => {
      if (idleTimerId !== null) {
        window.clearTimeout(idleTimerId);
      }
      for (const evt of activityEvents) {
        window.removeEventListener(evt, handleActivity);
      }
      document.removeEventListener('visibilitychange', handleVisibilityChange);
    };
  }, [isAuthenticated, signOut]);

  return (
    <AuthContext.Provider
      value={{
        session,
        user: session?.user ?? null,
        profile,
        role,
        loading,
        isAuthenticated,
        isSupabaseConfigured,
        authError,
        bufferMessage,
        bufferSubmessage,
        runBuffer,
        dashboardTheme,
        isDark: dashboardTheme === 'dark',
        toggleDashboardTheme,
        notificationPrefs,
        updatePreferences,
        refreshProfile,
        clearAuthError,
        signIn,
        signOut,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return ctx;
}
