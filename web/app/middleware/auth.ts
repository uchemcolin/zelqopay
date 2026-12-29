// Redirects guests to login. Admin pages also require role admin after /me.
export default defineNuxtRouteMiddleware(async (to) => {
  const api = useApi()
  if (!api.token.value) {
    return navigateTo('/login')
  }
  if (!api.user.value) {
    try {
      await api.loadMe()
    } catch {
      if (!api.token.value) {
        return navigateTo('/login')
      }
      if (to.path.startsWith('/admin')) {
        return navigateTo('/')
      }
    }
  }
  if (to.path.startsWith('/admin') && api.user.value?.role !== 'admin') {
    return navigateTo('/')
  }
})
