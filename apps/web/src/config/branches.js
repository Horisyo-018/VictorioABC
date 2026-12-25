export function resolveRuntimeApiBaseUrl() {
  const envUrl = import.meta.env?.VITE_API_URL || '';
  if (typeof window !== 'undefined') {
    const host = window.location.hostname;
    const isLocalHost = host === 'localhost' || host === '127.0.0.1';
    if (!isLocalHost) {
      if (!envUrl || envUrl.includes('localhost') || envUrl.includes('127.0.0.1')) {
        return '/api/v1';
      }
      return envUrl;
    }
  }
  if (import.meta.env?.PROD && (envUrl.includes('localhost') || envUrl.includes('127.0.0.1'))) {
    return '/api/v1';
  }
  return envUrl || '/api/v1';
}

const DEFAULT_API_BASE_URL = resolveRuntimeApiBaseUrl();

/**
 * Formats an 11-digit Philippine mobile number (e.g. "09454378284") into
 * human-readable "0945 437 8284" spacing while preserving raw digits for tel: links.
 */
export function formatPhoneDisplay(phone = '') {
  const digits = String(phone).replace(/\D/g, '');
  if (digits.length === 11 && digits.startsWith('09')) {
    return `${digits.slice(0, 4)} ${digits.slice(4, 7)} ${digits.slice(7)}`;
  }
  if (digits.length === 12 && digits.startsWith('639')) {
    return `0${digits.slice(2, 5)} ${digits.slice(5, 8)} ${digits.slice(8)}`;
  }
  return String(phone).trim();
}

/**
 * Builds an exact Google Maps search link from a branch's verified address / Plus Code query.
 */
