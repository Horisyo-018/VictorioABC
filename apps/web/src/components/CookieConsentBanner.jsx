import { Link } from 'react-router-dom';
import { Cookie, CheckCircle2, ShieldCheck, X } from 'lucide-react';
import { useCookieConsent } from '../context/CookieConsentContext';

/**
 * Classic full-width bottom Cookie Consent Banner & Preferences Drawer.
 * - Opens automatically on first visit until the user chooses "Accept All Cookies" or "Essential Only".
 * - Re-opens anytime from the footer "Cookie Preferences" button so users can review or change their choice.
 */
export function CookieConsentBanner() {
  const {
    isAccepted,
    hasSavedChoice,
    isBannerOpen,
    acceptAll,
    setEssentialOnly,
    closeCookiePreferences,
  } = useCookieConsent();

  if (!isBannerOpen) return null;

  return (
    <div
      role="region"
      aria-label="Cookie consent and preferences"
      data-testid="cookie-consent-banner"
      className="pointer-events-auto fixed inset-x-0 bottom-0 z-[9999] border-t-2 border-[#7CD5C7] bg-[#464B71] text-white shadow-2xl"
    >
      <div className="mx-auto max-w-7xl px-4 py-4 sm:px-6 lg:px-8">
        <div className="flex flex-col gap-4 lg:flex-row lg:items-center lg:justify-between">
          <div className="space-y-1.5">
            <div className="flex flex-wrap items-center gap-2">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#7CD5C7]/25 px-3 py-0.5 text-xs font-extrabold text-[#7CD5C7]">
                <Cookie className="h-3.5 w-3.5" />
                <span>RA 10173 Data Privacy &amp; Cookie Notice</span>
              </span>
              {hasSavedChoice && (
                <span className="inline-flex items-center gap-1 rounded-full bg-white/15 px-2.5 py-0.5 text-[11px] font-bold text-white">
                  <ShieldCheck className="h-3 w-3 text-[#7CD5C7]" />
                  <span>
                    Current: {isAccepted ? 'All Cookies Accepted' : 'Essential Cookies Only'}
                  </span>
                </span>
              )}
            </div>

            <p className="max-w-4xl text-xs leading-relaxed text-white/95 sm:text-sm">
              We use essential cookies to keep our site secure and remember your selected clinic branch, and optional analytics cookies to improve browsing performance. We{' '}
              <strong>never</strong> store patient medical or animal bite records in browser cookies. Read our{' '}
              <Link
                to="/privacy-policy"
                className="rounded font-extrabold text-[#7CD5C7] underline underline-offset-2 hover:text-white focus:outline-none focus:ring-2 focus:ring-[#7CD5C7]"
              >
                Privacy Policy (RA 10173)
              </Link>
              .
            </p>
          </div>

          <div className="flex shrink-0 flex-wrap items-center gap-2.5">
            <button
              type="button"
              data-testid="cookie-essential-only-btn"
              onClick={() => setEssentialOnly()}
              className="inline-flex min-h-[48px] cursor-pointer items-center justify-center gap-2 rounded-xl border border-white/30 bg-white/10 px-4 py-2.5 text-xs font-extrabold text-white transition hover:bg-white/20 focus:outline-none focus:ring-2 focus:ring-[#7CD5C7] sm:text-sm"
            >
              <span>Essential Only</span>
            </button>
            <button
              type="button"
              data-testid="cookie-accept-all-btn"
              onClick={() => acceptAll()}
              className="inline-flex min-h-[48px] flex-1 cursor-pointer items-center justify-center gap-2 rounded-xl bg-[#118AB2] px-6 py-2.5 text-sm font-extrabold text-white shadow-md transition hover:bg-[#0D6E8E] focus:outline-none focus:ring-2 focus:ring-[#7CD5C7] focus:ring-offset-2 focus:ring-offset-[#464B71] sm:flex-initial"
            >
              <CheckCircle2 className="h-4 w-4 shrink-0" />
              <span>Accept All Cookies</span>
            </button>
            {hasSavedChoice && (
              <button
                type="button"
                aria-label="Close cookie preferences"
                onClick={closeCookiePreferences}
                className="inline-flex min-h-[48px] min-w-[44px] cursor-pointer items-center justify-center rounded-xl border border-white/20 bg-white/5 p-2 text-white/80 transition hover:bg-white/15 hover:text-white focus:outline-none focus:ring-2 focus:ring-[#7CD5C7]"
              >
                <X className="h-4 w-4" />
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
