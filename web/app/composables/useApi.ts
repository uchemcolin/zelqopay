// Browser and SSR API client. Base URL comes from NUXT_PUBLIC_API_BASE and already includes /api/v1.
//
// Every authenticated page talks to the Laravel API through this composable.
// The bearer token lives in the zelqo_token cookie so SSR and the browser
// share the same session. Paths are relative to the API base (for example
// /auth/login becomes {apiBase}/auth/login).

export type User = {
  id: string
  firstname: string
  middlename?: string | null
  lastname: string
  email?: string | null
  phone?: string | null
  role: 'user' | 'admin'
  kyc_status: string
  status: string
}

// Laravel paginator shape used by history, inbox, and the admin console.
export type Page<T> = {
  data: T[]
  current_page: number
  last_page: number
  per_page: number
  total: number
}

// Joins first, middle, and last name, skipping empty parts.
export function displayName(user?: User | null) {
  if (!user) return ''
  return [user.firstname, user.middlename, user.lastname].filter(Boolean).join(' ')
}

// Turns a thrown Error into a user-facing string for ErrorBanner.
export function apiErrorMessage(error: unknown) {
  if (error instanceof Error && error.message) return error.message
  return 'Something went wrong. Try again.'
}

export function useApi() {
  const config = useRuntimeConfig()

  // Session cookie: 30 days, SameSite=Lax, path /. Cleared on logout and on 401.
  const token = useCookie<string | null>('zelqo_token', { sameSite: 'lax', path: '/', maxAge: 60 * 60 * 24 * 30 })
  const user = useState<User | null>('zelqo_user', () => null)

  // In-flight request count. The layout shows a progress bar while this is > 0.
  const pending = useState('zelqo_pending', () => 0)

  // SSR uses the private apiBase when set; the browser always uses public.apiBase.
  // Both already include /api/v1, so callers pass paths like /wallet, not /api/v1/wallet.
  const apiBase = import.meta.server ? (config.apiBase || config.public.apiBase) : config.public.apiBase

  // Prefer the API's own message or first validation error; otherwise map status codes.
  // 401 is session expiry; 403 is used for admin-only routes when the role is not admin.
  function messageForStatus(status: number, data: any) {
    const firstError = data?.errors ? Object.values(data.errors).flat()[0] : null
    const server = data?.message || firstError || data?.error
    if (server) return String(server)
    if (status === 401) return 'Your session expired. Log in again.'
    if (status === 403) return 'You do not have permission to do that.'
    if (status === 404) return 'That record could not be found.'
    if (status === 409) return 'That action conflicts with the current wallet state.'
    if (status === 422) return 'Check the form and try again.'
    if (status === 429) return 'Too many requests. Wait a moment and try again.'
    if (status >= 500) return 'ZelqoPay had a server problem. Try again shortly.'
    return `Request failed (${status})`
  }

  // Shared fetch wrapper. Attaches Accept, JSON Content-Type (skipped for FormData
  // so KYC uploads keep the multipart boundary), Bearer token, and optional
  // Idempotency-Key for money-moving POSTs.
  async function request<T>(path: string, options: RequestInit & { idempotent?: boolean } = {}): Promise<T> {
    const headers = new Headers(options.headers)
    headers.set('Accept', 'application/json')
    // KYC upload sends FormData; setting Content-Type here would break the boundary.
    if (!(options.body instanceof FormData)) {
      headers.set('Content-Type', 'application/json')
    }
    if (token.value) headers.set('Authorization', `Bearer ${token.value}`)
    // Funding, transfers, and withdrawals pass idempotent: true so a retry
    // with the same key cannot double-post. Each call gets a fresh UUID.
    if (options.idempotent) headers.set('Idempotency-Key', crypto.randomUUID())

    pending.value += 1
    try {
      const response = await fetch(`${apiBase}${path}`, { ...options, headers })
      const text = await response.text()
      let data: any = null
      if (text) {
        try {
          data = JSON.parse(text)
        } catch {
          // Non-JSON body (HTML error page, proxy text). Keep a short snippet.
          data = { message: text.slice(0, 180) }
        }
      }
      if (!response.ok) {
        // 401 on a protected route means the cookie is stale: clear session
        // so middleware and the layout send the user back to login.
        // Auth endpoints themselves can return 401 for bad credentials; those
        // must not wipe a still-valid token from another tab's login attempt.
        if (response.status === 401 && !path.startsWith('/auth/')) {
          token.value = null
          user.value = null
        }
        throw new Error(messageForStatus(response.status, data))
      }
      return data as T
    } catch (error) {
      // Re-throw API errors we already mapped. TypeError is a network failure
      // (API down, CORS, DNS) and gets a friendlier message.
      if (error instanceof Error && error.message && error.name !== 'TypeError') {
        throw error
      }
      throw new Error('Cannot reach ZelqoPay. Check that the API is running and try again.')
    } finally {
      pending.value = Math.max(0, pending.value - 1)
    }
  }

  // POST /auth/login. Stores the returned bearer token in zelqo_token and caches the user.
  async function loginPassword(login: string, password: string) {
    const result = await request<{ token: string, user: User }>('/auth/login', {
      method: 'POST',
      body: JSON.stringify({ login, password, device: 'nuxt' }),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  // POST /auth/otp/request. Local/dev may include debug_code; production omits it.
  async function requestOtp(email: string) {
    return request<{ message: string, debug_code?: string }>('/auth/otp/request', {
      method: 'POST',
      body: JSON.stringify({ email }),
    })
  }

  // POST /auth/otp/verify. Same cookie write as password login.
  async function verifyOtp(email: string, code: string) {
    const result = await request<{ token: string, user: User }>('/auth/otp/verify', {
      method: 'POST',
      body: JSON.stringify({ email, code, device: 'nuxt' }),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  // POST /auth/register. Creates the wallet and logs the new user in immediately.
  async function register(payload: { firstname: string, middlename?: string, lastname: string, email: string, phone: string, password: string }) {
    const result = await request<{ token: string, user: User }>('/auth/register', {
      method: 'POST',
      body: JSON.stringify(payload),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  // GET /me. Used by auth middleware and the layout after a refresh.
  // No token means the visitor is a guest; skip the request.
  async function loadMe() {
    if (!token.value) {
      user.value = null
      return null
    }
    user.value = await request<User>('/me')
    return user.value
  }

  // Clears the cookie and in-memory user. Does not call the API.
  function logout() {
    token.value = null
    user.value = null
  }

  return { token, user, pending, request, loginPassword, requestOtp, verifyOtp, register, loadMe, logout }
}

// Wallet amounts are stored in kobo. Divide by 100 for naira display.
export function naira(kobo: number) {
  return new Intl.NumberFormat('en-NG', { style: 'currency', currency: 'NGN' }).format((kobo || 0) / 100)
}
