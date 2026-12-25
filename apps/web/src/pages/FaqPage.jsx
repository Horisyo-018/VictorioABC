import { useState } from 'react';
import { Link } from 'react-router-dom';
import { HelpCircle, ArrowRight, ChevronDown } from 'lucide-react';
import { useSiteContent } from '../context/SiteContentContext';
import { useBranch } from '../context/BranchContext';
import { usePageMeta } from '../hooks/usePageMeta';
import { getRouteSeo } from '../config/seoRoutes';

/**
 * Dynamic FAQ Page (`/faq` — Phase 2.4):
 * - When 0 active FAQs exist in Supabase `public.site_faqs`, displays the clean
 *   "Clinic FAQs coming soon." empty state (zero dummy Q&A items).
 * - When Admin publishes FAQs via Settings -> Site Content Manager, renders an
 *   interactive FAQ accordion live.
 */
export function FaqPage() {
  const { faqs } = useSiteContent();
  usePageMeta(getRouteSeo('/faq', { faqs }));
  const { branches } = useBranch();
  const [openId, setOpenId] = useState(null);

  return (
    <div className="mx-auto max-w-5xl space-y-8 px-4 py-10 sm:px-6 lg:px-8">
      {/* Page Header */}
      <div className="rounded-3xl bg-[#464B71] p-7 text-white shadow-md sm:p-10">
        <span className="inline-flex items-center gap-1.5 rounded-full bg-white/10 px-3.5 py-1 text-xs font-extrabold text-[#7CD5C7]">
          <HelpCircle className="h-3.5 w-3.5" />
          <span>Patient Information</span>
        </span>
        <h1 className="mt-2 text-2xl font-extrabold sm:text-4xl">
          Frequently Asked Questions
        </h1>
        <p className="mt-1.5 max-w-2xl text-sm text-white/85">
          Official answers and clinical guidance from Victorio Animal Bite Center.
        </p>
      </div>

      {faqs.length === 0 ? (
        <section
          data-testid="empty-faq-container"
          className="flex min-h-[260px] flex-col items-center justify-center rounded-3xl border-2 border-dashed border-[#DDDCD4] bg-white/95 p-8 text-center shadow-xs sm:p-12"
        >
          <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-[#118AB2]/10 text-[#118AB2]">
            <HelpCircle className="h-6 w-6" />
          </div>
          <h2 className="mt-4 text-lg font-extrabold text-[#464B71]">
            Clinic FAQs coming soon.
          </h2>
          <Link
            to="/branches"
            className="mt-4 inline-flex items-center gap-1.5 text-xs font-extrabold text-[#118AB2] hover:underline"
          >
            <span>
              Need immediate assistance? View our {branches.length} clinic branches &amp; hotlines
            </span>
            <ArrowRight className="h-3.5 w-3.5" />
          </Link>
        </section>
      ) : (
        <section data-testid="live-faq-accordion" className="space-y-3">
          {faqs.map((item) => {
            const isOpen = openId === item.id;
            return (
              <div
                key={item.id}
                className="overflow-hidden rounded-2xl border border-[#DDDCD4] bg-white shadow-xs transition hover:border-[#118AB2]/60"
              >
                <button
                  type="button"
                  onClick={() => setOpenId(isOpen ? null : item.id)}
                  aria-expanded={isOpen}
                  className="flex w-full items-center justify-between gap-4 px-5 py-4 text-left"
                >
                  <span className="text-sm font-extrabold text-[#464B71] sm:text-base">
                    {item.question}
                  </span>
                  <ChevronDown
                    className={`h-5 w-5 shrink-0 text-[#118AB2] transition-transform ${
                      isOpen ? 'rotate-180' : ''
                    }`}
                  />
                </button>
                {isOpen && (
                  <div className="border-t border-[#DDDCD4]/70 bg-[#F2F2ED]/40 px-5 py-4 text-xs leading-relaxed text-[#464B71]/85 sm:text-sm">
                    {item.answer}
                  </div>
                )}
              </div>
            );
          })}
        </section>
      )}
    </div>
  );
}

export default FaqPage;
