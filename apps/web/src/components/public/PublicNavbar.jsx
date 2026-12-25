import { useCallback, useEffect, useRef, useState } from 'react';
import { Link, NavLink, useLocation } from 'react-router-dom';
import {
  ChevronDown,
  Check,
  Menu,
  X,
  CalendarClock,
  ShieldCheck,
  Stethoscope,
  LocateFixed,
} from 'lucide-react';
import { useBranch } from '../../context/BranchContext';
import { useSiteContent } from '../../context/SiteContentContext';
import { formatBranchLabel } from '../../config/branches';

const PRIMARY_NAV_LINKS = [
  { to: '/', label: 'Home', end: true },
  { to: '/services', label: 'Services' },
  { to: '/mobile-app', label: 'Mobile App Guide' },
  { to: '/branches', label: 'Our Branches' },
  { to: '/partners', label: 'Partners' },
  { to: '/faq', label: 'FAQ' },
];

const CLINICAL_GUIDE_ITEMS = [
  {
    to: '/triage-guide',
    title: 'Triage Guide',
    subtitle: 'WHO Category I–III exposure breakdown & first-aid steps',
    icon: ShieldCheck,
  },
  {
    to: '/roadmap',
    title: 'Vaccination Roadmap',
    subtitle: 'Patient journey & PEP Day 0–28 milestones',
    icon: CalendarClock,
  },
  {
    to: '/protocols',
    title: 'Clinical Protocols',
    subtitle: 'DOH/WHO PEP, ERIG/HRIG & wound care standards',
    icon: Stethoscope,
  },
];

const GUIDE_PATHS = ['/roadmap', '/triage-guide', '/protocols'];

/**
 * Patch 2.1 Public Navigation Header:
 * - Prominent interactive "You are in: <Branch>" pill button with crisp white/mint ChevronDown.
 * - Top phone number button completely removed (phones live on /branches & footer).
 * - Larger desktop nav links (15px–16px), cursor-reactive radial spotlight, and sliding accent bar.
 * - Strictly patient-focused (zero Staff Login button in header).
 */
