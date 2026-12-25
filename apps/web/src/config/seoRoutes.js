import { OFFICIAL_BRANCHES } from './branches.js';

export const SITE_URL = (
  import.meta.env?.VITE_SITE_URL ||
  (typeof process !== 'undefined' ? process?.env?.VITE_SITE_URL : undefined) ||
  'https://victorioabc-coral.vercel.app'
).replace(/\/+$/, '');

export const DEFAULT_OG_IMAGE = `${SITE_URL}/images/og-cover.jpg`;
const ORGANIZATION_ID = `${SITE_URL}/#organization`;

function normalizePathname(pathname = '/') {
  const clean = String(pathname || '/').split('?')[0].split('#')[0].trim();
  if (!clean || clean === '/') return '/';
  return clean.replace(/\/+$/, '') || '/';
}

function buildAbsoluteUrl(canonicalPath = '/') {
  return canonicalPath === '/' ? `${SITE_URL}/` : `${SITE_URL}${canonicalPath}`;
}

function toInternationalPhone(phone = '') {
  const digits = String(phone).replace(/\D/g, '');
  if (digits.length === 11 && digits.startsWith('09')) {
    return `+63${digits.slice(1)}`;
  }
  if (digits.length === 12 && digits.startsWith('639')) {
    return `+${digits}`;
  }
  return phone || undefined;
}

function buildBreadcrumbList(items) {
  return {
    '@type': 'BreadcrumbList',
    itemListElement: items.map((item, idx) => ({
      '@type': 'ListItem',
      position: idx + 1,
      name: item.name,
      item: buildAbsoluteUrl(item.path),
    })),
  };
}

function buildBranchClinicNode(branch) {
  const branchUrl = buildAbsoluteUrl(`/branches/${branch.slug}`);
  return {
    '@type': 'MedicalClinic',
    '@id': `${branchUrl}#clinic`,
    name: branch.name,
    url: branchUrl,
    telephone: toInternationalPhone(branch.phone || branch.contactNumber),
    medicalSpecialty: 'InfectiousDisease',
    parentOrganization: { '@id': ORGANIZATION_ID },
    address: {
      '@type': 'PostalAddress',
      streetAddress: branch.streetAddress || branch.address,
      addressLocality: branch.addressLocality || branch.area,
      addressRegion: branch.addressRegion || '',
      postalCode: branch.postalCode || '',
      addressCountry: 'PH',
    },
    ...(typeof branch.lat === 'number' && typeof branch.lng === 'number'
      ? {
          geo: {
            '@type': 'GeoCoordinates',
            latitude: branch.lat,
            longitude: branch.lng,
          },
        }
      : {}),
    openingHoursSpecification: [
      {
        '@type': 'OpeningHoursSpecification',
        dayOfWeek: [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ],
        opens: '08:00',
        closes: '17:00',
      },
    ],
    ...(branch.mapsUrl ? { hasMap: branch.mapsUrl } : {}),
    ...(branch.facebookUrl ? { sameAs: [branch.facebookUrl] } : {}),
  };
}

function buildOrganizationNode() {
  return {
    '@type': 'MedicalOrganization',
    '@id': ORGANIZATION_ID,
    name: 'Victorio Animal Bite Center',
    alternateName: 'Victorio ABC',
    url: `${SITE_URL}/`,
    logo: `${SITE_URL}/victorio_logo.jpg`,
    image: DEFAULT_OG_IMAGE,
    description:
      'DOH & WHO-aligned multi-branch Anti-Rabies Vaccination (PEP & PrEP), Category III ERIG/HRIG wound infiltration, and Digital QR Pass animal bite clinics across Bulacan, Rizal, and Metro Manila.',
    medicalSpecialty: 'InfectiousDisease',
    areaServed: ['Bulacan', 'Rizal', 'Metro Manila', 'Philippines'],
  };
}

