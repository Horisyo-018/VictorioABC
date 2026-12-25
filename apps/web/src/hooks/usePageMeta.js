import { useEffect } from 'react';
import { DEFAULT_OG_IMAGE, SITE_URL } from '../config/seoRoutes';

function upsertMetaTag(attrName, attrValue, content) {
  if (typeof document === 'undefined' || !content) return;
  let el = document.head.querySelector(`meta[${attrName}="${attrValue}"]`);
  if (!el) {
    el = document.createElement('meta');
    el.setAttribute(attrName, attrValue);
    document.head.appendChild(el);
  }
  el.setAttribute('content', content);
}

function upsertLinkTag(rel, href) {
  if (typeof document === 'undefined' || !href) return;
  let el = document.head.querySelector(`link[rel="${rel}"]`);
  if (!el) {
    el = document.createElement('link');
    el.setAttribute('rel', rel);
    document.head.appendChild(el);
  }
  el.setAttribute('href', href);
}

function upsertJsonLd(jsonLd) {
  if (typeof document === 'undefined') return;
  const existing = document.getElementById('vabc-jsonld');
  if (!jsonLd) {
    if (existing) existing.remove();
    return;
  }
  const scriptEl = existing || document.createElement('script');
  scriptEl.id = 'vabc-jsonld';
  scriptEl.type = 'application/ld+json';
  scriptEl.textContent = JSON.stringify(jsonLd);
  if (!existing) {
    document.head.appendChild(scriptEl);
  }
}

/**
 * Synchronizes document title, meta description, canonical URL, robots directive,
 * OpenGraph/Twitter tags, and JSON-LD structured data for the active route.
 */
export function usePageMeta(seoConfig) {
  const title = seoConfig?.title || '';
  const description = seoConfig?.description || '';
  const canonicalPath = seoConfig?.canonicalPath || '/';
  const noindex = Boolean(seoConfig?.noindex);
  const ogType = seoConfig?.ogType || 'website';
  const ogImage = seoConfig?.ogImage || DEFAULT_OG_IMAGE;
  const jsonLdString = seoConfig?.jsonLd ? JSON.stringify(seoConfig.jsonLd) : '';

  useEffect(() => {
    if (typeof document === 'undefined') return;

    const canonicalUrl =
      canonicalPath === '/' ? `${SITE_URL}/` : `${SITE_URL}${canonicalPath}`;

    if (title) {
      document.title = title;
    }

    upsertMetaTag('name', 'description', description);
    upsertMetaTag('name', 'robots', noindex ? 'noindex, nofollow' : 'index, follow');
    upsertLinkTag('canonical', canonicalUrl);

    upsertMetaTag('property', 'og:type', ogType);
    upsertMetaTag('property', 'og:site_name', 'Victorio Animal Bite Center');
    upsertMetaTag('property', 'og:title', title);
    upsertMetaTag('property', 'og:description', description);
    upsertMetaTag('property', 'og:url', canonicalUrl);
    upsertMetaTag('property', 'og:image', ogImage);
    upsertMetaTag('property', 'og:image:width', '1200');
    upsertMetaTag('property', 'og:image:height', '630');

    upsertMetaTag('name', 'twitter:card', 'summary_large_image');
    upsertMetaTag('name', 'twitter:title', title);
    upsertMetaTag('name', 'twitter:description', description);
    upsertMetaTag('name', 'twitter:image', ogImage);

    upsertJsonLd(jsonLdString ? JSON.parse(jsonLdString) : null);
  }, [title, description, canonicalPath, noindex, ogType, ogImage, jsonLdString]);
}