export function PublicNavbar() {
  const { pathname } = useLocation();
  const {
    publicBranches,
    selectedPublicBranch,
    setSelectedBranchSlug,
    geolocationStatus,
    detectNearestBranch,
  } = useBranch();
  const { siteSettings } = useSiteContent();

  const visibleNavLinks = PRIMARY_NAV_LINKS.filter((link) => {
    if (link.to === '/partners') return Boolean(siteSettings?.show_partners);
    if (link.to === '/faq') return Boolean(siteSettings?.show_faq);
    return true;
  });

  const [branchDropdownOpen, setBranchDropdownOpen] = useState(false);
  const [guidesDropdownOpen, setGuidesDropdownOpen] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [mobileGuidesOpen, setMobileGuidesOpen] = useState(false);
  const [spotlightActive, setSpotlightActive] = useState(false);

  // Sliding bottom accent indicator state
  const [indicator, setIndicator] = useState({ left: 0, width: 0, opacity: 0 });

  const headerRef = useRef(null);
  const navContainerRef = useRef(null);
  const branchDropdownRef = useRef(null);
  const guidesDropdownRef = useRef(null);

  const isGuideRouteActive = GUIDE_PATHS.includes(pathname);
  const branchSubtext =
    selectedPublicBranch?.branchLabel || formatBranchLabel(selectedPublicBranch);

  const moveIndicatorToEl = useCallback((el) => {
    const container = navContainerRef.current;
    if (!container || !el) return;
    const cRect = container.getBoundingClientRect();
    const eRect = el.getBoundingClientRect();
    setIndicator({
      left: eRect.left - cRect.left + 12,
      width: Math.max(0, eRect.width - 24),
      opacity: 1,
    });
  }, []);

  const anchorIndicatorToActive = useCallback(() => {
    const container = navContainerRef.current;
    if (!container) return;
    const activeEl = container.querySelector('[data-nav-active="true"]');
    if (activeEl) {
      moveIndicatorToEl(activeEl);
    } else {
      setIndicator((prev) => ({ ...prev, opacity: 0 }));
    }
  }, [moveIndicatorToEl]);

  useEffect(() => {
    anchorIndicatorToActive();
    window.addEventListener('resize', anchorIndicatorToActive);
    return () => window.removeEventListener('resize', anchorIndicatorToActive);
  }, [pathname, visibleNavLinks.length, anchorIndicatorToActive]);

  useEffect(() => {
    function handleClickOutside(e) {
      if (branchDropdownRef.current && !branchDropdownRef.current.contains(e.target)) {
        setBranchDropdownOpen(false);
      }
      if (guidesDropdownRef.current && !guidesDropdownRef.current.contains(e.target)) {
        setGuidesDropdownOpen(false);
      }
    }
    function handleKeyDown(e) {
      if (e.key === 'Escape') {
        setBranchDropdownOpen(false);
        setGuidesDropdownOpen(false);
      }
    }
    document.addEventListener('mousedown', handleClickOutside);
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, []);

  const handleHeaderMouseMove = (e) => {
    const el = headerRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    el.style.setProperty('--mx', `${e.clientX - rect.left}px`);
    el.style.setProperty('--my', `${e.clientY - rect.top}px`);
  };

  const handleSelectBranch = (slug) => {
    setSelectedBranchSlug(slug);
    setBranchDropdownOpen(false);
  };

  const navLinkClass = ({ isActive }) =>
    `inline-flex min-h-[46px] items-center rounded-xl px-3.5 xl:px-4 py-2.5 text-[15px] lg:text-base font-semibold whitespace-nowrap transition-all duration-150 motion-reduce:transition-none hover:-translate-y-[1px] active:scale-[0.97] focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2] ${
      isActive
        ? 'bg-white/15 text-[#7CD5C7]'
        : 'text-white/92 hover:bg-white/10 hover:text-[#7CD5C7]'
    }`;

  return (
    <header
      ref={headerRef}
      onMouseMove={handleHeaderMouseMove}
      onMouseEnter={() => setSpotlightActive(true)}
      onMouseLeave={() => setSpotlightActive(false)}
      className="sticky top-0 z-40 w-full border-b border-white/15 bg-[#464B71] text-white shadow-md"
    >
      {/* Pure CSS Cursor-Reactive Radial Spotlight */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 hidden transition-opacity duration-200 motion-reduce:hidden lg:block"
        style={{
          opacity: spotlightActive ? 1 : 0,
          background:
            'radial-gradient(300px circle at var(--mx, 50%) var(--my, 50%), rgba(124, 213, 199, 0.16), transparent 70%)',
        }}
      />

      <div className="relative z-10 flex min-h-[96px] w-full items-center justify-between gap-4 px-4 py-3 sm:px-6 lg:min-h-[108px] lg:px-8 xl:px-12">
        {/* Left Group: Brand Lockup + Prominent Highlighted Branch Switcher Pill */}
        <div className="relative flex shrink-0 flex-col items-start" ref={branchDropdownRef}>
          <Link
            to="/"
            className="group flex shrink-0 items-center gap-3 rounded-2xl focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2]"
          >
            <div className="flex h-13 w-13 shrink-0 items-center justify-center rounded-full border-[3px] border-[#7CD5C7] bg-white p-0.5 shadow-md transition-transform duration-150 group-hover:scale-105 motion-reduce:transition-none sm:h-15 sm:w-15 lg:h-16 lg:w-16">
              <img
                src="/victorio_logo.jpg"
                alt="Victorio Animal Bite Center Logo"
                width={64}
                height={64}
                className="h-full w-full rounded-full object-cover"
              />
            </div>
            <div>
              <span className="block text-lg font-extrabold leading-tight tracking-tight text-white whitespace-nowrap sm:text-2xl lg:text-[24px]">
                Victorio ABC
              </span>
              <span className="block text-xs font-bold text-[#7CD5C7] whitespace-nowrap sm:text-sm">
                Animal Bite Center
              </span>
            </div>
          </Link>

          {/* Highlighted Interactive Branch Switcher Pill Button */}
          <button
            type="button"
            data-testid="navbar-branch-switcher-trigger"
            onClick={() => setBranchDropdownOpen((prev) => !prev)}
            aria-haspopup="menu"
            aria-expanded={branchDropdownOpen}
            aria-label={`Switch clinic branch (currently ${branchSubtext})`}
            className="mt-2 inline-flex cursor-pointer items-center gap-2 rounded-full border border-[#7CD5C7]/60 bg-white/10 px-3.5 py-1.5 text-xs font-medium text-white/95 backdrop-blur-sm transition-all duration-150 hover:border-[#7CD5C7] hover:bg-[#7CD5C7]/20 hover:shadow-[0_0_16px_rgba(124,213,199,0.28)] active:scale-[0.97] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#7CD5C7] motion-reduce:transition-none"
          >
            <span className="relative flex h-2 w-2 shrink-0">
              <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-[#7CD5C7] opacity-75 motion-reduce:animate-none" />
              <span className="relative inline-flex h-2 w-2 rounded-full bg-[#7CD5C7]" />
            </span>
            <span className="whitespace-nowrap">
              You are in:{' '}
              <strong className="font-extrabold text-[#7CD5C7]">{branchSubtext}</strong>
            </span>
            <ChevronDown
              className={`h-4 w-4 shrink-0 stroke-[2.5] text-white transition-transform duration-150 motion-reduce:transition-none ${
                branchDropdownOpen ? 'rotate-180 text-[#7CD5C7]' : ''
              }`}
            />
          </button>

          {branchDropdownOpen && (
            <div
              role="menu"
              aria-label="Select Clinic Branch"
              className="absolute left-0 top-full z-50 mt-2 w-68 rounded-2xl border border-[#DDDCD4] bg-white p-1.5 text-[#464B71] shadow-2xl sm:w-76"
            >
              <div className="max-h-72 space-y-0.5 overflow-y-auto">
                {publicBranches.map((branch) => {
                  const isSelected = branch.slug === selectedPublicBranch.slug;
                  return (
                    <button
                      key={branch.slug}
                      type="button"
                      role="menuitem"
                      onClick={() => handleSelectBranch(branch.slug)}
                      className={`flex min-h-[42px] w-full items-center justify-between gap-2 rounded-xl px-3 py-2 text-left text-xs font-bold transition focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#118AB2] ${
                        isSelected
                          ? 'bg-[#7CD5C7]/25 font-extrabold text-[#464B71]'
                          : 'text-[#464B71]/90 hover:bg-[#F2F2ED]'
                      }`}
                    >
                      <span className="truncate">{branch.shortName}</span>
                      {isSelected && <Check className="h-4 w-4 shrink-0 text-[#118AB2]" />}
                    </button>
                  );
                })}
              </div>

              <div className="mt-1 border-t border-[#F2F2ED] pt-1">
                <button
                  type="button"
                  onClick={() => {
                    detectNearestBranch();
                    setBranchDropdownOpen(false);
                  }}
                  className="flex min-h-[38px] w-full items-center justify-center gap-1.5 rounded-xl px-3 py-1.5 text-[11px] font-bold text-[#118AB2] transition hover:bg-[#EAFBF8]"
                >
                  <LocateFixed className="h-3.5 w-3.5" />
                  <span>
                    {geolocationStatus === 'detecting'
                      ? 'Detecting nearest branch…'
                      : 'Detect nearest branch'}
                  </span>
                </button>
              </div>
            </div>
          )}
        </div>

        {/* Right Group: Scaled-Up Patient NavLinks + Sliding Hover/Active Accent Bar (Zero Phone Pill) */}
        <nav
          ref={navContainerRef}
          onMouseLeave={anchorIndicatorToActive}
          aria-label="Primary Public Navigation"
          className="relative hidden items-center gap-1.5 lg:flex lg:gap-2"
        >
          {visibleNavLinks.map(({ to, label, end }) => {
            const isCurrent = end ? pathname === to : pathname.startsWith(to);
            return (
              <NavLink
                key={to}
                to={to}
                end={end}
                data-nav-active={isCurrent ? 'true' : undefined}
                onMouseEnter={(e) => moveIndicatorToEl(e.currentTarget)}
                className={navLinkClass}
              >
                {label}
              </NavLink>
            );
          })}

          {/* Clinical Guides Dropdown */}
          <div
            className="relative"
            ref={guidesDropdownRef}
            onMouseEnter={(e) => {
              setGuidesDropdownOpen(true);
              moveIndicatorToEl(e.currentTarget);
            }}
            onMouseLeave={() => setGuidesDropdownOpen(false)}
          >
            <button
              type="button"
              data-nav-active={isGuideRouteActive ? 'true' : undefined}
              aria-haspopup="menu"
              aria-expanded={guidesDropdownOpen}
              onClick={() => setGuidesDropdownOpen((prev) => !prev)}
              onKeyDown={(e) => {
                if (e.key === 'Escape') setGuidesDropdownOpen(false);
              }}
              className={`inline-flex min-h-[46px] items-center gap-1.5 rounded-xl px-3.5 xl:px-4 py-2.5 text-[15px] lg:text-base font-semibold whitespace-nowrap transition-all duration-150 motion-reduce:transition-none hover:-translate-y-[1px] active:scale-[0.97] focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2] ${
                isGuideRouteActive || guidesDropdownOpen
                  ? 'bg-white/15 text-[#7CD5C7]'
                  : 'text-white/92 hover:bg-white/10 hover:text-[#7CD5C7]'
              }`}
            >
              <span>Clinical Guides</span>
              <ChevronDown
                className={`h-4 w-4 shrink-0 stroke-[2.5] text-[#7CD5C7] transition-transform duration-150 motion-reduce:transition-none ${
                  guidesDropdownOpen ? 'rotate-180' : ''
                }`}
              />
            </button>

            {guidesDropdownOpen && (
              <div className="absolute right-0 top-full z-50 w-80 pt-2">
                <div
                  role="menu"
                  aria-label="Clinical Guides Submenu"
                  className="space-y-1 rounded-2xl border border-[#DDDCD4] bg-white p-2 text-[#464B71] shadow-2xl"
                >
                  {CLINICAL_GUIDE_ITEMS.map(({ to, title, subtitle, icon: Icon }) => {
                    const isActiveChild = pathname === to;
                    return (
                      <Link
                        key={title}
                        to={to}
                        role="menuitem"
                        onClick={() => setGuidesDropdownOpen(false)}
                        className={`flex min-h-[48px] items-start gap-3 rounded-xl px-3 py-2.5 transition focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2] ${
                          isActiveChild
                            ? 'bg-[#7CD5C7]/30 text-[#464B71] ring-1 ring-[#7CD5C7]'
                            : 'hover:bg-[#F2F2ED]'
                        }`}
                      >
                        <div className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-[#118AB2]/10 text-[#118AB2]">
                          <Icon className="h-4 w-4" />
                        </div>
                        <div className="min-w-0 flex-1">
                          <p className="text-xs font-extrabold text-[#464B71]">{title}</p>
                          <p className="mt-0.5 text-[11px] leading-snug text-[#464B71]/75">
                            {subtitle}
                          </p>
                        </div>
                      </Link>
                    );
                  })}
                </div>
              </div>
            )}
          </div>

          {/* Sliding Bottom Accent Bar */}
          <span
            aria-hidden="true"
            style={{
              left: `${indicator.left}px`,
              width: `${indicator.width}px`,
              opacity: indicator.opacity,
            }}
            className="pointer-events-none absolute -bottom-1 h-[3px] rounded-full bg-[#7CD5C7] transition-all duration-150 ease-out motion-reduce:transition-none"
          />
        </nav>

        {/* Mobile Menu Trigger */}
        <button
          type="button"
          onClick={() => setMobileMenuOpen((prev) => !prev)}
          className="inline-flex min-h-[48px] min-w-[48px] items-center justify-center rounded-xl bg-white/10 p-2.5 text-white hover:bg-white/20 focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-[#118AB2] lg:hidden"
          aria-label="Toggle navigation menu"
          aria-expanded={mobileMenuOpen}
        >
          {mobileMenuOpen ? <X className="h-6 w-6" /> : <Menu className="h-6 w-6" />}
        </button>
      </div>

      {/* Mobile Navigation Drawer (Enlarged Tap Targets, Zero Phone Pill, Zero Staff Login) */}
      {mobileMenuOpen && (
        <div className="border-t border-white/15 bg-[#343857] px-4 pb-5 pt-3 lg:hidden">
          <nav className="flex flex-col space-y-1">
            {visibleNavLinks.map(({ to, label, end }) => (
              <NavLink
                key={to}
                to={to}
                end={end}
                onClick={() => setMobileMenuOpen(false)}
                className={({ isActive }) =>
                  `flex min-h-[48px] items-center rounded-xl px-4 py-3 text-base font-semibold transition ${
                    isActive
                      ? 'bg-[#118AB2] text-white'
                      : 'text-white/92 hover:bg-white/10 hover:text-[#7CD5C7]'
                  }`
                }
              >
                {label}
              </NavLink>
            ))}

            <button
              type="button"
              onClick={() => setMobileGuidesOpen((prev) => !prev)}
              className="flex min-h-[48px] items-center justify-between rounded-xl px-4 py-3 text-base font-semibold text-white/92 hover:bg-white/10"
            >
              <span>Clinical Guides</span>
              <ChevronDown
                className={`h-4 w-4 stroke-[2.5] text-[#7CD5C7] transition-transform duration-150 ${
                  mobileGuidesOpen ? 'rotate-180' : ''
                }`}
              />
            </button>

            {mobileGuidesOpen && (
              <div className="space-y-1 pl-3">
                {CLINICAL_GUIDE_ITEMS.map(({ to, title }) => (
                  <Link
                    key={to}
                    to={to}
                    onClick={() => setMobileMenuOpen(false)}
                    className="flex min-h-[44px] items-center rounded-xl px-3.5 py-2 text-sm font-semibold text-white/85 hover:bg-white/10 hover:text-[#7CD5C7]"
                  >
                    {title}
                  </Link>
                ))}
              </div>
            )}
          </nav>
        </div>
      )}
    </header>
  );
}
