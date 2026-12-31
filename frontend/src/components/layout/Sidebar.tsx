import React, { useState, useEffect, type ElementType } from 'react'
import { NavLink, useNavigate } from 'react-router-dom'
import { useAppDispatch, useAppSelector } from '../../store/hooks'
import { logoutUser } from '../../store/slices/authSlice'
import { toggleSidebar } from '../../store/slices/uiSlice'
import { attendanceAPI } from '../../api/attendanceAPI'
import { tenantModuleAPI } from '../../api/tenantModuleAPI'
import { Modal, Button } from '../common'
import {
  LayoutDashboard, Users, Building2, Clock, CalendarDays,
  DollarSign, User, LogOut, ChevronLeft,
  Briefcase, Shield, BarChart3, CheckSquare, FileText, Send,
  Target, Laptop, AlertCircle, XCircle, UserMinus, LifeBuoy, Megaphone, CalendarClock, BrainCircuit, Receipt, Sliders
} from 'lucide-react'
import { format } from 'date-fns'
import toast from 'react-hot-toast'
import { clsx } from 'clsx'

interface NavItem {
  path: string
  label: string
  icon: ElementType<{ size?: number; className?: string }>
  roles: string[]
  moduleKey?: string
}

interface NavGroup {
  title: string
  items: NavItem[]
}

