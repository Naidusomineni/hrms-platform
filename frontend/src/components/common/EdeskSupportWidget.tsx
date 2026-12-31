import React, { useEffect, useRef } from 'react';
import apiClient from '../../api/apiClient';
import { useAppSelector } from '../../store/hooks';

declare global {
  interface Window {
    EDeskConfig?: {
      tenantKey: string;
      appUrl: string;
      apiBase: string;
      accentColor?: string;
      hostJwt?: string;
    };
    EDeskWidget?: {
      open: () => void;
      close: () => void;
      setHostJwt: (token: string) => void;
    };
  }
}

const SCRIPT_ID = 'edesk-floating-widget-script';
const CONTAINER_ID = 'edesk-widget-container';

/**
 * Mounts the E-Desk floating omni-channel support widget inside authenticated HRMS sessions
 * and performs the zero-trust Host SSO JWT handshake without altering HRMS auth tokens.
 */
const EdeskSupportWidget: React.FC = () => {
  const { isAuthenticated, user } = useAppSelector((s) => s.auth);
  const injectedRef = useRef(false);

  const tenantKey = import.meta.env.VITE_EDESK_TENANT_KEY as string | undefined;
  const appUrl = (import.meta.env.VITE_EDESK_APP_URL as string | undefined) || 'http://localhost:5173';
  const apiBase =
    (import.meta.env.VITE_EDESK_API_BASE as string | undefined) || `${appUrl.replace(/\/$/, '')}/api/v1`;
  const accentColor = (import.meta.env.VITE_EDESK_ACCENT_COLOR as string | undefined) || '#059669';

  useEffect(() => {
    if (!isAuthenticated || !tenantKey) {
      return;
    }

    let cancelled = false;

    const mountOrRefreshSso = async () => {
      let hostJwt = '';
      try {
        const res = await apiClient.get<{ data?: { configured?: boolean; hostJwt?: string } }>(
          '/v1/auth/support-sso-token'
        );
        if (res.data?.data?.configured && res.data.data.hostJwt) {
          hostJwt = res.data.data.hostJwt;
        }
      } catch {
        // Fallback cleanly to guest mode inside the widget if SSO endpoint is unconfigured
      }

      if (cancelled) return;

      window.EDeskConfig = {
        tenantKey,
        appUrl,
        apiBase,
        accentColor,
        hostJwt: hostJwt || undefined,
      };

      const existingScript = document.getElementById(SCRIPT_ID) as HTMLScriptElement | null;
      if (existingScript && window.EDeskWidget) {
        if (hostJwt) {
          window.EDeskWidget.setHostJwt(hostJwt);
        }
        return;
      }

      if (!existingScript && !injectedRef.current) {
        injectedRef.current = true;
        const script = document.createElement('script');
        script.id = SCRIPT_ID;
        script.src = `${appUrl.replace(/\/$/, '')}/edesk-widget.js`;
        script.async = true;
        script.setAttribute('data-tenant-key', tenantKey);
        script.setAttribute('data-app-url', appUrl);
        script.setAttribute('data-api-base', apiBase);
        script.setAttribute('data-accent-color', accentColor);
        if (hostJwt) {
          script.setAttribute('data-host-jwt', hostJwt);
        }
        script.onload = () => {
          if (!cancelled && hostJwt && window.EDeskWidget) {
            window.EDeskWidget.setHostJwt(hostJwt);
          }
        };
        document.body.appendChild(script);
      }
    };

    mountOrRefreshSso();

    const refreshIntervalId = window.setInterval(() => {
      if (!cancelled) {
        mountOrRefreshSso();
      }
    }, 10 * 60 * 1000);

    const allowedWidgetOrigin = (() => {
      try {
        return new URL(appUrl).origin;
      } catch {
        return '';
      }
    })();

    const onMessage = (ev: MessageEvent) => {
      if (!allowedWidgetOrigin || ev.origin !== allowedWidgetOrigin) return;
      if (ev.data && ev.data.type === 'EDESK_REFRESH_SSO') {
        mountOrRefreshSso();
      }
    };
    window.addEventListener('message', onMessage);

    return () => {
      cancelled = true;
      window.clearInterval(refreshIntervalId);
      window.removeEventListener('message', onMessage);
    };
  }, [isAuthenticated, user?.email, tenantKey, appUrl, apiBase, accentColor]);

  useEffect(() => {
    if (!isAuthenticated) {
      document.getElementById(SCRIPT_ID)?.remove();
      document.getElementById(CONTAINER_ID)?.remove();
      injectedRef.current = false;
    }
  }, [isAuthenticated]);

  return null;
};

export default EdeskSupportWidget;
