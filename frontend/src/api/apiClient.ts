import axios, { AxiosError, InternalAxiosRequestConfig } from 'axios'
import type { ApiResponse } from '../types'

interface CustomAxiosRequestConfig extends InternalAxiosRequestConfig {
  _retry?: boolean
}

export interface CustomAxiosError extends AxiosError {
  userFriendlyMessage?: string
}

const apiClient = axios.create({
  baseURL: import.meta.env.VITE_API_URL || '/api',
  timeout: 30000,
  withCredentials: true,
  headers: {
    'Content-Type': 'application/json',
    'X-HRMS-Client': 'browser'
  }
})

// Attach JWT token and Multi-Tenant Context to every request
apiClient.interceptors.request.use(
  (config: InternalAxiosRequestConfig) => {
    const isGuestEndpoint = config.url && (config.url.includes('/guest/') || config.url.includes('/public/'))
    if (!isGuestEndpoint) {
      const token = localStorage.getItem('accessToken')
      if (token) {
        config.headers.Authorization = `Bearer ${token}`
      }
    } else {
      // Never attach stale employee/admin JWT to public candidate guest endpoints
      delete config.headers['Authorization']
    }

    const tenantId = localStorage.getItem('tenant_id')
    if (tenantId) config.headers['X-Tenant-ID'] = tenantId

    return config
  },
  (error) => Promise.reject(error)
)

let refreshing: Promise<string> | undefined
let signingOut = false

export function clearSession() {
  for (const key of ['accessToken', 'refreshToken', 'hrms_user', 'tenant_id']) localStorage.removeItem(key)
}

export async function signOut() {
  signingOut = true
  try {
    // Let any rotation finish before asking the server to revoke the newest cookie.
    await refreshing?.catch(() => undefined)
    await apiClient.post('/v1/auth/logout', {})
  } finally {
    clearSession()
    signingOut = false
  }
}

function refreshSession() {
  if (!refreshing) {
    const prior = localStorage.getItem('accessToken')
    refreshing = apiClient.post<ApiResponse<{ accessToken: string }>>('/v1/auth/refresh', {})
      .then(({ data }) => {
        const token = data.data?.accessToken
        if (!token || !prior || prior !== localStorage.getItem('accessToken')) throw new Error('Session changed')
        localStorage.setItem('accessToken', token)
        return token
      })
      .finally(() => { refreshing = undefined })
  }
  return refreshing
}

// Handle errors & unauthorized token refresh
apiClient.interceptors.response.use(
  (response) => response,

  (error: CustomAxiosError) => {
    const originalRequest = error.config as CustomAxiosRequestConfig | undefined

    // Extract detailed friendly error message if available
    if (error.response?.data) {
      const d = error.response.data as any
      let msg = d.message || d.error || 'Request failed'
      if (d.data && typeof d.data === 'object' && !Array.isArray(d.data)) {
        const details = Object.entries(d.data)
          .map(([k, v]) => `${k}: ${v}`)
          .join(', ')
        if (details) msg = `${msg} (${details})`
      }
      error.userFriendlyMessage = msg
    }

    // Do NOT redirect or clear storage for public guest candidate endpoints
    const isGuestEndpoint = originalRequest?.url && (originalRequest.url.includes('/guest/') || originalRequest.url.includes('/public/'))
    if (isGuestEndpoint) {
      return Promise.reject(error)
    }

    const url = originalRequest?.url || ''
    const sessionEndpoint = /^\/v1\/auth\/(login|register|refresh|logout)(?:[/?]|$)/.test(url)
    const current = localStorage.getItem('accessToken')
    if (error.response?.status === 401 && originalRequest && !originalRequest._retry &&
        !sessionEndpoint && !signingOut && current && originalRequest.headers.Authorization === 'Bearer ' + current) {
      originalRequest._retry = true
      return refreshSession().then(token => {
        if (signingOut) return Promise.reject(error)
        originalRequest.headers.Authorization = 'Bearer ' + token
        return apiClient(originalRequest)
      }, refreshError => {
        if (!signingOut && current === localStorage.getItem('accessToken') &&
            [400, 401, 403].includes(refreshError.response?.status)) {
          clearSession()
          window.location.assign('/login')
        }
        return Promise.reject(refreshError)
      })
    }

    return Promise.reject(error)
  }
)

export default apiClient

