import { lazy, Suspense, useEffect } from 'react';
import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { ROLES, STAFF_ROLES } from './context/AuthContext';
import { useSiteContent } from './context/SiteContentContext';
import { PublicLayout } from './components/public/PublicLayout';
import { ProtectedRoute, DashboardRedirect } from './components/routing/ProtectedRoute';
import { CookieConsentBanner } from './components/CookieConsentBanner';
import { ErrorBoundary } from './components/ErrorBoundary';
import { BufferLoader } from './components/ui/BufferLoader';
import { HomePage } from './pages/HomePage';

const lazyNamed = (loader, exportName) =>
  lazy(() => loader().then((m) => ({ default: m[exportName] })));

const DashboardLayout = lazyNamed(() => import('./components/dashboard/DashboardLayout'), 'DashboardLayout');
const AdminDashboardPage = lazyNamed(() => import('./pages/dashboards/AdminDashboardPage'), 'AdminDashboardPage');
const ClinicalDashboardPage = lazyNamed(() => import('./pages/dashboards/ClinicalDashboardPage'), 'ClinicalDashboardPage');
const PatientsPage = lazyNamed(() => import('./pages/PatientsPage'), 'PatientsPage');
const TriagePage = lazyNamed(() => import('./pages/TriagePage'), 'TriagePage');
const ClinicalOrdersPage = lazyNamed(() => import('./pages/ClinicalOrdersPage'), 'ClinicalOrdersPage');
const SchedulesPage = lazyNamed(() => import('./pages/SchedulesPage'), 'SchedulesPage');
const LoginPage = lazyNamed(() => import('./pages/LoginPage'), 'LoginPage');
const UnauthorizedPage = lazyNamed(() => import('./pages/UnauthorizedPage'), 'UnauthorizedPage');
const AboutPage = lazyNamed(() => import('./pages/AboutPage'), 'AboutPage');
const ServicesPage = lazyNamed(() => import('./pages/ServicesPage'), 'ServicesPage');
const MobileAppGuidePage = lazyNamed(() => import('./pages/MobileAppGuidePage'), 'MobileAppGuidePage');
const BranchesPage = lazyNamed(() => import('./pages/BranchesPage'), 'BranchesPage');
const BranchDetailPage = lazyNamed(() => import('./pages/BranchDetailPage'), 'BranchDetailPage');
const PartnersPage = lazyNamed(() => import('./pages/PartnersPage'), 'PartnersPage');
const PartnerWithUsPage = lazyNamed(() => import('./pages/PartnerWithUsPage'), 'PartnerWithUsPage');
const RoadmapPage = lazyNamed(() => import('./pages/RoadmapPage'), 'RoadmapPage');
const TriageGuidePage = lazyNamed(() => import('./pages/TriageGuidePage'), 'TriageGuidePage');
const ProtocolsPage = lazyNamed(() => import('./pages/ProtocolsPage'), 'ProtocolsPage');
const CareersPage = lazyNamed(() => import('./pages/CareersPage'), 'CareersPage');
const FaqPage = lazyNamed(() => import('./pages/FaqPage'), 'FaqPage');
const PrivacyPolicyPage = lazyNamed(() => import('./pages/PrivacyPolicyPage'), 'PrivacyPolicyPage');
const NotFoundPage = lazyNamed(() => import('./pages/NotFoundPage'), 'NotFoundPage');

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => {
    window.scrollTo({ top: 0, left: 0, behavior: 'smooth' });
  }, [pathname]);
  return null;
}

function GatedPartnersRoute() {
  const { siteSettings, loading } = useSiteContent();
  if (loading) {
    return <BufferLoader fullScreen={false} message="Loading partners..." />;
  }
  return siteSettings?.show_partners ? <PartnersPage /> : <Navigate to="/" replace />;
}

