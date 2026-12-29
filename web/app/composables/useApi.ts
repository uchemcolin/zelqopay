// Browser and SSR API client. Base URL comes from NUXT_PUBLIC_API_BASE and already includes /api/v1.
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

export type Page<T> = {
  data: T[]
  current_page: number
  last_page: number
  per_page: number
  total: number
}

export function displayName(user?: User | null) {
  if (!user) return ''
  return [user.firstname, user.middlename, user.lastname].filter(Boolean).join(' ')
}

export function apiErrorMessage(error: unknown) {
  if (error instanceof Error && error.message) return error.message
  return 'Something went wrong. Try again.'
}

export function useApi() {
  const config = useRuntimeConfig()
  const token = useCookie<string | null>('zelqo_token', { sameSite: 'lax', path: '/', maxAge: 60 * 60 * 24 * 30 })
  const user = useState<User | null>('zelqo_user', () => null)
  const pending = useState('zelqo_pending', () => 0)
  const apiBase = import.meta.server ? (config.apiBase || config.public.apiBase) : config.public.apiBase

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

  async function request<T>(path: string, options: RequestInit & { idempotent?: boolean } = {}): Promise<T> {
    const headers = new Headers(options.headers)
    headers.set('Accept', 'application/json')
    if (!(options.body instanceof FormData)) {
      headers.set('Content-Type', 'application/json')
    }
    if (token.value) headers.set('Authorization', `Bearer ${token.value}`)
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
          data = { message: text.slice(0, 180) }
        }
      }
      if (!response.ok) {
        if (response.status === 401 && !path.startsWith('/auth/')) {
          token.value = null
          user.value = null
        }
        throw new Error(messageForStatus(response.status, data))
      }
      return data as T
    } catch (error) {
      if (error instanceof Error && error.message && error.name !== 'TypeError') {
        throw error
      }
      throw new Error('Cannot reach ZelqoPay. Check that the API is running and try again.')
    } finally {
      pending.value = Math.max(0, pending.value - 1)
    }
  }

  async function loginPassword(login: string, password: string) {
    const result = await request<{ token: string, user: User }>('/auth/login', {
      method: 'POST',
      body: JSON.stringify({ login, password, device: 'nuxt' }),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  async function requestOtp(email: string) {
    return request<{ message: string, debug_code?: string }>('/auth/otp/request', {
      method: 'POST',
      body: JSON.stringify({ email }),
    })
  }

  async function verifyOtp(email: string, code: string) {
    const result = await request<{ token: string, user: User }>('/auth/otp/verify', {
      method: 'POST',
      body: JSON.stringify({ email, code, device: 'nuxt' }),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  async function register(payload: { firstname: string, middlename?: string, lastname: string, email: string, phone: string, password: string }) {
    const result = await request<{ token: string, user: User }>('/auth/register', {
      method: 'POST',
      body: JSON.stringify(payload),
    })
    token.value = result.token
    user.value = result.user
    return result
  }

  async function loadMe() {
    if (!token.value) {
      user.value = null
      return null
    }
    user.value = await request<User>('/me')
    return user.value
  }

  function logout() {
    token.value = null
    user.value = null
  }

  return { token, user, pending, request, loginPassword, requestOtp, verifyOtp, register, loadMe, logout }
}

export function naira(kobo: number) {
  return new Intl.NumberFormat('en-NG', { style: 'currency', currency: 'NGN' }).format((kobo || 0) / 100)
}
