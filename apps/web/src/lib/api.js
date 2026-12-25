import { supabase } from './supabase';
import {
  BRANCH_STORAGE_KEY,
  DEFAULT_BRANCH_SLUG,
  getBranchBySlug,
  resolveRuntimeApiBaseUrl,
} from '../config/branches';

function buildRequestUrl(baseURL, url, params) {
  const rawUrl = String(url || '');
  const isAbsolute = /^https?:\/\//i.test(rawUrl);
  const base = String(baseURL || '/api/v1').replace(/\/+$/, '');
  const pathPart = rawUrl.replace(/^\/+/, '');
  const combined = isAbsolute ? rawUrl : pathPart ? `${base}/${pathPart}` : base;

  if (!params || typeof params !== 'object') {
    return combined;
  }

  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== null) {
      search.set(key, String(value));
    }
  }
  const qs = search.toString();
  if (!qs) return combined;
  return combined.includes('?') ? `${combined}&${qs}` : `${combined}?${qs}`;
}

async function buildRequestHeaders(extraHeaders = {}, isFormData = false) {
  const headers = {};
  if (!isFormData) {
    headers['Content-Type'] = 'application/json';
  }

  try {
    const activeSlug =
      typeof window !== 'undefined'
        ? window.localStorage.getItem(BRANCH_STORAGE_KEY) || DEFAULT_BRANCH_SLUG
        : DEFAULT_BRANCH_SLUG;
    const branchObj = getBranchBySlug(activeSlug);
    if (branchObj?.id) {
      headers['X-Branch-Id'] = branchObj.id;
    }
    if (branchObj?.slug) {
      headers['X-Branch-Slug'] = branchObj.slug;
      headers['X-Server-Tenant-Id'] = branchObj.serverTenantId;
    }
  } catch {
    // Ignore storage read errors
  }

  const {
    data: { session },
  } = await supabase.auth.getSession();

  if (session?.access_token) {
    headers.Authorization = `Bearer ${session.access_token}`;
  }

  return { ...headers, ...extraHeaders };
}

async function parseResponseBody(response) {
  if (response.status === 204) return null;
  const contentType = response.headers.get('content-type') || '';
  const text = await response.text();
  if (!text) return null;
  if (contentType.includes('application/json')) {
    try {
      return JSON.parse(text);
    } catch {
      return text;
    }
  }
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}

async function request({ method = 'GET', url = '', data, config = {} }) {
  const baseURL = config.baseURL || resolveRuntimeApiBaseUrl();
  const isFormData = typeof FormData !== 'undefined' && data instanceof FormData;
  const headers = await buildRequestHeaders(config.headers, isFormData);

  const fetchOptions = {
    method: method.toUpperCase(),
    headers,
    signal: config.signal,
  };

  if (data !== undefined && fetchOptions.method !== 'GET' && fetchOptions.method !== 'HEAD') {
    fetchOptions.body = isFormData ? data : JSON.stringify(data);
  }

  let response;
  try {
    const targetUrl = buildRequestUrl(baseURL, url, config.params);
    response = await fetch(targetUrl, fetchOptions);
  } catch (networkErr) {
    if (!config.__retriedSameOrigin && String(baseURL || '').includes('localhost:5000')) {
      const retryUrl = buildRequestUrl('/api/v1', url, config.params);
      try {
        response = await fetch(retryUrl, fetchOptions);
      } catch (retryErr) {
        retryErr.userMessage = retryErr?.message || 'Request failed.';
        throw retryErr;
      }
    } else {
      networkErr.userMessage = networkErr?.message || 'Request failed.';
      throw networkErr;
    }
  }

  const parsedData = await parseResponseBody(response);

  if (!response.ok) {
    const serverMessage =
      (parsedData && typeof parsedData === 'object' && (parsedData.error || parsedData.message)) ||
      response.statusText ||
      'Request failed.';
    const err = new Error(serverMessage);
    err.status = response.status;
    err.response = {
      status: response.status,
      data: parsedData,
      headers: response.headers,
    };
    err.userMessage = serverMessage;
    throw err;
  }

  return {
    data: parsedData,
    status: response.status,
    headers: response.headers,
  };
}

export const api = {
  request,
  get: (url, config) => request({ method: 'GET', url, config }),
  delete: (url, config) => request({ method: 'DELETE', url, config }),
  post: (url, data, config) => request({ method: 'POST', url, data, config }),
  put: (url, data, config) => request({ method: 'PUT', url, data, config }),
  patch: (url, data, config) => request({ method: 'PATCH', url, data, config }),
};

export default api;
