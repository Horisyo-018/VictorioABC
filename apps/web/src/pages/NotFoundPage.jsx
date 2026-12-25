import { Link } from 'react-router-dom';
import { Home, MapPin, Stethoscope, AlertCircle } from 'lucide-react';
import { getRouteSeo } from '../config/seoRoutes';
import { usePageMeta } from '../hooks/usePageMeta';

export function NotFoundPage() {
  usePageMeta(getRouteSeo('/404'));

  return (
    <section className="mx-auto flex min-h-[70vh] max-w-3xl flex-col items-center justify-center px-4 py-16 text-center sm:px-6">
      <div className="rounded-3xl border border-[#DDDCD4] bg-white p-8 shadow-xl sm:p-12">
        <div className="mx-auto flex h-16 w-16 items-center justify-center rounded-2xl bg-[#118AB2]/10 text-[#118AB2]">
          <AlertCircle className="h-8 w-8" />
        </div>

        <p className="mt-5 text-xs font-extrabold uppercase tracking-widest text-[#118AB2]">
          Error 404
        </p>
        <h1 className="mt-2 text-3xl font-extrabold tracking-tight text-[#464B71] sm:text-4xl">
          Page Not Found
        </h1>
        <p className="mt-3 text-sm leading-relaxed text-[#464B71]/80 sm:text-base">
          The page or clinic branch link you are looking for may have moved or does not exist.
          If you need immediate animal bite care, visit any of our 10 walk-in clinics.
        </p>

        <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
          <Link
            to="/"
            className="inline-flex min-h-[46px] items-center gap-2 rounded-xl bg-[#464B71] px-5 py-2.5 text-sm font-bold text-white shadow-sm transition hover:bg-[#343857]"
          >
            <Home className="h-4 w-4 text-[#7CD5C7]" />
            <span>Back to Home</span>
          </Link>
          <Link
            to="/branches"
            className="inline-flex min-h-[46px] items-center gap-2 rounded-xl border border-[#118AB2]/30 bg-[#118AB2]/10 px-5 py-2.5 text-sm font-bold text-[#118AB2] transition hover:bg-[#118AB2]/20"
          >
            <MapPin className="h-4 w-4" />
            <span>Our 10 Branches</span>
          </Link>
          <Link
            to="/services"
            className="inline-flex min-h-[46px] items-center gap-2 rounded-xl border border-[#DDDCD4] bg-[#F2F2ED] px-5 py-2.5 text-sm font-bold text-[#464B71] transition hover:bg-[#E7E6DD]"
          >
            <Stethoscope className="h-4 w-4 text-[#118AB2]" />
            <span>PEP &amp; ERIG Services</span>
          </Link>
        </div>
      </div>
    </section>
  );
}
