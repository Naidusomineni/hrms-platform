import React, { useEffect, useRef, useState } from 'react';
import { Outlet, useLocation } from 'react-router-dom';
import { useAppSelector } from '../../store/hooks';
import { tenantModuleAPI } from '../../api/tenantModuleAPI';
import Sidebar from './Sidebar';
import Topbar from './Topbar';
import { ErrorBoundary } from '../common';
import EdeskSupportWidget from '../common/EdeskSupportWidget';

const MainLayout: React.FC = () => {
  const { sidebarOpen, theme } = useAppSelector(s => s.ui);
  const { pathname } = useLocation();
  const dialog = useRef<HTMLDialogElement>(null);
  const main = useRef<HTMLElement>(null);
  const [mobile, setMobile] = useState(() => !window.matchMedia('(min-width: 1024px)').matches);
  const [open, setOpen] = useState(false);
  const [enabledModules, setEnabledModules] = useState<string[] | null>(null);
  // Fetch tenant subscription manifests and listen for real-time toggles
  useEffect(() => {
    const loadModules = () => {
      tenantModuleAPI.getEnabledModuleKeys()
        .then(res => setEnabledModules(res.data.data || []))
        .catch(() => setEnabledModules(null))
    }
    loadModules()

    window.addEventListener('tenant-modules-updated', loadModules)
    return () => window.removeEventListener('tenant-modules-updated', loadModules)
  }, [])

  useEffect(() => {
    const screen = window.matchMedia('(min-width: 1024px)');
    const resize = () => {
      dialog.current?.close();
      setOpen(false);
      setMobile(!screen.matches);
    };
    screen.addEventListener('change', resize);
    return () => screen.removeEventListener('change', resize);
  }, []);

  useEffect(() => {
    dialog.current?.close();
    main.current?.scrollTo(0, 0);
  }, [pathname]);

  useEffect(() => {
    document.documentElement.classList.toggle('dark', theme === 'dark');
  }, [theme]);

  const sidebar = <Sidebar enabledModules={enabledModules} mobile={mobile} onClose={() => dialog.current?.close()} />;
  return (
    <div className="flex h-dvh bg-slate-50 dark:bg-slate-950 overflow-hidden">
      {mobile ? (
        <dialog ref={dialog} id="navigation" aria-label="Main navigation"
          className="m-0 h-dvh max-h-none w-80 max-w-[88vw] bg-slate-900 p-0 backdrop:bg-slate-950/60"
          onClick={e => { if (e.target === e.currentTarget) dialog.current?.close(); }}
          onClose={() => setOpen(false)}>
          {sidebar}
        </dialog>
      ) : sidebar}
      <div className={'flex-1 flex flex-col min-w-0 transition-[margin] duration-200 ' + (sidebarOpen ? 'lg:ml-64' : 'lg:ml-16')}>
        <Topbar open={open} onMenu={() => { dialog.current?.showModal(); setOpen(true); }} />
        <main ref={main} className="flex-1 min-w-0 overflow-y-auto p-3 sm:p-5 lg:p-6 animate-fade-in">
          <ErrorBoundary>
            <Outlet context={{ enabledModules }} />
          </ErrorBoundary>
        </main>
      </div>
      <EdeskSupportWidget />
    </div>
  );
};

export default MainLayout;