export const PUBLIC_SEO_ROUTES = [
  {
    path: '/',
    title: 'Victorio Animal Bite Center | Multi-Branch Anti-Rabies & Bite Care Clinic',
    description:
      'Walk-in DOH & WHO-aligned Anti-Rabies Vaccination (PEP/PrEP), weight-based Category III ERIG/HRIG infiltration, Tetanus care, and Digital QR Pass across 10 Bulacan, Rizal & Metro Manila branches.',
    ogType: 'website',
    priority: '1.0',
    changefreq: 'weekly',
    isClinicalEducation: false,
  },
  {
    path: '/services',
    title: 'Anti-Rabies PEP, ERIG/HRIG & Bite Care Services | Victorio Animal Bite Center',
    description:
      'Explore WHO-aligned Post-Exposure Prophylaxis (PEP), Pre-Exposure Prophylaxis (PrEP), Category III ERIG/HRIG infiltration, Tetanus Toxoid, and PhilHealth ABTP coverage.',
    ogType: 'website',
    priority: '0.9',
    changefreq: 'weekly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Services',
  },
  {
    path: '/branches',
    title: 'Our 10 Clinic Branches in Bulacan, Rizal & Metro Manila | Victorio ABC',
    description:
      'Find your nearest Victorio Animal Bite Center clinic across Baliwag, Sta. Maria, Meycauayan, DRT, Sto. Niño, Redsoil, Antipolo, Caloocan, Valenzuela, and Novaliches.',
    ogType: 'website',
    priority: '0.9',
    changefreq: 'weekly',
    isClinicalEducation: false,
  },
  {
    path: '/triage-guide',
    title: 'WHO Animal Bite Triage Guide (Category I–III) | Victorio Animal Bite Center',
    description:
      'Learn how WHO Category I, II, and III animal exposures are triaged, essential first-aid wound washing steps, and when urgent ERIG/HRIG and anti-rabies PEP are required.',
    ogType: 'article',
    priority: '0.8',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Triage Guide',
  },
  {
    path: '/roadmap',
    title: 'PEP Vaccination Roadmap (Day 0 to Day 28) | Victorio Animal Bite Center',
    description:
      'Understand your complete Post-Exposure Prophylaxis (PEP) schedule from Day 0 through Day 3, Day 7, Day 14, and Day 28 with cross-branch Digital QR Pass continuity.',
    ogType: 'article',
    priority: '0.8',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Vaccination Roadmap',
  },
  {
    path: '/protocols',
    title: 'DOH & WHO Clinical Bite Care Protocols | Victorio Animal Bite Center',
    description:
      'Review Victorio Animal Bite Center clinical standards for intradermal/intramuscular PEP regimens, weight-based ERIG/HRIG wound infiltration, and cold-chain vaccine integrity.',
    ogType: 'article',
    priority: '0.8',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Clinical Protocols',
  },
  {
    path: '/mobile-app',
    title: 'Victorio ABC Mobile App Guide & Digital QR Pass | Victorio Animal Bite Center',
    description:
      'Book clinic appointments, manage family profiles, and carry a cross-branch Digital QR Vaccination Pass for seamless follow-up doses at any Victorio ABC clinic.',
    ogType: 'website',
    priority: '0.8',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Mobile App Guide',
  },
  {
    path: '/app-download',
    canonicalPath: '/mobile-app',
    title: 'Victorio ABC Mobile App Guide & Digital QR Pass | Victorio Animal Bite Center',
    description:
      'Book clinic appointments, manage family profiles, and carry a cross-branch Digital QR Vaccination Pass for seamless follow-up doses at any Victorio ABC clinic.',
    ogType: 'website',
    priority: '0.8',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'Mobile App Guide',
  },
  {
    path: '/about',
    title: 'About Victorio Animal Bite Center | DOH & WHO-Aligned Bite Care Network',
    description:
      'Meet the clinical team and mission behind Victorio Animal Bite Center — delivering accessible, standardized rabies prevention across Bulacan, Rizal, and Metro Manila.',
    ogType: 'website',
    priority: '0.7',
    changefreq: 'monthly',
    isClinicalEducation: true,
    breadcrumbLabel: 'About Us',
  },
  {
    path: '/faq',
    title: 'Frequently Asked Questions (Rabies PEP, Cost & Walk-Ins) | Victorio ABC',
    description:
      'Answers to common questions about anti-rabies vaccination schedules, Category III ERIG/HRIG, walk-in hours, PhilHealth ABTP, and cross-branch dose continuity.',
    ogType: 'website',
    priority: '0.7',
    changefreq: 'weekly',
    isClinicalEducation: false,
  },
  {
    path: '/partners',
    title: 'Healthcare & Community Partners | Victorio Animal Bite Center',
    description:
      'Discover LGUs, veterinary clinics, schools, and community organizations partnering with Victorio Animal Bite Center for rabies prevention.',
    ogType: 'website',
    priority: '0.6',
    changefreq: 'monthly',
    isClinicalEducation: false,
  },
  {
    path: '/partner-with-us',
    title: 'Partner With Us & Franchise Opportunities | Victorio Animal Bite Center',
    description:
      'Collaborate with Victorio Animal Bite Center for LGU rabies programs, corporate wellness, veterinary referrals, or clinic franchise partnerships.',
    ogType: 'website',
    priority: '0.7',
    changefreq: 'monthly',
    isClinicalEducation: false,
  },
  {
    path: '/careers',
    title: 'Clinical & Nursing Careers | Victorio Animal Bite Center',
    description:
      'Join Victorio Animal Bite Center as a physician, registered nurse, or clinic operations specialist across our Bulacan, Rizal, and Metro Manila branches.',
    ogType: 'website',
    priority: '0.6',
    changefreq: 'monthly',
    isClinicalEducation: false,
  },
  {
    path: '/privacy-policy',
    title: 'Privacy Policy (RA 10173 Data Privacy Act) | Victorio Animal Bite Center',
    description:
      'How Victorio Animal Bite Center protects patient health records, vaccination passes, and personal information in compliance with the Philippine Data Privacy Act (RA 10173).',
    ogType: 'website',
    priority: '0.5',
    changefreq: 'yearly',
    isClinicalEducation: false,
  },
];