export function buildMapsUrl(mapsQuery = '') {
  return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(mapsQuery)}`;
}

/**
 * Converts a branch name into a clean URL-safe slug ID.
 */
export function slugifyBranchName(name = '') {
  return String(name)
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '') || `branch-${Date.now()}`;
}

/**
 * Legacy slug aliases preserved so existing staff accounts or localStorage values
 * seamlessly resolve to the 10 canonical Phase 2.4 branch slugs.
 */
const LEGACY_SLUG_ALIASES = {
  'santa-maria': 'sta-maria',
  'meycauayan-poblacion': 'poblacion',
  'cefels-caloocan': 'cefels',
  '11111111-1111-1111-1111-111111111101': 'baliwag',
  '11111111-1111-1111-1111-111111111102': 'sta-maria',
  '11111111-1111-1111-1111-111111111104': 'drt',
  '11111111-1111-1111-1111-111111111106': 'poblacion',
  '11111111-1111-1111-1111-111111111107': 'cefels',
};

/**
 * Single source of truth for the 10 official default Victorio Animal Bite Center branches.
 * Admin can add, edit, or delete branches live in Supabase (`public.branches`).
 */
const BRANCH_DEFINITIONS = [
  {
    id: 'baliwag',
    slug: 'baliwag',
    name: 'Victorio ABC — Baliwag',
    shortName: 'Baliwag',
    socialLabel: 'Baliwag, Bulacan',
    area: 'Baliwag',
    barangay: 'Benigno S. Aquino Ave',
    municipality: 'Baliwag, Bulacan',
    address: '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
    streetAddress: '347 Benigno S. Aquino Avenue',
    addressLocality: 'Baliwag',
    addressRegion: 'Bulacan',
    postalCode: '3006',
    mapsQuery: '347 Benigno S. Aquino Avenue, Baliwag, Bulacan',
    phone: '09933269641',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl:
      'https://www.facebook.com/profile.php?id=61582587141902',
    lat: 14.9556,
    lng: 120.9009,
    displayOrder: 1,
    serverTenantId: 'tenant-baliwag',
  },
  {
    id: 'drt',
    slug: 'drt',
    name: 'Victorio ABC — DRT',
    shortName: 'DRT',
    socialLabel: 'DRT, Bulacan',
    area: 'DRT',
    barangay: 'Pulong Sampalok',
    municipality: 'Doña Remedios Trinidad, Bulacan',
    address: '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
    streetAddress: '201 M. Valte Road, Pulong Sampalok',
    addressLocality: 'Doña Remedios Trinidad',
    addressRegion: 'Bulacan',
    postalCode: '3009',
    mapsQuery: '201 M. Valte Road, Pulong Sampalok, Doña Remedios Trinidad, Bulacan',
    phone: '09751861541',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl:
      'https://www.facebook.com/p/Victorio-Animal-Bite-Center-DRT-Bulacan-61580980903304/',
    lat: 14.9964,
    lng: 121.0853,
    displayOrder: 2,
    serverTenantId: 'tenant-drt',
  },
  {
    id: 'sto-nino',
    slug: 'sto-nino',
    name: 'Victorio ABC — Sto. Niño',
    shortName: 'Sto. Niño',
    socialLabel: 'Sto. Niño',
    area: 'Sto. Niño',
    barangay: 'Sto. Niño',
    municipality: 'Bulacan',
    address: 'Sto. Niño, Bulacan (Main Highway)',
    streetAddress: 'Sto. Niño Main Highway',
    addressLocality: 'Sto. Niño',
    addressRegion: 'Bulacan',
    postalCode: '3004',
    mapsQuery: 'Victorio Animal Bite Center Sto. Nino Bulacan',
    phone: '09454378284',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl: '',
    lat: 14.7842,
    lng: 120.9854,
    displayOrder: 3,
    serverTenantId: 'tenant-sto-nino',
  },
  {
    id: 'poblacion',
    slug: 'poblacion',
    name: 'Victorio ABC — Poblacion',
    shortName: 'Poblacion',
    socialLabel: 'Poblacion, Meycauayan',
    area: 'Meycauayan',
    barangay: 'Calvario / Poblacion',
    municipality: 'Meycauayan, Bulacan',
    address: '009 Pacheco Street, Calvario / Poblacion, Meycauayan, 3020 Bulacan',
    streetAddress: '009 Pacheco Street, Calvario / Poblacion',
    addressLocality: 'Meycauayan',
    addressRegion: 'Bulacan',
    postalCode: '3020',
    mapsQuery: '009 Pacheco Street, Calvario, Meycauayan, 3020 Bulacan',
    phone: '09101909050',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl:
      'https://www.facebook.com/p/VICTORIO-Animal-Bite-Center-POBLACION-MEYCAUAYAN-61572101825058/',
    lat: 14.7369,
    lng: 120.9606,
    displayOrder: 4,
    serverTenantId: 'tenant-poblacion',
  },
  {
    id: 'sta-maria',
    slug: 'sta-maria',
    name: 'Victorio ABC — Sta. Maria',
    shortName: 'Sta. Maria',
    socialLabel: 'Sta. Maria, Bulacan',
    area: 'Sta. Maria',
    barangay: 'Santa Maria Bypass Rd',
    municipality: 'Sta. Maria, Bulacan',
    address: 'Santa Maria Bypass Rd, Sta. Maria, Bulacan',
    streetAddress: 'Santa Maria Bypass Rd',
    addressLocality: 'Sta. Maria',
    addressRegion: 'Bulacan',
    postalCode: '3022',
    mapsQuery: 'RXF3+GR7, Santa Maria Bypass Rd, Santa Maria, Bulacan',
    phone: '09454378284',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl:
      'https://www.facebook.com/profile.php?id=61590283871799',
    lat: 14.8238,
    lng: 120.9545,
    displayOrder: 5,
    serverTenantId: 'tenant-sta-maria',
  },
  {
    id: 'redsoil',
    slug: 'redsoil',
    name: 'Victorio ABC — Redsoil',
    shortName: 'Redsoil',
    socialLabel: 'Redsoil',
    area: 'Redsoil',
    barangay: 'Redsoil',
    municipality: 'Bulacan / North Metro Manila',
    address: 'Redsoil Commercial Area, Bulacan / North Metro Manila',
    streetAddress: 'Redsoil Commercial Area',
    addressLocality: 'San Jose del Monte',
    addressRegion: 'Bulacan',
    postalCode: '3023',
    mapsQuery: 'Victorio Animal Bite Center Redsoil',
    phone: '09517734066',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl: '',
    lat: 14.7695,
    lng: 121.0215,
    displayOrder: 6,
    serverTenantId: 'tenant-redsoil',
  },
  {
    id: 'mayamot',
    slug: 'mayamot',
    name: 'Victorio ABC — Mayamot',
    shortName: 'Mayamot',
    socialLabel: 'Mayamot, Antipolo',
    area: 'Antipolo',
    barangay: 'Mayamot',
    municipality: 'Antipolo, Rizal',
    address: 'Marcos Highway, Barangay Mayamot, Antipolo, Rizal',
    streetAddress: 'Marcos Highway, Barangay Mayamot',
    addressLocality: 'Antipolo',
    addressRegion: 'Rizal',
    postalCode: '1870',
    mapsQuery: 'Victorio Animal Bite Center Mayamot Antipolo Rizal',
    phone: '09453311310',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl: '',
    lat: 14.6238,
    lng: 121.1162,
    displayOrder: 7,
    serverTenantId: 'tenant-mayamot',
  },
  {
    id: 'cefels',
    slug: 'cefels',
    name: 'Victorio ABC — Cefels',
    shortName: 'Cefels',
    socialLabel: 'Cefels, Caloocan',
    area: 'Caloocan',
    barangay: 'Cefels',
    municipality: 'Caloocan, Metro Manila',
    address: 'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
    streetAddress: 'Flojems Building Second Floor, Cefels',
    addressLocality: 'Caloocan',
    addressRegion: 'Metro Manila',
    postalCode: '1427',
    mapsQuery: 'Flojems Building Second Floor, Cefels, Caloocan, 1427 Metro Manila',
    phone: '09453311310',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl:
      'https://www.facebook.com/p/Victorio-Animal-Bite-Center-Cefels-Caloocan-61591528577336/',
    lat: 14.7566,
    lng: 121.0445,
    displayOrder: 8,
    serverTenantId: 'tenant-cefels',
  },
  {
    id: 'paso-de-blas',
    slug: 'paso-de-blas',
    name: 'Victorio ABC — Paso de Blas',
    shortName: 'Paso de Blas',
    socialLabel: 'Paso de Blas, Valenzuela',
    area: 'Valenzuela',
    barangay: 'Paso de Blas',
    municipality: 'Valenzuela City, Metro Manila',
    address: 'Paso de Blas Road, Barangay Paso de Blas, Valenzuela City, Metro Manila',
    streetAddress: 'Paso de Blas Road, Barangay Paso de Blas',
    addressLocality: 'Valenzuela City',
    addressRegion: 'Metro Manila',
    postalCode: '1442',
    mapsQuery: 'Victorio Animal Bite Center Paso de Blas Valenzuela City',
    phone: '09517734066',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl: '',
    lat: 14.7069,
    lng: 120.9997,
    displayOrder: 9,
    serverTenantId: 'tenant-paso-de-blas',
  },
  {
    id: 'jordan-plains',
    slug: 'jordan-plains',
    name: 'Victorio ABC — Jordan Plains',
    shortName: 'Jordan Plains',
    socialLabel: 'Jordan Plains, Novaliches',
    area: 'Novaliches',
    barangay: 'Sta. Monica / Jordan Plains',
    municipality: 'Novaliches, Quezon City',
    address: 'Jordan Plains, Barangay Sta. Monica, Novaliches, Quezon City',
    streetAddress: 'Jordan Plains, Barangay Sta. Monica, Novaliches',
    addressLocality: 'Quezon City',
    addressRegion: 'Metro Manila',
    postalCode: '1123',
    mapsQuery: 'Victorio Animal Bite Center Jordan Plains Novaliches Quezon City',
    phone: '09453311310',
    hours: 'Open Daily • 8:00 AM – 5:00 PM',
    facebookUrl: '',
    lat: 14.7289,
    lng: 121.0378,
    displayOrder: 10,
    serverTenantId: 'tenant-jordan-plains',
  },
];

/**
 * Formats a concise "… Branch" label for display beneath the Victorio ABC logo.
 */
export function formatBranchLabel(branch) {
  if (!branch) return 'Sta. Maria Branch';
  const short = branch.shortName || branch.short_name || branch.name || 'Sta. Maria';
  const cleaned = String(short).replace(/^Victorio ABC\s*[—-]\s*/i, '').trim();
  if (/branch$/i.test(cleaned)) return cleaned;
  return `${cleaned} Branch`;
}

/**
 * Normalizes a Supabase `public.branches` row (or default definition) into the
 * consistent frontend branch object shape.
 */
export function normalizeBranchRecord(row, index = 0) {
  const id = String(row?.id || row?.slug || slugifyBranchName(row?.name || `branch-${index + 1}`)).trim();
  const baseDefault = BRANCH_DEFINITIONS.find((b) => b.id === id);
  const rawName = row?.name || baseDefault?.name || `Victorio ABC — ${id}`;
  const shortName =
    row?.short_name ||
    row?.shortName ||
    baseDefault?.shortName ||
    rawName.replace(/^Victorio ABC\s*[—-]\s*/i, '').trim();
  const phone = row?.phone || row?.contactNumber || row?.contact_number || baseDefault?.phone || '';
  const address = row?.address || baseDefault?.address || '';
  const mapsQuery = row?.maps_query || row?.mapsQuery || baseDefault?.mapsQuery || address || rawName;
  const hours = row?.hours || baseDefault?.hours || 'Open Daily • 8:00 AM – 5:00 PM';
  const area = row?.area || baseDefault?.area || shortName;
  const facebookUrl = row?.facebook_url ?? row?.facebookUrl ?? baseDefault?.facebookUrl ?? '';

  const normalized = {
    id,
    slug: id,
    name: rawName,
    shortName,
    socialLabel: baseDefault?.socialLabel || shortName,
    area,
    barangay: baseDefault?.barangay || area,
    municipality: baseDefault?.municipality || area,
    address,
    streetAddress: row?.street_address || row?.streetAddress || baseDefault?.streetAddress || address,
    addressLocality: row?.address_locality || row?.addressLocality || baseDefault?.addressLocality || area,
    addressRegion: row?.address_region || row?.addressRegion || baseDefault?.addressRegion || '',
    postalCode: row?.postal_code || row?.postalCode || baseDefault?.postalCode || '',
    mapsQuery,
    mapsUrl: buildMapsUrl(mapsQuery),
    phone,
    contactNumber: phone,
    contact_number: phone,
    displayPhone: formatPhoneDisplay(phone),
    hours,
    facebookUrl,
    lat: typeof row?.lat === 'number' ? row.lat : baseDefault?.lat ?? null,
    lng: typeof row?.lng === 'number' ? row.lng : baseDefault?.lng ?? null,
    displayOrder:
      typeof row?.display_order === 'number'
        ? row.display_order
        : typeof row?.displayOrder === 'number'
          ? row.displayOrder
          : index + 1,
    serverTenantId: baseDefault?.serverTenantId || `tenant-${id}`,
    apiBaseUrl: DEFAULT_API_BASE_URL,
    is_active: row?.is_active !== false,
    status: row?.is_active === false ? 'inactive' : 'active',
  };

  return {
    ...normalized,
    branchLabel: formatBranchLabel(normalized),
  };
}

export const OFFICIAL_BRANCHES = BRANCH_DEFINITIONS.map((branch, idx) =>
  normalizeBranchRecord(branch, idx)
);
export const BRANCHES = OFFICIAL_BRANCHES;

export const DEFAULT_BRANCH_SLUG = 'sta-maria';
export const BRANCH_STORAGE_KEY = 'victorio_abc_active_branch_slug';
export const BRANCH_MANUAL_OVERRIDE_KEY = 'victorio_abc_manual_branch_selected';

export function getBranchBySlug(slugOrId, branchList = OFFICIAL_BRANCHES) {
  const list = Array.isArray(branchList) && branchList.length > 0 ? branchList : OFFICIAL_BRANCHES;
  const fallback =
    list.find((b) => b.slug === DEFAULT_BRANCH_SLUG) ||
    list[0];
  if (!slugOrId) return fallback;
  const raw = String(slugOrId).trim().toLowerCase();
  const normalized = LEGACY_SLUG_ALIASES[raw] || raw;
  return (
    list.find(
      (b) =>
        b.slug === normalized ||
        b.id === normalized ||
        b.slug === raw ||
        b.id === raw
    ) || fallback
  );
}

/**
 * Computes the great-circle Haversine distance in kilometers between two coordinates.
 */
export function calculateHaversineDistanceKm(lat1, lng1, lat2, lng2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLng / 2) *
      Math.sin(dLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c;
}

/**
 * Given device latitude & longitude, calculates Haversine distances to all active branches
 * with coordinates and returns the closest branch.
 */
export function findNearestOfficialBranch(latitude, longitude, branchList = OFFICIAL_BRANCHES) {
  if (typeof latitude !== 'number' || typeof longitude !== 'number') {
    return null;
  }

  const list = (Array.isArray(branchList) && branchList.length > 0 ? branchList : OFFICIAL_BRANCHES)
    .filter((b) => typeof b.lat === 'number' && typeof b.lng === 'number');

  if (list.length === 0) return null;

  let nearestBranch = list[0];
  let minDistance = Infinity;
  const distancesBySlug = {};

  for (const branch of list) {
    const dist = calculateHaversineDistanceKm(latitude, longitude, branch.lat, branch.lng);
    distancesBySlug[branch.slug] = Math.round(dist * 10) / 10;
    if (dist < minDistance) {
      minDistance = dist;
      nearestBranch = branch;
    }
  }

  return {
    branch: nearestBranch,
    distanceKm: Math.round(minDistance * 10) / 10,
    distancesBySlug,
  };
}
