import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { AuthProvider } from './context/AuthContext';
import { BranchProvider } from './context/BranchContext';
import { SiteContentProvider } from './context/SiteContentContext';
import { CookieConsentProvider } from './context/CookieConsentContext';
import App from './App';
import './index.css';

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