const NOINDEX_ROUTES = {
  '/staff-login': {
    title: 'Staff Portal Login | Victorio Animal Bite Center',
    description: 'Authorized Victorio Animal Bite Center clinical and administrative staff portal.',
  },
  '/login': {
    title: 'Staff Portal Login | Victorio Animal Bite Center',
    description: 'Authorized Victorio Animal Bite Center clinical and administrative staff portal.',
  },
  '/portal': {
    title: 'Staff Portal Login | Victorio Animal Bite Center',
    description: 'Authorized Victorio Animal Bite Center clinical and administrative staff portal.',
  },
  '/unauthorized': {
    title: 'Unauthorized Access | Victorio Animal Bite Center',
    description: 'You do not have permission to access this clinical workspace route.',
  },
  '/404': {
    title: 'Page Not Found (404) | Victorio Animal Bite Center',
    description: 'The page you requested could not be found on Victorio Animal Bite Center.',
  },
};

/**
 * Resolves full SEO metadata and JSON-LD structured data for any route.
 * @param {string} pathname
 * @param {object} [options]
 * @param {object} [options.branch] - Normalized branch object for /branches/:slug
 * @param {Array} [options.faqs] - Active FAQ items for /faq FAQPage schema
 */
export function getRouteSeo(pathname = '/', options = {}) {
  const cleanPath = normalizePathname(pathname);

  if (NOINDEX_ROUTES[cleanPath]) {
    const meta = NOINDEX_ROUTES[cleanPath];
    return {
      title: meta.title,
      description: meta.description,
      canonicalPath: cleanPath,
      noindex: true,
      ogType: 'website',
      ogImage: DEFAULT_OG_IMAGE,
      jsonLd: null,
    };
  }

  // Dynamic /branches/:slug route
  if (cleanPath.startsWith('/branches/')) {
    const slug = cleanPath.slice('/branches/'.length);
    const branch =
      options.branch ||
      OFFICIAL_BRANCHES.find((b) => b.slug === slug || b.id === slug) ||
      null;

    if (!branch) {
      return getRouteSeo('/404');
    }

    const canonicalPath = `/branches/${branch.slug}`;
    const locality = branch.addressLocality || branch.area || branch.shortName;
    return {
      title: `${branch.name} | Anti-Rabies & Animal Bite Clinic in ${locality}`,
      description: `Visit ${branch.name} at ${branch.address}. Open daily (${branch.hours}). Walk-in Anti-Rabies PEP/PrEP, Category III ERIG/HRIG infiltration & Tetanus care. Call ${branch.displayPhone || branch.phone}.`,
      canonicalPath,
      noindex: false,
      ogType: 'website',
      ogImage: DEFAULT_OG_IMAGE,
      jsonLd: {
        '@context': 'https://schema.org',
        '@graph': [
          buildOrganizationNode(),
          buildBranchClinicNode(branch),
          buildBreadcrumbList([
            { name: 'Home', path: '/' },
            { name: 'Our Branches', path: '/branches' },
            { name: branch.shortName, path: canonicalPath },
          ]),
        ],
      },
    };
  }

  const route = PUBLIC_SEO_ROUTES.find((r) => r.path === cleanPath);
  if (!route) {
    return getRouteSeo('/404');
  }

  let jsonLd = null;

  if (cleanPath === '/' || cleanPath === '/branches') {
    const clinicNodes = OFFICIAL_BRANCHES.map(buildBranchClinicNode);
    const graph = [buildOrganizationNode(), ...clinicNodes];
    if (cleanPath === '/branches') {
      graph.push(
        buildBreadcrumbList([
          { name: 'Home', path: '/' },
          { name: 'Our Branches', path: '/branches' },
        ])
      );
    }
    jsonLd = {
      '@context': 'https://schema.org',
      '@graph': graph,
    };
  } else if (cleanPath === '/faq') {
    const faqList = Array.isArray(options.faqs) ? options.faqs : [];
    const graph = [
      buildOrganizationNode(),
      buildBreadcrumbList([
        { name: 'Home', path: '/' },
        { name: 'FAQ', path: '/faq' },
      ]),
    ];
    if (faqList.length > 0) {
      graph.push({
        '@type': 'FAQPage',
        mainEntity: faqList
          .filter((item) => item?.question && item?.answer)
          .map((item) => ({
            '@type': 'Question',
            name: String(item.question).trim(),
            acceptedAnswer: {
              '@type': 'Answer',
              text: String(item.answer).trim(),
            },
          })),
      });
    }
    jsonLd = {
      '@context': 'https://schema.org',
      '@graph': graph,
    };
  } else if (route.isClinicalEducation) {
    jsonLd = {
      '@context': 'https://schema.org',
      '@graph': [
        buildOrganizationNode(),
        {
          '@type': 'MedicalWebPage',
          url: buildAbsoluteUrl(route.path),
          name: route.title,
          description: route.description,
          inLanguage: 'en-PH',
          about: {
            '@type': 'MedicalCondition',
            name: 'Rabies Post-Exposure Prophylaxis and Animal Bite Care',
          },
          publisher: { '@id': ORGANIZATION_ID },
        },
        buildBreadcrumbList([
          { name: 'Home', path: '/' },
          { name: route.breadcrumbLabel || route.title, path: route.path },
        ]),
      ],
    };
  } else {
    jsonLd = {
      '@context': 'https://schema.org',
      '@graph': [
        buildOrganizationNode(),
        {
          '@type': 'WebPage',
          url: buildAbsoluteUrl(route.path),
          name: route.title,
          description: route.description,
          inLanguage: 'en-PH',
          isPartOf: { '@id': ORGANIZATION_ID },
        },
      ],
    };
  }

  return {
    title: route.title,
    description: route.description,
    canonicalPath: route.canonicalPath || route.path,
    noindex: false,
    ogType: route.ogType || 'website',
    ogImage: DEFAULT_OG_IMAGE,
    jsonLd,
  };
}
