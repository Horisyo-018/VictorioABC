/**
 * Centralized mobile app download URL used by the footer QR Code Card and the patient app screen.
 * Points to the web /app-download funnel during internal pilot; store URLs are gated behind APP_STORE_STATUS.
 */
export const MOBILE_APP_DOWNLOAD_URL =
  (import.meta.env?.VITE_SITE_URL || 'https://victorioabc-coral.vercel.app').replace(/\/+$/, '') +
  '/app-download';

export const APP_STORE_STATUS = {
  googlePlayUrl: null,
  appStoreUrl: null,
  comingSoon: true,
};
