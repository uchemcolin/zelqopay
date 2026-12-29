// Redirects guests to login. Admin pages also require role admin after /me.
//
// Runs on pages that set middleware: 'auth'. The session is the zelqo_token
// cookie. If the cookie is missing, send the visitor to /login. If the cookie
// exists but the user is not in memory yet, GET /me. A 401 on /me clears the
// cookie inside useApi, so we then redirect to login. Admin routes also
// require role === 'admin'; the API still returns 403 if that check is skipped.
export default defineNuxtRouteMiddleware(async (to) => {
  const api = useApi()
  if (!api.token.value) {
    return navigateTo('/login')
  }
  if (!api.user.value) {
    try {
      await api.loadMe()
    } catch {
      // 401 already cleared the cookie. Other errors (network) keep the token
      // so the layout can show a retry banner instead of forcing a logout.
      if (!api.token.value) {
        return navigateTo('/login')
      }
      // /me failed but the cookie is still set. Do not open admin pages
      // without a confirmed role; send the user to the wallet home.
      if (to.path.startsWith('/admin')) {
        return navigateTo('/')
      }
    }
  }
  // Client-side gate only. Laravel still returns 403 for non-admin tokens.
  if (to.path.startsWith('/admin') && api.user.value?.role !== 'admin') {
    return navigateTo('/')
  }
})