function GatedFaqRoute() {
  const { siteSettings, loading } = useSiteContent();
  if (loading) {
    return <BufferLoader fullScreen={false} message="Loading FAQ..." />;
  }
  return siteSettings?.show_faq ? <FaqPage /> : <Navigate to="/" replace />;
}

export default function App() {
  return (
    <>
      <ScrollToTop />
      <ErrorBoundary>
        <Suspense fallback={<BufferLoader fullScreen message="Loading page..." />}>
          <Routes>
            {/* Patient-Focused Multi-Page Public Website */}
            <Route element={<PublicLayout />}>
              <Route path="/" element={<HomePage />} />
              <Route path="/services" element={<ServicesPage />} />
              <Route path="/mobile-app" element={<MobileAppGuidePage />} />
              <Route path="/app-download" element={<MobileAppGuidePage />} />
              <Route path="/branches" element={<BranchesPage />} />
              <Route path="/branches/:slug" element={<BranchDetailPage />} />
              <Route path="/partner-with-us" element={<PartnerWithUsPage />} />
              <Route path="/partners" element={<GatedPartnersRoute />} />
              <Route path="/faq" element={<GatedFaqRoute />} />
              <Route path="/contact" element={<Navigate to="/branches" replace />} />
              <Route path="/about" element={<AboutPage />} />
              <Route path="/roadmap" element={<RoadmapPage />} />
              <Route path="/triage-guide" element={<TriageGuidePage />} />
              <Route path="/protocols" element={<ProtocolsPage />} />
              <Route path="/careers" element={<CareersPage />} />
              <Route path="/privacy-policy" element={<PrivacyPolicyPage />} />
            </Route>

            {/* Staff-Only Portal Login & Clean Aliases (/portal and /login -> /staff-login) */}
            <Route path="/staff-login" element={<LoginPage />} />
            <Route path="/login" element={<Navigate to="/staff-login" replace />} />
            <Route path="/portal" element={<Navigate to="/staff-login" replace />} />
            <Route path="/unauthorized" element={<UnauthorizedPage />} />

            {/* Dedicated Staff Workspace (Admin / Doctor / Nurse Only — Zero Public Navbar/Footer) */}
            <Route element={<ProtectedRoute allowedRoles={STAFF_ROLES} />}>
              <Route element={<DashboardLayout />}>
                <Route path="dashboard" element={<DashboardRedirect />} />
                <Route path="settings" element={<DashboardRedirect />} />

                <Route element={<ProtectedRoute allowedRoles={[ROLES.ADMIN]} />}>
                  <Route path="dashboard/admin" element={<AdminDashboardPage />} />
                  <Route path="analytics" element={<Navigate to="/dashboard/admin?tab=matrix" replace />} />
                </Route>

                <Route element={<ProtectedRoute allowedRoles={[ROLES.NURSE, ROLES.DOCTOR, ROLES.FRANCHISE]} />}>
                  <Route path="dashboard/nurse" element={<ClinicalDashboardPage />} />
                  <Route path="dashboard/doctor" element={<ClinicalDashboardPage />} />
                  <Route path="dashboard/clinical" element={<ClinicalDashboardPage />} />
                  <Route path="dashboard/franchise" element={<ClinicalDashboardPage />} />
                </Route>

                <Route path="patients" element={<PatientsPage />} />
                <Route path="triage" element={<TriagePage />} />
                <Route path="clinical-orders" element={<ClinicalOrdersPage />} />
                <Route path="schedules" element={<SchedulesPage />} />
                <Route path="inventory" element={<Navigate to="/dashboard/admin?tab=inventory" replace />} />
                <Route path="audit" element={<Navigate to="/dashboard/admin?tab=audit" replace />} />
              </Route>
            </Route>

            <Route path="*" element={<NotFoundPage />} />
          </Routes>
        </Suspense>
      </ErrorBoundary>

      {/* Classic RA 10173 Cookie Consent Banner */}
      <CookieConsentBanner />
    </>
  );
}
