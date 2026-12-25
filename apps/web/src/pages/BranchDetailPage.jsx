import { useMemo } from 'react';
import { Link, useParams } from 'react-router-dom';
import {
  MapPin,
  PhoneCall,
  Clock,
  ExternalLink,
  ShieldCheck,
  Syringe,
  Stethoscope,
  ArrowLeft,
  CheckCircle2,
  Building2,
} from 'lucide-react';
import { useBranch } from '../context/BranchContext';
import { OFFICIAL_BRANCHES, formatPhoneDisplay } from '../config/branches';
import { getRouteSeo } from '../config/seoRoutes';
import { usePageMeta } from '../hooks/usePageMeta';
import { NotFoundPage } from './NotFoundPage';

const CLINIC_SERVICES = [
  {
    title: 'Anti-Rabies PEP Vaccination',
    detail: 'WHO-aligned intradermal & intramuscular Post-Exposure Prophylaxis (Day 0, 3, 7, 14, 28) with cross-branch Digital QR Pass continuity.',
    icon: Syringe,
  },
  {
    title: 'Category III ERIG / HRIG Infiltration',
    detail: 'Weight-based Equine or Human Rabies Immunoglobulin wound infiltration for deep, bleeding, or mucosal exposures.',
    icon: ShieldCheck,
  },
  {
    title: 'PrEP & Tetanus Prophylaxis',
    detail: 'Pre-Exposure Prophylaxis for pet owners, veterinarians & travelers, plus Tetanus Toxoid (TT) & ATS wound care.',
    icon: Stethoscope,
  },
];

