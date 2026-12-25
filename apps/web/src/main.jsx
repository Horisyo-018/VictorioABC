import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { AuthProvider } from './context/AuthContext';
import { BranchProvider } from './context/BranchContext';
import { SiteContentProvider } from './context/SiteContentContext';
import { CookieConsentProvider } from './context/CookieConsentContext';
import App from './App';
import './index.css';

if (typeof document !== 'undefined' && !document.getElementById('vabc-google-fonts')) {
  const fontLink = document.createElement('link');
  fontLink.id = 'vabc-google-fonts';
  fontLink.rel = 'stylesheet';
  fontLink.href =
    'https://fonts.googleapis.com/css2?family=Archivo:wght@600;700&family=Lato:wght@400;700&family=Source+Code+Pro:wght@500&display=swap';
  document.head.appendChild(fontLink);
}

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <BrowserRouter>
      <CookieConsentProvider>
        <AuthProvider>
          <BranchProvider>
            <SiteContentProvider>
              <App />
            </SiteContentProvider>
          </BranchProvider>
        </AuthProvider>
      </CookieConsentProvider>
    </BrowserRouter>
  </StrictMode>
);