const NAV_GROUPS: NavGroup[] = [
  {
    title: 'Overview',
    items: [
      { path: '/dashboard', label: 'Dashboard', icon: LayoutDashboard, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'DASHBOARD' },
      { path: '/announcements', label: 'Announcements', icon: Megaphone, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'COMMUNICATION' },
    ]
  },
  {
    title: 'Time & Attendance',
    items: [
      { path: '/attendance', label: 'Attendance', icon: Clock, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'ATTENDANCE' },
      { path: '/shifts', label: 'Shift & Roster', icon: CalendarClock, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'SHIFTS' },
      { path: '/leaves', label: 'Leave Management', icon: CalendarDays, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'LEAVES' },
    ]
  },
  {
    title: 'Organization',
    items: [
      { path: '/approvals', label: 'Approvals Inbox', icon: CheckSquare, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER'], moduleKey: 'APPROVALS' },
      { path: '/requests', label: 'My Requests', icon: Send, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'REQUESTS' },
      { path: '/employees', label: 'Employees', icon: Users, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_IT_ADMIN'], moduleKey: 'EMPLOYEES' },
      { path: '/departments', label: 'Departments', icon: Building2, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR'], moduleKey: 'DEPARTMENTS' },
      { path: '/documents', label: 'Document Vault', icon: FileText, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'DOCUMENTS' },
    ]
  },
  {
    title: 'Talent & HR',
    items: [
      { path: '/recruitment', label: 'Recruitment / ATS', icon: Briefcase, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER'], moduleKey: 'RECRUITMENT' },
      { path: '/performance', label: 'Performance & OKR', icon: Target, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'PERFORMANCE' },
      { path: '/intelligence', label: 'AI HR & Insights', icon: BrainCircuit, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'INTELLIGENCE' },
      { path: '/offboarding', label: 'Offboarding & F&F', icon: UserMinus, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'OFFBOARDING' },
    ]
  },
  {
    title: 'Finance & Ops',
    items: [
      { path: '/payroll', label: 'Payroll', icon: DollarSign, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'PAYROLL' },
      { path: '/expenses', label: 'Expense Claims', icon: Receipt, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'EXPENSES' },
      { path: '/assets', label: 'Assets & Hardware', icon: Laptop, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'ASSETS' },
      { path: '/helpdesk', label: 'IT Service Desk', icon: LifeBuoy, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'], moduleKey: 'HELPDESK' },
      { path: '/reports', label: 'Reports & Tax BI', icon: BarChart3, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER'], moduleKey: 'REPORTS' },
    ]
  },
  {
    title: 'System & Governance',
    items: [
      { path: '/policies', label: 'Policy Hub', icon: Sliders, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR'], moduleKey: 'SETTINGS' },
      { path: '/admin', label: 'Admin Panel', icon: Shield, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_IT_ADMIN'], moduleKey: 'SETTINGS' },
      { path: '/profile', label: 'My Profile', icon: User, roles: ['ROLE_SUPER_ADMIN', 'ROLE_ADMIN', 'ROLE_HR', 'ROLE_MANAGER', 'ROLE_EMPLOYEE', 'ROLE_IT_ADMIN'] },
    ]
  }
]

const Sidebar: React.FC = () => {
  const dispatch = useAppDispatch()
  const navigate = useNavigate()
  const { sidebarOpen } = useAppSelector(s => s.ui)
  const { user } = useAppSelector(s => s.auth)
  const { tenant } = useAppSelector(s => s.tenant)

  const [enabledModules, setEnabledModules] = useState<string[] | null>(null)
  const [logoutModalOpen, setLogoutModalOpen] = useState<boolean>(false)
  const [activeShiftInfo, setActiveShiftInfo] = useState<any>(null)
  const [loggingOut, setLoggingOut] = useState<boolean>(false)
  const [avatarError, setAvatarError] = useState<boolean>(false)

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

  // Smart Logout Flow
  const handleLogoutClick = async () => {
    if (!user?.employeeId) {
      await directSignOut()
      return
    }

    try {
      const res = await attendanceAPI.getTodayStatus(user.employeeId)
      const data = res.data?.data
      if (data && data.checkInTime && !data.checkOutTime) {
        setActiveShiftInfo(data)
        setLogoutModalOpen(true)
        return
      }
    } catch {
      // ignore
    }

    await directSignOut()
  }

  const directSignOut = async () => {
    setLoggingOut(true)
    try {
      await dispatch(logoutUser())
      navigate('/login')
    } finally {
      setLoggingOut(false)
    }
  }

  const handleClockOutAndSignOut = async () => {
    setLoggingOut(true)
    try {
      if (user?.employeeId) {
        await attendanceAPI.punch({
          employeeId: Number(user.employeeId),
          punchType: 'CHECK_OUT',
          latitude: 0.0,
          longitude: 0.0,
          remarks: 'Auto clocked-out during portal sign-out'
        })
        toast.success('Shift closed & punched out successfully!')
      }
      await dispatch(logoutUser())
      navigate('/login')
    } catch {
      toast.error('Clock-out failed. Check your attendance before signing out.')
    } finally {
      setLoggingOut(false)
      setLogoutModalOpen(false)
    }
  }

  const roleLabel = user?.role?.replace('ROLE_', '') || 'USER'
  const roleColors: Record<string, string> = {
    SUPER_ADMIN: 'bg-purple-500/20 text-purple-300 border border-purple-500/30',
    ADMIN: 'bg-red-500/20 text-red-300 border border-red-500/30',
    HR: 'bg-blue-500/20 text-blue-300 border border-blue-500/30',
    MANAGER: 'bg-amber-500/20 text-amber-300 border border-amber-500/30',
    EMPLOYEE: 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/30',
    IT_ADMIN: 'bg-cyan-500/20 text-cyan-300 border border-cyan-500/30',
  }

  // Filter groups and items by user role with tailored labels
  const isEmpOnly = user?.role === 'ROLE_EMPLOYEE'
  const isItAdmin = user?.role === 'ROLE_IT_ADMIN'

  const filteredGroups = NAV_GROUPS.map(group => ({
    ...group,
    items: group.items
      .filter(item => {
        const hasRole = user?.role ? item.roles.includes(user.role) : false
        if (!hasRole) return false
        if (!enabledModules || !item.moduleKey) return true
        return enabledModules.includes(item.moduleKey)
      })
      .map(item => {
        if (isEmpOnly) {
          if (item.path === '/payroll') return { ...item, label: 'My Payslips' }
          if (item.path === '/assets') return { ...item, label: 'My Assets' }
          if (item.path === '/intelligence') return { ...item, label: 'AI HR Copilot' }
          if (item.path === '/offboarding') return { ...item, label: 'Resignation & Exit' }
          if (item.path === '/expenses') return { ...item, label: 'My Expenses' }
        }
        if (isItAdmin) {
          if (item.path === '/payroll') return { ...item, label: 'My Payslips' }
          if (item.path === '/expenses') return { ...item, label: 'My Expenses' }
          if (item.path === '/performance') return { ...item, label: 'My Goals' }
          if (item.path === '/intelligence') return { ...item, label: 'AI HR Copilot' }
          if (item.path === '/offboarding') return { ...item, label: 'Resignation & Exit' }
          if (item.path === '/admin') return { ...item, label: 'Audit & Security Logs' }
        }
        return item
      })
  })).filter(group => group.items.length > 0)

  // Clean company display name (avoid awkward truncation)
  const companyShortName = tenant?.name
    ? (tenant.name.length > 20 ? tenant.name.split(' ').slice(0, 2).join(' ') : tenant.name)
    : 'Eoxys Systems'

  return (
    <aside className={clsx(
      'fixed left-0 top-0 h-full bg-slate-900 text-white flex flex-col z-40 transition-all duration-300 border-r border-slate-800/80 shadow-2xl',
      sidebarOpen ? 'w-64' : 'w-16'
    )}>
      {/* 1. Tenant Brand Header (White-Labeled) */}
      <div className={clsx(
        "flex items-center h-16 border-b border-slate-800/80 transition-all duration-300 shrink-0",
        sidebarOpen ? "justify-between px-4" : "justify-center px-2"
      )}>
        {sidebarOpen ? (
          <div className="flex items-center gap-2.5 overflow-hidden min-w-0">
            {tenant?.logoUrl ? (
              <img
                src={tenant.logoUrl}
                alt={tenant.name || 'Company Logo'}
                className="h-8 max-w-[105px] object-contain shrink-0"
                onError={(e) => { e.currentTarget.style.display = 'none' }}
              />
            ) : (
              <div className="w-8 h-8 gradient-primary rounded-lg flex items-center justify-center shadow-md font-black text-white text-sm shrink-0">
                {tenant?.name ? tenant.name.charAt(0).toUpperCase() : <Briefcase size={16} className="text-white" />}
              </div>
            )}
            <div className="min-w-0 flex-1">
              <span className="font-bold text-white text-sm block truncate leading-tight" title={tenant?.name || 'HRMS'}>
                {companyShortName}
              </span>
              <span className="text-[10px] text-slate-400 block font-medium truncate flex items-center gap-1.5 mt-0.5">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 inline-block"></span>
                {tenant?.subscriptionTier || 'ENTERPRISE'}
              </span>
            </div>
          </div>
        ) : (
          <button
            onClick={() => dispatch(toggleSidebar())}
            title={`${tenant?.name || 'HRMS'} (Click to expand)`}
            className="w-10 h-10 rounded-xl gradient-primary flex items-center justify-center shadow-md text-white font-bold text-sm cursor-pointer hover:scale-105 transition-all shrink-0"
          >
            {tenant?.name ? tenant.name.charAt(0).toUpperCase() : 'H'}
          </button>
        )}

        {sidebarOpen && (
          <button
            onClick={() => dispatch(toggleSidebar())}
            className="p-1.5 rounded-lg hover:bg-slate-800 text-slate-400 hover:text-white transition-colors shrink-0 ml-1"
            title="Collapse Sidebar"
          >
            <ChevronLeft size={18} />
          </button>
        )}
      </div>

      {/* 2. Grouped Navigation with Tenant Brand Styling */}
      <nav className={clsx(
        "flex-1 py-3 transition-all overflow-x-hidden",
        sidebarOpen ? "overflow-y-auto sidebar-scroll px-3 space-y-4" : "overflow-y-auto no-scrollbar px-2 space-y-3"
      )}>
        {filteredGroups.map((group, gIdx) => (
          <div key={group.title || gIdx} className="space-y-0.5">
            {sidebarOpen ? (
              <div className="px-3 pt-1 pb-1 text-[10px] font-bold tracking-wider text-slate-500 uppercase select-none">
                {group.title}
              </div>
            ) : (
              gIdx > 0 && <div className="w-6 h-[1px] bg-slate-800 mx-auto my-2" />
            )}

            {group.items.map(item => {
              const Icon = item.icon
              return (
                <NavLink
                  key={item.path}
                  to={item.path}
                  title={!sidebarOpen ? item.label : undefined}
                  className={({ isActive }) => clsx(
                    'sidebar-link group relative',
                    sidebarOpen
                      ? 'gap-3 px-3 py-2 rounded-xl text-[13.5px]'
                      : 'justify-center w-10 h-10 mx-auto rounded-xl p-0',
                    isActive ? 'sidebar-link-active' : 'sidebar-link-inactive'
                  )}
                >
                  {({ isActive }) => (
                    <>
                      {/* Left Brand Active Indicator Bar */}
                      {isActive && sidebarOpen && (
                        <span className="absolute left-0 top-1.5 bottom-1.5 w-1 bg-primary-500 rounded-r-full shadow-sm" />
                      )}

                      <Icon
                        size={18}
                        className={clsx(
                          "shrink-0 sidebar-icon transition-colors",
                          isActive ? "text-primary-400" : "text-slate-400 group-hover:text-slate-200"
                        )}
                      />

                      {sidebarOpen && (
                        <span className="truncate">{item.label}</span>
                      )}
                    </>
                  )}
                </NavLink>
              )
            })}
          </div>
        ))}
      </nav>

      {/* 3. User Identity & Clean Logout Footer */}
      <div className={clsx(
        "border-t border-slate-800/80 transition-all shrink-0 bg-slate-900/90",
        sidebarOpen ? "p-3 space-y-2" : "py-3 px-2 flex flex-col items-center gap-2"
      )}>
        {sidebarOpen ? (
          user && (
            <div className="flex items-center gap-2.5 px-2.5 py-2 rounded-xl bg-slate-800/70 border border-slate-750">
              <div className="w-8 h-8 rounded-lg overflow-hidden bg-primary-600 flex items-center justify-center font-bold text-xs shrink-0 text-white border border-slate-700">
                {user.profilePicture && !avatarError ? (
                  <img
                    src={user.profilePicture}
                    alt={user.fullName || 'User'}
                    className="w-full h-full object-cover"
                    onError={() => setAvatarError(true)}
                  />
                ) : (
                  <span>{user.fullName?.charAt(0) || 'U'}</span>
                )}
              </div>
              <div className="min-w-0 flex-1">
                <p className="text-xs font-semibold text-white truncate leading-tight">{user.fullName}</p>
                <div className="flex items-center gap-1 mt-0.5">
                  <span className={clsx('text-[9px] px-1.5 py-0.2 rounded font-bold uppercase tracking-wider', roleColors[roleLabel] || roleColors.EMPLOYEE)}>
                    {roleLabel}
                  </span>
                </div>
              </div>
            </div>
          )
        ) : (
          user && (
            <div
              className="w-10 h-10 rounded-xl overflow-hidden bg-primary-600 flex items-center justify-center font-bold text-xs shrink-0 text-white border border-slate-700 cursor-pointer shadow-sm hover:scale-105 transition-all"
              title={`${user.fullName} (${roleLabel})`}
              onClick={() => navigate('/profile')}
            >
              {user.profilePicture && !avatarError ? (
                <img
                  src={user.profilePicture}
                  alt={user.fullName || 'User'}
                  className="w-full h-full object-cover"
                  onError={() => setAvatarError(true)}
                />
              ) : (
                <span>{user.fullName?.charAt(0) || 'U'}</span>
              )}
            </div>
          )
        )}

        <button
          onClick={handleLogoutClick}
          disabled={loggingOut}
          className={clsx(
            "transition-all duration-150 text-slate-400 hover:bg-red-500/10 hover:text-red-400 font-medium cursor-pointer flex items-center",
            sidebarOpen
              ? "gap-2.5 w-full px-3 py-1.5 rounded-lg text-xs"
              : "justify-center w-10 h-10 mx-auto rounded-xl p-0"
          )}
          title={!sidebarOpen ? 'Sign Out' : undefined}
        >
          <LogOut size={16} className="shrink-0" />
          {sidebarOpen && <span>{loggingOut ? 'Signing out…' : 'Sign Out'}</span>}
        </button>
      </div>

      {/* Smart Workday Logout Modal */}
      <Modal
        isOpen={logoutModalOpen}
        onClose={() => setLogoutModalOpen(false)}
        title="Active Workday Session In Progress"
      >
        <div className="space-y-4 text-slate-800">
          <div className="p-4 rounded-2xl bg-amber-50 border border-amber-200 flex items-start gap-3">
            <AlertCircle size={22} className="text-amber-600 shrink-0 mt-0.5" />
            <div className="text-xs text-amber-900 leading-relaxed">
              <p className="font-bold text-sm text-amber-950 mb-0.5">You are currently clocked in</p>
              Your shift was started today at <strong>{activeShiftInfo?.checkInTime}</strong>.
              Would you like to punch out your shift before logging out?
            </div>
          </div>

          <div className="flex flex-col gap-2.5 pt-2">
            <Button
              variant="primary"
              loading={loggingOut}
              onClick={handleClockOutAndSignOut}
              className="w-full bg-rose-600 hover:bg-rose-700 py-3 flex items-center justify-center gap-2 font-bold"
            >
              <XCircle size={16} /> Clock Out & Sign Out
            </Button>

            <Button
              variant="secondary"
              loading={loggingOut}
              onClick={directSignOut}
              className="w-full py-2.5 text-xs text-slate-600 hover:text-slate-900"
            >
              Sign Out Only (Keep Working Hours Running)
            </Button>

            <button
              type="button"
              onClick={() => setLogoutModalOpen(false)}
              className="text-xs text-slate-400 hover:text-slate-600 py-1 font-semibold"
            >
              Cancel
            </button>
          </div>
        </div>
      </Modal>
    </aside>
  )
}

export default Sidebar