export function BranchDetailPage() {
  const { slug } = useParams();
  const {
    publicBranches,
    selectedPublicBranch,
    setSelectedBranchSlug,
  } = useBranch();

  const branchList = useMemo(
    () => (Array.isArray(publicBranches) && publicBranches.length > 0 ? publicBranches : OFFICIAL_BRANCHES),
    [publicBranches]
  );

  const branch = useMemo(() => {
    const cleanSlug = String(slug || '').trim().toLowerCase();
    return branchList.find(
      (b) => b.slug?.toLowerCase() === cleanSlug || b.id?.toLowerCase() === cleanSlug
    ) || null;
  }, [branchList, slug]);

  const seoConfig = useMemo(
    () =>
      branch
        ? getRouteSeo(`/branches/${branch.slug}`, { branch })
        : getRouteSeo('/404'),
    [branch]
  );

  usePageMeta(seoConfig);

  if (!branch) {
    return <NotFoundPage />;
  }

  const siblingBranches = branchList.filter((b) => b.slug !== branch.slug);
  const isCurrentActive = selectedPublicBranch?.slug === branch.slug;
  const formattedPhone = branch.displayPhone || formatPhoneDisplay(branch.phone || branch.contactNumber);

  return (
    <div className="mx-auto max-w-6xl px-4 py-10 sm:px-6 lg:px-8 lg:py-14">
      <nav aria-label="Breadcrumb" className="mb-6 flex items-center gap-2 text-xs font-bold text-[#464B71]/75">
        <Link to="/" className="hover:text-[#118AB2] hover:underline">
          Home
        </Link>
        <span>/</span>
        <Link to="/branches" className="hover:text-[#118AB2] hover:underline">
          Our Branches
        </Link>
        <span>/</span>
        <span className="text-[#464B71]">{branch.shortName}</span>
      </nav>

      {/* Main Clinic NAP & Hero Card */}
      <section className="rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-lg sm:p-10">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <span className="inline-flex items-center gap-1.5 rounded-full bg-[#7CD5C7]/25 px-3 py-1 text-xs font-extrabold text-[#464B71]">
              <Building2 className="h-3.5 w-3.5 text-[#118AB2]" />
              <span>Official Victorio ABC Clinic</span>
            </span>
            <h1 className="mt-3 text-3xl font-extrabold tracking-tight text-[#464B71] sm:text-4xl">
              {branch.name}
            </h1>
            <p className="mt-2 text-sm font-semibold text-[#118AB2]">
              {branch.municipality || branch.area} • Walk-In Anti-Rabies &amp; Bite Care Center
            </p>
          </div>

          <button
            type="button"
            onClick={() => setSelectedBranchSlug(branch.slug)}
            className={`inline-flex min-h-[44px] items-center gap-2 rounded-xl px-4 py-2 text-xs font-extrabold transition ${
              isCurrentActive
                ? 'bg-[#7CD5C7]/30 text-[#464B71] ring-1 ring-[#7CD5C7]'
                : 'bg-[#464B71] text-white hover:bg-[#343857]'
            }`}
          >
            <CheckCircle2 className="h-4 w-4 text-[#118AB2]" />
            <span>{isCurrentActive ? 'Active Selected Branch' : 'Set as Active Branch'}</span>
          </button>
        </div>

        {/* Verified NAP Grid */}
        <div className="mt-8 grid gap-4 md:grid-cols-3">
          <div className="rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/60 p-4">
            <div className="flex items-center gap-2 text-xs font-extrabold uppercase tracking-wider text-[#118AB2]">
              <MapPin className="h-4 w-4" />
              <span>Clinic Address</span>
            </div>
            <p className="mt-2 text-sm font-bold text-[#464B71]">{branch.address}</p>
            {(branch.addressLocality || branch.addressRegion || branch.postalCode) && (
              <p className="mt-1 text-xs text-[#464B71]/75">
                {[branch.addressLocality, branch.addressRegion, branch.postalCode]
                  .filter(Boolean)
                  .join(', ')}
              </p>
            )}
          </div>

          <div className="rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/60 p-4">
            <div className="flex items-center gap-2 text-xs font-extrabold uppercase tracking-wider text-[#118AB2]">
              <PhoneCall className="h-4 w-4" />
              <span>Clinic Hotline</span>
            </div>
            <a
              href={`tel:${branch.phone || branch.contactNumber}`}
              className="mt-2 inline-block text-lg font-extrabold text-[#464B71] hover:text-[#118AB2] hover:underline"
            >
              {formattedPhone}
            </a>
            <p className="mt-1 text-xs text-[#464B71]/75">Direct walk-in &amp; triage inquiries</p>
          </div>

          <div className="rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/60 p-4">
            <div className="flex items-center gap-2 text-xs font-extrabold uppercase tracking-wider text-[#118AB2]">
              <Clock className="h-4 w-4" />
              <span>Operating Hours</span>
            </div>
            <p className="mt-2 text-sm font-bold text-[#464B71]">{branch.hours}</p>
            <p className="mt-1 text-xs text-[#464B71]/75">No appointment needed for Day 0</p>
          </div>
        </div>

        {/* Action Links */}
        <div className="mt-6 flex flex-wrap items-center gap-3">
          <a
            href={branch.mapsUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex min-h-[46px] items-center gap-2 rounded-xl bg-[#118AB2] px-5 py-2.5 text-sm font-bold text-white shadow-sm transition hover:bg-[#0D6E8E]"
          >
            <MapPin className="h-4 w-4" />
            <span>Open in Google Maps</span>
            <ExternalLink className="h-4 w-4" />
          </a>

          {branch.facebookUrl && (
            <a
              href={branch.facebookUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex min-h-[46px] items-center gap-2 rounded-xl border border-[#DDDCD4] bg-white px-5 py-2.5 text-sm font-bold text-[#464B71] transition hover:bg-[#F2F2ED]"
            >
              <span>Official Facebook Page</span>
              <ExternalLink className="h-4 w-4 text-[#118AB2]" />
            </a>
          )}

          <Link
            to="/branches"
            className="inline-flex min-h-[46px] items-center gap-2 rounded-xl border border-[#DDDCD4] bg-[#F2F2ED] px-4 py-2.5 text-sm font-bold text-[#464B71] transition hover:bg-[#E7E6DD]"
          >
            <ArrowLeft className="h-4 w-4" />
            <span>All Branches</span>
          </Link>
        </div>
      </section>

      {/* PEP / ERIG / PrEP Services Overview */}
      <section className="mt-10">
        <h2 className="text-2xl font-extrabold tracking-tight text-[#464B71]">
          Available Clinical Services at {branch.shortName}
        </h2>
        <p className="mt-1.5 text-sm text-[#464B71]/80">
          Standardized DOH &amp; WHO-aligned animal bite care with cold-chain protected vaccines and PhilHealth ABTP support.
        </p>

        <div className="mt-5 grid gap-5 md:grid-cols-3">
          {CLINIC_SERVICES.map(({ title, detail, icon: Icon }) => (
            <div
              key={title}
              className="rounded-2xl border border-[#DDDCD4] bg-white p-6 shadow-sm"
            >
              <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-[#118AB2]/10 text-[#118AB2]">
                <Icon className="h-5 w-5" />
              </div>
              <h3 className="mt-4 text-base font-extrabold text-[#464B71]">{title}</h3>
              <p className="mt-2 text-xs leading-relaxed text-[#464B71]/80">{detail}</p>
            </div>
          ))}
        </div>
      </section>

      {/* Sibling Branches */}
      <section className="mt-12 rounded-3xl border border-[#DDDCD4] bg-white p-6 shadow-sm sm:p-8">
        <h2 className="text-xl font-extrabold text-[#464B71]">
          Other Victorio Animal Bite Center Branches
        </h2>
        <p className="mt-1 text-xs text-[#464B71]/75">
          Continue your PEP Day 3, 7, 14, or 28 follow-up doses at any of our {branchList.length} clinics.
        </p>

        <div className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {siblingBranches.map((sib) => (
            <Link
              key={sib.slug}
              to={`/branches/${sib.slug}`}
              className="flex items-center justify-between gap-3 rounded-2xl border border-[#DDDCD4] bg-[#F2F2ED]/60 px-4 py-3 transition hover:border-[#118AB2] hover:bg-[#EAFBF8]"
            >
              <div className="min-w-0">
                <p className="truncate text-sm font-extrabold text-[#464B71]">{sib.shortName}</p>
                <p className="truncate text-xs text-[#464B71]/75">{sib.municipality || sib.area}</p>
              </div>
              <span className="shrink-0 text-xs font-bold text-[#118AB2]">View &rarr;</span>
            </Link>
          ))}
        </div>
      </section>
    </div>
  );
}
