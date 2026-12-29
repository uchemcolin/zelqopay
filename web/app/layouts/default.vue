<!-- Shared wallet chrome: nav, theme toggle, and the request progress bar. -->
<template>
  <div class="min-h-screen" style="background: var(--canvas); color: var(--ink)">
    <!-- pending is the in-flight count from useApi; the bar shows while any request is open. -->
    <div v-if="api.pending.value" class="request-bar" role="progressbar" aria-label="Waiting for ZelqoPay" />
    <header class="sticky top-0 z-30 border-b backdrop-blur" style="border-color: var(--line); background: var(--header)">
      <div class="mx-auto flex max-w-6xl items-center justify-between gap-3 px-4 py-3">
        <NuxtLink to="/" class="flex items-center gap-3">
          <img src="/logo.png" alt="ZelqoPay" class="h-9 w-9 rounded-xl object-cover">
          <span class="text-lg font-semibold tracking-tight">Zelqo<span class="text-green">Pay</span></span>
        </NuxtLink>
        <nav class="hidden items-center gap-4 text-sm md:flex" style="color: var(--muted)">
          <template v-if="api.user.value">
            <NuxtLink to="/" class="hover:opacity-80">Wallet</NuxtLink>
            <NuxtLink to="/history" class="hover:opacity-80">Activity</NuxtLink>
            <NuxtLink to="/notifications" class="hover:opacity-80">Inbox</NuxtLink>
            <NuxtLink to="/kyc" class="hover:opacity-80">KYC</NuxtLink>
            <!-- Admin link is hidden unless /me returned role admin. The API still 403s otherwise. -->
            <NuxtLink v-if="api.user.value.role === 'admin'" to="/admin" class="hover:opacity-80">Admin</NuxtLink>
            <button class="btn-ghost whitespace-nowrap" :disabled="signingOut" @click="signOut">{{ signingOut ? 'Signing out…' : 'Sign out' }}</button>
          </template>
          <template v-else>
            <NuxtLink to="/login">Log in</NuxtLink>
            <NuxtLink to="/register" class="rounded-full bg-green px-3 py-1.5 font-medium text-white">Open wallet</NuxtLink>
          </template>
          <ThemeToggle />
        </nav>
        <div class="flex items-center gap-2 md:hidden">
          <ThemeToggle />
          <button v-if="api.user.value" class="btn-ghost" :disabled="signingOut" @click="signOut">{{ signingOut ? '…' : 'Out' }}</button>
          <NuxtLink v-else to="/login" class="btn-ghost">Log in</NuxtLink>
        </div>
      </div>
    </header>
    <p v-if="api.pending.value" class="sr-only" aria-live="polite">Waiting for ZelqoPay</p>
    <main class="mx-auto max-w-6xl px-4 py-6 pb-28 md:py-8 md:pb-10">
      <ErrorBanner v-if="sessionError" class="mb-4" :message="sessionError" :retry-label="api.token.value ? 'Try again' : 'Log in'" @retry="retrySession" />
      <slot />
    </main>
    <nav v-if="api.user.value" class="fixed inset-x-0 bottom-0 z-30 border-t px-2 py-2 md:hidden" style="border-color: var(--line); background: var(--header)">
      <div class="mx-auto grid max-w-lg grid-cols-4 gap-1 text-center text-xs">
        <NuxtLink to="/" class="rounded-2xl px-2 py-2">Home</NuxtLink>
        <NuxtLink to="/history" class="rounded-2xl px-2 py-2">Activity</NuxtLink>
        <NuxtLink to="/transfer" class="rounded-2xl px-2 py-2">Send</NuxtLink>
        <NuxtLink to="/kyc" class="rounded-2xl px-2 py-2">KYC</NuxtLink>
      </div>
    </nav>
  </div>
</template>

<script setup lang="ts">
// Default layout: header, session restore, sign-out, and the request progress bar.
// After a refresh the zelqo_token cookie may still be set while user is empty,
// so onMounted calls /me. A 401 clears the cookie inside useApi.
const api = useApi()
const signingOut = ref(false)
const sessionError = ref('')

onMounted(async () => {
  if (!api.token.value) return
  await retrySession()
})

// Clears the token cookie and in-memory user, then sends the visitor to login.
// There is no server logout call; the cookie is the session.
async function signOut() {
  signingOut.value = true
  try {
    api.logout()
    await navigateTo('/login')
  } finally {
    signingOut.value = false
  }
}

// Reloads /me when a token cookie exists. If the cookie was cleared by a 401,
// the retry button becomes "Log in" and this function navigates there.
async function retrySession() {
  if (!api.token.value) {
    await navigateTo('/login')
    return
  }
  sessionError.value = ''
  try {
    await api.loadMe()
  } catch (e) {
    sessionError.value = apiErrorMessage(e)
    if (!api.token.value) api.logout()
  }
}
</script>
